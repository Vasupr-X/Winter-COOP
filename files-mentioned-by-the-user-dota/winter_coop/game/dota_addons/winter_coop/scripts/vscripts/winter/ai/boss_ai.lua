-- Tactical Boss AI (Boss Executor Utility AI + Boss Director).
-- Implements 03_BOSS_AI.md: strict 3-layer separation where Author Scripts own
-- mandatory phases & telegraphs, while BossAI selects among eligible non-mandatory
-- patterns using geometry, anti-repetition, inertia, and telegraph overlap guards.
local RNG = require("winter.rng")
local Trace = require("winter.trace")

local BossAI = {}
BossAI.__index = BossAI

BossAI.DEFAULTS = {
 maxSimultaneousMajorTelegraphs = 1,
 repeatPenalty = 0.45,
 recentWindow = 3,
 inertiaBonus = 0.12,
 minGlobalRecovery = 0.75,
}

local function dist2D(a, b)
 if not a or not b then return 0 end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

function BossAI.new(opts)
 opts = opts or {}
 local cfg = {}
 for k, v in pairs(BossAI.DEFAULTS) do cfg[k] = v end
 for k, v in pairs(opts.cfg or {}) do cfg[k] = v end
 return setmetatable({
  cfg = cfg,
  rng = opts.rng or RNG.stream("boss"),
  history = {}, -- [bossId] = { pat1, pat2, ... }
  lastCastAt = {}, -- [bossId] = time
  decisions = {},
 }, BossAI)
end

function BossAI:reset()
 self.history = {}
 self.lastCastAt = {}
 self.decisions = {}
end

local function countActiveMajorTelegraphs(world)
 local n = 0
 for _, hz in ipairs((world and world.hazards) or {}) do
  if hz.telegraph and (hz.severity or 1) >= 2 then n = n + 1 end
 end
 return n
end

local function computeHeroSpread(world, bossPos)
 local alive, sumDist, clustered = 0, 0, 0
 local heroes = (world and world.heroes) or {}
 for _, h in ipairs(heroes) do
  if h.alive then
   alive = alive + 1
   sumDist = sumDist + dist2D(bossPos, h.pos)
   if (h.nearestAllyDistance or 9999) < 420 then clustered = clustered + 1 end
  end
 end
 return {
  alive = alive,
  avgDist = alive > 0 and (sumDist / alive) or 600,
  clusterRatio = alive > 0 and (clustered / alive) or 0,
 }
end

-- Choose among legal non-mandatory patterns. NEVER overrides active telegraphs or mandatory phases.
function BossAI:selectAttack(bossState, eligiblePatterns, ctx, world)
 if not bossState or not eligiblePatterns or #eligiblePatterns == 0 then return nil, nil end
 if bossState.activeAttack then return nil, nil end -- strict telegraph commitment guard
 local now = (world and world.time) or 0
 local bossId = bossState.id or "boss"
 if now - (self.lastCastAt[bossId] or -100) < self.cfg.minGlobalRecovery then
  return nil, nil
 end

 local activeMajor = countActiveMajorTelegraphs(world)
 local bossPos = { x = 0, y = 0, z = 0 }
 if bossState.entity then
  if bossState.entity.GetAbsOrigin then
   local p = bossState.entity:GetAbsOrigin()
   bossPos = { x = p.x, y = p.y, z = p.z }
  elseif bossState.entity.pos then
   bossPos = bossState.entity.pos
  end
 end
 local spread = computeHeroSpread(world, bossPos)
 local hist = self.history[bossId] or {}

 local scored = {}
 for _, pat in ipairs(eligiblePatterns) do
  -- Overlap guard: skip heavy major telegraphs if another major telegraph is already up
  local skipMajor = pat.major and activeMajor >= self.cfg.maxSimultaneousMajorTelegraphs and #eligiblePatterns > 1
  if not skipMajor then
   local score = (pat.priority or 1.0)
   -- Geometry fit
   if pat.prefersCluster and spread.clusterRatio >= 0.5 then score = score + 0.45 end
   if pat.prefersRanged and spread.avgDist >= 550 then score = score + 0.35 end
   if pat.prefersMelee and spread.avgDist <= 420 then score = score + 0.40 end
   -- Anti-repetition
   local recentHits = 0
   for i = math.max(1, #hist - self.cfg.recentWindow + 1), #hist do
    if hist[i] == pat.id then recentHits = recentHits + 1 end
   end
   score = score - recentHits * self.cfg.repeatPenalty
   -- Slight inertia for phase-tagged signature patterns
   if pat.phaseTag and pat.phaseTag == bossState.phase then
    score = score + self.cfg.inertiaBonus
   end
   scored[#scored + 1] = { pat = pat, score = math.max(0.08, score) }
  end
 end

 if #scored == 0 then
  scored[1] = { pat = eligiblePatterns[1], score = 1.0 }
 end
 local pick = self.rng:weightedPick(scored, function(item) return item.score end)
 local chosen = pick and pick.pat or eligiblePatterns[1]

 hist[#hist + 1] = chosen.id
 if #hist > 6 then table.remove(hist, 1) end
 self.history[bossId] = hist
 self.lastCastAt[bossId] = now

 local rec = {
  t = now,
  bossId = bossId,
  phase = bossState.phase,
  chosen = chosen.id,
  score = pick and pick.score or 0,
  avgDist = math.floor(spread.avgDist),
  clusterRatio = spread.clusterRatio,
 }
 self.decisions[#self.decisions + 1] = rec
 if #self.decisions > 40 then table.remove(self.decisions, 1) end
 Trace.log("boss", 2, "ATTACK", bossId, chosen.id, "phase=" .. tostring(bossState.phase), string.format("score=%.2f", rec.score))

 -- Choose tactical target hint (e.g. clustered or closest alive hero)
 local hint = nil
 if world and world.heroes and #world.heroes > 0 then
  local bestH, bestMetric = nil, -1e9
  for _, h in ipairs(world.heroes) do
   if h.alive then
    local d = dist2D(bossPos, h.pos)
    local metric = chosen.prefersRanged and d or (-d)
    if chosen.prefersCluster and (h.nearestAllyDistance or 9999) < 420 then metric = metric + 350 end
    if metric > bestMetric then bestMetric = metric bestH = h end
   end
  end
  if bestH then hint = { target = bestH.entity, pos = bestH.pos, playerId = bestH.playerId } end
 end
 return chosen.id, hint
end

-- Never overrides mandatory author-script HP/time phases; returns nil by default.
function BossAI:selectPhase(bossState, ctx, world)
 return nil
end

function BossAI:getDiagnostics()
 return {
  recent = self.decisions,
  history = self.history,
 }
end

return BossAI
