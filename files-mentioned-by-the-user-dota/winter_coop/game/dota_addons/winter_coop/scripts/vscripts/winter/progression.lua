-- R6 3-Act Campaign Progression Orchestrator.
-- Connects Acts I-III (9 normal encounters, 2 regular bosses, Act I mini-game,
-- Act II Mandatory 3-Round Duel Tournament, Final Mirror Copies Boss),
-- Economy fight budgets, Rest NPC scheduling, and 1st-wipe rescue vs 2nd-wipe defeat.
local RNG = require("winter.rng")
local Economy = require("winter.economy")
local NPCs = require("winter.npcs")
local CommonGifts = require("winter.common_gifts")
local Duels = require("winter.duels")
local Trace = require("winter.trace")

local Progression = {}

Progression.NORMAL_POOL = {
 "wolf", "ghost", "mechanical", "bears", "trolls", "stone", "winged", "forest", "walrus",
}

Progression.REGULAR_BOSS_POOL = {
 "ogre_duo", "treant", "boss_elder_titan", "boss_ancient_apparition",
 "boss_jakiro", "boss_enigma", "boss_razor",
}

Progression.FINAL_BOSS_ID = "boss_mirror_copies"

function Progression.isFinalBossStage(stage)
 if not stage then return false end
 return stage.kind == "final_boss" or stage.encounterId == Progression.FINAL_BOSS_ID
end

