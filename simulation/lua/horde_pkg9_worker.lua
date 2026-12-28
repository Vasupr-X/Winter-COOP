-- Dedicated Fast Stdio JSON-Line Worker for Package 9 HordeAI Training & Evaluation (Track P2-F2).
-- Keeps simulation/lua/rl_worker.lua untouched for full Stage 1-9 backwards compatibility.
-- Protocol matches simulation/docs/RL_CONTRACT.md §4 (no startup banner; single-line JSON responses).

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
    local root = src:match("^(.*)/simulation/lua/horde_pkg9_worker%.lua$")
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
local GiftDraft = require("gift_draft")

local function sendJson(obj)
    real_stdout:write(json.encode(obj) .. "\n")
    real_stdout:flush()
end

local function isValid(u)
    if u == nil then return false end
    if (type(u) == "userdata" or type(u) == "table") and u.IsNull then
        local ok, isNull = pcall(u.IsNull, u)
        return ok and not isNull
    end
    return true
end

local function isAlive(u)
    if not isValid(u) then return false end
    if u.IsAlive then
        local ok, alive = pcall(u.IsAlive, u)
        return ok and alive == true
    end
    return u._alive == true
end

local function countAlive(runtime)
    local aliveHeroes, aliveEnemies, aliveBosses = 0, 0, 0
    for pid = 0, 3 do
        if isAlive(runtime.team and runtime.team[pid]) then
            aliveHeroes = aliveHeroes + 1
        end
    end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if isAlive(u) then
            if u.boss then
                aliveBosses = aliveBosses + 1
            else
                aliveEnemies = aliveEnemies + 1
            end
        end
    end
    local pending = #((runtime.modules and runtime.modules.Arena and runtime.modules.Arena.pending) or {})
    return aliveHeroes, aliveEnemies, aliveBosses, pending
end

local function roundToSubstep(val)
    local r = math.floor(val / 0.05 + 0.5) * 0.05
    return math.max(0.05, r)
end

local function round6(v)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return 0.0 end
    return math.floor(v * 1e6 + 0.5) / 1e6
end

local function resolvePath(p)
    if p == nil or p == "" then return nil end
    local norm = tostring(p):gsub("\\", "/")
    if norm:match("^[A-Za-z]:/") or norm:sub(1, 1) == "/" then
        return norm
    end
    return ROOT .. "/" .. norm
end

-- Explicitly enforce pkg9 director limits after any prior legacy run on the same Runtime.
local function ensureDensityLimits(runtime, act, densityMode)
    local M = runtime.modules
    local prof = M.DensityCfg.getActProfile(act or 1)
    if densityMode == "pkg9" then
        local st = runtime.manager and runtime.manager:getState()
        local cap = (st and st.liveCap) or prof.liveCap
        local maxPending = prof.maxPendingSpawns or M.DensityCfg.maxPendingSpawns or 96
        if runtime.manager and runtime.manager.director and runtime.manager.director.setLimits then
            runtime.manager.director:setLimits({ maxTotalEnemies = cap, maxPendingSpawns = maxPending })
        end
        if runtime.manager and runtime.manager.world and runtime.manager.world.setAct then
            runtime.manager.world:setAct(prof.act, cap)
        end
        if runtime.aiDirector and runtime.aiDirector.cfg then
            runtime.aiDirector.cfg.overlappingWaves = M.DensityCfg.flags.overlappingWavesEnabled
        end
    end
end

