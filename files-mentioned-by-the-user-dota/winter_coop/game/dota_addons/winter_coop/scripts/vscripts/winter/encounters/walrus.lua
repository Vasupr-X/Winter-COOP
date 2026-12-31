-- Normal Encounter #7 (R8 04_ENCOUNTERS/07_walrus.md): Walrus Ballet (Моржогры).
-- Replaces Meepo in the active 9 normal encounters (Meepo remains preserved as deferred).
-- Strictly 2 unit types (no 3rd captain, no Ice Shards/Snowball):
--   1. walrus_small: ordinary melee enemy, Chen-tameable, no active ability.
--   2. walrus_large: 6-8 concurrent constantly jumping walruses (4.0s arc, predictable landing zone,
--      melee-attackable throughout the entire arc, NOT Chen-tameable, no auto-attacks).
local ArenaCfg=require("winter.arena_cfg")
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")

local Walrus={
 cfg={
  encounter={
   id="walrus",title="Моржогры",duration=180,maxTotalEnemies=64,
   initialSmallCount=6,reinforceBase=5,reinforceInterval=12,reinforceMinInterval=8,
   pool={"walrus_small"},
   useActDensity=true,
  },
  large={
   jumpDuration=4.0,       -- [У] R8 07_walrus.md §5.2: 4 seconds per jump
   rejumpDelay=0.15,       -- [Э] minimal pause between consecutive jumps
   jumpDistance=475,       -- [Э] ~475u horizontal travel (~119 u/s)
   jumpHeight=100,         -- [Э] moderate visual lift; unit remains melee-attackable on ground XY
   landingRadius=210,      -- [О] landing danger zone radius
   landingDamage=165,      -- [О] landing impact damage
   maxConcurrent=8,        -- [У] ~6-8 concurrent large jumpers across the arena
   initialCount=6,         -- [У] initial large jumpers distributed across arena sectors
   tickInterval=0.03,      -- ~33 Hz smooth ground-XY arc
  },
  assets={
   units={"npc_winter_walrus_small","npc_winter_walrus_large"},
   particles={
    telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
    impact="particles/units/heroes/hero_centaur/centaur_warstomp.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_tusk.vsndevts",
    "soundevents/game_sounds_heroes/game_sounds_centaur.vsndevts",
   },
   sounds={
    impact="Hero_Centaur.HoofStomp",
   },
  },
 },
 runtime={timers={},states={},jumps={},largeUnits={},seq=0},
}

local C=Walrus.cfg
local SESSION="walrus"

local function isWalrusAlive(u)
 if not E.isAlive(u) then return false end
 if u.wcTamed then return false end
 if u.GetHealth and u:GetHealth()<=0 then return false end
 return true
end

function Walrus.isTameable(kindOrUnit)
 local k=type(kindOrUnit)=="string" and kindOrUnit or (kindOrUnit and (kindOrUnit.wcKind or (kindOrUnit.GetUnitName and kindOrUnit:GetUnitName())) or "")
 return k=="walrus_small" or k=="npc_winter_walrus_small"
end

function Walrus.pickNextLanding(origin,center,sectorIdx)
 local L=C.large
 local baseAng=((sectorIdx or 1)*2.39996)+(math.random()*0.9-0.45)
 local target={
  x=(origin.x or 0)+math.cos(baseAng)*L.jumpDistance,
  y=(origin.y or 0)+math.sin(baseAng)*L.jumpDistance,
  z=origin.z or 0,
 }
 local limit=ArenaCfg.courtLimit and ArenaCfg.courtLimit(160) or 1760
 local cx,cy=(center and center.x or 0),(center and center.y or 0)
 if math.abs(target.x-cx)>limit or math.abs(target.y-cy)>limit then
  local toCenter=E.flatDir(origin,{x=cx,y=cy,z=0})
  target.x=(origin.x or 0)+toCenter.x*L.jumpDistance
  target.y=(origin.y or 0)+toCenter.y*L.jumpDistance
 end
 if ArenaCfg.clampPointToCourt then
  local clamped=ArenaCfg.clampPointToCourt(E.toVector(center or {x=0,y=0,z=0}),E.toVector(target),160)
  if clamped then target={x=clamped.x,y=clamped.y,z=clamped.z} end
 end
 local g=E.groundPos(target)
 if g then target={x=g.x or target.x,y=g.y or target.y,z=g.z or target.z} end
 return target
end

function Walrus.cancelJump(u,reason)
 local j=Walrus.runtime.jumps[u]
 if not j then return end
 Walrus.runtime.jumps[u]=nil
 j.cancelled=true
 if j.teleFx then E.cutParticle(j.teleFx,true) j.teleFx=nil end
 if j.hazardId then
  local em=E.getEM()
  if em and em.removeHazard then pcall(em.removeHazard,em,j.hazardId,reason or "cancelled") end
  j.hazardId=nil
 end
 if j.cancelTimer then pcall(j.cancelTimer) j.cancelTimer=nil end
