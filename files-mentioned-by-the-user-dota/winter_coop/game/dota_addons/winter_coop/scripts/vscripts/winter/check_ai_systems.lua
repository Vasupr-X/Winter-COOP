-- Pure-Lua self-test suite for Winter Coop AI Systems (06_INTEGRATION_TESTS.md):
-- Seeded RNG, WorldObserver, Alien: Isolation local perception, AI Director pacing/pipeline/
-- reservations/weighted safe room, HordeAI Slot Manager & Attack Tokens, BossAI overlap guard,
-- PlayerProfiler smoothed categorical model, 4 synthetic profiles TVD, Duels & Mirror Copies.
return function()
 local RNG = require("winter.rng")
 local Observer = require("winter.ai.observer")
 local AIDirector = require("winter.ai.director")
 local HordeAI = require("winter.ai.horde_ai")
 local BossAI = require("winter.ai.boss_ai")
 local Profiler = require("winter.ai.player_profiler")
 local Mirror = require("winter.ai.mirror_copies")
 local Duels = require("winter.duels")

 -- 1. Deterministic seeded RNG
 RNG.setSeed(424242)
 local a1 = RNG.stream("director"):range(1, 100000)
 RNG.setSeed(424242)
 local a2 = RNG.stream("director"):range(1, 100000)
 assert(a1 == a2, "RNG must be deterministic for identical seed")

 -- 2. WorldObserver: 3 metrics + self-damage exclusion + Alien: Isolation local perception
 local obs = Observer.new()
 obs:onHeroDamage(1, 300, { entindex = function() return 1 end }, "pudge_rot", 1000)
 local mockSnap = {
  time = 10,
  heroCount = 2,
  enemyCount = 4,
  pendingCount = 0,
  heroes = {
   { playerId = 0, entindex = 1, alive = true, pos = { x = 0, y = 0, z = 0 }, hpPct = 95, manaPct = 90, hearts = 3, abilities = { { ready = true } }, semantics = { voidDebt = true } },
   { playerId = 1, entindex = 2, alive = true, pos = { x = 3500, y = 0, z = 0 }, hpPct = 95, manaPct = 90, hearts = 3, abilities = { { ready = true } }, semantics = {} },
  },
  enemies = {
   { entity = { id = "e1" }, kind = "wolf", category = "ordinary", role = "melee", alive = true, pos = { x = 100, y = 0, z = 0 }, hpPct = 100 },
  },
  hazards = {},
  objects = {},
  environment = { center = { x = 0, y = 0, z = 0 } },
 }
 local tel1 = obs:update(mockSnap)
 assert(tel1.intensity < 0.05, "Self-inflicted pudge_rot damage must not spike intensity")
 obs:onHeroDamage(1, 450, { entindex = function() return 99 end }, "enemy_hit", 1000)
 mockSnap.time = 10.5
 local tel2 = obs:update(mockSnap)
 assert(tel2.intensity > 0.30, "Real enemy damage must increase intensity")
 local localView = Observer.localPerception(mockSnap, { pos = { x = 50, y = 0, z = 0 } }, 800)
 assert(#localView.visibleHeroes == 1, "Local perception must exclude heroes beyond local vision radius")
 assert(localView.intensity == nil and localView.teamReserve == nil, "Local perception must never leak Director metrics")

 -- 3. AI Director: transactional reservations + weighted-random safe room (§16.4)
 local dir = AIDirector.new()
 local res1 = dir:reserveSpawn("wave", 10, 12, 0, 10, 0.04)
 assert(res1 and res1.count == 10, "Reservation 1 should grant 10")
 local res2 = dir:reserveSpawn("wave", 10, 12, 0, 10, 0.04)
 assert(res2 and res2.count == 2, "Reservation 2 must clamp to remaining cap (active+reserved<=cap)")
 local res3 = dir:reserveSpawn("wave", 5, 12, 0, 10, 0.04)
 assert(res3 == nil, "Reservation 3 must be rejected when cap fully reserved")
 dir:commitReservation(res1.id)
 dir:commitReservation(res2.id)

 local roomId, weighted = dir:selectSafeRoom({
  telemetry = { doorExposure = { left = 0.95, right = 0.0, bottom = 0.0 } },
 })
 assert(roomId == "left" or roomId == "right" or roomId == "bottom", "Safe room must be one of 3 equidistant doors")
 assert(weighted[1].weight < weighted[2].weight and weighted[1].weight >= dir.cfg.doorMinWeight, "Camped door must have lower weight while remaining >= doorMinWeight")

 -- 4. HordeAI: Slot Manager (inner + overflow) & Attack Tokens
 local horde = HordeAI.new({ timeFn = function() return 5.0 end })
 local target = { id = "hero0", alive = true, pos = { x = 0, y = 0, z = 0 } }
 local u1 = { id = "u1", alive = true, pos = { x = 220, y = 0, z = 0 }, wc = "wolf", wcRole = "melee" }
 local u2 = { id = "u2", alive = true, pos = { x = 220, y = 20, z = 0 }, wc = "wolf", wcRole = "melee" }
 local s1 = horde:acquireSlot(u1, target, mockSnap, 5.0)
 local s2 = horde:acquireSlot(u2, target, mockSnap, 5.0)
 assert(s1 and s2 and s1.idx ~= s2.idx, "Two melee units must receive distinct perimeter slots")
 local ranged = { id = "r1", alive = true, pos = { x = 150, y = 0, z = 0 }, wc = "vhoul", wcRole = "ranged" }
 local rCmd = horde:decide(ranged, target, 150, mockSnap)
 assert(rCmd and rCmd.action == "retreat", "Ranged unit inside min standoff distance must kite back")
 assert(horde:requestAttackToken({ id = "cap1" }, "captain_signature", 5.0) == true)
 assert(horde:requestAttackToken({ id = "cap2" }, "captain_signature", 5.0) == false, "Captain signature token cap=1 must block simultaneous burst")

 -- 5. BossAI: telegraph commitment & overlap guard
 local bai = BossAI.new()
 local activeBoss = { id = "et", phase = "phase_1", activeAttack = { id = "splitter" } }
 assert(bai:selectAttack(activeBoss, { { id = "echo_stomp", priority = 2 } }, {}, mockSnap) == nil, "BossAI must never interrupt active attack/telegraph")

 -- 6. PlayerProfiler, 4 Synthetic Profiles (TVD), Mirror Copies & Duels
 local prof = Profiler.new()
 prof:loadSyntheticProfile("pA", "aggressive_brawler", "npc_dota_hero_sven")
 prof:loadSyntheticProfile("pB", "cautious_kiter", "npc_dota_hero_sven")
 prof:loadSyntheticProfile("pC", "team_peeler", "npc_dota_hero_sven")
 prof:loadSyntheticProfile("pD", "ability_combo_burst", "npc_dota_hero_sven")
 local cmp = prof:compareProfiles("pA", "pB", "duel")
 assert(cmp.tvd >= 0.35 and cmp.rangeDelta >= 300, "Aggressive brawler and cautious kiter on same hero must be clearly distinct")
 local actA = Mirror.scoreActions({ id = "cA", profilePlayerId = "pA", hpPct = 80 }, { time = 1, targetDist = 260, hasDamageReady = true, hasControlReady = true }, prof, {})
 local actB = Mirror.scoreActions({ id = "cB", profilePlayerId = "pB", hpPct = 80 }, { time = 1, targetDist = 260, hasDamageReady = true, hasControlReady = true }, prof, {})
 assert(actA ~= actB, "Mirror Copies with contrasting synthetic profiles must select different actions in identical situation")

 local sched = Duels.generateSchedule({ 0, 1, 2, 3 })
 assert(#sched == 3 and #sched[1] == 2 and #sched[2] == 2 and #sched[3] == 2, "Act II Duel Tournament must have 3 rounds x 2 simultaneous pairs (all 6 pairs)")

 -- 7. Wave 2B regressions: Director opening/DRAIN/captainSchedule/bossAI:reset
 local queuedGroups = {}
 local dirMgr = {
  arena = { pending = { { kind = "bear_small" } }, foes = {} },
  director = { recordDecision = function() end },
  setReinforcementPolicy = function() end,
  queueGroup = function(_, spec) queuedGroups[#queuedGroups + 1] = spec end,
  scheduleCaptain = function() end,
 }
 local dirCtx = {
  manager = dirMgr,
  definition = { id = "bears", kind = "normal", pool = { "bear_small" }, captain = "ursa", captainAt = 16, startCount = 7, reinforce = 4, cap = 24 },
  state = { wave = 1, captainSchedule = { kind = "ursa", at = 16 } },
  runConfig = { start = 7, reinforce = 4, cap = 24 },
  participants = 2,
 }
 local dir2 = AIDirector.new({ cfg = { decisionCadence = 0 } })
 local resetCalls = 0
 dir2:setBossAI({ reset = function() resetCalls = resetCalls + 1 end })
 dir2:onEncounterStart(dirCtx, { time = 10, heroCount = 2, pendingCount = 1, enemyCount = 0 })
 assert(resetCalls == 1, "AIDirector:reset() must call bossAI:reset()")
 assert(#queuedGroups == 0, "AIDirector:onEncounterStart must NOT queue duplicate director_open_0 when encounter already queued opening units")
 dir2:forcePacingState(AIDirector.STATES.DRAIN, 12)
 dir2:onTick(dirCtx, {
  time = 30,
  encounter = { active = true, kind = "normal", elapsed = 20, remaining = 100, captainSpawned = false },
  heroCount = 2, enemyCount = 4, pendingCount = 0, heroes = {}, hazards = {},
  telemetry = { intensity = 0.2, upcomingThreat = 0.1, teamReserve = 0.9 },
 }, 0.5)
 assert(#queuedGroups == 0, "AIDirector must NOT queue reinforcement waves during DRAIN phase")
 local lastLog = dir2.decisionLog[#dir2.decisionLog]
 assert(lastLog and lastLog.rejected, "DRAIN tick must record rejected candidates")
 local sawDrainReject = false
 for _, rej in ipairs(lastLog.rejected) do
  if rej.reason == "drain_phase_window" then sawDrainReject = true end
 end
 assert(sawDrainReject, "Reinforce candidates must be rejected with drain_phase_window during DRAIN")
 -- Verify captainSchedule suppresses SPAWN_CAPTAIN candidate
 dir2:forcePacingState(AIDirector.STATES.RISE, 35)
 dir2.lastWaveAt = 35
 dir2:onTick(dirCtx, {
  time = 36,
  encounter = { active = true, kind = "normal", elapsed = 26, remaining = 100, captainSpawned = false },
  heroCount = 2, enemyCount = 4, pendingCount = 0, heroes = {}, hazards = {},
  telemetry = { intensity = 0.4, upcomingThreat = 0.2, teamReserve = 0.8 },
 }, 0.5)
 local capLog = dir2.decisionLog[#dir2.decisionLog]
 assert(capLog and capLog.chosen ~= "SPAWN_CAPTAIN", "AIDirector must NOT choose SPAWN_CAPTAIN when captainSchedule is set")

 -- 8. Wave 2B regressions: HordeAI role inference, supportOrbitDist, kite hysteresis & friendly hazards
 assert(HordeAI.inferRole({ wc = "troll_net" }) == "caster", "troll_net must infer role=caster")
 assert(HordeAI.inferRole({ wc = "wildwing_ripper" }) == "caster", "wildwing_ripper must infer role=caster")
 for _, capKind in ipairs({ "troll_thief", "tiny", "hawk_main", "ursa", "tinker", "hoodwink", "megameepo" }) do
  assert(HordeAI.inferRole({ wc = capKind }) == "captain", capKind .. " must infer role=captain")
 end
 assert(horde.cfg.supportOrbitDist <= 240, "supportOrbitDist must be <=240u to match 250u Voodoo Restoration radius")
 local hFriend = HordeAI.new({ timeFn = function() return 10.0 end })
 local enemyTeam = rawget(_G, "DOTA_TEAM_BADGUYS") or 3
 local friendlyHazSnap = {
  time = 10,
  heroes = {},
  enemies = {},
  hazards = { { pos = { x = 150, y = 0, z = 0 }, radius = 250, team = enemyTeam, owner = { winterFoe = true } } },
 }
 local casterUnit = { id = "c1", alive = true, wc = "troll_net", pos = { x = 150, y = 0, z = 0 }, GetTeamNumber = function() return enemyTeam end, Script_GetAttackRange = function() return 400 end }
 local targetFar = { id = "hf", alive = true, pos = { x = 500, y = 0, z = 0 } }
 local cCmd = hFriend:decide(casterUnit, targetFar, 350, friendlyHazSnap)
 assert(not (cCmd and cCmd.action == "move" and hFriend:getUnitDiagnostics(casterUnit).reason == "hazard_sidestep"), "Creeps must ignore friendly enemy-team hazards")
 -- Kite hysteresis & attack-range respect: 400u-range caster retreats inside minD, stays kiting across minD until kiteStop, stops <= 400u
 local cCmdClose = hFriend:decide(casterUnit, { id = "hc", alive = true, pos = { x = 350, y = 0, z = 0 } }, 200, { time = 11, heroes = {}, enemies = {}, hazards = {} })
 assert(cCmdClose and cCmdClose.action == "retreat", "Short-range caster at 200u (<minD) must retreat")
 local cCmdMid = hFriend:decide(casterUnit, { id = "hm", alive = true, pos = { x = 440, y = 0, z = 0 } }, 290, { time = 12, heroes = {}, enemies = {}, hazards = {} })
 assert(cCmdMid and cCmdMid.action == "retreat", "Caster still inside hysteresis band must continue retreating without thrashing")
 local cCmdStop = hFriend:decide(casterUnit, { id = "hs", alive = true, pos = { x = 530, y = 0, z = 0 } }, 380, { time = 13, heroes = {}, enemies = {}, hazards = {} })
 assert(cCmdStop and cCmdStop.action == "attack", "Caster at 380u (<=400u attack range, past hysteresis) must stop kiting and attack")

 -- 9. Wave 2B regressions: WorldState solo hero nearestAllyDistance==nil & BossAI not clustered
 local WorldState = require("winter.encounters.world_state")
 local ws = WorldState.new({ timeFn = function() return 20 end })
 local soloHero = { id = 0, unitName = "npc_dota_hero_sven", alive = true, hp = 1000, maxHp = 1000, mana = 500, maxMana = 500, pos = { x = 0, y = 0, z = 0 } }
 local soloSnap = ws:getSnapshot({ team = { [0] = soloHero }, foes = {}, pending = {}, encounter = { active = true, kind = "boss" } }, true)
 assert(soloSnap.heroCount == 1 and soloSnap.heroes[1].nearestAllyDistance == nil, "Solo hero nearestAllyDistance must be nil, never 0")
 local baiSolo = BossAI.new()
 local _, soloHint = baiSolo:selectAttack({ id = "b1", phase = "p1", entity = { pos = { x = 200, y = 0, z = 0 } } }, {
  { id = "cluster_pat", priority = 1.0, prefersCluster = true },
 }, {}, soloSnap)
 local lastBossDec = baiSolo.decisions[#baiSolo.decisions]
 assert(lastBossDec and lastBossDec.clusterRatio == 0, "Solo hero must NOT be classified as clustered in BossAI (got " .. tostring(lastBossDec and lastBossDec.clusterRatio) .. ")")
 assert(soloHint ~= nil, "BossAI still returns valid target hint for solo hero")

 -- 10. Wave 2B regressions: Pudge Junior ally hook-block, Duel father exclusion, stuck Reverse Hook & pudge_11
 local PJ = require("winter.ai.pudge_junior_ai")
 local fatherEnt = { pos = { x = 0, y = 0, z = 0 }, GetTeamNumber = function() return 2 end, IsAlive = function() return true end, IsNull = function() return false end }
 local allyEnt = { pos = { x = 300, y = 0, z = 0 }, GetTeamNumber = function() return 2 end, IsAlive = function() return true end, IsNull = function() return false end }
 local hookEval = PJ.evaluateHookShot({ x = 0, y = 0, z = 0 }, { x = 600, y = 0, z = 0 }, { allyEnt }, fatherEnt)
 assert(hookEval.blockedByAlly == true and not hookEval.blockedByEnemy, "Allied hero on same team must be classified as blockedByAlly, NOT blockedByEnemy")

 local savedPack = package.loaded["winter.pack_common"]
 local savedSf = package.loaded["winter.snowflakes"]
 local savedIsServer = rawget(_G, "IsServer")
 local mockClock = 100
 local duelFather = { winterFoe = true, pos = { x = 200, y = 0, z = 0 }, GetTeamNumber = function() return 2 end, IsAlive = function() return true end, IsNull = function() return false end, IsRealHero = function() return true end, GetAttackTarget = function() return nil end }
 local realFoe = { winterFoe = true, pos = { x = 400, y = 0, z = 0 }, GetTeamNumber = function() return 3 end, IsAlive = function() return true end, IsNull = function() return false end }
 local sonEnt = { wcSon = true, pos = { x = 0, y = 0, z = 0 }, GetTeamNumber = function() return 2 end, IsAlive = function() return true end, IsNull = function() return false end, GetHealthPercent = function() return 100 end }
 package.loaded["winter.pack_common"] = {
  now = function() return mockClock end,
  all = function() return { duelFather, realFoe } end,
  models = {},
  valid = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end,
  live = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive()) end,
  log = function() end,
  prop = function() return nil end,
  remove = function() end,
 }
 local mockModFresh = { on = { 1, 0, 0, 1 }, lastFatherHookAt = 100, lastFatherReverseHook = true }
 local duelCtxFresh = PJ.perceive(mockModFresh, sonEnt, duelFather, { now = function() return 100 end, enabled = true })
 assert(#duelCtxFresh.enemies == 1 and duelCtxFresh.enemies[1] == realFoe, "Pudge Junior must NEVER target father in Act II Duel")
 assert(duelCtxFresh.fatherAltHook == true, "fatherAltHook should be true inside fatherAssistWindow")
 local duelCtxExpired = PJ.perceive(mockModFresh, sonEnt, duelFather, { now = function() return 105 end, enabled = true })
 assert(duelCtxExpired.fatherAltHook == false, "fatherAltHook must expire after fatherAssistWindow so Reverse Hook does not stay stuck")

 -- Verify pudge_11 reduces m.sonDue respawn cooldown
 _G.IsServer = function() return true end
 package.loaded["winter.snowflakes"] = { getStat = function(pid, key) return (pid == 0 and key == "pudge_11") and -5 or 0 end }
 local compFactory = require("winter.companions")
 local compR = { X = package.loaded["winter.pack_common"], modules = {}, buff = function() end }
 compFactory(compR)
 local deadSon = { wcSon = true, IsNull = function() return false end, IsAlive = function() return false end, StopSound = function() end, RemoveModifierByName = function() end }
 local pudgeFather = { IsNull = function() return false end, IsAlive = function() return true end, GetPlayerOwnerID = function() return 0 end }
 local mSon = { son = deadSon, sonAI = { reset = function() end }, nextSon = 0 }
 compR.modules.pudge.tick(mSon, nil, pudgeFather, { 0, 0, 0, 1 })
 local expectedRespawn = require("winter.complex_cfg").son.respawn - 5
 assert(mSon.sonDue == 100 + expectedRespawn, "pudge_11 must reduce sonDue by 5s (expected " .. tostring(100 + expectedRespawn) .. ", got " .. tostring(mSon.sonDue) .. ")")
 rawset(_G, "IsServer", savedIsServer)
 package.loaded["winter.pack_common"] = savedPack
 package.loaded["winter.snowflakes"] = savedSf

 -- 11. Track 3G: Events O(1) circular ring buffer order preservation
 local Events = require("winter.encounters.events")
 local evClock = 1
 local evBus = Events.new({ maxHistory = 3, timeFn = function() evClock = evClock + 1 return evClock end, traceEnabled = false })
 for i = 1, 5 do evBus:emit("ev_" .. tostring(i), { n = i }) end
 assert(evBus:count() == 3, "Ring buffer must cap count at maxHistory=3")
 local evHist = evBus:getHistory()
 assert(#evHist == 3 and evHist[1].kind == "ev_3" and evHist[2].kind == "ev_4" and evHist[3].kind == "ev_5", "Ring buffer must preserve oldest-to-newest order after wrap")
 assert(#evBus:getHistory({ limit = 2 }) == 2 and evBus:getHistory({ limit = 2 })[1].kind == "ev_4", "Ring buffer limit filter must keep newest entries in order")
 evBus:clearHistory()
 assert(evBus:count() == 0 and #evBus:getHistory() == 0, "clearHistory must reset ring buffer")

 -- 12. Track 3G Test 1: Director Hint + HordeAI Non-Bypass in Manager:stepEnemies
 local Manager = require("winter.encounters.manager")
 local function mkVec(x, y, z)
  local v = { x = x or 0, y = y or 0, z = z or 0 }
  return setmetatable(v, {
   __sub = function(a, b) return mkVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
   __index = { Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end },
  })
 end
 local function mkEnt(id, pos, teamNum, extra)
  local u = { id = id, pos = mkVec(pos.x, pos.y, pos.z), teamNum = teamNum, alive = true, movedTo = nil, attackTarget = nil, stopped = false }
  for k, v in pairs(extra or {}) do u[k] = v end
  function u:IsNull() return false end
  function u:IsAlive() return self.alive end
  function u:GetAbsOrigin() return self.pos end
  function u:GetTeamNumber() return self.teamNum end
  function u:MoveToPosition(p) self.movedTo = p end
  function u:MoveToTargetToAttack(t) self.attackTarget = t end
  function u:Stop() self.stopped = true end
  function u:entindex() return self.id end
  return u
 end
 local goodTeam = rawget(_G, "DOTA_TEAM_GOODGUYS") or 2
 local badTeam = rawget(_G, "DOTA_TEAM_BADGUYS") or 3
 local heroNear = mkEnt(10, { x = 0, y = 0, z = 0 }, goodTeam, { unitName = "npc_dota_hero_sven", hp = 1000, maxHp = 1000 })
 local heroIso = mkEnt(11, { x = 1800, y = 0, z = 0 }, goodTeam, { unitName = "npc_dota_hero_drow_ranger", hp = 1000, maxHp = 1000 })
 local thiefHazard = mkEnt(21, { x = 1000, y = 0, z = 0 }, badTeam, { wc = "troll_thief", wcRole = "flanker", winterFoe = true, Script_GetAttackRange = function() return 600 end })
 local thiefHazardRanged = mkEnt(22, { x = 1000, y = 0, z = 0 }, badTeam, { wc = "troll_net", wcRole = "caster", winterFoe = true, Script_GetAttackRange = function() return 600 end })
 local thiefKite = mkEnt(23, { x = 1620, y = 0, z = 0 }, badTeam, { wc = "troll_thief", wcRole = "ranged", winterFoe = true, Script_GetAttackRange = function() return 550 end })
 local t1Arena = {
  center = mkVec(0, 0, 0),
  foes = { thiefHazard, thiefHazardRanged, thiefKite },
  pending = {},
  step = function(team, order, hook)
   for _, u in ipairs({ thiefHazard, thiefHazardRanged, thiefKite }) do
    local handled, chosen = hook(u, heroNear, 100)
    u.chosenByHook = chosen
    u.handledByHook = handled
    if not handled and chosen then u:MoveToTargetToAttack(chosen) end
   end
   return 3
  end,
 }
 local dirT1 = AIDirector.new()
 dirT1.targetHints.cooperation = { heroEntity = heroIso, playerId = 1, reason = "semantic_cooperation", expiresAt = 200 }
 -- Override selectTarget check role so flanker/thief & caster tests both redirect cleanly
 local origSelectTarget = dirT1.selectTarget
 dirT1.selectTarget = function(self, unit, candidates, ctx, world)
  local r = origSelectTarget(self, unit, candidates, ctx, world)
  if r then return r end
  if unit == thiefHazardRanged or unit == thiefKite then return heroIso end
  return nil
 end
 local mgrT1 = Manager.new({ arena = t1Arena, team = { [0] = heroNear, [1] = heroIso }, timeFn = function() return 100 end, controller = dirT1, traceEnabled = false })
 mgrT1:registerHazard({ id = "good_hz", kind = "player_aoe", pos = { x = 1000, y = 0, z = 0 }, radius = 260, team = goodTeam, owner = heroNear, expiresAt = 150 })
 mgrT1:stepEnemies({ [0] = heroNear, [1] = heroIso }, true)
 assert(thiefHazard.chosenByHook == heroIso, "Director hint must redirect thiefHazard away from nearest heroNear to isolated heroIso")
 assert(thiefHazardRanged.chosenByHook == heroIso and thiefHazardRanged.movedTo ~= nil, "Redirected caster must NOT bypass HordeAI hazard sidestep")
 assert(mgrT1.hordeAI:getUnitDiagnostics(thiefHazardRanged).reason == "hazard_sidestep", "Redirected caster inside hostile hazard must get hazard_sidestep (got " .. tostring(mgrT1.hordeAI:getUnitDiagnostics(thiefHazardRanged).reason) .. ")")
 assert(thiefKite.chosenByHook == heroIso and thiefKite.movedTo ~= nil, "Redirected ranged unit close to heroIso must NOT bypass HordeAI kiting")
 assert(mgrT1.hordeAI:getUnitDiagnostics(thiefKite).action == "retreat", "Redirected ranged unit at 180u from heroIso must kite/retreat (got " .. tostring(mgrT1.hordeAI:getUnitDiagnostics(thiefKite).action) .. ")")

 -- 13. Track 3G Test 2: Caster & Captain Real Attack Token Throttling
 local tokNow = 10.0
 local hTok = HordeAI.new({ timeFn = function() return tokNow end })
 local tokHero = { id = 50, alive = true, pos = { x = 0, y = 0, z = 0 } }
 local tokSnap = { time = tokNow, heroes = { { entity = tokHero, alive = true, pos = tokHero.pos } }, enemies = {}, hazards = {} }
 local cas1 = { id = 61, alive = true, wc = "troll_net", pos = { x = 560, y = 0, z = 0 } }
 local cas2 = { id = 62, alive = true, wc = "troll_net", pos = { x = 0, y = 560, z = 0 } }
 local cas3 = { id = 63, alive = true, wc = "troll_net", pos = { x = -560, y = 0, z = 0 } }
 local cmd1 = hTok:decide(cas1, tokHero, 560, tokSnap)
 local cmd2 = hTok:decide(cas2, tokHero, 560, tokSnap)
 local cmd3 = hTok:decide(cas3, tokHero, 560, tokSnap)
 assert(cmd1 and cmd1.action == "attack" and hTok:getUnitDiagnostics(cas1).tokenGranted == true, "Caster 1 should acquire dangerous_ability token")
 assert(cmd2 and cmd2.action == "attack" and hTok:getUnitDiagnostics(cas2).tokenGranted == true, "Caster 2 should acquire dangerous_ability token")
 assert(cmd3 and cmd3.action ~= "attack" and hTok:getUnitDiagnostics(cas3).tokenGranted == false, "Caster 3 denied token must reposition/hold instead of identical attack (got " .. tostring(cmd3 and cmd3.action) .. ")")
 assert(cmd3.action == "move" or cmd3.action == "hold", "Denied caster must move/orbit or hold")
 -- After token TTL expires, caster 3 acquires a token and engages
 tokNow = 13.5
 tokSnap.time = tokNow
 local cmd3Retry = hTok:decide(cas3, tokHero, 560, tokSnap)
 assert(cmd3Retry and cmd3Retry.action == "attack" and hTok:getUnitDiagnostics(cas3).tokenGranted == true, "Caster 3 should acquire token once previous TTL expires")
 -- Captain token throttling (cap = 1)
 local capA = { id = 71, alive = true, wc = "troll_thief", pos = { x = 300, y = 0, z = 0 } }
 local capB = { id = 72, alive = true, wc = "ursa", pos = { x = 0, y = 300, z = 0 } }
 local capCmdA = hTok:decide(capA, tokHero, 300, tokSnap)
 local capCmdB = hTok:decide(capB, tokHero, 300, tokSnap)
 assert(capCmdA == nil and hTok:getUnitDiagnostics(capA).reason == "captain_token_ready" and hTok:getUnitDiagnostics(capA).tokenGranted == true, "Captain 1 should receive captain_signature token and keep native signature order")
 assert(capCmdB ~= nil and capCmdB.action == "attack" and hTok:getUnitDiagnostics(capB).reason == "captain_token_queued" and hTok:getUnitDiagnostics(capB).tokenGranted == false, "Captain 2 denied token must fall back to basic attack throttling")

 -- 14. Track 3G Test 3: Live Order-Stream Profile Divergence (via second.lua real classifier) + Deterministic Tie-Breaking
 local tieProf = Profiler.new()
 tieProf:ensureProfile(901, "npc_dota_hero_sven")
 for iter = 1, 5 do
  assert(tieProf:getSummary(901).targetBias == "nearest", "All-zero tied targetCounts must deterministically pick 'nearest'")
 end
 local tp = tieProf.profiles[901]
 tp.targetCounts.lowest_hp = 7
 tp.targetCounts.backline = 7
 tp.targetCounts.peel_ally = 7
 assert(tieProf:getSummary(901).targetBias == "lowest_hp", "Tied highest targetCounts must deterministically pick canonical order 'lowest_hp'")

 local svEntIdx = rawget(_G, "EntIndexToHScript")
 local svFind = rawget(_G, "FindUnitsInRadius")
 local svLink = rawget(_G, "LinkLuaModifier")
 local svGR = rawget(_G, "GameRules")
 local svRoster = package.loaded["winter.roster"]
 local orderConstNames = {
  "DOTA_UNIT_ORDER_ATTACK_TARGET", "DOTA_UNIT_ORDER_ATTACK_MOVE",
  "DOTA_UNIT_ORDER_MOVE_TO_POSITION", "DOTA_UNIT_ORDER_MOVE_TO_TARGET",
  "DOTA_UNIT_ORDER_HOLD_POSITION", "DOTA_UNIT_ORDER_STOP",
  "DOTA_UNIT_ORDER_CAST_TARGET", "DOTA_UNIT_ORDER_CAST_POSITION",
  "DOTA_UNIT_ORDER_CAST_NO_TARGET", "DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION",
 }
 local svOrderConsts = {}
 for i, nm in ipairs(orderConstNames) do
  svOrderConsts[nm] = rawget(_G, nm)
  _G[nm] = i * 10
 end
 local liveClock = 200.0
 local liveEnts = {}
 local liveFoes = {}
 local capturedOrderFilter = nil
 _G.EntIndexToHScript = function(idx) return liveEnts[idx] end
 _G.FindUnitsInRadius = function() return liveFoes end
 _G.LinkLuaModifier = function() end
 _G.GameRules = { GetGameTime = function() return liveClock end }
 package.loaded["winter.roster"] = { bossOrder = function() return false end, steer = function() return false end }
 local okTest3, errTest3 = pcall(function()
  local okSec, secMod = pcall(require, "winter.second")
  assert(okSec and type(secMod) == "table" and secMod.init, "winter.second must load cleanly for live order-stream test")
  secMod.init({ SetExecuteOrderFilter = function(_, fn) capturedOrderFilter = fn end })
  assert(type(capturedOrderFilter) == "function", "second.init must register SetExecuteOrderFilter callback")
  Profiler.shared:reset(910)
  Profiler.shared:reset(911)
  local function mkLiveHero(idx, x, y, hp, maxHp)
   return {
    pos = { x = x, y = y, z = 0 },
    _hp = hp, _maxHp = maxHp,
    IsNull = function() return false end,
    IsAlive = function() return true end,
    IsRealHero = function() return true end,
    IsRangedAttacker = function() return false end,
    HasModifier = function() return false end,
    FindModifierByName = function() return nil end,
    GetHealth = function(s) return s._hp end,
    GetMaxHealth = function(s) return s._maxHp end,
    GetAbsOrigin = function(s) return s.pos end,
    GetTeamNumber = function() return goodTeam end,
    GetUnitName = function() return "npc_dota_hero_sven" end,
   }
  end
  local function mkLiveFoe(x, y, flags)
   local f = { pos = { x = x, y = y, z = 0 } }
   for k, v in pairs(flags or {}) do f[k] = v end
   function f:IsNull() return false end
   function f:IsAlive() return true end
   function f:GetAbsOrigin() return self.pos end
   return f
  end
  local hBrawl = mkLiveHero(101, 0, 0, 900, 1000)
  local hKite = mkLiveHero(102, 0, 0, 900, 1000)
  local bkbAb = { IsNull = function() return false end, GetAbilityName = function() return "item_black_king_bar" end }
  local fCreep = mkLiveFoe(200, 0, { wc = "wolf" })
  local fBoss = mkLiveFoe(200, 0, { boss = true, wcCategory = "boss" })
  local fCap = mkLiveFoe(200, 0, { captain = true, wcCategory = "captain" })
  local fCas = mkLiveFoe(200, 0, { wc = "troll_net" })
  liveEnts[101] = hBrawl
  liveEnts[102] = hKite
  liveEnts[201] = fCreep
  liveEnts[202] = fBoss
  liveEnts[203] = fCap
  liveEnts[204] = fCas
  liveEnts[301] = bkbAb
  -- Replay Player 910 (brawler at 200u across boss/captain/caster/creep + clustered + hold)
  local brawlTargets = { 202, 203, 204, 201, 201, 201, 201, 201 }
  for i, tid in ipairs(brawlTargets) do
   liveClock = liveClock + 0.5
   liveFoes = (i == 5) and { fCreep, mkLiveFoe(220, 40, { wc = "wolf" }) } or { liveEnts[tid] }
   capturedOrderFilter(nil, { issuer_player_id_const = 910, order_type = DOTA_UNIT_ORDER_ATTACK_TARGET, units = { [0] = 101 }, entindex_target = tid })
  end
  liveClock = liveClock + 0.5
  liveFoes = { fCreep }
  capturedOrderFilter(nil, { issuer_player_id_const = 910, order_type = DOTA_UNIT_ORDER_HOLD_POSITION, units = { [0] = 101 } })
  -- Replay Player 911 (kiter moving away at 650u + low-HP retreat & BKB cast)
  local fFar = mkLiveFoe(650, 0, { wc = "wolf" })
  liveFoes = { fFar }
  for i = 1, 6 do
   liveClock = liveClock + 0.5
   hKite._hp = 900
   capturedOrderFilter(nil, { issuer_player_id_const = 911, order_type = DOTA_UNIT_ORDER_MOVE_TO_POSITION, units = { [0] = 102 }, position_x = -260, position_y = 0 })
  end
  for i = 1, 4 do
   liveClock = liveClock + 0.5
   hKite._hp = 250 -- < 0.35 -> low_hp context
   capturedOrderFilter(nil, { issuer_player_id_const = 911, order_type = DOTA_UNIT_ORDER_MOVE_TO_POSITION, units = { [0] = 102 }, position_x = -260, position_y = 0 })
  end
  for i = 1, 4 do
   liveClock = liveClock + 0.5
   hKite._hp = 250
   capturedOrderFilter(nil, { issuer_player_id_const = 911, order_type = DOTA_UNIT_ORDER_CAST_NO_TARGET, units = { [0] = 102 }, entindex_ability = 301 })
  end
  local sumBrawl = Profiler.shared:getSummary(910)
  local sumKite = Profiler.shared:getSummary(911)
  assert(sumBrawl and sumKite, "Live order streams must populate Profiler summaries for both players")
  assert(math.abs(sumBrawl.preferredRange - 200) <= 25, "Brawler stream preferredRange should stay near 200u (got " .. tostring(sumBrawl.preferredRange) .. ")")
  assert(math.abs(sumKite.preferredRange - 650) <= 25, "Kiter stream preferredRange should reflect 650u (got " .. tostring(sumKite.preferredRange) .. ")")
  assert(sumBrawl.targetKindCounts.boss >= 1 and sumBrawl.targetKindCounts.captain >= 1 and sumBrawl.targetKindCounts.caster >= 1 and sumBrawl.targetKindCounts.creep >= 1, "Brawler stream must record boss/captain/caster/creep targetKindCounts")
  assert(Profiler.shared.profiles[910].coarseCounts.clustered ~= nil, "2+ nearby foes must classify as coarseCtx='clustered'")
  assert(Profiler.shared.profiles[911].coarseCounts.low_hp ~= nil and (Profiler.shared.profiles[911].coarseCounts.low_hp.retreat_low_hp or 0) > 0, "Low-HP move away must classify as coarseCtx='low_hp' & retreat_low_hp")
  assert((Profiler.shared.profiles[911].coarseCounts.low_hp.cast_defensive or 0) > 0, "Low-HP BKB cast must classify as cast_defensive in low_hp context")
  local liveActBrawl = Mirror.scoreActions({ id = "lb", profilePlayerId = 910, hpPct = 80 }, { time = 220, targetDist = 320, hasDamageReady = true, hasControlReady = true, hasDefensiveReady = true }, Profiler.shared, {})
  local liveActKite = Mirror.scoreActions({ id = "lk", profilePlayerId = 911, hpPct = 80 }, { time = 220, targetDist = 320, hasDamageReady = true, hasControlReady = true, hasDefensiveReady = true }, Profiler.shared, {})
  assert(liveActBrawl == "engage_melee" and liveActKite == "kite_range", "Live order-stream profiles must drive divergent Mirror actions (brawler=" .. tostring(liveActBrawl) .. ", kiter=" .. tostring(liveActKite) .. ")")
 end)
 Profiler.shared:reset(910)
 Profiler.shared:reset(911)
 rawset(_G, "EntIndexToHScript", svEntIdx)
 rawset(_G, "FindUnitsInRadius", svFind)
 rawset(_G, "LinkLuaModifier", svLink)
 rawset(_G, "GameRules", svGR)
 package.loaded["winter.roster"] = svRoster
 for _, nm in ipairs(orderConstNames) do rawset(_G, nm, svOrderConsts[nm]) end
 assert(okTest3, errTest3)

 -- 15. Track 3G Test 4: Observer Telemetry Loop -> AIDirector Spawn/Target Decisions
 local wsTel = WorldState.new({ timeFn = function() return 40 end })
 wsTel.observer:registerSemanticProvider("bounty_hook", function(ent)
  if ent and ent.isHighBounty then return true end
 end)
 wsTel.observer:registerSemanticProvider("highBounty", function(ent)
  if ent and ent.isHighBounty then return true end
 end)
 local heroA = mkEnt(801, { x = 0, y = 0, z = 0 }, goodTeam, { unitName = "npc_dota_hero_sven", hp = 900, maxHp = 1000, hearts = 3 })
 local heroB = mkEnt(802, { x = 1800, y = 0, z = 0 }, goodTeam, { unitName = "npc_dota_hero_bounty_hunter", hp = 950, maxHp = 1000, hearts = 3, isHighBounty = true })
 wsTel:registerSemanticProvider("voidDebt", function(ent) if ent == heroA then return true end end)
 local snapTel0 = wsTel:getSnapshot({ team = { [0] = heroA, [1] = heroB }, foes = {}, pending = {}, encounter = { active = true, kind = "normal", elapsed = 20, remaining = 100 } }, true)
 wsTel:recordTargetSwitch()
 -- Verify targetSwitch updates cached snapshot counter without stale read (before heal/CC invalidate cache)
 assert(snapTel0.telemetry.counters.targetSwitches == 1, "recordTargetSwitch must keep cached telemetry counter fresh")
 wsTel:recordHeroHeal(801, 200)
 wsTel:recordHeroCC(801, 2.0)
 local snapTel1 = wsTel:getSnapshot({ team = { [0] = heroA, [1] = heroB }, foes = {}, pending = {}, encounter = { active = true, kind = "normal", elapsed = 20, remaining = 100 } }, true)
 assert(snapTel1.telemetry.counters.heals == 1 and snapTel1.telemetry.counters.ccEvents == 1 and snapTel1.telemetry.counters.targetSwitches == 1, "Observer counters must flow into WorldState telemetry")
 assert(snapTel1.telemetry.heroSemantics[1] and snapTel1.telemetry.heroSemantics[1].highBounty == true, "Observer semantic provider must populate telemetry.heroSemantics")
 local lpIso = Observer.localPerception(snapTel1, { pos = { x = 100, y = 0, z = 0 } }, 2000)
 assert(lpIso.heroSemantics == nil and lpIso.counters == nil, "localPerception must never leak telemetry counters or heroSemantics")
 -- Prove heals/CC/targetSwitches/perHeroIntensity steer AIDirector deterministically
 local function runDirDecision(telPatch, heroesList)
  local d = AIDirector.new({ cfg = { decisionCadence = 0 } })
  d.rng = { weightedPick = function(_, items, fn)
   local best, bestS = items[1], -1e9
   for _, it in ipairs(items) do
    local s = fn(it)
    if s > bestS then bestS = s best = it end
   end
   return best
  end }
  d:forcePacingState(AIDirector.STATES.RISE, 10)
  d.lastWaveAt = 0
  local mgrStub = { queueGroup = function() end, scheduleCaptain = function() end, director = { recordDecision = function() end } }
  local ctxStub = { manager = mgrStub, definition = { id = "t", kind = "normal", pool = { "wolf" }, startCount = 4, reinforce = 4, cap = 30 }, state = { wave = 1 }, participants = 2 }
  local w = {
   time = 30, heroCount = 2, enemyCount = 4, pendingCount = 0, hazards = {},
   encounter = { active = true, kind = "normal", elapsed = 25, remaining = 100, captainSpawned = false },
   heroes = heroesList or {},
   telemetry = telPatch,
  }
  d:onTick(ctxStub, w, 0.5)
  return d, d.decisionLog[#d.decisionLog]
 end
 local _, logHighHeal = runDirDecision({ intensity = 0.35, upcomingThreat = 0.2, teamReserve = 0.85, counters = { heals = 12, ccEvents = 0, targetSwitches = 0 }, perHeroIntensity = { [0] = 0.2, [1] = 0.2 } })
 local _, logHighCC = runDirDecision({ intensity = 0.35, upcomingThreat = 0.2, teamReserve = 0.85, counters = { heals = 0, ccEvents = 10, targetSwitches = 0 }, perHeroIntensity = { [0] = 0.2, [1] = 0.2 } })
 local _, logHighSwitch = runDirDecision({ intensity = 0.35, upcomingThreat = 0.2, teamReserve = 0.85, counters = { heals = 0, ccEvents = 0, targetSwitches = 16 }, perHeroIntensity = { [0] = 0.2, [1] = 0.2 } })
 assert(logHighHeal.effectiveIntensity > logHighCC.effectiveIntensity, "High heals must raise effectiveIntensity relative to high CC")
 assert(logHighHeal.chosen == "REINFORCE_PRESSURE", "High heals should bias Director toward REINFORCE_PRESSURE (got " .. tostring(logHighHeal.chosen) .. ")")
 assert(logHighCC.chosen ~= "REINFORCE_PRESSURE", "High CC should pull Director off REINFORCE_PRESSURE (got " .. tostring(logHighCC.chosen) .. ")")
 assert(logHighSwitch.chosen == "REINFORCE_FLANK", "High targetSwitches should bias Director toward REINFORCE_FLANK (got " .. tostring(logHighSwitch.chosen) .. ")")
 -- Per-hero overload protection: hero 0 (voidDebt, intensity 0.90) skipped in favor of hero 1 (highBounty via observer heroSemantics, intensity 0.15)
 local dirHint = AIDirector.new({ cfg = { decisionCadence = 0 } })
 dirHint.rng = { weightedPick = function(_, items)
  for _, it in ipairs(items) do if it.candidate.id == "COOPERATION_TARGET_HINT" then return it end end
  return items[1]
 end }
 dirHint:forcePacingState(AIDirector.STATES.RISE, 10)
 local hintWorld = {
  time = 30, heroCount = 2, enemyCount = 4, pendingCount = 0, hazards = {},
  encounter = { active = true, kind = "normal", elapsed = 25, remaining = 100 },
  heroes = {
   { playerId = 0, entity = heroA, alive = true, pos = { x = 0, y = 0, z = 0 }, nearestAllyDistance = 1800, semantics = { voidDebt = true } },
   { playerId = 1, entity = heroB, alive = true, pos = { x = 1800, y = 0, z = 0 }, nearestAllyDistance = 1800, semantics = {} },
  },
  telemetry = {
   intensity = 0.5, upcomingThreat = 0.2, teamReserve = 0.7,
   perHeroIntensity = { [0] = 0.90, [1] = 0.15 },
   heroSemantics = { [1] = { highBounty = true } },
   counters = { heals = 0, ccEvents = 0, targetSwitches = 0 },
  },
 }
 dirHint:onTick({ manager = { director = { recordDecision = function() end } }, definition = { id = "t", kind = "normal", cap = 30 } }, hintWorld, 0.5)
 assert(dirHint.targetHints.cooperation and dirHint.targetHints.cooperation.heroEntity == heroB, "Director must skip overloaded heroA (0.90) and hint heroB (0.15, highBounty)")
 assert(dirHint.decisionLog[#dirHint.decisionLog].hintSkippedOverloaded == true, "Decision log must flag hintSkippedOverloaded")
 -- If hinted hero later spikes above overload threshold, selectTarget immediately dials back focus
 hintWorld.telemetry.perHeroIntensity[1] = 0.92
 assert(dirHint:selectTarget(thiefHazard, { heroA, heroB }, {}, hintWorld) == nil, "selectTarget must dial back focus when hinted hero spikes overloaded")

 -- 16. Track 3G Test 5: BossAI Formation Adaptation (clustered vs spread/ranged vs melee)
 local taggedPatterns = {
  { id = "aoe_cluster", priority = 1.0, prefersCluster = true },
  { id = "snipe_ranged", priority = 1.0, prefersRanged = true },
  { id = "cleave_melee", priority = 1.0, prefersMelee = true },
 }
 local function countFormationPicks(heroesSnap, bossPos)
  RNG.setSeed(777111)
  local b = BossAI.new({ rng = RNG.stream("boss_form_test") })
  local counts = { aoe_cluster = 0, snipe_ranged = 0, cleave_melee = 0 }
  local bossEnt = { pos = bossPos }
  for i = 1, 200 do
   b.history = {}
   b.lastCastAt = {}
   local pickId = b:selectAttack({ id = "boss_fmt", phase = "p1", entity = bossEnt }, taggedPatterns, {}, { time = 10 + i * 2, heroes = heroesSnap, hazards = {} })
   if pickId then counts[pickId] = (counts[pickId] or 0) + 1 end
  end
  return counts
 end
 local cCluster = countFormationPicks({
  { playerId = 0, entity = heroA, alive = true, pos = { x = 450, y = 0, z = 0 }, nearestAllyDistance = 120 },
  { playerId = 1, entity = heroB, alive = true, pos = { x = 450, y = 120, z = 0 }, nearestAllyDistance = 120 },
  { playerId = 2, entity = heroNear, alive = true, pos = { x = 520, y = 60, z = 0 }, nearestAllyDistance = 90 },
 }, { x = 0, y = 0, z = 0 })
 local cSpread = countFormationPicks({
  { playerId = 0, entity = heroA, alive = true, pos = { x = 800, y = 0, z = 0 }, nearestAllyDistance = 1200 },
  { playerId = 1, entity = heroB, alive = true, pos = { x = -800, y = 0, z = 0 }, nearestAllyDistance = 1200 },
  { playerId = 2, entity = heroNear, alive = true, pos = { x = 0, y = 800, z = 0 }, nearestAllyDistance = 1130 },
 }, { x = 0, y = 0, z = 0 })
 local cMelee = countFormationPicks({
  { playerId = 0, entity = heroA, alive = true, pos = { x = 220, y = 0, z = 0 }, nearestAllyDistance = 440 },
  { playerId = 1, entity = heroB, alive = true, pos = { x = -220, y = 0, z = 0 }, nearestAllyDistance = 440 },
  { playerId = 2, entity = heroNear, alive = true, pos = { x = 0, y = 220, z = 0 }, nearestAllyDistance = 311 },
 }, { x = 0, y = 0, z = 0 })
 assert(cCluster.aoe_cluster > cCluster.snipe_ranged and cCluster.aoe_cluster > cCluster.cleave_melee, "Clustered formation must favor aoe_cluster (cluster=" .. cCluster.aoe_cluster .. ", ranged=" .. cCluster.snipe_ranged .. ", melee=" .. cCluster.cleave_melee .. ")")
 assert(cSpread.snipe_ranged > cSpread.aoe_cluster and cSpread.snipe_ranged > cSpread.cleave_melee, "Spread/ranged formation must favor snipe_ranged (cluster=" .. cSpread.aoe_cluster .. ", ranged=" .. cSpread.snipe_ranged .. ", melee=" .. cSpread.cleave_melee .. ")")
 assert(cMelee.cleave_melee > cMelee.aoe_cluster and cMelee.cleave_melee > cMelee.snipe_ranged, "Melee formation must favor cleave_melee (cluster=" .. cMelee.aoe_cluster .. ", ranged=" .. cMelee.snipe_ranged .. ", melee=" .. cMelee.cleave_melee .. ")")

 -- 17. RT Part 2 MAJOR #1 regression: getPosSafe must accept live Source 2 userdata Vectors identically to tables
 assert(type(newproxy) == "function", "LuaJIT/Lua 5.1 newproxy required to test userdata Vector positions")
 local function mkUserdataVec(x, y, z)
  local u = newproxy(true)
  local mt = getmetatable(u)
  local data = { x = x, y = y, z = z or 0 }
  mt.__index = data
  return u
 end
 local svEntIdxU = rawget(_G, "EntIndexToHScript")
 local svFindU = rawget(_G, "FindUnitsInRadius")
 local svLinkU = rawget(_G, "LinkLuaModifier")
 local svGRU = rawget(_G, "GameRules")
 local svRosterU = package.loaded["winter.roster"]
 local svOrderConstsU = {}
 for i, nm in ipairs(orderConstNames) do
  svOrderConstsU[nm] = rawget(_G, nm)
  _G[nm] = i * 10
 end
 local uClock = 500.0
 local uEnts, uFoes, uOrderFilter = {}, {}, nil
 _G.EntIndexToHScript = function(idx) return uEnts[idx] end
 _G.FindUnitsInRadius = function() return uFoes end
 _G.LinkLuaModifier = function() end
 _G.GameRules = { GetGameTime = function() return uClock end }
 package.loaded["winter.roster"] = { bossOrder = function() return false end, steer = function() return false end }
 local okUd, errUd = pcall(function()
  local secMod = require("winter.second")
  secMod.init({ SetExecuteOrderFilter = function(_, fn) uOrderFilter = fn end })
  Profiler.shared:reset(920)
  Profiler.shared:reset(921)
  local function mkUdHero(idx, x, y, hp, maxHp)
   local uv = mkUserdataVec(x, y, 0)
   assert(type(uv) == "userdata", "Expected userdata Vector")
   return {
    pos = uv,
    _hp = hp, _maxHp = maxHp,
    IsNull = function() return false end,
    IsAlive = function() return true end,
    IsRealHero = function() return true end,
    IsRangedAttacker = function() return false end,
    HasModifier = function() return false end,
    FindModifierByName = function() return nil end,
    GetHealth = function(s) return s._hp end,
    GetMaxHealth = function(s) return s._maxHp end,
    GetAbsOrigin = function(s) return s.pos end,
    GetTeamNumber = function() return goodTeam end,
    GetUnitName = function() return "npc_dota_hero_sven" end,
   }
  end
  local function mkUdFoe(x, y, flags)
   local f = { pos = mkUserdataVec(x, y, 0) }
   for k, v in pairs(flags or {}) do f[k] = v end
   function f:IsNull() return false end
   function f:IsAlive() return true end
   function f:GetAbsOrigin() return self.pos end
   return f
  end
  local hUdBrawl = mkUdHero(401, 0, 0, 900, 1000)
  local hUdKite = mkUdHero(402, 0, 0, 900, 1000)
  local fUdBoss = mkUdFoe(200, 0, { boss = true, wcCategory = "boss" })
  local fUdFar = mkUdFoe(650, 0, { wc = "wolf" })
  uEnts[401] = hUdBrawl
  uEnts[402] = hUdKite
  uEnts[501] = fUdBoss
  uFoes = { fUdBoss }
  for i = 1, 6 do
   uClock = uClock + 0.5
   uOrderFilter(nil, { issuer_player_id_const = 920, order_type = DOTA_UNIT_ORDER_ATTACK_TARGET, units = { [0] = 401 }, entindex_target = 501 })
  end
  uFoes = { fUdFar }
  for i = 1, 6 do
   uClock = uClock + 0.5
   uOrderFilter(nil, { issuer_player_id_const = 921, order_type = DOTA_UNIT_ORDER_MOVE_TO_POSITION, units = { [0] = 402 }, position_x = -260, position_y = 0 })
  end
  local sUdBrawl = Profiler.shared:getSummary(920)
  local sUdKite = Profiler.shared:getSummary(921)
  assert(sUdBrawl and sUdKite, "Userdata Vector order streams must populate Profiler summaries")
  assert(math.abs(sUdBrawl.preferredRange - 200) <= 25, "Userdata brawler preferredRange must be near 200u (got " .. tostring(sUdBrawl.preferredRange) .. ")")
  assert(math.abs(sUdKite.preferredRange - 650) <= 25, "Userdata kiter preferredRange must be near 650u (got " .. tostring(sUdKite.preferredRange) .. ")")
  assert((sUdBrawl.targetKindCounts.boss or 0) >= 1, "Userdata brawler stream must classify boss target")
  assert(Mirror.scoreActions({ id = "ub", profilePlayerId = 920, hpPct = 80 }, { time = 520, targetDist = 320, hasDamageReady = true, hasControlReady = true, hasDefensiveReady = true }, Profiler.shared, {}) == "engage_melee", "Userdata brawler profile must select engage_melee")
  assert(Mirror.scoreActions({ id = "uk", profilePlayerId = 921, hpPct = 80 }, { time = 520, targetDist = 320, hasDamageReady = true, hasControlReady = true, hasDefensiveReady = true }, Profiler.shared, {}) == "kite_range", "Userdata kiter profile must select kite_range")
 end)
 Profiler.shared:reset(920)
 Profiler.shared:reset(921)
 rawset(_G, "EntIndexToHScript", svEntIdxU)
 rawset(_G, "FindUnitsInRadius", svFindU)
 rawset(_G, "LinkLuaModifier", svLinkU)
 rawset(_G, "GameRules", svGRU)
 package.loaded["winter.roster"] = svRosterU
 for _, nm in ipairs(orderConstNames) do rawset(_G, nm, svOrderConstsU[nm]) end
 assert(okUd, errUd)

 print("[WC] AI systems pure-Lua self-tests passed")
end
