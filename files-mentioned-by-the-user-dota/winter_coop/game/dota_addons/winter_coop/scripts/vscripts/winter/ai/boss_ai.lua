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

local function dist2D(a, b)
 if not a or not b then return 0 end
 local ax, ay = finiteOr(a.x, 0), finiteOr(a.y, 0)
 local bx, by = finiteOr(b.x, 0), finiteOr(b.y, 0)
 local dx = ax - bx
 local dy = ay - by
 local d = math.sqrt(dx * dx + dy * dy)
 return isFiniteNum(d) and d or 0
end

local function hasFinitePos(p)
 return p ~= nil and isFiniteNum(p.x) and isFiniteNum(p.y)
end

local function readEntityPos(ent)
 if ent == nil or not isValidEntity(ent) then return nil end
 if ent.GetAbsOrigin then
  local ok, p = pcall(ent.GetAbsOrigin, ent)
  if ok and hasFinitePos(p) then
   return { x = p.x, y = p.y, z = finiteOr(p.z, 0) }
  end
  return nil
 end
 if hasFinitePos(ent.pos) then
  return { x = ent.pos.x, y = ent.pos.y, z = finiteOr(ent.pos.z, 0) }
 end
 return nil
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
  if type(hz) == "table" and hz.telegraph and finiteOr(tonumber(hz.severity), 1) >= 2 then
   n = n + 1
  end
 end
 return n
end

local function computeHeroSpread(world, bossPos)
 local alive, distCount, sumDist, clustered = 0, 0, 0, 0
 local heroes = (world and world.heroes) or {}
 for _, h in ipairs(heroes) do
  if type(h) == "table" and h.alive and isValidEntity(h.entity) then
   alive = alive + 1
   if hasFinitePos(h.pos) then
    sumDist = sumDist + dist2D(bossPos, h.pos)
    distCount = distCount + 1
   end
   if h.nearestAllyDistance ~= nil and isFiniteNum(h.nearestAllyDistance) and h.nearestAllyDistance < 420 then clustered = clustered + 1 end
  end
 end
 return {
  alive = alive,
  avgDist = distCount > 0 and (sumDist / distCount) or 600,
  clusterRatio = alive > 0 and (clustered / alive) or 0,
 }
end

-- Choose among legal non-mandatory patterns. NEVER overrides active telegraphs or mandatory phases.
function BossAI:selectAttack(bossState, eligiblePatterns, ctx, world)
 if not bossState or type(eligiblePatterns) ~= "table" or #eligiblePatterns == 0 then return nil, nil end
 if bossState.activeAttack then return nil, nil end -- strict telegraph commitment guard
 local now = finiteOr(world and world.time, 0)
 local bossId = bossState.id or "boss"
 local lastAt = finiteOr(self.lastCastAt[bossId], -100)
 local minRec = finiteOr(self.cfg.minGlobalRecovery, 0.75)
 if now >= lastAt and (now - lastAt) < minRec then
  return nil, nil
 end

 local activeMajor = countActiveMajorTelegraphs(world)
 local bossPos = readEntityPos(bossState.entity) or { x = 0, y = 0, z = 0 }
 local spread = computeHeroSpread(world, bossPos)
 local hist = self.history[bossId] or {}
 local maxMajor = finiteOr(self.cfg.maxSimultaneousMajorTelegraphs, 1)
 local recentWin = math.max(0, math.floor(finiteOr(self.cfg.recentWindow, 3)))
 local repPen = finiteOr(self.cfg.repeatPenalty, 0.45)
 local inertia = finiteOr(self.cfg.inertiaBonus, 0.12)

 local firstValid = nil
 local scored = {}
 for _, pat in ipairs(eligiblePatterns) do
  if type(pat) == "table" then
   if not firstValid then firstValid = pat end
   -- Overlap guard: skip heavy major telegraphs if another major telegraph is already up
   local skipMajor = pat.major and activeMajor >= maxMajor and #eligiblePatterns > 1
   if not skipMajor then
    local score = finiteOr(pat.priority, 1.0)
    -- Geometry fit
    if pat.prefersCluster and spread.clusterRatio >= 0.5 then score = score + 0.45 end
    if pat.prefersRanged and spread.avgDist >= 550 then score = score + 0.35 end
    if pat.prefersMelee and spread.avgDist <= 420 then score = score + 0.40 end
    -- Anti-repetition
    local recentHits = 0
    if recentWin > 0 then
     for i = math.max(1, #hist - recentWin + 1), #hist do
      if hist[i] == pat.id then recentHits = recentHits + 1 end
     end
    end
    score = score - recentHits * repPen
    -- Slight inertia for phase-tagged signature patterns
    if pat.phaseTag and pat.phaseTag == bossState.phase then
     score = score + inertia
    end
    if not isFiniteNum(score) then score = 0.08 end
    scored[#scored + 1] = { pat = pat, score = math.max(0.08, score) }
   end
  end
 end

 if not firstValid then return nil, nil end
 if #scored == 0 then
  scored[1] = { pat = firstValid, score = 1.0 }
 end
 local pick = self.rng:weightedPick(scored, function(item) return item.score end)
 local chosen = (pick and pick.pat) or scored[1].pat

 if chosen.id ~= nil then
  hist[#hist + 1] = chosen.id
  if #hist > 6 then table.remove(hist, 1) end
  self.history[bossId] = hist
 end
 self.lastCastAt[bossId] = now

 local rec = {
  t = now,
  bossId = bossId,
  phase = bossState.phase,
  chosen = chosen.id,
  score = finiteOr(pick and pick.score, 0),
  avgDist = math.floor(finiteOr(spread.avgDist, 600)),
  clusterRatio = finiteOr(spread.clusterRatio, 0),
 }
 self.decisions[#self.decisions + 1] = rec
 if #self.decisions > 40 then table.remove(self.decisions, 1) end
 Trace.log("boss", 2, "ATTACK", bossId, chosen.id, "phase=" .. tostring(bossState.phase), string.format("score=%.2f", rec.score))

 -- Choose tactical target hint (e.g. clustered or closest alive hero)
 local hint = nil
 if world and world.heroes and #world.heroes > 0 then
  local bestH, bestMetric = nil, -1e9
  for _, h in ipairs(world.heroes) do
   if type(h) == "table" and h.alive and isValidEntity(h.entity) and hasFinitePos(h.pos) then
    local d = dist2D(bossPos, h.pos)
    local metric = chosen.prefersRanged and d or (-d)
    if chosen.prefersCluster and h.nearestAllyDistance ~= nil and isFiniteNum(h.nearestAllyDistance) and h.nearestAllyDistance < 420 then metric = metric + 350 end
    if isFiniteNum(metric) and metric > bestMetric then bestMetric = metric bestH = h end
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
