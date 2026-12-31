-- Unified Encounter Manager facade for normal encounters, boss fights, interactive arena objects,
-- event/world-state telemetry, temporary entity cleanup, and pluggable controller (Scripted / AI Director).
local Events=require("winter.encounters.events")
local Objects=require("winter.encounters.objects")
local BossPhase=require("winter.encounters.boss_phase")
local WorldState=require("winter.encounters.world_state")
local DirectorAPI=require("winter.encounters.director_api")
local ScriptedController=require("winter.encounters.scripted_controller")
local HordeAI=require("winter.ai.horde_ai")
local Registry=require("winter.encounters.registry")
local BossImmunity=require("winter.boss_immunity")
local DensityCfg=require("winter.encounters.density_cfg")

local Manager={}
Manager.__index=Manager

local function defaultTime()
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

function Manager.new(deps)
 deps=deps or {}
 local timeFn=deps.timeFn or defaultTime
 local events=Events.new({timeFn=timeFn,maxHistory=deps.maxHistory or 256,traceEnabled=deps.traceEnabled})
 local objects=Objects.new(events,{timeFn=timeFn,maxHazards=deps.maxHazards or 64})
 local bosses=BossPhase.new(events,{timeFn=timeFn})
 local world=WorldState.new({events=events,objects=objects,bosses=bosses,timeFn=timeFn,cacheTTL=deps.cacheTTL or 0.2})
 local director=DirectorAPI.new(events,{timeFn=timeFn,limits=deps.limits})

 local self=setmetatable({
  arena=deps.arena,
  combat=deps.combat,
  run=deps.run,
  runState=deps.runState,
  team=deps.team or {},
  timeFn=timeFn,
  events=events,
  objects=objects,
  bosses=bosses,
  world=world,
  director=director,
  hordeAI=HordeAI.new({timeFn=timeFn}),
  registry=Registry,
  active=nil,
  lastTickAt=nil,
  tempEntities={},
  tempParticles={},
  tempTimers={},
  zoneIds={},
 },Manager)

 director:setController(deps.controller or ScriptedController.new())
 events:on("*",function(ev)
  if ev.kind=="director_decision" or not self.active or not self.active.active then return end
  local ctx=self:_buildContext()
  local okS,snap=pcall(self.getWorldSnapshot,self,false)
  if not okS then snap=nil end
  pcall(self.director.onEvent,self.director,ctx,ev,snap)
 end)
 return self
end

function Manager:bind(deps)
 if deps.arena then self.arena=deps.arena end
 if deps.combat then self.combat=deps.combat end
 if deps.run then self.run=deps.run end
 if deps.runState then self.runState=deps.runState end
 if deps.team then self.team=deps.team end
 if self.run then Registry.registerDefaults(self.run) end
 if self.combat then
  self.combat.onZoneChange=function(action,zone)
   self:_syncCombatZone(action,zone)
  end
 end
 if self.run and self.run.config then
  self.director:setLimits({maxTotalEnemies=self.run.config.cap or 64})
 end
end

function Manager:_syncCombatZone(action,zone)
 if not zone then return end
 if action=="created" then
  local id="combat_zone_"..tostring(zone)
  self.zoneIds[zone]=id
  self.objects:registerHazard({
   id=id,
   kind=zone.blood and "blood_rite" or "the_calling",
   shape="circle",
   pos=zone.pos and {x=zone.pos.x,y=zone.pos.y,z=zone.pos.z} or nil,
   radius=zone.r or 0,
   owner=zone.owner,
   createdAt=zone.at,
   expiresAt=zone.ends,
   telegraph=zone.blood==true,
   severity=zone.blood and 3 or 2,
   tags={zone.blood and "captain_blood" or "captain_prophet"},
  })
 elseif action=="updated" then
  local id=self.zoneIds[zone]
  if id then self.objects:updateHazard(id,{radius=zone.r}) end
 elseif action=="removed" then
  local id=self.zoneIds[zone]
  if id then
   self.objects:removeHazard(id,"combat_zone_ended")
   self.zoneIds[zone]=nil
  end
 end
end

function Manager:setController(controller)
 self.director:setController(controller)
end

function Manager:getController()
 return self.director:getController()
end

