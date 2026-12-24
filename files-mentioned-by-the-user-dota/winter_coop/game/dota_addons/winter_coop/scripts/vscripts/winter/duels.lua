-- R6 §1.3 & §17.3 Mandatory Act II 3-Round Duel Tournament.
-- Schedules 2 simultaneous duels per round covering all 6 player pairs (P1vP2/P3vP4, P1vP3/P2vP4, P1vP4/P2vP3),
-- does not consume Hearts, and feeds high-weight PvP decisions into PlayerProfiler.
local Profiler = require("winter.ai.player_profiler")
local Trace = require("winter.trace")

local Duels = {}

Duels.CFG = {
 roundDuration = 45, -- max seconds per duel round [П]
 prepDelay = 3.0,
 arenaA = { x = -1400, y = 0, z = 0 },
 arenaB = { x = 1400, y = 0, z = 0 },
 spawnOffset = 520,
}

Duels.state = {
 active = false,
 round = 0,
 rounds = {}, -- { { {a,b}, {c,d} }, ... }
 scores = {}, -- [playerId] = wins
 startedAt = 0,
 roundEndsAt = 0,
 activePairs = {},
}

-- Generate exact 3-round round-robin schedule for up to 4 players.
function Duels.generateSchedule(playerIds)
 local ids = {}
 for _, id in ipairs(playerIds or {}) do ids[#ids + 1] = id end
 table.sort(ids)
 if #ids >= 4 then
  return {
   { { ids[1], ids[2] }, { ids[3], ids[4] } },
   { { ids[1], ids[3] }, { ids[2], ids[4] } },
   { { ids[1], ids[4] }, { ids[2], ids[3] } },
  }
 elseif #ids == 3 then
  return {
   { { ids[1], ids[2] } },
   { { ids[1], ids[3] } },
   { { ids[2], ids[3] } },
  }
 elseif #ids == 2 then
  return {
   { { ids[1], ids[2] } },
   { { ids[2], ids[1] } },
   { { ids[1], ids[2] } },
  }
 elseif #ids == 1 then
  -- Solo playtest fallback: 3 sparring rounds against mirror bot tag
  return {
   { { ids[1], "sparring_bot" } },
   { { ids[1], "sparring_bot" } },
   { { ids[1], "sparring_bot" } },
  }
 end
 return {}
end

-- Change only the entity team, never the player slot or lobby assignment.
local function restoreSides()
 for h,side in pairs(Duels.state.originalSides or {}) do
  if not h:IsNull() then h:SetTeam(side) end
 end
 Duels.state.originalSides = {}
end

function Duels.start(team, now, center)
 restoreSides()
 now = now or (GameRules and GameRules:GetGameTime() or 0)
 local ids = {}
 for id, h in pairs(team or {}) do
  if h and (not h.IsNull or not h:IsNull()) then ids[#ids + 1] = id end
 end
 local schedule = Duels.generateSchedule(ids)
 Duels.state = {
  active = #schedule > 0,
  round = 1,
  rounds = schedule,
  scores = {},
  startedAt = now,
  roundEndsAt = now + Duels.CFG.roundDuration,
  activePairs = {},
  center = center or { x = 0, y = 0, z = 0 },
 }
 for _, id in ipairs(ids) do Duels.state.scores[id] = 0 end
 if Duels.state.active then
  Duels._setupRound(team, 1, now)
 end
 Trace.log("mirror", 1, "DUELS_START", "players=" .. #ids, "rounds=" .. #schedule)
 return Duels.state
end

local function refreshHeroForDuel(h, pos)
 if not h or (h.IsNull and h:IsNull()) then return end
 if h.IsAlive and not h:IsAlive() and h.RespawnHero then
  h:RespawnHero(false, false)
 end
 if h.SetHealth and h.GetMaxHealth then h:SetHealth(h:GetMaxHealth()) end
 if h.SetMana and h.GetMaxMana then h:SetMana(h:GetMaxMana()) end
 if FindClearSpaceForUnit and Vector then
  FindClearSpaceForUnit(h, Vector(pos.x, pos.y, pos.z or 0), true)
 end
end

function Duels._setupRound(team, roundIdx, now)
 restoreSides()
 local pairsList = Duels.state.rounds[roundIdx]
 if not pairsList then
  Duels.state.active = false
  return false
 end
 Duels.state.round = roundIdx
 Duels.state.roundEndsAt = (now or 0) + Duels.CFG.roundDuration
 Duels.state.activePairs = {}
 local c = Duels.state.center or { x = 0, y = 0, z = 0 }
 local arenas = {
  { x = c.x + Duels.CFG.arenaA.x, y = c.y + Duels.CFG.arenaA.y, z = c.z or 0 },
  { x = c.x + Duels.CFG.arenaB.x, y = c.y + Duels.CFG.arenaB.y, z = c.z or 0 },
 }
 for i, pair in ipairs(pairsList) do
  local ar = arenas[((i - 1) % #arenas) + 1]
  local pA, pB = pair[1], pair[2]
  local hA = team and team[pA]
  local hB = team and team[pB]
  refreshHeroForDuel(hA, { x = ar.x - Duels.CFG.spawnOffset, y = ar.y, z = ar.z })
  refreshHeroForDuel(hB, { x = ar.x + Duels.CFG.spawnOffset, y = ar.y, z = ar.z })
  if hA and hB and not hA:IsNull() and not hB:IsNull() and hA:GetTeamNumber()==hB:GetTeamNumber() then
   local side = hB:GetTeamNumber()
   Duels.state.originalSides[hB] = side
   hB:SetTeam(side==DOTA_TEAM_GOODGUYS and DOTA_TEAM_BADGUYS or DOTA_TEAM_GOODGUYS)
  end
  Duels.state.activePairs[#Duels.state.activePairs + 1] = {
   a = pA, b = pB, heroA = hA, heroB = hB, winner = nil, finished = false,
  }
 end
 Trace.log("mirror", 1, "DUEL_ROUND", "round=" .. roundIdx, "pairs=" .. #pairsList)
 return true
end

function Duels.recordDuelSample(playerId, chosenAction, range, hpPct, now)
 Profiler.shared:recordOpportunity(playerId, {
  bucket = "pvp_duel",
  coarseCtx = (hpPct and hpPct < 35) and "low_hp" or "duel",
  chosenAction = chosenAction,
  range = range,
  hpPct = hpPct,
  time = now,
 })
end

function Duels.resolvePair(pairIdx, winnerId)
 local p = Duels.state.activePairs[pairIdx]
 if not p or p.finished then return false end
 p.finished = true
 p.winner = winnerId
 if winnerId ~= nil and Duels.state.scores[winnerId] ~= nil then
  Duels.state.scores[winnerId] = Duels.state.scores[winnerId] + 1
 end
 return true
end

function Duels.tick(team, now)
 if not Duels.state.active then return false end
 now = now or (GameRules and GameRules:GetGameTime() or 0)
 local allDone = true
 for i, pair in ipairs(Duels.state.activePairs) do
  if not pair.finished then
   local hA = team and team[pair.a]
   local hB = team and team[pair.b]
   if pair.b ~= "sparring_bot" and (pair.heroA ~= hA or pair.heroB ~= hB) then
    Duels.stop()
    return false
   end
   local aliveA = hA and (not hA.IsNull or not hA:IsNull()) and (not hA.IsAlive or hA:IsAlive())
   local aliveB = hB and (not hB.IsNull or not hB:IsNull()) and (not hB.IsAlive or hB:IsAlive())
   if pair.b == "sparring_bot" then
    if now >= Duels.state.roundEndsAt then Duels.resolvePair(i, pair.a) end
   elseif not aliveA and aliveB then
    Duels.resolvePair(i, pair.b)
   elseif aliveA and not aliveB then
    Duels.resolvePair(i, pair.a)
   elseif now >= Duels.state.roundEndsAt then
    -- Higher HP% wins timeout
    local pctA = hA and hA.GetHealthPercent and hA:GetHealthPercent() or 50
    local pctB = hB and hB.GetHealthPercent and hB:GetHealthPercent() or 50
    Duels.resolvePair(i, pctA >= pctB and pair.a or pair.b)
   end
  end
  if not pair.finished then allDone = false end
 end
 if allDone then
  if Duels.state.round < #Duels.state.rounds then
   Duels._setupRound(team, Duels.state.round + 1, now)
  else
   restoreSides()
   Duels.state.active = false
   Trace.log("mirror", 1, "DUELS_COMPLETE", "rounds=" .. #Duels.state.rounds)
   return true
  end
 end
 return false
end

function Duels.stop()
 restoreSides()
 Duels.state.active = false
 Duels.state.activePairs = {}
end

function Duels.getDiagnostics()
 return {
  active = Duels.state.active,
  round = Duels.state.round,
  totalRounds = #Duels.state.rounds,
  scores = Duels.state.scores,
 }
end

return Duels
