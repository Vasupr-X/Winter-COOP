-- Simple deterministic scripted controller used in place of a full AI Director.
-- Reproduces the current alpha wave/captain cadence for normal trials and provides
-- straightforward priority-based attack selection for boss encounters.
local ScriptedController={}
ScriptedController.__index=ScriptedController

function ScriptedController.new()
 return setmetatable({
  name="scripted_controller",
 },ScriptedController)
end

function ScriptedController:onEncounterStart(ctx,world)
 local def=ctx.definition
 if not def then return end
 if def.kind=="boss" then
  -- Boss encounter scripts own their initial boss spawn via def.onStart;
  -- scripted controller only runs optional reinforcement waves if configured.
  if def.reinforcements and def.reinforcements.enabled then
   ctx.manager:setReinforcementPolicy(def.reinforcements)
  end
  return
 end
 local cfg=ctx.runConfig
 local players=math.max(1,world and world.heroCount or ctx.participants or 1)
 local startCount=(def.startCount or cfg.start)+players
 ctx.manager:queueGroup({
  groupId="wave_0",
  waveIndex=0,
  count=startCount,
  pool=def.pool,
  category="ordinary",
  telegraphed=true,
 })
 if def.captain then
  ctx.manager:scheduleCaptain(def.captain,def.captainAt or ctx.captainAt or 14)
 end
 ctx.manager:setReinforcementPolicy({
  enabled=true,
  baseCount=def.reinforce or cfg.reinforce,
  interval=def.interval or cfg.interval,
  minInterval=def.minInterval or cfg.minInterval,
  cap=def.cap or cfg.cap,
  pool=def.pool,
 })
end

function ScriptedController:onTick(ctx,world,dt)
 -- Scripted controller relies on EncounterManager's configured reinforcement schedule
 -- and captain timer; custom logic can be added by replacing this controller with AI Director.
end

function ScriptedController:onEvent(ctx,event,world)
 -- No dynamic adaptation in scripted mode.
end

function ScriptedController:onEncounterEnd(ctx,reason,world)
end

-- Return nil so EncounterManager falls back to nearest alive hero.
function ScriptedController:selectTarget(unit,candidates,ctx,world)
 return nil
end

-- Return nil so unit uses its default scripted combat.order / attack behavior.
function ScriptedController:selectUnitBehavior(unit,target,dist,ctx,world)
 return nil
end

-- Choose the highest-priority eligible pattern (eligiblePatterns is pre-sorted by priority desc).
function ScriptedController:selectBossAttack(bossState,eligiblePatterns,ctx,world)
 if eligiblePatterns and #eligiblePatterns>0 then
  return eligiblePatterns[1].id,nil
 end
 return nil
end

-- Do not force non-mandatory phase transitions in scripted mode.
function ScriptedController:selectBossPhase(bossState,ctx,world)
 return nil
end

return ScriptedController
