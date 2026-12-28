-- Persistent Stdio JSON-Line Worker for Track 7C Economy / Shop / Snowflake / NPC RL
-- Strictly silences global print() BEFORE loading Winter Coop modules so stdout
-- contains ONLY single-line JSON responses (same isolation pattern as director_rl_worker.lua).

local real_stdout = io.stdout
real_stdout:setvbuf("no")

local DEBUG_MODE = (os.getenv("WC_SIM_DEBUG") == "1")
print = function(...)
    if not DEBUG_MODE then return end
    local n = select("#", ...)
    local parts = {}
    for i = 1, n do parts[i] = tostring(select(i, ...)) end
    io.stderr:write(table.concat(parts, "\t") .. "\n")
    io.stderr:flush()
end

local function detectRoot()
    local info = debug.getinfo(1, "S")
    local src = (info and info.source or ""):gsub("^@", ""):gsub("\\", "/")
    local root = src:match("^(.*)/simulation/lua/economy_rl_worker%.lua$")
    if root and #root > 0 then return root end
    return "."
end

local ROOT = detectRoot()
local SIM_LUA = ROOT .. "/simulation/lua"
local VSCRIPTS = ROOT .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
if not package.path:find(VSCRIPTS .. "/?.lua", 1, true) then
    package.path = SIM_LUA .. "/?.lua;" .. VSCRIPTS .. "/?.lua;" .. VSCRIPTS .. "/?/init.lua;" .. package.path
end

local json = require("json")
local Runtime = require("wc_runtime")
local HeroBots = require("hero_bots")
local HeroPolicyBridge = require("hero_policy_bridge")
local HordePolicyBridge = require("horde_policy_bridge")
local EconomyPolicyBridge = require("economy_policy_bridge")

local HERO_GEN2_PATH = SIM_LUA .. "/exported_hero_policy_gen2.lua"
local HORDE_GEN2_PATH = SIM_LUA .. "/exported_horde_policy_gen2.lua"
local ECON_POLICY_PATH = SIM_LUA .. "/exported_economy_policy.lua"

local function sendJson(obj)
    real_stdout:write(json.encode(obj) .. "\n")
    real_stdout:flush()
end

local function isValid(u)
    return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function formatActionDist(counts)
    local out = {}
    for a = 0, EconomyPolicyBridge.ACT_DIM - 1 do
        out[EconomyPolicyBridge.ACTION_NAMES[a]] = counts[a] or 0
    end
    return out
end

local function formatMetrics(stats)
    local aTotal = 0
    for a = 0, EconomyPolicyBridge.ACT_DIM - 1 do
        aTotal = aTotal + (stats.actionCounts[a] or 0)
    end
    return {
        campaign_return = stats.campaignReturn or 0.0,
        stages_cleared = stats.stagesCleared or 0,
        normal_stages_cleared = stats.normalStagesCleared or 0,
        total_stages = stats.totalStages or 0,
        boss_kills = stats.bossKills or 0,
        boss_clear_rate = (stats.bossKills and stats.bossKills > 0) and 1.0 or 0.0,
        hero_deaths = stats.heroDeaths or 0,
        wipes = stats.wipes or 0,
        defeated = stats.defeated == true,
        gold_earned = stats.goldEarned or 0,
        gold_spent = stats.goldSpent or 0,
        items_bought = stats.itemsBought or 0,
        hearts_bought = stats.heartsBought or 0,
        scepters_bought = stats.sceptersBought or 0,
        shards_bought = stats.shardsBought or 0,
        snowflakes_bought = stats.snowflakesBought or 0,
        defects_removed = stats.defectsRemoved or 0,
        rerolls_used = stats.rerollsUsed or 0,
        npc_actions = stats.npcActions or 0,
        mephisto_accepted = stats.mephistoAccepted or 0,
        yaykin_taken = stats.yaykinTaken or 0,
        oracle_predicted = stats.oraclePredicted or 0,
        master_services = stats.masterServices or 0,
        oracle_cards = stats.oracleCards or 0,
        yaykin_settled = stats.yaykinSettled or 0,
        combined_items = stats.combinedItems or 0,
        unresolved_defects = stats.unresolvedDefects or 0,
        low_heart_reserves = stats.lowHeartReserves or 0,
        duration_s = math.floor((stats.durationS or 0.0) * 100 + 0.5) / 100,
        runtime_errors = stats.runtimeErrors or 0,
        total_decisions = aTotal,
        action_distribution = formatActionDist(stats.actionCounts or {}),
    }