end

function Walrus.startJump(u,center,sectorIdx)
 if not isWalrusAlive(u) or E.isAiPaused(u) then return false end
 Walrus.cancelJump(u,"restart")
 local L=C.large
 local startPos=E.getPos(u)
 local targetPos=Walrus.pickNextLanding(startPos,center,sectorIdx)
 local startTime=E.now()
 Walrus.runtime.seq=Walrus.runtime.seq+1
 local hzId="walrus_land_"..tostring(Walrus.runtime.seq)
 local teleFx=E.createParticle(C.assets.particles.telegraph,targetPos,nil,L.landingRadius,SESSION)
 local em=E.getEM()
 if em and em.registerHazard then
  pcall(em.registerHazard,em,{
   id=hzId,kind="walrus_landing",shape="circle",pos=targetPos,radius=L.landingRadius,
   owner=u,expiresAt=startTime+L.jumpDuration,telegraph=true,severity=2,
   tags={"normal_walrus","landing"},
  })
 end
 local j={
  unit=u,startPos=startPos,targetPos=targetPos,startTime=startTime,
  teleFx=teleFx,hazardId=hzId,cancelled=false,sectorIdx=(sectorIdx or 1)+1,
 }
 Walrus.runtime.jumps[u]=j
 u.wcBusy=true
 if u.SetForwardVector then
  local d=E.flatDir(startPos,targetPos)
  pcall(u.SetForwardVector,u,E.toVector(d))
 end
 j.cancelTimer=E.scheduleTimer(Walrus.runtime.timers,L.tickInterval,function()
  if j.cancelled or not isWalrusAlive(u) then
   Walrus.cancelJump(u,"unit_dead")
   return nil
  end
  if E.isAiPaused(u) then
   j.startTime=j.startTime+0.1
   return 0.1
  end
  local elapsed=E.now()-j.startTime
  local f=math.min(1,math.max(0,elapsed/L.jumpDuration))
  local nx=j.startPos.x+(j.targetPos.x-j.startPos.x)*f
  local ny=j.startPos.y+(j.targetPos.y-j.startPos.y)*f
  local groundZ=(GetGroundHeight and GetGroundHeight(E.toVector({x=nx,y=ny,z=0}),u)) or j.targetPos.z or j.startPos.z or 0
  local nz=groundZ+4*L.jumpHeight*f*(1-f)
  if u.SetAbsOrigin then pcall(u.SetAbsOrigin,u,E.toVector({x=nx,y=ny,z=nz})) end
  if f<1 then return L.tickInterval end
  -- Landing impact
  if j.teleFx then E.cutParticle(j.teleFx,true) j.teleFx=nil end
  if j.hazardId then
   local emNow=E.getEM()
   if emNow and emNow.removeHazard then pcall(emNow.removeHazard,emNow,j.hazardId,"impact") end
   j.hazardId=nil
  end
  Walrus.runtime.jumps[u]=nil
  if FindClearSpaceForUnit then pcall(FindClearSpaceForUnit,u,E.toVector(j.targetPos),true) end
  E.popParticle(C.assets.particles.impact,j.targetPos,nil,L.landingRadius)
  if EmitSoundOnLocationWithCaster then
   pcall(EmitSoundOnLocationWithCaster,E.toVector(j.targetPos),C.assets.sounds.impact,u)
  end
  if FindUnitsInRadius and ApplyDamage then
   local targets=FindUnitsInRadius(
    u:GetTeamNumber(),E.toVector(j.targetPos),nil,L.landingRadius,
    DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,
    DOTA_UNIT_TARGET_FLAG_NONE,FIND_ANY_ORDER,false
   )
   for _,t in ipairs(targets or {}) do
    if E.isAlive(t) then
     pcall(ApplyDamage,{
      victim=t,attacker=u,damage=L.landingDamage,
      damage_type=DAMAGE_TYPE_PHYSICAL,
     })
    end
   end
  end
  -- Schedule next jump immediately after minimal pause
  E.scheduleTimer(Walrus.runtime.timers,L.rejumpDelay,function()
   if isWalrusAlive(u) and not E.isAiPaused(u) then Walrus.startJump(u,center,j.sectorIdx) end
   return nil
  end,nil,SESSION)
  return nil
 end,nil,SESSION)
 return true
end

