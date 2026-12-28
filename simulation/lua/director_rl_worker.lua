-- Persistent Stdio JSON-Line Worker for AI Director Dramaturgy PPO (Track 6A-1)
-- Strictly silences global print() BEFORE loading Winter Coop modules so stdout
-- contains ONLY single-line JSON responses (same isolation pattern as rl_worker.lua).

local real_stdout = io.stdout
real_stdout:setvbuf("no")

local DEBUG_MODE = (os.getenv("WC_SIM_DEBUG") == "1")
local real_print = print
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
    local root = src:match("^(.*)/simulation/lua/director_rl_worker%.lua$")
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
local DirectorPolicyBridge = require("director_policy_bridge")

local function sendJson(obj)
    real_stdout:write(json.encode(obj) .. "\n")
    real_stdout:flush()
end

local function countAlive(runtime)
    local aliveHeroes, aliveEnemies, aliveBosses = 0, 0, 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if h and (not h.IsNull or not h:IsNull()) and h:IsAlive() then
            aliveHeroes = aliveHeroes + 1
        end
    end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if u and (not u.IsNull or not u:IsNull()) and u:IsAlive() then
            if u.boss then
                aliveBosses = aliveBosses + 1
            else
                aliveEnemies = aliveEnemies + 1
            end
        end
    end
    return aliveHeroes, aliveEnemies, aliveBosses
end

local state = {
    runtime = nil,
    heroBots = nil,
    heroBridge = nil,
    useHeroBridge = false,
    bridge = nil,
    scenario = "trolls",
    teamPreset = "v1_classic",
    heroes = nil,
    giftMode = "all4",
    heroStrategy = "balanced",
    heroMode = "scripted",
    heroPolicyPath = nil,
    mode = "external",
    policyPath = nil,
    domainRand = false,
    orderCadence = 0.2,
    decisionDt = 2.0,
    subDt = 0.1,
    maxSteps = 22,
    stepCount = 0,
    elapsed = 0.0,
    done = false,
    outcome = "init",
    lastObs = nil,
    lastMask = nil,
}

local function advanceSlice(dt)
    local remaining = math.max(0.0, dt)
    local sub = state.subDt
    while remaining > 1e-6 do
        local chunk = math.min(sub, remaining)
        if state.useHeroBridge and state.heroBridge then
            state.heroBridge:step(state.runtime, chunk)
        else
            state.heroBots:step(state.runtime, chunk)
        end
        state.runtime:tick(chunk)
        state.elapsed = state.elapsed + chunk
        remaining = remaining - chunk
    end
end

local function evaluateOutcome()
    local aliveHeroes = countAlive(state.runtime)
    if aliveHeroes == 0 then
        return true, "wipe"
    end
    if state.runtime.manager and state.runtime.manager:isComplete() then
        return true, "victory"
    end
    if state.stepCount >= state.maxSteps then
        return true, "horizon"
    end
    return false, "running"
end

local function collectFullMetrics()
    local metrics = state.bridge:getEpisodeMetrics(state.runtime)
    local stats = state.runtime.adapter.getStats()
    metrics.scenario = state.scenario
    metrics.hero_strategy = state.heroStrategy
    metrics.hero_mode = state.heroMode
    metrics.enemy_kills = state.runtime.enemyKills or 0
    metrics.hero_deaths = state.runtime.heroDeaths or 0
    metrics.total_damage_dealt = stats.damageDealt or 0
    metrics.hero_damage_taken = stats.heroDamageTaken or 0
    metrics.abilities_cast = stats.abilitiesCast or 0
    metrics.runtime_error_count = metrics.runtime_errors
    metrics.outcome = state.outcome
    metrics.duration_s = math.floor(state.elapsed * 100 + 0.5) / 100
    return metrics
end

