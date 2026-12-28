-- Fast, Deterministic Batch Evaluator for Package 9 Zero-Shot Control-Group Benchmark (Track P2-D).
-- Uses wc_runtime.lua and existing policy bridges directly — zero edits to winter/*, sim_runner.lua,
-- or any frozen Package 8c model file.
--
-- Modes:
--   --worker  : persistent stdio JSON-line worker (used in parallel by benchmark_pkg8c_on_pkg9.py)
--   --smoke   : quick 1-episode sanity check across all 6 suites

local real_stdout = io.stdout
real_stdout:setvbuf("no")

local IS_WORKER = false
local IS_SMOKE = false
for i = 1, #arg do
    if arg[i] == "--worker" then IS_WORKER = true end
    if arg[i] == "--smoke" then IS_SMOKE = true end
end

local DEBUG_MODE = (os.getenv("WC_SIM_DEBUG") == "1")
local orig_print = print
if IS_WORKER then
    print = function(...)
        if not DEBUG_MODE then return end
        local n = select("#", ...)
        local parts = {}
        for i = 1, n do parts[i] = tostring(select(i, ...)) end
        io.stderr:write(table.concat(parts, "\t") .. "\n")
        io.stderr:flush()
    end
end

local function detectRoot()
    local info = debug.getinfo(1, "S")
    local src = (info and info.source or ""):gsub("^@", ""):gsub("\\", "/")
    local root = src:match("^(.*)/simulation/lua/eval_pkg9_zeroshot%.lua$")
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
local HeroPolicyBridge = require("hero_policy_bridge")
local HordePolicyBridge = require("horde_policy_bridge")
local DirectorPolicyBridge = require("director_policy_bridge")
local BossTacticsBridge = require("boss_tactics_bridge")
local MirrorPolicyBridge = require("mirror_policy_bridge")
local GreevilPolicyBridge = require("greevil_policy_bridge")
local Profiler = require("winter.ai.player_profiler")

local function sendJson(obj)
    real_stdout:write(json.encode(obj) .. "\n")
    real_stdout:flush()
end

local function isFinite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function finiteOr(v, fb)
    if isFinite(v) then return v end
    return fb
end

local function round6(v)
    if not isFinite(v) then return 0.0 end
    return math.floor(v * 1e6 + 0.5) / 1e6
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

local function getPos(u)
    if not isValid(u) then return nil end
    if u.GetAbsOrigin then
        local ok, p = pcall(u.GetAbsOrigin, u)
        if ok and p and isFinite(p.x) and isFinite(p.y) then
            return { x = p.x, y = p.y, z = finiteOr(p.z, 0) }
        end
    end
    return nil
end

local function dist2D(a, b)
    if not a or not b then return 0.0 end
    local dx = (a.x or 0) - (b.x or 0)
    local dy = (a.y or 0) - (b.y or 0)
    local d = math.sqrt(dx * dx + dy * dy)
    return isFinite(d) and d or 0.0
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
    return aliveHeroes, aliveEnemies, aliveBosses
end

local function resolvePolicyPath(relOrAbs)
    if not relOrAbs or relOrAbs == "" then return nil end
    local norm = tostring(relOrAbs):gsub("\\", "/")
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

-- Deterministic helper to audit Chen tame allowlist, Puck orb->jaunt, active item casts, and Boss/Mirror CC.
local function makeAuditor(runtime)
    local M = runtime.modules
    local BossImmunity = M.BossImmunity
    local aud = {
        puckOrbCasts = 0,
        puckJauntCasts = 0,
        puckJauntDisps = {},
        pendingJaunts = {},
        activeItemCasts = 0,
        itemCastCounts = {},
        abilityCastCounts = {},
        chenTameAttempts = 0,
        chenTameLegal = 0,
        chenTameIllegalAttempts = 0,
        chenTameIllegalSucceeded = 0,
        chenTameLegalSucceeded = 0,
        chenTameIllegalNames = {},
        trackedUnits = {},
        bossCcBlocked = 0,
        bossCcBlockedSamples = {},
        bossCcLeaked = 0,
        mirrorCcReceived = 0,
        mirrorCcBlocked = 0,
        origExecOrder = nil,
        origFilterMod = nil,
    }

    local function registerUnit(u)
        if not isValid(u) or not u.entindex then return end
        local idx = u:entindex()
        if aud.trackedUnits[idx] then return end
        local team = (u.GetTeamNumber and u:GetTeamNumber()) or 0
        if team ~= (DOTA_TEAM_BADGUYS or 3) then return end
        local uname = (u.GetUnitName and u:GetUnitName()) or ""
        local tameable = BossImmunity and BossImmunity.isTameableByChen and BossImmunity.isTameableByChen(u, nil) or false
        aud.trackedUnits[idx] = {
            ent = u,
            name = uname,
            initTeam = team,
            isBoss = (u.boss == true or (BossImmunity and BossImmunity.isBoss and BossImmunity.isBoss(u)) or false),
            isMirror = (u.wc == "mirror_copy"),
            tameableAtSpawn = tameable,
            countedTame = false,
        }
    end

    function aud:scanUnits()
        local all = (runtime.adapter and runtime.adapter.getUnits and runtime.adapter.getUnits()) or {}
        for i = 1, #all do
            local u = all[i]
            if isValid(u) then
                registerUnit(u)
                local idx = u.entindex and u:entindex()
                local rec = idx and aud.trackedUnits[idx]
                if rec and not rec.countedTame then
                    local curTeam = (u.GetTeamNumber and u:GetTeamNumber()) or rec.initTeam
                    local flipped = (u.wcTamed ~= nil) or (rec.initTeam == (DOTA_TEAM_BADGUYS or 3) and curTeam == (DOTA_TEAM_GOODGUYS or 2))
                    if flipped then
                        rec.countedTame = true
                        if rec.tameableAtSpawn and not rec.isBoss and not rec.isMirror then
                            aud.chenTameLegalSucceeded = aud.chenTameLegalSucceeded + 1
                        else
                            aud.chenTameIllegalSucceeded = aud.chenTameIllegalSucceeded + 1
                            aud.chenTameIllegalNames[#aud.chenTameIllegalNames + 1] = rec.name
                        end
                    end
                end
            end
        end
    end

    function aud:checkBossCcLeaks()
        local bosses = (runtime.manager and runtime.manager.bosses and runtime.manager.bosses:getBosses()) or {}
        for i = 1, #bosses do
            local b = bosses[i]
            local u = b and b.entity
            if isAlive(u) and u.FindAllModifiers then
                local mods = u:FindAllModifiers() or {}
                for j = 1, #mods do
                    local m = mods[j]
                    if m and (not m.IsNull or not m:IsNull()) then
                        local mName = m.GetName and m:GetName() or ""
                        local caster = m.GetCaster and m:GetCaster() or nil
                        if BossImmunity and BossImmunity.isBlockedModifier and BossImmunity.isBlockedModifier(mName, u, caster) then
                            aud.bossCcLeaked = aud.bossCcLeaked + 1
                        end
                    end
                end
            end
        end
    end

    function aud:flushPendingJaunts()
        local kept = {}
        for i = 1, #aud.pendingJaunts do
            local pj = aud.pendingJaunts[i]
            local pAfter = getPos(pj.unit)
            if pAfter and pj.before then
                local d = dist2D(pj.before, pAfter)
                if d > 1.0 or pj.ticks >= 2 then
                    aud.puckJauntDisps[#aud.puckJauntDisps + 1] = d
                else
                    pj.ticks = pj.ticks + 1
                    kept[#kept + 1] = pj
                end
            end
        end
        aud.pendingJaunts = kept
    end

    function aud:install()
        aud.origExecOrder = _G.ExecuteOrderFromTable
        _G.ExecuteOrderFromTable = function(order)
            local abName = nil
            local unit = nil
            local tgt = nil
            if type(order) == "table" then
                if order.Units then
                    local uidx = order.Units["0"] or order.Units[1]
                    if uidx and EntIndexToHScript then unit = EntIndexToHScript(uidx) end
                end
                if order.AbilityIndex and EntIndexToHScript then
                    local ab = EntIndexToHScript(order.AbilityIndex)
                    if isValid(ab) and ab.GetAbilityName then abName = ab:GetAbilityName() end
                end
                if not abName then abName = order.AbilityName end
                if order.TargetIndex and EntIndexToHScript then
                    tgt = EntIndexToHScript(order.TargetIndex)
                end
            end
            local ot = order and order.OrderType
            local isCast = (ot == (DOTA_UNIT_ORDER_CAST_POSITION or 5)
                or ot == (DOTA_UNIT_ORDER_CAST_TARGET or 6)
                or ot == (DOTA_UNIT_ORDER_CAST_NO_TARGET or 8)
                or ot == (DOTA_UNIT_ORDER_CAST_TOGGLE or 9))
            local beforePos = nil
            if isCast and abName and (abName == "wc_jaunt" or abName == "puck_ethereal_jaunt") and isValid(unit) then
                beforePos = getPos(unit)
            end

            local res = aud.origExecOrder(order)

            if isCast and abName and res ~= false then
                aud.abilityCastCounts[abName] = (aud.abilityCastCounts[abName] or 0) + 1
                if abName:sub(1, 5) == "item_" then
                    aud.activeItemCasts = aud.activeItemCasts + 1
                    aud.itemCastCounts[abName] = (aud.itemCastCounts[abName] or 0) + 1
                end
                if abName == "wc_orb" or abName == "puck_illusory_orb" then
                    aud.puckOrbCasts = aud.puckOrbCasts + 1
                elseif abName == "wc_jaunt" or abName == "puck_ethereal_jaunt" then
                    aud.puckJauntCasts = aud.puckJauntCasts + 1
                    if beforePos and isValid(unit) then
                        local afterNow = getPos(unit)
                        local d = afterNow and dist2D(beforePos, afterNow) or 0.0
                        if d > 1.0 then
                            aud.puckJauntDisps[#aud.puckJauntDisps + 1] = d
                        else
                            aud.pendingJaunts[#aud.pendingJaunts + 1] = { unit = unit, before = beforePos, ticks = 0 }
                        end
                    end
                elseif abName == "wc_tame" or abName == "chen_holy_persuasion" then
                    aud.chenTameAttempts = aud.chenTameAttempts + 1
                    local okTame = false
                    if tgt and BossImmunity and BossImmunity.isTameableByChen then
                        okTame = BossImmunity.isTameableByChen(tgt, unit) == true
                    end
                    if okTame then
                        aud.chenTameLegal = aud.chenTameLegal + 1
                    else
                        aud.chenTameIllegalAttempts = aud.chenTameIllegalAttempts + 1
                        local tname = (isValid(tgt) and tgt.GetUnitName and tgt:GetUnitName()) or "nil"
                        if #aud.chenTameIllegalNames < 8 then
                            aud.chenTameIllegalNames[#aud.chenTameIllegalNames + 1] = "attempted:" .. tname
                        end
                    end
                end
            end
            return res
        end

        if BossImmunity and type(BossImmunity.filterModifierGained) == "function" then
            aud.origFilterMod = BossImmunity.filterModifierGained
            BossImmunity.filterModifierGained = function(ft)
                local allow = aud.origFilterMod(ft)
                local parent = (ft and ft.entindex_parent_const and EntIndexToHScript) and EntIndexToHScript(ft.entindex_parent_const) or nil
                if isValid(parent) then
                    local isB = (BossImmunity.isBoss and BossImmunity.isBoss(parent)) or false
                    local isM = (parent.wc == "mirror_copy")
                    local mName = (ft and ft.name_const) or ""
                    if isB and allow == false then
                        aud.bossCcBlocked = aud.bossCcBlocked + 1
                        if #aud.bossCcBlockedSamples < 10 then
                            aud.bossCcBlockedSamples[#aud.bossCcBlockedSamples + 1] = mName
                        end
                    elseif isM then
                        local lower = string.lower(mName)
                        local looksLikeCc = lower:find("stun", 1, true) or lower:find("slow", 1, true)
                            or lower:find("silence", 1, true) or lower:find("root", 1, true)
                            or lower:find("hex", 1, true) or lower:find("disarm", 1, true)
                            or lower:find("leash", 1, true) or lower:find("knockback", 1, true)
                            or lower:find("cyclone", 1, true) or lower:find("sleep", 1, true)
                            or lower:find("fear", 1, true) or lower:find("taunt", 1, true)
                            or lower:find("bash", 1, true)
                        if looksLikeCc then
                            if allow == false then
                                aud.mirrorCcBlocked = aud.mirrorCcBlocked + 1
                            else
                                aud.mirrorCcReceived = aud.mirrorCcReceived + 1
                            end
                        end
                    end
                end
                return allow
            end
        end
    end

    function aud:uninstall()
        if aud.origExecOrder then
            _G.ExecuteOrderFromTable = aud.origExecOrder
            aud.origExecOrder = nil
        end
        if aud.origFilterMod and BossImmunity then
            BossImmunity.filterModifierGained = aud.origFilterMod
            aud.origFilterMod = nil
        end
    end

    function aud:summary()
        local totalDisp, maxDisp = 0.0, 0.0
        for i = 1, #aud.puckJauntDisps do
            local d = aud.puckJauntDisps[i]
            totalDisp = totalDisp + d
            if d > maxDisp then maxDisp = d end
        end
        return {
            puck_orb_casts = aud.puckOrbCasts,
            puck_jaunt_casts = aud.puckJauntCasts,
            puck_jaunt_total_disp = round6(totalDisp),
            puck_jaunt_max_disp = round6(maxDisp),
            active_item_casts = aud.activeItemCasts,
            chen_tame_attempts = aud.chenTameAttempts,
            chen_tame_legal = aud.chenTameLegal,
            chen_tame_illegal_attempts = aud.chenTameIllegalAttempts,
            chen_tame_legal_succeeded = aud.chenTameLegalSucceeded,
            chen_tame_illegal_succeeded = aud.chenTameIllegalSucceeded,
            boss_cc_blocked = aud.bossCcBlocked,
            boss_cc_leaked = aud.bossCcLeaked,
            mirror_cc_received = aud.mirrorCcReceived,
            mirror_cc_blocked = aud.mirrorCcBlocked,
        }
    end

    return aud
end

-- Shared reusable runtime per worker slot (MirrorCopies creates an isolated runtime to avoid Profiler.shared leaks).
local _sharedRuntime = nil

local function acquireRuntime(opts)
    if not _sharedRuntime then
        _sharedRuntime = Runtime.create({
            repoRoot = ROOT,
            seed = opts.seed,
            teamPreset = opts.teamPreset or "v1_classic",
            giftMode = opts.giftMode or "all4",
            act = opts.act or 1,
            densityMode = opts.densityMode or "pkg9",
            orderCadence = opts.orderCadence or 0.2,
            domainRand = opts.domainRand == true,
        })
    else
        _sharedRuntime:reset({
            seed = opts.seed,
            teamPreset = opts.teamPreset or "v1_classic",
            giftMode = opts.giftMode or "all4",
            act = opts.act or 1,
            densityMode = opts.densityMode or "pkg9",
            orderCadence = opts.orderCadence or 0.2,
            domainRand = opts.domainRand == true,
        })
    end
    if opts.scenario then
        _sharedRuntime:startEncounter(opts.scenario, { act = opts.act or 1, densityMode = opts.densityMode or "pkg9" })
        ensureDensityLimits(_sharedRuntime, opts.act or 1, opts.densityMode or "pkg9")
    end
    return _sharedRuntime
end

-- 1. HordeAI episode
local function runHordeEpisode(req)
    local seed = tonumber(req.seed) or 9001
    local scenario = tostring(req.scenario or "trolls")
    local act = tonumber(req.act) or 1
    local densityMode = (req.density_mode == "legacy") and "legacy" or "pkg9"
    local mode = tostring(req.policy_mode or "baseline")
    local polPath = resolvePolicyPath(req.policy_path)
    local teamPreset = tostring(req.team_preset or "v1_classic")
    local maxTime = tonumber(req.max_time) or 45.0
    local decisionDt = tonumber(req.decision_dt) or 0.5
    local subDt = 0.1

    local rt = acquireRuntime({
        seed = seed,
        scenario = scenario,
        act = act,
        densityMode = densityMode,
        teamPreset = teamPreset,
        giftMode = req.gift_mode or "all4",
        orderCadence = 0.2,
    })

    local aud = makeAuditor(rt)
    local heroBridge = HeroPolicyBridge.new({
        mode = "scripted",
        heroStrategy = req.hero_strategy or "balanced",
        useBridgeScripted = true,
    })
    local hordeBridge = HordePolicyBridge.new({
        mode = mode,
        policyPath = polPath,
        syncMode = "live_decide",
        obsNoiseStd = 0.0,
    })

    local okRun, errRun = xpcall(function()
        aud:install()
        heroBridge:attach(rt, { mode = "scripted", heroStrategy = req.hero_strategy or "balanced" })
        local loaded = hordeBridge:attach(rt, { mode = mode, policyPath = polPath, obsNoiseStd = 0.0 })
        if mode == "lua_policy" then
            assert(loaded and hordeBridge.policyLoaded, "Failed to load Horde policy: " .. tostring(polPath) .. " (" .. tostring(hordeBridge.policyStatus) .. ")")
        end

        local elapsed = 0.0
        local nextDecAt = decisionDt
        local outcome = "horizon"
        while elapsed < maxTime - 1e-6 do
            local chunk = math.min(subDt, maxTime - elapsed)
            heroBridge:step(rt, chunk)
            rt:tick(chunk)
            elapsed = elapsed + chunk
            aud:scanUnits()
            aud:flushPendingJaunts()
            if elapsed >= nextDecAt - 1e-6 then
                hordeBridge:stepRewardAndCollect(rt, { includeRewards = true })
                nextDecAt = nextDecAt + decisionDt
            end
            local aliveHeroes = countAlive(rt)
            if aliveHeroes == 0 then
                outcome = "wipe"
                break
            end
            if rt.manager and rt.manager:isComplete() then
                outcome = "heroes_win"
                break
            end
        end
        hordeBridge:stepRewardAndCollect(rt, { includeRewards = true })

        local hm = hordeBridge:getEpisodeMetrics()
        local dt = rt:getDensityTelemetry()
        local ad = rt.adapter.getStats()
        local as = aud:summary()

        local actCounts = {}
        for a = 0, HordePolicyBridge.ACT_DIM - 1 do
            local k = tostring(a)
            actCounts[k] = (hm.action_counts and hm.action_counts[k]) or 0
        end

        return {
            suite = "horde",
            seed = seed,
            scenario = scenario,
            act = act,
            density_mode = densityMode,
            policy_label = tostring(req.policy_label or mode),
            policy_mode = mode,
            team_preset = teamPreset,
            outcome = outcome,
            duration_s = round6(elapsed),
            decisions = hm.decisions or 0,
            peak_live_enemies = dt.peakLiveEnemies or 0,
            live_cap = dt.liveCap or 0,
            max_pending_spawns = dt.maxPendingSpawns or 0,
            primary_spawned = dt.primarySpawned or 0,
            summoned_spawned = dt.summonedSpawned or 0,
            overlapping_waves = dt.overlappingWaves == true,
            mean_reward = round6(hm.mean_reward or 0),
            total_reward = round6(hm.total_reward or 0),
            mean_angular_spread = round6(hm.mean_angular_spread or 0),
            clumping_rate = round6(hm.clumping_rate or 0),
            role_fidelity = round6(hm.role_fidelity or 0),
            pressure_balance = round6(hm.pressure_balance or 1),
            hazard_exposure_rate = round6(hm.hazard_exposure_rate or 0),
            stall_rate = round6(hm.stall_rate or 0),
            r_encircle_mean = round6(hm.r_encircle_mean or 0),
            r_role_mean = round6(hm.r_role_mean or 0),
            r_pressure_balance_mean = round6(hm.r_pressure_balance_mean or 0),
            r_survival_flow_mean = round6(hm.r_survival_flow_mean or 0),
            r_engagement_cap_mean = round6(hm.r_engagement_cap_mean or 0),
            action_counts = actCounts,
            baseline_fallbacks = hm.baseline_fallbacks or 0,
            hero_deaths = rt.heroDeaths or 0,
            enemy_kills = rt.enemyKills or 0,
            total_hero_dmg = round6(hm.total_hero_dmg or 0),
            hero_displacement = round6(hm.hero_displacement or 0),
            puck_orb_casts = as.puck_orb_casts,
            puck_jaunt_casts = as.puck_jaunt_casts,
            runtime_errors = ad.runtimeErrors or 0,
        }
    end, debug.traceback)

    aud:uninstall()
    pcall(hordeBridge.detach, hordeBridge)
    pcall(heroBridge.detach, heroBridge)
    if not okRun then error(errRun, 0) end
    return errRun
end

-- 2. Allied Heroes episode
local function runHeroEpisode(req)
    local seed = tonumber(req.seed) or 9101
    local scenario = tostring(req.scenario or "trolls")
    local act = tonumber(req.act) or 1
    local densityMode = (req.density_mode == "legacy") and "legacy" or "pkg9"
    local mode = tostring(req.policy_mode or "scripted")
    local polPath = resolvePolicyPath(req.policy_path)
    local teamPreset = tostring(req.team_preset or "v1_classic")
    local maxTime = tonumber(req.max_time) or 45.0
    local decisionDt = tonumber(req.decision_dt) or 0.5
    local subDt = 0.1

    local rt = acquireRuntime({
        seed = seed,
        scenario = scenario,
        act = act,
        densityMode = densityMode,
        teamPreset = teamPreset,
        giftMode = req.gift_mode or "all4",
        orderCadence = 0.2,
    })

    local aud = makeAuditor(rt)
    local heroBridge = HeroPolicyBridge.new({
        mode = mode,
        policyPath = polPath,
        syncMode = "live_decide",
        heroStrategy = req.hero_strategy or "balanced",
        useBridgeScripted = true,
        obsNoiseStd = 0.0,
    })

    local okRun, errRun = xpcall(function()
        aud:install()
        local loaded = heroBridge:attach(rt, {
            mode = mode,
            policyPath = polPath,
            heroStrategy = req.hero_strategy or "balanced",
            obsNoiseStd = 0.0,
        })
        if mode == "lua_policy" then
            assert(loaded and heroBridge.policyLoaded, "Failed to load Hero policy: " .. tostring(polPath))
            if req.expected_obs_dim then
                assert(heroBridge:getObsDim() == tonumber(req.expected_obs_dim),
                    "Hero obsDim mismatch: expected " .. tostring(req.expected_obs_dim) .. " got " .. tostring(heroBridge:getObsDim()))
            end
        end

        local elapsed = 0.0
        local nextDecAt = decisionDt
        local outcome = "horizon"
        local victory = false
        while elapsed < maxTime - 1e-6 do
            local chunk = math.min(subDt, maxTime - elapsed)
            heroBridge:step(rt, chunk)
            rt:tick(chunk)
            elapsed = elapsed + chunk
            aud:scanUnits()
            aud:checkBossCcLeaks()
            aud:flushPendingJaunts()
            if elapsed >= nextDecAt - 1e-6 then
                heroBridge:stepRewardAndCollect(rt, { includeRewards = true })
                nextDecAt = nextDecAt + decisionDt
            end
            local aliveHeroes = countAlive(rt)
            if aliveHeroes == 0 then
                outcome = "wipe"
                break
            end
            if rt.manager and rt.manager:isComplete() then
                outcome = "heroes_win"
                victory = true
                break
            end
        end
        heroBridge:stepRewardAndCollect(rt, { includeRewards = true })
        aud:flushPendingJaunts()

        local hm = heroBridge:getEpisodeMetrics()
        local dt = rt:getDensityTelemetry()
        local ad = rt.adapter.getStats()
        local as = aud:summary()

        return {
            suite = "hero",
            seed = seed,
            scenario = scenario,
            act = act,
            density_mode = densityMode,
            policy_label = tostring(req.policy_label or mode),
            policy_mode = mode,
            obs_dim = heroBridge:getObsDim(),
            team_preset = teamPreset,
            outcome = outcome,
            victory = victory or (hm.victory == true),
            duration_s = round6(elapsed),
            peak_live_enemies = dt.peakLiveEnemies or 0,
            live_cap = dt.liveCap or 0,
            primary_spawned = dt.primarySpawned or 0,
            hero_deaths = rt.heroDeaths or 0,
            enemy_kills = rt.enemyKills or 0,
            boss_kills = hm.boss_kills or 0,
            damage_dealt = round6(ad.damageDealt or 0),
            hero_damage_taken = round6(ad.heroDamageTaken or 0),
            ability_casts = hm.ability_casts or 0,
            orders_sent = hm.orders_sent or 0,
            hazard_dodge_rate = round6(hm.hazard_dodge_rate or 1),
            hazard_exposure_rate = round6(hm.hazard_exposure_rate or 0),
            mean_reward = round6(hm.mean_reward or 0),
            puck_orb_casts = as.puck_orb_casts,
            puck_jaunt_casts = as.puck_jaunt_casts,
            puck_jaunt_total_disp = as.puck_jaunt_total_disp,
            puck_jaunt_max_disp = as.puck_jaunt_max_disp,
            active_item_casts = as.active_item_casts,
            chen_tame_attempts = as.chen_tame_attempts,
            chen_tame_legal = as.chen_tame_legal,
            chen_tame_illegal_attempts = as.chen_tame_illegal_attempts,
            chen_tame_legal_succeeded = as.chen_tame_legal_succeeded,
            chen_tame_illegal_succeeded = as.chen_tame_illegal_succeeded,
            boss_cc_blocked = as.boss_cc_blocked,
            boss_cc_leaked = as.boss_cc_leaked,
            runtime_errors = ad.runtimeErrors or 0,
        }
    end, debug.traceback)

    aud:uninstall()
    pcall(heroBridge.detach, heroBridge)
    if not okRun then error(errRun, 0) end
    return errRun
end

-- 3. AI Director episode
local function runDirectorEpisode(req)
    local seed = tonumber(req.seed) or 9201
    local scenario = tostring(req.scenario or "trolls")
    local act = tonumber(req.act) or 1
    local densityMode = (req.density_mode == "legacy") and "legacy" or "pkg9"
    local mode = tostring(req.policy_mode or "baseline")
    local polPath = resolvePolicyPath(req.policy_path)
    local teamPreset = tostring(req.team_preset or "v1_classic")
    local decisionDt = tonumber(req.decision_dt) or 2.0
    local maxSteps = math.floor(tonumber(req.max_steps) or 22)
    local subDt = 0.1

    local rt = acquireRuntime({
        seed = seed,
        scenario = scenario,
        act = act,
        densityMode = densityMode,
        teamPreset = teamPreset,
        giftMode = req.gift_mode or "all4",
        orderCadence = 0.2,
    })

    local heroBridge = HeroPolicyBridge.new({
        mode = "scripted",
        heroStrategy = req.hero_strategy or "balanced",
        useBridgeScripted = true,
    })
    local dirBridge = DirectorPolicyBridge.new({
        mode = mode,
        policyPath = polPath,
        decisionCadence = decisionDt,
    })

    local function advanceSlice(dt)
        local remaining = math.max(0.0, dt)
        while remaining > 1e-6 do
            local chunk = math.min(subDt, remaining)
            heroBridge:step(rt, chunk)
            rt:tick(chunk)
            remaining = remaining - chunk
        end
    end

    local okRun, errRun = xpcall(function()
        heroBridge:attach(rt, { mode = "scripted", heroStrategy = req.hero_strategy or "balanced" })
        dirBridge:attach(rt, { mode = mode, policyPath = polPath })
        if mode == "lua_policy" then
            assert(dirBridge.policyLoaded, "Failed to load Director policy: " .. tostring(polPath))
        end

        -- Warmup until opening wave spawns (matches director_rl_worker.lua:239-247)
        local warmGuard = 0
        while warmGuard < 160 do
            local _, aliveEnemies, aliveBosses = countAlive(rt)
            if aliveEnemies > 0 or aliveBosses > 0 then break end
            advanceSlice(0.05)
            warmGuard = warmGuard + 1
        end

        dirBridge:resetEpisode(rt)
        local obs, mask = dirBridge:buildObsAndMask(rt, true)
        local stepCount = 0
        local outcome = "running"
        local elapsed = 0.0

        while stepCount < maxSteps do
            local aliveH = countAlive(rt)
            if aliveH == 0 then outcome = "wipe"; break end
            if rt.manager and rt.manager:isComplete() then outcome = "victory"; break end

            local now = rt.adapter.getTime()
            if mode == "lua_policy" then
                local luaAct = dirBridge:selectLuaAction(obs, mask)
                local taken = dirBridge:applyAction(rt, luaAct, now, mask)
                advanceSlice(decisionDt)
                elapsed = elapsed + decisionDt
                stepCount = stepCount + 1
                obs, mask = dirBridge:stepRewardAndObserve(rt, taken)
            else
                local taken = dirBridge:applyAction(rt, 5, now, mask)
                advanceSlice(decisionDt)
                elapsed = elapsed + decisionDt
                stepCount = stepCount + 1
                obs, mask = dirBridge:stepRewardAndObserve(rt, taken)
            end
        end
        if outcome == "running" then
            local aliveH = countAlive(rt)
            if aliveH == 0 then outcome = "wipe"
            elseif rt.manager and rt.manager:isComplete() then outcome = "victory"
            else outcome = "horizon" end
        end

        local dm = dirBridge:getEpisodeMetrics(rt)
        local dt = rt:getDensityTelemetry()
        local stepsDenom = math.max(1, dm.steps or 1)
        local spaceSteps = (dm.state_distribution and dm.state_distribution.SPACE) or 0
        local respiteMotifSteps = (dm.motif_distribution and dm.motif_distribution.respite) or 0

        return {
            suite = "director",
            seed = seed,
            scenario = scenario,
            act = act,
            density_mode = densityMode,
            policy_label = tostring(req.policy_label or mode),
            policy_mode = mode,
            team_preset = teamPreset,
            outcome = outcome,
            steps = dm.steps or 0,
            duration_s = round6(elapsed),
            drama_score = round6(dm.drama_score or 0),
            episode_return = round6(dm.episode_return or 0),
            r_tension_arc = round6(dm.r_tension_arc or 0),
            r_respite_fairness = round6(dm.r_respite_fairness or 0),
            r_motif_variety = round6(dm.r_motif_variety or 0),
            r_unfair_wipe = round6(dm.r_unfair_wipe or 0),
            r_close_call = round6(dm.r_close_call or 0),
            motif_switches = dm.motif_switches or 0,
            state_transitions = dm.state_transitions or 0,
            avg_dwell_s = round6(dm.avg_dwell_s or 0),
            avg_state_dwell_s = round6(dm.avg_state_dwell_s or 0),
            avg_motif_dwell_s = round6(dm.avg_motif_dwell_s or 0),
            fast_state_switches = dm.fast_state_switches or 0,
            fast_motif_switches = dm.fast_motif_switches or 0,
            emergency_switches = dm.emergency_switches or 0,
            respite_share = round6(spaceSteps / stepsDenom),
            respite_motif_share = round6(respiteMotifSteps / stepsDenom),
            intensity_mean = round6(dm.intensity_mean or 0),
            intensity_max = round6(dm.intensity_max or 0),
            peak_live_enemies = dt.peakLiveEnemies or 0,
            live_cap = dt.liveCap or 0,
            primary_spawned = dt.primarySpawned or 0,
            overlapping_waves = dt.overlappingWaves == true,
            cap_violations = dm.cap_violations or 0,
            illegal_action_fallbacks = dm.illegal_action_fallbacks or 0,
            space_blocked_waves = dm.space_blocked_waves or 0,
            hero_deaths = rt.heroDeaths or 0,
            enemy_kills = rt.enemyKills or 0,
            runtime_errors = dm.runtime_errors or 0,
        }
    end, debug.traceback)

    pcall(dirBridge.detach, dirBridge)
    pcall(heroBridge.detach, heroBridge)
    if not okRun then error(errRun, 0) end
    return errRun
end

-- 4. Per-Boss BossAI episode
local function runBossEpisode(req)
    local seed = tonumber(req.seed) or 9301
    local scenario = tostring(req.scenario or "ogre_duo")
    local act = tonumber(req.act) or 1
    local densityMode = (req.density_mode == "legacy") and "legacy" or "pkg9"
    local mode = tostring(req.policy_mode or "baseline")
    local polPath = resolvePolicyPath(req.policy_path)
    local teamPreset = tostring(req.team_preset or "v2_core")
    local decisionDt = tonumber(req.decision_dt) or 1.0
    local maxSteps = math.floor(tonumber(req.max_steps) or 45)
    local subDt = 0.1

    local rt = acquireRuntime({
        seed = seed,
        scenario = scenario,
        act = act,
        densityMode = densityMode,
        teamPreset = teamPreset,
        giftMode = req.gift_mode or "all4",
        orderCadence = 0.2,
    })

    local aud = makeAuditor(rt)
    local heroBridge = HeroPolicyBridge.new({
        mode = "scripted",
        heroStrategy = req.hero_strategy or "balanced",
        useBridgeScripted = true,
    })
    local bossBridge = BossTacticsBridge.new({
        mode = mode,
        policyPath = polPath,
    })

    local okRun, errRun = xpcall(function()
        aud:install()
        if mode == "lua_policy" then
            bossBridge:setMode("lua_policy", polPath)
            assert(bossBridge.policy ~= nil, "Failed to load Boss tactics policy: " .. tostring(polPath))
        else
            bossBridge:setMode("baseline", nil)
        end
        heroBridge:attach(rt, { mode = "scripted", heroStrategy = req.hero_strategy or "balanced" })
        bossBridge:attach(rt)

        local obs = bossBridge:buildObs()
        local stepCount = 0
        local outcome = "running"

        while stepCount < maxSteps do
            local actId = 4
            if mode == "lua_policy" and bossBridge.policy then
                actId = bossBridge.policy.act(obs)
            end
            bossBridge:applyAction(actId)

            local remaining = decisionDt
            while remaining > 1e-6 do
                local chunk = math.min(subDt, remaining)
                heroBridge:step(rt, chunk)
                rt:tick(chunk)
                aud:checkBossCcLeaks()
                aud:scanUnits()
                remaining = remaining - chunk
            end

            stepCount = stepCount + 1
            bossBridge:stepReward(decisionDt)
            obs = bossBridge:buildObs()

            local aliveH = countAlive(rt)
            if aliveH == 0 then outcome = "wipe"; break end
            if rt.manager and rt.manager:isComplete() then outcome = "heroes_win"; break end
        end
        if outcome == "running" then outcome = "horizon" end

        local bm = bossBridge:getEpisodeMetrics()
        local as = aud:summary()
        local actCounts = {}
        for a = 0, BossTacticsBridge.ACT_DIM - 1 do
            actCounts[BossTacticsBridge.ACTION_NAMES[a]] = (bm.action_counts and bm.action_counts[a]) or 0
        end

        return {
            suite = "boss",
            seed = seed,
            scenario = scenario,
            act = act,
            density_mode = densityMode,
            policy_label = tostring(req.policy_label or mode),
            policy_mode = mode,
            team_preset = teamPreset,
            outcome = outcome,
            steps = bm.steps or 0,
            duration_s = round6(bm.duration_s or 0),
            dramatic_score = round6(bm.dramatic_score or 0),
            reward_sum = round6(bm.reward_sum or 0),
            target_pressure_spread = round6(bm.target_pressure_spread or 0),
            telegraph_engagement_quality = round6(bm.telegraph_engagement_quality or 0),
            sustained_combat_tempo = round6(bm.sustained_combat_tempo or 0),
            fair_danger_close_call = round6(bm.fair_danger_close_call or 0),
            unfair_penalty = round6(bm.unfair_penalty or 0),
            episode_hit_entropy = round6(bm.episode_hit_entropy or 0),
            episode_target_entropy = round6(bm.episode_target_entropy or 0),
            mean_forced_move = round6(bm.mean_forced_move or 0),
            close_call_steps = bm.close_call_steps or 0,
            multi_death_steps = bm.multi_death_steps or 0,
            hero_deaths = bm.hero_deaths or 0,
            min_hero_hp_seen = round6(bm.min_hero_hp_seen or 1),
            boss_avg_hp_remaining = round6(bm.boss_avg_hp_remaining or 0),
            boss_attack_hints = bm.boss_attack_hints or 0,
            boss_attack_hints_deferred = bm.boss_attack_hints_deferred or 0,
            non_cast_orders_issued = bm.non_cast_orders_issued or 0,
            action_counts = actCounts,
            telegraph_violations = bm.telegraph_violations or 0,
            mutated_boss_stats = bm.mutated_boss_stats or 0,
            boss_cc_blocked = as.boss_cc_blocked,
            boss_cc_leaked = as.boss_cc_leaked,
            chen_tame_attempts = as.chen_tame_attempts,
            chen_tame_illegal_attempts = as.chen_tame_illegal_attempts,
            chen_tame_illegal_succeeded = as.chen_tame_illegal_succeeded,
            runtime_errors = bm.runtime_errors or 0,
        }
    end, debug.traceback)

    aud:uninstall()
    pcall(bossBridge.detach, bossBridge)
    pcall(heroBridge.detach, heroBridge)
    if not okRun then error(errRun, 0) end
    return errRun
end

-- 5a. MirrorCopies episode (isolated Runtime per episode so Profiler.shared stays uncontaminated)
local function copyProfileTables(src, dst)
    dst:reset()
    local function cloneMap(tbl)
        local out = {}
        for k, v in pairs(tbl or {}) do
            if type(v) == "table" then out[k] = cloneMap(v) else out[k] = v end
        end
        return out
    end
    dst.players = cloneMap(src.players)
    dst.matchPlayers = cloneMap(src.matchPlayers)
    dst.meta = cloneMap(src.meta)
end

local function newMirrorTracker(prefRange)
    local counts = {}
    for _, a in ipairs(MirrorPolicyBridge.ACTIONS) do counts[a] = 0 end
    return {
        prefRange = prefRange or 420,
        mirrorCounts = counts,
        targetDistSum = {},
        distances = {},
        samples = 0,
    }
end

local function runMirrorEpisode(req)
    local seed = tonumber(req.seed) or 9401
    local teamPreset = tostring(req.team_preset or "v4_control_burst")
    local mode = tostring(req.policy_mode or "baseline")
    local polPath = resolvePolicyPath(req.policy_path)
    local warmupDur = tonumber(req.warmup_dur) or 14.0
    local evalDur = tonumber(req.eval_dur) or 22.0

    local rt = Runtime.create({
        repoRoot = ROOT,
        seed = seed,
        teamPreset = teamPreset,
        giftMode = "all4",
        act = 3,
        densityMode = "pkg9",
    })

    local aud = makeAuditor(rt)
    local richProfiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })
    local heroBridge = HeroPolicyBridge.new({
        mode = "scripted",
        heroStrategy = "balanced",
        useBridgeScripted = true,
    })
    local mirrorBridge = nil
    local trackers = {}
    local captureWarmup = true
    local innerOrigOrder = nil

    local okRun, errRun = xpcall(function()
        aud:install()
        innerOrigOrder = _G.ExecuteOrderFromTable
        _G.ExecuteOrderFromTable = function(order)
            if captureWarmup and type(order) == "table" and order.Units then
                local uidx = order.Units["0"] or order.Units[1]
                local unit = uidx and EntIndexToHScript and EntIndexToHScript(uidx) or nil
                if isAlive(unit) and unit.IsRealHero and unit:IsRealHero() then
                    local pid = unit:GetPlayerOwnerID()
                    local now = GameRules:GetGameTime()
                    local ot = order.OrderType
                    local action = "hold_attack"
                    if ot == (DOTA_UNIT_ORDER_CAST_POSITION or 5)
                        or ot == (DOTA_UNIT_ORDER_CAST_TARGET or 6)
                        or ot == (DOTA_UNIT_ORDER_CAST_NO_TARGET or 8) then
                        action = "cast_damage"
                    elseif ot == (DOTA_UNIT_ORDER_MOVE_TO_POSITION or 1) then
                        action = (unit:GetHealthPercent() < 35) and "retreat_low_hp" or "kite_range"
                    elseif ot == (DOTA_UNIT_ORDER_ATTACK_TARGET or 4) then
                        action = unit._isRanged and "kite_range" or "engage_melee"
                    end
                    local hpPct = unit:GetHealthPercent()
                    local coarse = (hpPct < 35) and "low_hp" or "duel"
                    richProfiler:recordOpportunity(pid, {
                        heroName = unit:GetUnitName(),
                        chosenAction = action,
                        time = now,
                        bucket = "pve_normal",
                        coarseCtx = coarse,
                        hpPct = hpPct,
                        range = unit._isRanged and 520 or 180,
                        reactionDelay = 0.20,
                        targetKind = "creep",
                        legalActions = MirrorPolicyBridge.ACTIONS,
                    })
                end
            end
            return innerOrigOrder(order)
        end

        heroBridge:attach(rt, { mode = "scripted", heroStrategy = "balanced" })
        rt:startEncounter("trolls", { act = 1, densityMode = "pkg9" })
        local wTicks = math.floor(warmupDur / 0.1 + 0.5)
        for _ = 1, wTicks do
            local now = rt:tick(0.1)
            local st = rt.manager and rt.manager:getState()
            if not st or not st.active then break end
            heroBridge:step(rt, 0.1)
            aud:scanUnits()
        end

        captureWarmup = false
        if innerOrigOrder then
            _G.ExecuteOrderFromTable = innerOrigOrder
            innerOrigOrder = nil
        end
        if rt.manager and rt.manager:getState() and rt.manager:getState().active then
            pcall(rt.manager.abort, rt.manager, "warmup_done")
        end
        if rt.modules.Arena and rt.modules.Arena.clear then pcall(rt.modules.Arena.clear) end
        for pid = 0, 3 do
            local h = rt.team[pid]
            if isValid(h) then
                if not h:IsAlive() and h.RespawnHero then h:RespawnHero(false, false) end
                if h.SetHealth and h.GetMaxHealth then h:SetHealth(h:GetMaxHealth()) end
                if h.SetMana and h.GetMaxMana then h:SetMana(h:GetMaxMana()) end
            end
        end

        copyProfileTables(richProfiler, Profiler.shared)
        rt.profiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })
        -- Reset Chen tame counters so we strictly measure MirrorCopies phase (§5.1)
        aud.chenTameAttempts = 0
        aud.chenTameLegal = 0
        aud.chenTameIllegalAttempts = 0
        aud.chenTameIllegalSucceeded = 0
        aud.chenTameLegalSucceeded = 0
        aud.trackedUnits = {}
        aud.bossCcBlocked = 0
        aud.bossCcLeaked = 0
        aud.mirrorCcReceived = 0
        aud.mirrorCcBlocked = 0

        for pid = 0, 3 do
            local sum = Profiler.shared:getSummary(pid) or { preferredRange = 420 }
            trackers["mirror_" .. tostring(pid)] = newMirrorTracker(sum.preferredRange)
        end

        mirrorBridge = MirrorPolicyBridge.new({
            mode = mode,
            policyPath = polPath,
            allowFallback = false,
            samplingMode = "sample",
            temperature = MirrorPolicyBridge.DEFAULT_TEMPERATURE or 0.85,
            rngSeed = seed * 101 + 29,
            onDecision = function(ev)
                local cid = ev.copyState and ev.copyState.id
                local tr = cid and trackers[cid] or nil
                if tr then
                    tr.samples = tr.samples + 1
                    tr.mirrorCounts[ev.action] = (tr.mirrorCounts[ev.action] or 0) + 1
                    local td = ev.info and ev.info.targetDist
                    if isFinite(td) then tr.distances[#tr.distances + 1] = td end
                    local tdist = ev.info and ev.info.dist or {}
                    for _, a in ipairs(MirrorPolicyBridge.ACTIONS) do
                        tr.targetDistSum[a] = (tr.targetDistSum[a] or 0.0) + finiteOr(tdist[a], 0.0)
                    end
                end
            end,
        })
        mirrorBridge:attach(rt.modules.MirrorCopies)

        rt:startEncounter("mirror_copies", { act = 3, densityMode = "pkg9" })
        local eTicks = math.floor(evalDur / 0.1 + 0.5)
        for _ = 1, eTicks do
            rt:tick(0.1)
            local st = rt.manager and rt.manager:getState()
            if not st or not st.active then break end
            heroBridge:step(rt, 0.1)
            aud:scanUnits()
        end

        local tvdSum, cosSum, maeSum, validN = 0.0, 0.0, 0.0, 0
        for pid = 0, 3 do
            local tr = trackers["mirror_" .. tostring(pid)]
            if tr and tr.samples > 0 then
                local avgTarget = {}
                for _, a in ipairs(MirrorPolicyBridge.ACTIONS) do
                    avgTarget[a] = (tr.targetDistSum[a] or 0.0) / tr.samples
                end
                local bm = MirrorPolicyBridge.computeBehavioralMetrics(tr.mirrorCounts, avgTarget, tr.distances, tr.prefRange)
                tvdSum = tvdSum + (bm.action_tvd or 1.0)
                cosSum = cosSum + (bm.action_cosine_sim or 0.0)
                maeSum = maeSum + (bm.range_mae or 0.0)
                validN = validN + 1
            end
        end

        local ad = rt.adapter.getStats()
        local as = aud:summary()
        return {
            suite = "mirror",
            seed = seed,
            scenario = "mirror_copies",
            team_preset = teamPreset,
            policy_label = tostring(req.policy_label or mode),
            policy_mode = mode,
            action_tvd = round6(validN > 0 and (tvdSum / validN) or 1.0),
            action_cosine_sim = round6(validN > 0 and (cosSum / validN) or 0.0),
            range_mae = round6(validN > 0 and (maeSum / validN) or 0.0),
            total_decisions = mirrorBridge.decisions or 0,
            mirror_cc_received = as.mirror_cc_received,
            mirror_cc_blocked = as.mirror_cc_blocked,
            chen_tame_attempts = as.chen_tame_attempts,
            chen_tame_illegal_attempts = as.chen_tame_illegal_attempts,
            chen_tame_illegal_succeeded = as.chen_tame_illegal_succeeded,
            hero_deaths = rt.heroDeaths or 0,
            runtime_errors = (ad.runtimeErrors or 0) + (mirrorBridge.policyErrors or 0),
        }
    end, debug.traceback)

    if innerOrigOrder then _G.ExecuteOrderFromTable = innerOrigOrder end
    aud:uninstall()
    if mirrorBridge then pcall(mirrorBridge.detach, mirrorBridge) end
    pcall(heroBridge.detach, heroBridge)
    if not okRun then error(errRun, 0) end
    return errRun
end

-- 5b. GreevilAI evacuation episode
local SAFE_ROOMS = { "left", "right", "bottom" }
local GREEV_TEAMS = { "v1_classic", "v2_core" }

local function hashSeed(seed, salt)
    local h = (math.floor(tonumber(seed) or 1) * 1103515245 + (salt or 0) * 12345 + 1013904223) % 2147483648
    h = ((h % 65536) * 40503 + math.floor(h / 65536) * 26543) % 2147483648
    return h
end

local function unitRand(seed, salt)
    return (hashSeed(seed, salt) % 100000) / 100000.0
end

local function scatterHeroes(runtime, seed)
    local center = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }
    local nav = runtime.nav
    local cxOff = (unitRand(seed, 101) - 0.5) * 1040.0
    local cyOff = (unitRand(seed, 102) - 0.5) * 1040.0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isAlive(h) then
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

local function runGreevilEpisode(req)
    local seed = tonumber(req.seed) or 9501
    local mode = tostring(req.policy_mode or "baseline")
    local polPath = resolvePolicyPath(req.policy_path)
    local safeRoomId = SAFE_ROOMS[(math.abs(math.floor(seed)) % #SAFE_ROOMS) + 1]
    local teamPreset = GREEV_TEAMS[(math.abs(math.floor(seed)) % #GREEV_TEAMS) + 1]
    local decisionDt = tonumber(req.decision_dt) or 0.2
    local maxTime = tonumber(req.max_time) or 35.0

    local rt = acquireRuntime({
        seed = seed,
        teamPreset = teamPreset,
        giftMode = "all4",
        act = 1,
        densityMode = "pkg9",
    })
    scatterHeroes(rt, seed)
    local dir = rt.manager and rt.manager.getController and rt.manager:getController() or rt.aiDirector
    if dir then dir.selectedSafeRoom = safeRoomId end

    local evacState = rt:startEvacuation()
    assert(evacState ~= nil, "startEvacuation failed")

    local greevilBridge = GreevilPolicyBridge.new({
        mode = mode,
        syncMode = "live_decide",
        policyPath = polPath,
        maxEvacTime = maxTime,
    })

    local okRun, errRun = xpcall(function()
        greevilBridge:attach(rt, { mode = mode, syncMode = "live_decide", policyPath = polPath, maxEvacTime = maxTime })
        if mode == "lua_policy" then
            assert(greevilBridge.policyLoaded, "Failed to load Greevil policy: " .. tostring(polPath))
        end

        local elapsed = 0.0
        local outcome = "timeout"
        local allSafe = false

        local function adv(dt)
            local rem = math.max(0.0, dt)
            while rem > 1e-6 do
                local chunk = math.min(0.1, rem)
                local doneNow = rt:tickEvacuation(chunk)
                elapsed = elapsed + chunk
                rem = rem - chunk
                if doneNow then allSafe = true; break end
            end
        end

        adv(0.1)
        greevilBridge:stepRewardAndCollect(rt, { includeRewards = false, done = allSafe })
        if allSafe then
            outcome = "all_safe"
        else
            while elapsed < maxTime - 1e-6 and not allSafe do
                adv(decisionDt)
                if allSafe then outcome = "all_safe" end
                greevilBridge:stepRewardAndCollect(rt, { includeRewards = true, done = allSafe or elapsed >= maxTime - 1e-6 })
            end
        end

        local gm = greevilBridge:getEpisodeMetrics()
        local ad = rt.adapter.getStats()
        return {
            suite = "greevil",
            seed = seed,
            safe_room_id = safeRoomId,
            team_preset = teamPreset,
            policy_label = tostring(req.policy_label or mode),
            policy_mode = mode,
            outcome = outcome,
            duration_s = round6(elapsed),
            mean_step_reward = round6(gm.mean_step_reward or 0),
            latches_per_ep = gm.latches_per_ep or 0,
            rescues = gm.rescues or 0,
            old_year_deliveries = gm.old_year_deliveries or 0,
            heroes_delivered_unique = gm.heroes_delivered_unique or 0,
            avg_escape_delay_s = round6(gm.avg_escape_delay_s or 0),
            intercept_alignment = round6(gm.intercept_alignment or 0),
            pack_angular_spread = round6(gm.pack_angular_spread or 0),
            angular_crowding = round6(gm.angular_crowding or 0),
            r_latch_success = round6(gm.r_latch_success or 0),
            r_intercept_cutoff = round6(gm.r_intercept_cutoff or 0),
            r_pack_spread = round6(gm.r_pack_spread or 0),
            r_rescuer_disrupt = round6(gm.r_rescuer_disrupt or 0),
            invariant_violations = gm.invariant_violations or 0,
            unassigned_fallbacks = gm.unassigned_fallbacks or 0,
            runtime_errors = (gm.runtime_errors or 0) + (ad.runtimeErrors or 0),
        }
    end, debug.traceback)

    pcall(greevilBridge.detach, greevilBridge)
    pcall(rt.modules.Evacuation.cleanup, "eval_done")
    if not okRun then error(errRun, 0) end
    return errRun
end

local function dispatch(req)
    local suite = tostring(req.suite or "")
    if suite == "horde" then return runHordeEpisode(req)
    elseif suite == "hero" then return runHeroEpisode(req)
    elseif suite == "director" then return runDirectorEpisode(req)
    elseif suite == "boss" then return runBossEpisode(req)
    elseif suite == "mirror" then return runMirrorEpisode(req)
    elseif suite == "greevil" then return runGreevilEpisode(req)
    else error("Unknown suite: " .. suite) end
end

if IS_WORKER then
    sendJson({ ok = true, event = "ready", script = "eval_pkg9_zeroshot" })
    while true do
        local line = io.stdin:read("*l")
        if line == nil then break end
        local trimmed = line:match("^%s*(.-)%s*$")
        if #trimmed > 0 then
            local okDec, req = pcall(json.decode, trimmed)
            if not okDec or type(req) ~= "table" then
                sendJson({ ok = false, error = "invalid_json: " .. tostring(req) })
            elseif req.cmd == "quit" then
                sendJson({ ok = true })
                os.exit(0)
            elseif req.cmd == "ping" then
                sendJson({ ok = true, pong = true })
            elseif req.cmd == "run" then
                local okRun, res = xpcall(function() return dispatch(req) end, debug.traceback)
                if okRun then
                    sendJson({ ok = true, result = res })
                else
                    sendJson({ ok = false, error = tostring(res):gsub("[\r\n]+", " | ") })
                end
            else
                sendJson({ ok = false, error = "unknown_cmd: " .. tostring(req.cmd) })
            end
        end
    end
elseif IS_SMOKE then
    local t0 = os.clock()
    local tests = {
        { suite = "horde", seed = 9001, scenario = "wolf", act = 1, density_mode = "pkg9", policy_mode = "lua_policy", policy_label = "gen3", policy_path = "simulation/lua/exported_horde_policy_gen3.lua", max_time = 20.0 },
        { suite = "hero", seed = 9101, scenario = "wolf", act = 1, density_mode = "pkg9", policy_mode = "lua_policy", policy_label = "gen3", policy_path = "simulation/lua/exported_hero_policy_gen3.lua", expected_obs_dim = 55, team_preset = "v1_classic", max_time = 20.0 },
        { suite = "hero", seed = 9101, scenario = "wolf", act = 1, density_mode = "pkg9", policy_mode = "scripted", policy_label = "scripted", team_preset = "v4_control_burst", max_time = 20.0 },
        { suite = "director", seed = 9201, scenario = "wolf", act = 1, density_mode = "pkg9", policy_mode = "lua_policy", policy_label = "v2", policy_path = "simulation/lua/exported_director_policy.lua", max_steps = 10 },
        { suite = "boss", seed = 9301, scenario = "razor", act = 2, density_mode = "pkg9", policy_mode = "lua_policy", policy_label = "hybrid", policy_path = "simulation/lua/exported_boss_tactics_policy.lua", max_steps = 15, team_preset = "v2_core" },
        { suite = "mirror", seed = 9401, team_preset = "v4_control_burst", policy_mode = "lua_policy", policy_label = "v2", policy_path = "simulation/lua/exported_mirror_policy.lua", warmup_dur = 8.0, eval_dur = 12.0 },
        { suite = "greevil", seed = 9501, policy_mode = "lua_policy", policy_label = "v2", policy_path = "simulation/lua/exported_greevil_policy.lua", max_time = 15.0 },
    }
    for i = 1, #tests do
        local ts = os.clock()
        local r = dispatch(tests[i])
        orig_print(string.format("[SMOKE %d/%d] %s dt=%.2fs errs=%d json=%s",
            i, #tests, r.suite, os.clock() - ts, r.runtime_errors or -1, json.encode(r)))
        assert((r.runtime_errors or 0) == 0, "runtime_errors > 0 in " .. r.suite)
    end
    orig_print(string.format("[SMOKE PASS] total=%.2fs", os.clock() - t0))
else
    orig_print("Usage: luajit-cli.exe simulation/lua/eval_pkg9_zeroshot.lua (--worker | --smoke)")
    os.exit(1)
end
