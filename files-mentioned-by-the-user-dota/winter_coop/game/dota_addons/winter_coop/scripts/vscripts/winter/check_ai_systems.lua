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

 print("[WC] AI systems pure-Lua self-tests passed")
end
