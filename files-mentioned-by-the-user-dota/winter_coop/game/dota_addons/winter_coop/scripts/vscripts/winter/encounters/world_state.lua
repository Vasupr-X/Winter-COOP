-- World State perception model for encounters, bosses, and future AI Director.
-- Event-updated counters + lazily cached snapshots (configurable TTL) to stay lightweight on Source 2.
local ArenaCfg=require("winter.arena_cfg")
local Observer=require("winter.ai.observer")
local DensityCfg=require("winter.encounters.density_cfg")
local WorldState={}
WorldState.__index=WorldState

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

local function getPos(u)
 if not isValid(u) then return {x=0,y=0,z=0} end
 if u.GetAbsOrigin then
  local p=u:GetAbsOrigin()
  return {x=p.x,y=p.y,z=p.z}
 end
 return u.pos or {x=0,y=0,z=0}
end

local function dist2D(a,b)
 local dx=(a.x or 0)-(b.x or 0)
 local dy=(a.y or 0)-(b.y or 0)
 return math.sqrt(dx*dx+dy*dy)
end

function WorldState.new(refs)
 refs=refs or {}
 local act=refs.act or 1
 return setmetatable({
  events=refs.events,
  objects=refs.objects,
  bosses=refs.bosses,
  timeFn=refs.timeFn or defaultTime,
  cacheTTL=refs.cacheTTL or 0.2,
  damageWindow=refs.damageWindow or 5.0,
  cached=nil,
  cachedAt=-1000,
  -- §1 density accounting (primary vs summoned kept strictly separate)
  act=act,
  primarySpawned=0,
  summonedSpawned=0,
  liveCap=refs.liveCap,
  spawnRejections={},
  -- Rolling combat telemetry
  heroDamage={},     -- [heroKey] = { {t=..., dmg=...}, ... }
  recentCasts={},    -- bounded list of recent casts
  counters={heroDowns=0,heroRevives=0,enemiesKilled=0,totalHeroDamage=0},
  unavailableZones={}, -- e.g., collapsed arena tiles for Elder Titan
  semanticProviders={}, -- extensible hooks for §8.6 semantic facts (Void debt, Lich resource, etc.)
  observer=refs.observer or Observer.new(refs.observerOpts),
 },WorldState)
end

function WorldState:invalidate()
 self.cached=nil
end

function WorldState:reset()
 self.cached=nil
 self.cachedAt=-1000
 self.primarySpawned=0
 self.summonedSpawned=0
 self.spawnRejections={}
 self.heroDamage={}
 self.recentCasts={}
 self.unavailableZones={}
 self.counters={heroDowns=0,heroRevives=0,enemiesKilled=0,totalHeroDamage=0}
 if self.observer then self.observer:reset() end
end

function WorldState:setAct(act,liveCapOverride)
 self.act=DensityCfg.getActProfile(act).act
 self.liveCap=liveCapOverride
 self:invalidate()
end

function WorldState:recordSpawn(isSummon,count)
 local n=math.max(0,math.floor(tonumber(count) or 1))
 if n==0 then return end
 if isSummon then
  self.summonedSpawned=(self.summonedSpawned or 0)+n
 else
  self.primarySpawned=(self.primarySpawned or 0)+n
 end
 self:invalidate()
end

function WorldState:recordSpawnRejection(reason,count)
 local key=tostring(reason or "unknown")
 local n=math.max(1,math.floor(tonumber(count) or 1))
 self.spawnRejections[key]=(self.spawnRejections[key] or 0)+n
 self:invalidate()
end

-- Register an extensible semantic provider: fn(hero, heroSnap, context) -> table|nil
-- Allows hero/economy systems to publish structured obligations/states without coupling to AI Director.
function WorldState:registerSemanticProvider(name,fn)
 assert(type(name)=="string" and type(fn)=="function","registerSemanticProvider(name, fn)")
 self.semanticProviders[name]=fn
end

function WorldState:setUnavailableZone(id,zoneSpec)
 self.unavailableZones[id]=zoneSpec
 self:invalidate()
end