function Manager:useAIDirector(enable)
 if enable then
  local AIDirector=require("winter.ai.director")
  self.aiDirector=self.aiDirector or AIDirector.new()
  self.director:setController(self.aiDirector)
  return self.aiDirector
 else
  self.scriptedController=self.scriptedController or ScriptedController.new()
  self.director:setController(self.scriptedController)
  return self.scriptedController
 end
end

function Manager:getState()
 return self.active
end

function Manager:isBossFight()
 return self.active~=nil and self.active.active and self.active.kind=="boss"
end

function Manager:isComplete(world)
 if not self.active or not self.active.active then return false end
 local def=self.active.definition
 if def and def.isComplete then
  local ok,res=pcall(def.isComplete,self,self.active,world or self:getWorldSnapshot(false))
  if ok then return res==true end
 end
 if self.active.kind=="boss" then
  return self.bosses:allDead()
 end
 return false
end

function Manager:_buildContext(participants)
 local cfg=self.run and self.run.config or {start=10,reinforce=4,duration=180,interval=12,minInterval=8,cap=64,safeRadius=880}
 return {
  manager=self,
  definition=self.active and self.active.definition or nil,
  state=self.active,
  runConfig=cfg,
  runState=self.runState,
  participants=participants or (self.active and self.active.participants) or 1,
  captainAt=self.combat and self.combat.cfg and self.combat.cfg.captainAt or 14,
 }
end

function Manager:getWorldSnapshot(force)
 return self.world:getSnapshot({
  team=self.team,
  foes=self.arena and self.arena.foes or {},
  pending=self.arena and self.arena.pending or {},
  runState=self.runState,
  runModule=self.run,
  arena=self.arena,
  encounter=self.active,
 },force)
end

local function logLifecycleError(self,key,err,now)
 local msg=tostring(err)
 local st=self.active
 if st then
  st.lifecycleErrAt=st.lifecycleErrAt or {}
  st.lifecycleErrMsg=st.lifecycleErrMsg or {}
  local t=now
  if t==nil and self.timeFn then
   local okT,v=pcall(self.timeFn)
   if okT and type(v)=="number" then t=v end
  end
  t=t or 0
  if st.lifecycleErrMsg[key]==msg and t<(st.lifecycleErrAt[key] or 0) then return end
  st.lifecycleErrMsg[key]=msg
  st.lifecycleErrAt[key]=t+5
 end
 print("[WC][Encounter] "..key.." error: "..msg)
end

-- =========================================================================
-- 1. Encounter Lifecycle: start / update / finish / reset / abort
-- =========================================================================

