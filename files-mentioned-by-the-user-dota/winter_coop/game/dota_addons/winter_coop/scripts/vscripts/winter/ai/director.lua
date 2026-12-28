-- Full Non-Rubber-Banding AI Director for Winter Coop.
-- Implements 01_DIRECTOR.md: timed-colosseum pacing FSM, motifs, 8-step candidate pipeline,
-- atomic transactional spawn reservations, bounded semantic hints (Alien: Isolation),
-- and R6 §16.4 weighted-random safe-room selection.
local RNG = require("winter.rng")
local Trace = require("winter.trace")
local DensityCfg = require("winter.encounters.density_cfg")

local AIDirector = {}
AIDirector.__index = AIDirector

AIDirector.STATES = {
 OPEN = "OPEN",
 RISE = "RISE",
 CREST = "CREST",
 DRAIN = "DRAIN",
 SPACE = "SPACE",
 EVAC = "EVAC",
 DONE = "DONE",
}

AIDirector.MOTIFS = {
 "pressure",
 "crisis",
 "cooperation",
 "triumph",
 "respite",
}

-- Provisional pacing & scoring parameters (configurable, never rubber-bands stats/resources).
AIDirector.DEFAULTS = {
 decisionCadence = 0.5, -- 2 Hz evaluation [П]
 openDuration = 14.0, -- opening phase length [П]
 minStateTime = 6.0, -- hysteresis minimum dwell [П]
 maxRiseTime = 26.0,
 maxCrestTime = 20.0,
 maxDrainTime = 14.0,
 maxSpaceTime = 10.0,
 transitionCd = 2.5,
 crestIntensityEnter = 0.64,
 crestIntensityExit = 0.44,
 heroOverloadThreshold = 0.75,
 drainThreatThreshold = 0.72,
 highReserveThreshold = 0.72,
 lowReserveThreshold = 0.34,
 reservationTTL = 4.0,
 hintTTL = 6.0,
 baseWaveCd = 9.5,
 minWaveCd = 6.5,
 -- [TRIAL_PARAM] Overlapping wave parameters (Dec 28 Design Delta §1)
 overlappingWaves = DensityCfg.flags.overlappingWavesEnabled,
 overlapAliveRatio = DensityCfg.overlap.overlapAliveRatio,
 overlapTimeSec = DensityCfg.overlap.overlapTimeSec,
 minOverlapGapSec = DensityCfg.overlap.minOverlapGapSec,
 doorCampPenalty = 3.2, -- §16.4 lowers weight of camped doors without making them 0 [П]
 doorMinWeight = 0.15,
 maxLogEntries = 80,
}

local function isFiniteNum(v)
 return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function finiteOr(v, fallback)
 if isFiniteNum(v) then return v end
 return fallback
end

local function isValidEntity(ent)
 if ent == nil then return true end
 if (type(ent) == "userdata" or type(ent) == "table") and ent.IsNull then
  local ok, isNull = pcall(ent.IsNull, ent)
  return ok and not isNull
 end
 return true
end

local function isAliveEntity(ent)
 if ent == nil then return false end
 if not isValidEntity(ent) then return false end
 if ent.IsAlive then
  local ok, alive = pcall(ent.IsAlive, ent)
  return ok and alive == true
 end
 return true
end

local function clamp(v, lo, hi)
 if not isFiniteNum(v) then return lo end
 if v < lo then return lo end
 if v > hi then return hi end
 return v
end

local function heroSemanticTags(h, rawTel)
 local hSem = (type(h) == "table" and type(h.semantics) == "table") and h.semantics or nil
 local oSem = (rawTel and type(rawTel.heroSemantics) == "table" and h and h.playerId ~= nil) and rawTel.heroSemantics[h.playerId] or nil
 return hSem, oSem
end

local function hasCoopSemantic(h, rawTel)
 local hSem, oSem = heroSemanticTags(h, rawTel)
 if hSem and (hSem.voidDebt or hSem.highBounty or next(hSem) ~= nil) then return true end
 if oSem and (oSem.voidDebt or oSem.highBounty or next(oSem) ~= nil) then return true end
 return false
end

local function hasTargetSemantic(h, rawTel)
 local hSem, oSem = heroSemanticTags(h, rawTel)
 if hSem and (hSem.voidDebt or hSem.highBounty) then return true end
 if oSem and (oSem.voidDebt or oSem.highBounty) then return true end
 return false
end

local function isHeroOverloaded(playerId, rawTel, overloadThresh)
 if not rawTel or playerId == nil then return false end
 if rawTel.crisisHeroId ~= nil and rawTel.crisisHeroId == playerId then return true end
 local perHero = rawTel.perHeroIntensity
 if type(perHero) == "table" and perHero[playerId] ~= nil then
  return finiteOr(tonumber(perHero[playerId]), 0) >= overloadThresh
 end
 return false
end

