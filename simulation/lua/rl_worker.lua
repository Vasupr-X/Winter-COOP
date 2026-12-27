-- Persistent Stdio JSON-Line RL/MARL Worker (Winter Coop Simulation Lab)
-- Implements the IPC protocol frozen in simulation/docs/RL_CONTRACT.md §4.
-- Strictly silences global print() BEFORE loading Winter Coop modules so stdout
-- contains ONLY single-line JSON responses.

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
    local root = src:match("^(.*)/simulation/lua/rl_worker%.lua$")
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
local HordePolicyBridge = require("horde_policy_bridge")

local function sendJson(obj)
    real_stdout:write(json.encode(obj) .. "\n")
    real_stdout:flush()
end

local function countAlive(runtime)
    local aliveHeroes, aliveEnemies = 0, 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if h and (not h.IsNull or not h:IsNull()) and h:IsAlive() then
            aliveHeroes = aliveHeroes + 1
        end
    end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if u and (not u.IsNull or not u:IsNull()) and u:IsAlive() and not u.boss then
            aliveEnemies = aliveEnemies + 1
        end
    end
    local aliveBosses = 0
    for i = 1, #foes do
        local u = foes[i]
        if u and (not u.IsNull or not u:IsNull()) and u:IsAlive() and u.boss then
            aliveBosses = aliveBosses + 1
        end
    end
    local pending = #((runtime.modules and runtime.modules.Arena and runtime.modules.Arena.pending) or {})
    return aliveHeroes, aliveEnemies, aliveBosses, pending
end

local function checkOutOfBounds(runtime)
    local nav = runtime.nav
    if not nav then return false end
    local checkFn = nav.isInStaticWalkable or nav.isTraversable
    if not checkFn then return false end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if u and (not u.IsNull or not u:IsNull()) and u:IsAlive() then
            local p = u:GetAbsOrigin()
            if not checkFn(nav, p.x, p.y, 0) then
                return true
            end
        end
    end
    return false
end

local function roundToSubstep(val)
    local r = math.floor(val / 0.05 + 0.5) * 0.05
    return math.max(0.05, r)
end

-- Persistent worker state
local state = {
    runtime = nil,
    heroBots = nil,
    bridge = nil,
    scenario = "trolls",
    heroStrategy = "balanced",
    domainRand = false,
    orderCadence = 0.2,
    maxTime = 75.0,
    policyMode = "external",
    elapsed = 0.0,
    done = false,
    outcome = "init",
    lastProgressAt = 0.0,
    lastDmg = 0.0,
    lastKills = 0,
    oobSince = nil,
}

local function evaluateOutcome()
    local rt = state.runtime
    local aliveHeroes, aliveEnemies, aliveBosses, pending = countAlive(rt)
    if aliveHeroes == 0 then
        return true, "wipe"
    end
    if rt.manager and rt.manager:isComplete() then
        return true, "victory"
    end
    if state.scenario == "trolls" then
        local encState = rt.manager and rt.manager:getState()
        local pol = encState and encState.reinforcementPolicy
        local reinfActive = pol and pol.enabled == true
        if not reinfActive and aliveEnemies == 0 and aliveBosses == 0 and pending == 0 and state.elapsed > 1.0 then
            return true, "victory"
        end
    end
    if state.elapsed >= state.maxTime - 1e-6 then
        return true, "timeout"
    end
    -- Progress check (softlock detection)
    local stats = rt.adapter.getStats()
    local dmg = stats.damageDealt or 0
    local kills = rt.enemyKills or 0
    if dmg > state.lastDmg + 0.5 or kills > state.lastKills then
        state.lastDmg = dmg
        state.lastKills = kills
        state.lastProgressAt = state.elapsed
    end
    if checkOutOfBounds(rt) then
        state.oobSince = state.oobSince or state.elapsed
        if (state.elapsed - state.oobSince) >= 3.0 then
            return true, "softlock"
        end
    else
        state.oobSince = nil
    end
    if (state.elapsed - state.lastProgressAt) >= 24.0 then
        return true, "softlock"
    end
    return false, "running"
