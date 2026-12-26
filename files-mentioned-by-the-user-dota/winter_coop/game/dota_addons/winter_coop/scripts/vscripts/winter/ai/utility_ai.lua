-- Reusable, extensible Utility AI engine for Winter Coop autonomous allies & NPCs.
-- Supports scored actions, commitment windows, hysteresis, interrupt thresholds,
-- forced test overrides, and a ring-buffer diagnostic decision log.
local UtilityAI={}
UtilityAI.__index=UtilityAI

local function defaultNow()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

function UtilityAI.new(opts)
 opts=opts or {}
 local self=setmetatable({
  id=opts.id or "utility_ai",
  timeFn=opts.timeFn or defaultNow,
  evaluateInterval=opts.evaluateInterval or 0.25,
  hysteresisBonus=opts.hysteresisBonus or 0.12,
  maxLogEntries=opts.maxLogEntries or 24,
  actions={},
  actionOrder={},
  enabled=true,
  current=nil,        -- { action=spec, payload=..., startedAt=t, commitUntil=t, score=n, reason=str }
  lastEvalAt=-1000,
  cooldowns={},       -- [actionId] = readyAt
  memory={},          -- arbitrary agent memory (visited points, last threat, etc.)
  forcedTarget=nil,
  history={},         -- ring buffer of recent decisions
  lastDecision=nil,
  beforeStep=opts.beforeStep,
 },UtilityAI)
 for _,act in ipairs(opts.actions or {}) do
  self:registerAction(act)
 end
 return self
end

function UtilityAI:now()
 return self.timeFn()
end

