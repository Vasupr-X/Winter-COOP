-- Full Non-Rubber-Banding AI Director for Winter Coop.
-- Implements 01_DIRECTOR.md: timed-colosseum pacing FSM, motifs, 8-step candidate pipeline,
-- atomic transactional spawn reservations, bounded semantic hints (Alien: Isolation),
-- and R6 §16.4 weighted-random safe-room selection.
local RNG = require("winter.rng")
local Trace = require("winter.trace")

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
 drainThreatThreshold = 0.72,
 highReserveThreshold = 0.72,
 lowReserveThreshold = 0.34,
 reservationTTL = 4.0,
 hintTTL = 6.0,
 baseWaveCd = 9.5,
 minWaveCd = 6.5,
 doorCampPenalty = 3.2, -- §16.4 lowers weight of camped doors without making them 0 [П]
 doorMinWeight = 0.15,
 maxLogEntries = 80,
}

local function clamp(v, lo, hi)
 if v < lo then return lo end
 if v > hi then return hi end
 return v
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
 self.motif = "pressure"
 self.motifHistory = {}
 self.reservations = {}
 self.targetHints = {}
 self.recentCandidates = {}
 self.decisionLog = {}
 self.selectedSafeRoom = nil
 self.overrides = {}
end

function AIDirector:setBossAI(bossAI)
 self.bossAI = bossAI
end

function AIDirector:forcePacingState(state, now)
 if AIDirector.STATES[state] then
  self.overrides.pacingState = state
  self.pacingState = state
  self.stateEnteredAt = now or 0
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
 local totalCount = 0
 local totalThreat = 0
 for id, r in pairs(self.reservations) do
  if r.expiresAt <= now or r.committed then
   self.reservations[id] = nil
  else
   totalCount = totalCount + r.count
   totalThreat = totalThreat + r.threat
  end
 end
 if world and world.telemetry and self._lastObserver then
  self._lastObserver:setReservedThreat(totalThreat)
 end
 return totalCount, totalThreat
end

function AIDirector:getReservedCount(now)
 local c = 0
 for _, r in pairs(self.reservations) do
  if not r.committed and (not now or r.expiresAt > now) then
   c = c + r.count
  end
 end
 return c
end

