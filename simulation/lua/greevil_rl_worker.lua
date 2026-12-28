-- Persistent Stdio JSON-Line Worker for GreevilAI Evacuation Pack Coordination MARL (Track 6A-3).
-- Strictly silences global print() BEFORE loading Winter Coop modules so stdout contains ONLY
-- single-line JSON responses.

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
    local root = src:match("^(.*)/simulation/lua/greevil_rl_worker%.lua$")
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
local GreevilBridge = require("greevil_policy_bridge")

local SAFE_ROOMS = { "left", "right", "bottom" }
local TEAM_PRESETS = { "v1_classic", "v2_core" }

local function sendJson(obj)
    real_stdout:write(json.encode(obj) .. "\n")
    real_stdout:flush()
end

-- Simple deterministic integer hash for balanced safe-room / team / spawn variety per seed.
local function hashSeed(seed, salt)
    local h = (math.floor(tonumber(seed) or 1) * 1103515245 + (salt or 0) * 12345 + 1013904223) % 2147483648
    h = ((h % 65536) * 40503 + math.floor(h / 65536) * 26543) % 2147483648
    return h
end

local function unitRand(seed, salt)
    return (hashSeed(seed, salt) % 100000) / 100000.0
end

local function pickSafeRoom(seed, explicit)
    if explicit and explicit ~= "" then return tostring(explicit) end
    local idx = (math.abs(math.floor(tonumber(seed) or 0)) % #SAFE_ROOMS) + 1
    return SAFE_ROOMS[idx]
end

local function pickTeamPreset(seed, explicit)
    if explicit and explicit ~= "" then return tostring(explicit) end
    local idx = (math.abs(math.floor(tonumber(seed) or 0)) % #TEAM_PRESETS) + 1
    return TEAM_PRESETS[idx]
end

-- Scatter heroes deterministically inside the inner court (|x|,|y| <= 820) so evacuation plays out
-- from realistic end-of-fight positions while staying cleanly inside the Greevil spawn ring (r>=1150).
local function scatterHeroes(runtime, seed)
    local center = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }
    local nav = runtime.nav
    local cxOff = (unitRand(seed, 101) - 0.5) * 1040.0 -- [-520, +520]
    local cyOff = (unitRand(seed, 102) - 0.5) * 1040.0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if h and (not h.IsNull or not h:IsNull()) and h:IsAlive() then
            local jx = (unitRand(seed, 200 + pid * 13) - 0.5) * 560.0
            local jy = (unitRand(seed, 201 + pid * 13) - 0.5) * 560.0
            local tx = math.max(-820.0, math.min(820.0, center.x + cxOff + jx))
            local ty = math.max(-820.0, math.min(820.0, center.y + cyOff + jy))
            if nav and nav.isTraversable and not nav:isTraversable(tx, ty, 32) then
                tx, ty = center.x, center.y
            end
            local gp = GetGroundPosition(Vector(tx, ty, center.z or -128), h)
            h:SetAbsOrigin(gp)
        end
    end
end

local state = {
    runtime = nil,
    bridge = nil,
    policyMode = "external",
    policyPath = nil,
    syncMode = "live_decide",
    safeRoomId = "left",
    teamPreset = "v1_classic",
    spawnScatter = true,
    decisionDt = 0.2,
    maxTime = 35.0,
    elapsed = 0.0,
    done = false,
    outcome = "init",
    seed = 42,
}

local function advanceSlice(dt)
    local remaining = math.max(0, dt)
    local sub = 0.1
    local allSafe = false
    while remaining > 1e-6 do
        local chunk = math.min(sub, remaining)
        local ok, doneNow = pcall(state.runtime.tickEvacuation, state.runtime, chunk)
        if not ok then
            state.bridge.ep.bridgeErrors = state.bridge.ep.bridgeErrors + 1
            return true
        end
        state.elapsed = state.elapsed + chunk
        remaining = remaining - chunk
        if doneNow then
            allSafe = true
            break
        end
    end
    return allSafe
end

local function handleReset(req)
    local seed = tonumber(req.seed) or 42
    state.seed = seed
    state.policyMode = tostring(req.policy_mode or "external")
    state.policyPath = req.policy_path
    local syncMode = tostring(req.sync_mode or "live_decide")
    if syncMode ~= "live_decide" and syncMode ~= "step_sync" then
        error("Invalid sync_mode: " .. syncMode)
    end
    state.syncMode = syncMode
    state.decisionDt = math.max(0.1, tonumber(req.decision_dt) or 0.2)
    state.maxTime = math.max(5.0, tonumber(req.max_time) or 35.0)
    state.spawnScatter = (req.spawn_scatter ~= false)
    state.safeRoomId = pickSafeRoom(seed, req.safe_room_id)
    state.teamPreset = pickTeamPreset(seed, req.team_preset)

    if not state.runtime then
        state.runtime = Runtime.create({
            repoRoot = ROOT,
            seed = seed,
            profile = req.profile or "inner_3840",
            teamPreset = state.teamPreset,
            giftMode = "all4",
        })
        state.bridge = GreevilBridge.new({
            mode = state.policyMode,
            syncMode = state.syncMode,
            policyPath = state.policyPath,
            maxEvacTime = state.maxTime,
        })
        state.bridge:attach(state.runtime, {
            mode = state.policyMode,
            syncMode = state.syncMode,
            policyPath = state.policyPath,
            maxEvacTime = state.maxTime,
        })
    else
        state.runtime:reset({
            seed = seed,
            teamPreset = state.teamPreset,
            giftMode = "all4",
        })
        state.bridge.maxEvacTime = state.maxTime
        state.bridge:setSyncMode(state.syncMode)
        state.bridge:setMode(state.policyMode, state.policyPath)
        state.bridge:resetEpisode(state.runtime)
    end

    if state.spawnScatter then
        scatterHeroes(state.runtime, seed)
    end

    -- Deterministically reveal balanced safe room via real AIDirector.selectedSafeRoom field (read by Evac.start).
    local dir = state.runtime.manager and state.runtime.manager.getController and state.runtime.manager:getController() or state.runtime.aiDirector
    if dir then
        dir.selectedSafeRoom = state.safeRoomId
    end

    local evacState = state.runtime:startEvacuation()
    assert(evacState ~= nil, "startEvacuation failed")

    state.elapsed = 0.0
    state.done = false
    state.outcome = "running"

    -- Initial 0.1s tick so heroes move and GreevilAI:updateHeroVelocities captures first observed velocities!
    local allSafe = advanceSlice(0.1)
    if allSafe then
        state.done = true
        state.outcome = "all_safe"
    end

    local pack = state.bridge:stepRewardAndCollect(state.runtime, {
        includeRewards = false,
        done = state.done,
    })
    return {
        ok = true,
        obs_dim = GreevilBridge.OBS_DIM,
        sync_mode = state.syncMode,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = state.done,
        outcome = state.outcome,
        global_obs = pack.global_obs,
        agents = pack.agents,
        metrics = pack.metrics,
    }
end

local function handleStep(req)
    assert(state.runtime ~= nil and state.bridge ~= nil, "Worker must be reset before step")

    if req.sync_mode ~= nil and req.sync_mode ~= "" then
        local ns = tostring(req.sync_mode)
        if ns ~= state.syncMode then
            state.syncMode = ns
            state.bridge:setSyncMode(ns)
        end
    end
    if req.mode ~= nil and req.mode ~= "" then
        local nm = tostring(req.mode)
        local pathChanged = (req.policy_path ~= nil and req.policy_path ~= state.policyPath)
        if nm ~= state.policyMode or pathChanged then
            state.policyMode = nm
            if req.policy_path ~= nil then state.policyPath = req.policy_path end
            state.bridge:setMode(state.policyMode, state.policyPath)
        end
    end

    if state.policyMode == "external" then
        state.bridge:setExternalActions(req.actions or {})
    end

    local dt = math.max(0.1, tonumber(req.dt) or state.decisionDt)
    if not state.done then
        if state.policyMode == "lua_policy" and state.syncMode == "step_sync" then
            state.bridge:prepareSyncedLuaActions(state.runtime)
        end
        local allSafe = advanceSlice(dt)
        if allSafe then
            state.done = true
            state.outcome = "all_safe"
        elseif state.elapsed >= state.maxTime - 1e-6 then
            state.done = true
            state.outcome = "timeout"
        end
    end

    local pack = state.bridge:stepRewardAndCollect(state.runtime, {
        includeRewards = true,
        done = state.done,
    })
    return {
        ok = true,
        obs_dim = GreevilBridge.OBS_DIM,
        sync_mode = state.syncMode,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = state.done,
        outcome = state.outcome,
        global_obs = pack.global_obs,
        agents = pack.agents,
        metrics = pack.metrics,
    }
end

local function handleEvalPolicy(req)
    local mode = tostring(req.policy_mode or "baseline")
    local resp = handleReset({
        seed = req.seed or 42,
        policy_mode = mode,
        policy_path = req.policy_path,
        sync_mode = req.sync_mode or "live_decide",
        safe_room_id = req.safe_room_id,
        team_preset = req.team_preset,
        spawn_scatter = req.spawn_scatter,
        decision_dt = req.decision_dt or 0.2,
        max_time = req.max_time or 35.0,
    })
    local steps = 0
    local maxSteps = math.ceil((state.maxTime / state.decisionDt) + 10)
    while not state.done and steps < maxSteps do
        steps = steps + 1
        resp = handleStep({
            mode = mode,
            policy_path = state.policyPath,
            sync_mode = state.syncMode,
            dt = state.decisionDt,
        })
    end
    local metrics = state.bridge:getEpisodeMetrics()
    metrics.duration_s = math.floor(state.elapsed * 100 + 0.5) / 100
    metrics.outcome = state.outcome
    metrics.team_preset = state.teamPreset
    return {
        ok = true,
        obs_dim = GreevilBridge.OBS_DIM,
        sync_mode = state.syncMode,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        done = true,
        outcome = state.outcome,
        global_obs = resp.global_obs,
        metrics = metrics,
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