function WorldState:recordHeroDamage(heroKey,amount,attacker,abilityName,maxHp)
 local t=self.timeFn()
 local dmg=amount or 0
 self.heroDamage[heroKey]=self.heroDamage[heroKey] or {}
 local list=self.heroDamage[heroKey]
 list[#list+1]={t=t,dmg=dmg}
 self.counters.totalHeroDamage=self.counters.totalHeroDamage+dmg
 if self.observer then self.observer:onHeroDamage(heroKey,dmg,attacker,abilityName,maxHp) end
 self:invalidate()
 if self.events then
  self.events:emit("hero_damaged",{heroKey=heroKey,amount=dmg,source=attacker,ability=abilityName})
 end
end

function WorldState:recordHeroHeal(heroKey,amount)
 if self.observer then self.observer:onHeroHeal(heroKey,amount) end
 self:invalidate()
end

function WorldState:recordHeroCC(heroKey,duration)
 if self.observer then self.observer:onHeroCC(heroKey,duration) end
 self:invalidate()
end

function WorldState:recordTargetSwitch()
 if self.observer then
  self.observer:onTargetSwitch()
  if self.cached and self.cached.telemetry and self.cached.telemetry.counters then
   self.cached.telemetry.counters.targetSwitches=self.observer.counters.targetSwitches
  end
 end
end

function WorldState:setDoorPositions(doors)
 if self.observer then self.observer:setDoorPositions(doors) end
end

function WorldState:getLocalPerception(unit,radius)
 return Observer.localPerception(self.cached,unit,radius)
end

function WorldState:recordHeroDown(playerId,hero,heartsLeft)
 self.counters.heroDowns=self.counters.heroDowns+1
 local heroKey=hero and hero.entindex and hero:entindex() or playerId
 if self.observer then self.observer:onHeroDown(heroKey) end
 self:invalidate()
 if self.events then
  self.events:emit("hero_down",{playerId=playerId,unit=hero,heartsLeft=heartsLeft})
 end
end

function WorldState:recordHeroRevive(playerId,hero)
 self.counters.heroRevives=self.counters.heroRevives+1
 local heroKey=hero and hero.entindex and hero:entindex() or playerId
 if self.observer then self.observer:onHeroRevive(heroKey) end
 self:invalidate()
 if self.events then
  self.events:emit("hero_revived",{playerId=playerId,unit=hero})
 end
end

function WorldState:recordUnitDeath(unit,attacker)
 if unit and unit.winterFoe then
  self.counters.enemiesKilled=self.counters.enemiesKilled+1
 end
 self:invalidate()
 if self.events then
  self.events:emit("unit_died",{unit=unit,kind=unit and unit.wc or nil,category=unit and unit.wcCategory or nil,source=attacker})
 end
end

function WorldState:recordUnitDamage(unit,amount,attacker,abilityName)
 if not unit then return end
 self:invalidate()
 if self.events then
  self.events:emit("unit_damaged",{unit=unit,kind=unit.wc or unit.kind or nil,category=unit.wcCategory or (unit.boss and "boss" or nil),amount=amount or 0,source=attacker,ability=abilityName})
 end
end

function WorldState:recordAbilityCast(caster,abilityName,target,pos)
 local t=self.timeFn()
 self.recentCasts[#self.recentCasts+1]={t=t,caster=caster,ability=abilityName,target=target,pos=pos}
 if #self.recentCasts>64 then table.remove(self.recentCasts,1) end
 if self.events then
  self.events:emit("ability_cast",{source=caster,ability=abilityName,target=target,pos=pos})
 end
end

local function recentHeroDamage(self,heroKey,now)
 local list=self.heroDamage[heroKey]
 if not list then return 0 end
 local cutoff=now-self.damageWindow
 local sum=0
 for i=#list,1,-1 do
  if list[i].t<cutoff then table.remove(list,i)
  else sum=sum+list[i].dmg end
 end
 return sum
end

local function inspectAbilities(h)
 local out={}
 if not isValid(h) or not h.GetAbilityCount then return out end
 local maxSlots=math.min(6,h:GetAbilityCount())
 for i=0,maxSlots-1 do
  local a=h:GetAbilityByIndex(i)
  if a and not a:IsNull() and not a:IsHidden() then
   local cd=a:GetCooldownTimeRemaining()
   out[#out+1]={
    name=a:GetAbilityName(),
    level=a:GetLevel(),
    cooldownRemaining=cd,
    ready=a:GetLevel()>0 and cd<=0.01,
   }
  end
 end
 return out
end

local function inspectHero(self,id,h,runState,runModule,arenaCenter,now)
 local alive=isAlive(h)
 local hp=h.GetHealth and h:GetHealth() or (h.hp or 0)
 local maxHp=h.GetMaxHealth and h:GetMaxHealth() or (h.maxHp or 1)
 local mana=h.GetMana and h:GetMana() or (h.mana or 0)
 local maxMana=h.GetMaxMana and h:GetMaxMana() or (h.maxMana or 0)
 local pos=getPos(h)
 local giftsMod=h.FindModifierByName and h:FindModifierByName("modifier_winter_gifts")
 local activeGifts={}
 if giftsMod and giftsMod.on then
  for i=1,(giftsMod.limit or 4) do
   if giftsMod.on[i]==1 then activeGifts[#activeGifts+1]=i end
  end
 end
 local heroKey=h.entindex and h:entindex() or id
 local snap={
  playerId=id,
  entity=h,
  entindex=heroKey,
  unitName=h.GetUnitName and h:GetUnitName() or (h.unitName or "unknown"),
  alive=alive,
  reincarnating=h.IsReincarnating and h:IsReincarnating() or false,
  pos=pos,
  hp=hp,
  maxHp=maxHp,
  hpPct=maxHp>0 and (hp/maxHp)*100 or 0,
  mana=mana,
  maxMana=maxMana,
  manaPct=maxMana>0 and (mana/maxMana)*100 or 0,
  gold=h.GetGold and h:GetGold() or (h.gold or 0),
  hearts=(runModule and runState) and runModule.hearts(runState,id) or (h.hearts or 0),
  recentDamage=recentHeroDamage(self,heroKey,now),
  distanceToCenter=arenaCenter and dist2D(pos,arenaCenter) or 0,
  activeGifts=activeGifts,
  abilities=inspectAbilities(h),
  status={
   stunned=h.IsStunned and h:IsStunned() or false,
   silenced=h.IsSilenced and h:IsSilenced() or false,
   rooted=h.IsRooted and h:IsRooted() or false,
   disarmed=h.IsDisarmed and h:IsDisarmed() or false,
   invulnerable=h.IsInvulnerable and h:IsInvulnerable() or false,
   scepter=h.HasScepter and h:HasScepter() or false,
   shard=h.HasModifier and h:HasModifier("modifier_item_aghanims_shard") or false,
  },
  semantics={},
 }
 for name,fn in pairs(self.semanticProviders) do
  local ok,val=pcall(fn,h,snap,runState)
  if ok and val~=nil then snap.semantics[name]=val end
 end
 return snap
end

local function inspectEnemy(u)
 local hp=u.GetHealth and u:GetHealth() or (u.hp or 0)
 local maxHp=u.GetMaxHealth and u:GetMaxHealth() or (u.maxHp or 1)
 local cat=u.wcCategory or (u.boss and "boss" or (u.captain and "captain" or "ordinary"))
 return {
  entity=u,
  entindex=u.entindex and u:entindex() or u.id,
  unitName=u.GetUnitName and u:GetUnitName() or (u.unitName or "unknown"),
  kind=u.wc or u.kind or "unknown",
  category=cat,
  role=u.wcRole or cat,
  groupId=u.wcGroupId,
  alive=isAlive(u),
  pos=getPos(u),
  hp=hp,
  maxHp=maxHp,
  hpPct=maxHp>0 and (hp/maxHp)*100 or 0,
  target=u.GetAttackTarget and u:GetAttackTarget() or nil,
  tags=u.wcTags or {},
  status={
   stunned=u.IsStunned and u:IsStunned() or false,
   silenced=u.IsSilenced and u:IsSilenced() or false,
   channeling=u.IsChanneling and u:IsChanneling() or false,
  },
 }
end

-- Build or return cached WorldState snapshot.
-- ctx = { team, foes, pending, runState, runModule, arena, encounter }
function WorldState:getSnapshot(ctx,force)
 local now=self.timeFn()
 if not force and self.cached and (now-self.cachedAt)<self.cacheTTL then
  return self.cached
 end
 ctx=ctx or {}
 local center=ctx.arena and ctx.arena.center and {x=ctx.arena.center.x,y=ctx.arena.center.y,z=ctx.arena.center.z} or {x=0,y=0,z=0}

 -- 1. Heroes + pairwise ally distances
 local heroes={}
 local aliveHeroes=0
 for id,h in pairs(ctx.team or {}) do
  if isValid(h) then
   local snap=inspectHero(self,id,h,ctx.runState,ctx.runModule,center,now)
   heroes[#heroes+1]=snap
   if snap.alive then aliveHeroes=aliveHeroes+1 end
  end
 end
 for i=1,#heroes do
  local minD,sumD,cnt=nil,0,0
  for j=1,#heroes do
   if i~=j and heroes[j].alive then
    local d=dist2D(heroes[i].pos,heroes[j].pos)
    if not minD or d<minD then minD=d end
    sumD=sumD+d cnt=cnt+1
   end
  end
  heroes[i].nearestAllyDistance=minD
  heroes[i].avgAllyDistance=cnt>0 and (sumD/cnt) or 0
 end

 -- 2. Enemies + counts by kind and category
 local enemies={}
 local byKind,byCategory={},{}
 for _,u in ipairs(ctx.foes or {}) do
  if isValid(u) and isAlive(u) then
   local es=inspectEnemy(u)
   enemies[#enemies+1]=es
   byKind[es.kind]=(byKind[es.kind] or 0)+1
   byCategory[es.category]=(byCategory[es.category] or 0)+1
  end
 end

 -- 3. Objects & Hazards
 local objectsList=self.objects and self.objects:getObjects({aliveOnly=true}) or {}
 local hazardsList=self.objects and self.objects:getHazards() or {}

 -- 4. Bosses
 local bossSummaries={}
 if self.bosses then
  for _,b in ipairs(self.bosses:getBosses()) do
   bossSummaries[#bossSummaries+1]={
    id=b.id,
    kind=b.kind,
    phase=b.phase,
    alive=isAlive(b.entity),
    hpPct=b.entity and b.entity.GetHealthPercent and b.entity:GetHealthPercent() or (b.entity and b.entity.hp and b.entity.maxHp and (b.entity.hp/b.entity.maxHp)*100 or 0),
    activeAttack=b.activeAttack and b.activeAttack.id or nil,
    window=b.window and b.window.kind or nil,
   }
  end
 end

 -- 5. Encounter & Environment context
 local enc=ctx.encounter or {}
 local act=(ctx.runState and ctx.runState.act) or enc.act or self.act or 1
 local actProf=DensityCfg.getActProfile(act)
 local liveCap=self.liveCap or enc.liveCap or enc.cap or actProf.liveCap
 local snap={
  time=now,
  act=actProf.act,
  primarySpawned=self.primarySpawned or 0,
  summonedSpawned=self.summonedSpawned or 0,
  liveCap=liveCap,
  spawnRejections=self.spawnRejections,
  encounter={
   id=enc.id,
   title=enc.title,
   kind=enc.kind or "normal",
   active=enc.active==true,
   act=actProf.act,
   primarySpawned=self.primarySpawned or 0,
   summonedSpawned=self.summonedSpawned or 0,
   liveCap=liveCap,
   totalPrimaryTarget=actProf.totalPrimaryTarget,
   totalPrimaryMax=actProf.totalPrimaryMax,
   waveSizeMin=actProf.waveSizeMin,
   waveSizeMax=actProf.waveSizeMax,
   lastWaveAt=enc.lastWaveAt,
   lastWaveSize=enc.lastWaveSize,
   round=ctx.runState and ctx.runState.round or 0,
   phase=ctx.runState and ctx.runState.phase or "idle",
   elapsed=enc.startedAt and math.max(0,now-enc.startedAt) or 0,
   duration=enc.duration or 0,
   remaining=enc.endsAt and math.max(0,enc.endsAt-now) or 0,
   evacuationOpen=ctx.runState and ctx.runState.returning==true or false,
   waveCount=enc.wave or 0,
   captainSpawned=enc.captainSpawned==true,
   allBossesDead=self.bosses and self.bosses:allDead() or false,
  },
  heroes=heroes,
  heroCount=#heroes,
  aliveHeroCount=aliveHeroes,
  enemies=enemies,
  enemyCount=#enemies,
  pendingCount=#(ctx.pending or {}),
  enemyCountsByKind=byKind,
  enemyCountsByCategory=byCategory,
  bosses=bossSummaries,
  objects=objectsList,
  hazards=hazardsList,
  environment={
   center=center,
   courtHalf=(ArenaCfg.active().map and ArenaCfg.active().map.courtHalf) or 2640,
   courtLimit=ArenaCfg.courtLimit(),
   safeRadius=(ctx.runModule and ctx.runModule.getCourtSafeRadius and ctx.runModule.getCourtSafeRadius()) or (ArenaCfg.active().combat and ArenaCfg.active().combat.safeRadius) or 2200,
   unavailableZones=self.unavailableZones,
  },
  counters={
   heroDowns=self.counters.heroDowns,
   heroRevives=self.counters.heroRevives,
   enemiesKilled=self.counters.enemiesKilled,
   totalHeroDamage=self.counters.totalHeroDamage,
   primarySpawned=self.primarySpawned or 0,
   summonedSpawned=self.summonedSpawned or 0,
  },
  recentEvents=self.events and self.events:recent(10) or {},
 }
 if self.observer then
  snap.telemetry=self.observer:update(snap)
 end
 self.cached=snap
 self.cachedAt=now
 return snap
end

return WorldState
