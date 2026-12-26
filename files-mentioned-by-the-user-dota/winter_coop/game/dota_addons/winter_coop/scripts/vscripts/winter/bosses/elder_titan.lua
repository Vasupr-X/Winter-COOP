local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.3 + R7 Multi-Spirit & Hammer Floor Rework Boss: Elder Titan
-- Persistent collapsible Hammer func_brush arena tiles (chasms costing 1 heart),
-- ~6 independent Astral Spirits with Echo Stomp + return damage accumulation,
-- Restorative Echo Stomp at >50% floor loss, and 3 Earth Splitter patterns
-- (single_line, cross_split, radial_fissure).
local Registry = require("winter.encounters.registry")
local ArenaCfg = require("winter.arena_cfg")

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
 if etProf.gridHalf ~= nil then out.gridHalf = etProf.gridHalf end
 if etProf.tileSize ~= nil then out.tileSize = etProf.tileSize end
 if etProf.floorZ ~= nil then out.floorZ = etProf.floorZ end
 if etProf.brushMidZ ~= nil then out.brushMidZ = etProf.brushMidZ end
 if etProf.pitFloorZ ~= nil then out.pitFloorZ = etProf.pitFloorZ end
 if etProf.restorativeThreshold ~= nil then out.restorativeThreshold = etProf.restorativeThreshold end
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

local function tileWorldCenter(center, gx, gy, tileSize)
 local ts = tileSize or ET.effectiveCfg().tileSize
 return {
  x = center.x + gx * ts,
  y = center.y + gy * ts,
  z = center.z or 0,
 }
end

