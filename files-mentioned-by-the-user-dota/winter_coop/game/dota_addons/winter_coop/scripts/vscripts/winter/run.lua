local ArenaCfg = require("winter.arena_cfg")

local Run = {}

-- Legacy 2-trial fallback retained for backward compatibility with Run.test() and quick tests.
Run.trials = {
 { title = "Волчья стая", kind = "wolf", pool = { "wolf", "vhoul", "alpha", "wolf", "vhoul" }, captain = "blood", base = 3, extra = 2, ice = 0 },
 { title = "Духи зимней ночи", kind = "ghost", pool = { "ghost", "ghost", "wraith" }, captain = "prophet", base = 3, extra = 2, ice = 0 },
}

-- R6 3-Act campaign template (12 combat/event milestones + mandatory Act II Duel Tournament).
Run.acts = {
 { act = 1, stages = { "normal_1", "normal_2", "normal_3", "boss_1", "minigame_1" } },
 { act = 2, stages = { "normal_4", "normal_5", "normal_6", "boss_2", "duels" } },
 { act = 3, stages = { "normal_7", "normal_8", "normal_9", "final_mirror" } },
}

Run.config = {
 hearts = 3,
 maxHearts = 5,
 maxWipes = 2, -- R6 §1.5: 1st wipe rescues team, 2nd wipe ends the run
 revive = 4,
 reward = 350, -- legacy fallback; full R6 uses winter/economy.lua 600g->45k curve
 rest = 40,
 level = 18,
 hp = 100,
 warning = 2,
 start = 10,
 reinforce = 4,
 prepare = 12,
 duration = 180,
 interval = 12,
 minInterval = 8,
 cap = 64,
 safeRadius = 880, -- legacy/Enigma BH clamp radius; use Run.getCourtSafeRadius() for ArenaCfg.combat.safeRadius (2200 on inner_5280, 1800/2800 legacy)
}

function Run.getArenaConfig()
 return ArenaCfg.active()
end

function Run.getCourtHalf()
 local prof = ArenaCfg.active()
 return (prof.map and prof.map.courtHalf) or 2640
end

function Run.getCourtLimit(margin)
 return ArenaCfg.courtLimit(margin)
end

function Run.clampPointToCourt(center, pos, margin)
 return ArenaCfg.clampPointToCourt(center, pos, margin)
end

function Run.getCourtSafeRadius()
 local prof = ArenaCfg.active()
 return (prof.combat and prof.combat.safeRadius) or 2200
end

function Run.getSafeRadius()
 local prof = ArenaCfg.active()
 if prof.id == "current_6000" then
  return Run.config.safeRadius
 end
 return math.floor(Run.config.safeRadius * (prof.scaleFactor or 1.0) + 0.5)
end

function Run.getRoomCoords(roomId)
 local rooms = ArenaCfg.active().rooms or {}
 if roomId then return rooms[roomId] end
 return rooms
end

function Run.getDuelArenaOffsetX()
 local prof = ArenaCfg.active()
 return (prof.combat and prof.combat.duelArenaOffsetX) or 1400
end

function Run.hearts(s, id)
 return s.lives[id] ~= nil and s.lives[id] or Run.config.hearts
end

function Run.setHearts(s, id, value)
 local v = math.max(0, math.min(Run.config.maxHearts, math.floor(tonumber(value) or Run.config.hearts)))
 s.lives[id] = v
 s.revision = (s.revision or 0) + 1
 return v
end

function Run.addHeart(s, id, delta)
 return Run.setHearts(s, id, Run.hearts(s, id) + (delta or 1))
end

function Run.new()
 return {
  phase = "prepare",
  round = 1,
  act = 1,
  stageIndex = 1,
  normalCount = 0,
  wipes = 0,
  lives = {},
  waiting = {},
  dead = {},
  zeroHeartPlayers = {},
  starsHistory = {},
  lastStars = 0,
 }
end

function Run.down(s, id, t)
 if s.dead[id] then return end
 s.dead[id] = true
 local current = Run.hearts(s, id)
 if current > 0 then
  s.lives[id] = current - 1
  s.waiting[id] = t + Run.config.revive
 else
  s.zeroHeartPlayers[id] = true
 end
end

function Run.up(s, id)
 s.dead[id] = nil
 s.waiting[id] = nil
end

function Run.wipe(s, count)
 return count == 0 and not next(s.waiting)
end

-- R6 §1.5: First wipe rescues the team and advances past the failed wave with 0 stars; second wipe is defeat.
function Run.handleWipe(s, teamIds)
 s.wipes = (s.wipes or 0) + 1
 if s.wipes >= (Run.config.maxWipes or 2) then
  s.phase = "lost"
  return false, "second_wipe_defeat"
 end
 s.dead = {}
 s.waiting = {}
 for _, id in ipairs(teamIds or {}) do
  if Run.hearts(s, id) <= 0 then
   s.lives[id] = 1
  end
 end
 s.lastStars = 0
 s.revision = (s.revision or 0) + 1
 return true, "first_wipe_recovery"
end

-- R6 §4.6: Player with 0 hearts receives 0% gold from the fight rewards.
function Run.goldMultiplierFor(s, id)
 if Run.hearts(s, id) <= 0 then return 0 end
 return 1
end

function Run.recordStars(s, stars)
 stars = math.max(0, math.min(3, math.floor(tonumber(stars) or 0)))
 s.lastStars = stars
 s.starsHistory = s.starsHistory or {}
 s.starsHistory[#s.starsHistory + 1] = stars
 return stars
end

function Run.advance(s, t)
 s.round = s.round + 1
 if not Run.trials[s.round] then
  s.phase = "won"
 else
  s.phase = "rest"
  s.untilTime = t + Run.config.rest
 end
end

function Run.test()
 local s = Run.new()
 for id = 0, 3 do Run.down(s, id, 0) Run.down(s, id, 1) end
 assert(Run.hearts(s, 3) == Run.config.hearts - 1 and s.waiting[3] and not Run.wipe(s, 0))
 for i = 1, Run.config.hearts do Run.up(s, 0) Run.down(s, 0, i * 6) end
 assert(not s.waiting[0] and s.waiting[1] and Run.hearts(s, 0) == 0)
 assert(Run.goldMultiplierFor(s, 0) == 0 and Run.goldMultiplierFor(s, 1) == 1)
 -- Test R6 1st wipe rescue vs 2nd wipe defeat
 local rescued, reason1 = Run.handleWipe(s, { 0, 1 })
 assert(rescued and reason1 == "first_wipe_recovery" and Run.hearts(s, 0) == 1)
 local rescued2, reason2 = Run.handleWipe(s, { 0, 1 })
 assert(not rescued2 and reason2 == "second_wipe_defeat" and s.phase == "lost")
 -- Legacy advance assertions
 s = Run.new()
 Run.advance(s, 10)
 assert(s.round == 2 and s.phase == "rest" and s.untilTime == 10 + Run.config.rest)
 Run.advance(s, 21)
 assert(s.phase == "won")
end

return Run
