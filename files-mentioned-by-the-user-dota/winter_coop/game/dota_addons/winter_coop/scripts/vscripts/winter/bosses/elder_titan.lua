local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.3 + R7 Multi-Spirit & Hammer Floor Rework Boss: Elder Titan
-- Persistent collapsible Hammer func_brush arena tiles (chasms costing 1 heart),
-- 8 independent Astral Spirits with Echo Stomp + return damage accumulation,
-- Restorative Echo Stomp at >=50% (32/64 on inner_3840) floor loss, and 3 Earth Splitter patterns
-- (single_line, cross_split, radial_fissure).
local Registry = require("winter.encounters.registry")
local ArenaCfg = require("winter.arena_cfg")
local BossImmunity = require("winter.boss_immunity")

local Trace = require("winter.trace")

local ET = {}

ET.CFG = require("winter.bosses.elder_titan_cfg")

-- Resolve effective ET config by overlaying active ArenaCfg.et profile onto pure-data ET.CFG.
-- Preserves explicit custom cfg tables passed by isolated unit tests.
function ET.effectiveCfg(baseCfg)
 if baseCfg and baseCfg ~= ET.CFG then return baseCfg end
 local etProf = (ArenaCfg and ArenaCfg.active and ArenaCfg.active().et) or {}
 local out = {}
 for k, v in pairs(ET.CFG) do out[k] = v end
 if etProf.gridMin ~= nil then out.gridMin = etProf.gridMin end
 if etProf.gridMax ~= nil then out.gridMax = etProf.gridMax end
 if etProf.gridCount ~= nil then out.gridCount = etProf.gridCount end
 if etProf.centerIdx ~= nil then out.centerIdx = etProf.centerIdx end
 if etProf.gridHalf ~= nil then out.gridHalf = etProf.gridHalf end
 if etProf.tileSize ~= nil then out.tileSize = etProf.tileSize end
 if etProf.rimWidth ~= nil then out.rimWidth = etProf.rimWidth end
 if etProf.rimCenterOffset ~= nil then out.rimCenterOffset = etProf.rimCenterOffset end
 if etProf.floorZ ~= nil then out.floorZ = etProf.floorZ end
 if etProf.brushMidZ ~= nil then out.brushMidZ = etProf.brushMidZ end
 if etProf.pitFloorZ ~= nil then out.pitFloorZ = etProf.pitFloorZ end
 if etProf.restorativeThreshold ~= nil then out.restorativeThreshold = etProf.restorativeThreshold end
 if etProf.restorativeStompRadius ~= nil then out.restorativeStompRadius = etProf.restorativeStompRadius end
 if etProf.spiritCount ~= nil then out.spiritCount = etProf.spiritCount end
 if etProf.spiritCooldown ~= nil then
  out.spiritCooldown = etProf.spiritCooldown
  out.spiritCastInterval = etProf.spiritCooldown
 end
 if etProf.speed ~= nil then out.speed = etProf.speed end
 if etProf.returnSpeed ~= nil then out.returnSpeed = etProf.returnSpeed end
 if etProf.spiritAnchorStagger ~= nil then out.spiritAnchorStagger = etProf.spiritAnchorStagger end
 if etProf.north ~= nil then out.north = etProf.north end
 if etProf.squareRadii ~= nil then out.squareRadii = etProf.squareRadii end
 return out
end

