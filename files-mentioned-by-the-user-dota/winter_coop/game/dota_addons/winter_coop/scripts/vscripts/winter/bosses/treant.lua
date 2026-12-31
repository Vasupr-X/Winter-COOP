-- Boss 2.4.2: Treant Protector — Босс леса.
-- Built on top of winter/encounters/* infrastructure without implementing AI Director
-- and without inventing unapproved between-phases filler abilities (§2.4.2).
local C=require("winter.bosses.treant_cfg")
local Mods=require("winter.bosses.treant_modifiers")
local Registry=require("winter.encounters.registry")
local BossImmunity=require("winter.boss_immunity")
local ArenaCfg=(function()
 local ok,mod=pcall(require,"winter.arena_cfg")
 return ok and mod or nil
end)()

local TreantBoss={}

-- Verified in patch-7052 soundevents_index.json under game_sounds_furion.vsndevts.
-- Required because treant_cis.vmdl has 0 built-in animation events (vmdl_meta.json).
local ENT_SOUNDFILE="soundevents/game_sounds_heroes/game_sounds_furion.vsndevts"
local ENT_SFX={
 spawn="Hero_Furion.TreantSpawn",
 attack="Furion_Treant.Attack",
}
TreantBoss.ENT_SFX=ENT_SFX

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

local function groundPos(p,unit)
 local x=p and p.x or 0
 local y=p and p.y or 0
 if GetGroundPosition then
  local probe=Vector and Vector(x,y,256) or {x=x,y=y,z=256}
  return GetGroundPosition(probe,unit)
 end
 return toVector(p or {x=x,y=y,z=0})
end

local function createParticle(path,pos,owner,radius)
 if not ParticleManager or not path then return nil end
 local id=ParticleManager:CreateParticle(path,owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,owner)
 if not owner and pos then ParticleManager:SetParticleControl(id,0,toVector(pos)) end
 if radius then ParticleManager:SetParticleControl(id,1,Vector(radius,radius,radius)) end
 return id
end

-- Patch-7052 treant_naturesguise_cast.vpcf (C_INIT_CreateWithinSphere CP1) and
-- treant_naturesguise_pulse.vpcf (C_INIT_CreateWithinBox CP1) expect CP1 as a world-space origin, NOT a radius scalar.
local function createUnitOriginParticle(path,unit,pos)
 if not ParticleManager or not path then return nil end
 local id=createParticle(path,pos,unit,nil)
 if id then
  local v=toVector(pos or getPos(unit))
  if isValid(unit) and ParticleManager.SetParticleControlEnt then
   pcall(ParticleManager.SetParticleControlEnt,ParticleManager,id,1,unit,PATTACH_ABSORIGIN_FOLLOW,"",v,true)
  else
   ParticleManager:SetParticleControl(id,1,v)
  end
 end
 return id
end

local function popParticle(path,pos,owner,radius)
 local id=createParticle(path,pos,owner,radius)
 if id and ParticleManager then ParticleManager:ReleaseParticleIndex(id) end
end

-- Single-owner particle tracking routed exclusively through EncounterManager (prevents leaks & double-releases).
local function trackFx(ctx,id)
 if not id then return nil end
 if ctx and ctx.manager and ctx.manager.trackParticle then
  return ctx.manager:trackParticle(id)
 end
 return id
end

local function releaseFx(ctx,id)
 if not id then return false end
 if ctx and ctx.manager and ctx.manager.releaseParticle then
  return ctx.manager:releaseParticle(id)
 end
 return false
end

local function replaceTrackedFx(ctx,slotName,newId)
 if ctx[slotName] then
  releaseFx(ctx,ctx[slotName])
  ctx[slotName]=nil
 end
 if newId then
  ctx[slotName]=trackFx(ctx,newId)
 end
 return ctx[slotName]
end

local function isTreeStillStanding(tr)
 if not tr or not tr.alive or tr.enchanted then return false end
 if tr.entity~=nil then
  if not isValid(tr.entity) then return false end
  if tr.entity.IsStanding and not tr.entity:IsStanding() then return false end
  if tr.gridIndexed==true and (now()-(tr.spawnedAt or 0))>=0.5 and GridNav and GridNav.GetAllTreesAroundPoint then
   local ok,near=pcall(GridNav.GetAllTreesAroundPoint,GridNav,toVector(tr.pos),C.forest.treeCutMatchRadius or 72,true)
   if ok and type(near)=="table" and #near==0 then
    return false
   end
  end
 end
 return true
end

function TreantBoss.canEnchantTree(tr)
 return isTreeStillStanding(tr) and not tr.isSproutTree
end

local function collectStandingOrdinaryTrees(trees)
 local out={}
 for _,tr in ipairs(trees or {}) do
  if TreantBoss.canEnchantTree(tr) then
   out[#out+1]=tr
  end
 end
 return out
end

local function playSound(soundName,unit,pos)
 if not soundName then return end
 if isValid(unit) and unit.EmitSound then
  pcall(function() unit:EmitSound(soundName) end)
 elseif EmitSoundOnLocationWithCaster and pos then
  pcall(function() EmitSoundOnLocationWithCaster(toVector(pos),soundName,unit) end)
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
 GameRules:GetGameModeEntity():SetContextThink(DoUniqueString("wc_treant"),function()
  if cancelled or ctx.cleaned then
   runFinish(true)
   return nil
  end
  if GameRules:IsGamePaused() then return 0.03 end
  local ok,nextDelay=pcall(fn)
  if not ok then
   print("[WC][Treant] timer error: "..tostring(nextDelay))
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
 local out={}
 if world and world.heroes then
  for _,hs in ipairs(world.heroes) do
   if hs.alive and isAlive(hs.entity) then
    local invul=hs.status and hs.status.invulnerable
    if not invul then
     out[#out+1]={
      entity=hs.entity,
      playerId=hs.playerId or 0,
      hp=hs.hp or (hs.entity.GetHealth and hs.entity:GetHealth() or 0),
      maxHp=hs.maxHp or (hs.entity.GetMaxHealth and hs.entity:GetMaxHealth() or 1),
      pos=hs.pos or getPos(hs.entity),
     }
    end
   end
  end
 elseif team then
  for id,h in pairs(team) do
   if isAlive(h) and not (h.IsInvulnerable and h:IsInvulnerable()) then
    out[#out+1]={
     entity=h,
     playerId=id,
     hp=h.GetHealth and h:GetHealth() or (h.hp or 0),
     maxHp=h.GetMaxHealth and h:GetMaxHealth() or (h.maxHp or 1),
     pos=getPos(h),
    }
   end
  end
 end
 return out
end

-- =========================================================================
-- Pure / Testable Core Mechanics (exercised by check_treant.lua)
-- =========================================================================

-- Distance from point p to 2D line segment [a, b].
function TreantBoss.pointToSegmentDist2D(p,a,b)
 local px,py=(p.x or 0),(p.y or 0)
 local ax,ay=(a.x or 0),(a.y or 0)
 local bx,by=(b.x or 0),(b.y or 0)
 local abx,aby=bx-ax,by-ay
 local lenSq=abx*abx+aby*aby
 if lenSq<1e-6 then
  local dx,dy=px-ax,py-ay
  return math.sqrt(dx*dx+dy*dy)
 end
 local t=((px-ax)*abx+(py-ay)*aby)/lenSq
 if t<0 then t=0 elseif t>1 then t=1 end
 local cx,cy=ax+abx*t,ay+aby*t
 local dx,dy=px-cx,py-cy
 return math.sqrt(dx*dx+dy*dy)
end

-- Parameterized arena bounds sourced dynamically from winter.arena_cfg.active(),
-- with clean profile override fallback (e.g. inner_3840 / inner_5280) before arena_cfg profile registration.
function TreantBoss.getArenaBounds(cfg)
 local F=cfg or C.forest
 local L=F.labyrinth
 local prof=ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
 local requestedId=ArenaCfg and ArenaCfg.ACTIVE_PROFILE or nil
 local resolvedId=(prof and prof.id) or "default"
 local useRequested=requestedId and L and L.profiles and L.profiles[requestedId] and (resolvedId~=requestedId)
 local profileId=useRequested and requestedId or resolvedId
 local profLab=(L and L.profiles and L.profiles[profileId]) or nil
 local map=prof and prof.map or {}
 local combat=prof and prof.combat or {}
 local bossSpawns=prof and prof.bossSpawns or {}
 local courtHalf=(useRequested and profLab.courtHalf) or map.courtHalf or 3000
 local margin=(useRequested and profLab.courtPlayableMargin) or combat.courtPlayableMargin or 220
 local courtLimit=math.max(400,courtHalf-margin)
 local wallMargin=F.wallMargin or 180
 local maxCoord=(profLab and profLab.maxCoord) or math.max(400,courtLimit-wallMargin)
 local scaleFactor=(prof and prof.scaleFactor) or 1.0
 local baseClear=F.centerClearRadius or F.clearingRadius or 490
 local maxClear=F.clearingMaxRadius or 540
 local clearingRadius=(profLab and profLab.clearingRadius) or baseClear
 if not (profLab and profLab.clearingRadius) and L and L.enabled~=false and L.useArenaBounds~=false and scaleFactor>1.0 then
  clearingRadius=math.min(maxClear,math.floor(baseClear+40*(scaleFactor-1.0)*2))
 end
 local cardinalHalf=(profLab and (profLab.cardinalHalf or profLab.cardinalCorridorHalf)) or (L and L.cardinalCorridorHalf) or F.cardinalCorridorHalf or 0
 local bossSpawnDist=(useRequested and profLab.bossSpawnDist) or bossSpawns.treantOffsetY or C.boss.spawnDist
 return {
  profileId=profileId,
  courtHalf=courtHalf,
  margin=margin,
  courtLimit=courtLimit,
  maxCoord=maxCoord,
  scaleFactor=scaleFactor,
  clearingRadius=clearingRadius,
  cardinalHalf=cardinalHalf,
  bossSpawnDist=bossSpawnDist,
 }
end

-- Deterministic arena forest labyrinth scaled to arena_cfg.active() bounds.
-- Guarantees: small central clearing (no trees), unobstructed N/S/E/W cardinal corridors (>= 240u clear),
-- optional diagonal corridors, walkable ring gaps between labyrinth arcs, hero clearance, and minimum tree spacing.
function TreantBoss.generateForestLayout(center,heroPositions,cfg,canWalkFn)
 local F=cfg or C.forest
 local L=F.labyrinth
 local cx,cy,cz=(center.x or 0),(center.y or 0),(center.z or 0)
 local positions={}
 local minSpace=F.minTreeSpacing or 240
 local bounds=TreantBoss.getArenaBounds(F)
 local useLab=(type(L)=="table" and L.enabled~=false)
 local profLab=(useLab and L.profiles and bounds.profileId and L.profiles[bounds.profileId]) or nil
 local centerClear=useLab and bounds.clearingRadius or (F.centerClearRadius or 490)
 local heroClear=F.heroClearRadius or 250
 local cardinalHalf=(useLab and ((profLab and (profLab.cardinalHalf or profLab.cardinalCorridorHalf)) or L.cardinalCorridorHalf or F.cardinalCorridorHalf)) or 0
 local diagonalHalf=(useLab and ((profLab and profLab.diagonalCorridorHalf) or L.diagonalCorridorHalf)) or 0
 local maxCoord=(useLab and L.useArenaBounds~=false) and bounds.maxCoord or nil
 local diagThresh=diagonalHalf*math.sqrt(2)

 local function isFree(p)
  local dx=p.x-cx
  local dy=p.y-cy
  if math.sqrt(dx*dx+dy*dy)<centerClear then return false end
  if cardinalHalf>0 and (math.abs(dx)<cardinalHalf or math.abs(dy)<cardinalHalf) then return false end
  if diagonalHalf>0 and math.abs(math.abs(dx)-math.abs(dy))<diagThresh then return false end
  if maxCoord and (math.abs(dx)>maxCoord or math.abs(dy)>maxCoord) then return false end
  for _,hp in ipairs(heroPositions or {}) do
   if dist2D(p,hp)<heroClear then return false end
  end
  for _,ep in ipairs(positions) do
   if dist2D(p,ep)<minSpace then return false end
  end
  if canWalkFn and not canWalkFn(p) then return false end
  return true
 end

 if useLab then
  local bandRadii=(profLab and profLab.bandRadii) or L.bandRadii
  local cornerBandRadii=(profLab and profLab.cornerBandRadii) or L.cornerBandRadii
  local rStart=centerClear+((profLab and profLab.innerBandOffset) or L.innerBandOffset or 190)
  local bandStep=math.max(minSpace,(profLab and profLab.bandStep) or L.bandStep or 430)
  local arcSpacing=math.max(minSpace,(profLab and profLab.arcTreeSpacing) or L.arcTreeSpacing or 275)
  local jitterCfg=(profLab and profLab.bandJitter~=nil) and profLab.bandJitter or (L.bandJitter or 30)
  local maxJitter=math.min(jitterCfg,math.max(0,math.floor((bandStep-370)*0.5)))
  local minAngMargin=math.rad((profLab and profLab.minAngleMarginDeg) or L.minAngleMarginDeg or 10)
  local skipGaps
  if profLab and profLab.minGapAngleSkip~=nil then
   skipGaps=profLab.minGapAngleSkip
  else
   skipGaps=(L.minGapAngleSkip~=false)
  end
  local maxBands=bandRadii and #bandRadii or ((profLab and profLab.maxBands) or L.maxBands or 12)
  local maxR=maxCoord and (math.sqrt(2)*maxCoord) or (rStart+bandStep*2)
  local maxTrees=(profLab and profLab.maxTrees) or L.maxTrees
  local cardinalMidBaffles=(profLab and profLab.cardinalMidBaffles)==true or L.cardinalMidBaffles==true
  local secondDoorwayBand=(profLab and profLab.secondDoorwayBand) or L.secondDoorwayBand
  local baffleOffset=(profLab and profLab.baffleOffset) or L.baffleOffset or 0.14

  local function pushIfFree(p)
   if maxTrees and #positions>=maxTrees then return false end
   if isFree(p) then
    positions[#positions+1]=p
    return true
   end
   return false
  end

  local function placeBand(bandIdx,baseR,nextR)
   local edgeRatio=cardinalHalf>0 and math.min(0.95,(cardinalHalf+18)/baseR) or 0
   local edgeAng=math.max(minAngMargin,math.asin(edgeRatio))
   local arcSpan=(math.pi*0.5)-(2*edgeAng)
   if arcSpan<=0.05 then return end
   local arcLen=baseR*arcSpan
   local slots=math.max(2,math.floor(arcLen/arcSpacing)+1)
   for q=1,4 do
    local qStart=(q-1)*(math.pi*0.5)
    local skipSlot=nil
    local skipSlotB=nil
    if bandIdx>=2 and skipGaps and slots>=4 then
     -- Staggered interior doorway per quadrant so corridors wind through labyrinth pockets
     -- while cardinal lane flank trees stay consistent for ambush cover.
     skipSlot=2+((bandIdx*2+q)%(slots-2))
     if secondDoorwayBand and bandIdx>=secondDoorwayBand and slots>=8 then
      skipSlotB=2+((skipSlot+math.floor(slots/2)-2)%(slots-2))
     end
    end
    for s=1,slots do
     if s~=skipSlot and s~=skipSlotB then
      local frac=(slots==1) and 0.5 or ((s-1)/(slots-1))
      local ang=qStart+edgeAng+frac*arcSpan
      local jitter=0
      if bandIdx>=2 and s>1 and s<slots and maxJitter>0 then
       jitter=(((s+bandIdx+q)%2==0) and 1 or -1)*maxJitter
      end
      local r=baseR+jitter
      pushIfFree({x=cx+math.cos(ang)*r,y=cy+math.sin(ang)*r,z=cz})
     end
    end
    -- Radial baffle spurs placed mid-corridor between widely spaced labyrinth bands:
    -- break direct sightlines into winding pockets and act as Nature's Guise stealth bridges (<= 530u).
    if nextR then
     local gapR=nextR-baseR
     if gapR>=480 then
      local midR=baseR+gapR*0.5
      if cardinalMidBaffles then
       local edgeF=(bandIdx%2==0) and 0.0 or 1.0
       local edgeMidAng=qStart+edgeAng+edgeF*arcSpan
       pushIfFree({x=cx+math.cos(edgeMidAng)*midR,y=cy+math.sin(edgeMidAng)*midR,z=cz})
      end
      local aIdx=skipSlot or math.max(2,math.floor(slots/2))
      local frac=(slots==1) and 0.5 or ((aIdx-1)/(slots-1))
      local off=((bandIdx+q)%2==0) and baffleOffset or -baffleOffset
      local baffleAng=qStart+edgeAng+math.max(0.14,math.min(0.86,frac+off))*arcSpan
      pushIfFree({x=cx+math.cos(baffleAng)*midR,y=cy+math.sin(baffleAng)*midR,z=cz})
     end
    end
   end
  end

  for bandIdx=1,maxBands do
   local baseR=bandRadii and bandRadii[bandIdx] or (rStart+(bandIdx-1)*bandStep)
   if not bandRadii and baseR>maxR+60 then break end
   local nextR=(bandRadii and bandIdx<maxBands) and bandRadii[bandIdx+1] or nil
   placeBand(bandIdx,baseR,nextR)
  end
  if cornerBandRadii then
   for cIdx,cr in ipairs(cornerBandRadii) do
    placeBand(maxBands+cIdx,cr,nil)
   end
  end
  return positions
 end

 for ringIdx,ring in ipairs(F.rings or {}) do
  local count=ring.count or 8
  local r=ring.radius or (520*ringIdx)
  local off=ring.angleOffset or 0
  for i=1,count do
   local angle=off+(i-1)*(math.pi*2/count)
   local p={x=cx+math.cos(angle)*r,y=cy+math.sin(angle)*r,z=cz}
   if isFree(p) then
    positions[#positions+1]=p
   end
  end
 end
 return positions
end

-- Returns alive trees (both ordinary and enchanted provide stealth canopy cover).
local function collectAliveTrees(trees,ordinaryOnly)
 local out={}
 for _,tr in ipairs(trees or {}) do
  if tr.alive and (not ordinaryOnly or not tr.enchanted) then
   out[#out+1]=tr
  end
 end
 return out
end

-- Collect all live canopy trees (standing ordinary pines + live enchanted Frostivus trees).
function TreantBoss.getAllLiveTrees(ctx)
 local out={}
 for _,tr in ipairs(ctx and ctx.forestTrees or {}) do
  if isTreeStillStanding(tr) then
   out[#out+1]=tr
  end
 end
 for _,tr in ipairs(ctx and ctx.sproutTrees or {}) do
  if isTreeStillStanding(tr) then
   out[#out+1]=tr
  end
 end
 for _,et in pairs(ctx and ctx.enchantedTrees or {}) do
  if et.alive then
   out[#out+1]={id=et.id,pos=et.pos,alive=true,enchanted=true}
  end
 end
 return out
end

-- Checks if position pos is within treeCoverRadius of at least one alive tree.
function TreantBoss.isUnderTreeCover(pos,trees,radius)
 local r=radius or C.ambush.guiseTreeRadius or C.ambush.treeCoverRadius
 for _,tr in ipairs(trees or {}) do
  if tr.alive and dist2D(pos,tr.pos)<=r then
   return true,tr
  end
 end
 return false,nil
end

-- BFS stealth path over alive trees: Treant can move from startPos to ambush strike range of targetPos
-- without ever leaving treeCoverRadius (adjacent trees are connected when dist <= chainStepRadius).
-- Returns { treeIds = {...}, waypoints = {...} } or nil if no stealth route exists.
function TreantBoss.findStealthPath(startPos,targetPos,trees,cfg)
 local A=cfg or C.ambush
 local coverR=A.treeCoverRadius or 285
 local entryR=A.entryGraceRadius or coverR
 local stepR=A.chainStepRadius or (coverR*2)
 local strikeReach=coverR+(A.strikeRange or 210)
 local alive=collectAliveTrees(trees,false)
 if #alive==0 then return nil end

 -- Quick check: already under cover AND target is directly within stealth strike reach
 if dist2D(startPos,targetPos)<=A.strikeRange and TreantBoss.isUnderTreeCover(startPos,alive,entryR) then
  return {treeIds={},waypoints={}}
 end

 local queue={}
 local visited={}
 local parent={}
 local head=1

 for i,tr in ipairs(alive) do
  if dist2D(startPos,tr.pos)<=entryR then
   visited[i]=true
   parent[i]=0
   queue[#queue+1]=i
  end
 end
 if #queue==0 then return nil end

 local goalIdx=nil
 while head<=#queue do
  local cur=queue[head]
  head=head+1
  local curTree=alive[cur]
  if dist2D(curTree.pos,targetPos)<=strikeReach then
   goalIdx=cur
   break
  end
  for nxt,other in ipairs(alive) do
   if not visited[nxt] and dist2D(curTree.pos,other.pos)<=stepR then
    visited[nxt]=true
    parent[nxt]=cur
    queue[#queue+1]=nxt
   end
  end
 end

 if not goalIdx then return nil end
 local rev={}
 local cur=goalIdx
 while cur and cur>0 do
  rev[#rev+1]=alive[cur]
  cur=parent[cur]
 end
 local treeIds,waypoints={},{}
 for i=#rev,1,-1 do
  treeIds[#treeIds+1]=rev[i].id
  waypoints[#waypoints+1]=rev[i].pos
 end
 return {treeIds=treeIds,waypoints=waypoints}
end

-- Select ambush target strictly by lowest ABSOLUTE current HP (not HP%).
-- Example (§2.4.2): 1300/1300 has higher priority than 1400/2800.
-- Skips heroes unreachable in stealth; returns nil if NO hero is stealth-reachable.
function TreantBoss.selectAmbushTarget(bossPos,heroes,trees,cfg,hint)
 local A=cfg or C.ambush
 local candidates={}
 for _,h in ipairs(heroes or {}) do
  local hp=h.hp or (h.entity and h.entity.GetHealth and h.entity:GetHealth() or 0)
  local pos=h.pos or (h.entity and getPos(h.entity))
  local alive=(h.alive~=false) and (not h.entity or isAlive(h.entity))
  if alive and pos and hp>0 then
   candidates[#candidates+1]={
    hero=h,
    entity=h.entity or h,
    hp=hp,
    pos=pos,
    dist=dist2D(bossPos,pos),
    playerId=h.playerId or 0,
   }
  end
 end
 if #candidates==0 then return nil end

 -- Sort by absolute current HP ascending, then distance, then playerId for determinism
 table.sort(candidates,function(a,b)
  if a.hp~=b.hp then return a.hp<b.hp end
  if math.abs(a.dist-b.dist)>1 then return a.dist<b.dist end
  return a.playerId<b.playerId
 end)

 -- Note: even if external controller passes a hint, immutable §2.4.2 rule enforces lowest absolute HP first.
 -- Hint may only break ties among equal-HP reachable heroes.
 if hint and hint.target then
  local minHp=candidates[1].hp
  for i=2,#candidates do
   if candidates[i].hp==minHp and (candidates[i].entity==hint.target or candidates[i].hero==hint.target) then
    local picked=table.remove(candidates,i)
    table.insert(candidates,1,picked)
    break
   end
  end
 end

 for _,cand in ipairs(candidates) do
  local path=TreantBoss.findStealthPath(bossPos,cand.pos,trees,A)
  if path then
   return {
    hero=cand.hero,
    entity=cand.entity,
    hp=cand.hp,
    pos=cand.pos,
    path=path,
   }
  end
 end
 return nil
end

-- Choose up to `count` (3) alive non-enchanted ordinary trees with good spatial spread across the arena.
function TreantBoss.selectEnchantedTrees(trees,count,cfg)
 local E=cfg or C.enchanted
 local want=count or E.treeCount or 3
 local pool=collectStandingOrdinaryTrees(trees)
 if #pool==0 then return {} end
 if #pool<=want then return pool end

 -- Deterministic farthest-point greedy selection so enchanted trees are spread out and readable
 local picked={pool[1]}
 local used={[1]=true}
 while #picked<want do
  local bestIdx,bestMinDist=nil,-1
  for i=1,#pool do
   if not used[i] then
    local minD=math.huge
    for _,p in ipairs(picked) do
     local d=dist2D(pool[i].pos,p.pos)
     if d<minD then minD=d end
    end
    if minD>bestMinDist then
     bestMinDist=minD
     bestIdx=i
    end
   end
  end
  if not bestIdx then break end
  used[bestIdx]=true
  picked[#picked+1]=pool[bestIdx]
 end
 return picked
end

-- Pure additive non-depleting Living Armor block formula (§2.4.2).
function TreantBoss.computeLivingArmorBlock(activeEnchantedCount,cfg)
 local E=cfg or C.enchanted
 local n=math.max(0,math.floor(activeEnchantedCount or 0))
 return n*(E.blockPerTree or 95)
end

-- Count currently alive enchanted trees in ctx.
function TreantBoss.countActiveEnchantedTrees(ctx)
 local n=0
 for _,et in pairs(ctx.enchantedTrees or {}) do
  if et.alive then n=n+1 end
 end
 return n
end

-- Sync Treant's reinforced Living Armor modifier stack count with live enchanted trees.
-- Immediately removes the modifier when 0 enchanted trees remain.
function TreantBoss.syncLivingArmor(ctx)
 local boss=ctx.boss
 local count=TreantBoss.countActiveEnchantedTrees(ctx)
 ctx.livingArmorStacks=count
 ctx.livingArmorBlock=TreantBoss.computeLivingArmorBlock(count,C.enchanted)
 if isValid(boss) and isAlive(boss) then
  if count>0 then
   local mod=boss.FindModifierByName and boss:FindModifierByName("modifier_wc_treant_living_armor")
   if not mod and boss.AddNewModifier then
    mod=boss:AddNewModifier(boss,nil,"modifier_wc_treant_living_armor",{})
   end
   if mod and mod.SetStackCount then
    mod:SetStackCount(count)
   end
  else
   if boss.RemoveModifierByName then
    boss:RemoveModifierByName("modifier_wc_treant_living_armor")
   end
  end
 end
 if ctx.manager and ctx.manager.events then
  ctx.manager.events:emit("treant_living_armor_updated",{
   bossId=C.boss.id,
   activeTrees=count,
   block=ctx.livingArmorBlock,
  })
 end
 return ctx.livingArmorBlock
end

-- Release tracked ambient particles for any dead/removed Living Ents (idempotent, 0 double-releases).
function TreantBoss.syncLivingEnts(ctx,deadEnt)
 local list=ctx and ctx.livingEnts
 if not list or #list==0 then return 0 end
 local cleaned=0
 for i=#list,1,-1 do
  local rec=list[i]
  local matchesDead=(deadEnt~=nil and rec.entity==deadEnt)
  if matchesDead or not isAlive(rec.entity) then
   if rec.ambientFx then
    releaseFx(ctx,rec.ambientFx)
    rec.ambientFx=nil
   end
   if ctx.livingEntSet then
    ctx.livingEntSet[rec.entity]=nil
   end
   table.remove(list,i)
   cleaned=cleaned+1
  end
 end
 return cleaned
end

-- Apply Evergreen Stalker winter spruce model, scale, spawn burst FX, and tracked ambient FX to a Living Ent.
-- VPK-verified paths (vpk_paths.txt:8471,88200,88321); CP/attachment visuals remain L3/L4 unverified in patch 7052.
local function configureLivingEnt(ctx,ent,pos)
 if not ent then return nil end
 local entModel=C.assets.models.ent
 local entScale=C.assets.entModelScale or 1.15
 if ent.SetOriginalModel then pcall(ent.SetOriginalModel,ent,entModel) end
 if ent.SetModel then pcall(ent.SetModel,ent,entModel) end
 if ent.SetModelScale then pcall(ent.SetModelScale,ent,entScale) end
 popParticle(C.assets.particles.entSpawn,pos,nil,nil)
 playSound(ENT_SFX.spawn,ent,pos)
 local ambientFx=trackFx(ctx,createParticle(C.assets.particles.entAmbient,pos,ent,nil))
 local rec={
  entity=ent,
  ambientFx=ambientFx,
  nextAttackSfxAt=0,
 }
 ctx.livingEnts=ctx.livingEnts or {}
 ctx.livingEnts[#ctx.livingEnts+1]=rec
 ctx.livingEntSet=ctx.livingEntSet or {}
 ctx.livingEntSet[ent]=rec
 return ambientFx
end

-- Atomic, idempotent destruction of one ordinary forest tree -> spawns 1 hostile Ent.
-- Guarantees removal + ent spawn happen once (no duplicates from DoT ticks or double events).
function TreantBoss.destroyOrdinaryTree(ctx,treeOrId,cause,attacker)
 local tr=type(treeOrId)=="string" and (ctx.treeById and ctx.treeById[treeOrId]) or treeOrId
 if not ctx or ctx.cleaned or not isAlive(ctx.boss) or not tr or not tr.alive or tr.enchanted or tr.entSpawned then
  return false,nil
 end
 -- Mark atomically BEFORE any engine calls or event emissions
 tr.alive=false
 tr.entSpawned=true

 if isValid(tr.entity) and UTIL_Remove then
  pcall(UTIL_Remove,tr.entity)
 end
 tr.entity=nil

 local ent=nil
 if ctx.manager then
  local pos=groundPos(tr.pos,nil)
  local entCap=C.encounter.maxEnts or 16
  if tr.isSproutTree then
   entCap=math.max(32,entCap+#(ctx.sproutTrees or {}))
  end
  ent=ctx.manager:spawnUnit("treant_ent",pos,{
   category="ordinary",
   role="ent",
   tags=tr.isSproutTree and {"boss_treant","ent","sprout_ent"} or {"boss_treant","ent"},
   limits={perKindCap={treant_ent=entCap}},
   mockSpawner=ctx.mockEntSpawner,
  })
  if ent then
   configureLivingEnt(ctx,ent,pos)
   playSound(C.assets.sounds.treeBreak,ent,pos)
  end
  if ctx.manager.events then
   ctx.manager.events:emit("tree_destroyed",{
    id=tr.id,
    kind=tr.isSproutTree and "sprout_tree" or "ordinary_tree",
    isSproutTree=tr.isSproutTree==true,
    pos=tr.pos,
    cause=cause or "cut",
    source=attacker,
    entSpawned=ent~=nil,
   })
  end
 end
 return true,ent
end

-- Rate-limited incidental destruction of a nearby ordinary tree on damaging hero ability (§2.4.2).
-- rollFn optional for deterministic testing (returns [0, 1)).
function TreantBoss.tryAbilityTreeBreak(ctx,impactPos,casterKey,abilityName,damage,nowTime,rollFn)
 local F=C.forest
 if not F.abilityBreakEnabled or not impactPos or not abilityName or abilityName=="" then
  return false,nil
 end
 if (damage or 0)<(F.abilityBreakMinDamage or 0) then
  return false,nil
 end
 local t=nowTime or now()
 ctx.abilityBreakGate=ctx.abilityBreakGate or {}
 local key=tostring(casterKey or "unknown")..":"..tostring(abilityName)
 local nextAllowed=ctx.abilityBreakGate[key] or 0
 if t<nextAllowed then
  return false,nil
 end

 -- Find nearest alive non-enchanted ordinary or Sprout tree within abilityBreakRadius
 local bestTree,bestDist=nil,(F.abilityBreakRadius or 260)
 local function scanPool(list)
  for _,tr in ipairs(list or {}) do
   if tr.alive and not tr.enchanted and not tr.entSpawned then
    local d=dist2D(impactPos,tr.pos)
    if d<=bestDist then
     bestDist=d
     bestTree=tr
    end
   end
  end
 end
 scanPool(ctx.forestTrees)
 scanPool(ctx.sproutTrees)
 if not bestTree then return false,nil end

 -- Apply throttle regardless of roll so rapid DoT ticks cannot brute-force the chance
 ctx.abilityBreakGate[key]=t+(F.abilityBreakCooldown or 1.25)
 local roll=rollFn and rollFn() or math.random()
 if roll>(F.abilityBreakChance or 0.35) then
  return false,nil
 end

 local ok,ent=TreantBoss.destroyOrdinaryTree(ctx,bestTree,"ability_damage",casterKey)
 return ok,bestTree,ent
end

-- Apply 1 segment hit to an Enchanted Tree; destroys object and recalculates Living Armor on 0 segments.
-- Never creates a replacement enchanted tree (§2.4.2).
function TreantBoss.onEnchantedTreeHit(ctx,objId,attacker)
 local et=ctx.enchantedTrees and ctx.enchantedTrees[objId]
 if not et or not et.alive then return false end
 local destroyed=ctx.manager:damageObject(objId,1,attacker,true)
 local obj=ctx.manager.objects:getObject(objId)
 if not destroyed and obj and isValid(et.entity) and et.entity.SetHealth then
  local rem=math.max(1,obj.segments or 1)
  pcall(function() et.entity:SetHealth(rem) end)
 end
 return destroyed
end

-- =========================================================================
-- Runtime Helpers: Forest, Ambush Phase, Enchanted Trees + Vines
-- =========================================================================

local function removeTempTreeSilent(tr)
 if isValid(tr.entity) and UTIL_Remove then
  pcall(UTIL_Remove,tr.entity)
 end
 tr.entity=nil
end

local function findSpawnedTreeAt(gp,alreadyTracked,radius)
 if not GridNav or not GridNav.GetAllTreesAroundPoint then return nil end
 local ok,near=pcall(GridNav.GetAllTreesAroundPoint,GridNav,gp,radius or 64,true)
 if not ok or type(near)~="table" then return nil end
 local best,bestD=nil,math.huge
 for _,t in ipairs(near) do
  if isValid(t) and not alreadyTracked[t] then
   local standing=(not t.IsStanding) or t:IsStanding()
   if standing then
    local d=t.GetAbsOrigin and dist2D(gp,t:GetAbsOrigin()) or 0
    if d<bestD then best=t bestD=d end
   end
  end
 end
 return best
end

local function isTreeInGridNav(gp,ent,radius)
 if not ent or not GridNav or not GridNav.GetAllTreesAroundPoint then return false end
 local ok,near=pcall(GridNav.GetAllTreesAroundPoint,GridNav,gp,radius or 72,true)
 if not ok or type(near)~="table" then return false end
 local entIdx=nil
 if ent.entindex then
  local okE,v=pcall(ent.entindex,ent)
  if okE then entIdx=v end
 end
 for _,t in ipairs(near) do
  if t==ent then return true end
  if entIdx and entIdx~=0 and t and t.entindex then
   local okT,tIdx=pcall(t.entindex,t)
   if okT and tIdx==entIdx then
    local standing=(not t.IsStanding) or t:IsStanding()
    if standing then return true end
   end
  end
 end
 return false
end

local function spawnArenaForest(ctx,world)
 ctx.forestTrees={}
 ctx.treeById={}
 local center=(ctx.manager.arena and ctx.manager.arena.center) or {x=0,y=0,z=0}
 local bounds=TreantBoss.getArenaBounds(C.forest)
 local centerVec=groundPos(center,nil)
 local heroPositions={}
 for _,h in ipairs(aliveHeroesFromWorld(world,ctx.manager.team)) do
  heroPositions[#heroPositions+1]=h.pos
 end

 local positions
 local maxZ=C.forest.maxElevationDelta or 110
 if GridNav and GridNav.IsTraversable then
  local travChecked,pathRejected,travRejected,elevRejected=0,0,0,0
  local function canWalkNoPath(p)
   local gp=groundPos(p,nil)
   if not GridNav:IsTraversable(gp) then travRejected=travRejected+1 return false end
   if GridNav.IsBlocked and GridNav:IsBlocked(gp) then travRejected=travRejected+1 return false end
   if math.abs((gp.z or 0)-(centerVec.z or 0))>maxZ then elevRejected=elevRejected+1 return false end
   return true
  end
  local canWalkStrict=function(p)
   local gp=groundPos(p,nil)
   if not GridNav:IsTraversable(gp) then travRejected=travRejected+1 return false end
   if GridNav.IsBlocked and GridNav:IsBlocked(gp) then travRejected=travRejected+1 return false end
   if math.abs((gp.z or 0)-(centerVec.z or 0))>maxZ then elevRejected=elevRejected+1 return false end
   travChecked=travChecked+1
   if GridNav.CanFindPath then
    local okPath,canPath=pcall(GridNav.CanFindPath,GridNav,centerVec,gp)
    if not okPath or not canPath then
     pathRejected=pathRejected+1
     return false
    end
   end
   return true
  end
  positions=TreantBoss.generateForestLayout(center,heroPositions,C.forest,canWalkStrict)
  local pathRejectRatio=(travChecked>0) and (pathRejected/travChecked) or 0
  if travChecked>0 and (pathRejectRatio>0.80 or (#positions==0 and pathRejected>0)) then
   print(string.format(
    "[WC][Treant] WARNING CanFindPath rejected %d/%d (%.0f%%) traversable points on profile=%s center=(%.0f,%.0f,%.0f); falling back to IsTraversable+elevation filter",
    pathRejected,travChecked,pathRejectRatio*100,tostring(bounds.profileId),
    centerVec.x or 0,centerVec.y or 0,centerVec.z or 0
   ))
   positions=TreantBoss.generateForestLayout(center,heroPositions,C.forest,canWalkNoPath)
  elseif #positions==0 then
   print(string.format(
    "[WC][Treant] WARNING forest layout empty on profile=%s center=(%.0f,%.0f,%.0f) travRejected=%d elevRejected=%d pathRejected=%d",
    tostring(bounds.profileId),centerVec.x or 0,centerVec.y or 0,centerVec.z or 0,
    travRejected,elevRejected,pathRejected
   ))
  end
 else
  positions=TreantBoss.generateForestLayout(center,heroPositions,C.forest,nil)
 end

 local createdModel,createdFallback,gridFound,failed=0,0,0,0
 local modelErrLogged,fbErrLogged=0,0
 local trackedHandles={}
 local pendingGridBind={}
 local matchR=C.forest.treeCutMatchRadius or 72
 local spawnTime=now()

 local function registerForestTree(ent,gp,p,isGridFound,isFallback,isIndexed)
  trackedHandles[ent]=true
  local idx=#ctx.forestTrees+1
  local id="treant_tree_"..idx
  local rec={
   id=id,
   entity=ent,
   pos={x=gp.x or p.x,y=gp.y or p.y,z=gp.z or p.z or 0},
   alive=true,
   enchanted=false,
   entSpawned=false,
   spawnedAt=now(),
   gridIndexed=isIndexed,
  }
  ctx.forestTrees[idx]=rec
  ctx.treeById[id]=rec
  if isGridFound then
   gridFound=gridFound+1
  elseif isFallback then
   createdFallback=createdFallback+1
  else
   createdModel=createdModel+1
  end
  return rec
 end

 for _,p in ipairs(positions) do
  local gp=groundPos(p,nil)
  local ent=nil
  local gridIndexed=false
  local foundViaGrid=false
  local usedFallback=false
  local allowFallback=(CreateTempTreeWithModel==nil)
  local deferredBind=false

  if CreateTempTreeWithModel then
   local ok,res=pcall(CreateTempTreeWithModel,gp,C.forest.treeDuration,C.assets.models.ordinaryTree)
   if not ok then
    allowFallback=true
    if modelErrLogged<5 then
     print(string.format("[WC][Treant] CreateTempTreeWithModel error at (%.0f,%.0f,%.0f): %s",gp.x or 0,gp.y or 0,gp.z or 0,tostring(res)))
     modelErrLogged=modelErrLogged+1
    end
   elseif type(res)=="table" or type(res)=="userdata" then
    if isValid(res) then
     ent=res
    end
   elseif res==nil then
    local probed=findSpawnedTreeAt(gp,trackedHandles,64)
    if probed then
     ent=probed
     foundViaGrid=true
     gridIndexed=true
    else
     -- CreateTempTreeWithModel succeeded (ok==true) but GridNav may not have indexed the tree on frame 0;
     -- defer a single 1-tick scan instead of spawning a duplicate untracked CreateTempTree.
     pendingGridBind[#pendingGridBind+1]={gp=gp,p=p}
     deferredBind=true
    end
   end
  end

  if not ent and allowFallback and CreateTempTree then
   local ok,res=pcall(CreateTempTree,gp,C.forest.treeDuration)
   if not ok then
    if fbErrLogged<5 then
     print(string.format("[WC][Treant] CreateTempTree error at (%.0f,%.0f,%.0f): %s",gp.x or 0,gp.y or 0,gp.z or 0,tostring(res)))
     fbErrLogged=fbErrLogged+1
    end
   elseif type(res)=="table" or type(res)=="userdata" then
    if isValid(res) then
     ent=res
     usedFallback=true
    end
   elseif res==nil then
    local probed=findSpawnedTreeAt(gp,trackedHandles,64)
    if probed then
     ent=probed
     foundViaGrid=true
     gridIndexed=true
    end
   end
  end

  if ent then
   if not foundViaGrid then
    gridIndexed=isTreeInGridNav(gp,ent,matchR)
   end
   local rec=registerForestTree(ent,gp,p,foundViaGrid,usedFallback,gridIndexed)
   rec.spawnedAt=spawnTime
  elseif not deferredBind then
   failed=failed+1
  end
 end

 if #pendingGridBind>0 then
  runTimer(ctx,0.05,function()
   local bound,missing=0,0
   for _,item in ipairs(pendingGridBind) do
    local probed=findSpawnedTreeAt(item.gp,trackedHandles,64)
    if probed then
     registerForestTree(probed,item.gp,item.p,true,false,true)
     bound=bound+1
    else
     missing=missing+1
    end
   end
   print(string.format(
    "[WC][Treant] deferred grid bind profile=%s pending=%d bound=%d missing=%d total=%d",
    tostring(bounds.profileId),#pendingGridBind,bound,missing,#ctx.forestTrees
   ))
   if ctx.manager and ctx.manager.events then
    ctx.manager.events:emit("treant_forest_deferred_bind",{
     profile=bounds.profileId,
     pending=#pendingGridBind,
     bound=bound,
     missing=missing,
     count=#ctx.forestTrees,
    })
   end
   return nil
  end)
 end

 print(string.format(
  "[WC][Treant] forest spawned profile=%s positions=%d createdModel=%d createdFallback=%d gridFound=%d pendingBind=%d failed=%d center=(%.0f,%.0f,%.0f)",
  tostring(bounds.profileId),#positions,createdModel,createdFallback,gridFound,#pendingGridBind,failed,
  centerVec.x or 0,centerVec.y or 0,centerVec.z or 0
 ))

 if ctx.manager and ctx.manager.events then
  ctx.manager.events:emit("treant_forest_spawned",{
   profile=bounds.profileId,
   positions=#positions,
   count=#ctx.forestTrees,
   createdModel=createdModel,
   createdFallback=createdFallback,
   gridFound=gridFound,
   pendingBind=#pendingGridBind,
   failed=failed,
  })
 end
end

local function syncCutOrdinaryTrees(ctx)
 local function scanList(list)
  for _,tr in ipairs(list or {}) do
   if tr.alive and not tr.enchanted and not tr.entSpawned then
    if tr.entity~=nil and not isTreeStillStanding(tr) then
     TreantBoss.destroyOrdinaryTree(ctx,tr,"cut_detected",nil)
    end
   end
  end
 end
 scanList(ctx.forestTrees)
 scanList(ctx.sproutTrees)
end

-- Remove all active Sprout trees silently (NO Ent spawn on boss death / arena cleanup).
local function cleanupSproutSilent(ctx,reason)
 for _,cancel in ipairs(ctx.sproutCancels or {}) do
  pcall(cancel)
 end
 ctx.sproutCancels={}
 for _,tr in ipairs(ctx.sproutTrees or {}) do
  tr.alive=false
  tr.entSpawned=true
  removeTempTreeSilent(tr)
  if ctx.treeById and tr.id then ctx.treeById[tr.id]=nil end
 end
 ctx.sproutTrees={}
end

-- Cancel active Leech Seed pulse timers and strip debuff cleanly on boss death / arena cleanup.
local function cleanupLeechSeed(ctx,reason)
 for _,rec in ipairs(ctx.leechSeedActive or {}) do
  rec.cancelled=true
  if rec.cancel then pcall(rec.cancel) end
  if isValid(rec.target) and rec.target.RemoveModifierByName then
   pcall(rec.target.RemoveModifierByName,rec.target,"modifier_wc_treant_leech_seed")
  end
 end
 ctx.leechSeedActive={}
end

-- Cast Nature's Prophet Sprout: ring of real temporary trees (isSproutTree=true, NEVER enchantable).
-- Each Sprout tree spawns EXACTLY ONE Ent via destroyOrdinaryTree either on early destroy OR expiry.
function TreantBoss.castSprout(ctx,targetOrPos)
 if not ctx or ctx.cleaned or not isAlive(ctx.boss) then return false,{} end
 local S=C.sprout
 local targetPos=nil
 if targetOrPos then
  if type(targetOrPos)=="table" and (targetOrPos.GetAbsOrigin or targetOrPos.IsAlive) then
   if not isAlive(targetOrPos) then return false,{} end
   targetPos=getPos(targetOrPos)
  else
   targetPos=targetOrPos
  end
 else
  local heroes=aliveHeroesFromWorld(ctx.manager and ctx.manager:getWorldSnapshot(false),ctx.manager and ctx.manager.team)
  if #heroes==0 then return false,{} end
  targetPos=heroes[1].pos
 end
 if not targetPos then return false,{} end

 local center=(ctx.manager and ctx.manager.arena and ctx.manager.arena.center) or {x=0,y=0,z=0}
 local dur=S.duration or 5.0
 local count=S.treeCount or 8
 local radius=S.radius or 150
 local spawnTime=now()
 local trackedHandles={}
 local spawned={}
 ctx.sproutTrees=ctx.sproutTrees or {}
 ctx.treeById=ctx.treeById or {}
 ctx.sproutCancels=ctx.sproutCancels or {}
 ctx.sproutSeq=(ctx.sproutSeq or 0)+1
 local castId=ctx.sproutSeq

 if ctx.boss.FaceTowards then ctx.boss:FaceTowards(toVector(targetPos)) end
 if ctx.boss.StartGesture then pcall(function() ctx.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
 playSound(C.assets.sounds.sproutCast,ctx.boss,targetPos)
 popParticle(C.assets.particles.sproutRing,groundPos(targetPos,nil),nil,radius)

 for i=1,count do
  local ang=(i-1)*(math.pi*2/count)
  local raw={x=(targetPos.x or 0)+math.cos(ang)*radius,y=(targetPos.y or 0)+math.sin(ang)*radius,z=targetPos.z or 0}
  local clamped=(ArenaCfg and ArenaCfg.clampPointToCourt) and ArenaCfg.clampPointToCourt(center,raw) or raw
  local gp=groundPos(clamped,nil)
  local ent=nil
  local gridIndexed=false

  if CreateTempTreeWithModel then
   local ok,res=pcall(CreateTempTreeWithModel,gp,dur,C.assets.models.ordinaryTree)
   if ok and (type(res)=="table" or type(res)=="userdata") and isValid(res) then
    ent=res
   elseif ok and res==nil then
    local probed=findSpawnedTreeAt(gp,trackedHandles,64)
    if probed then ent=probed; gridIndexed=true end
   end
  end
  if not ent and CreateTempTree then
   local ok,res=pcall(CreateTempTree,gp,dur)
   if ok and (type(res)=="table" or type(res)=="userdata") and isValid(res) then
    ent=res
   elseif ok and res==nil then
    local probed=findSpawnedTreeAt(gp,trackedHandles,64)
    if probed then ent=probed; gridIndexed=true end
   end
  end

  if ent then
   trackedHandles[ent]=true
   if not gridIndexed then gridIndexed=isTreeInGridNav(gp,ent,C.forest.treeCutMatchRadius or 72) end
  end

  local id="treant_sprout_"..tostring(castId).."_"..tostring(i)
  local rec={
   id=id,
   entity=ent,
   pos={x=gp.x or raw.x,y=gp.y or raw.y,z=gp.z or raw.z or 0},
   alive=true,
   enchanted=false,
   isSproutTree=true, -- STRICTLY non-enchantable per Dec 28 Design (§3.2)!
   entSpawned=false,
   spawnedAt=spawnTime,
   expiresAt=spawnTime+dur,
   gridIndexed=gridIndexed,
  }
  ctx.sproutTrees[#ctx.sproutTrees+1]=rec
  ctx.treeById[id]=rec
  spawned[#spawned+1]=rec
 end

 local cancelExpire=runTimer(ctx,dur,function()
  if ctx.cleaned or not isAlive(ctx.boss) then
   for _,tr in ipairs(spawned) do
    tr.alive=false
    tr.entSpawned=true
    removeTempTreeSilent(tr)
   end
   return nil
  end
  for _,tr in ipairs(spawned) do
   if tr.alive and not tr.entSpawned then
    TreantBoss.destroyOrdinaryTree(ctx,tr,"sprout_expired",nil)
   end
  end
  return nil
 end)
 ctx.sproutCancels[#ctx.sproutCancels+1]=cancelExpire

 if ctx.manager and ctx.manager.events then
  ctx.manager.events:emit("treant_sprout_cast",{
   castId=castId,
   count=#spawned,
   radius=radius,
   duration=dur,
   pos=targetPos,
  })
 end
 return #spawned>0,spawned
end

-- Cast Leech Seed on a target hero: debuff carrier pulses damage and heals Treant & living Ents
-- inside the hero's MOVING radius (never anchored to cast point or Treant!).
function TreantBoss.castLeechSeed(ctx,target)
 if not ctx or ctx.cleaned or not isAlive(ctx.boss) then return false end
 local L=C.leechSeed
 if not target then
  local heroes=aliveHeroesFromWorld(ctx.manager and ctx.manager:getWorldSnapshot(false),ctx.manager and ctx.manager.team)
  if #heroes==0 then return false end
  table.sort(heroes,function(a,b) return dist2D(getPos(ctx.boss),a.pos)<dist2D(getPos(ctx.boss),b.pos) end)
  target=heroes[1].entity
 end
 if not isAlive(target) then return false end

 local dur=L.duration or 6.0
 local interval=L.tickInterval or 1.0
 local radius=L.radius or 500
 local pulseDmg=L.pulseDamage or 55
 local healAmt=L.healAmount or 180
 local totalPulses=math.max(1,math.floor(dur/interval+0.5))

 if ctx.boss.FaceTowards then ctx.boss:FaceTowards(toVector(getPos(target))) end
 if ctx.boss.StartGesture then pcall(function() ctx.boss:StartGesture(ACT_DOTA_CAST_ABILITY_2) end) end
 playSound(C.assets.sounds.leechSeedCast,ctx.boss,getPos(target))
 if target.AddNewModifier then
  target:AddNewModifier(ctx.boss,nil,"modifier_wc_treant_leech_seed",{duration=dur})
 end

 local rec={target=target,cancelled=false,cancel=nil,pulsesFired=0}
 ctx.leechSeedActive=ctx.leechSeedActive or {}
 ctx.leechSeedActive[#ctx.leechSeedActive+1]=rec

 local function healUnit(u,amt)
  if not isAlive(u) or amt<=0 then return false end
  if u.Heal then
   pcall(u.Heal,u,amt,ctx.boss)
   return true
  elseif u.GetHealth and u.GetMaxHealth and u.SetHealth then
   local cur=u:GetHealth() or 0
   local mx=u:GetMaxHealth() or cur
   u:SetHealth(math.min(mx,cur+amt))
   return true
  end
  return false
 end

 local function removeRec()
  for i=#(ctx.leechSeedActive or {}),1,-1 do
   if ctx.leechSeedActive[i]==rec then table.remove(ctx.leechSeedActive,i) end
  end
 end

 rec.cancel=runTimer(ctx,interval,function()
  if rec.cancelled or ctx.cleaned or not isAlive(ctx.boss) or not isAlive(target) then
   removeRec()
   return nil
  end
  if target.HasModifier and not target:HasModifier("modifier_wc_treant_leech_seed") then
   removeRec()
   return nil
  end
  rec.pulsesFired=rec.pulsesFired+1
  -- Always sample the moving carrier's CURRENT position!
  local heroPos=getPos(target)
  if ParticleManager then
   local fx=ParticleManager:CreateParticle(C.assets.particles.leechSeed,PATTACH_ABSORIGIN_FOLLOW,target)
   if fx then
    local hv=toVector(heroPos)
    ParticleManager:SetParticleControl(fx,0,hv)
    ParticleManager:SetParticleControl(fx,1,toVector(getPos(ctx.boss)))
    ParticleManager:SetParticleControl(fx,5,hv)
    ParticleManager:ReleaseParticleIndex(fx)
   end
  end
  playSound(C.assets.sounds.leechSeedTarget,target,heroPos)
  if ApplyDamage then
   ApplyDamage({
    victim=target,
    attacker=ctx.boss,
    damage=pulseDmg,
    damage_type=DAMAGE_TYPE_MAGICAL,
   })
  end
  TreantBoss.syncLivingEnts(ctx)
  local healedBoss=false
  if isAlive(ctx.boss) and dist2D(getPos(ctx.boss),heroPos)<=radius then
   healedBoss=healUnit(ctx.boss,healAmt)
  end
  local healedEnts=0
  for _,entRec in ipairs(ctx.livingEnts or {}) do
   if isAlive(entRec.entity) and dist2D(getPos(entRec.entity),heroPos)<=radius then
    if healUnit(entRec.entity,healAmt) then healedEnts=healedEnts+1 end
   end
  end
  if ctx.manager and ctx.manager.events then
   ctx.manager.events:emit("treant_leech_seed_pulse",{
    target=target,
    pos=heroPos,
    radius=radius,
    pulse=rec.pulsesFired,
    healedBoss=healedBoss,
    healedEnts=healedEnts,
    healAmount=healAmt,
   })
  end
  if rec.pulsesFired>=totalPulses then
   if isValid(target) and target.RemoveModifierByName then
    pcall(target.RemoveModifierByName,target,"modifier_wc_treant_leech_seed")
   end
   removeRec()
   return nil
  end
  return interval
 end)
 if ctx.manager and ctx.manager.events then
  ctx.manager.events:emit("treant_leech_seed_cast",{
   target=target,
   duration=dur,
   radius=radius,
   tickInterval=interval,
  })
 end
 return true
end

-- Native-style tree-dependent Nature's Guise state machine.
-- CP note: treant_naturesguise_cast.vpcf / treant_naturesguise_pulse.vpcf CP1 scale & attachments are unverified in patch 7052 (L3/L4 open).
local function ensureGuiseState(ctx)
 if not ctx.guiseState then
  ctx.guiseState={
   active=false,
   fadeStartedAt=nil,
   outOfTreeSince=nil,
   lastPulseAt=nil,
   lockoutUntil=0,
  }
 end
 return ctx.guiseState
end

local function emitGuisePulse(ctx,curTime)
 local boss=ctx.boss
 if not isValid(boss) then return end
 replaceTrackedFx(ctx,"guisePulseFx",createUnitOriginParticle(C.assets.particles.guisePulse,boss,getPos(boss)))
 local gs=ensureGuiseState(ctx)
 gs.lastPulseAt=curTime
end

local function enterNaturesGuise(ctx,curTime,nearTree,playSoundFlag)
 local boss=ctx.boss
 if not isValid(boss) or not isAlive(boss) then return false end
 local gs=ensureGuiseState(ctx)
 if gs.active then return true end
 gs.active=true
 gs.fadeStartedAt=nil
 gs.outOfTreeSince=nil
 gs.lastPulseAt=curTime
 if boss.AddNewModifier then
  boss:AddNewModifier(boss,nil,"modifier_wc_treant_guise",{})
 end
 local radius=C.ambush.guiseTreeRadius or 265
 replaceTrackedFx(ctx,"guiseFx",createUnitOriginParticle(C.assets.particles.guiseCast,boss,getPos(boss)))
 emitGuisePulse(ctx,curTime)
 if playSoundFlag~=false then
  playSound(C.assets.sounds.guise,boss,getPos(boss))
 end
 if ctx.manager and ctx.manager.events then
  ctx.manager.events:emit("treant_guise_entered",{
   treeId=nearTree and nearTree.id or nil,
   radius=radius,
  })
 end
 return true
end

function TreantBoss.breakNaturesGuise(ctx,reason,lockoutSec)
 local gs=ensureGuiseState(ctx)
 local wasActive=gs.active
 gs.active=false
 gs.fadeStartedAt=nil
 gs.outOfTreeSince=nil
 gs.lastPulseAt=nil
 if lockoutSec and lockoutSec>0 then
  gs.lockoutUntil=math.max(gs.lockoutUntil or 0,now()+lockoutSec)
 end
 if ctx.guiseFx then
  releaseFx(ctx,ctx.guiseFx)
  ctx.guiseFx=nil
 end
 if ctx.guisePulseFx then
  releaseFx(ctx,ctx.guisePulseFx)
  ctx.guisePulseFx=nil
 end
 local boss=ctx.boss
 if isValid(boss) and boss.RemoveModifierByName then
  boss:RemoveModifierByName("modifier_wc_treant_guise")
 end
 if wasActive and ctx.manager and ctx.manager.events then
  ctx.manager.events:emit("treant_guise_broken",{reason=reason or "broken"})
 end
 return wasActive
end

function TreantBoss.updateNaturesGuise(ctx,curTime)
 local t=curTime or now()
 local gs=ensureGuiseState(ctx)
 local boss=ctx.boss
 if ctx.cleaned or not isAlive(boss) then
  TreantBoss.breakNaturesGuise(ctx,"boss_dead",0)
  return false
 end
 local disabled=(boss.IsStunned and boss:IsStunned())
  or (boss.IsHexed and boss:IsHexed())
  or boss.wcEnchantCasting
  or boss.wcAmbushWindup
  or (t<(gs.lockoutUntil or 0))
 if disabled then
  TreantBoss.breakNaturesGuise(ctx,"interrupted",0)
  return false
 end

 local radius=C.ambush.guiseTreeRadius or 265
 local fadeDelay=C.ambush.guiseFadeDelay or 1.0
 local graceDur=C.ambush.guiseGraceDuration or 1.0
 local pulseInt=C.ambush.guisePulseInterval or 2.0
 local liveTrees=TreantBoss.getAllLiveTrees(ctx)
 local underCover,nearTree=TreantBoss.isUnderTreeCover(getPos(boss),liveTrees,radius)

 if gs.active then
  if underCover then
   gs.outOfTreeSince=nil
   if not gs.lastPulseAt or (t-gs.lastPulseAt)>=pulseInt then
    emitGuisePulse(ctx,t)
   end
   return true
  end
  if not gs.outOfTreeSince then
   gs.outOfTreeSince=t
   if ctx.manager and ctx.manager.events then
    ctx.manager.events:emit("treant_guise_grace_started",{graceDuration=graceDur})
   end
  end
  if (t-gs.outOfTreeSince)>=graceDur then
   TreantBoss.breakNaturesGuise(ctx,"no_nearby_tree",0)
   return false
  end
  return true
 end

 if underCover then
  if not gs.fadeStartedAt then
   gs.fadeStartedAt=t
  end
  if (t-gs.fadeStartedAt)>=fadeDelay then
   return enterNaturesGuise(ctx,t,nearTree,true)
  end
 else
  gs.fadeStartedAt=nil
 end
 return false
end

local function endAmbush(ctx,reason)
 local boss=ctx.boss
 if ctx.ambushCancel then
  pcall(ctx.ambushCancel)
  ctx.ambushCancel=nil
 end
 if ctx.ambushStrikeCancel then
  pcall(ctx.ambushStrikeCancel)
  ctx.ambushStrikeCancel=nil
 end
 if ctx.ambushTelegraphFx then
  releaseFx(ctx,ctx.ambushTelegraphFx)
  ctx.ambushTelegraphFx=nil
 end
 ctx.ambushState=nil
 if isValid(boss) then
  boss.wcBusy=false
  boss.wcAmbushWindup=false
 end
 local lockout=(reason=="ambush_strike" or reason=="ambush_dodged") and C.ambush.recoveryDuration or 0
 TreantBoss.breakNaturesGuise(ctx,reason or "ambush_ended",lockout)
 if ctx.manager and ctx.manager.bosses then
  local b=ctx.manager.bosses:getBoss(C.boss.id)
  if b and b.phase=="ambush" then
   ctx.manager.bosses:setPhase(C.boss.id,"prowl",reason or "ambush_ended")
  end
  if b and b.activeAttack and b.activeAttack.id=="ambush" then
   ctx.manager.bosses:finishAttack(C.boss.id,"ambush")
  end
  if lockout>0 then
   ctx.manager.bosses:setWindow(C.boss.id,{kind="recovery",duration=lockout})
  end
 end
end

local function executeAmbush(ctx,bossState,hint,world)
 local boss=ctx.boss
 if not isAlive(boss) then
  ctx.manager.bosses:finishAttack(C.boss.id,"ambush")
  return
 end
 syncCutOrdinaryTrees(ctx)
 local liveTrees=TreantBoss.getAllLiveTrees(ctx)
 local guiseRadius=C.ambush.guiseTreeRadius or 265
 local underCover,coverTree=TreantBoss.isUnderTreeCover(getPos(boss),liveTrees,guiseRadius)
 if not underCover then
  ctx.manager.events:emit("treant_ambush_aborted",{reason="no_nearby_tree"})
  ctx.manager.bosses:finishAttack(C.boss.id,"ambush")
  return
 end
 local heroes=aliveHeroesFromWorld(world,ctx.manager.team)
 local plan=TreantBoss.selectAmbushTarget(getPos(boss),heroes,liveTrees,C.ambush,hint)
 if not plan then
  ctx.manager.events:emit("treant_ambush_aborted",{reason="no_reachable_target"})
  ctx.manager.bosses:finishAttack(C.boss.id,"ambush")
  return
 end

 ctx.manager.bosses:setPhase(C.boss.id,"ambush","ambush_started")
 boss.wcBusy=true
 boss.wcAmbushWindup=false
 enterNaturesGuise(ctx,now(),coverTree,true)

 local startedAt=now()
 local state={
  target=plan.entity,
  waypoints=plan.path.waypoints or {},
  wpIndex=1,
  startedAt=startedAt,
 }
 ctx.ambushState=state

 ctx.manager.events:emit("treant_ambush_started",{
  target=plan.entity,
  targetHp=plan.hp,
  waypointCount=#state.waypoints,
 })

 ctx.ambushCancel=runTimer(ctx,C.ambush.thinkInterval,function()
  if ctx.cleaned or not isAlive(boss) then
   endAmbush(ctx,"boss_dead")
   return nil
  end
  if boss.IsStunned and boss:IsStunned() or (boss.IsHexed and boss:IsHexed()) then
   ctx.manager.events:emit("treant_ambush_aborted",{reason="interrupted"})
   endAmbush(ctx,"interrupted")
   return nil
  end
  if now()-state.startedAt>=C.ambush.maxStalkDuration then
   ctx.manager.events:emit("treant_ambush_aborted",{reason="timeout"})
   endAmbush(ctx,"timeout")
   return nil
  end

  syncCutOrdinaryTrees(ctx)
  -- Respect Nature's Guise proximity + grace timer; if all nearby trees were cut, reveal & abort!
  if not TreantBoss.updateNaturesGuise(ctx,now()) then
   ctx.manager.events:emit("treant_ambush_aborted",{reason="exposed_by_tree_cut"})
   endAmbush(ctx,"exposed_by_tree_cut")
   return nil
  end

  local bPos=getPos(boss)
  local freshTrees=TreantBoss.getAllLiveTrees(ctx)

  -- Revalidate stealth reachability (adapts if trees were cut or hero moved away)
  local freshSnap=ctx.manager:getWorldSnapshot(false)
  local liveHeroes=aliveHeroesFromWorld(freshSnap,ctx.manager.team)
  local nextPlan=TreantBoss.selectAmbushTarget(bPos,liveHeroes,freshTrees,C.ambush,nil)
  if not nextPlan then
   ctx.manager.events:emit("treant_ambush_aborted",{reason="route_broken"})
   endAmbush(ctx,"route_broken")
   return nil
  end
  state.target=nextPlan.entity
  state.waypoints=nextPlan.path.waypoints or {}
  state.wpIndex=1

  local tPos=getPos(state.target)
  local dTarget=dist2D(bPos,tPos)
  if dTarget<=C.ambush.strikeRange then
   -- Stop, face target, reveal, and play synced windup animation before applying root + damage
   local strikeTarget=state.target
   local strikeOrigin=groundPos(bPos,boss)
   local strikeRadius=C.ambush.strikeHitRadius or 320
   if boss.Stop then boss:Stop() end
   if boss.FaceTowards then boss:FaceTowards(toVector(tPos)) end
   boss.wcAmbushWindup=true
   TreantBoss.breakNaturesGuise(ctx,"ambush_strike_windup",C.ambush.recoveryDuration)
   if boss.StartGesture then pcall(function() boss:StartGesture(ACT_DOTA_ATTACK) end) end
   replaceTrackedFx(ctx,"ambushTelegraphFx",createParticle(C.assets.particles.telegraphRing,strikeOrigin,nil,strikeRadius))
   ctx.ambushCancel=nil
   ctx.ambushStrikeCancel=runTimer(ctx,C.ambush.strikeWindup or 0.5,function()
    if ctx.ambushTelegraphFx then releaseFx(ctx,ctx.ambushTelegraphFx) ctx.ambushTelegraphFx=nil end
    boss.wcAmbushWindup=false
    if ctx.cleaned or not isAlive(boss) or (boss.IsStunned and boss:IsStunned()) or (boss.IsHexed and boss:IsHexed()) then
     endAmbush(ctx,"interrupted")
     return nil
    end
    local hit=false
    if isAlive(strikeTarget) then
     local curTargetPos=getPos(strikeTarget)
     if dist2D(strikeOrigin,curTargetPos)<=strikeRadius then
      hit=true
      playSound(C.assets.sounds.ambushStrike,boss,curTargetPos)
      popParticle(C.assets.particles.ambushRoot,curTargetPos,strikeTarget,180)
      if ApplyDamage then
       ApplyDamage({
        victim=strikeTarget,
        attacker=boss,
        damage=C.ambush.strikeDamage,
        damage_type=DAMAGE_TYPE_MAGICAL,
       })
      end
      if isAlive(strikeTarget) and strikeTarget.AddNewModifier and isValid(boss) then
       strikeTarget:AddNewModifier(boss,nil,"modifier_wc_treant_ambush_root",{duration=C.ambush.rootDuration})
      end
      ctx.manager.events:emit("treant_ambush_strike",{
       target=strikeTarget,
       damage=C.ambush.strikeDamage,
       rootDuration=C.ambush.rootDuration,
      })
     else
      ctx.manager.events:emit("treant_ambush_dodged",{target=strikeTarget})
     end
    end
    endAmbush(ctx,hit and "ambush_strike" or "ambush_dodged")
    return nil
   end,function(wasCancelled)
    if wasCancelled then
     if ctx.ambushTelegraphFx then
      releaseFx(ctx,ctx.ambushTelegraphFx)
      ctx.ambushTelegraphFx=nil
     end
     if isValid(boss) then boss.wcAmbushWindup=false end
    end
   end)
   return nil
  end

  -- Advance physically along tree-cover waypoints toward the target (no teleport!)
  local moveDest=tPos
  if #state.waypoints>0 then
   local wp=state.waypoints[state.wpIndex]
   while wp and dist2D(bPos,wp)<120 and state.wpIndex<#state.waypoints do
    state.wpIndex=state.wpIndex+1
    wp=state.waypoints[state.wpIndex]
   end
   if wp and dist2D(bPos,wp)>=120 then
    moveDest=wp
   end
  end
  if boss.MoveToPosition then
   local center=(ctx.manager and ctx.manager.arena and ctx.manager.arena.center) or {x=0,y=0,z=0}
   local clampedDest=(ArenaCfg and ArenaCfg.clampPointToCourt) and ArenaCfg.clampPointToCourt(center,moveDest) or moveDest
   boss:MoveToPosition(groundPos(clampedDest,boss))
  end
  return C.ambush.thinkInterval
 end,function(wasCancelled)
  if wasCancelled and isValid(boss) then
   boss.wcBusy=false
   boss.wcAmbushWindup=false
   TreantBoss.breakNaturesGuise(ctx,"ambush_cancelled",0)
  end
 end)
end

-- Spawn a Nature's Grasp vine line from an alive Enchanted Tree toward a hero.
local function launchVineFromTree(ctx,et,world)
 if ctx.cleaned or not et.alive or not isAlive(ctx.boss) then return end
 local heroes=aliveHeroesFromWorld(world,ctx.manager.team)
 if #heroes==0 then return end

 -- Cycle targets deterministically across enchanted trees so all players feel pressure
 et.vineShot=(et.vineShot or 0)+1
 table.sort(heroes,function(a,b) return dist2D(et.pos,a.pos)<dist2D(et.pos,b.pos) end)
 local chosen=heroes[1+((et.vineShot-1)%#heroes)]
 local dir=flatDir(et.pos,chosen.pos)
 local startPos=groundPos({x=et.pos.x+dir.x*60,y=et.pos.y+dir.y*60,z=et.pos.z},nil)
 local endPos=groundPos({
  x=et.pos.x+dir.x*(C.enchanted.vineLength+60),
  y=et.pos.y+dir.y*(C.enchanted.vineLength+60),
  z=et.pos.z,
 },nil)

 local t0=now()
 local activeAt=t0+C.enchanted.vineTelegraph
 local expiresAt=activeAt+C.enchanted.vineDuration
 local halfW=C.enchanted.vineWidth*0.5

 local teleFx={}
 local function clearTeleFx()
  for i=1,#teleFx do releaseFx(ctx,teleFx[i]) end
  teleFx={}
 end
 -- Telegraph segment markers along the line (exact match with pointToSegmentDist2D <= halfW)
 local steps=math.max(3,math.floor(C.enchanted.vineLength/180))
 for s=0,steps do
  local f=s/steps
  local sp=groundPos({
   x=startPos.x+(endPos.x-startPos.x)*f,
   y=startPos.y+(endPos.y-startPos.y)*f,
   z=startPos.z,
  },nil)
  local fx=trackFx(ctx,createParticle(C.assets.particles.telegraphRing,sp,nil,halfW))
  if fx then
   teleFx[#teleFx+1]=fx
  end
 end
 playSound(C.assets.sounds.vineCast,et.entity,et.pos)

 local vineId="treant_vine_"..tostring(ctx.vineSeq)
 ctx.vineSeq=ctx.vineSeq+1
 local hz=ctx.manager:registerHazard({
  id=vineId,
  kind="natures_grasp_vine",
  shape="line",
  pos={x=startPos.x,y=startPos.y,z=startPos.z},
  endPos={x=endPos.x,y=endPos.y,z=endPos.z},
  width=C.enchanted.vineWidth,
  radius=halfW,
  owner=ctx.boss,
  createdAt=t0,
  expiresAt=expiresAt,
  dps=C.enchanted.vineDps,
  severity=2,
  telegraph=true,
  tags={"boss_treant","natures_grasp"},
  particles={},
  meta={treeId=et.id},
 })

 local vineFx={}
 local activated=false
 local tickDmg=C.enchanted.vineDps*C.enchanted.vineTickInterval

 runTimer(ctx,C.enchanted.vineTelegraph,function()
  if ctx.cleaned or not isAlive(ctx.boss) then return nil end
  local cur=now()
  if cur>=expiresAt then return nil end
  if not activated then
   activated=true
   clearTeleFx()
   if hz then
    ctx.manager.objects:updateHazard(vineId,{telegraph=false})
   end
   for s=0,steps do
    local f=s/steps
    local sp=groundPos({
     x=startPos.x+(endPos.x-startPos.x)*f,
     y=startPos.y+(endPos.y-startPos.y)*f,
     z=startPos.z,
    },nil)
    local fx=trackFx(ctx,createParticle(C.assets.particles.vineLine,sp,nil,halfW))
    if fx then
     vineFx[#vineFx+1]=fx
    end
   end
  end

  local live=aliveHeroesFromWorld(ctx.manager:getWorldSnapshot(false),ctx.manager.team)
  for _,h in ipairs(live) do
   if not isAlive(ctx.boss) then return nil end
   if TreantBoss.pointToSegmentDist2D(h.pos,startPos,endPos)<=halfW then
    if ApplyDamage then
     ApplyDamage({
      victim=h.entity,
      attacker=ctx.boss,
      damage=tickDmg,
      damage_type=DAMAGE_TYPE_MAGICAL,
     })
    end
    if isAlive(h.entity) and h.entity.AddNewModifier and isValid(ctx.boss) then
     h.entity:AddNewModifier(ctx.boss,nil,"modifier_wc_treant_vine_slow",{duration=C.enchanted.vineTickInterval+0.2})
    end
   end
  end
  return C.enchanted.vineTickInterval
 end,function()
  clearTeleFx()
  for i=1,#vineFx do releaseFx(ctx,vineFx[i]) end
  vineFx={}
  if hz and ctx.manager and ctx.manager.objects then
   ctx.manager:removeHazard(vineId,"vine_ended")
  end
 end)
end

local function clearEnchantCastTelegraphs(ctx)
 if ctx.enchantCastCancel then
  pcall(ctx.enchantCastCancel)
  ctx.enchantCastCancel=nil
 end
 for i=1,#(ctx.enchantCastFx or {}) do
  releaseFx(ctx,ctx.enchantCastFx[i])
 end
 ctx.enchantCastFx={}
 if isValid(ctx.boss) and ctx.boss.wcEnchantCasting then
  ctx.boss.wcEnchantCasting=false
  ctx.boss.wcBusy=false
 end
end

local function endEnchantedPhase(ctx,reason)
 if ctx.endingEnchanted then return end
 ctx.endingEnchanted=true
 clearEnchantCastTelegraphs(ctx)
 if ctx.enchantedTimerCancel then
  pcall(ctx.enchantedTimerCancel)
  ctx.enchantedTimerCancel=nil
 end
 -- Destroy any remaining enchanted trees cleanly (if ending by timeout / boss death / abort)
 local ids={}
 for id,et in pairs(ctx.enchantedTrees or {}) do
  if et.alive then ids[#ids+1]=id end
 end
 for i=1,#ids do
  local et=ctx.enchantedTrees[ids[i]]
  if et then
   et.suppressEnt=true
   pcall(ctx.manager.destroyObject,ctx.manager,ids[i],reason or "phase_ended",nil)
   if et.trackedParticles and #et.trackedParticles>0 then
    for j=1,#et.trackedParticles do
     releaseFx(ctx,et.trackedParticles[j])
    end
    et.trackedParticles={}
    et.tetherFx=nil
    et.eyesFx=nil
   end
  end
 end
 ctx.enchantedTrees={}
 TreantBoss.syncLivingArmor(ctx)

 if ctx.manager and ctx.manager.bosses then
  local b=ctx.manager.bosses:getBoss(C.boss.id)
  if b and b.phase=="enchanted_grove" then
   ctx.manager.bosses:setPhase(C.boss.id,"prowl",reason or "enchanted_phase_ended")
  end
  -- Full cooldown starts when the enchanted phase ends (never instant replacement!)
  ctx.manager.bosses:setPatternCooldown(C.boss.id,"enchant_trees",C.enchanted.cooldown)
 end
 ctx.endingEnchanted=false
end

local function executeEnchantTrees(ctx,bossState,hint,world)
 local boss=ctx.boss
 if not isAlive(boss) then
  ctx.manager.bosses:finishAttack(C.boss.id,"enchant_trees")
  return
 end
 syncCutOrdinaryTrees(ctx)
 local chosen=TreantBoss.selectEnchantedTrees(ctx.forestTrees,C.enchanted.treeCount,C.enchanted)
 if #chosen==0 then
  print("[WC][Treant] enchant skipped: no live ordinary trees remain")
  ctx.manager.events:emit("treant_enchant_skipped",{reason="no_ordinary_trees"})
  ctx.manager.bosses:finishAttack(C.boss.id,"enchant_trees")
  return
 end

 ctx.manager.bosses:setPhase(C.boss.id,"enchanted_grove","enchant_trees_cast_started")
 ctx.enchantedTrees={}
 boss.wcBusy=true
 boss.wcEnchantCasting=true
 TreantBoss.breakNaturesGuise(ctx,"enchant_cast",0)
 if boss.Stop then boss:Stop() end
 if boss.StartGesture then pcall(function() boss:StartGesture(ACT_DOTA_CAST_ABILITY_4) end) end
 playSound(C.assets.sounds.enchantCast,boss,getPos(boss))
 popParticle(C.assets.particles.enchantAura,getPos(boss),boss,360)

 -- Readable windup telegraph on the chosen standing ordinary trees before transformation
 ctx.enchantCastFx={}
 for _,tr in ipairs(chosen) do
  local fx=trackFx(ctx,createParticle(C.assets.particles.telegraphRing,groundPos(tr.pos,nil),nil,160))
  if fx then ctx.enchantCastFx[#ctx.enchantCastFx+1]=fx end
 end

 ctx.enchantCastCancel=runTimer(ctx,C.enchanted.castDuration or 1.2,function()
  ctx.enchantCastCancel=nil
  for i=1,#(ctx.enchantCastFx or {}) do releaseFx(ctx,ctx.enchantCastFx[i]) end
  ctx.enchantCastFx={}
  if isValid(boss) then
   boss.wcEnchantCasting=false
   boss.wcBusy=false
  end
  if ctx.cleaned or not isAlive(boss) then
   endEnchantedPhase(ctx,"cast_interrupted")
   return nil
  end

  syncCutOrdinaryTrees(ctx)
  local spawnedCount=0
  for idx,tr in ipairs(chosen) do
   if TreantBoss.canEnchantTree(tr) then
    -- Convert existing ordinary tree in-place to holiday Frostivus tree WITHOUT triggering ordinary-tree Ent spawn
    local exactPos={x=tr.pos.x,y=tr.pos.y,z=tr.pos.z or 0}
    tr.enchanted=true
    removeTempTreeSilent(tr)

    local pos=groundPos(exactPos,nil)
    local unit=nil
    if CreateUnitByName then
     unit=CreateUnitByName("npc_winter_enchanted_tree",pos,false,nil,nil,DOTA_TEAM_BADGUYS)
    end
    if isValid(unit) then
     if unit.SetOriginalModel then pcall(unit.SetOriginalModel,unit,C.assets.models.enchantedTree) end
     if unit.SetModel then pcall(unit.SetModel,unit,C.assets.models.enchantedTree) end
    end
    local objId="treant_enchanted_"..tostring(ctx.enchantSeq)
    ctx.enchantSeq=ctx.enchantSeq+1
    spawnedCount=spawnedCount+1

    -- Single-owner FX tracked through EncounterManager (obj.particles stays empty to prevent double-release).
    -- CP note: treant_eyesintheforest.vpcf CP0/CP1 scaling & visuals are unverified in patch 7052 (L3/L4 open).
    local trackedParticles={}
    local auraFx=trackFx(ctx,createParticle(C.assets.particles.enchantAura,pos,unit,155))
    if auraFx then trackedParticles[#trackedParticles+1]=auraFx end
    local eyesFx=trackFx(ctx,createParticle(C.assets.particles.enchantEyes,pos,unit,155))
    if eyesFx then trackedParticles[#trackedParticles+1]=eyesFx end
    local tetherFx=trackFx(ctx,createParticle(C.assets.particles.tether,pos,nil,nil))
    if tetherFx and ParticleManager then
     local treeVec=toVector(pos)
     ParticleManager:SetParticleControl(tetherFx,0,treeVec)
     ParticleManager:SetParticleControl(tetherFx,1,toVector(getPos(boss)))
     -- Patch-7052 treant_leech_seed.vpcf binds CP5 to C_INIT_CreateWithinSphere & C_OP_ConstrainDistanceToPath start.
     ParticleManager:SetParticleControl(tetherFx,5,treeVec)
     trackedParticles[#trackedParticles+1]=tetherFx
    end

    local et={
     id=objId,
     treeRec=tr,
     treeReplaced=tr.id,
     model=C.assets.models.enchantedTree,
     entity=unit,
     pos={x=pos.x or exactPos.x,y=pos.y or exactPos.y,z=pos.z or exactPos.z},
     alive=true,
     tetherFx=tetherFx,
     eyesFx=eyesFx,
     trackedParticles=trackedParticles,
     vineShot=idx-1,
     suppressEnt=false,
    }
    ctx.enchantedTrees[objId]=et

    if isValid(unit) then
     if unit.SetBaseMaxHealth then unit:SetBaseMaxHealth(C.enchanted.hitSegments) end
     if unit.SetMaxHealth then unit:SetMaxHealth(C.enchanted.hitSegments) end
     if unit.SetHealth then unit:SetHealth(C.enchanted.hitSegments) end
     unit.wcOnSegmentHit=function(attacker)
      TreantBoss.onEnchantedTreeHit(ctx,objId,attacker)
     end
     if unit.AddNewModifier then
      unit:AddNewModifier(boss,nil,"modifier_wc_treant_enchanted_tree",{})
     end
    end

    ctx.manager:registerObject({
     id=objId,
     kind="enchanted_tree",
     tag="tree",
     entity=unit,
     pos=et.pos,
     radius=120,
     segments=C.enchanted.hitSegments,
     maxSegments=C.enchanted.hitSegments,
     targetable=true,
     destructible=true,
     state="enchanted",
     owner=boss,
     particles={},
     cleanupEntity=true,
     meta={treeId=tr.id,slot=idx,model=C.assets.models.enchantedTree},
     onDestroy=function(obj,reason,killer)
      et.alive=false
      tr.alive=false
      tr.enchanted=false
      for i=1,#(et.trackedParticles or {}) do
       releaseFx(ctx,et.trackedParticles[i])
      end
      et.trackedParticles={}
      et.tetherFx=nil
      et.eyesFx=nil
      playSound(C.assets.sounds.enchantDestroy,nil,et.pos)
      TreantBoss.syncLivingArmor(ctx)
      if C.enchanted.spawnRegularEntOnDestroy and not et.suppressEnt and reason=="destroyed" and not ctx.cleaned then
       local entPos=groundPos(et.pos,nil)
       local ent=ctx.manager:spawnUnit("treant_ent",entPos,{
        category="ordinary",
        role="ent",
        tags={"boss_treant","ent"},
        limits={perKindCap={treant_ent=C.encounter.maxEnts}},
        mockSpawner=ctx.mockEntSpawner,
       })
       if ent then
        configureLivingEnt(ctx,ent,entPos)
        playSound(C.assets.sounds.treeBreak,ent,entPos)
       end
      end
      if not ctx.cleaned and TreantBoss.countActiveEnchantedTrees(ctx)==0 then
       endEnchantedPhase(ctx,"all_enchanted_trees_destroyed")
      end
     end,
    })
   end
  end

  if spawnedCount==0 then
   print("[WC][Treant] enchant skipped: all chosen trees were cut during cast")
   ctx.manager.events:emit("treant_enchant_skipped",{reason="trees_cut_during_cast"})
   endEnchantedPhase(ctx,"trees_cut_during_cast")
   return nil
  end

  TreantBoss.syncLivingArmor(ctx)
  ctx.manager.events:emit("treant_enchanted_trees_created",{
   count=TreantBoss.countActiveEnchantedTrees(ctx),
   block=ctx.livingArmorBlock,
  })

  local maxDur=C.enchanted.phaseMaxDuration
  local phaseEndAt=(type(maxDur)=="number" and maxDur>0) and (now()+maxDur) or nil
  local nextVineAt=now()+C.enchanted.vineInterval

  ctx.enchantedTimerCancel=runTimer(ctx,0.25,function()
   if ctx.cleaned or not isAlive(boss) then
    endEnchantedPhase(ctx,"boss_dead")
    return nil
   end
   if TreantBoss.countActiveEnchantedTrees(ctx)==0 then
    endEnchantedPhase(ctx,"all_enchanted_trees_destroyed")
    return nil
   end
   local cur=now()
   if phaseEndAt and cur>=phaseEndAt then
    endEnchantedPhase(ctx,"phase_timeout")
    return nil
   end
   -- Update tether endpoint to follow Treant
   local bPos=toVector(getPos(boss))
   for _,et in pairs(ctx.enchantedTrees) do
    if et.alive and et.tetherFx and ParticleManager then
     ParticleManager:SetParticleControl(et.tetherFx,1,bPos)
    end
   end
   -- Fire Nature's Grasp vine every 2.0 seconds from each alive Enchanted Tree (§2.4.2)
   if cur>=nextVineAt then
    nextVineAt=cur+C.enchanted.vineInterval
    local snap=ctx.manager:getWorldSnapshot(false)
    for _,et in pairs(ctx.enchantedTrees) do
     if et.alive then
      launchVineFromTree(ctx,et,snap)
     end
    end
   end
   return 0.25
  end)
  return nil
 end,function(wasCancelled)
  if wasCancelled then
   for i=1,#(ctx.enchantCastFx or {}) do releaseFx(ctx,ctx.enchantCastFx[i]) end
   ctx.enchantCastFx={}
   if isValid(boss) and boss.wcEnchantCasting then
    boss.wcEnchantCasting=false
    boss.wcBusy=false
   end
  end
 end)
end

-- =========================================================================
-- Encounter Definition & Registration
-- =========================================================================

function TreantBoss.buildDefinition()
 return {
  id=C.encounter.id,
  title=C.encounter.title,
  kind="boss",
  duration=C.encounter.duration,
  limits={
   maxTotalEnemies=C.encounter.maxTotalEnemies,
   perKindCap={treant_ent=C.encounter.maxEnts},
  },
  onStart=function(manager,state)
   local ctx={
    manager=manager,
    state=state,
    cleaned=false,
    boss=nil,
    forestTrees={},
    sproutTrees={},
    sproutCancels={},
    sproutSeq=0,
    leechSeedActive={},
    treeById={},
    enchantedTrees={},
    livingEnts={},
    livingEntSet={},
    abilityBreakGate={},
    enchantSeq=1,
    vineSeq=1,
    livingArmorStacks=0,
    livingArmorBlock=0,
    guiseState=nil,
    guiseFx=nil,
    guisePulseFx=nil,
    enchantCastFx={},
    eventTokens={},
    gameEventListeners={},
   }
   state.treantCtx=ctx

   local center=(manager.arena and manager.arena.center) or {x=0,y=0,z=0}
   local bounds=TreantBoss.getArenaBounds(C.forest)
   local spawnPos=groundPos({x=(center.x or 0),y=(center.y or 0)+bounds.bossSpawnDist,z=(center.z or 0)},nil)

   local boss=manager:spawnUnit(C.boss.kind,spawnPos,{
    boss=true,
    category="boss",
    role="boss_treant",
    bypassLimits=true,
    tags={"boss","treant"},
   })
   BossImmunity.apply(boss)
   ctx.boss=boss

   -- Wire game & EncounterManager event listeners BEFORE spawning the forest so
   -- any unexpected forest API error cannot prevent boss registration or event cleanup.
   if ListenToGameEvent then
    local lid=ListenToGameEvent("tree_cut",function(e)
     if ctx.cleaned then return end
     local cutPos={x=e.tree_x or 0,y=e.tree_y or 0,z=0}
     local best,bestD=nil,C.forest.treeCutMatchRadius
     local function scanCut(list)
      for _,tr in ipairs(list or {}) do
       if tr.alive and not tr.enchanted and not tr.entSpawned then
        local d=dist2D(cutPos,tr.pos)
        if d<=bestD then bestD=d best=tr end
       end
      end
     end
     scanCut(ctx.forestTrees)
     scanCut(ctx.sproutTrees)
     if best then
      TreantBoss.destroyOrdinaryTree(ctx,best,"tree_cut",nil)
     end
    end,nil)
    ctx.gameEventListeners[#ctx.gameEventListeners+1]=lid
    local killLid=ListenToGameEvent("entity_killed",function(e)
     if ctx.cleaned or not e then return end
     local deadEnt=(e.entindex_killed~=nil and EntIndexToHScript) and EntIndexToHScript(e.entindex_killed) or nil
     TreantBoss.syncLivingEnts(ctx,deadEnt)
    end,nil)
    ctx.gameEventListeners[#ctx.gameEventListeners+1]=killLid
    local hurtLid=ListenToGameEvent("entity_hurt",function(e)
     if ctx.cleaned or not e or not ctx.livingEntSet then return end
     if e.entindex_inflictor and e.entindex_inflictor>0 then return end
     if (tonumber(e.damage) or 0)<=0 then return end
     local attacker=(e.entindex_attacker and e.entindex_attacker>0 and EntIndexToHScript) and EntIndexToHScript(e.entindex_attacker) or nil
     local rec=attacker and ctx.livingEntSet[attacker] or nil
     if not rec or not isAlive(attacker) then return end
     local t=now()
     if t<(rec.nextAttackSfxAt or 0) then return end
     rec.nextAttackSfxAt=t+0.35
     playSound(ENT_SFX.attack,attacker,getPos(attacker))
    end,nil)
    ctx.gameEventListeners[#ctx.gameEventListeners+1]=hurtLid
   end

   -- Listen to unit_damaged for configurable ability-damage incidental tree felling (§2.4.2)
   ctx.eventTokens[#ctx.eventTokens+1]={
    kind="unit_damaged",
    token=manager.events:on("unit_damaged",function(ev)
     if ctx.cleaned then return end
     local d=ev.data or {}
     local abilityName=d.ability
     if not abilityName or abilityName=="" then return end
     local src=d.source
     if not isValid(src) or (src.GetTeamNumber and src:GetTeamNumber()~=DOTA_TEAM_GOODGUYS) then return end
     local victim=d.unit
     if not isValid(victim) then return end
     local casterKey=src.entindex and src:entindex() or tostring(src)
     TreantBoss.tryAbilityTreeBreak(ctx,getPos(victim),casterKey,abilityName,d.amount or 0,now())
    end),
   }

   -- Clean up enchanted trees, sprout trees, leech seed, and ambush state immediately if Treant dies
   ctx.eventTokens[#ctx.eventTokens+1]={
    kind="boss_died",
    token=manager.events:on("boss_died",function(ev)
     if ev.data and ev.data.bossId==C.boss.id then
      endAmbush(ctx,"boss_died")
      endEnchantedPhase(ctx,"boss_died")
      cleanupSproutSilent(ctx,"boss_died")
      cleanupLeechSeed(ctx,"boss_died")
     end
    end),
   }

   -- Register Treant in BossPhase (AI Director compatible: chooses only among eligible patterns)
   manager:registerBoss({
    id=C.boss.id,
    kind=C.boss.kind,
    entity=boss,
    initialPhase="prowl",
    globalAttackGap=C.boss.globalAttackGap,
    phases={
     {id="prowl",mandatory=false},
     {id="ambush",mandatory=false},
     {id="enchanted_grove",mandatory=false},
    },
    patterns={
     {
      id="ambush",
      phases={"prowl"},
      cooldown=C.ambush.cooldown,
      initialDelay=C.ambush.initialDelay,
      duration=C.ambush.maxStalkDuration+0.6,
      priority=10,
      prefersRanged=true,
      major=true,
      phaseTag="prowl",
      tags={"stealth","root","tree_dependent"},
      canExecute=function(bState,world)
       if not isAlive(boss) then return false end
       syncCutOrdinaryTrees(ctx)
       local liveTrees=TreantBoss.getAllLiveTrees(ctx)
       local guiseRadius=C.ambush.guiseTreeRadius or 265
       if not TreantBoss.isUnderTreeCover(getPos(boss),liveTrees,guiseRadius) then return false end
       local heroes=aliveHeroesFromWorld(world,manager.team)
       return TreantBoss.selectAmbushTarget(getPos(boss),heroes,liveTrees,C.ambush,nil)~=nil
      end,
      execute=function(bState,hint,world)
       executeAmbush(ctx,bState,hint,world)
      end,
      onInterrupt=function(bState,reason)
       endAmbush(ctx,reason)
      end,
     },
     {
      id="enchant_trees",
      phases={"prowl"},
      cooldown=C.enchanted.cooldown,
      initialDelay=C.enchanted.initialDelay,
      duration=C.enchanted.castDuration,
      priority=12,
      prefersCluster=true,
      major=true,
      phaseTag="prowl",
      tags={"shield","objects","vines","tree_dependent"},
      canExecute=function(bState,world)
       if not isAlive(boss) then return false end
       if TreantBoss.countActiveEnchantedTrees(ctx)>0 then return false end
       syncCutOrdinaryTrees(ctx)
       return #TreantBoss.selectEnchantedTrees(ctx.forestTrees,1,C.enchanted)>0
      end,
      execute=function(bState,hint,world)
       executeEnchantTrees(ctx,bState,hint,world)
      end,
      onInterrupt=function(bState,reason)
       if ctx.boss and ctx.boss.wcEnchantCasting then
        clearEnchantCastTelegraphs(ctx)
        if ctx.manager and ctx.manager.bosses then
         ctx.manager.bosses:setPhase(C.boss.id,"prowl",reason or "cast_interrupted")
        end
       end
      end,
     },
     {
      id="sprout",
      phases={"prowl","enchanted_grove"},
      cooldown=C.sprout.cooldown,
      initialDelay=C.sprout.initialDelay,
      duration=C.sprout.castDuration,
      priority=9,
      prefersCluster=false,
      major=false,
      tags={"trees","sprout","summon"},
      canExecute=function(bState,world)
       if not isAlive(boss) then return false end
       return #aliveHeroesFromWorld(world,manager.team)>0
      end,
      execute=function(bState,hint,world)
       local target=hint and hint.target or nil
       TreantBoss.castSprout(ctx,target)
       if ctx.manager and ctx.manager.bosses then
        ctx.manager.bosses:finishAttack(C.boss.id,"sprout")
       end
      end,
      onInterrupt=function() end,
     },
     {
      id="leech_seed",
      phases={"prowl","enchanted_grove"},
      cooldown=C.leechSeed.cooldown,
      initialDelay=C.leechSeed.initialDelay,
      duration=0.4,
      priority=8,
      major=false,
      tags={"heal","leech_seed","debuff"},
      canExecute=function(bState,world)
       if not isAlive(boss) then return false end
       return #aliveHeroesFromWorld(world,manager.team)>0
      end,
      execute=function(bState,hint,world)
       local target=hint and hint.target or nil
       TreantBoss.castLeechSeed(ctx,target)
       if ctx.manager and ctx.manager.bosses then
        ctx.manager.bosses:finishAttack(C.boss.id,"leech_seed")
       end
      end,
      onInterrupt=function() end,
     },
    },
   })

   -- Spawn temporary arena forest AFTER listeners & boss registration so runtime boot stays resilient.
   local okForest,forestErr=pcall(spawnArenaForest,ctx,manager:getWorldSnapshot(true))
   if not okForest then
    print("[WC][Treant] ERROR spawnArenaForest failed: "..tostring(forestErr))
    if manager.events then
     manager.events:emit("treant_forest_spawn_failed",{error=tostring(forestErr)})
    end
   end
  end,

  onTick=function(manager,state,dt,world)
   local ctx=state.treantCtx
   if not ctx or ctx.cleaned then return end
   syncCutOrdinaryTrees(ctx)
   TreantBoss.syncLivingEnts(ctx)
   local t=now()
   if isAlive(ctx.boss) and not ctx.ambushState and ArenaCfg and ArenaCfg.clampPointToCourt then
    local center=(manager.arena and manager.arena.center) or {x=0,y=0,z=0}
    local bPos=getPos(ctx.boss)
    local clamped=ArenaCfg.clampPointToCourt(center,bPos)
    if dist2D(bPos,clamped)>16 and not ctx.boss.wcEnchantCasting and not ctx.boss.wcAmbushWindup and t>=(ctx.nextLeashOrderAt or 0) then
     if ctx.boss.MoveToPosition then
      ctx.boss:MoveToPosition(groundPos(clamped,ctx.boss))
      ctx.nextLeashOrderAt=t+0.6
     end
    end
   end
   if not ctx.ambushState then
    TreantBoss.updateNaturesGuise(ctx,t)
   end
  end,

  onCleanup=function(manager,state,reason)
   local ctx=state and state.treantCtx
   if not ctx or ctx.cleaned then return end
   ctx.cleaned=true

   pcall(endAmbush,ctx,reason)
   pcall(endEnchantedPhase,ctx,reason)
   pcall(cleanupSproutSilent,ctx,reason)
   pcall(cleanupLeechSeed,ctx,reason)
   pcall(TreantBoss.breakNaturesGuise,ctx,reason,0)

   for _,rec in ipairs(ctx.eventTokens or {}) do
    pcall(manager.events.off,manager.events,rec.kind,rec.token)
   end
   ctx.eventTokens={}

   if StopListeningToGameEvent then
    for _,lid in ipairs(ctx.gameEventListeners or {}) do
     pcall(StopListeningToGameEvent,lid)
    end
   end
   ctx.gameEventListeners={}

   -- Release all remaining Living Ent ambient particles cleanly
   for _,rec in ipairs(ctx.livingEnts or {}) do
    if rec.ambientFx then
     releaseFx(ctx,rec.ambientFx)
     rec.ambientFx=nil
    end
   end
   ctx.livingEnts={}
   ctx.livingEntSet={}

   -- Remove all remaining temporary ordinary trees cleanly without spawning ents
   for _,tr in ipairs(ctx.forestTrees or {}) do
    tr.alive=false
    tr.entSpawned=true
    removeTempTreeSilent(tr)
   end
   ctx.forestTrees={}
   ctx.treeById={}
  end,
 }
end

function TreantBoss.precache(ctx)
 for _,unitName in ipairs(C.assets.units) do
  PrecacheUnitByNameSync(unitName,ctx)
 end
 for _,modelPath in pairs(C.assets.models) do
  PrecacheResource("model",modelPath,ctx)
  if PrecacheModel then PrecacheModel(modelPath,ctx) end
 end
 for _,fxPath in pairs(C.assets.particles) do
  PrecacheResource("particle",fxPath,ctx)
 end
 local hasEntSoundfile=false
 for _,snd in ipairs(C.assets.soundfiles) do
  if snd==ENT_SOUNDFILE then hasEntSoundfile=true end
  PrecacheResource("soundfile",snd,ctx)
 end
 if not hasEntSoundfile then
  PrecacheResource("soundfile",ENT_SOUNDFILE,ctx)
 end
end

function TreantBoss.init()
 Mods.init()
 Registry.register(TreantBoss.buildDefinition())
end

return TreantBoss