function ET.buildTileGrid(center, cfg)
 local eff = ET.effectiveCfg(cfg)
 local half = eff.gridHalf
 local ts = eff.tileSize
 local tiles = {}
 for gx = -half, half do
  for gy = -half, half do
   local id = makeTileId(gx, gy)
   tiles[id] = {
    id = id,
    gx = gx,
    gy = gy,
    center = tileWorldCenter(center, gx, gy, ts),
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
  and not st.split and not st.restorative
  and now()>=(st.castLockUntil or 0)
end

function ET.getFloorStats(st)
 return Floor.getDestructionStats(st)
end

local function clampArenaPoint(st,p)
 local c=st.center
 local maxBound=(st.cfg.gridHalf+0.35)*st.cfg.tileSize
 local x=math.max(c.x-maxBound,math.min(c.x+maxBound,p.x))
 local y=math.max(c.y-maxBound,math.min(c.y+maxBound,p.y))
 return GetGroundPosition(Vector(x,y,c.z or 128),nil)
end

local function minDistToPoints(p,pts)
 local best=math.huge
 for _,q in ipairs(pts) do
  local d=(p-q):Length2D()
  if d<best then best=d end
 end
 return best
end

-- Plan ~6 independent spirits: 1 pursuer per living hero + distinct arena anchor points.
function ET.planSpirits(st)
 local heroes={}
 local o=st.boss:GetAbsOrigin()
 for id,h in pairs(st.team) do
  if isAlive(h) then
   local p=GetGroundPosition(h:GetAbsOrigin(),nil)
   heroes[#heroes+1]={id=tostring(id),hero=h,pos=p,angle=math.atan2(p.y-o.y,p.x-o.x)}
  end
 end
 table.sort(heroes,function(a,b) return a.angle<b.angle or (a.angle==b.angle and a.id<b.id) end)
 if #heroes==0 then return {} end

 local targetTotal=math.max(st.cfg.spiritCount or 6,#heroes)
 local plans,chosen={},{}
 for _,rec in ipairs(heroes) do
  plans[#plans+1]={
   dest=rec.pos,
   targetHero=rec.hero,
   mode="pursue",
   index=#plans+1,
   anchorDelay=0,
  }
  chosen[#chosen+1]=rec.pos
 end

 if #plans<targetTotal then
  local candidates={}
  local keySeq=0
  local function addCand(pos,prio)
   keySeq=keySeq+1
   candidates[#candidates+1]={pos=clampArenaPoint(st,pos),prio=prio,key=keySeq,used=false}
  end

  -- 1. Midpoints between adjacent living heroes (when >= 2 heroes).
  local nh=#heroes
  if nh>=2 then
   local edgeCount=(nh==2) and 1 or nh
   for i=1,edgeCount do
    local a,b=heroes[i].pos,heroes[(i%nh)+1].pos
    addCand((a+b)*0.5,1)
   end
  end

  -- 2. Centers of intact destructible tiles (excluding Titan's current tile).
  local tileList={}
  for _,t in pairs(st.tiles or {}) do
   if Floor.isDestructible(t) and not t.collapsed and not ET.isInsideTile(o,t) then
    tileList[#tileList+1]=t
   end
  end
  table.sort(tileList,function(a,b) return tostring(a.id)<tostring(b.id) end)
  for _,t in ipairs(tileList) do
   addCand(Vector(t.center.x,t.center.y,t.center.z or 128),2)
  end

  -- 3. Compass ring points around arena center (clamped inside tile bounds).
  local c=st.center
  for _,r in ipairs({st.cfg.tileSize*1.4,st.cfg.tileSize*2.0}) do
   for k=0,7 do
    local ang=k*(math.pi/4)
    addCand(Vector(c.x+math.cos(ang)*r,c.y+math.sin(ang)*r,c.z or 128),3)
   end
  end

  local minSep=st.cfg.minSpiritSeparation or 380
  local stagger=st.cfg.spiritAnchorStagger or 0.25
  local anchorIdx=0
  while #plans<targetTotal do
   local bestMid,bestMidDist=nil,-1
   local bestTile,bestTileDist=nil,-1
   local bestSep,bestSepDist=nil,-1
   local bestAny,bestAnyDist=nil,-1
   for _,cand in ipairs(candidates) do
    if not cand.used then
     local d=minDistToPoints(cand.pos,chosen)
     if d>bestAnyDist or (math.abs(d-bestAnyDist)<1e-6 and bestAny and cand.key<bestAny.key) then
      bestAny,bestAnyDist=cand,d
     end
     if d>=minSep then
      if cand.prio==1 then
       if d>bestMidDist or (math.abs(d-bestMidDist)<1e-6 and bestMid and cand.key<bestMid.key) then
        bestMid,bestMidDist=cand,d
       end
      elseif cand.prio==2 then
       if d>bestTileDist or (math.abs(d-bestTileDist)<1e-6 and bestTile and cand.key<bestTile.key) then
        bestTile,bestTileDist=cand,d
       end
      end
      if d>bestSepDist or (math.abs(d-bestSepDist)<1e-6 and bestSep and (cand.prio<bestSep.prio or (cand.prio==bestSep.prio and cand.key<bestSep.key))) then
       bestSep,bestSepDist=cand,d
      end
     end
    end
   end
   local pick=bestMid or bestTile or bestSep or bestAny
   if not pick then break end
   pick.used=true
   anchorIdx=anchorIdx+1
   plans[#plans+1]={
    dest=pick.pos,
    targetHero=nil,
    mode="anchor",
    index=#plans+1,
    anchorDelay=(anchorIdx-1)*stagger,
   }
   chosen[#chosen+1]=pick.pos
  end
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
 if not bossFree(st) then return false end
 return Split.launch(st,pattern)
end
local function bossGridCellKey(st, pos)
 local c = st.center
 local ts = (st.cfg and st.cfg.tileSize) or ET.CFG.tileSize
 local gx = math.floor(((pos.x or 0) - c.x) / ts + 0.5)
 local gy = math.floor(((pos.y or 0) - c.y) / ts + 0.5)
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

local function close(st)
 if not st or st.closed then return end
 st.closed=true
 interruptRestorative(st)
 for _,sp in ipairs(st.spirits) do Spirit.dispose(sp,st) end
 st.spirits={}
 Split.clear(st)
 Floor.clear(st.manager,st)
 if st.boss and not st.boss:IsNull() then
  st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
  st.boss:RemoveModifierByName("modifier_wc_et_return")
  st.boss.wcBusy=nil
  st.boss.wcBehaviorHook=nil
 end
 st.pitPath=nil
 st.pitPathIndex=1
 st.pitHoldingAtRim=false
 st.floorNav=nil
 st.castLockUntil=0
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
 if st.castLockUntil and st.castLockUntil>0 and tNow>=st.castLockUntil then
  st.castLockUntil=0
  if not st.split and not st.restorative then
   st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
   st.boss.wcBusy=nil
  end
 end
 if st.boss:IsStunned() or st.boss:IsHexed() then
  if st.restorative then interruptRestorative(st) end
  if st.split and not st.split.started then Split.clear(st) end
  if st.castLockUntil and st.castLockUntil>0 then
   st.castLockUntil=0
   st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
   st.boss.wcBusy=nil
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
 for _,name in ipairs({
  "modifier_wc_et_cast_lock",
  "modifier_wc_et_projection",
  "modifier_wc_et_return",
  "modifier_wc_et_order_body",
  "modifier_wc_et_order_spirit",
  "modifier_wc_et_slow",
  "modifier_wc_et_stun",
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
   local st = {
    boss = boss,
    center=c,
    tiles = ET.buildTileGrid({ x = c.x, y = c.y, z = c.z }, effCfg),
    spirits = {},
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
     { id = "astral_spirits", cooldown = ET.CFG.spiritCastInterval, priority = 2.0 },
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
   local patterns={splitter_line="single_line",splitter_cross="cross_split",splitter_radial="radial_fissure"}
   local issued=Driver.issue(mgr,bState,pat,hint.target,function()
    if pat=="astral_spirits" then return ET.castAstralSpirits(mgr,st) end
    return ET.castEarthSplitter(mgr,st,patterns[pat])
   end)
   if issued then
    st.nextActionAt=tNow+4.2
   end
  end,
  onCleanup=function(mgr,state)
   close(state.etState)
   state.etState=nil
  end,
 })
end
return ET
