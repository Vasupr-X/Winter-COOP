-- =============================================================================
-- Winter Coop Simulation Lab — Pure-Lua Policy Inference Benchmark (Stage H)
-- Benchmarks latency (us/call), throughput (calls/s), GC allocations (KB),
-- file size, parameter counts, pure-Lua hygiene, and worst-case Source 2
-- 30 Hz (33.33 ms) server frame budget across all exported pure-Lua policies.
-- =============================================================================

package.path = "simulation/lua/?.lua;" .. package.path
local json = require("json")

for i = 1, #arg do
    if arg[i] == "--no-jit" and jit and jit.off then
        jit.off()
    end
end

local FORBIDDEN = {
    "ffi", "io%.", "os%.", "debug%.", "package%.", "require%s*%(",
    "loadfile%s*%(", "dofile%s*%(", "loadstring%s*%(", "%bload%s*%(",
}

local function checkPurity(path)
    local f = io.open(path, "rb")
    if not f then return false, 0, { "file_not_found" } end
    local raw = f:read("*a")
    f:close()
    local hits = {}
    local codeLines = {}
    for line in raw:gmatch("[^\r\n]+") do
        if not line:match("^%s*%-%-") then
            codeLines[#codeLines + 1] = line
        end
    end
    local body = table.concat(codeLines, "\n")
    for _, pat in ipairs(FORBIDDEN) do
        if body:find(pat) then
            hits[#hits + 1] = pat
        end
    end
    return (#hits == 0), #raw, hits
end

local function makeObs(dim)
    local obs = {}
    for i = 1, dim do
        obs[i] = ((i * 7) % 11 - 5) * 0.17
    end
    return obs
end

local function makeMask(dim)
    local m = {}
    for i = 1, dim do m[i] = 1 end
    return m
end

local function benchFn(fn, warmup, iters)
    for _ = 1, warmup do fn() end
    collectgarbage("collect")
    collectgarbage("collect")
    local memBefore = collectgarbage("count")
    local t0 = os.clock()
    for _ = 1, iters do fn() end
    local dt = math.max(1e-9, os.clock() - t0)
    local memAfter = collectgarbage("count")
    collectgarbage("collect")
    local memRetained = collectgarbage("count")
    return {
        iters = iters,
        wall_s = dt,
        us_per_call = (dt * 1e6) / iters,
        calls_per_sec = iters / dt,
        gc_delta_kb = math.max(0.0, memAfter - memBefore),
        gc_bytes_per_call = math.max(0.0, (memAfter - memBefore) * 1024.0 / iters),
        gc_retained_kb = math.max(0.0, memRetained - memBefore),
    }
end

local SPECS = {
    {
        id = "horde_gen1",
        module = "exported_horde_policy",
        path = "simulation/lua/exported_horde_policy.lua",
        system = "HordeAI (Gen-1 DR)",
        obs_dim = 28,
        act_dim = 9,
        masked = false,
        arch = "28->64->64->9",
        params = 28*64 + 64 + 64*64 + 64 + 64*9 + 9,
    },
    {
        id = "horde_gen2",
        module = "exported_horde_policy_gen2",
        path = "simulation/lua/exported_horde_policy_gen2.lua",
        system = "HordeAI (Gen-2 Co-Evolved)",
        obs_dim = 28,
        act_dim = 9,
        masked = false,
        arch = "28->64->64->9",
        params = 28*64 + 64 + 64*64 + 64 + 64*9 + 9,
    },
    {
        id = "horde_gen3",
        module = "exported_horde_policy_gen3",
        path = "simulation/lua/exported_horde_policy_gen3.lua",
        system = "HordeAI (Gen-3 All-9 Encounters)",
        obs_dim = 28,
        act_dim = 9,
        masked = false,
        arch = "28->64->64->9",
        params = 28*64 + 64 + 64*64 + 64 + 64*9 + 9,
    },
    {
        id = "heroes_gen1",
        module = "exported_hero_policy",
        path = "simulation/lua/exported_hero_policy.lua",
        system = "Allied Heroes + GiftDraft (Gen-1)",
        obs_dim = 44,
        act_dim = 10,
        masked = true,
        has_draft = true,
        arch = "44->64->64->10 + Draft(12->32->1)",
        params = (44*64 + 64 + 64*64 + 64 + 64*10 + 10) + (12*32 + 32 + 32*1 + 1),
    },
    {
        id = "heroes_gen2",
        module = "exported_hero_policy_gen2",
        path = "simulation/lua/exported_hero_policy_gen2.lua",
        system = "Allied Heroes + GiftDraft (Gen-2 18-Hero)",
        obs_dim = 44,
        act_dim = 10,
        masked = true,
        has_draft = true,
        arch = "44->64->64->10 + Draft(12->32->1)",
        params = (44*64 + 64 + 64*64 + 64 + 64*10 + 10) + (12*32 + 32 + 32*1 + 1),
    },
    {
        id = "heroes_gen3",
        module = "exported_hero_policy_gen3",
        path = "simulation/lua/exported_hero_policy_gen3.lua",
        system = "Allied Heroes + GiftDraft (Gen-3 55-D 18-Hero ID)",
        obs_dim = 55,
        act_dim = 10,
        masked = true,
        has_draft = true,
        arch = "55->96->96->10 + Draft(12->32->1)",
        params = (55*96 + 96 + 96*96 + 96 + 96*10 + 10) + (12*32 + 32 + 32*1 + 1),
    },
    {
        id = "director_v2",
        module = "exported_director_policy",
        path = "simulation/lua/exported_director_policy.lua",
        system = "AI Director v2 (Anti-Strobing PPO)",
        obs_dim = 24,
        act_dim = 6,
        masked = true,
        arch = "24->64->64->6",
        params = 24*64 + 64 + 64*64 + 64 + 64*6 + 6,
    },
    {
        id = "mirror_v2",
        module = "exported_mirror_policy",
        path = "simulation/lua/exported_mirror_policy.lua",
        system = "MirrorCopies v2 (18-Hero IL)",
        obs_dim = 32,
        act_dim = 8,
        masked = true,
        has_sample = true,
        arch = "32->64->64->8",
        params = 32*64 + 64 + 64*64 + 64 + 64*8 + 8,
    },
    {
        id = "greevil_v2",
        module = "exported_greevil_policy",
        path = "simulation/lua/exported_greevil_policy.lua",
        system = "GreevilAI v2 (Evacuation CTDE MAPPO)",
        obs_dim = 22,
        act_dim = 5,
        masked = false,
        arch = "22->48->48->5",
        params = 22*48 + 48 + 48*48 + 48 + 48*5 + 5,
    },
    {
        id = "economy_v1",
        module = "exported_economy_policy",
        path = "simulation/lua/exported_economy_policy.lua",
        system = "Economy & Shop RL (Rest Phase)",
        obs_dim = 18,
        act_dim = 7,
        masked = true,
        arch = "18->48->48->7",
        params = 18*48 + 48 + 48*48 + 48 + 48*7 + 7,
    },
}

local WARMUP = 2000
local ITERS = 20000
local results = {}
local byId = {}

for _, spec in ipairs(SPECS) do
    local pure, fileBytes, hits = checkPurity(spec.path)
    local M = require(spec.module)
    local obs = makeObs(spec.obs_dim)
    local mask = spec.masked and makeMask(spec.act_dim) or nil

    local actBench = benchFn(function()
        if mask then
            return M.act(obs, mask)
        else
            return M.act(obs)
        end
    end, WARMUP, ITERS)

    local extra = {}
    if spec.has_draft and type(M.choose_gift) == "function" then
        local cands = { makeObs(12), makeObs(12), makeObs(12) }
        extra.choose_gift = benchFn(function()
            return M.choose_gift(cands)
        end, WARMUP, ITERS)
    end
    if spec.has_sample and type(M.act_sample) == "function" then
        local u = 0.37
        extra.act_sample = benchFn(function()
            u = (u + 0.137) % 1.0
            return M.act_sample(obs, mask, u, 0.85)
        end, WARMUP, ITERS)
    end

    local entry = {
        id = spec.id,
        system = spec.system,
        path = spec.path,
        arch = spec.arch,
        params = spec.params,
        file_bytes = fileBytes,
        pure_lua_verified = pure,
        forbidden_hits = hits,
        act = actBench,
        extra = extra,
    }
    results[#results + 1] = entry
    byId[spec.id] = entry
end

-- Compute Source 2 30 Hz (33.333 ms) worst-case server frame budgets
local TICK_MS = 1000.0 / 30.0 -- 33.333 ms
local hordeUs = byId.horde_gen2.act.us_per_call
local heroUs = byId.heroes_gen2.act.us_per_call
local dirUs = byId.director_v2.act.us_per_call
local mirrorUs = (byId.mirror_v2.extra.act_sample or byId.mirror_v2.act).us_per_call
local greevilUs = byId.greevil_v2.act.us_per_call

-- Steady-state average CPU load (ms per real-time second)
local steadyMsPerSec = (
    32 * 1.25 * hordeUs   -- 32 enemies at 0.8s (1.25 Hz) live addon_game_mode cadence
    + 4 * 5.0 * heroUs    -- 4 allied bots at 5 Hz
    + 16 * 5.0 * greevilUs -- 16 Greevils at 5 Hz (during Evacuation)
    + 4 * 5.0 * mirrorUs  -- 4 Mirror Copies at 5 Hz (during Final Boss)
    + 1 * 0.5 * dirUs     -- 1 AI Director at 0.5 Hz
) / 1000.0

-- Worst-case spike if EVERY unit fires simultaneously on a single 33.33 ms frame
local normalFightSpikeMs = (32 * hordeUs + 4 * heroUs + 1 * dirUs) / 1000.0
local evacSpikeMs = (16 * greevilUs + 4 * heroUs) / 1000.0
local finalBossSpikeMs = (4 * mirrorUs + 4 * heroUs) / 1000.0
local allSystemsCombinedSpikeMs = (32 * hordeUs + 4 * heroUs + 16 * greevilUs + 4 * mirrorUs + 1 * dirUs) / 1000.0

local jitEnabled = (jit ~= nil and jit.status and jit.status()) == true
local report = {
    runtime = {
        lua_version = _VERSION,
        jit_version = (jit and jit.version) or "none",
        jit_enabled = jitEnabled,
        warmup_iters = WARMUP,
        bench_iters = ITERS,
        note = jitEnabled
            and "Measured under LuaJIT 2.1 with JIT enabled. Source 2 Dota 2 VScript may disable or restrict JIT tracing (interpreter mode is typically 5x-15x slower); L3 live-engine profiling is still required."
            or "Measured under LuaJIT interpreter mode (JIT disabled; conservative upper bound for Source 2 VScript).",
    },
    policies = results,
    source2_frame_budget = {
        server_tick_hz = 30,
        server_tick_ms = TICK_MS,
        steady_state_all_systems_ms_per_sec = steadyMsPerSec,
        steady_state_cpu_pct = (steadyMsPerSec / 1000.0) * 100.0,
        normal_fight_simultaneous_spike_ms = normalFightSpikeMs,
        normal_fight_spike_pct_of_33ms_tick = (normalFightSpikeMs / TICK_MS) * 100.0,
        evacuation_simultaneous_spike_ms = evacSpikeMs,
        evacuation_spike_pct_of_33ms_tick = (evacSpikeMs / TICK_MS) * 100.0,
        final_boss_simultaneous_spike_ms = finalBossSpikeMs,
        final_boss_spike_pct_of_33ms_tick = (finalBossSpikeMs / TICK_MS) * 100.0,
        all_systems_combined_spike_ms = allSystemsCombinedSpikeMs,
        all_systems_combined_pct_of_33ms_tick = (allSystemsCombinedSpikeMs / TICK_MS) * 100.0,
    },
}

local outPath = "simulation/artifacts/policy_inference_benchmark.json"
for i = 1, #arg do
    if arg[i] == "--out" and arg[i + 1] then
        outPath = arg[i + 1]
    end
end

local outF = assert(io.open(outPath, "wb"))
outF:write(json.encode(report))
outF:write("\n")
outF:close()

print(string.format("[BENCH] jit=%s written=%s", tostring(jitEnabled), outPath))
for _, r in ipairs(results) do
    print(string.format("  %-14s pure=%-5s bytes=%6d params=%5d act=%.3f us/call (%.0f calls/s, gc=%.2f B/call)",
        r.id, tostring(r.pure_lua_verified), r.file_bytes, r.params,
        r.act.us_per_call, r.act.calls_per_sec, r.act.gc_bytes_per_call))
end
print(string.format("[BUDGET 30Hz] normal_spike=%.4f ms (%.3f%% tick) | evac_spike=%.4f ms | final_spike=%.4f ms | combined=%.4f ms (%.3f%% tick)",
    normalFightSpikeMs, (normalFightSpikeMs / TICK_MS) * 100.0,
    evacSpikeMs, finalBossSpikeMs,
    allSystemsCombinedSpikeMs, (allSystemsCombinedSpikeMs / TICK_MS) * 100.0))