function UtilityAI:registerAction(spec)
 assert(type(spec)=="table" and type(spec.id)=="string","UtilityAI action requires string id")
 assert(type(spec.evaluate)=="function","UtilityAI action requires evaluate(ctx, state)")
 if not self.actions[spec.id] then
  self.actionOrder[#self.actionOrder+1]=spec.id
 end
 self.actions[spec.id]={
  id=spec.id,
  label=spec.label or spec.id,
  minCommit=spec.minCommit or 0.5,
  emergency=spec.emergency,
  interruptThreshold=spec.interruptThreshold or 0.30,
  cooldown=spec.cooldown or 0,
  evaluate=spec.evaluate,
  start=spec.start,
  tick=spec.tick,
  stop=spec.stop,
 }
 return self.actions[spec.id]
end

function UtilityAI:setEnabled(on)
 self.enabled=(on==true)
 if not self.enabled and self.current then
  self:_stopCurrent(nil,"ai_disabled")
 end
end

function UtilityAI:setForcedTarget(target)
 self.forcedTarget=target
end

function UtilityAI:reset(ctx)
 if self.current then
  self:_stopCurrent(ctx,"reset")
 end
 self.cooldowns={}
 self.memory={}
 self.forcedTarget=nil
 self.lastEvalAt=-1000
 self:_logDecision("reset",0,nil,"AI state reset",{})
end

function UtilityAI:_logDecision(actionId,score,targetName,reason,candidates)
 local entry={
  time=self:now(),
  action=actionId,
  score=math.floor((score or 0)*1000+0.5)/1000,
  target=targetName or "",
  reason=reason or "",
  candidates=candidates or {},
 }
 self.lastDecision=entry
 self.history[#self.history+1]=entry
 while #self.history>self.maxLogEntries do
  table.remove(self.history,1)
 end
 return entry
end

function UtilityAI:_stopCurrent(ctx,reason)
 local cur=self.current
 if not cur then return end
 self.current=nil
 if cur.action.stop then
  pcall(cur.action.stop,ctx,cur.payload,self,reason or "stopped")
 end
end

function UtilityAI:_startAction(ctx,spec,payload,score,reason,candidates)
 local t=self:now()
 local prevId=self.current and self.current.action.id or nil
 if self.current then
  self:_stopCurrent(ctx,"switched_to_"..spec.id)
 end
 if spec.cooldown and spec.cooldown>0 then
  self.cooldowns[spec.id]=t+spec.cooldown
 end
 local targetName=""
 if payload and payload.target then
  local tg=payload.target
  if type(tg)=="table" and tg.name then targetName=tg.name
  elseif tg.GetUnitName then targetName=tg:GetUnitName()
  else targetName=tostring(tg) end
 end
 self.current={
  action=spec,
  payload=payload,
  startedAt=t,
  commitUntil=t+(spec.minCommit or 0.5),
  score=score,
  reason=reason or "",
  targetName=targetName,
 }
 self:_logDecision(spec.id,score,targetName,(prevId and ("["..prevId.."->"..spec.id.."] ") or "")..(reason or ""),candidates)
 if spec.start then
  pcall(spec.start,ctx,payload,self)
 end
end

function UtilityAI:forceAction(ctx,actionId,payload,reason)
 local spec=self.actions[actionId]
 if not spec then return false,"Unknown AI action: "..tostring(actionId) end
 self:_startAction(ctx,spec,payload or {},1.5,reason or "forced_test_action",{{id=actionId,score=1.5,reason="forced"}})
 return true,"Forced action: "..actionId
end

function UtilityAI:evaluateAll(ctx)
 local t=self:now()
 local results={}
 local best=nil
 for _,id in ipairs(self.actionOrder) do
  local spec=self.actions[id]
  local cdReady=(self.cooldowns[id] or 0)<=t
  local isCurrent=(self.current and self.current.action.id==id)
  if cdReady or isCurrent then
   local ok,rawScore,payload,reason=pcall(spec.evaluate,ctx,self)
   if ok and type(rawScore)=="number" and rawScore>0 then
    local effScore=rawScore+(isCurrent and self.hysteresisBonus or 0)
    local row={id=id,spec=spec,rawScore=rawScore,score=effScore,payload=payload,reason=reason or ""}
    results[#results+1]=row
    if not best or effScore>best.score then
     best=row
    end
   end
  end
 end
 table.sort(results,function(a,b) return a.score>b.score end)
 return best,results
end

function UtilityAI:step(ctx)
 if not self.enabled then return nil end
 if self.beforeStep then pcall(self.beforeStep,ctx,self) end
 local t=self:now()

 -- 1. Tick active action first
 if self.current and self.current.action.tick then
  local ok,status=pcall(self.current.action.tick,ctx,self.current.payload,self)
  if not ok or status=="done" or status=="failed" then
   self:_stopCurrent(ctx,ok and status or "error")
  end
 end

 -- 2. Periodic re-evaluation with commitment + hysteresis guards
 if self.current and (t-self.lastEvalAt)<self.evaluateInterval then
  return self.current.action.id
 end
 self.lastEvalAt=t

 local best,all=self:evaluateAll(ctx)
 if not best then
  if self.current then self:_stopCurrent(ctx,"no_valid_action") end
  return nil
 end

 local summary={}
 for i=1,math.min(4,#all) do
  summary[i]={id=all[i].id,score=math.floor(all[i].score*100+0.5)/100,reason=all[i].reason}
 end

 if not self.current then
  self:_startAction(ctx,best.spec,best.payload,best.score,best.reason,summary)
  return self.current and self.current.action.id or nil
 end

 -- Same action remains best: refresh payload/reason gently without restarting commitment
 if best.id==self.current.action.id then
  self.current.score=best.score
  self.current.reason=best.reason
  if best.payload then self.current.payload=best.payload end
  return self.current.action.id
 end

 -- Different action wants control: enforce commitment window & interrupt threshold
 local curRow=nil
 for _,r in ipairs(all) do
  if r.id==self.current.action.id then curRow=r break end
 end
 local curScore=curRow and curRow.score or 0
 local committed=(t<self.current.commitUntil)
 local margin=committed and (self.current.action.interruptThreshold or 0.30) or 0.02

 if best.spec.emergency or (not curRow) or (best.score>=curScore+margin) then
  self:_startAction(ctx,best.spec,best.payload,best.score,best.reason,summary)
 end
 return self.current and self.current.action.id or nil
end

function UtilityAI:getDiagnostics()
 local cur=self.current
 local recent={}
 for i=math.max(1,#self.history-5),#self.history do
  local e=self.history[i]
  recent[#recent+1]={time=e.time,action=e.action,score=e.score,target=e.target,reason=e.reason}
 end
 return {
  id=self.id,
  enabled=self.enabled,
  currentAction=cur and cur.action.id or "idle",
  currentScore=cur and (math.floor((cur.score or 0)*100+0.5)/100) or 0,
  currentReason=cur and cur.reason or "",
  currentTarget=cur and cur.targetName or "",
  committedRemaining=cur and math.max(0,cur.commitUntil-self:now()) or 0,
  hasForcedTarget=self.forcedTarget~=nil,
  recentDecisions=recent,
 }
end

return UtilityAI