function AIDirector:reserveSpawn(kind, count, cap, activeAndPending, now, threatWeight)
 count = math.max(0, math.floor(count or 0))
 if count <= 0 then return nil, "zero_count" end
 local reserved = self:getReservedCount(now)
 local room = math.max(0, (cap or 64) - (activeAndPending or 0) - reserved)
 local granted = math.min(count, room)
 if granted <= 0 then return nil, "cap_reserved_full" end
 local id = "res_" .. tostring(self.nextResId)
 self.nextResId = self.nextResId + 1
 self.reservations[id] = {
  id = id,
  kind = kind or "group",
  count = granted,
  threat = granted * (threatWeight or 0.05),
  createdAt = now,
  expiresAt = now + self.cfg.reservationTTL,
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
 local enc = world and world.encounter or {}
 if not enc.active then
  transitionState(self, AIDirector.STATES.DONE, now, "encounter_inactive")
  return
 end
 if enc.evacuationOpen or (enc.kind ~= "boss" and (enc.remaining or 1) <= 0) then
  transitionState(self, AIDirector.STATES.EVAC, now, "evacuation_triggered")
  return
 end

 local tel = world.telemetry or { intensity = 0, upcomingThreat = 0, teamReserve = 1 }
 local dwell = now - self.stateEnteredAt
 if now - self.lastTransitionAt < self.cfg.transitionCd then return end

 local st = self.pacingState
 if st == AIDirector.STATES.OPEN then
  if dwell >= self.cfg.openDuration or tel.intensity >= 0.35 then
   transitionState(self, AIDirector.STATES.RISE, now, "opening_complete")
  end
 elseif st == AIDirector.STATES.RISE then
  if dwell >= self.cfg.minStateTime and (tel.intensity >= self.cfg.crestIntensityEnter or tel.upcomingThreat >= self.cfg.drainThreatThreshold or dwell >= self.cfg.maxRiseTime) then
   transitionState(self, AIDirector.STATES.CREST, now, "pressure_peaked")
  end
 elseif st == AIDirector.STATES.CREST then
  if dwell >= self.cfg.minStateTime and (tel.intensity <= self.cfg.crestIntensityExit or tel.teamReserve <= self.cfg.lowReserveThreshold or dwell >= self.cfg.maxCrestTime) then
   transitionState(self, AIDirector.STATES.DRAIN, now, "crest_complete")
  end
 elseif st == AIDirector.STATES.DRAIN then
  if dwell >= self.cfg.minStateTime and ((tel.intensity <= 0.38 and tel.upcomingThreat <= 0.45) or dwell >= self.cfg.maxDrainTime) then
   transitionState(self, AIDirector.STATES.SPACE, now, "wave_drained")
  end
 elseif st == AIDirector.STATES.SPACE then
  if dwell >= self.cfg.minStateTime and (dwell >= self.cfg.maxSpaceTime or (tel.teamReserve >= 0.55 and tel.upcomingThreat <= 0.30)) then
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
 local tel = world.telemetry or { intensity = 0, upcomingThreat = 0, teamReserve = 1 }
 local desired = "pressure"
 if self.pacingState == AIDirector.STATES.DRAIN or self.pacingState == AIDirector.STATES.SPACE then
  desired = (tel.teamReserve <= self.cfg.lowReserveThreshold) and "respite" or "triumph"
 elseif tel.crisisHeroId ~= nil or (tel.zeroHeartCount or 0) > 0 then
  desired = "crisis"
 elseif self.pacingState == AIDirector.STATES.CREST then
  -- Check if any hero has a cooperative semantic hook (e.g. Void debt or isolated hero)
  local hasCoopHook = false
  for _, h in ipairs(world.heroes or {}) do
   if h.alive and ((h.semantics and next(h.semantics) ~= nil) or (h.nearestAllyDistance or 0) > 1300) then
    hasCoopHook = true
    break
   end
  end
  desired = hasCoopHook and "cooperation" or "pressure"
 elseif tel.teamReserve >= self.cfg.highReserveThreshold and tel.intensity < 0.35 then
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

local function buildCandidates(self, ctx, world, now)
 local def = ctx.definition or {}
 local players = math.max(1, world.heroCount or ctx.participants or 1)
 local baseReinforce = (def.reinforce or (ctx.runConfig and ctx.runConfig.reinforce) or 4)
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
  count = baseReinforce + math.floor(players * 0.5),
  pool = def.pool,
  formation = "flank",
  motifs = { pressure = 0.85, cooperation = 0.80, triumph = 0.45 },
 }
 candidates[#candidates + 1] = {
  id = "REINFORCE_PRESSURE",
  kind = "reinforce",
  count = baseReinforce + players,
  pool = def.pool,
  formation = "ring",
  motifs = { pressure = 1.0, triumph = 0.60 },
 }
 candidates[#candidates + 1] = {
  id = "REINFORCE_SKIRMISH",
  kind = "reinforce",
  count = math.max(2, math.floor(baseReinforce * 0.65)),
  pool = def.pool,
  formation = "split",
  motifs = { crisis = 0.45, cooperation = 0.90, respite = 0.25 },
 }

 if def.captain and not (world.encounter and world.encounter.captainSpawned) then
  candidates[#candidates + 1] = {
   id = "SPAWN_CAPTAIN",
   kind = "captain",
   count = 1,
   captainKind = def.captain,
   motifs = { pressure = 0.95, cooperation = 0.95, triumph = 0.85 },
  }
 end

 -- Semantic cooperation hint candidate (Alien: Isolation bounded target hint)
 local taggedHero = nil
 for _, h in ipairs(world.heroes or {}) do
  if h.alive and h.semantics and (h.semantics.voidDebt or h.semantics.highBounty or (h.nearestAllyDistance or 0) > 1400) then
   taggedHero = h
   break
  end
 end
 if taggedHero then
  candidates[#candidates + 1] = {
   id = "COOPERATION_TARGET_HINT",
   kind = "hint",
   count = 0,
   targetHero = taggedHero,
   motifs = { cooperation = 1.0, pressure = 0.55 },
  }
 end

 return candidates
end

