-- Pure-Lua Density & Wave Overlap Configuration (Dec 28 Design Delta §1).
-- STRICTLY ZERO Dota 2 engine API calls and ZERO require() calls so external
-- simulation harnesses (experiment/wc-simulation) can require() this module directly.
-- All numeric values below are [TRIAL_PARAM] ([Э] experimental grid for comparative runs, NOT final balance).

local DensityCfg = {
 -- [TRIAL_PARAM] Global queue cap raised 32 -> 96 to avoid silently dropping large overlapping waves.
 maxPendingSpawns = 96,

 -- [TRIAL_PARAM] Experimental act density profiles (§1 table).
 acts = {
  [1] = {
   act = 1,
   totalPrimaryMin = 200,
   totalPrimaryMax = 300,
   totalPrimaryTarget = 250,
   waveSizeMin = 50,
   waveSizeMax = 70,
   waveSizeTarget = 60,
   liveCap = 80,
   maxPendingSpawns = 96,
  },
  [2] = {
   act = 2,
   totalPrimaryMin = 300,
   totalPrimaryMax = 450,
   totalPrimaryTarget = 375,
   waveSizeMin = 70,
   waveSizeMax = 90,
   waveSizeTarget = 80,
   liveCap = 100,
   maxPendingSpawns = 96,
  },
  [3] = {
   act = 3,
   totalPrimaryMin = 450,
   totalPrimaryMax = 600,
   totalPrimaryTarget = 525,
   waveSizeMin = 90,
   waveSizeMax = 110,
   waveSizeTarget = 100,
   liveCap = 120,
   maxPendingSpawns = 96,
  },
 },

 -- [TRIAL_PARAM] Wave overlap triggers (§1: spawn next wave while previous is still active).
 overlap = {
  enabled = true,
  overlapAliveRatio = 0.65, -- trigger next wave once live <= 65% of previous wave size (or target wave size)
  overlapTimeSec = 10.0,    -- trigger next wave after 10s elapsed since last wave if under liveCap
  minOverlapGapSec = 4.5,   -- hysteresis guard preventing same-tick multi-wave bursts
 },

 -- Summon vs primary accounting rules (§1: never inflate primary budget with infinite summons/splits).
 accounting = {
  summonCountsTowardPrimary = false,
  summonCountsTowardLiveCap = true,
  summonCategories = {
   summon = true,
   split = true,
   minion = true,
  },
  summonRoles = {
   stone_split = true,
   summon = true,
   split = true,
   minion = true,
  },
 },

 -- [TRIAL_PARAM] Experimental [Э] feature flags across encounters.
 flags = {
  overlappingWavesEnabled = true,
  graniteTossMultiplier = 0.5,  -- §2.4 [Э] heavier throw response multiplier for Granite Golem
  meepoBurrowMobility = false,  -- §2.7 [Э] off in main build pending Simulation Lab review
  meepoJuggling = false,        -- §2.7 [Э] off in main build pending Simulation Lab review
  radigullExperiment = false,   -- §2.5 [Э] separate flag until confirmed in VPK/L3
 },

 -- [У] R8 02_PROGRESSION.md §1.2: after each normal encounter, scale normal enemy
 -- max HP and base attack damage by ~10-25% strictly by encounter slot (NOT wallet/stars/deaths/DPS).
 -- [Э] Comparative grid: +10% Act I, +15% Act II, +17% Act III (cumulative).
 -- Does NOT multiply spell damage, radii, CDs, resistances, rewards, or bosses.
 scaling = {
  actStepPct = { [1] = 0.10, [2] = 0.15, [3] = 0.17 },
  minStepPct = 0.10,
  maxStepPct = 0.25,
 },
}

function DensityCfg.getActProfile(act)
 local n = tonumber(act) or 1
 n = math.floor(n)
 if n < 1 then n = 1 elseif n > 3 then n = 3 end
 return DensityCfg.acts[n]
end

function DensityCfg.getMaxPendingSpawns(act)
 local prof = DensityCfg.getActProfile(act)
 return prof.maxPendingSpawns or DensityCfg.maxPendingSpawns or 96
end

