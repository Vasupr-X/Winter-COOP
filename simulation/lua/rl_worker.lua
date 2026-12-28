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
local HeroPolicyBridge = require("hero_policy_bridge")
local GiftDraft = require("gift_draft")

local BOSS_SCENARIOS = {
    ogre_duo = true,
    boss_ogre_duo = true,
    treant = true,
    boss_treant = true,
    enigma = true,
    boss_enigma = true,
    razor = true,
    boss_razor = true,
    jakiro = true,
    boss_jakiro = true,
    aa = true,
    ancient_apparition = true,
    boss_ancient_apparition = true,
    et = true,
    elder_titan = true,
    boss_elder_titan = true,
    mirror = true,
    mirror_copies = true,
    boss_mirror_copies = true,
}

local BASE_FOUR_HEROES = {
    juggernaut = true,
    puck = true,
    bounty_hunter = true,
    sven = true,
}

local function normalizeGiftMode(raw)
    if raw == nil or raw == "" then
        return "all4", false
    end
    local m = tostring(raw)
    if m == "all" or m == "all4" then
        return "all4", false
    elseif m == "draft" then
        return "draft", false
    elseif m == "none" then
        return "draft", true
    end
    error("Invalid gift_mode: " .. m)
end

local function hasOnlyBaseFourHeroes(runtime)
    local loadouts = runtime and runtime.heroLoadouts or {}
    if #loadouts == 0 then return true end
    for i = 1, #loadouts do
        if not BASE_FOUR_HEROES[loadouts[i].kind] then
            return false
        end
    end
    return true
end

local function formatDraftEvent(ev)
    if type(ev) ~= "table" then return ev end
    return {
        t = ev.t,
        type = ev.type,
        hero_id = ev.hero_id,
        hero = ev.hero,
        stage = ev.stage,
        offered = json.array(ev.offered or {}),
        chosen_idx = ev.chosen_idx,
        chosen_kind = ev.chosen_kind,
        chosen_id = ev.chosen_id,
        chosen_title = ev.chosen_title,
        owned_personal = json.array(ev.owned_personal or {}),
        owned_common = json.array(ev.owned_common or {}),
    }
end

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
    heroBridge = nil,
    useHeroBridge = false,
    trainSide = "horde",
    scenario = "trolls",
    teamPreset = "v1_classic",
    heroes = nil,
    giftMode = "all4",
    skipDraft = false,
    heroStrategy = "balanced",
    domainRand = false,
    orderCadence = 0.2,
    maxTime = 75.0,
    syncMode = "live_decide",
    policyMode = "external",
    policyPath = nil,
    hordePolicyMode = "external",
    hordePolicyPath = nil,
    heroPolicyMode = "scripted",
    heroPolicyPath = nil,
    controlledHeroPids = nil,
    controlledBackend = "external",
    pendingDraft = {},
    draftEvents = {},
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
    if not BOSS_SCENARIOS[state.scenario] then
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

