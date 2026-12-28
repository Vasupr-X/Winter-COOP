-- =============================================================================
-- Winter Coop Simulation Lab — Phase 2 (Package 9) Pure-Lua Policy Benchmark
-- Benchmarks ALL 16 exported pure-Lua policies (12 frozen Pkg8c + 4 new Pkg9)
-- under BOTH LuaJIT JIT-ON and interpreter mode (`jit.off(); jit.flush()`,
-- equivalent to `-joff`, since `luajit-cli.exe` does not accept CLI `-joff`).
--
-- Usage:
--   luajit-cli.exe simulation/lua/bench_policies_pkg9.lua --out simulation/artifacts/_bench_jit.json
--   luajit-cli.exe simulation/lua/bench_policies_pkg9.lua --no-jit --out simulation/artifacts/_bench_joff.json
--   luajit-cli.exe simulation/lua/bench_policies_pkg9.lua --merge _bench_jit.json _bench_joff.json --out simulation/artifacts/policy_inference_benchmark_pkg9.json
-- =============================================================================

package.path = "simulation/lua/?.lua;" .. package.path
local json = require("json")

local function parseArgs(argv)
    local opts = {
        no_jit = false,
        out = "simulation/artifacts/policy_inference_benchmark_pkg9.json",
        merge_jit = nil,
        merge_joff = nil,
    }
    local i = 1
    while i <= #argv do
        local a = argv[i]
        if a == "--no-jit" or a == "-joff" then
            opts.no_jit = true
        elseif a == "--out" and argv[i + 1] then
            opts.out = argv[i + 1]
            i = i + 1
        elseif a == "--merge" and argv[i + 1] and argv[i + 2] then
            opts.merge_jit = argv[i + 1]
            opts.merge_joff = argv[i + 2]
            i = i + 2
        end
        i = i + 1
    end
    return opts
end

local opts = parseArgs(arg or {})

local FORBIDDEN_PATTERNS = {
    "[^%w_]ffi[^%w_]",
    "[^%w_]io%s*[%.%[]",
    "[^%w_]os%s*[%.%[]",
    "[^%w_]debug%s*[%.%[]",
    "[^%w_]package%s*[%.%[]",
    "[^%w_]_G%s*[%.%[]",
    "[^%w_]require%s*[%(\"']",
    "[^%w_]loadfile%s*[%(\"']",
    "[^%w_]dofile%s*[%(\"']",
    "[^%w_]loadstring%s*[%(\"']",
    "[^%w_]load%s*[%(\"']",
    "[^%w_]getfenv%s*%(",
    "[^%w_]setfenv%s*%(",
    "[^%w_]coroutine%s*[%.%[]",
}