function Manager:start(defOrTrial,participants,t)
 local now=t or self.timeFn()
 local def=defOrTrial
 if type(defOrTrial)=="string" then
  def=Registry.get(defOrTrial)
 elseif type(defOrTrial)=="table" and not defOrTrial.kind then
  def=Registry.fromTrial(defOrTrial,self.runState and self.runState.round)
 elseif type(defOrTrial)=="table" and defOrTrial.title and not defOrTrial.id then
  def=Registry.fromTrial(defOrTrial,self.runState and self.runState.round)
 end
 assert(def,"EncounterManager:start requires a valid encounter definition or trial")

 if self.active and self.active.active then
  self:cleanup("restart")
  self.active=nil
 end

 if self.arena and self.arena.clear then
  local okC,errC=pcall(self.arena.clear)
  if not okC then logLifecycleError(self,"arena.clear(start)",errC,now) end
 end
 local okOC,errOC=pcall(self.objects.clearAll,self.objects,"encounter_start")
 if not okOC then logLifecycleError(self,"objects.clearAll(start)",errOC,now) end
 local okBC,errBC=pcall(self.bosses.clearAll,self.bosses)
 if not okBC then logLifecycleError(self,"bosses.clearAll(start)",errBC,now) end
 local okWR,errWR=pcall(self.world.reset,self.world)
 if not okWR then logLifecycleError(self,"world.reset(start)",errWR,now) end
 self.zoneIds={}

 local cfg=self.run and self.run.config or {duration=180,interval=12,minInterval=8,cap=64}
 local duration=def.duration or cfg.duration
 local act=(self.runState and self.runState.act) or def.act or 1
 local actProf=DensityCfg.getActProfile(act)
 local useActDensity=def.useActDensity
 if useActDensity==nil and def.trial and def.trial.useActDensity~=nil then
  useActDensity=def.trial.useActDensity
 end
 local cap=def.cap or (useActDensity==true and actProf.liveCap) or (def.limits and def.limits.maxTotalEnemies) or cfg.cap
 local maxPending=math.max(DensityCfg.getMaxPendingSpawns(act),self.director.limits.maxPendingSpawns or 96)
 self.director:setLimits({
  maxTotalEnemies=cap,
  maxPendingSpawns=maxPending,
  perKindCap=(def.limits and def.limits.perKindCap) or {},
 })
 if self.world and self.world.setAct then
  self.world:setAct(actProf.act,cap)
 end

 self.active={
  id=def.id,
  title=def.title or def.id,
  kind=def.kind or "normal",
  act=actProf.act,
  liveCap=cap,
  useActDensity=(useActDensity==true),
  definition=def,
  active=true,
  participants=math.max(1,participants or 1),
  startedAt=now,
  duration=duration,
  endsAt=now+duration,
  wave=0,
  lastWaveAt=nil,
  lastWaveSize=0,
  captainSpawned=false,
  captainSchedule=nil,
  reinforcementPolicy={enabled=false},
  nextReinforcementAt=nil,
  evacuationEmitted=false,
 }
 self.lastTickAt=now
 do
  local okG,errG=pcall(function() require("winter.common_gifts").onFightStart(self.team) end)
  if not okG then logLifecycleError(self,"common_gifts.onFightStart",errG,now) end
 end

 local ctx=self:_buildContext(self.active.participants)
 if def.onStart then
  local ok,err=pcall(def.onStart,self,self.active)
  if not ok then
   logLifecycleError(self,"def.onStart("..tostring(def.id)..")",err,now)
   self:cleanup("start_error")
   self.active=nil
   return nil,err
  end
 end
 local okW,world=pcall(self.getWorldSnapshot,self,true)
 if not okW then logLifecycleError(self,"getWorldSnapshot(start)",world,now) world=nil end
 local okE,errE=pcall(self.events.emit,self.events,"encounter_started",{encounterId=def.id,title=def.title,kind=self.active.kind,duration=duration,participants=self.active.participants})
 if not okE then logLifecycleError(self,"events.emit(encounter_started)",errE,now) end
 local okD,errD=pcall(self.director.onEncounterStart,self.director,ctx,world)
 if not okD then logLifecycleError(self,"director.onEncounterStart",errD,now) end
 return self.active
end