function Progression.validateRegistryPool(Registry)
 Registry = Registry or require("winter.encounters.registry")
 if not Registry or type(Registry.get) ~= "function" then
  return false, { "registry_invalid" }
 end
 local missing = {}
 local seen = {}
 local function check(id)
  if not seen[id] then
   seen[id] = true
   if not Registry.get(id) then
    missing[#missing + 1] = id
   end
  end
 end
 for _, id in ipairs(Progression.NORMAL_POOL) do check(id) end
 for _, id in ipairs(Progression.REGULAR_BOSS_POOL) do check(id) end
 check(Progression.FINAL_BOSS_ID)
 if #missing > 0 then
  return false, missing
 end
 return true, nil
end

local function isFiniteNumber(v)
 return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

Progression.state = {
 active = false,
 failed = false,
 act = 1,
 stageIndex = 1,
 fightIndex = 0, -- 1..11 pre-final fights for Economy.CFG.fightBudgets
 normalIndex = 0, -- 1..9 normal encounters for Rest NPC schedule
 finalRetryUsed = false,
 stages = {},
}

function Progression.buildCampaign(rng)
 rng = rng or RNG.stream("director")
 local normals = rng:shuffle(Progression.NORMAL_POOL)
 local bosses = rng:shuffle(Progression.REGULAR_BOSS_POOL)
 assert(type(normals) == "table" and #normals >= 9, "progression requires at least 9 normal encounters")
 assert(type(bosses) == "table" and #bosses >= 2, "progression requires at least 2 regular bosses")
 local stages = {
  -- Act I: 3 normal + Boss 1 + Mini-game (Gift 2 unlock)
  { act = 1, kind = "normal", encounterId = normals[1], fightIndex = 1, normalIndex = 1 },
  { act = 1, kind = "normal", encounterId = normals[2], fightIndex = 2, normalIndex = 2 },
  { act = 1, kind = "normal", encounterId = normals[3], fightIndex = 3, normalIndex = 3 },
  { act = 1, kind = "boss", encounterId = bosses[1], fightIndex = 4 },
  { act = 1, kind = "minigame", encounterId = "act1_minigame", grantsGift = 2 },
  -- Act II: 3 normal + Boss 2 + Mandatory 3-Round Duel Tournament (Gift 3 unlock)
  { act = 2, kind = "normal", encounterId = normals[4], fightIndex = 5, normalIndex = 4 },
  { act = 2, kind = "normal", encounterId = normals[5], fightIndex = 6, normalIndex = 5 },
  { act = 2, kind = "normal", encounterId = normals[6], fightIndex = 7, normalIndex = 6 },
  { act = 2, kind = "boss", encounterId = bosses[2], fightIndex = 8, grantsGift = 3 },
  { act = 2, kind = "duels", encounterId = "act2_duels" },
  -- Act III: 3 normal + Fixed Final Boss (Mirror Copies)
  { act = 3, kind = "normal", encounterId = normals[7], fightIndex = 9, normalIndex = 7 },
  { act = 3, kind = "normal", encounterId = normals[8], fightIndex = 10, normalIndex = 8 },
  { act = 3, kind = "normal", encounterId = normals[9], fightIndex = 11, normalIndex = 9 },
  { act = 3, kind = "final_boss", encounterId = Progression.FINAL_BOSS_ID },
 }
 Progression.state = {
  active = true,
  failed = false,
  act = 1,
  stageIndex = 1,
  fightIndex = 0,
  normalIndex = 0,
  finalRetryUsed = false,
  stages = stages,
 }
 return Progression.state
end

function Progression.currentStage()
 local stages = Progression.state.stages or {}
 return stages[Progression.state.stageIndex]
end

function Progression.advanceStage(stars, killRatio, teamState, failed, opts)
 local st = Progression.currentStage()
 if not st then return nil, "campaign_complete" end
 if not Progression.state.active then
  return nil, Progression.state.failed and "campaign_failed" or "campaign_inactive"
 end
 if failed == true and Progression.isFinalBossStage(st) then
  if Progression.state.finalRetryUsed then
   Progression.state.active = false
   Progression.state.failed = true
   pcall(CommonGifts.clearCombatEffects)
   Trace.log("economy", 1, "STAGE_FINAL_FAILED", "stage=" .. tostring(st.encounterId))
   return nil, "campaign_failed"
  end
  Progression.state.finalRetryUsed = true
  Progression.state.act = st.act
  Progression.state.active = true
  pcall(CommonGifts.clearCombatEffects)
  Trace.log("economy", 1, "STAGE_RETRY_FINAL", "stage=" .. tostring(st.encounterId))
  return st, { payouts = {}, restNpcs = {}, finalWipe = true, retry = true }
 end
 local isFailed = (failed == true)
 local safeStars = isFiniteNumber(tonumber(stars)) and math.max(0, math.min(3, math.floor(tonumber(stars)))) or (isFailed and 0 or 2)
 local safeKillRatio = isFiniteNumber(tonumber(killRatio)) and math.max(0, math.min(1, tonumber(killRatio))) or (isFailed and 0 or 1.0)
 local payouts = {}
 local noDeathBonuses = {}
 local noDeathEligible = false
 if type(opts) == "table" then
  if opts.noDeathBonus ~= nil then
   noDeathEligible = (opts.noDeathBonus == true)
  elseif opts.teamHeroDeaths ~= nil and tonumber(opts.teamHeroDeaths) == 0 then
   noDeathEligible = true
  end
 end
 if st.fightIndex then
  Progression.state.fightIndex = st.fightIndex
  if not isFailed then
   local totalBonus = 0
   for pid, info in pairs(teamState or {}) do
    local rawHearts = type(info) == "table" and tonumber(info.hearts) or nil
    local hearts = isFiniteNumber(rawHearts) and rawHearts or 3
    local gold, breakdown = Economy.computeFightReward(
     st.fightIndex,
     safeStars,
     safeKillRatio,
     hearts,
     CommonGifts.has(pid, "heritage"),
     noDeathEligible
    )
    payouts[pid] = gold
    if breakdown and (breakdown.noDeathBonus or 0) > 0 then
     noDeathBonuses[pid] = breakdown.noDeathBonus
     totalBonus = totalBonus + breakdown.noDeathBonus
    end
   end
   if next(noDeathBonuses) then
    local pct = math.floor(((Economy.CFG.noDeathBonusPct or 0.15) * 100) + 0.5)
    Trace.log("economy", 1, "NO_DEATH_BONUS", "stage=" .. tostring(st.encounterId), "pct=" .. tostring(pct), "total=" .. tostring(totalBonus))
   end
   NPCs.timberOnFightComplete()
  end
 end
 if isFailed then
  -- KB §1.3 / run.lua:156: 1st non-final wipe clears combat effects and advances to rest
  -- with zero fake completion payouts and no Timber/Oracle fight-completion ticks.
  -- (Emergency wipe reward policy remains open in KB §1.3.)
  pcall(CommonGifts.clearCombatEffects)
 else
  -- Opus M5: tick down Oracle buffs after every completed stage (including regular bosses & final boss)
  NPCs.oracleOnFightComplete()
 end
 local restNpcs = {}
 if st.normalIndex then
  Progression.state.normalIndex = st.normalIndex
  restNpcs = NPCs.getRestNpcsForStage(st.normalIndex, st.act)
 end
 Progression.state.stageIndex = Progression.state.stageIndex + 1
 local nextSt = Progression.currentStage()
 if nextSt then
  Progression.state.act = nextSt.act
 else
  Progression.state.active = false
 end
 Trace.log("economy", 1, isFailed and "STAGE_WIPE_ADVANCE" or "STAGE_ADVANCE", "done=" .. tostring(st.encounterId), "next=" .. tostring(nextSt and nextSt.encounterId or "VICTORY"))
 return nextSt, {
  payouts = payouts,
  noDeathBonuses = next(noDeathBonuses) and noDeathBonuses or nil,
  restNpcs = restNpcs,
  failed = isFailed or nil,
  wipe = isFailed or nil,
  killRatio = isFailed and safeKillRatio or nil,
 }
end

function Progression.getDiagnostics()
 local cur = Progression.currentStage()
 return {
  active = Progression.state.active,
  failed = Progression.state.failed == true,
  finalRetryUsed = Progression.state.finalRetryUsed == true,
  act = Progression.state.act,
  stageIndex = Progression.state.stageIndex,
  totalStages = #(Progression.state.stages or {}),
  current = cur and cur.encounterId or "none",
  currentKind = cur and cur.kind or "none",
  activeRestNpcs = NPCs.state.activeRestNpcs,
 }
end

return Progression
