-- Player Behavior Profiling (PlayerProfiler) for Winter Coop Mirror Copies.
-- Implements 02_PLAYER_DOUBLES.md: opportunity-denominator behavioral recording,
-- smoothed categorical frequency model p(a|c) with hierarchical backoff,
-- PvE / Boss / PvP Duel / Act III bucket separation, 4 synthetic test profiles,
-- and Total Variation Distance (TVD) / behavioral comparison metrics.
local Trace = require("winter.trace")

local Profiler = {}
Profiler.__index = Profiler

local function isFiniteNum(v)
 return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function finiteOr(v, fallback)
 if isFiniteNum(v) then return v end
 return fallback
end

Profiler.ACTIONS = {
 "engage_melee",
 "kite_range",
 "cast_damage",
 "cast_control",
 "cast_defensive",
 "peel_ally",
 "retreat_low_hp",
 "hold_attack",
}

Profiler.BUCKETS = {
 pve_normal = 0.65,
 pve_boss = 0.85,
 pvp_duel = 1.60, -- R6 Act II Duel Tournament carries highest PvP signal weight
 act3 = 1.15,
}

Profiler.DEFAULT_PRIOR = {
 engage_melee = 0.16,
 kite_range = 0.14,
 cast_damage = 0.22,
 cast_control = 0.14,
 cast_defensive = 0.10,
 peel_ally = 0.08,
 retreat_low_hp = 0.08,
 hold_attack = 0.08,
}

-- 4 Synthetic Test Profiles on the SAME hero to prove behavioral individuality (02_PLAYER_DOUBLES.md).
Profiler.SYNTHETIC_PROFILES = {
 aggressive_brawler = {
  id = "aggressive_brawler",
  label = "Агрессивный боец (Aggressive Brawler)",
  preferredRange = 210,
  retreatHpPct = 18,
  reactionDelay = 0.16,
  targetBias = "nearest",
  weights = {
   engage_melee = 0.36, kite_range = 0.04, cast_damage = 0.26, cast_control = 0.15,
   cast_defensive = 0.05, peel_ally = 0.03, retreat_low_hp = 0.03, hold_attack = 0.08,
  },
 },
 cautious_kiter = {
  id = "cautious_kiter",
  label = "Осторожный кайтер (Cautious Kiter)",
  preferredRange = 640,
  retreatHpPct = 52,
  reactionDelay = 0.26,
  targetBias = "nearest",
  weights = {
   engage_melee = 0.03, kite_range = 0.34, cast_damage = 0.17, cast_control = 0.10,
   cast_defensive = 0.14, peel_ally = 0.04, retreat_low_hp = 0.14, hold_attack = 0.04,
  },
 },
 team_peeler = {
  id = "team_peeler",
  label = "Защитник команды (Team Peeler)",
  preferredRange = 410,
  retreatHpPct = 35,
  reactionDelay = 0.20,
  targetBias = "peel_ally",
  weights = {
   engage_melee = 0.09, kite_range = 0.10, cast_damage = 0.10, cast_control = 0.24,
   cast_defensive = 0.16, peel_ally = 0.24, retreat_low_hp = 0.04, hold_attack = 0.03,
  },
 },
 ability_combo_burst = {
  id = "ability_combo_burst",
  label = "Прокастер-комбо (Ability Combo Burst)",
  preferredRange = 510,
  retreatHpPct = 32,
  reactionDelay = 0.15,
  targetBias = "lowest_hp",
  weights = {
   engage_melee = 0.06, kite_range = 0.11, cast_damage = 0.38, cast_control = 0.25,
   cast_defensive = 0.07, peel_ally = 0.05, retreat_low_hp = 0.05, hold_attack = 0.03,
  },
 },
}

function Profiler.new(opts)
 opts = opts or {}
 local alpha = (isFiniteNum(opts.alpha) and opts.alpha > 0) and opts.alpha or 6.0
 local minGap = (isFiniteNum(opts.minActionGap) and opts.minActionGap >= 0) and opts.minActionGap or 0.25
 return setmetatable({
  alpha = alpha, -- Dirichlet smoothing strength
  minActionGap = minGap, -- click-spam filter
  profiles = {}, -- [playerId] = profile table
 }, Profiler)
end

function Profiler:reset(playerId)
 if playerId ~= nil then
  self.profiles[playerId] = nil
 else
  self.profiles = {}
 end
end