end

local function makeFreshStats()
    return {
        stagesCleared = 0,
        normalStagesCleared = 0,
        bossKills = 0,
        totalStages = 0,
        heroDeaths = 0,
        wipes = 0,
        goldEarned = 0,
        goldSpent = 0,
        itemsBought = 0,
        heartsBought = 0,
        sceptersBought = 0,
        shardsBought = 0,
        snowflakesBought = 0,
        defectsRemoved = 0,
        rerollsUsed = 0,
        npcActions = 0,
        mephistoAccepted = 0,
        yaykinTaken = 0,
        oraclePredicted = 0,
        masterServices = 0,
        oracleCards = 0,
        yaykinSettled = 0,
        combinedItems = 0,
        unresolvedDefects = 0,
        lowHeartReserves = 0,
        durationS = 0.0,
        defeated = false,
        runtimeErrors = 0,
        stages = {},
        actionCounts = EconomyPolicyBridge.makeEmptyActionCounts(),
    }
end

local state = {
    runtime = nil,
    heroBots = nil,
    heroBridge = nil,
    hordeBridge = nil,
    econBridge = nil,
    heroPolicyPath = HERO_GEN2_PATH,
    hordePolicyPath = HORDE_GEN2_PATH,
    teamPreset = "v1_classic",
    seed = 100,
    maxDecisionsPerHero = 4,
    stagePlan = nil,
    stageIdx = 0,
    restCtx = nil,
    curPid = 0,
    curK = 0,
    frozenRestCds = nil,
    stats = nil,
    done = false,
    lastObs = nil,
    lastMask = nil,
    lastInfo = nil,
    rewardAccum = 0.0,
}

local function zeroObsAndMask()
    local obs = {}
    for i = 1, EconomyPolicyBridge.OBS_DIM do obs[i] = 0.0 end
    local mask = { 0, 0, 0, 0, 0, 0, 1 }
    return obs, mask
end