function Manager:update(t)
 if not self.active or not self.active.active then return 0 end
 local now=t or self.timeFn()
 local dt=math.max(0,math.min(1,now-(self.lastTickAt or now)))
 self.lastTickAt=now

 -- Update pending telegraphed spawns in Arena
 if self.arena and self.arena.update then
  local okA,errA=pcall(self.arena.update,self.team,now)
  if not okA then logLifecycleError(self,"arena.update",errA,now) end
 end

 -- Update interactive objects and hazards
 local okO,errO=pcall(self.objects.tick,self.objects,now)
 if not okO then logLifecycleError(self,"objects.tick",errO,now) end

 local ctx=self:_buildContext()
 local okW,world=pcall(self.getWorldSnapshot,self,false)
 if not okW then
  logLifecycleError(self,"getWorldSnapshot(update)",world,now)
  world={enemyCount=0}
 end

 -- Scheduled captain spawn (retry with brief backoff if arena cap temporarily blocked spawn)
 local capSched=self.active.captainSchedule
 if capSched and not self.active.captainSpawned and now>=capSched.at and now>=(self.active.captainRetryAt or 0) then
  local okCap,queuedCap=pcall(self.queueGroup,self,{
   groupId="captain",
   waveIndex=3,
   count=1,
   unitKind=capSched.kind,
   category="captain",
   role="captain",
   captain=true,
   telegraphed=true,
  })
  if not okCap then
   logLifecycleError(self,"queueGroup(captain)",queuedCap,now)
   self.active.captainRetryAt=now+2.0
  elseif tonumber(queuedCap) and tonumber(queuedCap)>0 then
   self.active.captainSpawned=true
   self.active.captainRetryAt=nil
   pcall(self.events.emit,self.events,"captain_spawned",{encounterId=self.active.id,kind=capSched.kind})
  else
   self.active.captainRetryAt=now+2.0
  end
 end

 -- Periodic reinforcement policy (supports §1 overlapping waves when enabled)
 local pol=self.active.reinforcementPolicy
 if okW and pol and pol.enabled then
  local useOverlap=(pol.overlappingWaves~=false) and DensityCfg.flags.overlappingWavesEnabled
  local shouldSpawn=false
  local overlapReason=nil
  if useOverlap and self.active.lastWaveAt~=nil then
   shouldSpawn,overlapReason=DensityCfg.shouldTriggerOverlap(self.active.act or 1,{
    now=now,
    lastWaveAt=self.active.lastWaveAt,
    liveCount=world.enemyCount or 0,
    pendingCount=world.pendingCount or 0,
    lastWaveSize=self.active.lastWaveSize or 0,
    primarySpawned=pol.useActDensity and (world.primarySpawned or 0) or nil,
    liveCap=pol.cap or self.active.liveCap,
   })
  end
  if (not shouldSpawn) and self.active.nextReinforcementAt and now>=self.active.nextReinforcementAt then
   shouldSpawn=true
   overlapReason="policy_interval"
  end
  if shouldSpawn then
   local want=(pol.baseCount or 4)+self.active.participants+math.floor(self.active.wave/2)
   local overrideCaps={maxTotalEnemies=pol.cap or self.active.liveCap}
   if pol.useActDensity then
    local actProf=DensityCfg.getActProfile(self.active.act or 1)
    want=pol.waveSize or actProf.waveSizeTarget
    overrideCaps.primaryBudgetRemaining=math.max(0,actProf.totalPrimaryMax-(world.primarySpawned or 0))
   end
   local allowed,clampWhy=self.director:clampSpawnCount(nil,want,world,overrideCaps)
   if allowed>0 then
    self.active.wave=self.active.wave+1
    local okQ,errQ=pcall(self.queueGroup,self,{
     groupId="wave_"..self.active.wave,
     waveIndex=self.active.wave,
     count=allowed,
     pool=pol.pool,
     category="ordinary",
     telegraphed=true,
    })
    if not okQ then logLifecycleError(self,"queueGroup(wave)",errQ,now) end
    pcall(self.events.emit,self.events,"reinforcement_triggered",{encounterId=self.active.id,wave=self.active.wave,count=allowed,reason=overlapReason})
   elseif self.world and self.world.recordSpawnRejection then
    self.world:recordSpawnRejection(clampWhy or "clamped_by_limits",want)
   end
   local nextGap=math.max(pol.minInterval or 8,(pol.interval or 12)-self.active.wave)
   self.active.nextReinforcementAt=now+nextGap
  end
 end

 -- Evacuation window signal
 if not self.active.evacuationEmitted and now>=self.active.endsAt then
  self.active.evacuationEmitted=true
  pcall(self.events.emit,self.events,"encounter_evacuation_opened",{encounterId=self.active.id,time=now})
 end

 -- Custom encounter tick
 local def=self.active.definition
 if def and def.onTick then
  local ok,err=pcall(def.onTick,self,self.active,dt,world)
  if not ok then logLifecycleError(self,"def.onTick",err,now) end
 end

 -- Boss phase & attack selection tick
 local okB,errB=pcall(self.bosses.tick,self.bosses,world,self.director,ctx,now)
 if not okB then logLifecycleError(self,"bosses.tick",errB,now) end
 local okCD,errCD=pcall(function() require("winter.bosses.cast_driver").report(self,now) end)
 if not okCD then logLifecycleError(self,"cast_driver.report",errCD,now) end

 -- Controller tick (Scripted or future AI Director)
 local okD,errD=pcall(self.director.onTick,self.director,ctx,world,dt)
 if not okD then logLifecycleError(self,"director.onTick",errD,now) end

 return world.enemyCount or 0
end

function Manager:finish(reason)
 local enc=self.active
 local why=reason or "completed"
 local now=self.timeFn()
 local okW,world=pcall(self.getWorldSnapshot,self,true)
 if not okW then logLifecycleError(self,"getWorldSnapshot(finish)",world,now) world=nil end
 local ctx=self:_buildContext()
 if enc then
  enc.active=false
  local okD,errD=pcall(self.director.onEncounterEnd,self.director,ctx,why,world)
  if not okD then logLifecycleError(self,"director.onEncounterEnd",errD,now) end
  local okE,errE=pcall(self.events.emit,self.events,"encounter_finished",{encounterId=enc.id,reason=why,elapsed=now-(enc.startedAt or now),waveCount=enc.wave})
  if not okE then logLifecycleError(self,"events.emit(encounter_finished)",errE,now) end
 end
 self:cleanup(why)
 self.active=nil