-- Convert Observer counters (heals, ccEvents, targetSwitches) and perHeroIntensity
-- into bounded pacing/scoring signals so combat telemetry actively drives Director decisions.
local function deriveTelemetrySignals(self, rawTel)
 rawTel = rawTel or {}
 local counters = rawTel.counters or {}
 local heals = math.max(0, finiteOr(tonumber(counters.heals), 0))
 local ccEvents = math.max(0, finiteOr(tonumber(counters.ccEvents), 0))
 local switches = math.max(0, finiteOr(tonumber(counters.targetSwitches), 0))
 local perHero = rawTel.perHeroIntensity or {}
 local overloadThresh = finiteOr(self.cfg.heroOverloadThreshold, 0.75)
 local maxHeroInt, overloadedCount = 0, 0
 for _, v in pairs(perHero) do
  local iv = finiteOr(tonumber(v), 0)
  if iv > maxHeroInt then maxHeroInt = iv end
  if iv >= overloadThresh then overloadedCount = overloadedCount + 1 end
 end
 local healSignal = clamp(heals / 8.0, 0, 1.0)
 local ccSignal = clamp(ccEvents / 6.0, 0, 1.0)
 local switchSignal = clamp(switches / 10.0, 0, 1.0)
 local baseIntensity = finiteOr(rawTel.intensity, 0)
 -- High sustain nudges effective intensity slightly upward (anti-sustain pressure);
 -- heavy CC relieves burst pressure to avoid unfair stunlock piling.
 local effectiveIntensity = clamp(baseIntensity + healSignal * 0.14 - ccSignal * 0.10, 0, 1)
 return {
  heals = heals,
  ccEvents = ccEvents,
  targetSwitches = switches,
  healSignal = healSignal,
  ccSignal = ccSignal,
  switchSignal = switchSignal,
  maxHeroInt = maxHeroInt,
  overloadedCount = overloadedCount,
  overloadThresh = overloadThresh,
  baseIntensity = baseIntensity,
  effectiveIntensity = effectiveIntensity,
 }
end

function AIDirector.new(opts)
 opts = opts or {}
 local cfg = {}
 for k, v in pairs(AIDirector.DEFAULTS) do cfg[k] = v end
 for k, v in pairs(opts.cfg or {}) do cfg[k] = v end
 return setmetatable({
  name = "ai_director",
  cfg = cfg,
  rng = opts.rng or RNG.stream("director"),
  evacRng = opts.evacRng or RNG.stream("evac"),
  pacingState = AIDirector.STATES.OPEN,
  stateEnteredAt = 0,
  lastTransitionAt = -100,
  lastDecisionAt = -100,
  lastWaveAt = -100,
  lastWaveSize = 0,
  motif = "pressure",
  motifHistory = {},
  reservations = {}, -- [id] = { id, kind, count, threat, expiresAt, committed }
  nextResId = 1,
  targetHints = {}, -- [tag] = { heroEntity, playerId, reason, expiresAt }
  recentCandidates = {},
  decisionLog = {},
  bossAI = nil,
  selectedSafeRoom = nil,
  encounterStartedAt = 0,
  overrides = {}, -- test panel overrides: { pacingState, motif }
 }, AIDirector)
end

function AIDirector:reset()
 self.pacingState = AIDirector.STATES.OPEN
 self.stateEnteredAt = 0
 self.lastTransitionAt = -100
 self.lastDecisionAt = -100
 self.lastWaveAt = -100
 self.lastWaveSize = 0
 self.motif = "pressure"
 self.motifHistory = {}
 self.reservations = {}
 self.targetHints = {}
 self.recentCandidates = {}
 self.decisionLog = {}
 self.selectedSafeRoom = nil
 self.encounterStartedAt = 0
 self.overrides = {}
 if self._lastObserver and self._lastObserver.setReservedThreat then
  pcall(self._lastObserver.setReservedThreat, self._lastObserver, 0)
 end
 self._lastObserver = nil
 if self.bossAI and self.bossAI.reset then
  self.bossAI:reset()
 end
end

function AIDirector:setBossAI(bossAI)
 self.bossAI = bossAI
end

function AIDirector:forcePacingState(state, now)
 if AIDirector.STATES[state] then
  self.overrides.pacingState = state
  self.pacingState = state
  self.stateEnteredAt = finiteOr(now, 0)
  return true
 end
 self.overrides.pacingState = nil
 return false
end

function AIDirector:forceMotif(motif)
 if motif and motif ~= "" then
  self.overrides.motif = motif
  self.motif = motif
  return true
 end
 self.overrides.motif = nil
 return false
end

