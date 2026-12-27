-- R6 §1.3 & §17.3 Mandatory Act II 3-Round Duel Tournament.
-- Schedules 2 simultaneous duels per round covering all 6 player pairs (P1vP2/P3vP4, P1vP3/P2vP4, P1vP4/P2vP3),
-- does not consume Hearts, and feeds high-weight PvP decisions into PlayerProfiler.
local ArenaCfg = require("winter.arena_cfg")
local Profiler = require("winter.ai.player_profiler")
local Trace = require("winter.trace")

local Duels = {}

Duels.CFG = {
 roundDuration = 45, -- max seconds per duel round [П]
 prepDelay = 3.0,
 arenaA = { x = -1350, y = 0, z = 0 }, -- fallback if ArenaCfg.active().combat is unavailable
 arenaB = { x = 1350, y = 0, z = 0 },
 spawnOffset = 500,
 sparringThinkInterval = 0.5,
}

local function resolveArenaLayout()
 local prof = ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
 local combat = prof and prof.combat or nil
 local offsetX = (combat and combat.duelArenaOffsetX) or Duels.CFG.arenaB.x
 local spawnOffset = (combat and combat.duelSpawnOffset) or Duels.CFG.spawnOffset
 local arenaA = (combat and combat.duelArenaOffsetX) and { x = -offsetX, y = 0, z = 0 } or Duels.CFG.arenaA
 local arenaB = (combat and combat.duelArenaOffsetX) and { x = offsetX, y = 0, z = 0 } or Duels.CFG.arenaB
 return arenaA, arenaB, spawnOffset
end

Duels.state = {
 active = false,
 round = 0,
 rounds = {}, -- { { {a,b}, {c,d} }, ... }
 scores = {}, -- [playerId] = wins
 startedAt = 0,
 roundEndsAt = 0,
 activePairs = {},
 originalSides = {},
 savedWinterFoe = {},
 sparringUnit = nil,
 sparringNextActAt = nil,
 outcomes = {},
}

local NIL_SENTINEL = {}
local VALID_ACTIONS = {}
for _, a in ipairs(Profiler.ACTIONS or {}) do
 VALID_ACTIONS[a] = true
end

local function isFiniteNumber(n)
 return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function isValidPlayerId(pid)
 return isFiniteNumber(pid) and pid >= 0 and math.floor(pid) == pid
end

local function isValidEntity(h)
 return h ~= nil and h ~= false and (not h.IsNull or not h:IsNull())
end

local function isAlive(h)
 return isValidEntity(h) and (not h.IsAlive or h:IsAlive())
end

local function dist2D(a, b)
 if not a or not b then return nil end
 local dx = (tonumber(a.x) or 0) - (tonumber(b.x) or 0)
 local dy = (tonumber(a.y) or 0) - (tonumber(b.y) or 0)
 if not isFiniteNumber(dx) or not isFiniteNumber(dy) then return nil end
 local d = math.sqrt(dx * dx + dy * dy)
 return isFiniteNumber(d) and d or nil
end

local function getHpPctSafe(h)
 if not isValidEntity(h) then return nil end
 if h.GetHealthPercent then
  local pct = h:GetHealthPercent()
  if isFiniteNumber(pct) then return pct end
 end
 if h.GetHealth and h.GetMaxHealth then
  local mx = h:GetMaxHealth()
  local hp = h:GetHealth()
  if isFiniteNumber(mx) and mx > 0 and isFiniteNumber(hp) then
   local pct = (hp / mx) * 100
   if isFiniteNumber(pct) then return pct end
  end
 end
 return nil
end

local function resolveTime(now)
 if isFiniteNumber(now) then return now end
 if GameRules and GameRules.GetGameTime then
  local gt = GameRules:GetGameTime()
  if isFiniteNumber(gt) then return gt end
 end
 return 0
end

