local Spirit={}
local _traceOk,_Trace=pcall(require,"winter.trace")
local function logSkipConnectivity(tileId,reason)
 if _traceOk and _Trace and _Trace.log then
  _Trace.log("boss",2,"ET_TILE_SKIP",tostring(tileId)..":skip_connectivity:"..tostring(reason))
 end
end
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function sound(u,name)
 if u and not u:IsNull() then u:EmitSound("Hero_ElderTitan.AncestralSpirit."..name) end
end
local function isTileBlockedState(t)
 if not t then return true end
 return t.collapsed==true or t.state=="collapsed" or t.state=="rising" or t.rise~=nil
end
local function bossPosOf(st)
 return (st and live(st.boss)) and st.boss:GetAbsOrigin() or nil
end
local function canDropTile(st,tile,bossPos,heroes,otherBlocked)
 if not tile or isTileBlockedState(tile) then return false,"tile_blocked" end
 if st and st.floor and st.floor.canSafelyDestroyTile then
  return st.floor.canSafelyDestroyTile(st,tile,bossPos,heroes,otherBlocked)
 end
 if not Spirit.isTileEligible(st,tile) then return false,"ineligible" end
 return true,"ok"
end
local function otherBlockedIds(st,selfSp)
 local blocked={}
 if not st then return blocked end
 local ownRecId=(selfSp and selfSp.stompRecord and selfSp.stompRecord.id) or nil
 for tileId,owner in pairs(st.reservedTiles or {}) do
  if owner and owner~=selfSp and (type(owner)~="table" or not owner.disposed) then
   blocked[tileId]=true
  end
 end
 for _,other in ipairs(st.spirits or {}) do
  if other~=selfSp and not other.disposed then
   if other.reservedTileId then blocked[other.reservedTileId]=true end
   if other.stompRecord and other.stompRecord.tiles then
    for tile in pairs(other.stompRecord.tiles) do
     if tile and tile.id then blocked[tile.id]=true end
    end
   end
  end
 end
 for tileId,tile in pairs(st.tiles or {}) do
  if tile and not isTileBlockedState(tile) and tile.warnings then
   for wKey in pairs(tile.warnings) do
    if wKey~=ownRecId then
     blocked[tileId]=true
     break
    end
   end
  end
 end
 return blocked