end

local function advanceSlice(dt)
    local remaining = math.max(0, dt)
    local sub = 0.1
    while remaining > 1e-6 do
        local chunk = math.min(sub, remaining)
        state.heroBots:step(state.runtime, chunk)
        state.runtime:tick(chunk)
        state.elapsed = state.elapsed + chunk
        remaining = remaining - chunk
    end
end

local function handleReset(req)
    local seed = tonumber(req.seed) or 42
    state.scenario = tostring(req.scenario or "trolls")
    state.heroStrategy = tostring(req.hero_strategy or "balanced")
    state.domainRand = req.domain_rand == true
    state.orderCadence = math.max(0.05, tonumber(req.order_cadence) or 0.2)
    state.maxTime = math.max(1.0, tonumber(req.max_time) or 75.0)
    state.policyMode = tostring(req.policy_mode or "external")
    state.policyPath = req.policy_path

    local phys = (type(req.physics) == "table") and req.physics or nil

    if not state.runtime then
        state.runtime = Runtime.create({
            repoRoot = ROOT,
            seed = seed,
            profile = req.profile or "inner_3840",
            domainRand = state.domainRand,
            orderCadence = state.orderCadence,
            physics = phys,
            scenario = state.scenario,
        })
        state.heroBots = HeroBots.new({ strategy = state.heroStrategy })
        state.bridge = HordePolicyBridge.new({ mode = state.policyMode, policyPath = req.policy_path })
        state.bridge:attach(state.runtime, { mode = state.policyMode, policyPath = req.policy_path })
    else
        state.runtime:reset({
            seed = seed,
            domainRand = state.domainRand,
            orderCadence = state.orderCadence,
            physics = phys,
            scenario = state.scenario,
        })
        state.heroBots:reset({ strategy = state.heroStrategy })
        state.bridge:setMode(state.policyMode, req.policy_path)
        state.bridge:resetEpisode(state.runtime)
    end

    state.elapsed = 0.0
    state.done = false
    state.outcome = "running"
    state.lastProgressAt = 0.0
    state.lastDmg = 0.0
    state.lastKills = 0
    state.oobSince = nil

    -- Advance briefly until initial wave spawns so `agents` is non-empty on reset.
    advanceSlice(0.6)
    local guard = 0
    while guard < 35 do
        local _, aliveEnemies, aliveBosses = countAlive(state.runtime)
        if aliveEnemies > 0 or (state.scenario == "ogre_duo" and aliveBosses > 0) then
            break
        end
        local doneNow, outNow = evaluateOutcome()
        if doneNow then
            state.done, state.outcome = doneNow, outNow
            break
        end
        advanceSlice(0.2)
        guard = guard + 1
    end

    if not state.done then
        state.done, state.outcome = evaluateOutcome()
    end

    local pack = state.bridge:stepRewardAndCollect(state.runtime, {
        includeRewards = false,
        includeDeadThisStep = false,
    })
    local metrics = pack.metrics
    metrics.hero_strategy = state.heroStrategy
    metrics.enemy_kills = state.runtime.enemyKills or 0
    metrics.hero_deaths = state.runtime.heroDeaths or 0
    metrics.outcome = state.outcome

    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = state.done,
        outcome = state.outcome,
        global_obs = pack.global_obs,
        agents = pack.agents,
        metrics = metrics,
    }
end