end

function Manager:abort(reason)
 local enc=self.active
 local why=reason or "aborted"
 if enc then
  enc.active=false
  local okE,errE=pcall(self.events.emit,self.events,"encounter_aborted",{encounterId=enc.id,reason=why})
  if not okE then logLifecycleError(self,"events.emit(encounter_aborted)",errE) end
 end
 self:cleanup(why)
 self.active=nil
end

function Manager:reset(participants,t)
 local def=self.active and self.active.definition
 local count=participants or (self.active and self.active.participants) or 1
 self:abort("reset")
 local okE,errE=pcall(self.events.emit,self.events,"encounter_reset",{encounterId=def and def.id or nil})
 if not okE then logLifecycleError(self,"events.emit(encounter_reset)",errE) end
 if def then return self:start(def,count,t) end
 return nil
end

-- =========================================================================
-- 2. Group Spawning & Reinforcement Control
-- =========================================================================

function Manager:scheduleCaptain(kind,delaySec)
 if not self.active then return end
 self.active.captainSchedule={kind=kind,at=self.timeFn()+(delaySec or 14)}
end

function Manager:setReinforcementPolicy(policy)
 if not self.active then return end
 self.active.reinforcementPolicy=policy or {enabled=false}
 if policy and policy.enabled then
  self.active.nextReinforcementAt=self.timeFn()+(policy.firstDelay or policy.interval or 12)
 else
  self.active.nextReinforcementAt=nil
 end
end

function Manager:cancelReinforcements()
 if not self.active then return end
 self.active.reinforcementPolicy={enabled=false}
 self.active.nextReinforcementAt=nil
end

-- R8 02_PROGRESSION.md §1.2 [У]: scale normal enemy max HP and base attack damage by encounter slot
-- (strictly independent of team gold/stars/deaths/DPS; never scales spells, CDs, resistances, or bosses).
function Manager:applyNormalEnemyScale(u,opts)
 if not u or u.wcNormalScaled then return 1.0 end
 opts=opts or {}
 if u.boss or u.wcCategory=="boss" or u.wcRole=="boss" or opts.boss or opts.category=="boss" or opts.role=="boss" or opts.skipNormalScale then
  return 1.0
 end
 if self.active and self.active.kind=="boss" then return 1.0 end
 if not self.runState or not DensityCfg.getNormalEnemyScale then return 1.0 end
 local slot=1
 if self.runState.campaign then
  local completed=tonumber(self.runState.normalCount) or 0
  slot=math.max(1,math.min(9,math.floor(completed)+1))
 else
  slot=math.max(1,math.min(9,math.floor(tonumber(self.runState.round) or 1)))
 end
 local mult=DensityCfg.getNormalEnemyScale(slot)
 if not mult or mult<=1.0001 then return 1.0 end
 u.wcNormalScaled=mult
 if u.GetBaseMaxHealth and u.SetBaseMaxHealth and u.SetMaxHealth and u.SetHealth then
  local baseHp=u:GetBaseMaxHealth()
  if baseHp and baseHp>0 then
   local newHp=math.floor(baseHp*mult+0.5)
   u:SetBaseMaxHealth(newHp)
   u:SetMaxHealth(newHp)
   u:SetHealth(newHp)
  end
 end
 if u.GetBaseDamageMin and u.SetBaseDamageMin and u.GetBaseDamageMax and u.SetBaseDamageMax then
  local dMin=u:GetBaseDamageMin()
  local dMax=u:GetBaseDamageMax()
  if dMin and dMin>0 then u:SetBaseDamageMin(math.floor(dMin*mult+0.5)) end
  if dMax and dMax>0 then u:SetBaseDamageMax(math.floor(dMax*mult+0.5)) end
 end
 return mult
end