-- R8 02_PROGRESSION.md §1.2: cumulative normal-enemy HP & base-attack multiplier by 1-indexed normal slot (1..9).
-- Strictly independent of team gold, stars, deaths, or DPS; spellMult stays 1.0.
function DensityCfg.getNormalEnemyScale(normalSlot)
 local raw = tonumber(normalSlot)
 local slot = (raw and raw == raw) and math.floor(raw) or 1
 if not (slot >= 1) then slot = 1 elseif slot > 9 then slot = 9 end
 local mult = 1.0
 local cfg = DensityCfg.scaling or {}
 local steps = cfg.actStepPct or { [1] = 0.10, [2] = 0.15, [3] = 0.17 }
 local minPct = tonumber(cfg.minStepPct) or 0.10
 local maxPct = tonumber(cfg.maxStepPct) or 0.25
 for prevSlot = 1, slot - 1 do
  local act = math.floor((prevSlot - 1) / 3) + 1
  if act < 1 then act = 1 elseif act > 3 then act = 3 end
  local pct = tonumber(steps[act]) or 0.10
  if pct < minPct then pct = minPct elseif pct > maxPct then pct = maxPct end
  mult = mult * (1.0 + pct)
 end
 return mult, { hpMult = mult, attackMult = mult, spellMult = 1.0, slot = slot }
end

function DensityCfg.isSummonCategory(category, role, tags)
 local acc = DensityCfg.accounting
 if category and acc.summonCategories[category] then return true end
 if role and acc.summonRoles[role] then return true end
 if type(tags) == "table" then
  for i = 1, #tags do
   local t = tags[i]
   if t == "summon" or t == "split" or t == "minion" then return true end
  end
  if tags.summon == true or tags.split == true then return true end
 end
 return false
end

-- Determine whether an overlapping reinforcement wave may trigger right now.
-- state = { now, lastWaveAt, liveCount, pendingCount, lastWaveSize, primarySpawned, liveCap, totalPrimaryMax }
-- Returns: boolean allowed, string reason
function DensityCfg.shouldTriggerOverlap(act, state)
 if not DensityCfg.flags.overlappingWavesEnabled or not DensityCfg.overlap.enabled then
  return false, "overlap_disabled"
 end
 state = state or {}
 local prof = DensityCfg.getActProfile(act)
 local liveCap = tonumber(state.liveCap) or prof.liveCap
 local primaryMax = tonumber(state.totalPrimaryMax) or prof.totalPrimaryMax
 local liveCount = math.max(0, tonumber(state.liveCount) or 0)
 local pendingCount = math.max(0, tonumber(state.pendingCount) or 0)
 local primarySpawned = tonumber(state.primarySpawned)

 if primarySpawned ~= nil and primarySpawned >= primaryMax then
  return false, "primary_budget_exhausted"
 end
 if (liveCount + pendingCount) >= liveCap then
  return false, "live_cap_reached"
 end
 local now = tonumber(state.now) or 0
 local lastWaveAt = tonumber(state.lastWaveAt)
 if lastWaveAt ~= nil then
  local sinceLast = now - lastWaveAt
  if sinceLast < DensityCfg.overlap.minOverlapGapSec then
   return false, "min_overlap_gap"
  end
  local refWave = tonumber(state.lastWaveSize) or 0
  if refWave <= 0 then refWave = prof.waveSizeTarget end
  local thinThreshold = math.floor(refWave * DensityCfg.overlap.overlapAliveRatio)
  if liveCount <= thinThreshold then
   return true, "previous_wave_thinned"
  end
  if sinceLast >= DensityCfg.overlap.overlapTimeSec then
   return true, "overlap_timer"
  end
  return false, "wave_still_full"
 end
 return true, "initial_wave"
end

-- Compute safe allowed count for the next primary wave respecting wave range, liveCap, maxPending, and primary budget.
-- Returns: integer allowed, string|nil reason
function DensityCfg.computeNextWaveSize(act, state, requested)
 state = state or {}
 local prof = DensityCfg.getActProfile(act)
 local liveCap = tonumber(state.liveCap) or prof.liveCap
 local maxPending = tonumber(state.maxPendingSpawns) or DensityCfg.getMaxPendingSpawns(act)
 local primaryMax = tonumber(state.totalPrimaryMax) or prof.totalPrimaryMax
 local liveCount = math.max(0, tonumber(state.liveCount) or 0)
 local pendingCount = math.max(0, tonumber(state.pendingCount) or 0)
 local primarySpawned = math.max(0, tonumber(state.primarySpawned) or 0)

 local want = math.floor(tonumber(requested) or prof.waveSizeTarget)
 if want <= 0 then return 0, "zero_requested" end

 local roomLive = math.max(0, liveCap - (liveCount + pendingCount))
 local roomPending = math.max(0, maxPending - pendingCount)
 local roomBudget = math.max(0, primaryMax - primarySpawned)
 local allowed = math.min(want, roomLive, roomPending, roomBudget)
 if allowed <= 0 then
  if roomBudget <= 0 then return 0, "primary_budget_exhausted" end
  if roomLive <= 0 then return 0, "live_cap_reached" end
  return 0, "pending_queue_full"
 end
 if allowed < want then
  return allowed, "clamped_by_limits"
 end
 return allowed, nil
end

return DensityCfg