ET.ASSETS = {
 stompFx = "particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_physical.vpcf",
 splitterFx = "particles/units/heroes/hero_elder_titan/elder_titan_earth_splitter.vpcf",
 magic="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_magical.vpcf",
 bodyCast="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_cast_titan.vpcf",
 spiritCast="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_cast_spirit.vpcf",
 ring="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 ambient = "particles/units/heroes/hero_elder_titan/elder_titan_ancestral_spirit_ambient.vpcf",
 soundStomp = "Hero_ElderTitan.EchoStomp",
 soundSplitter = "Hero_ElderTitan.EarthSplitter.Cast",
 soundDestroy = "Hero_ElderTitan.EarthSplitter.Destroy",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function makeTileId(gx, gy)
 return "et_tile_" .. tostring(gx) .. "_" .. tostring(gy)
end

local function resolveGrid(cfg, st)
 local stMin, stMax = st and st.gridMin, st and st.gridMax
 local cMin, cMax = cfg and cfg.gridMin, cfg and cfg.gridMax
 local stHalf, cHalf = st and st.gridHalf, cfg and cfg.gridHalf
 local function fromHalf(h)
  if math.abs(h - math.floor(h)) > 1e-6 then
   local cnt = math.floor(h * 2 + 1 + 0.5)
   return 0, cnt - 1, cnt, (cnt - 1) * 0.5
  end
  return -h, h, 2 * h + 1, 0
 end
 local gMin, gMax, gCount, cIdx
 if stMin ~= nil and stMax ~= nil then
  gMin, gMax, gCount, cIdx = stMin, stMax, stMax - stMin + 1, (stMin + stMax) * 0.5
 elseif stHalf ~= nil then
  if cMin ~= nil and cMax ~= nil and math.abs((cMax - cMin) - stHalf * 2) < 1e-6 then
   gMin, gMax, gCount, cIdx = cMin, cMax, cMax - cMin + 1, (cMin + cMax) * 0.5
  else
   gMin, gMax, gCount, cIdx = fromHalf(stHalf)
  end
 elseif cMin ~= nil and cMax ~= nil then
  if cHalf ~= nil and math.abs((cMax - cMin) - cHalf * 2) > 1e-6 then
   gMin, gMax, gCount, cIdx = fromHalf(cHalf)
  else
   gMin, gMax, gCount, cIdx = cMin, cMax, cMax - cMin + 1, (cMin + cMax) * 0.5
  end
 elseif cHalf ~= nil then
  gMin, gMax, gCount, cIdx = fromHalf(cHalf)
 else
  gMin, gMax, gCount, cIdx = fromHalf(ET.CFG.gridHalf or 2)
 end
 local ts = (st and st.tileSize) or (cfg and cfg.tileSize) or ET.CFG.tileSize or 480
 return gMin, gMax, gCount, cIdx, ts
end

local function tileWorldCenter(center, gx, gy, tileSize, centerIdx)
 local ts = tileSize or ET.effectiveCfg().tileSize
 local ci = centerIdx or 0
 return {
  x = center.x + (gx - ci) * ts,
  y = center.y + (gy - ci) * ts,
  z = center.z or 0,
 }
end

function ET.buildTileGrid(center, cfg)
 local eff = ET.effectiveCfg(cfg)
 local gridMin, gridMax, _, centerIdx, ts = resolveGrid(eff, nil)
 local tiles = {}
 for gx = gridMin, gridMax do
  for gy = gridMin, gridMax do
   local id = makeTileId(gx, gy)
   tiles[id] = {
    id = id,
    gx = gx,
    gy = gy,
    center = tileWorldCenter(center, gx, gy, ts, centerIdx),
    halfSize = ts * 0.5,
    destructible = true,
    state = "solid", -- solid | warning | collapsed
    collapsed = false,
    warnings = {},
   }
  end
 end
 return tiles
end

function ET.isInsideTile(pos, tile)
 if not pos or not tile then return false end
 return math.abs((pos.x or 0) - tile.center.x) <= tile.halfSize
  and math.abs((pos.y or 0) - tile.center.y) <= tile.halfSize
end

-- Keep the two impact assets and their CP contracts next to precache.
function ET.stompImpact(pos,magic,radius)
 local fx=ParticleManager:CreateParticle(magic and ET.ASSETS.magic or ET.ASSETS.stompFx,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,pos)
 ParticleManager:SetParticleControl(fx,1,Vector(radius,0,0))
 ParticleManager:ReleaseParticleIndex(fx)
end
function ET.crack(startPos,delay)
 local fx=ParticleManager:CreateParticle(ET.ASSETS.splitterFx,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,startPos)
 ParticleManager:SetParticleControl(fx,1,startPos)
 ParticleManager:SetParticleControl(fx,3,Vector(0,delay,0))
 return fx
end

local Floor=require("winter.bosses.titan_floor")
local Spirit=require("winter.bosses.titan_spirit")
local Split=require("winter.bosses.titan_splitter")
local function now() return GameRules:GetGameTime() end
local gear={}
for _,slot in ipairs({"weapon","back","arm","head","shoulder"}) do
 local item="frostivus_2018forgemaster_"..slot
 gear[#gear+1]="models/items/elder_titan/"..item.."/"..item..".vmdl"
end
local function bossFree(st)
 return st and not st.closed and isAlive(st.boss)
  and not (st.split and not st.split.started) and not st.restorative
  and now()>=(st.castLockUntil or 0)
end

function ET.getFloorStats(st)
 return Floor.getDestructionStats(st)
end

-- Track observed hero movement vectors purely from recent past/current positions (zero future knowledge).
local function heroMotionKey(h,id)
 if h and h.entindex then return h:entindex() end
 return tostring(id)
end

function ET.recordHeroMotion(st,tNow)
 if not st or not st.team then return end
 st.heroMotion=st.heroMotion or {}
 tNow=tNow or now()
 local cfg=st.cfg or ET.CFG
 local window=cfg.heroMotionWindow or 0.6
 local minDt=cfg.heroMotionMinDt or 0.02
 local aliveKeys={}
 for id,h in pairs(st.team) do
  if isAlive(h) then
   local key=heroMotionKey(h,id)
   aliveKeys[key]=true
   local p=h:GetAbsOrigin()
   local px,py=p.x or 0,p.y or 0
   local rec=st.heroMotion[key]
   if not rec or rec.hero~=h then
    rec={
     hero=h,
     samples={{x=px,y=py,t=tNow}},
     lastPos={x=px,y=py},
     lastAt=tNow,
     vx=0,vy=0,speed=0,dirX=0,dirY=0,
    }
    st.heroMotion[key]=rec
   else
    local samples=rec.samples
    local prev=samples[#samples]
    if not prev or tNow>prev.t+1e-4 then
     local jumpReset=false
     if prev then
      local dtStep=tNow-prev.t
      local jdx,jdy=px-prev.x,py-prev.y
      if dtStep>0 and math.sqrt(jdx*jdx+jdy*jdy)/dtStep>2500 then
       jumpReset=true
      end
     end
     if jumpReset then
      rec.samples={{x=px,y=py,t=tNow}}
     else
      samples[#samples+1]={x=px,y=py,t=tNow}
      while #rec.samples>2 and (tNow-rec.samples[1].t)>window do
       table.remove(rec.samples,1)
      end
     end
     rec.lastPos={x=px,y=py}
     rec.lastAt=tNow
    end
    local s0=rec.samples[1]
    local s1=rec.samples[#rec.samples]
    local dt=s1.t-s0.t
    if dt>=minDt then
     local vx=(s1.x-s0.x)/dt
     local vy=(s1.y-s0.y)/dt
     local spd=math.sqrt(vx*vx+vy*vy)
     rec.vx,rec.vy,rec.speed=vx,vy,spd
     if spd>1e-3 then
      rec.dirX,rec.dirY=vx/spd,vy/spd
     else
      rec.dirX,rec.dirY=0,0
     end
    else
     rec.vx,rec.vy,rec.speed,rec.dirX,rec.dirY=0,0,0,0,0
    end
   end
  end
 end
 for key in pairs(st.heroMotion) do
  if not aliveKeys[key] then st.heroMotion[key]=nil end
 end
end

local function rotateVec2(x,y,angRad)
 local ca,sa=math.cos(angRad),math.sin(angRad)
 return x*ca-y*sa,x*sa+y*ca
end

local function clampGridPos(st,x,y)
 local c=st.center
 local cfg=st.cfg or ET.CFG
 local _,_,gCount,_,ts=resolveGrid(cfg,st)
 local maxBound=(gCount-1)*0.5*ts
 local cx=math.max(c.x-maxBound,math.min(c.x+maxBound,x))
 local cy=math.max(c.y-maxBound,math.min(c.y+maxBound,y))
 return cx,cy
end

local function tileDestVec(t)
 return GetGroundPosition(Vector(t.center.x,t.center.y,t.center.z or 128),nil)
end

-- Plan Astral Spirits sequentially (4 pursuers + 4 intelligent interceptors on default config):
-- every spirit simulates connectivity against ALL already-planned + active reserved/warning tiles,
-- protects Titan's footing box, and selects high-value interior chasm/corridor-narrowing tiles.
function ET.planSpirits(st)
 local heroes={}
 local o=st.boss:GetAbsOrigin()
 ET.recordHeroMotion(st,now())
 for id,h in pairs(st.team) do
  if isAlive(h) then
   local p=GetGroundPosition(h:GetAbsOrigin(),nil)
   heroes[#heroes+1]={
    id=tostring(id),
    motionKey=heroMotionKey(h,id),
    hero=h,
    pos=p,
    angle=math.atan2(p.y-o.y,p.x-o.x),
   }
  end
 end
 table.sort(heroes,function(a,b) return a.angle<b.angle or (a.angle==b.angle and a.id<b.id) end)
 if #heroes==0 then return {} end

 local cfg=st.cfg or ET.CFG
 local ts=st.tileSize or cfg.tileSize or 480
 local targetTotal=math.max(cfg.spiritCount or 8,#heroes)
 local pursuerTarget=math.min(targetTotal,math.max(cfg.spiritPursuerCount or math.ceil(targetTotal*0.5),#heroes))
 local interceptorTarget=math.max(0,targetTotal-pursuerTarget)

 local intactTiles={}
 for _,t in pairs(st.tiles or {}) do
  local blocked=t.collapsed==true or t.state=="collapsed" or t.state=="rising" or t.rise~=nil
  local bossOn=Floor.isBossOnTile and Floor.isBossOnTile(st,t,o) or ET.isInsideTile(o,t)
  if Floor.isDestructible(t) and not blocked and not bossOn then
   intactTiles[#intactTiles+1]=t
  end
 end
 table.sort(intactTiles,function(a,b) return tostring(a.id)<tostring(b.id) end)

 -- Accumulate pre-existing active reservations, stomping tiles, and foreign warnings BEFORE sequential planning.
 -- Keep same-cast reservations/centers separate so scoring repels same-wave clumping instead of attracting to Pursuer 1.
 local plannedBlocked={}
 local sameCastBlocked={}
 local sameCastTiles={}
 for tileId,owner in pairs(st.reservedTiles or {}) do
  if owner and (type(owner)~="table" or not owner.disposed) then
   plannedBlocked[tileId]=true
  end
 end
 for _,sp in ipairs(st.spirits or {}) do
  if sp and not sp.disposed then
   if sp.reservedTileId then
    plannedBlocked[sp.reservedTileId]=true
    local rt=st.tiles and st.tiles[sp.reservedTileId]
    if rt and rt.center then sameCastTiles[#sameCastTiles+1]={ x=rt.center.x, y=rt.center.y } end
   end
   if sp.stompRecord and sp.stompRecord.tiles then
    for tile in pairs(sp.stompRecord.tiles) do
     if tile and tile.id then
      plannedBlocked[tile.id]=true
      if tile.center then sameCastTiles[#sameCastTiles+1]={ x=tile.center.x, y=tile.center.y } end
     end
    end
   end
  end
 end
 for tileId,t in pairs(st.tiles or {}) do
  if t and not t.collapsed and t.state~="rising" and t.rise==nil and t.warnings and next(t.warnings) then
   plannedBlocked[tileId]=true
  end
 end

 local minSep=cfg.minSpiritStompSeparation or 720
 local function minDistToSameCast(tx,ty)
  local best=math.huge
  for i=1,#sameCastTiles do
   local oc=sameCastTiles[i]
   local dx=tx-(oc.x or 0)
   local dy=ty-(oc.y or 0)
   local d=math.sqrt(dx*dx+dy*dy)
   if d<best then best=d end
  end
  return best
 end
 local function markPlanned(tile)
  if not tile then return end
  plannedBlocked[tile.id]=true
  sameCastBlocked[tile.id]=true
  if tile.center then sameCastTiles[#sameCastTiles+1]={ x=tile.center.x, y=tile.center.y } end
 end
 local function pickBestSafeTile(role,anchorX,anchorY,heroPos,forwardOrigin,fwdX,fwdY)
  local anchorPos=Vector(anchorX,anchorY,st.center.z or 0)
  local scored={}
  local scoreCtx={
   role=role,
   anchorPos=anchorPos,
   heroPos=heroPos,
   heroes=heroes,
   extraBlockedIds=plannedBlocked,
   sameCastBlockedIds=sameCastBlocked,
   sameCastTiles=sameCastTiles,
   minSep=minSep,
  }
  for _,t in ipairs(intactTiles) do
   if not plannedBlocked[t.id] then
    local score=Floor.scoreDestructionCandidate(st,t,scoreCtx)
    local isFwd=false
    if forwardOrigin then
     local fx=t.center.x-forwardOrigin.x
     local fy=t.center.y-forwardOrigin.y
     isFwd=(fx*fwdX+fy*fwdY)>0
    end
    local meetsSep=(#sameCastTiles==0) or (minDistToSameCast(t.center.x,t.center.y)>=minSep-1e-3)
    scored[#scored+1]={ tile=t, score=score, isFwd=isFwd, meetsSep=meetsSep, id=tostring(t.id) }
   end
  end
  if #scored==0 then return nil end
  -- Forward intercept preference first (for moving heroes), then minSpiritStompSeparation preference,
  -- then O(1) tactical score descending; connectivity BFS runs lazily until first valid tile passes.
  table.sort(scored,function(a,b)
   if forwardOrigin and a.isFwd~=b.isFwd then return a.isFwd end
   if a.meetsSep~=b.meetsSep then return a.meetsSep end
   if a.score~=b.score then return a.score>b.score end
   return a.id<b.id
  end)
  for _,entry in ipairs(scored) do
   if Floor.canSafelyDestroyTile(st,entry.tile,o,heroes,plannedBlocked) then
    return entry.tile
   end
  end
  return nil
 end

 local function sectorBaseAxis(rec)
  local cx,cy=st.center.x or 0,st.center.y or 0
  local toCx,toCy=cx-rec.pos.x,cy-rec.pos.y
  local toCLen=math.sqrt(toCx*toCx+toCy*toCy)
  -- When hero is off-center, orient spread sectors inward toward arena center so anchors don't stack on a wall.
  if toCLen>ts*1.2 then
   return toCx/toCLen,toCy/toCLen
  end
  local ax,ay=rec.pos.x-o.x,rec.pos.y-o.y
  local al=math.sqrt(ax*ax+ay*ay)
  if al<1 then ax,ay,al=1,0,1 end
  return ax/al,ay/al
 end

 local plans={}
 -- 1. Pursuers (4 on standard team; primary pursuers chase heroes directly,
 --    secondary pursuers when #heroes < 4 fan out organically across distinct tactical sectors).
 local pursuerOcc={}
 local soloSecPursuerSectors={
  { ang=math.rad(72),  rad=2.1 },
  { ang=math.rad(-72), rad=2.3 },
  { ang=math.rad(152), rad=2.7 },
 }
 for i=1,pursuerTarget do
  local heroIdx=((i-1)%#heroes)+1
  local rec=heroes[heroIdx]
  local isPrimary=(i<=#heroes)
  local anchorX,anchorY=rec.pos.x,rec.pos.y
  local anchorOffset=nil
  if not isPrimary then
   local pOcc=pursuerOcc[rec.motionKey] or 0
   pursuerOcc[rec.motionKey]=pOcc+1
   local bx,by=sectorBaseAxis(rec)
   local ang,radTiles
   if #heroes==1 then
    local spec=soloSecPursuerSectors[(pOcc%#soloSecPursuerSectors)+1]
    ang,radTiles=spec.ang,spec.rad
   elseif #heroes==2 then
    ang=math.rad(heroIdx==1 and 80 or -80)
    radTiles=2.0
   else
    ang=math.rad((pOcc%2==0 and 1 or -1)*(65+pOcc*45))
    radTiles=2.0+0.35*pOcc
   end
   local rdx,rdy=rotateVec2(bx,by,ang)
   anchorX,anchorY=clampGridPos(st,rec.pos.x+rdx*ts*radTiles,rec.pos.y+rdy*ts*radTiles)
   anchorOffset={ x=anchorX-rec.pos.x, y=anchorY-rec.pos.y }
  end
  local tile=pickBestSafeTile("pursuer",anchorX,anchorY,rec.pos,nil,0,0)
  markPlanned(tile)
  local dest=tile and tileDestVec(tile) or Vector(anchorX,anchorY,rec.pos.z or 0)
  plans[#plans+1]={
   dest=dest,
   targetTile=tile,
   skipTileDrop=(tile==nil),
   targetHero=rec.hero,
   role="pursuer",
   mode="pursue",
   primaryPursuer=isPrimary,
   anchorOffset=anchorOffset,
   index=#plans+1,
   anchorDelay=0,
  }
 end

 -- 2. Intelligent interceptors (4 on standard team) using observed hero velocity
 --    and wider tactical cut-off/perimeter sectors when #heroes < 4.
 local minSpeed=cfg.heroMotionMinSpeed or 40
 local leadTime=cfg.interceptorLeadTime or 1.6
 local stagger=cfg.spiritAnchorStagger or 0.25
 local heroOcc={}
 local movingProfiles={
  {leadScale=1.0,minTiles=1.1,ang=0,strictFwd=true},
  {leadScale=2.0,minTiles=1.9,ang=math.rad(48),strictFwd=true},
  {leadScale=2.0,minTiles=1.9,ang=math.rad(-48),strictFwd=true},
  {leadScale=2.9,minTiles=2.6,ang=math.rad(18),strictFwd=true},
 }
 local soloIdleSectors={
  { ang=math.rad(25),   rad=2.8 },
  { ang=math.rad(-25),  rad=3.1 },
  { ang=math.rad(115),  rad=2.6 },
  { ang=math.rad(-115), rad=3.3 },
 }
 local idleAngles={0,math.rad(60),math.rad(-60),math.pi}
 for j=1,interceptorTarget do
  local rec=heroes[((j-1)%#heroes)+1]
  local occ=heroOcc[rec.motionKey] or 0
  heroOcc[rec.motionKey]=occ+1
  local mot=st.heroMotion and st.heroMotion[rec.motionKey]
  local tile=nil
  local fallbackX,fallbackY=rec.pos.x,rec.pos.y
  if mot and mot.speed>=minSpeed then
   local prof=movingProfiles[(occ%#movingProfiles)+1]
   local rdx,rdy=rotateVec2(mot.dirX,mot.dirY,prof.ang)
   local leadDist=math.max(ts*prof.minTiles,math.min(ts*3.4,mot.speed*leadTime*prof.leadScale))
   local px,py=clampGridPos(st,rec.pos.x+rdx*leadDist,rec.pos.y+rdy*leadDist)
   fallbackX,fallbackY=px,py
   tile=pickBestSafeTile("interceptor",px,py,rec.pos,prof.strictFwd and rec.pos or nil,mot.dirX,mot.dirY)
  else
   local bx,by=sectorBaseAxis(rec)
   local ang,flankDist
   if #heroes==1 then
    local spec=soloIdleSectors[(occ%#soloIdleSectors)+1]
    ang,flankDist=spec.ang,ts*spec.rad
   else
    ang=idleAngles[(occ%#idleAngles)+1]
    flankDist=(occ==0) and (ts*1.65) or (ts*(2.2+0.4*occ))
   end
   local rdx,rdy=rotateVec2(bx,by,ang)
   local px,py=clampGridPos(st,rec.pos.x+rdx*flankDist,rec.pos.y+rdy*flankDist)
   fallbackX,fallbackY=px,py
   tile=pickBestSafeTile("interceptor",px,py,rec.pos,(#heroes==1) and nil or rec.pos,rdx,rdy)
  end
  markPlanned(tile)
  local dest=tile and tileDestVec(tile) or Vector(fallbackX,fallbackY,rec.pos.z or 0)
  plans[#plans+1]={
   dest=dest,
   targetTile=tile,
   skipTileDrop=(tile==nil),
   targetHero=rec.hero,
   role="interceptor",
   mode="interceptor",
   index=#plans+1,
   anchorDelay=(j-1)*stagger,
  }
 end

 return plans
end

function ET.destinations(st)
 local goals={}
 for _,plan in ipairs(ET.planSpirits(st)) do
  goals[#goals+1]=plan.dest
 end
 return goals
end

function ET.castAstralSpirits(m,st)
 if not bossFree(st) or #st.spirits>0 then return false end
 local plans=ET.planSpirits(st)
 if #plans==0 then return false end
 st.castLockUntil=now()+st.cfg.castPoint
 st.boss:Stop()
 st.boss.wcBusy=true
 st.boss:AddNewModifier(st.boss,nil,"modifier_wc_et_cast_lock",{duration=st.cfg.castPoint})
 st.boss:StartGesture(ACT_DOTA_ANCESTRAL_SPIRIT)
 st.boss:EmitSound("Hero_ElderTitan.AncestralSpirit.Cast")
 for _,plan in ipairs(plans) do Spirit.send(st,plan) end
 Trace.log("boss",2,"ET_OUT",#plans)
 return true
end

local function interruptRestorative(st)
 local r=st.restorative
 if not r then return end
 st.restorative=nil
 Spirit.cleanupWindup(st,r)
 if st.boss and not st.boss:IsNull() then
  st.boss:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
  st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
  st.boss.wcBusy=nil
 end
 st.restorativeRetryAt=now()+(st.cfg.restorativeRetryDelay or 1.5)
end

local function finishRestorative(st)
 local r=st.restorative
 if not r then return end
 st.restorative=nil
 Spirit.cleanupWindup(st,r)
 if isAlive(st.boss) then
  local b=st.boss
  b:RemoveModifierByName("modifier_wc_et_cast_lock")
  b.wcBusy=nil
  b:EmitSound(st.fx.soundStomp)
  ET.stompImpact(r.pos,false,r.radius)
  for _,h in pairs(st.team) do
   if isAlive(h) and (h:GetAbsOrigin()-r.pos):Length2D()<=r.radius then
    st.damage({
     victim=h,
     attacker=b,
     damage=st.cfg.restorativeStompDamage,
     damage_type=DAMAGE_TYPE_PHYSICAL,
    })
    if isAlive(h) then
     h:AddNewModifier(b,nil,"modifier_wc_et_stun",{duration=st.cfg.restorativeStompStun})
    end
   end
  end
  local restored=Floor.restoreAll(st.manager,st,{animate=true,origin=r.pos})
  st.floorCycle=(st.floorCycle or 1)+1
  Spirit.cancelStaleStomps(st)
  st.bonusStacks=0
  b:RemoveModifierByName("modifier_wc_et_return")
  st.restorativeRetryAt=0
  Trace.log("boss",2,"ET_RESTORATIVE_DONE",restored)
 end
end

function ET.castRestorativeStomp(m,st,force)
 if not bossFree(st) then return false end
 if st.boss:IsStunned() or st.boss:IsHexed() then return false end
 if not force then
  local stats=Floor.getDestructionStats(st)
  if not stats.exceedsThreshold then return false end
 end
 local b=st.boss
 b:Stop()
 b.wcBusy=true
 b:AddNewModifier(b,nil,"modifier_wc_et_cast_lock",{})
 local r=Spirit.windup(st,b,false,st.cfg.restorativeStompRadius,st.cfg.restorativeStompWindup,"et_restorative_stomp",4)
 r.due=now()+st.cfg.restorativeStompWindup
 st.restorative=r
 Trace.log("boss",2,"ET_RESTORATIVE_START",r.radius)
 return true
end

local function aura(st,h,name,inside)
 local mod=h:FindModifierByName(name)
 if inside and isAlive(h) then
  if not mod then h:AddNewModifier(st.boss,nil,name,{}) end
 elseif mod then mod:Destroy() end
end
local function clearHero(h)
 if not h or h:IsNull() then return end
 for _,name in ipairs({
  "modifier_wc_et_sleep",
  "modifier_wc_et_stun",
  "modifier_wc_et_slow",
  "modifier_wc_et_order_body",
  "modifier_wc_et_order_spirit",
  "modifier_wc_et_fall",
  "modifier_wc_et_splitter_pull",
 }) do
  h:RemoveModifierByName(name)
 end
end
local function updateOrder(st)
 local current={}
 for _,h in pairs(st.team) do current[h]=true end
 for h in pairs(st.affected) do
  if not current[h] then
   clearHero(h)
   st.affected[h]=nil
   st.falls[h]=nil
  end
 end
 local r=st.cfg.auraRadius
 for _,h in pairs(st.team) do
  if h and not h:IsNull() then
   st.affected[h]=true
   local p=h:GetAbsOrigin()
   local magic=false
   for _,sp in ipairs(st.spirits) do
    if isAlive(sp.unit) and (sp.unit:GetAbsOrigin()-p):Length2D()<=r then magic=true break end
   end
   aura(st,h,"modifier_wc_et_order_body",(st.boss:GetAbsOrigin()-p):Length2D()<=r)
   aura(st,h,"modifier_wc_et_order_spirit",magic)
  end
 end
end

function ET.castEarthSplitter(m,st,pattern)
 if not bossFree(st) or st.split then return false end
 return Split.launch(st,pattern)
end
local function bossGridCellKey(st, pos)
 local c = st.center
 local _, _, _, cIdx, ts = resolveGrid(st.cfg or ET.CFG, st)
 local gx = math.floor(((pos.x or 0) - c.x) / ts + cIdx + 0.5)
 local gy = math.floor(((pos.y or 0) - c.y) / ts + cIdx + 0.5)
 return tostring(gx) .. ":" .. tostring(gy)
end

-- Per-unit Arena.step behaviorHook: routes Elder Titan around collapsed/rising pits
-- using the Lua tile-graph A* solver and holds safely at the intact rim when surrounded.
function ET.steerBehavior(st, boss, target, range, ctx)
 if not st or st.closed or not isAlive(boss) or boss.wcBusy or st.restorative then
  return false
 end
 if not isAlive(target) then return false end
 local margin = (st.cfg and (st.cfg.pitMargin or st.cfg.footRadius)) or 56
 local fromPos = boss:GetAbsOrigin()
 local toPos = target:GetAbsOrigin()
 local nav = st.floorNav
 local function pointInPit(p)
  if nav then return nav:isPointInPit(p, margin) end
  return Floor.isPointInPit(st, p, margin)
 end
 local function segCrosses(a, b)
  if nav then return nav:segmentCrossesPit(a, b, margin) end
  return Floor.segmentCrossesPit(st, a, b, margin)
 end
 local function findPath(a, b)
  if nav then return nav:findSafePath(a, b, margin) end
  return Floor.findSafePath(st, a, b, margin)
 end
 local function clearPitState()
  st.pitPath = nil
  st.pitPathIndex = 1
  st.pitGoalKey = nil
  st.pitHoldingAtRim = false
 end
 local dist = tonumber(range)
 if dist == nil then
  dist = (toPos - fromPos):Length2D()
 end
 local attackRange = (boss.Script_GetAttackRange and boss:Script_GetAttackRange()) or (st.cfg and st.cfg.attackRange) or 175
 local meleeReach = math.max(attackRange, 180) + 60
 local bossSafe = not pointInPit(fromPos)
 if bossSafe and dist <= meleeReach then
  clearPitState()
  return false
 end
 if not segCrosses(fromPos, toPos) then
  clearPitState()
  return false
 end
 local tNow = now()
 local goalKey = bossGridCellKey(st, toPos)
 local rev = st.floorRevision or 0
 local needRepath = not st.pitPath
  or st.pitGoalKey ~= goalKey
  or st.pitPathRev ~= rev
  or tNow >= (st.pitRepathAt or 0)
 if needRepath then
  st.pitPath = findPath(fromPos, toPos)
  st.pitPathIndex = 1
  st.pitGoalKey = goalKey
  st.pitPathRev = rev
  st.pitRepathAt = tNow + ((st.cfg and st.cfg.pitRepathInterval) or 0.25)
 end
 local reach = (st.cfg and st.cfg.pitWaypointReach) or 96
 local path = st.pitPath
 if not path or #path == 0 then
  -- Target is unreachable across pits: pick the closest reachable live hero instead of freezing.
  local pool = (ctx and ctx.heroes) or st.team or {}
  local seen = { [target] = true }
  local alts = {}
  for _, h in pairs(pool) do
   if h and not seen[h] and isAlive(h) then
    seen[h] = true
    local hPos = h:GetAbsOrigin()
    local d = (hPos - fromPos):Length2D()
    local sortId = tostring((h.entindex and h:entindex()) or h)
    alts[#alts + 1] = { hero = h, pos = hPos, dist = d, id = sortId }
   end
  end
  table.sort(alts, function(a, b)
   if math.abs(a.dist - b.dist) > 1e-6 then return a.dist < b.dist end
   return a.id < b.id
  end)
  for _, cand in ipairs(alts) do
   local altHero, altPos, altDist = cand.hero, cand.pos, cand.dist
   if not segCrosses(fromPos, altPos) or (bossSafe and altDist <= meleeReach) then
    clearPitState()
    local curAtk = boss.GetAttackTarget and boss:GetAttackTarget()
    if boss.MoveToTargetToAttack and (curAtk ~= altHero or altDist > 260) then
     if boss.boss then boss.wcDiagOrders = (boss.wcDiagOrders or 0) + 1 end
     boss:MoveToTargetToAttack(altHero)
    end
    return true
   end
   local altPath = findPath(fromPos, altPos)
   if altPath and #altPath > 0 then
    local altIdx = 1
    while altIdx < #altPath and (altPath[altIdx] - fromPos):Length2D() <= reach do
     altIdx = altIdx + 1
    end
    local altWp = altPath[altIdx]
    if altWp then
     st.pitPath = altPath
     st.pitPathIndex = altIdx
     st.pitGoalKey = bossGridCellKey(st, altPos)
     st.pitPathRev = rev
     st.pitRepathAt = tNow + ((st.cfg and st.cfg.pitRepathInterval) or 0.25)
     st.pitHoldingAtRim = false
     if boss.MoveToPosition then boss:MoveToPosition(altWp) end
     boss.wcDiagPitDetours = (boss.wcDiagPitDetours or 0) + 1
     return true
    end
   end
  end
  st.pitHoldingAtRim = true
  if boss.Stop then boss:Stop() end
  if boss.FaceTowards then
   boss:FaceTowards(toPos)
  elseif boss.SetForwardVector then
   local dx, dy = toPos.x - fromPos.x, toPos.y - fromPos.y
   local d = math.sqrt(dx * dx + dy * dy)
   if d > 1 then boss:SetForwardVector(Vector(dx / d, dy / d, 0)) end
  end
  boss.wcDiagPitHolds = (boss.wcDiagPitHolds or 0) + 1
  return true
 end
 st.pitHoldingAtRim = false
 local idx = st.pitPathIndex or 1
 while idx < #path and (path[idx] - fromPos):Length2D() <= reach do
  idx = idx + 1
 end
 st.pitPathIndex = idx
 local wp = path[idx]
 if wp then
  if idx == #path and bossSafe and (wp - fromPos):Length2D() <= reach and dist <= meleeReach then
   clearPitState()
   return false
  end
  if boss.MoveToPosition then boss:MoveToPosition(wp) end
  boss.wcDiagPitDetours = (boss.wcDiagPitDetours or 0) + 1
  return true
 end
 return false
end

local function finishAstralAttack(st, interrupted, reason)
 local bosses = st and st.manager and st.manager.bosses
 if not bosses or not bosses.getBoss then return end
 local b = bosses:getBoss("elder_titan")
 if not b or not b.activeAttack or b.activeAttack.id ~= "astral_spirits" then return end
 if interrupted and bosses.interruptAttack then
  bosses:interruptAttack("elder_titan", reason or "interrupted")
 elseif bosses.finishAttack then
  bosses:finishAttack("elder_titan", "astral_spirits")
 else
  b.activeAttack = nil
  b.busyUntil = 0
 end
end
local function close(st)
 if not st or st.closed then return end
 st.closed=true
 interruptRestorative(st)
 for _,sp in ipairs(st.spirits) do Spirit.dispose(sp,st) end
 st.spirits={}
 st.reservedTiles={}
 st.heroMotion={}
 Split.clear(st)
 Floor.clear(st.manager,st)
 if st.boss and not st.boss:IsNull() then
  st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
  st.boss:RemoveModifierByName("modifier_wc_et_return")
  st.boss:RemoveModifierByName("modifier_wc_et_cleave")
  st.boss.wcBusy=nil
  st.boss.wcBehaviorHook=nil
  st.boss.wcEtState=nil
 end
 st.pitPath=nil
 st.pitPathIndex=1
 st.pitHoldingAtRim=false
 st.floorNav=nil
 st.castLockUntil=0
 finishAstralAttack(st,true,"closed")
 st.bonusStacks=0
 for h in pairs(st.affected) do clearHero(h) end
 for _,h in pairs(st.team or {}) do clearHero(h) end
 st.affected={}
end
local function frame(st)
 if st.closed then return end
 if not isAlive(st.boss) then close(st) return end
 if GameRules:IsGamePaused() then return .03 end
 local tNow=now()
 ET.recordHeroMotion(st,tNow)
 if st.castLockUntil and st.castLockUntil>0 and tNow>=st.castLockUntil then
  st.castLockUntil=0
  if not (st.split and not st.split.started) and not st.restorative then
   st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
   st.boss.wcBusy=nil
  end
  finishAstralAttack(st,false)
 end
 if st.boss:IsStunned() or st.boss:IsHexed() then
  if st.restorative then interruptRestorative(st) end
  if st.split and not st.split.started then Split.clear(st) end
  if st.castLockUntil and st.castLockUntil>0 then
   st.castLockUntil=0
   st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
   st.boss.wcBusy=nil
   finishAstralAttack(st,true,"cc_interrupted")
  end
 end
 if st.restorative and tNow>=st.restorative.due then
  finishRestorative(st)
 end
 for i=#st.spirits,1,-1 do
  local sp=st.spirits[i]
  local done,hitCount=Spirit.tick(st,sp)
  if done then
   if isAlive(st.boss) and sp.state=="return" then
    st.totalSpiritReturns=(st.totalSpiritReturns or 0)+1
    if hitCount>0 and sp.stompCycleId==st.floorCycle then
     st.bonusStacks=(st.bonusStacks or 0)+hitCount
     local buff=st.boss:AddNewModifier(st.boss,nil,"modifier_wc_et_return",{})
     if buff then buff:SetStackCount(st.bonusStacks) end
     st.boss:EmitSound("Hero_ElderTitan.AncestralSpirit.Buff")
     Trace.log("boss",2,"ET_RETURN",st.bonusStacks)
    end
   end
   Spirit.dispose(sp,st)
   table.remove(st.spirits,i)
  end
 end
 if st.split then Split.tick(st) end
 Floor.tick(st.manager,st)
 -- 30 Hz safety rim-clamp prevents Elder Titan momentum/overshoot from stepping into open pits.
 local externallyControlled = st.boss.wcForcedMotion
  or (st.boss.IsCurrentlyHorizontalMotionControlled and st.boss:IsCurrentlyHorizontalMotionControlled())
  or (st.boss.HasModifier and (
   st.boss:HasModifier("modifier_wc_et_fall")
   or st.boss:HasModifier("modifier_pudge_meat_hook")
   or st.boss:HasModifier("modifier_wc_flight")
  ))
 if not st.closed and isAlive(st.boss) and not externallyControlled then
  local bPos=st.boss:GetAbsOrigin()
  local margin=(st.cfg and (st.cfg.pitMargin or st.cfg.footRadius)) or 56
  local nav=st.floorNav
  local clamped,didClamp
  if nav then
   clamped,didClamp=nav:clampToSafeRim(bPos,st.lastSafePos,margin)
  else
   clamped,didClamp=Floor.clampToSafeRim(st,bPos,st.lastSafePos,margin)
  end
  if didClamp then
   st.boss:SetAbsOrigin(clamped)
   st.boss.wcDiagRimClamps=(st.boss.wcDiagRimClamps or 0)+1
  else
   st.lastSafePos=bPos
  end
 end
 if tNow>=st.auraAt then updateOrder(st) st.auraAt=tNow+.1 end
 return .03
end

function ET.precache(ctx)
 PrecacheUnitByNameSync(ET.CFG.unitName,ctx)
 PrecacheUnitByNameSync(ET.CFG.spiritUnitName,ctx)
 for _,path in ipairs(gear) do PrecacheResource("model",path,ctx) end
 Floor.precache(ctx)
 PrecacheResource("particle",ET.ASSETS.stompFx,ctx)
 PrecacheResource("particle",ET.ASSETS.splitterFx,ctx)
 PrecacheResource("particle",ET.ASSETS.ambient,ctx)
 PrecacheResource("particle",ET.ASSETS.magic,ctx)
 PrecacheResource("particle",ET.ASSETS.bodyCast,ctx)
 PrecacheResource("particle",ET.ASSETS.spiritCast,ctx)
 PrecacheResource("particle",ET.ASSETS.ring,ctx)
 PrecacheResource("particle","particles/generic_gameplay/generic_stunned.vpcf",ctx)
 for _,suffix in ipairs({"natural_order_magical","natural_order_physical","ancestral_spirit_buff"}) do
  PrecacheResource("particle","particles/units/heroes/hero_elder_titan/elder_titan_"..suffix..".vpcf",ctx)
 end
 PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts",ctx)
end

function ET.init()
 LinkLuaModifier("modifier_wc_et_fall","winter/bosses/titan_modifiers",LUA_MODIFIER_MOTION_VERTICAL)
 LinkLuaModifier("modifier_wc_et_splitter_pull","winter/bosses/titan_modifiers",LUA_MODIFIER_MOTION_HORIZONTAL)
 for _,name in ipairs({
  "modifier_wc_et_cast_lock",
  "modifier_wc_et_projection",
  "modifier_wc_et_return",
  "modifier_wc_et_order_body",
  "modifier_wc_et_order_spirit",
  "modifier_wc_et_slow",
  "modifier_wc_et_stun",
  "modifier_wc_et_cleave",
 }) do
  LinkLuaModifier(name,"winter/bosses/titan_modifiers",LUA_MODIFIER_MOTION_NONE)
 end
 Registry.register({
  id = "boss_elder_titan",
  title = "Древний Титан (Elder Titan)",
  kind = "boss",
  duration = ET.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local effCfg = ET.effectiveCfg(ET.CFG)
   local prof = ArenaCfg and ArenaCfg.active and ArenaCfg.active()
   local spawnOffsetY = (prof and prof.id ~= "current_6000" and prof.bossSpawns and prof.bossSpawns.defaultOffsetY) or 600
   local boss = CreateUnitByName(ET.CFG.unitName, c + Vector(0, spawnOffsetY, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "elder_titan"
   boss.wcCategory = "boss"
   BossImmunity.apply(boss)
   if boss.AddNewModifier then
    boss:AddNewModifier(boss,nil,"modifier_wc_et_cleave",{})
   end
   mgr:trackEntity(boss, "boss_elder_titan")
   -- npc_dota_creature does not equip the default hero wearables.
   -- Pilot: when useNativeWearables is true, Creature.AttachWearables in npc_units_custom.txt handles cosmetics.
   -- Rollback coupling: setting useNativeWearables = false requires removing AttachWearables KV too.
   if not ET.CFG.useNativeWearables then
    for _,path in ipairs(gear) do
     local item=SpawnEntityFromTableSynchronous("prop_dynamic",{model=path,solid=0,origin=boss:GetAbsOrigin()})
     if item then
      mgr:trackEntity(item,"et_equipment")
      if item.FollowEntity then item:FollowEntity(boss,true) end
     end
    end
   end
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local gMin, gMax, gCount, cIdx, tsEff = resolveGrid(effCfg, nil)
   local st = {
    boss = boss,
    center=c,
    gridMin = gMin,
    gridMax = gMax,
    gridCount = gCount,
    centerIdx = cIdx,
    gridHalf = (gMax - gMin) * 0.5,
    tileSize = tsEff,
    tiles = ET.buildTileGrid({ x = c.x, y = c.y, z = c.z }, effCfg),
    spirits = {},
    reservedTiles = {},
    heroMotion = {},
    nextActionAt = GameRules:GetGameTime() + 3.0,
    floorCycle = 1,
    floorRevision = 0,
    bonusStacks = 0,
    totalSpiritReturns = 0,
    castLockUntil = 0,
    restorative = nil,
    restorativeRetryAt = 0,
    pitPath = nil,
    pitPathIndex = 1,
    pitGoalKey = nil,
    pitPathRev = 0,
    pitRepathAt = 0,
    pitHoldingAtRim = false,
    lastSafePos = boss:GetAbsOrigin(),
    effects=ET,cfg=effCfg,fx=ET.ASSETS,team=mgr.team,manager=mgr,floor=Floor,inside=ET.isInsideTile,
    affected={},falls={},damage=Driver.damage,auraAt=0,
   }
   st.floorNav = Floor.bind(st)
   boss.wcEtState = st
   boss.wcBehaviorHook = function(u, target, range)
    return ET.steerBehavior(st, u, target, range)
   end
   encState.etState = st
   for _,tile in pairs(st.tiles) do Floor.mount(tile,st.cfg,st.manager) end
   Driver.register(mgr,{
    id = "elder_titan",
    kind = "elder_titan",
    entity = boss,
    phases = {
     { id = "phase_1", minHpPct = 55 },
     { id = "phase_2", minHpPct = 0 },
    },
    patterns = {
     {
      id = "astral_spirits",
      cooldown = effCfg.spiritCooldown or effCfg.spiritCastInterval or ET.CFG.spiritCooldown,
      priority = 3.5,
      execute = function()
       if not ET.castAstralSpirits(mgr, st) then
        error("astral_spirits_unavailable", 0)
       end
       st.nextActionAt = math.max(st.nextActionAt or 0, now() + 2.5)
      end,
     },
     { id = "splitter_line", cooldown = 11, priority = 1.5, major = true },
     { id = "splitter_cross", cooldown = 13, priority = 1.7, major = true, prefersCluster = true },
     { id = "splitter_radial", cooldown = 15, priority = 1.8, major = true },
    },
   })
   boss:SetContextThink(DoUniqueString("et_frame"),function()
    local ok,result=pcall(frame,st)
    if ok then return result end
    st.error=tostring(result)
    print("[WC][ET] frame error "..st.error)
    close(st)
    return nil
   end,.03)
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.etState
   if not st then return end
   if not isAlive(st.boss) then close(st) return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local tNow = GameRules:GetGameTime()
   local bState=mgr.bosses:getBoss("elder_titan")
   if st.closed then return end
   local targets=Driver.tick(mgr,bState,world,tNow)
   if (mgr.arena and mgr.arena.aiPaused) or (mgr.bosses and mgr.bosses.aiPaused) or (bState and bState.aiPaused) or st.boss.wcAiPaused then
    return
   end
   if bossFree(st) and not st.boss:IsStunned() and not st.boss:IsHexed() and tNow>=(st.restorativeRetryAt or 0) then
    local stats=Floor.getDestructionStats(st)
    if stats.exceedsThreshold then
     if ET.castRestorativeStomp(mgr,st,false) then
      st.nextActionAt=tNow+2.5
     end
     return
    end
   end
   if not targets or not bossFree(st) or tNow<st.nextActionAt then return end
   local pat,hint=Driver.choose(mgr,bState,world,tNow,targets)
   if not pat then return end
   if pat=="astral_spirits" and #st.spirits>0 then
    mgr.bosses:setPatternCooldown(bState.id,"astral_spirits",1.5)
    return
   end
   if pat~="astral_spirits" and st.split then
    mgr.bosses:setPatternCooldown(bState.id,pat,1.5)
    return
   end
   local patterns={splitter_line="single_line",splitter_cross="cross_split",splitter_radial="radial_fissure"}
   local issued=Driver.issue(mgr,bState,pat,hint.target,function()
    if pat=="astral_spirits" then return ET.castAstralSpirits(mgr,st) end
    return ET.castEarthSplitter(mgr,st,patterns[pat])
   end)
   if issued then
    st.nextActionAt=tNow+(pat=="astral_spirits" and 2.5 or 3.5)
   end
  end,
  onCleanup=function(mgr,state)
   close(state.etState)
   state.etState=nil
  end,
 })
end
return ET