-- Spawn a single enemy immediately (respecting hard limits unless bypassLimits=true).
function Manager:spawnUnit(kind,pos,opts)
 opts=opts or {}
 local world=self:getWorldSnapshot(false)
 if not opts.bypassLimits then
  local allowed,why=self.director:clampSpawnCount(kind,1,world,opts.limits)
  if allowed<1 then
   if self.world and self.world.recordSpawnRejection then
    self.world:recordSpawnRejection(why or "clamped_by_limits",1)
   end
   return nil,why
  end
 end
 local u=nil
 if self.arena and self.arena.spawn then
  u=self.arena.spawn(kind,opts.index or 1,opts.total or 1,opts.radius or 900,pos,opts)
 elseif opts.mockSpawner then
  u=opts.mockSpawner(kind,pos,opts)
 end
 if u then
  if opts.boss then u.boss=true end
  if opts.captain==true or opts.category=="captain" then u.captain=true end
  u.wcCategory=opts.category or (u.boss and "boss" or (u.captain and "captain" or "ordinary"))
  u.wcRole=opts.role or u.wcCategory
  u.wcGroupId=opts.groupId
  u.wcTags=opts.tags or {}
  self:applyNormalEnemyScale(u,opts)
  BossImmunity.apply(u)
  if self.world and self.world.recordSpawn then
   local isSummon=opts.isSummon
   if isSummon==nil then
    isSummon=DensityCfg.isSummonCategory(u.wcCategory,u.wcRole,u.wcTags)
   end
   self.world:recordSpawn(isSummon,1)
  else
   self.world:invalidate()
  end
  self.events:emit("unit_spawned",{unit=u,kind=kind,category=u.wcCategory,groupId=opts.groupId,pos=pos})
 end
 return u
end