local function handleReset(req)
    local seed = tonumber(req.seed) or 100
    state.scenario = tostring(req.scenario or "trolls")
    state.teamPreset = tostring(req.team_preset or "v1_classic")
    state.heroes = (type(req.heroes) == "table" and #req.heroes > 0) and req.heroes or nil
    state.giftMode = tostring(req.gift_mode or "all4")
    state.heroStrategy = tostring(req.hero_strategy or "balanced")
    state.heroMode = tostring(req.hero_mode or "scripted")
    state.heroPolicyPath = req.hero_policy_path
    state.mode = tostring(req.mode or "external")
    state.policyPath = req.policy_path
    state.domainRand = req.domain_rand == true
    state.orderCadence = math.max(0.05, tonumber(req.order_cadence) or 0.2)
    state.decisionDt = math.max(0.5, tonumber(req.decision_dt) or 2.0)
    state.maxSteps = math.max(1, math.floor(tonumber(req.max_steps) or 22))

    if not state.runtime then
        state.runtime = Runtime.create({
            repoRoot = ROOT,
            seed = seed,
            profile = req.profile or "inner_3840",
            domainRand = state.domainRand,
            orderCadence = state.orderCadence,
            scenario = state.scenario,
            teamPreset = state.teamPreset,
            heroes = state.heroes,
            giftMode = state.giftMode,
        })
        state.heroBots = HeroBots.new({ strategy = state.heroStrategy })
        state.bridge = DirectorPolicyBridge.new({
            mode = state.mode,
            policyPath = state.policyPath,
            decisionCadence = state.decisionDt,
        })
        state.bridge:attach(state.runtime, {
            mode = state.mode,
            policyPath = state.policyPath,
        })
    else
        state.bridge:detach()
        state.runtime:reset({
            seed = seed,
            domainRand = state.domainRand,
            orderCadence = state.orderCadence,
            scenario = state.scenario,
            teamPreset = state.teamPreset,
            heroes = state.heroes,
            giftMode = state.giftMode,
        })
        state.heroBots:reset({ strategy = state.heroStrategy })
        state.bridge.decisionCadence = state.decisionDt
        state.bridge:attach(state.runtime, {
            mode = state.mode,
            policyPath = state.policyPath,
        })
    end

    state.useHeroBridge = (state.heroMode == "lua_policy")
    if state.useHeroBridge then
        local hPath = state.heroPolicyPath or (SIM_LUA .. "/exported_hero_policy.lua")
        local hOpts = {
            mode = "lua_policy",
            syncMode = "live_decide",
            policyPath = hPath,
            controlledHeroPids = { 0, 1, 2, 3 },
            controlledBackend = "lua_policy",
            heroStrategy = state.heroStrategy,
        }
        if not state.heroBridge then
            state.heroBridge = HeroPolicyBridge.new({
                mode = "lua_policy",
                syncMode = "live_decide",
                policyPath = hPath,
                controlledHeroPids = { 0, 1, 2, 3 },
                controlledBackend = "lua_policy",
                heroStrategy = state.heroStrategy,
                heroBots = state.heroBots,
            })
            state.heroBridge:attach(state.runtime, hOpts)
        else
            if not state.heroBridge._attached then
                state.heroBridge:attach(state.runtime, hOpts)
            else
                state.heroBridge:setMode("lua_policy", hPath, hOpts)
                state.heroBridge:resetEpisode(state.runtime)
            end
        end
    elseif state.heroBridge and state.heroBridge._attached then
        state.heroBridge:detach()
    end

    state.elapsed = 0.0
    state.stepCount = 0
    state.done = false
    state.outcome = "running"

    -- Warmup until opening wave spawns (exact deterministic 0.05s sub-ticks)
    local warmGuard = 0
    while warmGuard < 160 do
        local _, aliveEnemies, aliveBosses = countAlive(state.runtime)
        if aliveEnemies > 0 or aliveBosses > 0 then
            break
        end
        advanceSlice(0.05)
        warmGuard = warmGuard + 1
    end

    state.bridge:resetEpisode(state.runtime)
    local obs, mask, info = state.bridge:buildObsAndMask(state.runtime, true)
    state.lastObs = obs
    state.lastMask = mask
    state.done, state.outcome = evaluateOutcome()

    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        step = state.stepCount,
        done = state.done,
        outcome = state.outcome,
        obs = json.array(obs),
        mask = json.array(mask),
        info = {
            pacing_state = info.pacingState,
            motif = info.motif,
            intensity = info.effectiveIntensity,
            alive_heroes = info.aliveHeroes,
            avg_hero_hp = info.avgHeroHp,
            min_hero_hp = info.minHeroHp,
            max_hero_intensity = info.maxHeroIntensity,
            state_dwell_s = info.stateDwell,
            motif_dwell_s = info.motifDwell,
            is_emergency = info.isEmergency,
        },
        metrics = collectFullMetrics(),
    }