function Profiler:ensureProfile(playerId, heroName)
 if playerId == nil then return nil end
 local p = self.profiles[playerId]
 if not p then
  p = {
   playerId = playerId,
   heroName = heroName or "unknown",
   buildRev = 1,
   lastActionAt = -10,
   -- Hierarchical count tables: fine[buildCtx][action], coarse[coarseCtx][action]
   fineCounts = {},
   fineTotals = {},
   coarseCounts = {},
   coarseTotals = {},
   opportunities = {}, -- [action] = total opportunities where action was legal
   totalSamples = 0,
   duelSamples = 0,
   rangeSum = 0,
   rangeCount = 0,
   retreatHpSum = 0,
   retreatCount = 0,
   reactionSum = 0,
   reactionCount = 0,
   targetCounts = { nearest = 0, lowest_hp = 0, backline = 0, peel_ally = 0 },
   targetKindCounts = { boss = 0, captain = 0, caster = 0, creep = 0 },
   syntheticId = nil,
  }
  self.profiles[playerId] = p
 elseif heroName and p.heroName == "unknown" then
  p.heroName = heroName
 end
 return p
end

function Profiler:bumpBuildRevision(playerId)
 local p = self:ensureProfile(playerId)
 if not p then return nil end
 p.buildRev = p.buildRev + 1
 return p.buildRev
end

-- Record a player behavioral observation with opportunity denominators and spam/autocast filtering.
function Profiler:recordOpportunity(playerId, opts)
 opts = opts or {}
 if playerId == nil or opts.isAutocast or opts.isForcedMotion then return false end
 local p = self:ensureProfile(playerId, opts.heroName)
 if not p then return false end
 if opts.time ~= nil and isFiniteNum(opts.time) then
  local now = opts.time
  local lastAt = finiteOr(p.lastActionAt, -10)
  if now >= lastAt and (now - lastAt) < self.minActionGap then return false end
  p.lastActionAt = now
 end

 local bucket = opts.bucket or "pve_normal"
 local w = Profiler.BUCKETS[bucket] or 1.0
 if not isFiniteNum(w) or w <= 0 then w = 1.0 end
 local coarseCtx = opts.coarseCtx or "neutral"
 local fineCtx = tostring(p.buildRev) .. ":" .. coarseCtx .. ":" .. tostring(opts.fineTag or "std")
 local chosen = (type(opts.chosenAction) == "string" and opts.chosenAction ~= "") and opts.chosenAction or "hold_attack"
 if type(opts.castName) == "string" and opts.castName ~= "" then
  p.castCounts = p.castCounts or {}
  local counts = p.castCounts[chosen] or {}
  counts[opts.castName] = finiteOr(counts[opts.castName], 0) + w
  p.castCounts[chosen] = counts
 end

 p.fineCounts[fineCtx] = p.fineCounts[fineCtx] or {}
 p.fineCounts[fineCtx][chosen] = finiteOr(p.fineCounts[fineCtx][chosen], 0) + w
 p.fineTotals[fineCtx] = finiteOr(p.fineTotals[fineCtx], 0) + w

 p.coarseCounts[coarseCtx] = p.coarseCounts[coarseCtx] or {}
 p.coarseCounts[coarseCtx][chosen] = finiteOr(p.coarseCounts[coarseCtx][chosen], 0) + w
 p.coarseTotals[coarseCtx] = finiteOr(p.coarseTotals[coarseCtx], 0) + w

 for _, a in ipairs(opts.legalActions or Profiler.ACTIONS) do
  p.opportunities[a] = (p.opportunities[a] or 0) + 1
 end

 p.totalSamples = p.totalSamples + 1
 if bucket == "pvp_duel" then p.duelSamples = p.duelSamples + 1 end
 if isFiniteNum(opts.range) and opts.range >= 0 then
  p.rangeSum = p.rangeSum + opts.range
  p.rangeCount = p.rangeCount + 1
 end
 if chosen == "retreat_low_hp" and isFiniteNum(opts.hpPct) then
  p.retreatHpSum = p.retreatHpSum + opts.hpPct
  p.retreatCount = p.retreatCount + 1
 end
 if isFiniteNum(opts.reactionDelay) then
  p.reactionSum = p.reactionSum + math.max(0.08, math.min(0.8, opts.reactionDelay))
  p.reactionCount = p.reactionCount + 1
 end
 if opts.targetKind ~= nil then
  if p.targetCounts[opts.targetKind] ~= nil then
   p.targetCounts[opts.targetKind] = p.targetCounts[opts.targetKind] + 1
  end
  p.targetKindCounts = p.targetKindCounts or { boss = 0, captain = 0, caster = 0, creep = 0 }
  if p.targetKindCounts[opts.targetKind] ~= nil then
   p.targetKindCounts[opts.targetKind] = p.targetKindCounts[opts.targetKind] + 1
  end
 end
 return true
end