local function applyPendingDrafts(rawChoices)
    if not state.pendingDraft or next(state.pendingDraft) == nil then
        return
    end
    local choices = (type(rawChoices) == "table") and rawChoices or {}
    local ids = {}
    for hid in pairs(state.pendingDraft) do
        ids[#ids + 1] = hid
    end
    table.sort(ids)
    for i = 1, #ids do
        local hid = ids[i]
        local entry = state.pendingDraft[hid]
        local rawPick = choices[hid]
        if rawPick == nil then rawPick = choices[tostring(entry.pid)] end
        local choice0 = tonumber(rawPick)
        if choice0 == nil or choice0 ~= choice0 then
            choice0 = (state.heroBridge and state.heroBridge:pickGift(entry.features)) or 0
        else
            choice0 = math.floor(choice0)
        end
        local choice1 = math.max(1, math.min(#entry.offer, choice0 + 1))
        local ev = GiftDraft.applyChoice(state.runtime, entry.pid, entry.offer, choice1, entry.stage)
        state.draftEvents[#state.draftEvents + 1] = formatDraftEvent(ev)
        state.pendingDraft[hid] = nil
    end
end

local function runInitialDraftStage()
    state.pendingDraft = {}
    state.draftEvents = {}
    local pendingList = {}
    if state.giftMode ~= "draft" or state.skipDraft then
        return pendingList
    end
    state.runtime.nextEncounterId = state.scenario
    state.runtime.nextIsBoss = (BOSS_SCENARIOS[state.scenario] == true)
    for pid = 0, 3 do
        local h = state.runtime.team and state.runtime.team[pid]
        local m = state.runtime.heroGifts and state.runtime.heroGifts[pid]
        if h and m and (not h.IsNull or not h:IsNull()) then
            local offer = GiftDraft.generateOffer(state.runtime, pid, 1)
            if #offer > 0 then
                local feats = {}
                for i = 1, #offer do
                    local f = offer[i].feat or GiftDraft.buildCandidateFeature(state.runtime, pid, offer[i], 1)
                    feats[i] = json.array(f)
                end
                local featsJson = json.array(feats)
                local hid = "h_" .. tostring(pid)
                local isExtControlled = (state.trainSide == "heroes")
                    and state.heroBridge ~= nil
                    and state.heroBridge:_isHeroControlled(pid)
                    and state.heroBridge:_heroBackend(pid) == "external"
                if isExtControlled then
                    state.pendingDraft[hid] = {
                        pid = pid,
                        hid = hid,
                        stage = 1,
                        offer = offer,
                        features = feats,
                    }
                    pendingList[#pendingList + 1] = {
                        hero_id = hid,
                        pid = pid,
                        stage = 1,
                        features = featsJson,
                        candidates = featsJson,
                    }
                else
                    local choice0 = (state.heroBridge and state.heroBridge:pickGift(feats)) or 0
                    local choice1 = math.max(1, math.min(#offer, choice0 + 1))
                    local ev = GiftDraft.applyChoice(state.runtime, pid, offer, choice1, 1)
                    state.draftEvents[#state.draftEvents + 1] = formatDraftEvent(ev)
                end
            end
        end
    end
    return pendingList
end

local function collectCurrentMetrics()
    local stats = state.runtime.adapter.getStats()
    local metrics
    if state.trainSide == "heroes" and state.heroBridge then
        metrics = state.heroBridge:getEpisodeMetrics()
        metrics.horde_policy_mode = state.hordePolicyMode
        metrics.horde_policy_loaded = state.bridge and state.bridge.policyLoaded or false
        metrics.horde_policy_load_count = state.bridge and (state.bridge.policyLoadCount or 0) or 0
        metrics.sync_mode = state.syncMode
    else
        metrics = state.bridge:getEpisodeMetrics()
        metrics.sync_mode = state.syncMode
    end
    metrics.train_side = state.trainSide
    metrics.team_preset = state.teamPreset
    metrics.gift_mode = state.giftMode
    metrics.gift_draft_count = #state.draftEvents
    metrics.hero_strategy = state.heroStrategy
    metrics.enemy_kills = state.runtime.enemyKills or 0
    metrics.hero_deaths = state.runtime.heroDeaths or 0
    metrics.total_damage_dealt = stats.damageDealt or 0
    metrics.hero_damage_taken = stats.heroDamageTaken or 0
    metrics.abilities_cast = stats.abilitiesCast or 0
    metrics.runtime_error_count = stats.runtimeErrors or 0
    metrics.outcome = state.outcome
    return metrics
end

local function handleReset(req)
    local seed = tonumber(req.seed) or 42
    local trainSide = tostring(req.train_side or "horde")
    if trainSide ~= "horde" and trainSide ~= "heroes" then
        error("Invalid train_side: " .. trainSide)
    end
    state.trainSide = trainSide
    state.scenario = tostring(req.scenario or "trolls")
    state.heroStrategy = tostring(req.hero_strategy or "balanced")
    state.domainRand = req.domain_rand == true
    state.orderCadence = math.max(0.05, tonumber(req.order_cadence) or 0.2)
    state.maxTime = math.max(1.0, tonumber(req.max_time) or 75.0)
    local syncMode = tostring(req.sync_mode or "live_decide")
    if syncMode ~= "live_decide" and syncMode ~= "step_sync" then
        error("Invalid sync_mode: " .. syncMode)
    end
    state.syncMode = syncMode

    local defaultPreset = (trainSide == "heroes") and "v2_core" or "v1_classic"
    state.teamPreset = tostring(req.team_preset or defaultPreset)
    state.heroes = (type(req.heroes) == "table" and #req.heroes > 0) and req.heroes or nil

    local giftMode, skipDraft = normalizeGiftMode(req.gift_mode)
    state.giftMode = giftMode
    state.skipDraft = skipDraft

    if trainSide == "heroes" then
        state.hordePolicyMode = tostring(req.horde_policy_mode or "baseline")
        state.hordePolicyPath = req.horde_policy_path
        state.heroPolicyMode = tostring(req.hero_policy_mode or req.policy_mode or "external")
        state.heroPolicyPath = req.hero_policy_path or req.policy_path
        state.policyMode = state.heroPolicyMode
        state.policyPath = state.heroPolicyPath
    else
        state.hordePolicyMode = tostring(req.horde_policy_mode or req.policy_mode or "external")
        state.hordePolicyPath = req.horde_policy_path or req.policy_path
        state.heroPolicyMode = tostring(req.hero_policy_mode or "scripted")
        state.heroPolicyPath = req.hero_policy_path
        state.policyMode = state.hordePolicyMode
        state.policyPath = state.hordePolicyPath
    end
    state.controlledHeroPids = (type(req.controlled_hero_pids) == "table") and req.controlled_hero_pids or nil
    state.controlledBackend = tostring(req.controlled_backend or (state.heroPolicyPath and "lua_policy" or "external"))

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
            teamPreset = state.teamPreset,
            heroes = state.heroes,
            giftMode = state.giftMode,
        })
        state.heroBots = HeroBots.new({ strategy = state.heroStrategy })
        state.bridge = HordePolicyBridge.new({
            mode = state.hordePolicyMode,
            syncMode = state.syncMode,
            policyPath = state.hordePolicyPath,
        })
        state.bridge:attach(state.runtime, {
            mode = state.hordePolicyMode,
            syncMode = state.syncMode,
            policyPath = state.hordePolicyPath,
        })
    else
        state.runtime:reset({
            seed = seed,
            domainRand = state.domainRand,
            orderCadence = state.orderCadence,
            physics = phys,
            scenario = state.scenario,
            teamPreset = state.teamPreset,
            heroes = state.heroes,
            giftMode = state.giftMode,
        })
        state.heroBots:reset({ strategy = state.heroStrategy })
        state.bridge:setSyncMode(state.syncMode)
        state.bridge:setMode(state.hordePolicyMode, state.hordePolicyPath)
        state.bridge:resetEpisode(state.runtime)
    end

    state.useHeroBridge = (state.trainSide == "heroes")
        or (state.heroPolicyMode ~= "scripted")
        or (not hasOnlyBaseFourHeroes(state.runtime))

    if state.useHeroBridge then
        local heroOpts = {
            mode = state.heroPolicyMode,
            syncMode = state.syncMode,
            policyPath = state.heroPolicyPath,
            controlledHeroPids = state.controlledHeroPids or { 0, 1, 2, 3 },
            controlledBackend = state.controlledBackend,
            heroStrategy = state.heroStrategy,
        }
        if not state.heroBridge then
            state.heroBridge = HeroPolicyBridge.new({
                mode = state.heroPolicyMode,
                syncMode = state.syncMode,
                policyPath = state.heroPolicyPath,
                controlledHeroPids = heroOpts.controlledHeroPids,
                controlledBackend = state.controlledBackend,
                heroStrategy = state.heroStrategy,
                heroBots = state.heroBots,
            })
            state.heroBridge:attach(state.runtime, heroOpts)
        else
            if not state.heroBridge._attached then
                state.heroBridge:attach(state.runtime, heroOpts)
            else
                state.heroBridge:setSyncMode(state.syncMode)
                state.heroBridge:setMode(state.heroPolicyMode, state.heroPolicyPath, heroOpts)
                state.heroBridge:resetEpisode(state.runtime)
            end
        end
    elseif state.heroBridge and state.heroBridge._attached then
        state.heroBridge:detach()
    end

    -- Apply Stage 1 3x3 gift draft before initial wave warmup.
    local pendingDraftList = runInitialDraftStage()
    -- If caller supplied gift_choices in reset (e.g. deterministic parity check), apply immediately before warmup!
    if req.gift_choices and state.pendingDraft and next(state.pendingDraft) ~= nil then
        applyPendingDrafts(req.gift_choices)
        pendingDraftList = {}
    end

    state.elapsed = 0.0
    state.done = false
    state.outcome = "running"
    state.lastProgressAt = 0.0
    state.lastDmg = 0.0
    state.lastKills = 0
    state.oobSince = nil

    -- Warmup in exact 0.05s sub-ticks and stop on the VERY FIRST sub-tick where wave 0 spawns,
    -- guaranteeing identical initial snapshots for "external" and "lua_policy"+"step_sync".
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

    local activeBridge = (state.trainSide == "heroes") and state.heroBridge or state.bridge
    local pack = activeBridge:stepRewardAndCollect(state.runtime, {
        includeRewards = false,
        includeDeadThisStep = false,
    })
    local metrics = collectCurrentMetrics()
    for k, v in pairs(pack.metrics or {}) do
        if metrics[k] == nil then metrics[k] = v end
    end

    local resp = {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = state.done,
        outcome = state.outcome,
        global_obs = pack.global_obs,
        agents = pack.agents,
        metrics = metrics,
    }
    if state.trainSide == "heroes" and #pendingDraftList > 0 then
        resp.pending_draft = json.array(pendingDraftList)
    end
    return resp
end

local function handleStep(req)
    assert(state.runtime ~= nil, "Worker must be reset before step")

    if req.sync_mode ~= nil and req.sync_mode ~= "" then
        local nextSync = tostring(req.sync_mode)
        if nextSync ~= state.syncMode then
            state.syncMode = nextSync
            state.bridge:setSyncMode(state.syncMode)
            if state.heroBridge then state.heroBridge:setSyncMode(state.syncMode) end
        end
    end

    if state.trainSide == "heroes" then
        if req.mode ~= nil and req.mode ~= "" then
            local nextMode = tostring(req.mode)
            local pathChanged = (req.policy_path ~= nil and req.policy_path ~= state.heroPolicyPath)
            if nextMode ~= state.heroPolicyMode or pathChanged then
                state.heroPolicyMode = nextMode
                state.policyMode = nextMode
                if req.policy_path ~= nil then
                    state.heroPolicyPath = req.policy_path
                    state.policyPath = req.policy_path
                end
                state.heroBridge:setMode(state.heroPolicyMode, state.heroPolicyPath)
            end
        end
        if state.heroPolicyMode == "external" or (state.heroPolicyMode == "mixed" and state.controlledBackend == "external") then
            state.heroBridge:setExternalActions(req.actions or {})
        end
    else
        if req.mode ~= nil and req.mode ~= "" then
            local nextMode = tostring(req.mode)
            local pathChanged = (req.policy_path ~= nil and req.policy_path ~= state.hordePolicyPath)
            if nextMode ~= state.hordePolicyMode or pathChanged then
                state.hordePolicyMode = nextMode
                state.policyMode = nextMode
                if req.policy_path ~= nil then
                    state.hordePolicyPath = req.policy_path
                    state.policyPath = req.policy_path
                end
                state.bridge:setMode(state.hordePolicyMode, state.hordePolicyPath)
            end
        end
        if state.hordePolicyMode == "external" then
            state.bridge:setExternalActions(req.actions or {})
        end
    end

    -- Apply any pending controlled-hero gift draft choices before advancing the first combat slice.
    if state.pendingDraft and next(state.pendingDraft) ~= nil then
        applyPendingDrafts(req.gift_choices)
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
        -- Parity mode: evaluate exported pure-Lua policies at the exact same step boundary as Python external.
        if state.hordePolicyMode == "lua_policy" and state.syncMode == "step_sync" then
            state.bridge:prepareSyncedLuaActions(state.runtime)
        end
        if state.heroBridge and state.syncMode == "step_sync"
            and (state.heroPolicyMode == "lua_policy" or (state.heroPolicyMode == "mixed" and state.controlledBackend == "lua_policy")) then
            state.heroBridge:prepareSyncedLuaActions(state.runtime)
        end

        advanceSlice(decisionDt)
        state.done, state.outcome = evaluateOutcome()

        -- If between reinforcement waves in a normal encounter (0 active foes, episode still running),
        -- advance cleanly in 0.05s sub-ticks until the next wave spawns or episode terminates.
        local waitGuard = 0
        while not state.done and waitGuard < 240 do
            local _, aliveEnemies, aliveBosses = countAlive(state.runtime)
            if aliveEnemies > 0 or (BOSS_SCENARIOS[state.scenario] and aliveBosses > 0) then
                break
            end
            advanceSlice(0.05)
            state.done, state.outcome = evaluateOutcome()
            waitGuard = waitGuard + 1
        end
    end

    local activeBridge = (state.trainSide == "heroes") and state.heroBridge or state.bridge
    local pack = activeBridge:stepRewardAndCollect(state.runtime, {
        includeRewards = true,
        includeDeadThisStep = true,
    })
    local metrics = collectCurrentMetrics()
    for k, v in pairs(pack.metrics or {}) do
        if metrics[k] == nil then metrics[k] = v end
    end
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
    local trainSide = tostring(req.train_side or "horde")
    local mode
    if trainSide == "heroes" then
        mode = tostring(req.hero_policy_mode or req.policy_mode or "scripted")
    else
        mode = tostring(req.horde_policy_mode or req.policy_mode or "baseline")
    end
    local resetReq = {
        seed = req.seed or 42,
        train_side = trainSide,
        scenario = req.scenario or "trolls",
        team_preset = req.team_preset,
        heroes = req.heroes,
        gift_mode = req.gift_mode,
        hero_strategy = req.hero_strategy or "balanced",
        domain_rand = req.domain_rand == true,
        order_cadence = req.order_cadence or 0.2,
        max_time = req.max_time or 75.0,
        sync_mode = req.sync_mode or "live_decide",
        policy_mode = mode,
        policy_path = req.policy_path,
        horde_policy_mode = req.horde_policy_mode,
        horde_policy_path = req.horde_policy_path,
        hero_policy_mode = req.hero_policy_mode,
        hero_policy_path = req.hero_policy_path,
        controlled_hero_pids = req.controlled_hero_pids,
        controlled_backend = req.controlled_backend,
        physics = req.physics,
    }
    local resp = handleReset(resetReq)
    local steps = 0
    local maxSteps = math.ceil((state.maxTime / 0.1) + 50)
    while not state.done and steps < maxSteps do
        steps = steps + 1
        resp = handleStep({
            mode = mode,
            policy_path = (trainSide == "heroes") and state.heroPolicyPath or state.hordePolicyPath,
            sync_mode = state.syncMode,
        })
    end
    local stats = state.runtime.adapter.getStats()
    local botSum = state.heroBots:getSummary()
    local activeBridge = (trainSide == "heroes") and state.heroBridge or state.bridge
    local metrics = collectCurrentMetrics()
    for k, v in pairs(activeBridge:getEpisodeMetrics() or {}) do
        if metrics[k] == nil then metrics[k] = v end
    end
    metrics.hero_casts_sent = botSum.casts_sent
    metrics.hero_dodges = botSum.dodges_triggered
    metrics.steps = steps

    local summary = {
        outcome = state.outcome,
        duration_s = math.floor(state.elapsed * 100 + 0.5) / 100,
        train_side = trainSide,
        team_preset = state.teamPreset,
        gift_mode = state.giftMode,
        gift_draft_count = #state.draftEvents,
        sync_mode = state.syncMode,
        policy_mode = mode,
        policy_loaded = activeBridge.policyLoaded,
        horde_policy_mode = state.hordePolicyMode,
        horde_policy_loaded = state.bridge.policyLoaded,
        hero_policy_mode = state.heroPolicyMode,
        hero_policy_loaded = state.heroBridge and state.heroBridge.policyLoaded or false,
        hero_strategy = state.heroStrategy,
        enemy_kills = state.runtime.enemyKills or 0,
        hero_deaths = state.runtime.heroDeaths or 0,
        total_damage_dealt = math.floor((stats.damageDealt or 0) * 10 + 0.5) / 10,
        steps = steps,
    }

    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = true,
        outcome = state.outcome,
        global_obs = resp.global_obs,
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