end

local function handleStep(req)
    assert(state.runtime ~= nil and state.bridge ~= nil, "Worker must be reset before step")
    if req.mode ~= nil and req.mode ~= "" then
        local nextMode = tostring(req.mode)
        local pathChanged = (req.policy_path ~= nil and req.policy_path ~= state.policyPath)
        if nextMode ~= state.mode or pathChanged then
            state.mode = nextMode
            if req.policy_path ~= nil then state.policyPath = req.policy_path end
            state.bridge:setMode(state.mode, state.policyPath)
        end
    end

    local actionTaken = 5
    local reward = 0.0
    local parts = {}
    local info = {}
    local obs = state.lastObs
    local mask = state.lastMask

    if not state.done then
        local now = state.runtime.adapter.getTime()
        if state.mode == "external" then
            actionTaken = state.bridge:applyAction(state.runtime, req.action, now, state.lastMask)
        elseif state.mode == "lua_policy" then
            local luaAct = state.bridge:selectLuaAction(state.lastObs, state.lastMask)
            actionTaken = state.bridge:applyAction(state.runtime, luaAct, now, state.lastMask)
        else
            actionTaken = state.bridge:applyAction(state.runtime, 5, now, state.lastMask)
        end

        advanceSlice(state.decisionDt)
        state.stepCount = state.stepCount + 1
        obs, mask, reward, parts, info = state.bridge:stepRewardAndObserve(state.runtime, actionTaken)
        state.lastObs = obs
        state.lastMask = mask
        state.done, state.outcome = evaluateOutcome()
    end

    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        step = state.stepCount,
        action_taken = actionTaken,
        done = state.done,
        outcome = state.outcome,
        obs = json.array(obs),
        mask = json.array(mask),
        reward = reward,
        reward_parts = parts,
        info = {
            pacing_state = info.pacingState or "",
            motif = info.motif or "",
            intensity = info.effectiveIntensity or 0.0,
            alive_heroes = info.aliveHeroes or 0,
            avg_hero_hp = info.avgHeroHp or 0.0,
            min_hero_hp = info.minHeroHp or 0.0,
            max_hero_intensity = info.maxHeroIntensity or 0.0,
            state_dwell_s = info.stateDwell or 0.0,
            motif_dwell_s = info.motifDwell or 0.0,
            is_emergency = info.isEmergency == true,
        },
        metrics = collectFullMetrics(),
    }
end

local function handleEvalPolicy(req)
    local resetResp = handleReset(req)
    local trace = (req.record_trace == true) and {} or nil
    local guard = 0
    local maxGuard = state.maxSteps + 5
    local resp = resetResp
    while not state.done and guard < maxGuard do
        guard = guard + 1
        resp = handleStep({
            mode = state.mode,
            policy_path = state.policyPath,
            action = req.default_action or 5,
        })
        if trace then
            trace[#trace + 1] = {
                step = resp.step,
                time = resp.time,
                action = resp.action_taken,
                reward = resp.reward,
                state = resp.info.pacing_state,
                motif = resp.info.motif,
                intensity = resp.info.intensity,
                avg_hp = resp.info.avg_hero_hp,
                min_hp = resp.info.min_hero_hp,
                alive = resp.info.alive_heroes,
            }
        end
    end
    local out = {
        ok = true,
        time = resp.time,
        step = resp.step,
        done = true,
        outcome = state.outcome,
        metrics = collectFullMetrics(),
    }
    if trace then out.trace = json.array(trace) end
    return out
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
                elseif cmd == "reset" or cmd == "step" or cmd == "eval_policy" then
                    local okRun, resp = xpcall(function()
                        if cmd == "reset" then return handleReset(req)
                        elseif cmd == "step" then return handleStep(req)
                        else return handleEvalPolicy(req) end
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