end
local function findTileContaining(st,pos)
 if not st or not st.tiles or not pos then return nil end
 local list={}
 for _,t in pairs(st.tiles) do
  if not isTileBlockedState(t) and Spirit.isPointInTileSquare(pos,t) then
   list[#list+1]=t
  end
 end
 if #list==0 then return nil end
 table.sort(list,function(a,b) return tostring(a.id)<tostring(b.id) end)
 return list[1]
end
local function otherPlannedCenters(st,selfSp)
 local centers={}
 if not st then return centers end
 for _,other in ipairs(st.spirits or {}) do
  if other~=selfSp and not other.disposed then
   if other.stompRecord and other.stompRecord.pos then
    centers[#centers+1]={ x=other.stompRecord.pos.x, y=other.stompRecord.pos.y }
   elseif other.targetTile and other.targetTile.center then
    centers[#centers+1]={ x=other.targetTile.center.x, y=other.targetTile.center.y }
   end
  end
 end
 return centers
end
local function minDistToCenters(x,y,centers)
 local best=math.huge
 for i=1,#centers do
  local dx=x-(centers[i].x or 0)
  local dy=y-(centers[i].y or 0)
  local d=math.sqrt(dx*dx+dy*dy)
  if d<best then best=d end
 end
 return best
end
local function findSafeTile(st,pos,selfSp,role,heroPos,otherBlocked,maxDist)
 if not st or not st.tiles or not pos then return nil end
 otherBlocked=otherBlocked or otherBlockedIds(st,selfSp)
 local otherCenters=otherPlannedCenters(st,selfSp)
 local minSep=(st.cfg and st.cfg.minSpiritStompSeparation) or 720
 local bossPos=bossPosOf(st)
 local useScore=st.floor and st.floor.scoreDestructionCandidate
 local scoreCtx={
  role=role or (selfSp and selfSp.role) or "pursuer",
  anchorPos=pos,
  heroPos=heroPos,
  heroes=st.team,
  extraBlockedIds=otherBlocked,
  sameCastBlockedIds=otherBlocked,
  sameCastTiles=otherCenters,
  minSep=minSep,
 }
 local px,py=pos.x or 0,pos.y or 0
 local maxDistSq=(type(maxDist)=="number" and maxDist>0) and (maxDist*maxDist) or nil
 local scored={}
 for _,t in pairs(st.tiles) do
  if Spirit.isTileEligible(st,t) and not otherBlocked[t.id] then
   local dx=px-t.center.x
   local dy=py-t.center.y
   local dSq=dx*dx+dy*dy
   if not maxDistSq or dSq<=maxDistSq then
    local sc
    if useScore then
     sc=useScore(st,t,scoreCtx)
    else
     sc=-math.sqrt(dSq)
    end
    local meetsSep=(#otherCenters==0) or (minDistToCenters(t.center.x,t.center.y,otherCenters)>=minSep-1e-3)
    scored[#scored+1]={ tile=t, score=sc, meetsSep=meetsSep, id=tostring(t.id) }
   end
  end
 end
 if #scored==0 then return nil end
 -- Prefer separated tiles first, then score descending; run connectivity BFS lazily on first passable tile.
 table.sort(scored,function(a,b)
  if a.meetsSep~=b.meetsSep then return a.meetsSep end
  if a.score~=b.score then return a.score>b.score end
  return a.id<b.id
 end)
 for _,entry in ipairs(scored) do
  if canDropTile(st,entry.tile,bossPos,st.team,otherBlocked) then
   return entry.tile
  end
 end
 return nil
end

local function tooCloseToStompingSpirit(st,sp,pos)
 local minSep=(st.cfg and st.cfg.minSpiritStompSeparation) or 720
 for _,other in ipairs(st.spirits or {}) do
  if other~=sp and other.state=="stomp" and other.stompRecord then
   if (other.stompRecord.pos-pos):Length2D()<minSep then return true end
  end
 end
 return false
end

local function tileCenterVec(t)
 return GetGroundPosition(Vector(t.center.x,t.center.y,t.center.z or 0),nil)
end

function Spirit.isPointInTileSquare(pos,tile)
 if not pos or not tile or not tile.center then return false end
 local half=tile.halfSize or 0
 return math.abs((pos.x or 0)-tile.center.x)<=half
  and math.abs((pos.y or 0)-tile.center.y)<=half
end

function Spirit.isTileEligible(st,t)
 if not t or isTileBlockedState(t) then return false end
 if st and st.floor and st.floor.isDestructible then
  if not st.floor.isDestructible(t) then return false end
 elseif t.destructible==false then
  return false
 end
 if st and live(st.boss) then
  if st.floor and st.floor.isBossOnTile then
   if st.floor.isBossOnTile(st,t,st.boss:GetAbsOrigin()) then return false end
  elseif st.inside and st.inside(st.boss:GetAbsOrigin(),t) then
   return false
  end
 end
 return true
end

function Spirit.releaseTile(st,sp)
 if not sp then return end
 local id=sp.reservedTileId
 if id and st and st.reservedTiles and st.reservedTiles[id]==sp then
  st.reservedTiles[id]=nil
 end
 sp.reservedTileId=nil
end

function Spirit.reserveTile(st,sp,tile)
 if not st or not sp then return false end
 st.reservedTiles=st.reservedTiles or {}
 Spirit.releaseTile(st,sp)
 if not tile or not tile.id then return false end
 local cur=st.reservedTiles[tile.id]
 if cur~=nil and cur~=sp then return false end
 st.reservedTiles[tile.id]=sp
 sp.reservedTileId=tile.id
 sp.targetTile=tile
 return true
end

function Spirit.findTileAtOrNearest(st,pos,selfSp,allowReserved)
 if not st or not st.tiles or not pos then return nil end
 local list={}
 for _,t in pairs(st.tiles) do
  if Spirit.isTileEligible(st,t) then list[#list+1]=t end
 end
 if #list==0 then return nil end
 table.sort(list,function(a,b) return tostring(a.id)<tostring(b.id) end)
 local reserved=st.reservedTiles or {}
 local function isFree(t)
  local owner=reserved[t.id]
  return owner==nil or owner==selfSp
 end
 local px,py=pos.x or 0,pos.y or 0
 for pass=1,(allowReserved and 2 or 1) do
  local checkFree=(pass==1)
  for _,t in ipairs(list) do
   if (not checkFree or isFree(t)) and Spirit.isPointInTileSquare(pos,t) then
    return t
   end
  end
  local best,bestDist=nil,math.huge
  for _,t in ipairs(list) do
   if not checkFree or isFree(t) then
    local dx=px-t.center.x
    local dy=py-t.center.y
    local d=dx*dx+dy*dy
    if d<bestDist then best,bestDist=t,d end
   end
  end
  if best then return best end
 end
 return nil
end

function Spirit.countStompHits(sp)
 local n=0
 for _ in pairs((sp and sp.stompHits) or {}) do n=n+1 end
 return n
end

function Spirit.send(st,plan)
 local b=st.boss
 local isTablePlan=type(plan)=="table" and plan.dest~=nil
 local rawDest=GetGroundPosition(isTablePlan and plan.dest or plan,nil)
 local u=CreateUnitByName(st.cfg.spiritUnitName,b:GetAbsOrigin(),false,b,b,b:GetTeamNumber())
 if not live(u) then error("Astral Spirit spawn failed") end
 local tNow=now()
 local mode=(isTablePlan and plan.mode) or (isTablePlan and plan.targetHero and "pursue" or "anchor")
 local role=(isTablePlan and plan.role) or (mode=="pursue" and "pursuer" or "interceptor")
 local sp={
  unit=u,
  dest=rawDest,
  mode=mode,
  role=role,
  primaryPursuer=isTablePlan and plan.primaryPursuer,
  anchorOffset=isTablePlan and plan.anchorOffset or nil,
  targetHero=isTablePlan and plan.targetHero or nil,
  targetTile=nil,
  reservedTileId=nil,
  skipTileDrop=isTablePlan and plan.skipTileDrop==true or false,
  lastSkipReason=nil,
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
 st.reservedTiles=st.reservedTiles or {}
 if not sp.skipTileDrop then
  local otherBlocked=otherBlockedIds(st,sp)
  local bossPos=bossPosOf(st)
  local tile=(isTablePlan and plan.targetTile) or nil
  if tile and (not Spirit.isTileEligible(st,tile) or otherBlocked[tile.id] or not canDropTile(st,tile,bossPos,st.team,otherBlocked)) then
   tile=nil
  end
  if not tile then
   local exactTile=findTileContaining(st,rawDest)
   if exactTile and Spirit.isTileEligible(st,exactTile) and not otherBlocked[exactTile.id]
      and canDropTile(st,exactTile,bossPos,st.team,otherBlocked) then
    tile=exactTile
   end
  end
  if not tile then
   local heroPos=(live(sp.targetHero) and sp.targetHero:GetAbsOrigin()) or nil
   tile=findSafeTile(st,rawDest,sp,role,heroPos,otherBlocked)
  end
  if tile and Spirit.reserveTile(st,sp,tile) then
   sp.dest=tileCenterVec(tile)
   sp.skipTileDrop=false
  else
   sp.targetTile=nil
   sp.skipTileDrop=true
   sp.lastSkipReason="skip_connectivity:no_valid_tile"
  end
 end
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
 local spd=(sp.state=="return") and (st.cfg.returnSpeed or st.cfg.speed) or st.cfg.speed
 local step=math.max(0,now()-sp.last)*spd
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

function Spirit.windup(st,u,isSpirit,radius,windup,hazardKind,severity,targetTile,noTileDrop)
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
  shape="circle",
  tile=nil,
  halfSize=nil,
  warnCorners=nil,
  radius=radius,
  windup=windup,
  cycleId=st.floorCycle or 1,
  tiles={},
  effects={},
  id=DoUniqueString(hazardKind),
  cleaned=false,
 }
 if isSpiritFlag then
  local chosen=nil
  if not noTileDrop then
   chosen=targetTile
   if chosen and (isTileBlockedState(chosen) or (st.floor and st.floor.isDestructible and not st.floor.isDestructible(chosen))) then
    chosen=nil
   end
   if not chosen then
    chosen=Spirit.findTileAtOrNearest(st,pos,nil,true)
    if chosen and not Spirit.isPointInTileSquare(pos,chosen) then
     chosen=nil
    end
   end
  end
  if chosen then
   local centerPos=tileCenterVec(chosen)
   local half=chosen.halfSize or ((c.tileSize or 480)*0.5)
   local z=centerPos.z+4
   record.pos=centerPos
   record.shape="square"
   record.tile=chosen
   record.halfSize=half
   record.radius=half
   record.warnCorners={
    Vector(centerPos.x-half,centerPos.y-half,z),
    Vector(centerPos.x+half,centerPos.y-half,z),
    Vector(centerPos.x+half,centerPos.y+half,z),
    Vector(centerPos.x-half,centerPos.y+half,z),
   }
   st.manager.objects:registerHazard({
    id=record.id,
    kind=hazardKind,
    shape="square",
    pos=centerPos,
    width=half*2,
    halfSize=half,
    radius=half,
    severity=severity,
    telegraph=true,
    expiresAt=now()+windup,
   })
  else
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
  end
  u:StartGestureWithPlaybackRate(ACT_DOTA_CAST_ABILITY_5,72/(30*windup))
  u:EmitSound("Hero_ElderTitan.EchoStomp.Channel")
  record.effects[1]=ParticleManager:CreateParticle(st.fx.spiritCast,PATTACH_ABSORIGIN_FOLLOW,u)
  if record.shape=="square" and record.warnCorners then
   -- NOTE: darkmoon_generic_aoe.vpcf CP0/CP1 follow existing project convention (L3-unverified);
   -- single centered ring matches tile halfSize (240u on 480x480) without spilling onto safe neighbors,
   -- while floor.warn() cracks/darkens/sags the full exact square func_brush tile.
   local ring=ParticleManager:CreateParticle(st.fx.ring,PATTACH_WORLDORIGIN,nil)
   ParticleManager:SetParticleControl(ring,0,record.pos+Vector(0,0,4))
   ParticleManager:SetParticleControl(ring,1,Vector(record.halfSize,record.halfSize,0))
   record.effects[#record.effects+1]=ring
   if Spirit.isTileEligible(st,record.tile) and st.floor.warn(record.tile,record.id,st.manager) then
    record.tiles[record.tile]=true
   end
  else
   local ring=ParticleManager:CreateParticle(st.fx.ring,PATTACH_WORLDORIGIN,nil)
   record.effects[2]=ring
   ParticleManager:SetParticleControl(ring,0,pos)
   ParticleManager:SetParticleControl(ring,1,Vector(radius,radius,0))
  end
  return record
 end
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
 u:StartGestureWithPlaybackRate(ACT_DOTA_CAST_ABILITY_1,62/(30*windup))
 u:EmitSound("Hero_ElderTitan.EchoStomp.Channel")
 record.effects[1]=ParticleManager:CreateParticle(st.fx.bodyCast,PATTACH_ABSORIGIN_FOLLOW,u)
 local ring=ParticleManager:CreateParticle(st.fx.ring,PATTACH_WORLDORIGIN,nil)
 record.effects[2]=ring
 ParticleManager:SetParticleControl(ring,0,pos)
 ParticleManager:SetParticleControl(ring,1,Vector(radius,radius,0))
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
 local pos=sp.targetTile and tileCenterVec(sp.targetTile) or u:GetAbsOrigin()
 if sp.mode=="pursue" then
  local minSeek=c.spiritMinSeekTime or 0.45
  local maxChase=c.spiritMaxChaseTime or 3.2
  if not arrived then return false end
  if age>=maxChase or not live(sp.targetHero) then
   return true
  end
  if age>=minSeek and not tooCloseToStompingSpirit(st,sp,pos) then
   return true
  end
  return false
 end
 if arrived then
  sp.arrivedAt=sp.arrivedAt or tNow
  local waited=tNow-sp.arrivedAt
  local baseDelay=sp.anchorDelay or 0
  if waited>=baseDelay then
   local maxSepWait=c.spiritAnchorMaxSepWait or 1.2
   if waited>=baseDelay+maxSepWait or not tooCloseToStompingSpirit(st,sp,pos) then
    return true
   end
  end
 end
 return false
end

function Spirit.startStomp(st,sp)
 if not sp or not live(sp.unit) or sp.stompRecord then return false end
 sp.lastSkipReason=nil
 local otherBlocked=otherBlockedIds(st,sp)
 local bossPos=bossPosOf(st)
 if sp.skipTileDrop then
  Spirit.releaseTile(st,sp)
  sp.targetTile=nil
  sp.lastSkipReason="skip_connectivity:planned_skip"
 else
  local validTarget=false
  local invalidReason=nil
  if sp.targetTile and Spirit.isTileEligible(st,sp.targetTile) and not otherBlocked[sp.targetTile.id] then
   local ok,reason=canDropTile(st,sp.targetTile,bossPos,st.team,otherBlocked)
   validTarget=ok
   invalidReason=reason
  else
   invalidReason=sp.targetTile and "ineligible_or_reserved" or "no_target_tile"
  end
  if not validTarget then
   local prevTileId=sp.reservedTileId or (sp.targetTile and sp.targetTile.id) or "none"
   Spirit.releaseTile(st,sp)
   sp.targetTile=nil
   local heroPos=(live(sp.targetHero) and sp.targetHero:GetAbsOrigin()) or nil
   -- Bound startStomp snap fallback to local tile vicinity (<= 0.75 * tileSize) so spirit NEVER teleports across the arena.
   local curPos=sp.unit:GetAbsOrigin()
   local maxSnapDist=((st.tileSize or (st.cfg and st.cfg.tileSize) or 480)*0.75)
   local fallback=findSafeTile(st,curPos,sp,sp.role or "pursuer",heroPos,otherBlocked,maxSnapDist)
   if fallback and Spirit.reserveTile(st,sp,fallback) then
    sp.dest=tileCenterVec(fallback)
    sp.skipTileDrop=false
   else
    Spirit.releaseTile(st,sp)
    sp.targetTile=nil
    sp.skipTileDrop=true
    sp.lastSkipReason="skip_connectivity:"..tostring(invalidReason)
    logSkipConnectivity(prevTileId,invalidReason)
   end
  end
 end
 if sp.targetTile then
  local centerPos=tileCenterVec(sp.targetTile)
  sp.dest=centerPos
  sp.unit:SetAbsOrigin(centerPos)
 end
 sp.state="stomp"
 if sp.pose and not sp.pose:IsNull() then sp.pose:SetStackCount(0) end
 sp.stompDue=now()+st.cfg.echoStompWindup
 local radius=sp.targetTile and sp.targetTile.halfSize or st.cfg.echoStompRadius
 sp.stompRecord=Spirit.windup(st,sp.unit,true,radius,st.cfg.echoStompWindup,"et_echo_stomp",3,sp.targetTile,sp.skipTileDrop==true)
 return true
end

function Spirit.finishStomp(st,sp,impact)
 local record=sp and sp.stompRecord
 if not record then
  Spirit.releaseTile(st,sp)
  if sp then sp.targetTile=nil end
  return 0
 end
 sp.stompRecord=nil
 sp.stompDue=nil
 Spirit.releaseTile(st,sp)
 sp.targetTile=nil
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
 if not strike then
  if stale and sp.state=="stomp" then sp.state="return" end
  return 0
 end
 if live(sp.unit) then
  sp.unit:EmitSound(st.fx.soundStomp)
 elseif live(st.boss) then
  st.boss:EmitSound(st.fx.soundStomp)
 end
 st.effects.stompImpact(record.pos,true,record.radius)
 local otherBlocked=otherBlockedIds(st,sp)
 local bossPos=bossPosOf(st)
 for _,t in ipairs(pendingTiles) do
  if sp.skipTileDrop then
   sp.lastSkipReason="skip_connectivity:skip_flag"
   logSkipConnectivity(t.id,"skip_flag")
  else
   local ok,reason=canDropTile(st,t,bossPos,st.team,otherBlocked)
   if ok then
    if st.floor.drop(st.manager,st,t) then
     otherBlocked[t.id]=true
    end
   else
    sp.lastSkipReason="skip_connectivity:"..tostring(reason)
    logSkipConnectivity(t.id,reason)
   end
  end
 end
 local hitNew=0
 for _,h in pairs(st.team) do
  if live(h) then
   local hp=h:GetAbsOrigin()
   local insideHit=false
   if record.shape=="square" and record.tile then
    insideHit=Spirit.isPointInTileSquare(hp,record.tile)
   else
    insideHit=(hp-record.pos):Length2D()<=record.radius
   end
   if insideHit then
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
    sp.unit:FadeGesture(ACT_DOTA_CAST_ABILITY_5)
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
  local tNow=now()
  local age=tNow-(sp.spawnAt or tNow)
  local otherBlocked=otherBlockedIds(st,sp)
  local bossPos=bossPosOf(st)
  if sp.targetTile then
   local ok=Spirit.isTileEligible(st,sp.targetTile)
    and not otherBlocked[sp.targetTile.id]
    and canDropTile(st,sp.targetTile,bossPos,st.team,otherBlocked)
   if not ok then
    Spirit.releaseTile(st,sp)
    sp.targetTile=nil
   end
  end
  if sp.mode=="pursue" and not sp.skipTileDrop and live(sp.targetHero) and age<(st.cfg.spiritMaxChaseTime or 3.2) then
   local hPos=sp.targetHero:GetAbsOrigin()
   if sp.primaryPursuer~=false then
    local heroTile=findTileContaining(st,hPos)
    if heroTile and heroTile~=sp.targetTile and Spirit.isTileEligible(st,heroTile)
       and not otherBlocked[heroTile.id]
       and canDropTile(st,heroTile,bossPos,st.team,otherBlocked) then
     if Spirit.reserveTile(st,sp,heroTile) then
      sp.dest=tileCenterVec(heroTile)
     end
    elseif not sp.targetTile then
     local safeHeroTile=findSafeTile(st,hPos,sp,"pursuer",hPos,otherBlocked)
     if safeHeroTile and Spirit.reserveTile(st,sp,safeHeroTile) then
      sp.dest=tileCenterVec(safeHeroTile)
     end
    end
   elseif not sp.targetTile or (tNow>=(sp.nextRepickAt or 0) and (sp.dest-hPos):Length2D()>((st.tileSize or (st.cfg and st.cfg.tileSize) or 480)*(sp.anchorOffset and 3.8 or 3.2))) then
    sp.nextRepickAt=tNow+0.25
    local repickRef=hPos
    if sp.anchorOffset then
     repickRef=Vector(hPos.x+(sp.anchorOffset.x or 0),hPos.y+(sp.anchorOffset.y or 0),hPos.z or 0)
    end
    local adjTile=findSafeTile(st,repickRef,sp,"pursuer",hPos,otherBlocked)
    if adjTile and Spirit.reserveTile(st,sp,adjTile) then
     sp.dest=tileCenterVec(adjTile)
    end
   end
  end
  if not sp.targetTile and not sp.skipTileDrop then
   local heroPos=(live(sp.targetHero) and sp.targetHero:GetAbsOrigin()) or nil
   local refPos=(sp.mode=="pursue" and heroPos) or sp.dest
   local repick=findSafeTile(st,refPos,sp,sp.role or "pursuer",heroPos,otherBlocked)
   if repick and Spirit.reserveTile(st,sp,repick) then
    sp.dest=tileCenterVec(repick)
   else
    sp.skipTileDrop=true
    sp.lastSkipReason="skip_connectivity:no_valid_tile"
   end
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
 else
  Spirit.releaseTile(st,sp)
  sp.targetTile=nil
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