local function handleStep(req)
    assert(state.runtime ~= nil, "Worker must be reset before step")
    if req.mode ~= nil and req.mode ~= "" then
        local nextMode = tostring(req.mode)
        local pathChanged = (req.policy_path ~= nil and req.policy_path ~= state.policyPath)
        if nextMode ~= state.policyMode or pathChanged then
            state.policyMode = nextMode
            if req.policy_path ~= nil then state.policyPath = req.policy_path end
            state.bridge:setMode(state.policyMode, req.policy_path)
        end
    end
    if state.policyMode == "external" then
        state.bridge:setExternalActions(req.actions or {})
    end

    local decisionDt = tonumber(req.dt)
    if not decisionDt then
        if state.domainRand then
            decisionDt = roundToSubstep(RandomFloat(0.2, 0.8))
        else
            decisionDt = state.orderCadence
        end
    end
    decisionDt = math.max(0.05, decisionDt)

    if not state.done then
        advanceSlice(decisionDt)
        state.done, state.outcome = evaluateOutcome()

        -- If between reinforcement waves in trolls (0 active Horde units, episode still running),
        -- advance cleanly until the next wave spawns or episode terminates.
        local waitGuard = 0
        while not state.done and waitGuard < 60 do
            local _, aliveEnemies, aliveBosses = countAlive(state.runtime)
            if aliveEnemies > 0 or (state.scenario == "ogre_duo" and aliveBosses > 0) then
                break
            end
            advanceSlice(0.2)
            state.done, state.outcome = evaluateOutcome()
            waitGuard = waitGuard + 1
        end
    end

    local pack = state.bridge:stepRewardAndCollect(state.runtime, {
        includeRewards = true,
        includeDeadThisStep = true,
    })
    local metrics = pack.metrics
    local stats = state.runtime.adapter.getStats()
    metrics.hero_strategy = state.heroStrategy
    metrics.enemy_kills = state.runtime.enemyKills or 0
    metrics.hero_deaths = state.runtime.heroDeaths or 0
    metrics.total_damage_dealt = stats.damageDealt or 0
    metrics.hero_damage_taken = stats.heroDamageTaken or 0
    metrics.abilities_cast = stats.abilitiesCast or 0
    metrics.runtime_error_count = stats.runtimeErrors or 0
    metrics.outcome = state.outcome
    metrics.decision_dt = decisionDt

    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = state.done,
        outcome = state.outcome,
        global_obs = pack.global_obs,
        agents = pack.agents,
        metrics = metrics,
    }
end

local function handleEvalPolicy(req)
    local mode = tostring(req.policy_mode or "baseline")
    local resetReq = {
        seed = req.seed or 42,
        scenario = req.scenario or "trolls",
        hero_strategy = req.hero_strategy or "balanced",
        domain_rand = req.domain_rand == true,
        order_cadence = req.order_cadence or 0.2,
        max_time = req.max_time or 75.0,
        policy_mode = mode,
        policy_path = req.policy_path,
        physics = req.physics,
    }
    local resp = handleReset(resetReq)
    local steps = 0
    local maxSteps = math.ceil((state.maxTime / 0.1) + 50)
    while not state.done and steps < maxSteps do
        steps = steps + 1
        resp = handleStep({ mode = mode, policy_path = req.policy_path })
    end
    local stats = state.runtime.adapter.getStats()
    local botSum = state.heroBots:getSummary()
    local metrics = state.bridge:getEpisodeMetrics()
    metrics.enemy_kills = state.runtime.enemyKills or 0
    metrics.hero_deaths = state.runtime.heroDeaths or 0
    metrics.total_damage_dealt = stats.damageDealt or 0
    metrics.hero_damage_taken = stats.heroDamageTaken or 0
    metrics.abilities_cast = stats.abilitiesCast or 0
    metrics.hero_casts_sent = botSum.casts_sent
    metrics.hero_dodges = botSum.dodges_triggered
    metrics.steps = steps
    metrics.outcome = state.outcome

    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = true,
        outcome = state.outcome,
        global_obs = resp.global_obs,
        metrics = metrics,
        summary = {
            outcome = state.outcome,
            duration_s = math.floor(state.elapsed * 100 + 0.5) / 100,
            policy_mode = mode,
            policy_loaded = state.bridge.policyLoaded,
            hero_strategy = state.heroStrategy,
            enemy_kills = state.runtime.enemyKills or 0,
            hero_deaths = state.runtime.heroDeaths or 0,
            total_damage_dealt = math.floor((stats.damageDealt or 0) * 10 + 0.5) / 10,
            steps = steps,
        },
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
