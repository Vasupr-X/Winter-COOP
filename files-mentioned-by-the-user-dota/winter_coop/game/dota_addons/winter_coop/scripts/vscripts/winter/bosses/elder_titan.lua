local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.3 + R7 Multi-Spirit Rework Boss: Elder Titan
-- Persistent collapsible arena tiles (chasms costing 1 heart), ~6 independent Astral Spirits
-- with Echo Stomp + return damage accumulation, Restorative Echo Stomp at >50% floor loss,
-- and 3 Earth Splitter patterns (single_line, cross_split, radial_fissure).
local Registry = require("winter.encounters.registry")

local Trace = require("winter.trace")

local ET = {}

ET.CFG = {
 unitName = "npc_winter_elder_titan_boss",
 spiritUnitName = "npc_winter_et_spirit",
 duration = 300,
 tileSize = 480, -- [П]
 gridHalf = 2, -- 5x5 collapsible tile grid [П]
 spiritCount = 6, -- [П] ~6 Astral Spirits (1 per living hero + distinct arena anchors)
 minSpiritSeparation = 380, -- [П] minimum separation between planned spirit destinations
 minSpiritStompSeparation = 260, -- [П] anti-clustering distance between simultaneous stomps
 spiritMinSeekTime = 0.45, -- [П] minimum pursue seek duration before stomp
 spiritMaxChaseTime = 3.2, -- [П] cap chase duration to prevent infinite kiting
 spiritStompTriggerRange = 240, -- [П] hero proximity trigger range for pursue spirits
 spiritAnchorStagger = 0.25, -- [П] independent stagger delay across anchor spirits
 spiritCastInterval = 14, -- [П] astral_spirits pattern cooldown
 speed = 900, -- [П]
 touchRadius = 275, -- [П]
 touchDamage = 50, -- [П] pass-through chip damage only (never grants Titan buff stacks)
 auraRadius = 375, -- [П]
 orderPct = 100, -- [П]
 bonusDamagePerHero = 35, -- [П] pre-attack bonus damage per unique stomp-hit hero returned
 bonusArmorPerHero = 0, -- [П] bonus armor per unique stomp-hit hero returned
 bonusDamage = 35, -- [П] alias for bonusDamagePerHero
 bonusArmor = 0, -- [П] alias for bonusArmorPerHero
 dropTime = 0.42, -- [П]
 dropDepth = 320, -- [П]
 footRadius = 56, -- [П]
 slab = "models/wc_et/slab.vmdl",
 pit = "models/wc_et/pit.vmdl",
 echoStompWindup = 1.6, -- [П] spirit Echo Stomp windup
 echoStompRadius = 380, -- [П] spirit Echo Stomp radius
 echoStompDamage = 240, -- [П] spirit Echo Stomp magical damage
 echoStompSleep = 2.6, -- [П] spirit Echo Stomp sleep duration
 restorativeThreshold = 0.50, -- AUTHORITATIVE: strictly > 50% destroyed destructible tiles
 restorativeStompWindup = 2.2, -- [П] Titan Restorative Echo Stomp windup
 restorativeStompRadius = 850, -- [П] Titan Restorative Echo Stomp large AoE radius
 restorativeStompDamage = 320, -- [П] Titan Restorative Echo Stomp physical damage
 restorativeStompStun = 2.0, -- [П] Titan Restorative Echo Stomp true stun duration
 restorativeRetryDelay = 1.5, -- [П] retry delay if Restorative Echo Stomp is interrupted
 splitterWindup = 2.4, -- [П]
 splitterLength = 1900, -- [П]
 splitterWidth = 280, -- [П]
 splitterDamage = 380, -- [П]
 splitSpeed = 1100, -- [П]
 castPoint = 0.4, -- [П]
 slow = 50, -- [П]
 slowDuration = 5, -- [П]
 north = 4000, -- [П]
 laneSpacing = 960, -- [П]
 squareRadii = { 950, 420 }, -- [П]
 layerGap = 0.55, -- [П]
}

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

local function tileWorldCenter(center, gx, gy)
 return {
  x = center.x + gx * ET.CFG.tileSize,
  y = center.y + gy * ET.CFG.tileSize,
  z = center.z or 0,
 }
end

function ET.buildTileGrid(center)
 local tiles = {}
 for gx = -ET.CFG.gridHalf, ET.CFG.gridHalf do
  for gy = -ET.CFG.gridHalf, ET.CFG.gridHalf do
   local id = makeTileId(gx, gy)
   tiles[id] = {
    id = id,
    gx = gx,
    gy = gy,
    center = tileWorldCenter(center, gx, gy),
    halfSize = ET.CFG.tileSize * 0.5,
    destructible = true,
    warnCount = 0,
    state = "solid", -- solid | warning | collapsed
    collapsed = false,
    prop = nil,
    blocker = nil,
    fx = nil,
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
for _,slot in ipairs({"hammer","totem","bracer","hair","shoulder"}) do
 gear[#gear+1]="models/heroes/elder_titan/elder_titan_"..slot..".vmdl"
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
  local restored=Floor.restoreAll(st.manager,st)
  st.floorCycle=(st.floorCycle or 1)+1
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
 end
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
 if tNow>=st.auraAt then updateOrder(st) st.auraAt=tNow+.1 end
 return .03
end

function ET.precache(ctx)
 PrecacheUnitByNameSync(ET.CFG.unitName,ctx)
 PrecacheUnitByNameSync(ET.CFG.spiritUnitName,ctx)
 for _,path in ipairs(gear) do PrecacheResource("model",path,ctx) end
 PrecacheResource("model",ET.CFG.slab,ctx)
 PrecacheResource("model",ET.CFG.pit,ctx)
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
   local boss = CreateUnitByName(ET.CFG.unitName, c + Vector(0, 600, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "elder_titan"
   boss.wcCategory = "boss"
   mgr:trackEntity(boss, "boss_elder_titan")
   -- npc_dota_creature does not equip the default hero wearables.
   for _,path in ipairs(gear) do
    local item=SpawnEntityFromTableSynchronous("prop_dynamic",{model=path,solid=0,origin=boss:GetAbsOrigin()})
    if item then
     mgr:trackEntity(item,"et_equipment")
     if item.FollowEntity then item:FollowEntity(boss,true) end
    end
   end
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local st = {
    boss = boss,
    center=c,
    tiles = ET.buildTileGrid({ x = c.x, y = c.y, z = c.z }),
    spirits = {},
    nextActionAt = GameRules:GetGameTime() + 3.0,
    floorCycle = 1,
    bonusStacks = 0,
    totalSpiritReturns = 0,
    castLockUntil = 0,
    restorative = nil,
    restorativeRetryAt = 0,
    effects=ET,cfg=ET.CFG,fx=ET.ASSETS,team=mgr.team,manager=mgr,floor=Floor,inside=ET.isInsideTile,
    affected={},falls={},damage=Driver.damage,auraAt=0,
   }
   encState.etState = st
   for _,tile in pairs(st.tiles) do Floor.mount(tile,st.cfg) end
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