local function ensureRuntime(req)
    local seed = tonumber(req.seed) or 100
    local teamPreset = tostring(req.team_preset or "v1_classic")
    local heroPath = req.hero_policy_path or HERO_GEN2_PATH
    local hordePath = req.horde_policy_path or HORDE_GEN2_PATH
    local maxK = math.max(1, math.floor(tonumber(req.max_decisions_per_hero) or 4))

    state.seed = seed
    state.teamPreset = teamPreset
    state.heroPolicyPath = heroPath
    state.hordePolicyPath = hordePath
    state.maxDecisionsPerHero = maxK

    if not state.runtime then
        state.runtime = Runtime.create({
            repoRoot = ROOT,
            seed = seed,
            profile = req.profile or "inner_3840",
            domainRand = req.domain_rand == true,
            orderCadence = tonumber(req.order_cadence) or 0.2,
            teamPreset = teamPreset,
            heroes = (type(req.heroes) == "table" and #req.heroes > 0) and req.heroes or nil,
            giftMode = "draft",
            releaseRules = true,
        })
        state.heroBots = HeroBots.new({ strategy = "balanced" })
        state.heroBridge = HeroPolicyBridge.new({
            mode = "lua_policy",
            syncMode = "live_decide",
            policyPath = heroPath,
            controlledHeroPids = { 0, 1, 2, 3 },
            controlledBackend = "lua_policy",
            heroStrategy = "balanced",
            heroBots = state.heroBots,
        })
        state.heroBridge:attach(state.runtime, {
            mode = "lua_policy",
            syncMode = "live_decide",
            policyPath = heroPath,
            controlledHeroPids = { 0, 1, 2, 3 },
            controlledBackend = "lua_policy",
            heroStrategy = "balanced",
        })
        state.hordeBridge = HordePolicyBridge.new({
            mode = "lua_policy",
            syncMode = "live_decide",
            policyPath = hordePath,
        })
        state.hordeBridge:attach(state.runtime, {
            mode = "lua_policy",
            syncMode = "live_decide",
            policyPath = hordePath,
        })
        state.econBridge = EconomyPolicyBridge.new({
            mode = "external",
            root = ROOT,
            policyPath = req.policy_path or ECON_POLICY_PATH,
            maxDecisionsPerHero = maxK,
            normalDuration = tonumber(req.normal_duration) or 28.0,
            normalCleanupLimit = tonumber(req.normal_cleanup_limit) or 32.0,
            maxBossTime = tonumber(req.max_boss_time) or 160.0,
        })
    else
        state.runtime:reset({
            seed = seed,
            domainRand = req.domain_rand == true,
            orderCadence = tonumber(req.order_cadence) or 0.2,
            teamPreset = teamPreset,
            heroes = (type(req.heroes) == "table" and #req.heroes > 0) and req.heroes or nil,
            giftMode = "draft",
            releaseRules = true,
        })
        state.heroBots:reset({ strategy = "balanced" })
        state.heroBridge:setMode("lua_policy", heroPath, {
            mode = "lua_policy",
            syncMode = "live_decide",
            policyPath = heroPath,
            controlledHeroPids = { 0, 1, 2, 3 },
            controlledBackend = "lua_policy",
            heroStrategy = "balanced",
        })
        state.heroBridge:resetEpisode(state.runtime)
        state.hordeBridge:setMode("lua_policy", hordePath)
        state.hordeBridge:resetEpisode(state.runtime)
        state.econBridge.maxDecisionsPerHero = maxK
        if req.normal_duration ~= nil then state.econBridge.normalDuration = tonumber(req.normal_duration) or 28.0 end
        if req.normal_cleanup_limit ~= nil then state.econBridge.normalCleanupLimit = tonumber(req.normal_cleanup_limit) or 32.0 end
        if req.max_boss_time ~= nil then state.econBridge.maxBossTime = tonumber(req.max_boss_time) or 160.0 end
    end
end

local function finalizeEpisode()
    local _, combined, defects, reserves = EconomyPolicyBridge.computeTerminalBonus(state.runtime)
    state.stats.combinedItems = combined
    state.stats.unresolvedDefects = defects
    state.stats.lowHeartReserves = reserves
    state.stats.campaignReturn = EconomyPolicyBridge.computeCampaignReturn(state.stats)
    local aStats = state.runtime.adapter and state.runtime.adapter.getStats and state.runtime.adapter.getStats() or {}
    state.stats.runtimeErrors = aStats.runtimeErrors or 0
    state.done = true
    local bonus = combined * EconomyPolicyBridge.REWARD_CFG.combinedItem
        + defects * EconomyPolicyBridge.REWARD_CFG.unresolvedDefect
        + reserves * EconomyPolicyBridge.REWARD_CFG.lowHeartReserve
    return bonus
end

-- Advance stagePlan running fight stages until reaching the next rest phase or episode end.
local function advanceUntilNextRestOrEnd()
    local rewardDelta = 0.0
    while true do
        state.stageIdx = state.stageIdx + 1
        local st = state.stagePlan[state.stageIdx]
        if not st then
            rewardDelta = rewardDelta + finalizeEpisode()
            return false, rewardDelta
        end

        if st.kind == "fight" then
            state.stats.totalStages = state.stats.totalStages + 1
            local fr = state.econBridge:runFightStage(state.runtime, st, state.heroBridge, state.hordeBridge, state.frozenRestCds)
            state.frozenRestCds = nil
            state.stats.stages[#state.stats.stages + 1] = fr
            state.stats.durationS = state.stats.durationS + fr.duration
            state.stats.heroDeaths = state.stats.heroDeaths + fr.deaths
            state.stats.wipes = state.stats.wipes + fr.wipes
            state.stats.goldEarned = state.stats.goldEarned + fr.goldEarned
            state.stats.oracleCards = state.stats.oracleCards + fr.oracleCards
            state.stats.yaykinSettled = state.stats.yaykinSettled + fr.yaykinSettled
            if fr.cleared then
                state.stats.stagesCleared = state.stats.stagesCleared + 1
                if fr.isBoss then
                    state.stats.bossKills = state.stats.bossKills + 1
                else
                    state.stats.normalStagesCleared = state.stats.normalStagesCleared + 1
                end
            end
            rewardDelta = rewardDelta + EconomyPolicyBridge.computeFightStepReward(fr)
            if fr.outcome == "wipe_defeat" then
                state.stats.defeated = true
                rewardDelta = rewardDelta + finalizeEpisode()
                return false, rewardDelta
            end
        elseif st.kind == "rest" then
            if st.isBossRest then
                for pid = 0, 3 do EconomyPolicyBridge.respawnHeroOnSpot(state.runtime, pid, true) end
                if st.draftStage then
                    EconomyPolicyBridge.runGiftDraft(state.runtime, st.draftStage, st.nextEncId, false, state.heroBridge)
                end
            end
            state.restCtx = state.econBridge:beginRestPhase(state.runtime, st)
            state.curPid = 0
            state.curK = 0
            while state.curPid <= 3 and not isValid(state.runtime.team and state.runtime.team[state.curPid]) do
                state.curPid = state.curPid + 1
            end
            if state.curPid <= 3 then
                local obs, mask, info = state.econBridge:buildObsAndMask(state.runtime, state.curPid, state.restCtx)
                state.lastObs = obs
                state.lastMask = mask
                state.lastInfo = info
                return true, rewardDelta
            else
                -- Defensive: no valid heroes in rest
                state.frozenRestCds = st.isBossRest and nil or EconomyPolicyBridge.captureFrozenCooldowns(state.runtime)
            end
        end
    end
end

local function handleReset(req)
    ensureRuntime(req)
    state.econBridge.mode = "external"
    state.stagePlan = EconomyPolicyBridge.buildStagePlan(state.runtime, {
        normal1 = req.normal1,
        normal2 = req.normal2,
        normal3 = req.normal3,
        boss1 = req.boss1,
    })
    state.stageIdx = 0
    state.restCtx = nil
    state.curPid = 0
    state.curK = 0
    state.frozenRestCds = nil
    state.stats = makeFreshStats()
    state.done = false
    state.rewardAccum = 0.0

    -- Release-rules Gift Draft 1 before Normal 1
    EconomyPolicyBridge.runGiftDraft(state.runtime, 1, state.stagePlan[1].id, state.stagePlan[1].isBoss, state.heroBridge)

    local atRest, rDelta = advanceUntilNextRestOrEnd()
    state.rewardAccum = state.rewardAccum + rDelta
    if not atRest then
        local obs, mask = zeroObsAndMask()
        state.lastObs = obs
        state.lastMask = mask
        state.lastInfo = {}
    end

    local stageNames = {}
    for i = 1, #state.stagePlan do
        if state.stagePlan[i].kind == "fight" then
            stageNames[#stageNames + 1] = state.stagePlan[i].id
        end
    end

    return {
        ok = true,
        done = state.done,
        initial_reward = rDelta,
        obs = json.array(state.lastObs),
        mask = json.array(state.lastMask),
        info = {
            seed = state.seed,
            team_preset = state.teamPreset,
            fights = json.array(stageNames),
            stage_idx = state.stageIdx,
            pid = state.curPid,
            k = state.curK,
            hero = state.lastInfo and state.lastInfo.hero or "",
            role = state.lastInfo and state.lastInfo.role or "",
            act = state.lastInfo and state.lastInfo.act or 1,
            stage_progress = state.lastInfo and state.lastInfo.stageProgress or 1,
            is_boss_rest = state.lastInfo and state.lastInfo.isBossRest == true or false,
        },
        metrics = formatMetrics(state.stats),
    }
end

local function handleStep(req)
    assert(state.runtime ~= nil and state.econBridge ~= nil, "Worker must be reset before step")
    if state.done then
        local obs, mask = zeroObsAndMask()
        return {
            ok = true,
            done = true,
            action_taken = 6,
            reward = 0.0,
            obs = json.array(obs),
            mask = json.array(mask),
            info = {},
            metrics = formatMetrics(state.stats),
        }
    end

    local reqAct = tonumber(req.action)
    local executed = state.econBridge:executeAction(state.runtime, state.curPid, reqAct, state.restCtx, state.lastMask)
    state.stats.actionCounts[executed] = (state.stats.actionCounts[executed] or 0) + 1
    state.curK = state.curK + 1

    local reward = 0.0
    local finishedHero = (executed == 6) or (state.curK >= state.maxDecisionsPerHero)

    if finishedHero then
        state.econBridge:finishHeroRest(state.runtime, state.curPid, state.restCtx)
        state.curPid = state.curPid + 1
        state.curK = 0
        while state.curPid <= 3 and not isValid(state.runtime.team and state.runtime.team[state.curPid]) do
            state.curPid = state.curPid + 1
        end
    end

    if state.curPid <= 3 then
        local obs, mask, info = state.econBridge:buildObsAndMask(state.runtime, state.curPid, state.restCtx)
        state.lastObs = obs
        state.lastMask = mask
        state.lastInfo = info
    else
        -- Close rest phase, record rest summary, capture frozen CDs for normal rests, run next fights
        EconomyPolicyBridge.accumSummary(state.stats, state.restCtx.summary)
        local curStage = state.stagePlan[state.stageIdx]
        if curStage and not curStage.isBossRest then
            state.frozenRestCds = EconomyPolicyBridge.captureFrozenCooldowns(state.runtime)
        else
            state.frozenRestCds = nil
        end
        state.restCtx = nil
        local atRest, rDelta = advanceUntilNextRestOrEnd()
        reward = rDelta
        state.rewardAccum = state.rewardAccum + rDelta
        if not atRest then
            local obs, mask = zeroObsAndMask()
            state.lastObs = obs
            state.lastMask = mask
            state.lastInfo = {}
        end
    end

    return {
        ok = true,
        done = state.done,
        action_taken = executed,
        reward = reward,
        obs = json.array(state.lastObs),
        mask = json.array(state.lastMask),
        info = {
            stage_idx = state.stageIdx,
            pid = state.curPid,
            k = state.curK,
            hero = state.lastInfo and state.lastInfo.hero or "",
            role = state.lastInfo and state.lastInfo.role or "",
            act = state.lastInfo and state.lastInfo.act or 1,
            stage_progress = state.lastInfo and state.lastInfo.stageProgress or 1,
            is_boss_rest = state.lastInfo and state.lastInfo.isBossRest == true or false,
        },
        metrics = formatMetrics(state.stats),
    }
end

local function handleEvalEpisode(req)
    ensureRuntime(req)
    local mode = tostring(req.mode or "lua_policy")
    state.econBridge:setMode(mode, ROOT, req.policy_path or ECON_POLICY_PATH)
    local stagePlan = EconomyPolicyBridge.buildStagePlan(state.runtime, {
        normal1 = req.normal1,
        normal2 = req.normal2,
        normal3 = req.normal3,
        boss1 = req.boss1,
    })
    local stats = state.econBridge:runEpisode(state.runtime, state.heroBridge, state.hordeBridge, {
        stagePlan = stagePlan,
    })
    local stageOut = {}
    for i = 1, #stats.stages do
        local s = stats.stages[i]
        stageOut[#stageOut + 1] = {
            id = s.id,
            is_boss = s.isBoss,
            outcome = s.outcome,
            cleared = s.cleared,
            deaths = s.deaths,
            kills = s.kills,
            gold_earned = s.goldEarned,
            duration_s = math.floor(s.duration * 100 + 0.5) / 100,
        }
    end
    return {
        ok = true,
        seed = state.seed,
        team_preset = state.teamPreset,
        mode = mode,
        policy_source = state.econBridge.policySource or "",
        stages = json.array(stageOut),
        metrics = formatMetrics(stats),
    }
end

local function mainLoop()
    while true do
        local line = io.stdin:read("*l")
        if line == nil then break end
        local trimmed = line:match("^%s*(.-)%s*$")
        if #trimmed > 0 then
            local okDec, req = pcall(json.decode, trimmed)
            if not okDec or type(req) ~= "table" then
                sendJson({ ok = false, error = "invalid_json: " .. tostring(req) })
            else
                local cmd = tostring(req.cmd or "")
                if cmd == "quit" then
                    sendJson({ ok = true })
                    os.exit(0)
                elseif cmd == "reset" or cmd == "step" or cmd == "eval_episode" then
                    local okRun, resp = xpcall(function()
                        if cmd == "reset" then return handleReset(req)
                        elseif cmd == "step" then return handleStep(req)
                        else return handleEvalEpisode(req) end
                    end, debug.traceback)
                    if okRun then
                        sendJson(resp)
                    else
                        sendJson({ ok = false, error = tostring(resp):gsub("[\r\n]+", " | ") })
                    end
                else
                    sendJson({ ok = false, error = "unknown_cmd: " .. cmd })
                end
            end
        end
    end
end

mainLoop()
