-- Generic boss phase and attack pattern manager.
-- Keeps individual boss rules immutable while allowing an external controller (Scripted or AI Director)
-- to choose among legally eligible attack patterns and optional non-mandatory phase transitions.
local BossPhase={}
BossPhase.__index=BossPhase

local function defaultTime()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

local function isAlive(u)
 if not u then return false end
 if u.IsNull and u:IsNull() then return false end
 if u.IsAlive then return u:IsAlive() end
 return u.alive~=false
end

local function healthPct(u)
 if not u then return 0 end
 if u.GetHealthPercent then return u:GetHealthPercent() end
 if u.hp and u.maxHp and u.maxHp>0 then return (u.hp/u.maxHp)*100 end
 return 100
end

function BossPhase.new(events,opts)
 opts=opts or {}
 return setmetatable({
  events=events,
  timeFn=opts.timeFn or defaultTime,
  bosses={},
 },BossPhase)
end

-- Register a boss entity or boss duo member with phase definitions and attack patterns.
-- spec = {
--   id (string), entity (handle/table), kind (string),
--   initialPhase? (string, default "phase_1"),
--   phases? = {
--     { id="phase_1", hpBelow=100, elapsedMin=0, mandatory=false, onEnter=fn, onExit=fn },
--     { id="phase_2", hpBelow=60, mandatory=true, onEnter=fn },
--   },
--   patterns? = {
--     { id="slam", phases={"phase_1","phase_2"}, cooldown=8, initialDelay=3,
--       priority=1, tags={"aoe"}, canExecute=fn(boss, world), execute=fn(boss, hint, world) }
--   },
--   globalAttackGap? (number, default 2.0),
--   meta? (table)
-- }
function BossPhase:registerBoss(spec)
 assert(type(spec)=="table" and type(spec.id)=="string","registerBoss requires spec with string id")
 local now=self.timeFn()
 local boss={
  id=spec.id,
  entity=spec.entity,
  kind=spec.kind or spec.id,
  alive=true,
  phase=spec.initialPhase or "phase_1",
  phaseEnteredAt=now,
  registeredAt=now,
  phases={},
  phaseOrder={},
  patterns={},
  cooldowns={},
  lastAttackAt=now,
  globalAttackGap=spec.globalAttackGap or 2.0,
  busyUntil=0,
  activeAttack=nil,
  window=nil,
  meta=spec.meta or {},
 }
 for _,p in ipairs(spec.phases or {}) do
  boss.phases[p.id]=p
  boss.phaseOrder[#boss.phaseOrder+1]=p.id
 end
 for _,pat in ipairs(spec.patterns or {}) do
  self:registerPattern(boss,pat)
 end
 self.bosses[boss.id]=boss
 if self.events then
  self.events:emit("boss_spawned",{bossId=boss.id,kind=boss.kind,phase=boss.phase,unit=boss.entity})
 end
 local initDef=boss.phases[boss.phase]
 if initDef and initDef.onEnter then
  local ok,err=pcall(initDef.onEnter,boss,nil)
  if not ok then print("[WC][BossPhase] onEnter error ("..boss.id.."): "..tostring(err)) end
 end
 return boss
end

function BossPhase:registerPattern(bossOrId,pat)
 local boss=type(bossOrId)=="string" and self.bosses[bossOrId] or bossOrId
 assert(boss and type(pat)=="table" and type(pat.id)=="string","registerPattern requires boss and pattern with id")
 boss.patterns[pat.id]=pat
 if pat.initialDelay and pat.initialDelay>0 then
  boss.cooldowns[pat.id]=self.timeFn()+pat.initialDelay
 end
 return pat
end

function BossPhase:getBoss(id)
 return self.bosses[id]
end

function BossPhase:getBosses()
 local out={}
 for _,b in pairs(self.bosses) do out[#out+1]=b end
 return out
end

function BossPhase:aliveCount()
 local n=0
 for _,b in pairs(self.bosses) do
  if b.alive and isAlive(b.entity) then n=n+1 end
 end
 return n
end

function BossPhase:allDead()
 local total=0
 for _,b in pairs(self.bosses) do
  total=total+1
  if b.alive and isAlive(b.entity) then return false end
 end
 return total>0
end

function BossPhase:setPatternCooldown(id,patternId,cdSec)
 local boss=self.bosses[id]
 if not boss then return end
 boss.cooldowns[patternId]=self.timeFn()+(cdSec or 0)
end

function BossPhase:setBusy(id,duration)
 local boss=self.bosses[id]
 if not boss then return end
 boss.busyUntil=self.timeFn()+(duration or 0)
end

function BossPhase:setPhase(id,nextPhase,reason)
 local boss=self.bosses[id]
 if not boss or boss.phase==nextPhase then return false end
 local prevPhase=boss.phase
 local prevDef=boss.phases[prevPhase]
 if prevDef and prevDef.onExit then
  local ok,err=pcall(prevDef.onExit,boss,nextPhase)
  if not ok then print("[WC][BossPhase] onExit error ("..id.."): "..tostring(err)) end
 end
 boss.phase=nextPhase
 boss.phaseEnteredAt=self.timeFn()
 local nextDef=boss.phases[nextPhase]
 if nextDef and nextDef.onEnter then
  local ok,err=pcall(nextDef.onEnter,boss,prevPhase)
  if not ok then print("[WC][BossPhase] onEnter error ("..id.."): "..tostring(err)) end
 end
 if self.events then
  self.events:emit("boss_phase_changed",{bossId=id,kind=boss.kind,prevPhase=prevPhase,phase=nextPhase,reason=reason or "transition",unit=boss.entity})
 end
 return true
end

function BossPhase:setWindow(id,windowSpec)
 local boss=self.bosses[id]
 if not boss then return false end
 local now=self.timeFn()
 if not windowSpec then
  if boss.window and self.events then
   self.events:emit("boss_window_closed",{bossId=id,kind=boss.kind,windowKind=boss.window.kind})
  end
  boss.window=nil
  return true
 end
 boss.window={
  kind=windowSpec.kind or "vulnerability",
  startedAt=now,
  expiresAt=now+(windowSpec.duration or 4),
  meta=windowSpec.meta or {},
 }
 if self.events then
  self.events:emit("boss_window_opened",{bossId=id,kind=boss.kind,windowKind=boss.window.kind,expiresAt=boss.window.expiresAt})
 end
 return true
end

local function patternAllowedInPhase(pat,phase)
 if not pat.phases or #pat.phases==0 then return true end
 for i=1,#pat.phases do
  if pat.phases[i]==phase then return true end
 end
 return false
end

function BossPhase:getEligiblePatterns(id,world,t)
 local boss=self.bosses[id]
 if not boss or not boss.alive or not isAlive(boss.entity) then return {} end
 if self.aiPaused or boss.aiPaused then return {} end
 if boss.activeAttack then return {} end
 if boss.entity.IsStunned and boss.entity:IsStunned() then return {} end
 if boss.entity.IsHexed and boss.entity:IsHexed() then return {} end
 local now=t or self.timeFn()
 if now<boss.busyUntil then return {} end
 if now-boss.lastAttackAt<boss.globalAttackGap then return {} end
 local out={}
 for _,pat in pairs(boss.patterns) do
  local cdUntil=boss.cooldowns[pat.id] or 0
  if now>=cdUntil and patternAllowedInPhase(pat,boss.phase) then
   local ok=true
   if pat.canExecute then
    local callOk,res=pcall(pat.canExecute,boss,world)
    ok=callOk and res~=false
   end
   if ok then out[#out+1]=pat end
  end
 end
 table.sort(out,function(a,b)
  local pa,pb=(a.priority or 0),(b.priority or 0)
  if pa~=pb then return pa>pb end
  return a.id<b.id
 end)
 return out
end

function BossPhase:executeAttack(id,patternId,hint,world)
 local boss=self.bosses[id]
 if not boss then return false,"unknown_boss" end
 local pat=boss.patterns[patternId]
 if not pat then return false,"unknown_pattern" end
 local now=self.timeFn()
 boss.activeAttack={id=patternId,startedAt=now,hint=hint}
 boss.lastAttackAt=now
 boss.cooldowns[patternId]=now+(pat.cooldown or 5)
 if pat.duration and pat.duration>0 then
  boss.busyUntil=now+pat.duration
 end
 if self.events then
  self.events:emit("boss_attack_started",{bossId=id,kind=boss.kind,patternId=patternId,phase=boss.phase,hint=hint,unit=boss.entity})
 end
 if pat.execute then
  local ok,err=pcall(pat.execute,boss,hint,world)
  if not ok then
   print("[WC][BossPhase] execute error ("..id.."/"..patternId.."): "..tostring(err))
   boss.activeAttack=nil
   return false,err
  end
 end
 return true
end

function BossPhase:finishAttack(id,patternId)
 local boss=self.bosses[id]
 if not boss then return end
 local finishedId=patternId or (boss.activeAttack and boss.activeAttack.id)
 boss.activeAttack=nil
 boss.busyUntil=0
 if finishedId and self.events then
  self.events:emit("boss_attack_finished",{bossId=id,kind=boss.kind,patternId=finishedId,phase=boss.phase})
 end
end

function BossPhase:interruptAttack(id,reason,source)
 local boss=self.bosses[id]
 if not boss or not boss.activeAttack then return false end
 local atk=boss.activeAttack
 local pat=boss.patterns[atk.id]
 boss.activeAttack=nil
 boss.busyUntil=0
 if pat and pat.onInterrupt then
  local ok,err=pcall(pat.onInterrupt,boss,reason or "interrupted",source)
  if not ok then print("[WC][BossPhase] onInterrupt error ("..id.."/"..atk.id.."): "..tostring(err)) end
 end
 if self.events then
  self.events:emit("boss_attack_interrupted",{bossId=id,kind=boss.kind,patternId=atk.id,phase=boss.phase,reason=reason or "interrupted",source=source})
 end
 return true
end

-- Evaluates boss deaths, mandatory phase transitions, expired windows, and external attack/phase selection.
function BossPhase:tick(world,director,ctx,t)
 local now=t or self.timeFn()
 for id,boss in pairs(self.bosses) do
  if not isAlive(boss.entity) then
   if boss.alive then
    boss.alive=false
    if boss.activeAttack then self:interruptAttack(id,"boss_died",nil) end
    if boss.window then self:setWindow(id,nil) end
    if self.events then
     self.events:emit("boss_died",{bossId=id,kind=boss.kind,phase=boss.phase,unit=boss.entity})
    end
   end
  else
   if boss.window and now>=boss.window.expiresAt then
    self:setWindow(id,nil)
   end
   if boss.activeAttack and boss.busyUntil>0 and now>=boss.busyUntil then
    self:finishAttack(id,boss.activeAttack.id)
   end
   local hp=healthPct(boss.entity)
   local elapsed=now-boss.registeredAt
   -- 1. Check mandatory phase thresholds first (immutable boss rules)
   local transitioned=false
   for i=1,#boss.phaseOrder do
    local pid=boss.phaseOrder[i]
    local pdef=boss.phases[pid]
    if pid~=boss.phase and pdef and pdef.mandatory then
     local hpOk=(not pdef.hpBelow) or (hp<=pdef.hpBelow)
     local timeOk=(not pdef.elapsedMin) or (elapsed>=pdef.elapsedMin)
     if hpOk and timeOk and not boss.meta["done_"..pid] then
      boss.meta["done_"..pid]=true
      self:setPhase(id,pid,"mandatory_threshold")
      transitioned=true
      break
     end
    end
   end
   -- 2. Optional external controller phase advice (cannot override mandatory rules)
   if not transitioned and director and director.selectBossPhase then
    local desired=director:selectBossPhase(boss,ctx,world)
    if desired and boss.phases[desired] and desired~=boss.phase then
     self:setPhase(id,desired,"controller")
    end
   end
   -- 3. Attack pattern selection via external controller or default highest-priority eligible pattern
   local eligible=not boss.meta.localSchedule and self:getEligiblePatterns(id,world,now) or {}
   if #eligible>0 then
    local chosenId,hint=nil,nil
    if director and director.selectBossAttack then
     chosenId,hint=director:selectBossAttack(boss,eligible,ctx,world)
    end
    if not chosenId then
     chosenId=eligible[1].id
    end
    if boss.patterns[chosenId] then
     if self.events then
      self.events:emit("boss_attack_requested",{bossId=id,kind=boss.kind,patternId=chosenId,phase=boss.phase})
     end
     self:executeAttack(id,chosenId,hint,world)
    end
   end
  end
 end
end

function BossPhase:clearAll()
 self.bosses={}
end

return BossPhase