function AIDirector:_pushLog(entry)
 local list = self.decisionLog
 list[#list + 1] = entry
 if #list > self.cfg.maxLogEntries then
  table.remove(list, 1)
 end
end

-- =========================================================================
-- Transactional Spawn Reservations (active + reserved <= cap)
-- =========================================================================

function AIDirector:_pruneReservations(now, world)
 now = finiteOr(now, 0)
 local totalCount = 0
 local totalThreat = 0
 for id, r in pairs(self.reservations) do
  local expAt = finiteOr(r and r.expiresAt, -math.huge)
  if not r or expAt <= now or r.committed then
   self.reservations[id] = nil
  else
   totalCount = totalCount + math.max(0, finiteOr(r.count, 0))
   totalThreat = totalThreat + math.max(0, finiteOr(r.threat, 0))
  end
 end
 if world and world.telemetry and self._lastObserver and self._lastObserver.setReservedThreat then
  self._lastObserver:setReservedThreat(totalThreat)
 end
 return totalCount, totalThreat
end

function AIDirector:getReservedCount(now)
 local c = 0
 local hasNow = isFiniteNum(now)
 for _, r in pairs(self.reservations) do
  if r and not r.committed and (not hasNow or finiteOr(r.expiresAt, -math.huge) > now) then
   c = c + math.max(0, finiteOr(r.count, 0))
  end
 end
 return c
end

function AIDirector:reserveSpawn(kind, count, cap, activeAndPending, now, threatWeight)
 count = math.max(0, math.floor(finiteOr(count, 0)))
 if count <= 0 then return nil, "zero_count" end
 now = finiteOr(now, 0)
 local safeCap = math.max(0, finiteOr(cap, 64))
 local safeActive = math.max(0, finiteOr(activeAndPending, 0))
 local reserved = self:getReservedCount(now)
 local room = math.max(0, safeCap - safeActive - reserved)
 local granted = math.min(count, room)
 if granted <= 0 then return nil, "cap_reserved_full" end
 local id = "res_" .. tostring(self.nextResId)
 self.nextResId = self.nextResId + 1
 local tw = math.max(0, finiteOr(threatWeight, 0.05))
 local ttl = math.max(0, finiteOr(self.cfg.reservationTTL, 4.0))
 self.reservations[id] = {
  id = id,
  kind = kind or "group",
  count = granted,
  threat = granted * tw,
  createdAt = now,
  expiresAt = now + ttl,
  committed = false,
 }
 return self.reservations[id], nil
end

function AIDirector:commitReservation(resId)
 local r = self.reservations[resId]
 if not r or r.committed then return false end
 r.committed = true
 self.reservations[resId] = nil
 return true
end

function AIDirector:cancelReservation(resId)
 self.reservations[resId] = nil
end

-- =========================================================================
-- Pacing FSM & Motif Selection
-- =========================================================================

local function transitionState(self, nextState, now, reason)
 if self.pacingState == nextState then return end
 now = finiteOr(now, 0)
 local prev = self.pacingState
 self.pacingState = nextState
 self.stateEnteredAt = now
 self.lastTransitionAt = now
 self:_pushLog({
  t = now,
  kind = "pacing_transition",
  from = prev,
  to = nextState,
  reason = reason or "",
 })
 Trace.log("director", 2, "PACING", prev .. "->" .. nextState, "reason=" .. tostring(reason or ""))
end

function AIDirector:_updatePacing(now, world)
 if self.overrides.pacingState then
  self.pacingState = self.overrides.pacingState
  return
 end
 now = finiteOr(now, 0)
 local enc = world and world.encounter or {}
 if not enc.active then
  transitionState(self, AIDirector.STATES.DONE, now, "encounter_inactive")
  return
 end
 if enc.evacuationOpen or (enc.kind ~= "boss" and finiteOr(enc.remaining, 1) <= 0) then
  transitionState(self, AIDirector.STATES.EVAC, now, "evacuation_triggered")
  return
 end

 local rawTel = world and world.telemetry or {}
 local sig = deriveTelemetrySignals(self, rawTel)
 local intensity = sig.baseIntensity
 local pressureIntensity = clamp(intensity + sig.healSignal * 0.14, 0, 1)
 local upcomingThreat = finiteOr(rawTel.upcomingThreat, 0)
 local teamReserve = finiteOr(rawTel.teamReserve, 1)
 local enteredAt = finiteOr(self.stateEnteredAt, now)
 local dwell = math.max(0, now - enteredAt)
 local lastTrans = finiteOr(self.lastTransitionAt, -100)
 if now >= lastTrans and (now - lastTrans) < finiteOr(self.cfg.transitionCd, 2.5) then return end

 local st = self.pacingState
 if st == AIDirector.STATES.OPEN then
  if dwell >= self.cfg.openDuration or pressureIntensity >= 0.35 then
   transitionState(self, AIDirector.STATES.RISE, now, "opening_complete")
  end
 elseif st == AIDirector.STATES.RISE then
  if dwell >= self.cfg.minStateTime and (pressureIntensity >= self.cfg.crestIntensityEnter or upcomingThreat >= self.cfg.drainThreatThreshold or dwell >= self.cfg.maxRiseTime) then
   transitionState(self, AIDirector.STATES.CREST, now, "pressure_peaked")
  end
 elseif st == AIDirector.STATES.CREST then
  if dwell >= self.cfg.minStateTime and (intensity <= self.cfg.crestIntensityExit or teamReserve <= self.cfg.lowReserveThreshold or (sig.ccSignal >= 0.65 and intensity >= 0.55) or dwell >= self.cfg.maxCrestTime) then
   transitionState(self, AIDirector.STATES.DRAIN, now, "crest_complete")
  end
 elseif st == AIDirector.STATES.DRAIN then
  if dwell >= self.cfg.minStateTime and ((intensity <= 0.38 and upcomingThreat <= 0.45) or dwell >= self.cfg.maxDrainTime) then
   transitionState(self, AIDirector.STATES.SPACE, now, "wave_drained")
  end
 elseif st == AIDirector.STATES.SPACE then
  if dwell >= self.cfg.minStateTime and (dwell >= self.cfg.maxSpaceTime or (teamReserve >= 0.55 and upcomingThreat <= 0.30)) then
   transitionState(self, AIDirector.STATES.RISE, now, "space_ended")
  end
 end
end

local function repeatedMotifTwice(history, candidate)
 local n = #history
 return n >= 2 and history[n] == candidate and history[n - 1] == candidate
end

function AIDirector:_selectMotif(now, world)
 if self.overrides.motif then
  self.motif = self.overrides.motif
  return self.motif
 end
 local rawTel = world and world.telemetry or {}
 local sig = deriveTelemetrySignals(self, rawTel)
 local intensity = sig.baseIntensity
 local teamReserve = finiteOr(rawTel.teamReserve, 1)
 local desired = "pressure"
 if self.pacingState == AIDirector.STATES.DRAIN or self.pacingState == AIDirector.STATES.SPACE then
  desired = (teamReserve <= self.cfg.lowReserveThreshold) and "respite" or "triumph"
 elseif rawTel.crisisHeroId ~= nil or finiteOr(rawTel.zeroHeartCount, 0) > 0 then
  desired = "crisis"
 elseif self.pacingState == AIDirector.STATES.CREST then
  -- Check if any hero has a cooperative semantic hook (e.g. Void debt, high Bounty, or isolated hero)
  local hasCoopHook = false
  for _, h in ipairs((world and world.heroes) or {}) do
   if type(h) == "table" and h.alive and isValidEntity(h.entity) and (hasCoopSemantic(h, rawTel) or finiteOr(h.nearestAllyDistance, 0) > 1300) then
    hasCoopHook = true
    break
   end
  end
  desired = hasCoopHook and "cooperation" or "pressure"
 elseif teamReserve >= self.cfg.highReserveThreshold and (intensity < 0.35 or (sig.healSignal >= 0.5 and sig.ccSignal < 0.5 and sig.overloadedCount == 0)) then
  desired = "pressure"
 else
  desired = "cooperation"
 end

 -- Avoid 3 identical motifs in a row (except crisis/respite safety states)
 if desired ~= "crisis" and desired ~= "respite" and repeatedMotifTwice(self.motifHistory, desired) then
  desired = (desired == "pressure") and "cooperation" or "triumph"
 end

 if desired ~= self.motif then
  self.motif = desired
  self.motifHistory[#self.motifHistory + 1] = desired
  if #self.motifHistory > 5 then table.remove(self.motifHistory, 1) end
  Trace.log("director", 2, "MOTIF", desired, "state=" .. self.pacingState)
 end
 return self.motif
end

-- =========================================================================
-- 8-Step Candidate Decision Pipeline
-- =========================================================================

local function isActDensityActive(ctx)
 local def = ctx and ctx.definition or nil
 if def and def.useActDensity ~= nil then return def.useActDensity == true end
 if def and def.trial and def.trial.useActDensity ~= nil then return def.trial.useActDensity == true end
 if ctx and ctx.state and ctx.state.useActDensity ~= nil then return ctx.state.useActDensity == true end
 return false
end

local function resolveLiveCap(ctx, world)
 local def = ctx and ctx.definition or nil
 local cfg = ctx and ctx.runConfig or nil
 local enc = world and world.encounter or nil
 local act = (world and world.act) or (enc and enc.act) or (ctx and ctx.state and ctx.state.act) or (ctx and ctx.runState and ctx.runState.act) or 1
 local actProf = (world and world.actProf) or DensityCfg.getActProfile(act)
 local raw = (world and world.liveCap) or (ctx and ctx.state and ctx.state.liveCap) or (def and def.cap) or (isActDensityActive(ctx) and actProf.liveCap) or (cfg and cfg.cap) or actProf.liveCap or 64
 return math.max(0, finiteOr(raw, 64)), actProf
end

local function buildCandidates(self, ctx, world, now)
 ctx = ctx or {}
 world = world or {}
 now = finiteOr(now, 0)
 local def = ctx.definition or {}
 local players = math.max(1, math.floor(finiteOr(world.heroCount or ctx.participants, 1)))
 local baseReinforce = math.max(1, math.floor(finiteOr(def.reinforce or (ctx.runConfig and ctx.runConfig.reinforce), 4)))
 local useActDensity = isActDensityActive(ctx)
 local cap, resolvedProf = resolveLiveCap(ctx, world)
 local actProf = world.actProf or (useActDensity and resolvedProf or nil)
 local flankCount = baseReinforce + math.floor(players * 0.5)
 local pressureCount = baseReinforce + players
 local skirmishCount = math.max(2, math.floor(baseReinforce * 0.65))
 if actProf then
  local curLoad = math.max(0, finiteOr(world.enemyCount, 0)) + math.max(0, finiteOr(world.pendingCount, 0)) + self:getReservedCount(now)
  local roomLive = math.max(0, cap - curLoad)
  local maxPending = math.max(0, finiteOr(world.maxPendingSpawns, DensityCfg.getMaxPendingSpawns(actProf.act or 1)))
  local roomPending = math.max(0, maxPending - math.max(0, finiteOr(world.pendingCount, 0)))
  local budgetRem = math.max(0, finiteOr(actProf.totalPrimaryMax, math.huge) - math.max(0, finiteOr(world.primarySpawned, 0)))
  local wMin = math.max(1, math.floor(finiteOr(actProf.waveSizeMin, flankCount)))
  local wMax = math.max(wMin, math.floor(finiteOr(actProf.waveSizeMax, wMin)))
  local wTarget = math.max(wMin, math.min(wMax, math.floor(finiteOr(actProf.waveSizeTarget, math.floor((wMin + wMax) * 0.5)))))
  local function scaleWave(rawTarget)
   local desired = math.max(wMin, math.min(wMax, math.floor(rawTarget)))
   local allowed = math.min(desired, roomLive, roomPending, budgetRem)
   if allowed <= 0 then return desired end
   return allowed
  end
  flankCount = scaleWave(wTarget)
  pressureCount = scaleWave(wMax)
  skirmishCount = scaleWave(wMin)
 end
 local candidates = {
  { id = "WAIT", kind = "wait", count = 0, motifs = { respite = 1.0, triumph = 0.65, crisis = 0.55 } },
 }

 if def.kind == "boss" then
  if def.reinforcements and def.reinforcements.enabled then
   candidates[#candidates + 1] = {
    id = "BOSS_ADD_WAVE",
    kind = "reinforce",
    count = math.max(2, baseReinforce),
    pool = def.reinforcements.pool or def.pool,
    formation = "flank",
    motifs = { pressure = 0.85, cooperation = 0.70 },
   }
  end
  return candidates
 end

 candidates[#candidates + 1] = {
  id = "REINFORCE_FLANK",
  kind = "reinforce",
  count = flankCount,
  pool = def.pool,
  formation = "flank",
  motifs = { pressure = 0.85, cooperation = 0.80, triumph = 0.45 },
 }
 candidates[#candidates + 1] = {
  id = "REINFORCE_PRESSURE",
  kind = "reinforce",
  count = pressureCount,
  pool = def.pool,
  formation = "ring",
  motifs = { pressure = 1.0, triumph = 0.60 },
 }
 candidates[#candidates + 1] = {
  id = "REINFORCE_SKIRMISH",
  kind = "reinforce",
  count = skirmishCount,
  pool = def.pool,
  formation = "split",
  motifs = { crisis = 0.45, cooperation = 0.90, respite = 0.25 },
 }

 local hasScheduledCaptain = ctx.state and ctx.state.captainSchedule ~= nil
 if def.captain and not hasScheduledCaptain and not (world.encounter and world.encounter.captainSpawned) then
  candidates[#candidates + 1] = {
   id = "SPAWN_CAPTAIN",
   kind = "captain",
   count = 1,
   captainKind = def.captain,
   motifs = { pressure = 0.95, cooperation = 0.95, triumph = 0.85 },
  }
 end

 -- Semantic cooperation hint candidate (Alien: Isolation bounded target hint).
 -- Skips overloaded/crisis heroes (perHeroIntensity >= heroOverloadThreshold) and prefers lowest-stress tagged hero.
 local rawTel = world.telemetry or {}
 local perHero = rawTel.perHeroIntensity or {}
 local overloadThresh = finiteOr(self.cfg.heroOverloadThreshold, 0.75)
 local taggedHero, bestHeroInt, bestHeroId = nil, math.huge, nil
 local skippedOverloaded = false
 for _, h in ipairs(world.heroes or {}) do
  if type(h) == "table" and h.alive and isValidEntity(h.entity) and (hasTargetSemantic(h, rawTel) or finiteOr(h.nearestAllyDistance, 0) > 1400) then
   if isHeroOverloaded(h.playerId, rawTel, overloadThresh) then
    skippedOverloaded = true
   else
    local heroInt = (h.playerId ~= nil and perHero[h.playerId] ~= nil) and finiteOr(tonumber(perHero[h.playerId]), 0) or 0
    local hKey = tostring(h.playerId ~= nil and h.playerId or "")
    if heroInt < bestHeroInt or (heroInt == bestHeroInt and (bestHeroId == nil or hKey < bestHeroId)) then
     taggedHero = h
     bestHeroInt = heroInt
     bestHeroId = hKey
    end
   end
  end
 end
 if taggedHero then
  candidates[#candidates + 1] = {
   id = "COOPERATION_TARGET_HINT",
   kind = "hint",
   count = 0,
   targetHero = taggedHero,
   skippedOverloaded = skippedOverloaded,
   motifs = { cooperation = 1.0, pressure = 0.55 },
  }
 end

 return candidates
end

local function filterCandidates(self, candidates, ctx, world, now)
 ctx = ctx or {}
 world = world or {}
 now = finiteOr(now, 0)
 local legal, rejected = {}, {}
 local enc = world.encounter or {}
 local cap, actProf = resolveLiveCap(ctx, world)
 local act = actProf.act or world.act or enc.act or (ctx.runState and ctx.runState.act) or 1
 local enforceBudget = isActDensityActive(ctx)
 local curLoad = math.max(0, finiteOr(world.enemyCount, 0)) + math.max(0, finiteOr(world.pendingCount, 0)) + self:getReservedCount(now)
 local rawTel = world.telemetry or {}
 local sig = deriveTelemetrySignals(self, rawTel)
 local telIntensity = sig.baseIntensity
 local telReserve = finiteOr(rawTel.teamReserve, 1)
 local baseCd = (self.pacingState == AIDirector.STATES.CREST) and self.cfg.minWaveCd or self.cfg.baseWaveCd
 local waveCd = math.max(self.cfg.minWaveCd * 0.85, baseCd * (1.0 - 0.15 * sig.healSignal))
 local lastWave = finiteOr(enc.lastWaveAt or self.lastWaveAt, -100)
 local useOverlap = (self.cfg.overlappingWaves ~= false) and DensityCfg.flags.overlappingWavesEnabled
 local overlapAllowed = false
 if useOverlap then
  overlapAllowed = DensityCfg.shouldTriggerOverlap(act, {
   now = now,
   lastWaveAt = lastWave,
   liveCount = world.enemyCount or 0,
   pendingCount = (world.pendingCount or 0) + self:getReservedCount(now),
   lastWaveSize = enc.lastWaveSize or self.lastWaveSize or 0,
   primarySpawned = enforceBudget and (world.primarySpawned or 0) or nil,
   liveCap = cap,
  })
 end
 local primarySpawned = finiteOr(world.primarySpawned, 0)

 for _, c in ipairs(candidates or {}) do
  local why = nil
  if c.kind == "reinforce" then
   if self.pacingState == AIDirector.STATES.EVAC or self.pacingState == AIDirector.STATES.DONE then
    why = "evac_or_done"
   elseif self.pacingState == AIDirector.STATES.DRAIN then
    why = "drain_phase_window"
   elseif self.pacingState == AIDirector.STATES.SPACE then
    why = "breathing_space_window"
   elseif enforceBudget and primarySpawned + math.max(0, finiteOr(c.count, 0)) > actProf.totalPrimaryMax then
    why = "primary_budget_exhausted"
   elseif (not overlapAllowed) and now >= lastWave and (now - lastWave) < waveCd then
    why = "wave_cooldown"
   elseif curLoad + math.max(0, finiteOr(c.count, 0)) > cap then
    why = "cap_exceeded"
   elseif (telIntensity >= 0.88 and telReserve <= 0.28) or (sig.ccSignal >= 0.65 and telIntensity + sig.ccSignal * 0.15 >= 0.88 and telReserve <= 0.35) then
    why = "fairness_crisis_guard"
   elseif (world.hazards and #world.hazards or 0) >= 12 and c.id == "REINFORCE_PRESSURE" then
    why = "escape_route_hazard_guard"
   end
  elseif c.kind == "captain" then
   local minTime = finiteOr((ctx.definition and ctx.definition.captainAt) or ctx.captainAt, 14)
   if finiteOr(enc.elapsed, 0) < minTime then
    why = "captain_too_early"
   elseif curLoad + 1 > cap then
    why = "cap_exceeded"
   elseif self.pacingState == AIDirector.STATES.EVAC or self.pacingState == AIDirector.STATES.SPACE then
    why = "invalid_pacing_state"
   end
  elseif c.kind == "hint" then
   if finiteOr(world.enemyCount, 0) <= 0 then
    why = "no_active_enemies"
   end
  end

  if why then
   rejected[#rejected + 1] = { id = c.id, reason = why }
  else
   legal[#legal + 1] = c
  end
 end

 if #legal == 0 then
  legal[1] = { id = "WAIT", kind = "wait", count = 0, motifs = { respite = 1.0 } }
 end
 return legal, rejected
end

local function scoreCandidate(self, c, world)
 local rawTel = world and world.telemetry or {}
 local sig = deriveTelemetrySignals(self, rawTel)
 local intensity = sig.baseIntensity
 local upcomingThreat = finiteOr(rawTel.upcomingThreat, 0)
 local teamReserve = finiteOr(rawTel.teamReserve, 1)
 local fitToMotif = finiteOr(c.motifs and c.motifs[self.motif], 0.35)
 local novelty = 0.25
 for i = math.max(1, #self.recentCandidates - 2), #self.recentCandidates do
  if self.recentCandidates[i] == c.id then
   novelty = novelty - 0.14
  end
 end
 local buildOpp = (c.kind == "reinforce" and teamReserve >= 0.65) and 0.25 or 0.05
 local teamCoop = (c.kind == "hint" or c.id == "REINFORCE_FLANK" or c.id == "SPAWN_CAPTAIN") and 0.20 or 0.0
 local excessPressure = 0
 if c.kind == "reinforce" then
  excessPressure = math.max(0, (intensity - 0.55) * 0.9 + (upcomingThreat - 0.70) * 0.7)
 end
 local repetition = (self.recentCandidates[#self.recentCandidates] == c.id and c.id ~= "WAIT") and 0.22 or 0
 local anyHeroOverloaded = rawTel.crisisHeroId ~= nil or sig.overloadedCount > 0
 local targetOverload = (anyHeroOverloaded and c.id == "REINFORCE_PRESSURE") and 0.35 or 0
 -- Telemetry feedback: high heals favor anti-sustain pressure; high CC favors breathing room;
 -- high target switches favor flanking/skirmishing over rigid frontal pressure.
 local telAdj = 0
 if c.id == "REINFORCE_PRESSURE" then
  telAdj = telAdj + 0.30 * sig.healSignal - 0.35 * sig.ccSignal - 0.10 * sig.switchSignal
 elseif c.id == "SPAWN_CAPTAIN" then
  telAdj = telAdj + 0.25 * sig.healSignal - 0.20 * sig.ccSignal
 elseif c.id == "REINFORCE_FLANK" then
  telAdj = telAdj + 0.22 * sig.switchSignal - 0.18 * sig.ccSignal
 elseif c.id == "REINFORCE_SKIRMISH" then
  telAdj = telAdj + 0.16 * sig.switchSignal
 elseif c.id == "WAIT" then
  telAdj = telAdj - 0.25 * sig.healSignal + 0.28 * sig.ccSignal + (anyHeroOverloaded and 0.18 or 0)
 end
 local runtimeCost = math.max(0, finiteOr(c.count, 0)) * 0.012
 local score = fitToMotif + novelty + buildOpp + teamCoop + telAdj - excessPressure - repetition - targetOverload - runtimeCost
 if not isFiniteNum(score) then score = 0.05 end
 return math.max(0.05, score)
end

-- =========================================================================
-- DirectorAPI Lifecycle Hooks
-- =========================================================================

function AIDirector:onEncounterStart(ctx, world)
 if not ctx then return end
 local now = finiteOr(world and world.time, 0)
 self:reset()
 self.encounterStartedAt = now
 self.stateEnteredAt = now
 self.lastDecisionAt = now
 self.lastWaveAt = now
 self.lastWaveSize = 0
 self._lastObserver = ctx.manager and ctx.manager.world and ctx.manager.world.observer or nil

 local def = ctx.definition
 if not def then return end
 -- Disable blind fixed-interval reinforcement loop; AIDirector schedules waves dynamically.
 if def.kind ~= "boss" and ctx.manager then
  if ctx.manager.setReinforcementPolicy then
   ctx.manager:setReinforcementPolicy({ enabled = false })
  end
  local alreadyPending = math.max(0, finiteOr(world and world.pendingCount, 0))
  local alreadyAlive = math.max(0, finiteOr(world and world.enemyCount, 0))
  if world == nil and ctx.manager.arena then
   alreadyPending = math.max(alreadyPending, #(ctx.manager.arena.pending or {}))
   alreadyAlive = math.max(alreadyAlive, #(ctx.manager.arena.foes or {}))
  end
  if alreadyPending <= 0 and alreadyAlive <= 0 then
   local cfg = ctx.runConfig or {}
   local players = math.max(1, math.floor(finiteOr((world and world.heroCount) or ctx.participants, 1)))
   local startCount = math.max(1, math.floor(finiteOr(def.startCount or cfg.start, 10))) + players
   local cap = resolveLiveCap(ctx, world)
   local res = self:reserveSpawn("opening", startCount, cap, 0, now, 0.04)
   if res then
    if ctx.manager.queueGroup then
     ctx.manager:queueGroup({
      groupId = "director_open_0",
      waveIndex = 0,
      count = res.count,
      pool = def.pool,
      category = "ordinary",
      telegraphed = true,
     })
     self:commitReservation(res.id)
     if ctx.manager.director and ctx.manager.director.recordDecision then
      ctx.manager.director:recordDecision("director_open_wave", { count = res.count, state = self.pacingState }, "encounter_open")
     end
    else
     self:cancelReservation(res.id)
    end
   end
  elseif ctx.manager.director and ctx.manager.director.recordDecision then
   ctx.manager.director:recordDecision("director_open_skipped", { pending = alreadyPending, alive = alreadyAlive, state = self.pacingState }, "encounter_onStart_queued")
  end
 end
end

function AIDirector:onTick(ctx, world, dt)
 if not ctx or not world or not world.encounter or not world.encounter.active then return end
 local now = finiteOr(world.time, 0)
 self:_pruneReservations(now, world)

 -- Prune expired, stale/null-entity, or overloaded-hero semantic hints
 local rawTel = world.telemetry or {}
 local overloadThresh = finiteOr(self.cfg.heroOverloadThreshold, 0.75)
 for tag, hint in pairs(self.targetHints) do
  if not hint or finiteOr(hint.expiresAt, -math.huge) <= now or not isAliveEntity(hint.heroEntity)
   or isHeroOverloaded(hint.playerId, rawTel, overloadThresh) then
   self.targetHints[tag] = nil
  end
 end

 local lastDec = finiteOr(self.lastDecisionAt, -100)
 if now >= lastDec and (now - lastDec) < finiteOr(self.cfg.decisionCadence, 0.5) then return end
 self.lastDecisionAt = now

 self:_updatePacing(now, world)
 self:_selectMotif(now, world)

 if self.pacingState == AIDirector.STATES.EVAC then
  if not self.selectedSafeRoom then
   self.selectedSafeRoom = self:selectSafeRoom(world)
   if ctx.manager and ctx.manager.director and ctx.manager.director.recordDecision then
    ctx.manager.director:recordDecision("select_safe_room", { room = self.selectedSafeRoom }, "evacuation_weighted_random")
   end
  end
  return
 end

 if self.pacingState == AIDirector.STATES.DONE then return end

 -- 8-step candidate pipeline
 local raw = buildCandidates(self, ctx, world, now)
 local legal, rejected = filterCandidates(self, raw, ctx, world, now)
 local scored = {}
 for _, c in ipairs(legal) do
  scored[#scored + 1] = { candidate = c, score = scoreCandidate(self, c, world) }
 end
 local chosenEntry = self.rng:weightedPick(scored, function(item) return item.score end)
 local chosen = chosenEntry and chosenEntry.candidate or legal[1]

 self.recentCandidates[#self.recentCandidates + 1] = chosen.id
 if #self.recentCandidates > 8 then table.remove(self.recentCandidates, 1) end

 local cap = resolveLiveCap(ctx, world)
 local curLoad = math.max(0, finiteOr(world.enemyCount, 0)) + math.max(0, finiteOr(world.pendingCount, 0))
 local execNote = "wait"

 if chosen.kind == "reinforce" then
  local res, err = self:reserveSpawn(chosen.id, chosen.count, cap, curLoad, now, 0.045)
  if res then
   -- Pre-spawn revalidation
   if curLoad + res.count <= cap and ctx.manager and ctx.manager.queueGroup then
    local waveNum = math.floor(finiteOr(ctx.state and ctx.state.wave, 0)) + 1
    local queued = ctx.manager:queueGroup({
     groupId = "dir_" .. chosen.id .. "_" .. tostring(waveNum),
     waveIndex = waveNum,
     count = res.count,
     pool = chosen.pool,
     category = "ordinary",
     telegraphed = true,
     formation = chosen.formation,
    })
    if queued == nil or (tonumber(queued) or 0) > 0 then
     local actualCount = (queued ~= nil and tonumber(queued)) or res.count
     if ctx.state then ctx.state.wave = waveNum end
     self:commitReservation(res.id)
     self.lastWaveAt = now
     self.lastWaveSize = actualCount
     execNote = "spawned_" .. tostring(actualCount)
    else
     self:cancelReservation(res.id)
     execNote = "queue_rejected"
    end
   else
    self:cancelReservation(res.id)
    execNote = "revalidation_cancelled"
   end
  else
   execNote = "reserve_failed:" .. tostring(err)
  end
 elseif chosen.kind == "captain" then
  local res = self:reserveSpawn("captain", 1, cap, curLoad, now, 0.24)
  if res then
   if ctx.manager and ctx.manager.scheduleCaptain then
    ctx.manager:scheduleCaptain(chosen.captainKind, 0.5)
    self:commitReservation(res.id)
    execNote = "captain_scheduled:" .. tostring(chosen.captainKind)
   else
    self:cancelReservation(res.id)
    execNote = "captain_no_manager"
   end
  end
 elseif chosen.kind == "hint" and chosen.targetHero and isValidEntity(chosen.targetHero.entity) then
  self.targetHints.cooperation = {
   heroEntity = chosen.targetHero.entity,
   playerId = chosen.targetHero.playerId,
   reason = "semantic_cooperation",
   expiresAt = now + finiteOr(self.cfg.hintTTL, 6.0),
  }
  execNote = "hint_hero_" .. tostring(chosen.targetHero.playerId)
 end

 local sig = deriveTelemetrySignals(self, rawTel)
 local rec = {
  t = now,
  state = self.pacingState,
  motif = self.motif,
  chosen = chosen.id,
  score = finiteOr(chosenEntry and chosenEntry.score, 0),
  result = execNote,
  rejectedCount = #rejected,
  rejected = rejected,
  intensity = sig.baseIntensity,
  effectiveIntensity = sig.effectiveIntensity,
  threat = finiteOr(rawTel.upcomingThreat, 0),
  reserve = finiteOr(rawTel.teamReserve, 1),
  heals = sig.heals,
  ccEvents = sig.ccEvents,
  targetSwitches = sig.targetSwitches,
  overloadedCount = sig.overloadedCount,
  hintSkippedOverloaded = chosen.skippedOverloaded == true,
 }
 self:_pushLog(rec)
 if chosen.id ~= "WAIT" then
  if ctx.manager and ctx.manager.director and ctx.manager.director.recordDecision then
   ctx.manager.director:recordDecision("director_pipeline", rec, chosen.id)
  end
  Trace.log("director", 2, "DECIDE", chosen.id, "state=" .. self.pacingState, "motif=" .. self.motif, "res=" .. execNote, string.format("I=%.2f T=%.2f R=%.2f", rec.intensity, rec.threat, rec.reserve))
 end
end

function AIDirector:onEvent(ctx, event, world)
 if not event or not world then return end
 local now = finiteOr(world.time, 0)
 if event.kind == "hero_down" and self.pacingState == AIDirector.STATES.CREST then
  transitionState(self, AIDirector.STATES.DRAIN, now, "hero_down_pressure_release")
 end
end

function AIDirector:onEncounterEnd(ctx, reason, world)
 local now = finiteOr(world and world.time, 0)
 transitionState(self, AIDirector.STATES.DONE, now, reason or "ended")
 self.reservations = {}
 self.targetHints = {}
 if self._lastObserver and self._lastObserver.setReservedThreat then
  pcall(self._lastObserver.setReservedThreat, self._lastObserver, 0)
 end
 self._lastObserver = nil
end

-- Bounded semantic target hint (only applied to matching flanker/thief roles, never global wallhack).
function AIDirector:selectTarget(unit, candidates, ctx, world)
 if not unit or not isValidEntity(unit) then return nil end
 local hint = self.targetHints.cooperation
 if not hint or not hint.heroEntity or not isAliveEntity(hint.heroEntity) then
  self.targetHints.cooperation = nil
  return nil
 end
 if world and isFiniteNum(world.time) and finiteOr(hint.expiresAt, -math.huge) <= world.time then
  self.targetHints.cooperation = nil
  return nil
 end
 local rawTel = world and world.telemetry or nil
 if rawTel and isHeroOverloaded(hint.playerId, rawTel, finiteOr(self.cfg.heroOverloadThreshold, 0.75)) then
  return nil
 end
 local role = unit.wcRole or unit.wcCategory or unit.wc or ""
 if role == "troll_thief" or role == "thief" or role == "captain" or role == "flanker" then
  for _, c in ipairs(candidates or {}) do
   if c == hint.heroEntity and isAliveEntity(c) then
    return c
   end
  end
 end
 return nil
end

function AIDirector:selectUnitBehavior(unit, target, dist, ctx, world)
 return nil
end

function AIDirector:selectBossAttack(bossState, eligiblePatterns, ctx, world)
 if self.bossAI and self.bossAI.selectAttack then
  return self.bossAI:selectAttack(bossState, eligiblePatterns, ctx, world)
 end
 if eligiblePatterns and #eligiblePatterns > 0 then
  return eligiblePatterns[1].id, nil
 end
 return nil
end

function AIDirector:selectBossPhase(bossState, ctx, world)
 if self.bossAI and self.bossAI.selectPhase then
  return self.bossAI:selectPhase(bossState, ctx, world)
 end
 return nil
end

-- =========================================================================
-- R6 §16.4 Weighted-Random Safe Room Selection (Never Deterministic!)
-- =========================================================================

function AIDirector:selectSafeRoom(world, doorIds)
 if type(doorIds) ~= "table" or #doorIds == 0 then
  doorIds = { "left", "right", "bottom" }
 end
 local exposure = (world and world.telemetry and world.telemetry.doorExposure) or {}
 local minW = math.max(0.01, finiteOr(self.cfg.doorMinWeight, 0.15))
 local penalty = math.max(0, finiteOr(self.cfg.doorCampPenalty, 3.2))
 local weighted = {}
 for _, id in ipairs(doorIds) do
  local exp = math.max(0, finiteOr(tonumber(exposure[id]), 0))
  local denom = 1.0 + penalty * exp
  local rawW = (isFiniteNum(denom) and denom > 0) and (1.0 / denom) or minW
  local w = isFiniteNum(rawW) and math.max(minW, rawW) or minW
  weighted[#weighted + 1] = { id = id, weight = w, exposure = exp }
 end
 local pick = self.evacRng:weightedPick(weighted, function(item) return item.weight end)
 local roomId = pick and pick.id or doorIds[1]
 self.selectedSafeRoom = roomId
 Trace.log("director", 1, "SAFE_ROOM", roomId, "weights=" .. tostring(#weighted))
 return roomId, weighted
end

function AIDirector:getDiagnostics()
 return {
  controller = self.name,
  pacingState = self.pacingState,
  motif = self.motif,
  motifHistory = self.motifHistory,
  reservedCount = self:getReservedCount(),
  selectedSafeRoom = self.selectedSafeRoom,
  recentLog = self.decisionLog,
  overrides = self.overrides,
 }
end

return AIDirector
