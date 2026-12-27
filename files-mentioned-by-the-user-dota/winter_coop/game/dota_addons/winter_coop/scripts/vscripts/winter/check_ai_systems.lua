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

 print("[WC] AI systems pure-Lua self-tests passed")
end