local function filterCandidates(self, candidates, ctx, world, now)
 local legal, rejected = {}, {}
 local enc = world.encounter or {}
 local cap = (ctx.definition and ctx.definition.cap) or (ctx.runConfig and ctx.runConfig.cap) or 64
 local curLoad = (world.enemyCount or 0) + (world.pendingCount or 0) + self:getReservedCount(now)
 local tel = world.telemetry or { intensity = 0, upcomingThreat = 0, teamReserve = 1 }
 local waveCd = (self.pacingState == AIDirector.STATES.CREST) and self.cfg.minWaveCd or self.cfg.baseWaveCd

 for _, c in ipairs(candidates) do
  local why = nil
  if c.kind == "reinforce" then
   if self.pacingState == AIDirector.STATES.EVAC or self.pacingState == AIDirector.STATES.DONE then
    why = "evac_or_done"
   elseif self.pacingState == AIDirector.STATES.SPACE then
    why = "breathing_space_window"
   elseif now - self.lastWaveAt < waveCd then
    why = "wave_cooldown"
   elseif curLoad + c.count > cap then
    why = "cap_exceeded"
   elseif tel.intensity >= 0.88 and tel.teamReserve <= 0.28 then
    why = "fairness_crisis_guard"
   elseif (world.hazards and #world.hazards or 0) >= 12 and c.id == "REINFORCE_PRESSURE" then
    why = "escape_route_hazard_guard"
   end
  elseif c.kind == "captain" then
   local minTime = (ctx.definition and ctx.definition.captainAt) or ctx.captainAt or 14
   if (enc.elapsed or 0) < minTime then
    why = "captain_too_early"
   elseif curLoad + 1 > cap then
    why = "cap_exceeded"
   elseif self.pacingState == AIDirector.STATES.EVAC or self.pacingState == AIDirector.STATES.SPACE then
    why = "invalid_pacing_state"
   end
  elseif c.kind == "hint" then
   if (world.enemyCount or 0) <= 0 then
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
 local tel = world.telemetry or { intensity = 0, upcomingThreat = 0, teamReserve = 1 }
 local fitToMotif = (c.motifs and c.motifs[self.motif]) or 0.35
 local novelty = 0.25
 for i = math.max(1, #self.recentCandidates - 2), #self.recentCandidates do
  if self.recentCandidates[i] == c.id then
   novelty = novelty - 0.14
  end
 end
 local buildOpp = (c.kind == "reinforce" and tel.teamReserve >= 0.65) and 0.25 or 0.05
 local teamCoop = (c.kind == "hint" or c.id == "REINFORCE_FLANK" or c.id == "SPAWN_CAPTAIN") and 0.20 or 0.0
 local excessPressure = 0
 if c.kind == "reinforce" then
  excessPressure = math.max(0, (tel.intensity - 0.55) * 0.9 + (tel.upcomingThreat - 0.70) * 0.7)
 end
 local repetition = (self.recentCandidates[#self.recentCandidates] == c.id and c.id ~= "WAIT") and 0.22 or 0
 local targetOverload = (tel.crisisHeroId ~= nil and c.id == "REINFORCE_PRESSURE") and 0.35 or 0
 local runtimeCost = (c.count or 0) * 0.012
 local score = fitToMotif + novelty + buildOpp + teamCoop - excessPressure - repetition - targetOverload - runtimeCost
 return math.max(0.05, score)
end

-- =========================================================================
-- DirectorAPI Lifecycle Hooks
-- =========================================================================

function AIDirector:onEncounterStart(ctx, world)
 local now = (world and world.time) or 0
 self:reset()
 self.encounterStartedAt = now
 self.stateEnteredAt = now
 self.lastDecisionAt = now
 self.lastWaveAt = now
 self._lastObserver = ctx.manager and ctx.manager.world and ctx.manager.world.observer or nil

 local def = ctx.definition
 if not def then return end
 -- Disable blind fixed-interval reinforcement loop; AIDirector schedules waves dynamically.
 if def.kind ~= "boss" then
  ctx.manager:setReinforcementPolicy({ enabled = false })
  local cfg = ctx.runConfig or {}
  local players = math.max(1, (world and world.heroCount) or ctx.participants or 1)
  local startCount = (def.startCount or cfg.start or 10) + players
  local cap = def.cap or cfg.cap or 64
  local res = self:reserveSpawn("opening", startCount, cap, 0, now, 0.04)
  if res then
   ctx.manager:queueGroup({
    groupId = "director_open_0",
    waveIndex = 0,
    count = res.count,
    pool = def.pool,
    category = "ordinary",
    telegraphed = true,
   })
   self:commitReservation(res.id)
   ctx.manager.director:recordDecision("director_open_wave", { count = res.count, state = self.pacingState }, "encounter_open")
  end
 end
end

function AIDirector:onTick(ctx, world, dt)
 if not world or not world.encounter or not world.encounter.active then return end
 local now = world.time or 0
 self:_pruneReservations(now, world)

 -- Prune expired semantic hints
 for tag, hint in pairs(self.targetHints) do
  if hint.expiresAt <= now then self.targetHints[tag] = nil end
 end

 if now - self.lastDecisionAt < self.cfg.decisionCadence then return end
 self.lastDecisionAt = now

 self:_updatePacing(now, world)
 self:_selectMotif(now, world)

 if self.pacingState == AIDirector.STATES.EVAC then
  if not self.selectedSafeRoom then
   self.selectedSafeRoom = self:selectSafeRoom(world)
   ctx.manager.director:recordDecision("select_safe_room", { room = self.selectedSafeRoom }, "evacuation_weighted_random")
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

 local cap = (ctx.definition and ctx.definition.cap) or (ctx.runConfig and ctx.runConfig.cap) or 64
 local curLoad = (world.enemyCount or 0) + (world.pendingCount or 0)
 local execNote = "wait"

 if chosen.kind == "reinforce" then
  local res, err = self:reserveSpawn(chosen.id, chosen.count, cap, curLoad, now, 0.045)
  if res then
   -- Pre-spawn revalidation
   if curLoad + res.count <= cap then
    local waveNum = (ctx.state and ctx.state.wave or 0) + 1
    ctx.manager:queueGroup({
     groupId = "dir_" .. chosen.id .. "_" .. tostring(waveNum),
     waveIndex = waveNum,
     count = res.count,
     pool = chosen.pool,
     category = "ordinary",
     telegraphed = true,
     formation = chosen.formation,
    })
    self:commitReservation(res.id)
    self.lastWaveAt = now
    execNote = "spawned_" .. tostring(res.count)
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
   ctx.manager:scheduleCaptain(chosen.captainKind, 0.5)
   self:commitReservation(res.id)
   execNote = "captain_scheduled:" .. tostring(chosen.captainKind)
  end
 elseif chosen.kind == "hint" and chosen.targetHero then
  self.targetHints.cooperation = {
   heroEntity = chosen.targetHero.entity,
   playerId = chosen.targetHero.playerId,
   reason = "semantic_cooperation",
   expiresAt = now + self.cfg.hintTTL,
  }
  execNote = "hint_hero_" .. tostring(chosen.targetHero.playerId)
 end

 local rec = {
  t = now,
  state = self.pacingState,
  motif = self.motif,
  chosen = chosen.id,
  score = chosenEntry and chosenEntry.score or 0,
  result = execNote,
  rejectedCount = #rejected,
  rejected = rejected,
  intensity = world.telemetry and world.telemetry.intensity or 0,
  threat = world.telemetry and world.telemetry.upcomingThreat or 0,
  reserve = world.telemetry and world.telemetry.teamReserve or 1,
 }
 self:_pushLog(rec)
 if chosen.id ~= "WAIT" then
  ctx.manager.director:recordDecision("director_pipeline", rec, chosen.id)
  Trace.log("director", 2, "DECIDE", chosen.id, "state=" .. self.pacingState, "motif=" .. self.motif, "res=" .. execNote, string.format("I=%.2f T=%.2f R=%.2f", rec.intensity, rec.threat, rec.reserve))
 end
end

function AIDirector:onEvent(ctx, event, world)
 if not event or not world then return end
 local now = world.time or 0
 if event.kind == "hero_down" and self.pacingState == AIDirector.STATES.CREST then
  transitionState(self, AIDirector.STATES.DRAIN, now, "hero_down_pressure_release")
 end
end

function AIDirector:onEncounterEnd(ctx, reason, world)
 local now = world and world.time or 0
 transitionState(self, AIDirector.STATES.DONE, now, reason or "ended")
 self.reservations = {}
 self.targetHints = {}
end

-- Bounded semantic target hint (only applied to matching flanker/thief roles, never global wallhack).
function AIDirector:selectTarget(unit, candidates, ctx, world)
 local hint = self.targetHints.cooperation
 if not hint or not hint.heroEntity then return nil end
 local role = unit and (unit.wcRole or unit.wcCategory or unit.wc) or ""
 if role == "troll_thief" or role == "thief" or role == "captain" or role == "flanker" then
  for _, c in ipairs(candidates or {}) do
   if c == hint.heroEntity then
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
 doorIds = doorIds or { "left", "right", "bottom" }
 local exposure = (world and world.telemetry and world.telemetry.doorExposure) or {}
 local weighted = {}
 for _, id in ipairs(doorIds) do
  local exp = math.max(0, tonumber(exposure[id]) or 0)
  local w = math.max(self.cfg.doorMinWeight, 1.0 / (1.0 + self.cfg.doorCampPenalty * exp))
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