-- Spawn a group immediately: spec = { groupId?, units={ {kind, count, category?, role?, tags?}, ... } | { kind, count }, pos?, spread?, bypassLimits? }
function Manager:spawnGroup(spec)
 assert(type(spec)=="table","spawnGroup requires spec table")
 local spawned={}
 local entries=spec.units or {{kind=spec.kind,count=spec.count or 1,category=spec.category,role=spec.role,tags=spec.tags}}
 local gid=spec.groupId or ("grp_"..tostring(self.events.seq+1))
 for _,entry in ipairs(entries) do
  local count=entry.count or 1
  for i=1,count do
   local pos=spec.pos
   if pos and spec.spread and count>1 then
    local ang=i*2.39996
    pos=pos+Vector(math.cos(ang)*spec.spread,math.sin(ang)*spec.spread,0)
   end
   local u=self:spawnUnit(entry.kind,pos,{
    index=i,total=count,radius=spec.radius or 1400,
    category=entry.category or spec.category,
    role=entry.role or spec.role,
    tags=entry.tags or spec.tags,
    groupId=gid,
    bypassLimits=spec.bypassLimits,
    mockSpawner=spec.mockSpawner,
   })
   if u then spawned[#spawned+1]=u end
  end
 end
 self.events:emit("group_spawned",{groupId=gid,count=#spawned,encounterId=self.active and self.active.id or nil})
 return spawned
end

-- Queue a telegraphed group spawn through Arena (with warning portal + animation).
function Manager:queueGroup(spec)
 assert(type(spec)=="table","queueGroup requires spec table")
 local world=self:getWorldSnapshot(false)
 local req=spec.count or 1
 local allowed,clampWhy
 if spec.bypassLimits then
  allowed=req
 else
  allowed,clampWhy=self.director:clampSpawnCount(spec.unitKind,req,world,spec.limits)
 end
 if allowed<=0 then
  if self.world and self.world.recordSpawnRejection then
   self.world:recordSpawnRejection(clampWhy or "clamped_by_limits",req)
  end
  return 0,clampWhy or "clamped_by_limits"
 end
 if allowed<req and self.world and self.world.recordSpawnRejection then
  self.world:recordSpawnRejection(clampWhy or "clamped_by_limits",req-allowed)
 end
 local now=spec.time or self.timeFn()
 local queuedCount=allowed
 if self.arena and self.arena.queue then
  local pseudoTrial={pool=spec.pool or {spec.unitKind}}
  local res=self.arena.queue(pseudoTrial,allowed,spec.waveIndex or 0,self.team,now,spec.unitKind,{
   category=spec.category,
   role=spec.role,
   captain=spec.captain,
   groupId=spec.groupId,
   tags=spec.tags,
  })
  if type(res)=="number" then
   queuedCount=math.max(0,math.floor(res))
  end
 end
 if queuedCount<allowed and self.world and self.world.recordSpawnRejection then
  self.world:recordSpawnRejection("arena_queue_unplaced",allowed-queuedCount)
 end
 if self.world and self.world.recordSpawn then
  if queuedCount>0 then
   local isSummon=spec.isSummon
   if isSummon==nil then
    isSummon=DensityCfg.isSummonCategory(spec.category,spec.role,spec.tags)
   end
   self.world:recordSpawn(isSummon,queuedCount)
  end
 else
  self.world:invalidate()
 end
 if self.active and queuedCount>0 and not spec.captain and spec.category~="captain" then
  self.active.lastWaveAt=now
  self.active.lastWaveSize=queuedCount
 end
 self.events:emit("group_queued",{groupId=spec.groupId,count=queuedCount,kind=spec.unitKind,category=spec.category or "ordinary",waveIndex=spec.waveIndex or 0})
 return queuedCount
end

-- =========================================================================
-- 3. Enemy Target & Behavior Routing (External Controller Hooks)
-- =========================================================================

local function applyBehaviorCommand(u,cmd,fallbackTarget)
 if not cmd or type(cmd)~="table" then return false end
 local act=cmd.action
 if act=="hold" then
  if u.Stop then u:Stop() return true end
  return false
 elseif act=="move" and cmd.pos then
  if u.MoveToPosition then u:MoveToPosition(cmd.pos) return true end
  return false
 elseif act=="retreat" and cmd.pos then
  if u.MoveToPosition then u:MoveToPosition(cmd.pos) return true end
  return false
 elseif act=="attack" then
  local t=cmd.target or fallbackTarget
  if t and u.MoveToTargetToAttack then u:MoveToTargetToAttack(t) return true end
  return false
 elseif act=="cast" and cmd.ability then
  local a=type(cmd.ability)=="string" and (u.FindAbilityByName and u:FindAbilityByName(cmd.ability)) or cmd.ability
  if a and a.IsFullyCastable and a:IsFullyCastable() then
   if cmd.target and u.CastAbilityOnTarget then u:CastAbilityOnTarget(cmd.target,a,-1) return true
   elseif cmd.pos and u.CastAbilityOnPosition then u:CastAbilityOnPosition(cmd.pos,a,-1) return true
   elseif u.CastAbilityNoTarget then u:CastAbilityNoTarget(a,-1) return true end
  end
 end
 return false
end

-- Called by Arena.step / game loop to step enemy AI with external Director hooks + default fallback.
function Manager:stepEnemies(team,shouldOrder)
 if not self.arena or not self.arena.step then return 0 end
 local world=shouldOrder and self:getWorldSnapshot(false) or nil
 local ctx=shouldOrder and self:_buildContext() or nil
 local candidates={}
 if shouldOrder then
  for _,h in pairs(team or self.team) do
   if isAlive(h) then candidates[#candidates+1]=h end
  end
 end
 return self.arena.step(team or self.team,shouldOrder,function(u,defaultTarget,defaultDist)
  -- §2.1: Always tick Alpha pack aura regardless of whether HordeAI handles movement!
  if u and u.wc=="alpha" and self.combat and self.combat.tickAlphaAura then
   pcall(self.combat.tickAlphaAura,u,self.arena and self.arena.foes)
  end
  local chosenTarget=self.director:selectTarget(u,candidates,ctx,world) or defaultTarget
  local dist=defaultDist
  if chosenTarget~=defaultTarget and isValid(chosenTarget) then
   if u.GetAbsOrigin and chosenTarget.GetAbsOrigin then
    dist=(u:GetAbsOrigin()-chosenTarget:GetAbsOrigin()):Length2D()
   elseif u.pos and chosenTarget.pos then
    local dx=(u.pos.x or 0)-(chosenTarget.pos.x or 0)
    local dy=(u.pos.y or 0)-(chosenTarget.pos.y or 0)
    dist=math.sqrt(dx*dx+dy*dy)
   end
  end
  local cmd=self.director:selectUnitBehavior(u,chosenTarget,dist,ctx,world)
  if not cmd and self.hordeAI and self.hordeAI.enabled then
   cmd=self.hordeAI:decide(u,chosenTarget,dist,world)
  end
  if cmd and applyBehaviorCommand(u,cmd,chosenTarget) then
   return true,chosenTarget
  end
  return false,chosenTarget
 end)
end

-- =========================================================================
-- 4. Scoped Temporary Resource Tracking & Deterministic Cleanup
-- =========================================================================

function Manager:trackEntity(ent,tag)
 if not isValid(ent) then return ent end
 self.tempEntities[#self.tempEntities+1]={ent=ent,tag=tag or "encounter_temp"}
 local ok,T=pcall(require,"winter.trace")
 if ok and T and T.entityCreate then T.entityCreate(ent,"enc:"..tostring(tag or "temp"),nil) end
 return ent
end

function Manager:trackParticle(id)
 if id then self.tempParticles[#self.tempParticles+1]=id end
 return id
end

-- Unregister before engine calls. Cleanup and the natural end share one owner.
function Manager:releaseParticle(id)
 for i=#self.tempParticles,1,-1 do
  if self.tempParticles[i]==id then
   table.remove(self.tempParticles,i)
   local ok,T=pcall(require,"winter.trace")
   if ok and T and T.particleDestroy then pcall(T.particleDestroy,id) end
   if ParticleManager then
    local done,err=pcall(function()
     ParticleManager:DestroyParticle(id,false)
     ParticleManager:ReleaseParticleIndex(id)
    end)
    if not done then print("[WC][Encounter] particle cleanup: "..tostring(err)) end
   end
   return true
  end
 end
 return false
end

function Manager:trackTimer(cancelFn)
 if type(cancelFn)=="function" then self.tempTimers[#self.tempTimers+1]=cancelFn end
 return cancelFn
end

function Manager:cleanup(reason)
 local why=reason or "cleanup"
 local def=self.active and self.active.definition
 if def and def.onCleanup then
  local ok,err=pcall(def.onCleanup,self,self.active,why)
  if not ok then print("[WC][Encounter] def.onCleanup error: "..tostring(err)) end
 end
 for i=#self.tempTimers,1,-1 do
  pcall(self.tempTimers[i],why)
 end
 self.tempTimers={}
 while #self.tempParticles>0 do
  self:releaseParticle(self.tempParticles[#self.tempParticles])
 end
 self.tempParticles={}
 for i=#self.tempEntities,1,-1 do
  local rec=self.tempEntities[i]
  if isValid(rec.ent) then
   local ok,T=pcall(require,"winter.trace")
   if ok and T and T.entityRemove then pcall(T.entityRemove,rec.ent,"enc_"..why) end
   if UTIL_Remove then pcall(UTIL_Remove,rec.ent) end
  end
 end
 self.tempEntities={}
 local okO,errO=pcall(self.objects.clearAll,self.objects,why)
 if not okO then logLifecycleError(self,"objects.clearAll",errO) end
 local okB,errB=pcall(self.bosses.clearAll,self.bosses)
 if not okB then logLifecycleError(self,"bosses.clearAll",errB) end
 if self.hordeAI then
  local okH,errH=pcall(self.hordeAI.reset,self.hordeAI)
  if not okH then logLifecycleError(self,"hordeAI.reset",errH) end
 end
 self.zoneIds={}
 if self.arena and self.arena.clear then
  local okA,errA=pcall(self.arena.clear)
  if not okA then logLifecycleError(self,"arena.clear(cleanup)",errA) end
 end
 local okW,errW=pcall(self.world.invalidate,self.world)
 if not okW then logLifecycleError(self,"world.invalidate",errW) end
end

-- =========================================================================
-- 5. Convenience Delegates (Interactive Objects & Bosses)
-- =========================================================================

function Manager:registerObject(spec) return self.objects:registerObject(spec) end
function Manager:damageObject(id,amount,attacker,isSegment) return self.objects:damageObject(id,amount,attacker,isSegment) end
function Manager:destroyObject(id,reason,killer) return self.objects:destroyObject(id,reason,killer) end
function Manager:registerHazard(spec) return self.objects:registerHazard(spec) end
function Manager:removeHazard(id,reason) return self.objects:removeHazard(id,reason) end
function Manager:registerBoss(spec) return self.bosses:registerBoss(spec) end
function Manager:setBossPhase(id,phase,reason) return self.bosses:setPhase(id,phase,reason) end
function Manager:interruptBossAttack(id,reason,source) return self.bosses:interruptAttack(id,reason,source) end

return Manager