function Walrus.setupUnit(u,kind)
 if not u then return end
 u.wcKind=kind
 if kind=="walrus_large" then
  u.wcUntameable=true
  u.wcNoAutoAttack=true
  u.wcBusy=true
  Walrus.runtime.largeUnits[u]=true
  if u.SetIdleAcquire then pcall(u.SetIdleAcquire,u,false) end
  if u.SetAcquisitionRange then pcall(u.SetAcquisitionRange,u,0) end
 end
end

function Walrus.cleanup(reason)
 for u in pairs(Walrus.runtime.jumps) do
  Walrus.cancelJump(u,reason or "cleanup")
 end
 Walrus.runtime.jumps={}
 Walrus.runtime.largeUnits={}
 Walrus.runtime.states={}
 E.cancelBucket(Walrus.runtime.timers)
 E.clearSession(SESSION,true)
end

function Walrus.buildDefinition()
 local enc=C.encounter
 return {
  id=enc.id,title=enc.title,kind="normal",
  duration=enc.duration,pool=enc.pool,useActDensity=enc.useActDensity,
  limits={maxTotalEnemies=enc.maxTotalEnemies,perKindCap={walrus_large=C.large.maxConcurrent}},
  onStart=function(mgr,st)
   Walrus.cleanup("start")
   local center=(mgr and mgr.arena and mgr.arena.center) or {x=0,y=0,z=0}
   if mgr and mgr.setReinforcementPolicy then
    mgr:setReinforcementPolicy({
     enabled=true,useActDensity=true,baseCount=enc.reinforceBase,
     interval=enc.reinforceInterval,minInterval=enc.reinforceMinInterval,
     cap=(st and st.liveCap) or enc.maxTotalEnemies,pool=enc.pool,
    })
   end
   if mgr and mgr.queueGroup then
    mgr:queueGroup({
     groupId="walrus_start",waveIndex=0,unitKind="walrus_small",pool={"walrus_small"},
     count=enc.initialSmallCount,category="ordinary",role="walrus_small",telegraphed=true,
    })
   end
   local nowT=E.now()
   for i=1,C.large.initialCount do
    local ang=(i/C.large.initialCount)*math.pi*2
    local spawnPos=E.groundPos({x=(center.x or 0)+math.cos(ang)*950,y=(center.y or 0)+math.sin(ang)*950,z=center.z or 0})
    local u=mgr and mgr.spawnUnit and mgr:spawnUnit("walrus_large",spawnPos,{category="ordinary",role="walrus_large"})
    if u then
     Walrus.setupUnit(u,"walrus_large")
     local delay=(i-1)*0.45
     u.wcJumpReadyAt=nowT+delay
     E.scheduleTimer(Walrus.runtime.timers,delay,function()
      if isWalrusAlive(u) then Walrus.startJump(u,center,i) end
      return nil
     end,nil,SESSION)
    end
   end
  end,
  onTick=function(mgr)
   local center=(mgr and mgr.arena and mgr.arena.center) or {x=0,y=0,z=0}
   local nowT=E.now()
   local liveLarge=0
   for u in pairs(Walrus.runtime.largeUnits) do
    if isWalrusAlive(u) then
     liveLarge=liveLarge+1
     if not Walrus.runtime.jumps[u] and not E.isAiPaused(u) and nowT>=(u.wcJumpReadyAt or 0) then
      Walrus.startJump(u,center,liveLarge)
     end
    else
     Walrus.cancelJump(u,"unit_dead")
     Walrus.runtime.largeUnits[u]=nil
    end
   end
  end,
  onCleanup=function(_,_,reason) Walrus.cleanup(reason) end,
 }
end

function Walrus.precache(ctx)
 if not ctx then return end
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Walrus.init(testTools)
 Registry.register(Walrus.buildDefinition())
 if testTools and testTools.registerUnit then
  testTools:registerUnit({kind="walrus_small",title="Моржогр (малый)",unitName="npc_winter_walrus_small",category="ordinary",encounterId="walrus"})
  testTools:registerUnit({kind="walrus_large",title="Моржогр (большой прыгун)",unitName="npc_winter_walrus_large",category="medium",encounterId="walrus",onSpawn=function(u)
   Walrus.setupUnit(u,"walrus_large")
   Walrus.startJump(u,{x=0,y=0,z=0},1)
  end})
 end
 if testTools and testTools.registerProvider then
  testTools:registerProvider({
   id="walrus",
   title="Моржогры (R8)",
   category="encounters",
   actions={
    {
     id="walrus.start",
     label="Запустить стычку Моржогров",
     run=function(ctx)
      if ctx and ctx.tools and ctx.tools.execute then
       return ctx.tools:execute(ctx.playerId or 0,"encounter.start",{encounterId="walrus"})
      end
      local em=ctx and ctx.encounters or E.getEM()
      if em and em.start then em:start("walrus",1,E.now()) end
      return true,"walrus started"
     end,
    },
   },
  })
 end
end

return Walrus