local function applyAutoDraft(runtime, scenario, heroBridge)
    local count = 0
    runtime.nextEncounterId = scenario
    runtime.nextIsBoss = false
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        local m = runtime.heroGifts and runtime.heroGifts[pid]
        if h and m and isValid(h) then
            local offer = GiftDraft.generateOffer(runtime, pid, 1)
            if #offer > 0 then
                local feats = {}
                for i = 1, #offer do
                    feats[i] = offer[i].feat or GiftDraft.buildCandidateFeature(runtime, pid, offer[i], 1)
                end
                local choice0 = (heroBridge and heroBridge:pickGift(feats)) or 0
                local choice1 = math.max(1, math.min(#offer, choice0 + 1))
                GiftDraft.applyChoice(runtime, pid, offer, choice1, 1)
                count = count + 1
            end
        end
    end
    return count
end

local state = {
    runtime = nil,
    heroBots = nil,
    heroBridge = nil,
    bridge = nil,
    scenario = "trolls",
    act = 1,
    densityMode = "pkg9",
    teamPreset = "v1_classic",
    giftMode = "all4",
    draftCount = 0,
    heroStrategy = "balanced",
    heroPolicyMode = "scripted",
    heroPolicyPath = nil,
    controlledHeroPids = nil,
    controlledBackend = "lua_policy",
    hordePolicyMode = "external",
    hordePolicyPath = nil,
    obsVersion = nil,
    rewardVersion = nil,
    domainRand = false,
    orderCadence = 0.2,
    decisionDt = 0.5,
    maxTime = 35.0,
    syncMode = "live_decide",
    elapsed = 0.0,
    done = false,
    outcome = "init",
    lastProgressAt = 0.0,
    lastDmg = 0.0,
    lastKills = 0,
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
    local encState = rt.manager and rt.manager:getState()
    local pol = encState and encState.reinforcementPolicy
    local reinfActive = pol and pol.enabled == true
    if not reinfActive and aliveEnemies == 0 and aliveBosses == 0 and pending == 0 and state.elapsed > 1.0 then
        return true, "victory"
    end
    if state.elapsed >= state.maxTime - 1e-6 then
        return true, "timeout"
    end
    local stats = rt.adapter.getStats()
    local dmg = stats.damageDealt or 0
    local kills = rt.enemyKills or 0
    if dmg > state.lastDmg + 0.5 or kills > state.lastKills then
        state.lastDmg = dmg
        state.lastKills = kills
        state.lastProgressAt = state.elapsed
    end
    if (state.elapsed - state.lastProgressAt) >= 24.0 then
        return true, "softlock"
    end
    return false, "running"
end

local function advanceSlice(dt)
    local remaining = math.max(0.0, dt)
    local sub = 0.1
    while remaining > 1e-6 do
        local chunk = math.min(sub, remaining)
        state.heroBridge:step(state.runtime, chunk)
        state.runtime:tick(chunk)
        state.elapsed = state.elapsed + chunk
        remaining = remaining - chunk
    end
end

local function collectCurrentMetrics()
    local rt = state.runtime
    local stats = rt.adapter.getStats()
    local dt = rt:getDensityTelemetry()
    local m = state.bridge:getEpisodeMetrics()
    m.scenario = state.scenario
    m.encounter_id = rt.encounterId or state.scenario
    m.act = dt.act or state.act
    m.density_mode = dt.densityMode or state.densityMode
    m.peak_live_enemies = dt.peakLiveEnemies or 0
    m.live_cap = dt.liveCap or 0
    m.max_pending_spawns = dt.maxPendingSpawns or 0
    m.primary_spawned = dt.primarySpawned or 0
    m.summoned_spawned = dt.summonedSpawned or 0
    m.overlapping_waves = dt.overlappingWaves == true
    m.team_preset = state.teamPreset
    m.gift_mode = state.giftMode
    m.gift_draft_count = state.draftCount
    m.hero_strategy = state.heroStrategy
    m.hero_policy_mode = state.heroPolicyMode
    m.sync_mode = state.syncMode
    m.enemy_kills = rt.enemyKills or 0
    m.hero_deaths = rt.heroDeaths or 0
    m.total_damage_dealt = round6(stats.damageDealt or 0)
    m.hero_damage_taken = round6(stats.heroDamageTaken or 0)
    m.abilities_cast = stats.abilitiesCast or 0
    m.runtime_error_count = stats.runtimeErrors or 0
    m.outcome = state.outcome
    return m
end

local function handleReset(req)
    local seed = tonumber(req.seed) or 42
    state.scenario = tostring(req.scenario or "trolls")
    state.act = math.max(1, math.min(3, math.floor(tonumber(req.act) or 1)))
    state.densityMode = (req.density_mode == "legacy") and "legacy" or "pkg9"
    state.teamPreset = tostring(req.team_preset or "v1_classic")
    state.giftMode = (req.gift_mode == "draft") and "draft" or "all4"
    state.heroStrategy = tostring(req.hero_strategy or "balanced")
    state.heroPolicyMode = tostring(req.hero_policy_mode or "scripted")
    state.heroPolicyPath = resolvePath(req.hero_policy_path)
    state.controlledHeroPids = (type(req.controlled_hero_pids) == "table") and req.controlled_hero_pids or { 0, 1, 2, 3 }
    state.controlledBackend = tostring(req.controlled_backend or (state.heroPolicyPath and "lua_policy" or "external"))
    state.hordePolicyMode = tostring(req.horde_policy_mode or req.policy_mode or "external")
    state.hordePolicyPath = resolvePath(req.horde_policy_path or req.policy_path)
    state.obsVersion = (req.obs_version ~= nil) and ((tonumber(req.obs_version) == 2) and 2 or 1) or nil
    state.rewardVersion = (req.reward_version ~= nil) and ((tonumber(req.reward_version) == 2) and 2 or 1) or nil
    state.domainRand = req.domain_rand == true
    state.orderCadence = math.max(0.05, tonumber(req.order_cadence) or 0.2)
    state.decisionDt = math.max(0.05, tonumber(req.decision_dt) or 0.5)
    state.maxTime = math.max(1.0, tonumber(req.max_time) or 35.0)
    local syncMode = tostring(req.sync_mode or "live_decide")
    if syncMode ~= "live_decide" and syncMode ~= "step_sync" then
        error("Invalid sync_mode: " .. syncMode)
    end
    state.syncMode = syncMode
    local phys = (type(req.physics) == "table") and req.physics or nil
    local obsNoise = (req.obs_noise_std ~= nil) and tonumber(req.obs_noise_std) or (state.domainRand and 0.02 or 0.0)

    if state.bridge and state.bridge._attached then
        pcall(state.bridge.detach, state.bridge)
    end
    if state.heroBridge and state.heroBridge._attached then
        pcall(state.heroBridge.detach, state.heroBridge)
    end

    if not state.runtime then
        state.runtime = Runtime.create({
            repoRoot = ROOT,
            seed = seed,
            profile = req.profile or "inner_3840",
            domainRand = state.domainRand,
            orderCadence = state.orderCadence,
            physics = phys,
            teamPreset = state.teamPreset,
            giftMode = state.giftMode,
            act = state.act,
            densityMode = state.densityMode,
        })
        state.heroBots = HeroBots.new({ strategy = state.heroStrategy })
    else
        state.runtime:reset({
            seed = seed,
            domainRand = state.domainRand,
            orderCadence = state.orderCadence,
            physics = phys,
            teamPreset = state.teamPreset,
            giftMode = state.giftMode,
            act = state.act,
            densityMode = state.densityMode,
        })
        state.heroBots:reset({ strategy = state.heroStrategy })
    end

    state.runtime:startEncounter(state.scenario, { act = state.act, densityMode = state.densityMode })
    ensureDensityLimits(state.runtime, state.act, state.densityMode)

    local heroOpts = {
        mode = state.heroPolicyMode,
        syncMode = "live_decide",
        policyPath = state.heroPolicyPath,
        controlledHeroPids = state.controlledHeroPids,
        controlledBackend = state.controlledBackend,
        heroStrategy = state.heroStrategy,
        useBridgeScripted = true,
        obsNoiseStd = 0.0,
    }
    state.heroBridge = HeroPolicyBridge.new(heroOpts)
    state.heroBridge:attach(state.runtime, heroOpts)
    if state.heroPolicyMode == "lua_policy" or state.heroPolicyMode == "mixed" then
        assert(state.heroBridge.policyLoaded, "Failed to load Hero policy: " .. tostring(state.heroPolicyPath))
    end

    state.bridge = HordePolicyBridge.new({
        mode = state.hordePolicyMode,
        syncMode = state.syncMode,
        policyPath = state.hordePolicyPath,
        obsVersion = state.obsVersion,
        rewardVersion = state.rewardVersion,
        obsNoiseStd = obsNoise,
    })
    local loaded = state.bridge:attach(state.runtime, {
        mode = state.hordePolicyMode,
        syncMode = state.syncMode,
        policyPath = state.hordePolicyPath,
        obsVersion = state.obsVersion,
        rewardVersion = state.rewardVersion,
        obsNoiseStd = obsNoise,
    })
    if state.hordePolicyMode == "lua_policy" then
        assert(loaded and state.bridge.policyLoaded,
            "Failed to load Horde policy: " .. tostring(state.hordePolicyPath) .. " (" .. tostring(state.bridge.policyStatus) .. ")")
    end

    state.draftCount = 0
    if state.giftMode == "draft" then
        state.draftCount = applyAutoDraft(state.runtime, state.scenario, state.heroBridge)
    end

    state.elapsed = 0.0
    state.done = false
    state.outcome = "running"
    state.lastProgressAt = 0.0
    state.lastDmg = 0.0
    state.lastKills = 0

    -- Warmup cleanly until wave 0 spawns (0.05s sub-ticks for deterministic step_sync parity).
    local warmGuard = 0
    while warmGuard < 160 do
        local _, aliveEnemies, aliveBosses = countAlive(state.runtime)
        if aliveEnemies > 0 or aliveBosses > 0 then
            break
        end
        local doneNow, outNow = evaluateOutcome()
        if doneNow then
            state.done, state.outcome = doneNow, outNow
            break
        end
        advanceSlice(0.05)
        warmGuard = warmGuard + 1
    end

    if not state.done then
        state.done, state.outcome = evaluateOutcome()
    end

    local pack = state.bridge:stepRewardAndCollect(state.runtime, {
        includeRewards = false,
        includeDeadThisStep = false,
    })
    local metrics = collectCurrentMetrics()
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
    assert(state.runtime ~= nil and state.bridge ~= nil, "Worker must be reset before step")
    if req.sync_mode ~= nil and req.sync_mode ~= "" then
        state.syncMode = tostring(req.sync_mode)
        state.bridge:setSyncMode(state.syncMode)
    end
    if req.mode ~= nil and req.mode ~= "" then
        local nextMode = tostring(req.mode)
        local nextPath = (req.policy_path ~= nil) and resolvePath(req.policy_path) or state.hordePolicyPath
        if nextMode ~= state.hordePolicyMode or nextPath ~= state.hordePolicyPath then
            state.hordePolicyMode = nextMode
            state.hordePolicyPath = nextPath
            state.bridge:setMode(state.hordePolicyMode, state.hordePolicyPath)
        end
    end
    if state.hordePolicyMode == "external" then
        state.bridge:setExternalActions(req.actions or {})
    end

    local decisionDt = tonumber(req.dt)
    if not decisionDt then
        if state.domainRand then
            decisionDt = roundToSubstep(RandomFloat(0.25, 0.7))
        else
            decisionDt = state.decisionDt
        end
    end
    decisionDt = math.max(0.05, decisionDt)

    if not state.done then
        if state.hordePolicyMode == "lua_policy" and state.syncMode == "step_sync" then
            state.bridge:prepareSyncedLuaActions(state.runtime)
        end
        advanceSlice(decisionDt)
        state.done, state.outcome = evaluateOutcome()

        local waitGuard = 0
        while not state.done and waitGuard < 200 do
            local _, aliveEnemies = countAlive(state.runtime)
            if aliveEnemies > 0 then break end
            advanceSlice(0.05)
            state.done, state.outcome = evaluateOutcome()
            waitGuard = waitGuard + 1
        end
    end

    local pack = state.bridge:stepRewardAndCollect(state.runtime, {
        includeRewards = true,
        includeDeadThisStep = true,
    })
    local metrics = collectCurrentMetrics()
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
    local mode = tostring(req.horde_policy_mode or req.policy_mode or "baseline")
    local polPath = resolvePath(req.horde_policy_path or req.policy_path)
    local maxTime = math.max(1.0, tonumber(req.max_time) or 35.0)
    local decisionDt = math.max(0.05, tonumber(req.decision_dt) or 0.5)

    local resetReq = {
        seed = req.seed or 9001,
        scenario = req.scenario or "trolls",
        act = req.act or 1,
        density_mode = req.density_mode or "pkg9",
        team_preset = req.team_preset or "v1_classic",
        gift_mode = req.gift_mode or "all4",
        hero_strategy = req.hero_strategy or "balanced",
        hero_policy_mode = req.hero_policy_mode or "scripted",
        hero_policy_path = req.hero_policy_path,
        controlled_hero_pids = req.controlled_hero_pids,
        controlled_backend = req.controlled_backend,
        horde_policy_mode = mode,
        horde_policy_path = polPath,
        obs_version = req.obs_version,
        reward_version = req.reward_version,
        obs_noise_std = 0.0,
        domain_rand = req.domain_rand == true,
        order_cadence = req.order_cadence or 0.2,
        decision_dt = decisionDt,
        max_time = maxTime,
        sync_mode = req.sync_mode or "live_decide",
        physics = req.physics,
    }
    handleReset(resetReq)

    -- Match eval_pkg9_zeroshot.lua cadence exactly (0.1s sub-tick, reward collect every decisionDt).
    local elapsed = state.elapsed
    local nextDecAt = elapsed + decisionDt
    local subDt = 0.1
    local outcome = state.outcome
    while not state.done and elapsed < maxTime - 1e-6 do
        local chunk = math.min(subDt, maxTime - elapsed)
        advanceSlice(chunk)
        elapsed = state.elapsed
        if elapsed >= nextDecAt - 1e-6 then
            state.bridge:stepRewardAndCollect(state.runtime, { includeRewards = true })
            nextDecAt = nextDecAt + decisionDt
        end
        local doneNow, outNow = evaluateOutcome()
        if doneNow then
            state.done = true
            outcome = outNow
            break
        end
    end
    state.outcome = outcome
    state.bridge:stepRewardAndCollect(state.runtime, { includeRewards = true })

    local metrics = collectCurrentMetrics()
    local summary = {
        outcome = state.outcome,
        duration_s = round6(state.elapsed),
        scenario = state.scenario,
        act = metrics.act,
        density_mode = metrics.density_mode,
        team_preset = state.teamPreset,
        gift_mode = state.giftMode,
        hero_strategy = state.heroStrategy,
        hero_policy_mode = state.heroPolicyMode,
        policy_mode = mode,
        policy_loaded = state.bridge.policyLoaded,
        obs_dim = metrics.obs_dim,
        obs_version = metrics.obs_version,
        reward_version = metrics.reward_version,
        peak_live_enemies = metrics.peak_live_enemies,
        live_cap = metrics.live_cap,
        enemy_kills = metrics.enemy_kills,
        hero_deaths = metrics.hero_deaths,
        runtime_errors = metrics.runtime_error_count,
    }
    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = true,
        outcome = state.outcome,
        metrics = metrics,
        summary = summary,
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
