-- External controller / Director contract, safety limits, and decision dispatch.
-- Allows swapping between the default ScriptedController and a future AI Director
-- without modifying individual encounters, unit AI, or boss scripts.
local DensityCfg=require("winter.encounters.density_cfg")
local DirectorAPI={}
DirectorAPI.__index=DirectorAPI

local function defaultTime()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

-- [TRIAL_PARAM] maxPendingSpawns raised 32 -> 96 for Dec 28 Design Delta §1 overlapping waves.
local DEFAULT_LIMITS={
 maxTotalEnemies=64,
 maxPendingSpawns=DensityCfg.maxPendingSpawns or 96,
 maxHazards=64,
 perKindCap={}, -- e.g. { tinker = 5, prophet = 2 }
}

function DirectorAPI.new(events,opts)
 opts=opts or {}
 local limits={}
 for k,v in pairs(DEFAULT_LIMITS) do limits[k]=v end
 for k,v in pairs(opts.limits or {}) do limits[k]=v end
 return setmetatable({
  events=events,
  timeFn=opts.timeFn or defaultTime,
  controller=nil,
  limits=limits,
  decisions={},
  maxDecisions=opts.maxDecisions or 128,
 },DirectorAPI)
end

-- Set the active controller. Controller table may implement any subset of:
--   name (string)
--   onEncounterStart(ctx, world)
--   onTick(ctx, world, dt)
--   onEvent(ctx, event, world)
--   onEncounterEnd(ctx, reason, world)
--   selectTarget(unit, candidates, ctx, world) -> heroEntity | nil
--   selectUnitBehavior(unit, target, dist, ctx, world) -> { action=..., ... } | nil
--   selectBossAttack(bossState, eligiblePatterns, ctx, world) -> patternId, hint | nil
--   selectBossPhase(bossState, ctx, world) -> phaseId | nil
function DirectorAPI:setController(controller)
 self.controller=controller
 self:recordDecision("set_controller",{name=controller and controller.name or "none"},"controller_swapped")
end

function DirectorAPI:getController()
 return self.controller
end

function DirectorAPI:setLimits(patch)
 for k,v in pairs(patch or {}) do
  if k=="perKindCap" and type(v)=="table" then
   self.limits.perKindCap=self.limits.perKindCap or {}
   for kind,cap in pairs(v) do self.limits.perKindCap[kind]=cap end
  else
   self.limits[k]=v
  end
 end
end

-- Enforce hard caps on spawn requests regardless of which controller issued them.
function DirectorAPI:clampSpawnCount(kind,requested,world,overrideCaps)
 local count=math.max(0,math.floor(requested or 0))
 if count==0 then return 0,"zero_requested" end
 local maxTotal=(overrideCaps and overrideCaps.maxTotalEnemies) or self.limits.maxTotalEnemies
 local maxPending=(overrideCaps and overrideCaps.maxPendingSpawns) or self.limits.maxPendingSpawns
 local curTotal=(world and world.enemyCount or 0)+(world and world.pendingCount or 0)
 local roomTotal=math.max(0,maxTotal-curTotal)
 local roomPending=math.max(0,maxPending-(world and world.pendingCount or 0))
 local allowed=math.min(count,roomTotal,roomPending)
 local primaryRem=overrideCaps and overrideCaps.primaryBudgetRemaining
 if primaryRem~=nil then
  allowed=math.min(allowed,math.max(0,math.floor(primaryRem)))
 end
 local perKind=(overrideCaps and overrideCaps.perKindCap and overrideCaps.perKindCap[kind]) or (self.limits.perKindCap and self.limits.perKindCap[kind])
 if perKind then
  local curKind=(world and world.enemyCountsByKind and world.enemyCountsByKind[kind]) or 0
  allowed=math.min(allowed,math.max(0,perKind-curKind))
 end
 if allowed<count then
  return allowed,"clamped_by_limits"
 end
 return allowed,nil
end

function DirectorAPI:recordDecision(kind,details,reason)
 local rec={
  time=self.timeFn(),
  controller=self.controller and self.controller.name or "none",
  kind=kind,
  details=details or {},
  reason=reason or "",
 }
 table.insert(self.decisions,rec)
 if #self.decisions>self.maxDecisions then table.remove(self.decisions,1) end
 if self.events then
  self.events:emit("director_decision",rec)
 end
 return rec
end

function DirectorAPI:getDecisions(limit)
 if not limit or limit>=#self.decisions then return self.decisions end
 local out={}
 for i=#self.decisions-limit+1,#self.decisions do out[#out+1]=self.decisions[i] end
 return out
end

function DirectorAPI:clearDecisions()
 self.decisions={}
end

local function invoke(self,method,...)
 local ctrl=self.controller
 if not ctrl or type(ctrl[method])~="function" then return nil end
 local ok,a,b=pcall(ctrl[method],ctrl,...)
 if not ok then
  print("[WC][DirectorAPI] controller error in "..method..": "..tostring(a))
  return nil
 end
 return a,b
end

function DirectorAPI:onEncounterStart(ctx,world)
 return invoke(self,"onEncounterStart",ctx,world)
end

function DirectorAPI:onTick(ctx,world,dt)
 return invoke(self,"onTick",ctx,world,dt)
end

function DirectorAPI:onEvent(ctx,event,world)
 return invoke(self,"onEvent",ctx,event,world)
end

function DirectorAPI:onEncounterEnd(ctx,reason,world)
 return invoke(self,"onEncounterEnd",ctx,reason,world)
end

function DirectorAPI:selectTarget(unit,candidates,ctx,world)
 return invoke(self,"selectTarget",unit,candidates,ctx,world)
end

function DirectorAPI:selectUnitBehavior(unit,target,dist,ctx,world)
 return invoke(self,"selectUnitBehavior",unit,target,dist,ctx,world)
end

function DirectorAPI:selectBossAttack(bossState,eligiblePatterns,ctx,world)
 return invoke(self,"selectBossAttack",bossState,eligiblePatterns,ctx,world)
end

function DirectorAPI:selectBossPhase(bossState,ctx,world)
 return invoke(self,"selectBossPhase",bossState,ctx,world)
end

return DirectorAPI