-- Load one of the 4 synthetic test profiles onto a playerId (for A/B Mirror Copy tests on the same hero).
function Profiler:loadSyntheticProfile(playerId, syntheticId, heroName)
 if playerId == nil then return nil end
 local spec = Profiler.SYNTHETIC_PROFILES[syntheticId]
 if not spec then return nil end
 self.profiles[playerId] = nil
 local p = self:ensureProfile(playerId, heroName or "npc_dota_hero_sven")
 if not p then return nil end
 p.syntheticId = spec.id
 local totalWeight = 40
 for _, ctxName in ipairs({ "neutral", "low_hp", "clustered", "duel" }) do
  local fineCtx = tostring(p.buildRev) .. ":" .. ctxName .. ":std"
  p.fineCounts[fineCtx] = {}
  p.coarseCounts[ctxName] = {}
  p.fineTotals[fineCtx] = totalWeight
  p.coarseTotals[ctxName] = totalWeight
  for action, prob in pairs(spec.weights) do
   p.fineCounts[fineCtx][action] = prob * totalWeight
   p.coarseCounts[ctxName][action] = prob * totalWeight
   p.opportunities[action] = (p.opportunities[action] or 0) + totalWeight
  end
 end
 p.totalSamples = totalWeight * 4
 p.duelSamples = totalWeight
 p.rangeSum = spec.preferredRange * 20
 p.rangeCount = 20
 p.retreatHpSum = spec.retreatHpPct * 10
 p.retreatCount = 10
 p.reactionSum = spec.reactionDelay * 20
 p.reactionCount = 20
 p.targetCounts[spec.targetBias] = 25
 Trace.log("mirror", 1, "LOAD_SYNTHETIC", "player=" .. tostring(playerId), "profile=" .. spec.id)
 return p
end

-- Smoothed categorical frequency model with hierarchical backoff:
-- p(a|c) = (count(c,a) + alpha * p_backoff(a|c)) / (N(c) + alpha)
function Profiler:getActionDistribution(playerId, coarseCtx, fineTag)
 local p = (playerId ~= nil) and self.profiles[playerId] or nil
 coarseCtx = coarseCtx or "neutral"
 local alpha = (isFiniteNum(self.alpha) and self.alpha > 0) and self.alpha or 6.0
 local dist = {}
 local total = 0
 local uniform = 1 / #Profiler.ACTIONS

 for _, a in ipairs(Profiler.ACTIONS) do
  local prior = finiteOr(Profiler.DEFAULT_PRIOR[a], uniform)
  if not p then
   dist[a] = prior
  else
   local cN = math.max(0, finiteOr(p.coarseTotals[coarseCtx], 0))
   local cCnt = math.max(0, finiteOr(p.coarseCounts[coarseCtx] and p.coarseCounts[coarseCtx][a], 0))
   local pCoarse = (cCnt + alpha * prior) / (cN + alpha)

   local fineCtx = tostring(p.buildRev) .. ":" .. coarseCtx .. ":" .. tostring(fineTag or "std")
   local fN = math.max(0, finiteOr(p.fineTotals[fineCtx], 0))
   local fCnt = math.max(0, finiteOr(p.fineCounts[fineCtx] and p.fineCounts[fineCtx][a], 0))
   local pFine = (fCnt + alpha * pCoarse) / (fN + alpha)
   dist[a] = isFiniteNum(pFine) and pFine or prior
  end
  total = total + dist[a]
 end

 if isFiniteNum(total) and total > 0 then
  for a, v in pairs(dist) do dist[a] = v / total end
 else
  for _, a in ipairs(Profiler.ACTIONS) do dist[a] = uniform end
 end
 return dist
end

local TARGET_BIAS_ORDER = { "nearest", "lowest_hp", "backline", "peel_ally" }

