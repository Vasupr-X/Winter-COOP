local ArenaCfg = require("winter.arena_cfg")

local Run = {}

-- Legacy 2-trial fallback retained for backward compatibility with Run.test() and quick tests.
Run.trials = {
 { title = "Волчья стая", kind = "wolf", pool = { "wolf", "vhoul", "alpha", "wolf", "vhoul" }, captain = "blood", base = 3, extra = 2, ice = 0, useActDensity = true },
 { title = "Духи зимней ночи", kind = "ghost", pool = { "ghost", "ghost", "wraith" }, captain = "prophet", base = 3, extra = 2, ice = 0, useActDensity = true },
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
 safeRadius = 880, -- legacy/Enigma BH clamp radius; use Run.getCourtSafeRadius() for ArenaCfg.combat.safeRadius (1700 on inner_3840, 2200 on inner_5280, 1800/2800 legacy)
}

function Run.getArenaConfig()
 return ArenaCfg.active()
end

function Run.getCourtHalf()
 local prof = ArenaCfg.active()
 return (prof.map and prof.map.courtHalf) or 1920
end

function Run.getCourtLimit(margin)
 return ArenaCfg.courtLimit(margin)
end

function Run.clampPointToCourt(center, pos, margin)
 return ArenaCfg.clampPointToCourt(center, pos, margin)
end

function Run.getCourtSafeRadius()
 local prof = ArenaCfg.active()
 return (prof.combat and prof.combat.safeRadius) or 1700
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
 return (prof.combat and prof.combat.duelArenaOffsetX) or 1050
end

local function isFiniteNumber(v)
 return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function Run.hearts(s, id)
 local v = s and s.lives and s.lives[id]
 if v == nil or not isFiniteNumber(v) then return Run.config.hearts end
 return v
end

function Run.setHearts(s, id, value)
 if not s or id == nil then return Run.config.hearts end
 s.lives = s.lives or {}
 local n = tonumber(value)
 if not isFiniteNumber(n) then n = Run.config.hearts end
 local v = math.max(0, math.min(Run.config.maxHearts, math.floor(n)))
 s.lives[id] = v
 if v > 0 and s.zeroHeartPlayers then
  s.zeroHeartPlayers[id] = nil
 end
 s.revision = (s.revision or 0) + 1
 return v
end

function Run.addHeart(s, id, delta)
 local d = (delta == nil) and 1 or tonumber(delta)
 if not isFiniteNumber(d) then d = 0 end
 return Run.setHearts(s, id, Run.hearts(s, id) + d)
end

function Run.new()
 return {
  phase = "prepare",
  round = 1,
  act = 1,
  stageIndex = 1,
  normalCount = 0,
  wipes = 0,
  fightHeroDeaths = 0,
  revision = 0,
  lives = {},
  waiting = {},
  dead = {},
  zeroHeartPlayers = {},
  starsHistory = {},
  lastStars = 0,
 }
end

function Run.resetFightDeaths(s)
 if not s then return end
 s.fightHeroDeaths = 0
end

function Run.isNoDeathFight(s)
 return s ~= nil and (s.fightHeroDeaths or 0) == 0
end

function Run.down(s, id, t)
 if not s or id == nil or s.phase == "won" or s.phase == "lost" then return end
 s.dead = s.dead or {}
 s.lives = s.lives or {}
 s.waiting = s.waiting or {}
 s.zeroHeartPlayers = s.zeroHeartPlayers or {}
 if s.dead[id] then return end
 s.dead[id] = true
 s.fightHeroDeaths = (s.fightHeroDeaths or 0) + 1
 local current = Run.hearts(s, id)
 if current > 0 then
  s.lives[id] = current - 1
  local nowT = isFiniteNumber(tonumber(t)) and tonumber(t) or 0
  s.waiting[id] = nowT + Run.config.revive
 else
  s.zeroHeartPlayers[id] = true
 end
end

function Run.up(s, id)
 if not s or id == nil then return end
 if s.dead then s.dead[id] = nil end
 if s.waiting then s.waiting[id] = nil end
end

function Run.wipe(s, count)
 if not s then return false end
 return count == 0 and not next(s.waiting or {})
end

-- R6 §1.5: First wipe rescues the team and advances past the failed wave with 0 stars; second wipe is defeat.
function Run.handleWipe(s, teamIds)
 if not s then return false, "invalid_state" end
 if s.phase == "won" or s.phase == "lost" then return false, "run_terminal" end
 s.wipes = (s.wipes or 0) + 1
 if s.wipes >= (Run.config.maxWipes or 2) then
  s.phase = "lost"
  s.revision = (s.revision or 0) + 1
  return false, "second_wipe_defeat"
 end
 s.dead = {}
 s.waiting = {}
 s.lives = s.lives or {}
 s.zeroHeartPlayers = s.zeroHeartPlayers or {}
 for _, id in ipairs(teamIds or {}) do
  if Run.hearts(s, id) <= 0 then
   s.lives[id] = 1
   s.zeroHeartPlayers[id] = nil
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
 if not s then return 0 end
 local n = tonumber(stars)
 if not isFiniteNumber(n) then n = 0 end
 stars = math.max(0, math.min(3, math.floor(n)))
 s.lastStars = stars
 s.starsHistory = s.starsHistory or {}
 s.starsHistory[#s.starsHistory + 1] = stars
 return stars
end

function Run.advance(s, t)
 if not s or s.phase == "won" or s.phase == "lost" then return end
 s.round = (s.round or 1) + 1
 if not Run.trials[s.round] then
  s.phase = "won"
 else
  s.phase = "rest"
  local nowT = isFiniteNumber(tonumber(t)) and tonumber(t) or 0
  s.untilTime = nowT + Run.config.rest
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
 assert(rescued and reason1 == "first_wipe_recovery" and Run.hearts(s, 0) == 1 and not s.zeroHeartPlayers[0])
 local rescued2, reason2 = Run.handleWipe(s, { 0, 1 })
 assert(not rescued2 and reason2 == "second_wipe_defeat" and s.phase == "lost")
 -- Terminal-state guards on Run.down and Run.handleWipe
 local revLost = s.revision
 Run.down(s, 1, 99)
 assert(not s.dead[1], "Run.down must be no-op in terminal lost phase")
 local rTerm, reasonTerm = Run.handleWipe(s, { 0, 1 })
 assert(not rTerm and reasonTerm == "run_terminal" and s.phase == "lost" and s.revision == revLost)
 -- R8 02_PROGRESSION.md §2.4: team no-death fight tracking
 s = Run.new()
 assert(Run.isNoDeathFight(s), "fresh run must start with 0 fight hero deaths")
 Run.down(s, 0, 10)
 Run.up(s, 0)
 assert(not Run.isNoDeathFight(s) and s.fightHeroDeaths == 1, "revived hero death still voids no-death bonus")
 Run.resetFightDeaths(s)
 assert(Run.isNoDeathFight(s), "resetFightDeaths restores no-death eligibility for next fight")
 -- Legacy advance assertions
 s = Run.new()
 Run.advance(s, 10)
 assert(s.round == 2 and s.phase == "rest" and s.untilTime == 10 + Run.config.rest)
 Run.advance(s, 21)
 assert(s.phase == "won")
 local rWon, reasonWon = Run.handleWipe(s, { 0, 1 })
 assert(not rWon and reasonWon == "run_terminal" and s.phase == "won")
end

return Run