local function checkPurityText(raw)
    local codeLines = {}
    for line in raw:gmatch("[^\r\n]+") do
        if not line:match("^%s*%-%-") then
            codeLines[#codeLines + 1] = line
        end
    end
    local body = " " .. table.concat(codeLines, "\n") .. " "
    local hits = {}
    for _, pat in ipairs(FORBIDDEN_PATTERNS) do
        if body:find(pat) then
            hits[#hits + 1] = pat
        end
    end
    return (#hits == 0), #raw, hits
end

-- Self-verify negative purity patterns so broken Lua pattern syntax can never silently pass.
do
    local ok1 = checkPurityText("local x = load('return 1')")
    local ok2 = checkPurityText('local f = require "ffi"')
    local ok3 = checkPurityText('local g = _G["os"]')
    local ok4 = checkPurityText("local preload_ok = 1; return preload_ok")
    assert(not ok1, "Purity self-check failed to catch load(...)")
    assert(not ok2, "Purity self-check failed to catch require \"ffi\"")
    assert(not ok3, "Purity self-check failed to catch _G[...]")
    assert(ok4, "Purity self-check falsely flagged benign preload_ok")
end

local function checkPurity(path)
    local f = io.open(path, "rb")
    if not f then
        return false, 0, { "file_not_found" }
    end
    local raw = f:read("*a")
    f:close()
    return checkPurityText(raw)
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
    for i = 1, dim do
        m[i] = 1
    end
    return m
end

local function calcMlpParams(obsDim, hidden, actDim)
    if type(obsDim) ~= "number" or obsDim <= 0 or type(actDim) ~= "number" or actDim <= 0 then
        return 0, "table_weights"
    end
    local parts = { tostring(obsDim) }
    local total = 0
    local prev = obsDim
    if type(hidden) == "table" then
        for _, h in ipairs(hidden) do
            total = total + prev * h + h
            parts[#parts + 1] = tostring(h)
            prev = h
        end
    end
    total = total + prev * actDim + actDim
    parts[#parts + 1] = tostring(actDim)
    return total, table.concat(parts, "->")
end

local function benchFn(fn, warmup, iters, trials)
    trials = trials or 3
    for _ = 1, warmup do
        fn()
    end
    local samples = {}
    local lastMemBefore = 0.0
    local lastMemAfter = 0.0
    local lastMemRetained = 0.0
    local totalWall = 0.0
    for tr = 1, trials do
        collectgarbage("collect")
        collectgarbage("collect")
        collectgarbage("stop")
        local memBefore = collectgarbage("count")
        local t0 = os.clock()
        for _ = 1, iters do
            fn()
        end
        local dt = math.max(1e-9, os.clock() - t0)
        local memAfter = collectgarbage("count")
        collectgarbage("restart")
        collectgarbage("collect")
        local memRetained = collectgarbage("count")
        samples[tr] = (dt * 1e6) / iters
        totalWall = totalWall + dt
        lastMemBefore = memBefore
        lastMemAfter = memAfter
        lastMemRetained = memRetained
    end
    table.sort(samples)
    local medUs = samples[math.ceil(#samples / 2)]
    local gcDeltaKb = math.max(0.0, lastMemAfter - lastMemBefore)
    return {
        iters = iters,
        trials = trials,
        wall_s = totalWall,
        us_per_call = medUs,
        us_per_call_min = samples[1],
        us_per_call_max = samples[#samples],
        calls_per_sec = 1e6 / math.max(1e-9, medUs),
        gc_delta_kb = gcDeltaKb,
        gc_bytes_per_call = (gcDeltaKb * 1024.0) / iters,
        gc_retained_kb = math.max(0.0, lastMemRetained - lastMemBefore),
    }
end

local TICK_HZ = 30.0
local TICK_MS = 1000.0 / TICK_HZ -- 33.3333 ms

-- Decision cadence map per role (calls/sec per unit)
local function projectCost(role, usPerCall, nEnemies)
    if usPerCall <= 0 then
        return {
            simultaneous_spike_ms = 0.0,
            cadence_amortized_ms_per_tick = 0.0,
            cadence_hz = 0.0,
            units = 0,
        }
    end
    local units, hz = 1, 0.5
    if role == "horde" then
        units, hz = nEnemies, 5.0 -- worst-case combat cadence (0.2s)
        local staggered2hz = (units * 2.0 / TICK_HZ) * usPerCall / 1000.0
        local live125hz = (units * 1.25 / TICK_HZ) * usPerCall / 1000.0
        return {
            units = units,
            cadence_hz = hz,
            simultaneous_spike_ms = (units * usPerCall) / 1000.0,
            cadence_amortized_ms_per_tick = (units * hz / TICK_HZ) * usPerCall / 1000.0,
            staggered_2hz_ms_per_tick = staggered2hz,
            live_1_25hz_ms_per_tick = live125hz,
        }
    elseif role == "hero" then
        units, hz = 4, 5.0
    elseif role == "director" then
        units, hz = 1, 0.5 -- 1 call / 2.0s
    elseif role == "boss" then
        units, hz = 1, 1.0 -- 1 call / 1.0s
    elseif role == "mirror" then
        units, hz = 4, 5.0
    elseif role == "greevil" then
        units, hz = 16, 2.5
    elseif role == "economy" then
        return {
            units = 1,
            cadence_hz = 0.0,
            note = "rest_phase_only_zero_combat_tick_cost",
            simultaneous_spike_ms = (4.0 * usPerCall) / 1000.0, -- hypothetical 4-hero draft/shop click
            cadence_amortized_ms_per_tick = 0.0,
        }
    elseif role == "pudge_junior" then
        return {
            units = 1,
            cadence_hz = 0.0,
            note = "pure_table_weights_zero_runtime_inference",
            simultaneous_spike_ms = 0.0,
            cadence_amortized_ms_per_tick = 0.0,
        }
    end
    return {
        units = units,
        cadence_hz = hz,
        simultaneous_spike_ms = (units * usPerCall) / 1000.0,
        cadence_amortized_ms_per_tick = (units * hz / TICK_HZ) * usPerCall / 1000.0,
    }
end

local function buildProjections(usPerCall, role)
    return {
        N_80 = projectCost(role, usPerCall, 80),
        N_100 = projectCost(role, usPerCall, 100),
        N_120 = projectCost(role, usPerCall, 120),
    }
end

local SPECS = {
    -- Frozen Package 8c Control Group (12 policies)
    { id = "horde_gen1", role = "horde", generation = "pkg8c_frozen", module = "exported_horde_policy", path = "simulation/lua/exported_horde_policy.lua", system = "HordeAI Gen-1 (DR, 28-D)", masked = false },
    { id = "horde_gen2", role = "horde", generation = "pkg8c_frozen", module = "exported_horde_policy_gen2", path = "simulation/lua/exported_horde_policy_gen2.lua", system = "HordeAI Gen-2 (Co-Evolved, 28-D)", masked = false },
    { id = "horde_gen3", role = "horde", generation = "pkg8c_frozen", module = "exported_horde_policy_gen3", path = "simulation/lua/exported_horde_policy_gen3.lua", system = "HordeAI Gen-3 (All-9, 28-D)", masked = false },
    { id = "hero_gen1", role = "hero", generation = "pkg8c_frozen", module = "exported_hero_policy", path = "simulation/lua/exported_hero_policy.lua", system = "Allied Heroes Gen-1 (44-D + pickGift)", masked = true, has_draft = true },
    { id = "hero_gen2", role = "hero", generation = "pkg8c_frozen", module = "exported_hero_policy_gen2", path = "simulation/lua/exported_hero_policy_gen2.lua", system = "Allied Heroes Gen-2 (44-D + pickGift)", masked = true, has_draft = true },
    { id = "hero_gen3", role = "hero", generation = "pkg8c_frozen", module = "exported_hero_policy_gen3", path = "simulation/lua/exported_hero_policy_gen3.lua", system = "Allied Heroes Gen-3 (55-D + pickGift)", masked = true, has_draft = true },
    { id = "director_v2", role = "director", generation = "pkg8c_frozen", module = "exported_director_policy", path = "simulation/lua/exported_director_policy.lua", system = "AI Director v2 (Dwell-Gated, 24-D)", masked = true },
    { id = "boss_tactics_v1", role = "boss", generation = "pkg8c_frozen", module = "exported_boss_tactics_policy", path = "simulation/lua/exported_boss_tactics_policy.lua", system = "BossAI v1 (Hybrid PPO, 16-D)", masked = false },
    { id = "mirror_v2", role = "mirror", generation = "pkg8c_frozen", module = "exported_mirror_policy", path = "simulation/lua/exported_mirror_policy.lua", system = "MirrorCopies v2 (18-Hero IL, 32-D)", masked = true, has_sample = true },
    { id = "greevil_v2", role = "greevil", generation = "pkg8c_frozen", module = "exported_greevil_policy", path = "simulation/lua/exported_greevil_policy.lua", system = "GreevilAI v2 (CTDE MAPPO, 22-D)", masked = false },
    { id = "economy_v1", role = "economy", generation = "pkg8c_frozen", module = "exported_economy_policy", path = "simulation/lua/exported_economy_policy.lua", system = "Economy & Shop RL v1 (Rest-Only, 18-D)", masked = true },
    { id = "pudge_junior_cma", role = "pudge_junior", generation = "pkg8c_frozen", module = "exported_pudge_junior_weights", path = "simulation/lua/exported_pudge_junior_weights.lua", system = "PudgeJuniorAI (sep-CMA-ES Table Weights)", is_table_weights = true },

    -- Phase 2 Package 9 Retrained Models (4 policies)
    { id = "horde_pkg9_v1", role = "horde", generation = "pkg9_v1", module = "exported_horde_policy_pkg9_v1", path = "simulation/lua/exported_horde_policy_pkg9_v1.lua", system = "HordeAI Pkg9 v1 (Anti-Collapse, 32-D)", masked = false },
    { id = "boss_tactics_pkg9_v1", role = "boss", generation = "pkg9_v1", module = "exported_boss_tactics_pkg9_v1", path = "simulation/lua/exported_boss_tactics_pkg9_v1.lua", system = "BossAI Pkg9 v1 (Group-DRO 28-D)", masked = false },
    { id = "director_pkg9_v1", role = "director", generation = "pkg9_v1", module = "exported_director_policy_pkg9_v1", path = "simulation/lua/exported_director_policy_pkg9_v1.lua", system = "AI Director Pkg9 v1 (Dwell-Gated, 24-D)", masked = true },
    { id = "hero_pkg9_v1", role = "hero", generation = "pkg9_v1", module = "exported_hero_policy_pkg9_v1", path = "simulation/lua/exported_hero_policy_pkg9_v1.lua", system = "Allied Heroes Pkg9 v1 (55-D + pickGift)", masked = true, has_draft = true },
}

local function computeSystemBudgets(byId, modeKey)
    local function us(id, preferSample)
        local p = byId[id]
        if not p then return 0.0 end
        if preferSample and p.extra and p.extra.act_sample then
            return p.extra.act_sample[modeKey] or p[modeKey] or 0.0
        end
        return p[modeKey] or 0.0
    end

    local function stackForN(nEnemies, hordeId, heroId, dirId, bossId)
        local hUs = us(hordeId)
        local hrUs = us(heroId)
        local dUs = us(dirId)
        local bUs = us(bossId)
        local mUs = us("mirror_v2", true)
        local gUs = us("greevil_v2")

        local h5 = (nEnemies * 5.0 / TICK_HZ) * hUs / 1000.0
        local h2 = (nEnemies * 2.0 / TICK_HZ) * hUs / 1000.0
        local h125 = (nEnemies * 1.25 / TICK_HZ) * hUs / 1000.0
        local hr = (4.0 * 5.0 / TICK_HZ) * hrUs / 1000.0
        local d = (1.0 * 0.5 / TICK_HZ) * dUs / 1000.0
        local b = (1.0 * 1.0 / TICK_HZ) * bUs / 1000.0
        local m = (4.0 * 5.0 / TICK_HZ) * mUs / 1000.0
        local g = (16.0 * 2.5 / TICK_HZ) * gUs / 1000.0

        local core5 = h5 + hr + d + b
        local core2 = h2 + hr + d + b
        local core125 = h125 + hr + d + b
        local allSystems2 = core2 + m + g
        local simultaneousSpike = (nEnemies * hUs + 4.0 * hrUs + dUs + bUs) / 1000.0
        local simultaneousAllSpike = (nEnemies * hUs + 4.0 * hrUs + dUs + bUs + 4.0 * mUs + 16.0 * gUs) / 1000.0

        return {
            n_enemies = nEnemies,
            horde_5hz_ms_per_tick = h5,
            horde_2hz_staggered_ms_per_tick = h2,
            horde_1_25hz_live_ms_per_tick = h125,
            heroes_4x5hz_ms_per_tick = hr,
            director_1x0_5hz_ms_per_tick = d,
            boss_1x1hz_ms_per_tick = b,
            mirror_4x5hz_ms_per_tick = m,
            greevil_16x2_5hz_ms_per_tick = g,
            pudge_junior_ms_per_tick = 0.0,
            economy_combat_ms_per_tick = 0.0,
            normal_combat_horde5hz_ms_per_tick = core5,
            normal_combat_horde5hz_pct_tick = (core5 / TICK_MS) * 100.0,
            normal_combat_horde2hz_ms_per_tick = core2,
            normal_combat_horde2hz_pct_tick = (core2 / TICK_MS) * 100.0,
            normal_combat_horde1_25hz_ms_per_tick = core125,
            normal_combat_horde1_25hz_pct_tick = (core125 / TICK_MS) * 100.0,
            all_systems_hypothetical_horde2hz_ms_per_tick = allSystems2,
            all_systems_hypothetical_horde2hz_pct_tick = (allSystems2 / TICK_MS) * 100.0,
            simultaneous_normal_spike_ms = simultaneousSpike,
            simultaneous_normal_spike_pct_tick = (simultaneousSpike / TICK_MS) * 100.0,
            simultaneous_all_systems_spike_ms = simultaneousAllSpike,
            simultaneous_all_systems_spike_pct_tick = (simultaneousAllSpike / TICK_MS) * 100.0,
        }
    end

    local function buildSet(hordeId, heroId, dirId, bossId)
        return {
            N_80 = stackForN(80, hordeId, heroId, dirId, bossId),
            N_100 = stackForN(100, hordeId, heroId, dirId, bossId),
            N_120 = stackForN(120, hordeId, heroId, dirId, bossId),
        }
    end

    local function pilotNoHeroForN(n)
        local c5 = ((n * 5.0 * us("horde_pkg9_v1")) + (0.5 * us("director_pkg9_v1")) + (1.0 * us("boss_tactics_pkg9_v1"))) / TICK_HZ / 1000.0
        local c2 = ((n * 2.0 * us("horde_pkg9_v1")) + (0.5 * us("director_pkg9_v1")) + (1.0 * us("boss_tactics_pkg9_v1"))) / TICK_HZ / 1000.0
        local c125 = ((n * 1.25 * us("horde_pkg9_v1")) + (0.5 * us("director_pkg9_v1")) + (1.0 * us("boss_tactics_pkg9_v1"))) / TICK_HZ / 1000.0
        return {
            normal_combat_horde5hz_ms_per_tick = c5,
            normal_combat_horde5hz_pct_tick = (c5 / TICK_MS) * 100.0,
            normal_combat_horde2hz_ms_per_tick = c2,
            normal_combat_horde2hz_pct_tick = (c2 / TICK_MS) * 100.0,
            normal_combat_horde1_25hz_ms_per_tick = c125,
            normal_combat_horde1_25hz_pct_tick = (c125 / TICK_MS) * 100.0,
        }
    end

    return {
        pkg9_stack_with_heroes = buildSet("horde_pkg9_v1", "hero_pkg9_v1", "director_pkg9_v1", "boss_tactics_pkg9_v1"),
        pkg9_pilot_ready_no_heroes = {
            N_80 = pilotNoHeroForN(80),
            N_100 = pilotNoHeroForN(100),
            N_120 = pilotNoHeroForN(120),
        },
        pkg8c_control_stack = buildSet("horde_gen3", "hero_gen3", "director_v2", "boss_tactics_v1"),
    }
end

local function readJsonFile(path)
    local f = assert(io.open(path, "rb"))
    local raw = f:read("*a")
    f:close()
    return json.decode(raw)
end

local function writeJsonFile(path, obj)
    local f = assert(io.open(path, "wb"))
    f:write(json.encode(obj))
    f:write("\n")
    f:close()
end

-- Merge mode: combine separate JIT-ON and interpreter (--no-jit) runs into final report
if opts.merge_jit and opts.merge_joff then
    local jitRep = readJsonFile(opts.merge_jit)
    local joffRep = readJsonFile(opts.merge_joff)
    assert(jitRep.runtime and jitRep.runtime.jit_enabled == true, "JIT report must have jit_enabled=true")
    assert(joffRep.runtime and joffRep.runtime.jit_enabled == false, "joff report must have jit_enabled=false")

    local joffById = {}
    for _, p in ipairs(joffRep.policies) do
        joffById[p.id] = p
    end

    local mergedPolicies = {}
    local byId = {}
    local allPure = true
    for _, jp in ipairs(jitRep.policies) do
        local op = assert(joffById[jp.id], "Missing policy in joff report: " .. jp.id)
        if not jp.pure_lua_verified or not op.pure_lua_verified then
            allPure = false
        end
        local extra = {}
        if jp.extra then
            for k, jv in pairs(jp.extra) do
                local ov = op.extra and op.extra[k]
                extra[k] = {
                    jit_us_per_call = jv.us_per_call,
                    joff_us_per_call = ov and ov.us_per_call or 0.0,
                    jit_gc_bytes_per_call = jv.gc_bytes_per_call,
                    joff_gc_bytes_per_call = ov and ov.gc_bytes_per_call or 0.0,
                    slowdown_factor = (jv.us_per_call > 0 and ov) and (ov.us_per_call / jv.us_per_call) or 1.0,
                }
            end
        end
        local jitUs = jp.act.us_per_call
        local joffUs = op.act.us_per_call
        local entry = {
            id = jp.id,
            role = jp.role,
            generation = jp.generation,
            system = jp.system,
            path = jp.path,
            obs_dim = jp.obs_dim,
            act_dim = jp.act_dim,
            arch = jp.arch,
            params = jp.params,
            file_bytes = jp.file_bytes,
            pure_lua_verified = (jp.pure_lua_verified and op.pure_lua_verified),
            forbidden_hits = jp.forbidden_hits,
            jit_us_per_call = jitUs,
            joff_us_per_call = joffUs,
            joff_over_jit_ratio = (jitUs > 0) and (joffUs / jitUs) or 1.0,
            jit_calls_per_sec = jp.act.calls_per_sec,
            joff_calls_per_sec = op.act.calls_per_sec,
            jit_gc_bytes_per_call = jp.act.gc_bytes_per_call,
            joff_gc_bytes_per_call = op.act.gc_bytes_per_call,
            extra = extra,
            projected_tick_cost_jit = buildProjections(jitUs, jp.role),
            projected_tick_cost_joff = buildProjections(joffUs, jp.role),
        }
        mergedPolicies[#mergedPolicies + 1] = entry
        byId[entry.id] = entry
    end

    local finalReport = {
        schema = "wc_policy_inference_benchmark_pkg9_v1",
        policy_count = #mergedPolicies,
        frozen_pkg8c_count = 12,
        pkg9_v1_count = 4,
        all_pure_lua_verified = allPure,
        runtime = {
            lua_version = jitRep.runtime.lua_version,
            jit_version = jitRep.runtime.jit_version,
            jit_warmup_iters = jitRep.runtime.warmup_iters,
            jit_bench_iters = jitRep.runtime.bench_iters,
            joff_warmup_iters = joffRep.runtime.warmup_iters,
            joff_bench_iters = joffRep.runtime.bench_iters,
            joff_method = "jit.off(); jit.flush() inside LuaJIT (equivalent to -joff; luajit-cli.exe wrapper does not accept CLI -joff flag)",
            server_tick_hz = TICK_HZ,
            server_tick_ms = TICK_MS,
            cadence_assumptions = {
                horde = "N=80/100/120 concurrent enemies; reported at 5.0 Hz (0.2s), staggered 2.0 Hz (0.5s), and live 1.25 Hz (0.8s)",
                hero = "4 allied heroes @ 5.0 Hz (0.2s)",
                director = "1 call / 2.0s (0.5 Hz)",
                boss = "1 call / 1.0s (1.0 Hz)",
                mirror = "4 mirror copies @ 5.0 Hz (0.2s), using act_sample",
                greevil = "16 greevils @ 2.5 Hz (0.4s)",
                pudge_junior = "0.0 us/call (pure Utility AI table weights; one-time apply() recorded in extra.apply_setup)",
                economy = "rest-phase only (0.0 ms combat tick cost)",
            },
            note = "L2_MOCK_LUA microbenchmark only; real Dota 2 Source 2 VScript L3_ENGINE_TECH profiling (including observation construction, spatial queries, and trace aborts) is still required before live activation.",
        },
        policies = mergedPolicies,
        system_budgets = {
            jit_on = computeSystemBudgets(byId, "jit_us_per_call"),
            joff_interpreter = computeSystemBudgets(byId, "joff_us_per_call"),
        },
    }
    writeJsonFile(opts.out, finalReport)
    print(string.format("[BENCH_PKG9][MERGED] count=%d all_pure=%s out=%s", #mergedPolicies, tostring(allPure), opts.out))
    for _, p in ipairs(mergedPolicies) do
        local n120j = p.projected_tick_cost_jit.N_120.cadence_amortized_ms_per_tick
        local n120o = p.projected_tick_cost_joff.N_120.cadence_amortized_ms_per_tick
        print(string.format("  %-22s pure=%-5s obs=%2d act=%2d jit=%7.3fus joff=%8.3fus gc=%.2fB N120(jit/joff)=%.4f/%.4f ms/tick",
            p.id, tostring(p.pure_lua_verified), p.obs_dim, p.act_dim,
            p.jit_us_per_call, p.joff_us_per_call, p.joff_gc_bytes_per_call, n120j, n120o))
    end
    local bj = finalReport.system_budgets.jit_on.pkg9_stack_with_heroes.N_120
    local bo = finalReport.system_budgets.joff_interpreter.pkg9_stack_with_heroes.N_120
    print(string.format("[STACK N=120 pkg9+heroes] JIT 5Hz=%.4fms (%.2f%%) | joff 5Hz=%.4fms (%.2f%%) | joff 2Hz=%.4fms (%.2f%%) | joff 1.25Hz=%.4fms (%.2f%%)",
        bj.normal_combat_horde5hz_ms_per_tick, bj.normal_combat_horde5hz_pct_tick,
        bo.normal_combat_horde5hz_ms_per_tick, bo.normal_combat_horde5hz_pct_tick,
        bo.normal_combat_horde2hz_ms_per_tick, bo.normal_combat_horde2hz_pct_tick,
        bo.normal_combat_horde1_25hz_ms_per_tick, bo.normal_combat_horde1_25hz_pct_tick))
    return
end

-- Single-mode benchmark run
if opts.no_jit and jit and jit.off then
    jit.off()
    if jit.flush then
        jit.flush()
    end
end
local jitEnabled = (jit ~= nil and jit.status ~= nil and jit.status() == true)
local WARMUP = jitEnabled and 2000 or 300
local ITERS = jitEnabled and 15000 or 2000

local results = {}
for _, spec in ipairs(SPECS) do
    local pure, fileBytes, hits = checkPurity(spec.path)
    local M = require(spec.module)

    local obsDim = 0
    local actDim = 0
    local params = 0
    local arch = "table_weights"
    local actBench
    local extra = {}

    if spec.is_table_weights then
        local cfg = {}
        local applyBench = benchFn(function()
            M.apply(cfg)
            return cfg.hysteresisBonus
        end, 200, 5000)
        extra.apply_setup = applyBench
        actBench = {
            iters = 0,
            wall_s = 0.0,
            us_per_call = 0.0,
            calls_per_sec = 0.0,
            gc_delta_kb = 0.0,
            gc_bytes_per_call = 0.0,
            gc_retained_kb = 0.0,
        }
        params = (type(M.PARAM_ORDER) == "table") and #M.PARAM_ORDER or 14
    else
        obsDim = assert(M.OBS_DIM, "Missing OBS_DIM for " .. spec.id)
        actDim = assert(M.ACT_DIM, "Missing ACT_DIM for " .. spec.id)
        params, arch = calcMlpParams(obsDim, M.HIDDEN, actDim)
        local obs = makeObs(obsDim)
        local mask = spec.masked and makeMask(actDim) or nil
        actBench = benchFn(function()
            if mask then
                return M.act(obs, mask)
            else
                return M.act(obs)
            end
        end, WARMUP, ITERS)

        if spec.has_draft and type(M.pickGift) == "function" then
            local draftDim = M.DRAFT_FEAT_DIM or 12
            local cands = { makeObs(draftDim), makeObs(draftDim), makeObs(draftDim) }
            local dParams, dArch = calcMlpParams(draftDim, { M.DRAFT_HIDDEN or 32 }, 1)
            params = params + dParams
            arch = arch .. " + pickGift(" .. dArch .. ")"
            extra.pickGift = benchFn(function()
                return M.pickGift(cands)
            end, WARMUP, ITERS)
        end
        if spec.has_sample and type(M.act_sample) == "function" then
            local u = 0.37
            extra.act_sample = benchFn(function()
                u = (u + 0.137) % 1.0
                return M.act_sample(obs, mask, u, M.DEFAULT_TEMP or 0.85)
            end, WARMUP, ITERS)
        end
    end

    results[#results + 1] = {
        id = spec.id,
        role = spec.role,
        generation = spec.generation,
        system = spec.system,
        path = spec.path,
        obs_dim = obsDim,
        act_dim = actDim,
        arch = arch,
        params = params,
        file_bytes = fileBytes,
        pure_lua_verified = pure,
        forbidden_hits = hits,
        act = actBench,
        extra = extra,
    }
end

local report = {
    runtime = {
        lua_version = _VERSION,
        jit_version = (jit and jit.version) or "none",
        jit_enabled = jitEnabled,
        warmup_iters = WARMUP,
        bench_iters = ITERS,
    },
    policies = results,
}
writeJsonFile(opts.out, report)
print(string.format("[BENCH_PKG9] jit=%s policies=%d out=%s", tostring(jitEnabled), #results, opts.out))
for _, r in ipairs(results) do
    print(string.format("  %-22s pure=%-5s obs=%2d act=%2d %.3f us/call (gc=%.2f B/call)",
        r.id, tostring(r.pure_lua_verified), r.obs_dim, r.act_dim,
        r.act.us_per_call, r.act.gc_bytes_per_call))
end