-- Generate exact 3-round round-robin schedule for up to 4 players.
function Duels.generateSchedule(playerIds)
 local ids = {}
 for _, id in ipairs(playerIds or {}) do ids[#ids + 1] = id end
 table.sort(ids, function(a, b)
  if type(a) == type(b) and (type(a) == "number" or type(a) == "string") then
   return a < b
  end
  return tostring(a) < tostring(b)
 end)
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
local function saveWinterFoe(h)
 if not isValidEntity(h) then return end
 Duels.state.savedWinterFoe = Duels.state.savedWinterFoe or {}
 if Duels.state.savedWinterFoe[h] == nil then
  if h.winterFoe == nil then
   Duels.state.savedWinterFoe[h] = NIL_SENTINEL
  else
   Duels.state.savedWinterFoe[h] = h.winterFoe
  end
 end
 h.winterFoe = true
end

local function restoreWinterFoeFor(h)
 local saved = Duels.state.savedWinterFoe
 if not h or not saved or saved[h] == nil then return end
 local prev = saved[h]
 saved[h] = nil
 if isValidEntity(h) then
  if prev == NIL_SENTINEL then
   h.winterFoe = nil
  else
   h.winterFoe = prev
  end
 end
end

local function restoreWinterFoe()
 for h, prev in pairs(Duels.state.savedWinterFoe or {}) do
  if isValidEntity(h) then
   if prev == NIL_SENTINEL then
    h.winterFoe = nil
   else
    h.winterFoe = prev
   end
  end
 end
 Duels.state.savedWinterFoe = {}
end

local function restoreSideFor(h)
 local sides = Duels.state.originalSides
 if not h or not sides or sides[h] == nil then return end
 local side = sides[h]
 sides[h] = nil
 if isValidEntity(h) and h.SetTeam then h:SetTeam(side) end
end

local function restoreSides()
 for h, side in pairs(Duels.state.originalSides or {}) do
  if isValidEntity(h) and h.SetTeam then h:SetTeam(side) end
 end
 Duels.state.originalSides = {}
end

local function removeSparringUnit()
 local u = Duels.state.sparringUnit
 Duels.state.sparringUnit = nil
 Duels.state.sparringNextActAt = nil
 Duels.state.sparringCycle = nil
 if isValidEntity(u) then
  if u.FindAbilityByName then
   local okR, rot = pcall(u.FindAbilityByName, u, "pudge_rot")
   if okR and rot and rot.GetToggleState and rot.ToggleAbility then
    local okT, on = pcall(rot.GetToggleState, rot)
    if okT and on then pcall(rot.ToggleAbility, rot) end
   end
  end
  if u.RemoveModifierByName then pcall(u.RemoveModifierByName, u, "modifier_pudge_rot") end
  if u.StopSound then pcall(u.StopSound, u, "Hero_Pudge.Rot") end
  if StopSoundOn then pcall(StopSoundOn, "Hero_Pudge.Rot", u) end
  local okW, Wardrobe = pcall(require, "winter.wardrobe")
  if okW and type(Wardrobe) == "table" and Wardrobe.clear then
   pcall(Wardrobe.clear, u)
  end
  if UTIL_Remove then
   local ok, err = pcall(UTIL_Remove, u)
   if not ok then
    Trace.log("mirror", 1, "SPARRING_REMOVE_ERR", tostring(err))
    if u.ForceKill then pcall(u.ForceKill, u, false) end
   end
  elseif u.ForceKill then
   pcall(u.ForceKill, u, false)
  end
 end
end

local function restoreRoundState()
 removeSparringUnit()
 restoreWinterFoe()
 restoreSides()
end

local function isHeroInUnfinishedPair(h)
 if not h then return false end
 for _, p in ipairs(Duels.state.activePairs or {}) do
  if not p.finished and (p.heroA == h or p.heroB == h) then
   return true
  end
 end
 return false
end

local function findActiveOpponentPair(playerId)
 for _, p in ipairs(Duels.state.activePairs or {}) do
  if not p.finished then
   if p.a == playerId then return p.heroA, p.heroB end
   if p.b == playerId then return p.heroB, p.heroA end
  end
 end
 return nil, nil
end

local function spawnSparringBot(hero, playerId, pos)
 local badTeam = DOTA_TEAM_BADGUYS or 3
 local bot = nil
 local okMod, Mirror = pcall(require, "winter.ai.mirror_copies")
 if okMod and type(Mirror) == "table" and Mirror.captureBuildSnapshot and Mirror.spawnCopyEntity then
  local okSnap, snap = pcall(Mirror.captureBuildSnapshot, hero, playerId)
  if okSnap and snap then
   local okSpawn, spawned = pcall(Mirror.spawnCopyEntity, snap, pos)
   if okSpawn and isValidEntity(spawned) then
    bot = spawned
   elseif not okSpawn then
    Trace.log("mirror", 1, "SPARRING_SPAWN_ERR", tostring(spawned))
   end
  elseif not okSnap then
   Trace.log("mirror", 1, "SPARRING_SNAP_ERR", tostring(snap))
  end
 elseif not okMod then
  Trace.log("mirror", 1, "SPARRING_REQ_ERR", tostring(Mirror))
 end
 if not bot and CreateUnitByName then
  local unitName = (isValidEntity(hero) and hero.GetUnitName and hero:GetUnitName()) or "npc_dota_hero_sven"
  local spawnPos = Vector and Vector(pos.x or 0, pos.y or 0, pos.z or 0) or pos
  local spawned = CreateUnitByName(unitName, spawnPos, true, nil, nil, badTeam)
  if isValidEntity(spawned) then
   bot = spawned
   local heroKey = type(unitName) == "string" and unitName:gsub("^npc_dota_hero_", "") or nil
   if heroKey and heroKey ~= "" then
    local okW, Wardrobe = pcall(require, "winter.wardrobe")
    if okW and type(Wardrobe) == "table" and Wardrobe.equip then
     local okE, errE = pcall(Wardrobe.equip, bot, heroKey)
     if not okE then
      Trace.log("mirror", 1, "SPARRING_EQUIP_ERR", heroKey, tostring(errE))
     end
    end
   end
   if bot.SetControllableByPlayer then
    for pid = 0, 3 do bot:SetControllableByPlayer(pid, false) end
   end
   if bot.SetHealth and bot.GetMaxHealth then bot:SetHealth(bot:GetMaxHealth()) end
   if bot.SetMana and bot.GetMaxMana then bot:SetMana(bot:GetMaxMana()) end
  end
 end
 if bot then
  if bot.GetTeamNumber and bot.SetTeam and bot:GetTeamNumber() ~= badTeam then
   bot:SetTeam(badTeam)
  end
  bot.winterFoe = true
  bot.wcSparringBot = true
 end
 return bot
end

local function tickSparringBot(bot, playerHero, now)
 if not isAlive(bot) or not isAlive(playerHero) then return end
 if now < (Duels.state.sparringNextActAt or 0) then return end
 Duels.state.sparringNextActAt = now + (Duels.CFG.sparringThinkInterval or 0.5)
 local acted = false
 local okMod, Mirror = pcall(require, "winter.ai.mirror_copies")
 if okMod and type(Mirror) == "table" and Mirror.executeAction and bot.IsAlive ~= nil and playerHero.IsAlive ~= nil then
  local botHp = getHpPctSafe(bot) or 100
  local action
  if botHp < 40 then
   action = "cast_defensive"
  else
   local cycle = (Duels.state.sparringCycle or 0) + 1
   Duels.state.sparringCycle = cycle
   action = (cycle % 2 == 1) and "cast_damage" or "cast_control"
  end
  local okAct, res = pcall(Mirror.executeAction, bot, action, playerHero, {})
  if okAct and res then
   acted = true
  elseif not okAct then
   Trace.log("mirror", 1, "SPARRING_ACT_ERR", tostring(res))
  end
 end
 if not acted and bot.MoveToTargetToAttack then
  bot:MoveToTargetToAttack(playerHero)
 end
end

local function resolveRunState(opts)
 if opts and opts.runState then return opts.runState end
 if GameRules then
  if GameRules.WinterEncounters and GameRules.WinterEncounters.runState then
   return GameRules.WinterEncounters.runState
  end
  if GameRules.WinterTestTools and GameRules.WinterTestTools.s then
   return GameRules.WinterTestTools.s
  end
 end
 return nil
end

local function resolveHall(opts)
 if opts and opts.hall then return opts.hall end
 if GameRules and GameRules.WinterTestTools and GameRules.WinterTestTools.hall then
  return GameRules.WinterTestTools.hall
 end
 if package and package.loaded and package.loaded["winter.hall"] then
  return package.loaded["winter.hall"]
 end
 return nil
end

local function clearStaleRunFlags(rs, id)
 if not rs then return end
 if rs.dead then rs.dead[id] = nil end
 if rs.waiting then rs.waiting[id] = nil end
end

function Duels.start(team, now, center, opts)
 restoreRoundState()
 now = resolveTime(now)
 local ids = {}
 for id, h in pairs(team or {}) do
  if isValidEntity(h) then ids[#ids + 1] = id end
 end
 local rs = resolveRunState(opts)
 local hall = resolveHall(opts)
 for _, id in ipairs(ids) do
  clearStaleRunFlags(rs, id)
 end
 local schedule = Duels.generateSchedule(ids)
 Duels.state = {
  active = #schedule > 0,
  completed = false,
  aborted = false,
  round = 1,
  rounds = schedule,
  scores = {},
  startedAt = now,
  roundEndsAt = now + Duels.CFG.roundDuration,
  activePairs = {},
  originalSides = {},
  savedWinterFoe = {},
  sparringUnit = nil,
  sparringNextActAt = nil,
  outcomes = {},
  center = center or { x = 0, y = 0, z = 0 },
  runState = rs,
  hall = hall,
 }
 for _, id in ipairs(ids) do Duels.state.scores[id] = 0 end
 if Duels.state.active then
  Duels._setupRound(team, 1, now)
 end
 Trace.log("mirror", 1, "DUELS_START", "players=" .. #ids, "rounds=" .. #schedule)
 return Duels.state
end

local function refreshHeroForDuel(h, pos)
 if not isValidEntity(h) then return end
 if h.IsAlive and not h:IsAlive() and h.RespawnHero then
  h:RespawnHero(false, false)
 end
 if h.Purge then
  h:Purge(true, true, false, true, true)
 end
 if h.GetAbilityByIndex then
  for slot = 0, 15 do
   local ab = h:GetAbilityByIndex(slot)
   if isValidEntity(ab) and ab.EndCooldown then
    local lvl = ab.GetLevel and ab:GetLevel() or 1
    if lvl > 0 then ab:EndCooldown() end
   end
  end
 end
 if h.GetItemInSlot then
  for slot = 0, 8 do
   local it = h:GetItemInSlot(slot)
   if isValidEntity(it) and it.EndCooldown then
    it:EndCooldown()
   end
  end
 end
 if h.SetHealth and h.GetMaxHealth then h:SetHealth(h:GetMaxHealth()) end
 if h.SetMana and h.GetMaxMana then h:SetMana(h:GetMaxMana()) end
 if FindClearSpaceForUnit and Vector then
  FindClearSpaceForUnit(h, Vector(pos.x, pos.y, pos.z or 0), true)
 end
end

function Duels._setupRound(team, roundIdx, now)
 restoreRoundState()
 local pairsList = Duels.state.rounds[roundIdx]
 if not pairsList then
  Duels.state.active = false
  return false
 end
 Duels.state.round = roundIdx
 local safeNow = resolveTime(now)
 Duels.state.roundEndsAt = safeNow + Duels.CFG.roundDuration
 Duels.state.activePairs = {}
 local arenaA, arenaB, spawnOffset = resolveArenaLayout()
 local c = Duels.state.center or { x = 0, y = 0, z = 0 }
 local cx, cy, cz = c.x or 0, c.y or 0, c.z or 0
 local arenas = {
  { x = cx + arenaA.x, y = cy + arenaA.y, z = cz },
  { x = cx + arenaB.x, y = cy + arenaB.y, z = cz },
 }
 local goodTeam = DOTA_TEAM_GOODGUYS or 2
 local badTeam = DOTA_TEAM_BADGUYS or 3
 for i, pair in ipairs(pairsList) do
  local ar = arenas[((i - 1) % #arenas) + 1]
  local pA, pB = pair[1], pair[2]
  local posA = { x = ar.x - spawnOffset, y = ar.y, z = ar.z }
  local posB = { x = ar.x + spawnOffset, y = ar.y, z = ar.z }
  local hA = team and team[pA]
  local hB = nil
  local isSparring = (pB == "sparring_bot")
  if isSparring then
   if isValidEntity(hA) then
    refreshHeroForDuel(hA, posA)
    hB = spawnSparringBot(hA, pA, posB)
    if hB then
     Duels.state.sparringUnit = hB
     Duels.state.sparringNextActAt = safeNow
     refreshHeroForDuel(hB, posB)
    end
   end
  else
   hB = team and team[pB]
   refreshHeroForDuel(hA, posA)
   refreshHeroForDuel(hB, posB)
  end
  if isValidEntity(hA) then saveWinterFoe(hA) end
  if isValidEntity(hB) and not isSparring then saveWinterFoe(hB) end
  if isValidEntity(hA) and isValidEntity(hB) and hA ~= hB
   and hA.GetTeamNumber and hB.GetTeamNumber and hB.SetTeam
   and hA:GetTeamNumber() == hB:GetTeamNumber() then
   local side = hB:GetTeamNumber()
   if not isSparring and Duels.state.originalSides[hB] == nil then
    Duels.state.originalSides[hB] = side
   end
   hB:SetTeam(side == goodTeam and badTeam or goodTeam)
  end
  Duels.state.activePairs[#Duels.state.activePairs + 1] = {
   a = pA, b = pB, heroA = hA, heroB = hB, winner = nil, finished = false,
  }
 end
 Trace.log("mirror", 1, "DUEL_ROUND", "round=" .. roundIdx, "pairs=" .. #pairsList)
 return true
end

function Duels.recordDuelSample(playerId, chosenAction, range, hpPct, now, castName)
 if not isValidPlayerId(playerId) then return false end
 local safeCast = (type(castName) == "string" and castName ~= "") and castName or nil
 local safeTime = isFiniteNumber(now) and now or nil
 return Profiler.shared:recordOpportunity(playerId, {
  bucket = "pvp_duel",
  coarseCtx = (hpPct and hpPct < 35) and "low_hp" or "duel",
  chosenAction = chosenAction,
  castName = safeCast,
  range = range,
  hpPct = hpPct,
  time = safeTime,
 }) == true
end

function Duels.recordEvent(playerId, actionKind, castName, now)
 if not Duels.state.active then return false end
 if not isValidPlayerId(playerId) then return false end
 if not VALID_ACTIONS[actionKind] then return false end
 if Duels.state.scores and Duels.state.scores[playerId] == nil then return false end
 local selfHero, oppHero = findActiveOpponentPair(playerId)
 local hpPct = getHpPctSafe(selfHero)
 local range = nil
 if isValidEntity(selfHero) and isValidEntity(oppHero) and selfHero.GetAbsOrigin and oppHero.GetAbsOrigin then
  range = dist2D(selfHero:GetAbsOrigin(), oppHero:GetAbsOrigin())
 end
 local gt = GameRules and GameRules.GetGameTime and GameRules:GetGameTime() or nil
 local safeTime = isFiniteNumber(now) and now or (isFiniteNumber(gt) and gt or nil)
 return Duels.recordDuelSample(playerId, actionKind, range, hpPct, safeTime, castName)
end

function Duels.resolvePair(pairIdx, winnerId, now)
 local p = Duels.state.activePairs[pairIdx]
 if not p or p.finished then return false end
 p.finished = true
 p.winner = winnerId
 if winnerId ~= nil and Duels.state.scores[winnerId] ~= nil then
  Duels.state.scores[winnerId] = Duels.state.scores[winnerId] + 1
 end
 local outcomeResults = {}
 if p.a ~= nil and winnerId ~= nil then
  outcomeResults[p.a] = (winnerId == p.a) and "win" or "loss"
 end
 if p.b ~= nil and winnerId ~= nil then
  outcomeResults[p.b] = (winnerId == p.b) and "win" or "loss"
 end
 local gt = GameRules and GameRules.GetGameTime and GameRules:GetGameTime() or nil
 local outcome = {
  round = Duels.state.round,
  pairIdx = pairIdx,
  a = p.a,
  b = p.b,
  winner = winnerId,
  loser = (winnerId == p.a) and p.b or ((winnerId == p.b) and p.a or nil),
  results = outcomeResults,
  time = isFiniteNumber(now) and now or (isFiniteNumber(gt) and gt or nil),
 }
 Duels.state.outcomes = Duels.state.outcomes or {}
 Duels.state.outcomes[#Duels.state.outcomes + 1] = outcome
 for pid, res in pairs(outcomeResults) do
  if isValidPlayerId(pid) then
   local prof = Profiler.shared:ensureProfile(pid)
   if res == "win" then
    prof.duelWins = (prof.duelWins or 0) + 1
   else
    prof.duelLosses = (prof.duelLosses or 0) + 1
   end
  end
 end
 Trace.log("mirror", 1, "DUEL_RESULT",
  "round=" .. tostring(outcome.round),
  "a=" .. tostring(p.a),
  "b=" .. tostring(p.b),
  "winner=" .. tostring(winnerId))
 if p.b == "sparring_bot" and p.heroB and p.heroB == Duels.state.sparringUnit then
  removeSparringUnit()
 end
 if p.heroA and not isHeroInUnfinishedPair(p.heroA) then
  restoreWinterFoeFor(p.heroA)
  restoreSideFor(p.heroA)
 end
 if p.heroB and p.b ~= "sparring_bot" and not isHeroInUnfinishedPair(p.heroB) then
  restoreWinterFoeFor(p.heroB)
  restoreSideFor(p.heroB)
 end
 return true
end

function Duels.tick(team, now)
 if not Duels.state.active then return false end
 now = resolveTime(now)
 local allDone = true
 for i, pair in ipairs(Duels.state.activePairs) do
  if not pair.finished then
   local hA = team and team[pair.a]
   local hB = team and team[pair.b]
   if pair.heroA ~= hA or not isValidEntity(hA) or (pair.b ~= "sparring_bot" and (pair.heroB ~= hB or not isValidEntity(hB))) then
    Duels.stop()
    return false
   end
   local aliveA = isAlive(hA)
   if pair.b == "sparring_bot" then
    local bot = pair.heroB
    if bot then
     local aliveBot = isAlive(bot)
     if not aliveA and aliveBot then
      Duels.resolvePair(i, pair.b, now)
     elseif aliveA and not aliveBot then
      Duels.resolvePair(i, pair.a, now)
     elseif not aliveA and not aliveBot then
      Duels.resolvePair(i, pair.a, now)
     elseif now >= Duels.state.roundEndsAt then
      local pctA = getHpPctSafe(hA) or 50
      local pctB = getHpPctSafe(bot) or 50
      Duels.resolvePair(i, pctA >= pctB and pair.a or pair.b, now)
     else
      tickSparringBot(bot, hA, now)
     end
    else
     if now >= Duels.state.roundEndsAt then Duels.resolvePair(i, pair.a, now) end
    end
   else
    local aliveB = isAlive(hB)
    if not aliveA and aliveB then
     Duels.resolvePair(i, pair.b, now)
    elseif aliveA and not aliveB then
     Duels.resolvePair(i, pair.a, now)
    elseif not aliveA and not aliveB then
     Duels.resolvePair(i, pair.a, now)
    elseif now >= Duels.state.roundEndsAt then
     -- Higher HP% wins timeout
     local pctA = getHpPctSafe(hA) or 50
     local pctB = getHpPctSafe(hB) or 50
     Duels.resolvePair(i, pctA >= pctB and pair.a or pair.b, now)
    end
   end
  end
  if not pair.finished then allDone = false end
 end
 if allDone then
  if Duels.state.round < #Duels.state.rounds then
   Duels._setupRound(team, Duels.state.round + 1, now)
  else
   restoreRoundState()
   local rs = Duels.state.runState or resolveRunState()
   local hall = Duels.state.hall or resolveHall()
   local pads = hall and hall.pads
   local c = Duels.state.center
    or (GameRules and GameRules.WinterEncounters and GameRules.WinterEncounters.arena and GameRules.WinterEncounters.arena.center)
    or { x = 0, y = 0, z = 0 }
   local cx, cy, cz = c.x or 0, c.y or 0, c.z or 0
   -- Mark inactive before returning heroes so re-entrant callbacks cannot double-complete the tournament.
   Duels.state.active = false
   Duels.state.completed = true
   Duels.state.aborted = false
   Duels.state.activePairs = {}
   local retIds = {}
   for id, h in pairs(team or {}) do
    if isValidEntity(h) and (not Duels.state.scores or Duels.state.scores[id] ~= nil) then
     retIds[#retIds + 1] = id
    end
   end
   table.sort(retIds, function(a, b) return tostring(a) < tostring(b) end)
   for idx, id in ipairs(retIds) do
    local h = team[id]
    local pos = nil
    if pads and #pads > 0 then
     local slot = (type(id) == "number" and isFiniteNumber(id)) and ((math.floor(id) % #pads) + 1) or (((idx - 1) % #pads) + 1)
     local pad = pads[slot]
     if pad and pad.v then
      pos = { x = pad.v.x, y = pad.v.y, z = pad.v.z or 0 }
     end
    end
    if not pos then
     local offX = (#retIds > 1) and ((idx - 1) - (#retIds - 1) * 0.5) * 120 or 0
     pos = { x = cx + offX, y = cy, z = cz }
    end
    refreshHeroForDuel(h, pos)
    clearStaleRunFlags(rs, id)
   end
   Trace.log("mirror", 1, "DUELS_COMPLETE", "rounds=" .. #Duels.state.rounds)
   return true
  end
 end
 return false
end

function Duels.stop()
 restoreRoundState()
 Duels.state.active = false
 Duels.state.completed = false
 Duels.state.aborted = true
 Duels.state.activePairs = {}
end

function Duels.getDiagnostics()
 return {
  active = Duels.state.active,
  round = Duels.state.round,
  totalRounds = #Duels.state.rounds,
  scores = Duels.state.scores,
  outcomes = Duels.state.outcomes or {},
  sparringActive = isValidEntity(Duels.state.sparringUnit),
 }
end

return Duels