function Profiler:getSummary(playerId)
 if playerId == nil then return nil end
 local p = self.profiles[playerId]
 if not p then return nil end
 local bestTarget, bestCnt = "nearest", -1
 local seen = {}
 for _, k in ipairs(TARGET_BIAS_ORDER) do
  if p.targetCounts[k] ~= nil then
   seen[k] = true
   local safeV = finiteOr(p.targetCounts[k], 0)
   if safeV > bestCnt then bestCnt = safeV bestTarget = k end
  end
 end
 local extraKeys = {}
 for k in pairs(p.targetCounts) do
  if not seen[k] then extraKeys[#extraKeys + 1] = tostring(k) end
 end
 table.sort(extraKeys)
 for _, k in ipairs(extraKeys) do
  local safeV = finiteOr(p.targetCounts[k], 0)
  if safeV > bestCnt then bestCnt = safeV bestTarget = k end
 end
 local prefRange = (p.rangeCount > 0 and isFiniteNum(p.rangeSum / p.rangeCount)) and (p.rangeSum / p.rangeCount) or 420
 local retHp = (p.retreatCount > 0 and isFiniteNum(p.retreatHpSum / p.retreatCount)) and (p.retreatHpSum / p.retreatCount) or 30
 local react = (p.reactionCount > 0 and isFiniteNum(p.reactionSum / p.reactionCount)) and (p.reactionSum / p.reactionCount) or 0.22
 return {
  playerId = playerId,
  heroName = p.heroName,
  syntheticId = p.syntheticId,
  totalSamples = p.totalSamples,
  duelSamples = p.duelSamples,
  preferredRange = prefRange,
  retreatHpPct = retHp,
  reactionDelay = react,
  targetBias = bestTarget,
  targetKindCounts = p.targetKindCounts,
  castCounts=p.castCounts,
  distribution = self:getActionDistribution(playerId, "neutral", "std"),
 }
end

-- Total Variation Distance TVD = 0.5 * sum(|p1(a) - p2(a)|) + behavioral range delta.
function Profiler.compareDistributions(distA, distB)
 distA = distA or {}
 distB = distB or {}
 local sumAbs = 0
 for _, a in ipairs(Profiler.ACTIONS) do
  sumAbs = sumAbs + math.abs(finiteOr(distA[a], 0) - finiteOr(distB[a], 0))
 end
 return 0.5 * sumAbs
end

function Profiler:compareProfiles(playerIdA, playerIdB, ctx)
 local sumA = self:getSummary(playerIdA)
 local sumB = self:getSummary(playerIdB)
 if not sumA or not sumB then return nil end
 local distA = self:getActionDistribution(playerIdA, ctx or "neutral", "std")
 local distB = self:getActionDistribution(playerIdB, ctx or "neutral", "std")
 return {
  tvd = Profiler.compareDistributions(distA, distB),
  rangeDelta = math.abs(sumA.preferredRange - sumB.preferredRange),
  retreatDelta = math.abs(sumA.retreatHpPct - sumB.retreatHpPct),
  reactionDelta = math.abs(sumA.reactionDelay - sumB.reactionDelay),
 }
end

local function recordMatchActionImpl(target, playerId, actionKind, castName, time, opts)
 if not target or not target.recordOpportunity then return false end
 if type(playerId) ~= "number" or playerId < 0 or playerId ~= playerId or playerId == math.huge or playerId == -math.huge then
  return false
 end
 if math.floor(playerId) ~= playerId then return false end
 if type(actionKind) ~= "string" then return false end
 local validAction = false
 for _, a in ipairs(Profiler.ACTIONS) do
  if a == actionKind then
   validAction = true
   break
  end
 end
 if not validAction then return false end
 opts = (type(opts) == "table") and opts or {}
 local safeCast = (type(castName) == "string" and castName ~= "") and castName or nil
 local safeTime = isFiniteNum(time) and time or nil
 local safeBucket = (type(opts.bucket) == "string" and Profiler.BUCKETS[opts.bucket]) and opts.bucket or "pve_normal"
 local safeCoarse = (type(opts.coarseCtx) == "string" and opts.coarseCtx ~= "") and opts.coarseCtx or "neutral"
 local safeHpPct = isFiniteNum(opts.hpPct) and math.max(0, math.min(100, opts.hpPct)) or nil
 local safeRange = (isFiniteNum(opts.range) and opts.range >= 0) and opts.range or nil
 local safeTargetKind = (type(opts.targetKind) == "string" and opts.targetKind ~= "") and opts.targetKind or nil
 local safeHeroName = (type(opts.heroName) == "string" and opts.heroName ~= "") and opts.heroName or nil
 local safeFineTag = (type(opts.fineTag) == "string" and opts.fineTag ~= "") and opts.fineTag or nil
 local safeLegal = (type(opts.legalActions) == "table") and opts.legalActions or nil
 local ok, res = pcall(target.recordOpportunity, target, playerId, {
  chosenAction = actionKind,
  castName = safeCast,
  time = safeTime,
  bucket = safeBucket,
  coarseCtx = safeCoarse,
  hpPct = safeHpPct,
  range = safeRange,
  targetKind = safeTargetKind,
  heroName = safeHeroName,
  fineTag = safeFineTag,
  legalActions = safeLegal,
 })
 return ok and res == true
end

function Profiler.recordMatchAction(playerId, actionKind, castName, time, opts)
 return recordMatchActionImpl(Profiler.shared, playerId, actionKind, castName, time, opts)
end

Profiler.shared = Profiler.new()
Profiler.shared.recordMatchAction = function(self, playerId, actionKind, castName, time, opts)
 return recordMatchActionImpl(self, playerId, actionKind, castName, time, opts)
end
return Profiler
