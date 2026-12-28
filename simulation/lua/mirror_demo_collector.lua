-- MirrorCopies Imitation Demonstration Collector & Unseen Evaluator (Stage 6A-2)
-- Frozen contract: simulation/docs/STAGE6_CONTRACT.md (Track 6A-2)
-- Modes:
--   --collect : Runs live Winter Coop LuaJIT combat episodes across all 7 heroes
--               (sven, drow_ranger, wisp, pudge, juggernaut, puck, bounty_hunter)
--               under 5 real hero controllers (balanced, deathball, kiting_split,
--               aggressive_focus, exported_hero_policy.lua) + 4 PlayerProfiler
--               SYNTHETIC_PROFILES driving live hero decision contexts.
--               Writes JSONL tuples (obs_32, mask_8, target_action_0..7, profile_dist_8, style_id)
--               with strictly disjoint seed splits:
--                 train: 100..2999 | val: 6150..6165 | (test 6200..6215 NEVER touched!)
--   --eval    : Runs live Act III mirror_copies combat episodes on strictly unseen seeds
--               6200..6215 comparing unmodified baseline mirror_copies.lua vs trained
--               exported_mirror_policy.lua across all 4 distinct synthetic profiles
--               (same-hero distinguishability!) AND real hero-bot profiles.

local function detectRoot()
    local info = debug.getinfo(1, "S")
    local src = (info and info.source or ""):gsub("^@", ""):gsub("\\", "/")
    local root = src:match("^(.*)/simulation/lua/mirror_demo_collector%.lua$")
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
local MirrorPolicyBridge = require("mirror_policy_bridge")
local Profiler = require("winter.ai.player_profiler")

local ACTIONS = MirrorPolicyBridge.ACTIONS
local ACTION_TO_IDX0 = MirrorPolicyBridge.ACTION_TO_IDX0
local SYNTHETIC_IDS = {
    "aggressive_brawler",
    "cautious_kiter",
    "team_peeler",
    "ability_combo_burst",
}
local HERO_CONTROLLERS = {
    "balanced",
    "deathball",
    "kiting_split",
    "aggressive_focus",
    "exported_hero_policy",
}
local ALL_HEROES = {
    "sven",
    "drow_ranger",
    "wisp",
    "pudge",
    "juggernaut",
    "puck",
    "bounty_hunter",
}
local COLLECT_ENCOUNTERS = { "trolls", "forest", "bears", "ogre_duo", "enigma", "jakiro", "mirror_copies" }

local TRAIN_SEEDS_CTRL = {
    101, 173, 251, 337, 419, 503, 593, 677, 761, 853,
    941, 1031, 1123, 1217, 1307, 1409, 1511, 1613, 1721, 1823,
    1931, 2039, 2143, 2251, 2357, 2467, 2579, 2689, 2801, 2917,
}
local TRAIN_SEEDS_SYNTH = {
    113, 197, 283, 373, 461, 557, 647, 739, 829, 929,
    1021, 1117, 1213, 1319, 1423, 1523, 1627, 1733, 1847, 1951,
    2063, 2179, 2287, 2393, 2497, 2609, 2719, 2833,
}
local VAL_SEEDS = {
    6150, 6151, 6152, 6153, 6154, 6155, 6156, 6157,
    6158, 6159, 6160, 6161, 6162, 6163, 6164, 6165,
}

-- Deterministic local Park-Miller LCG (isolated from global math.random & adapter RNG)
local function makeRng(seed)
    local state = math.floor(math.abs(tonumber(seed) or 1)) % 2147483647
    if state == 0 then state = 1234567 end
    return {
        next = function(self)
            state = (state * 48271) % 2147483647
            return state / 2147483647.0
        end,
        sampleCategorical = function(self, probs)
            local r = self:next()
            local acc = 0.0
            for i = 1, #probs do
                acc = acc + probs[i]
                if r <= acc then return i end
            end
            for i = #probs, 1, -1 do
                if probs[i] > 0 then return i end
            end
            return #probs
        end,
    }
end

local function isValid(u)
    return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function isAlive(u)
    return isValid(u) and (not u.IsAlive or u:IsAlive())
end

local function getPos(u)
    if not isValid(u) then return { x = 0, y = 0, z = 0 } end
    if u.GetAbsOrigin then
        local p = u:GetAbsOrigin()
        return { x = p.x or 0, y = p.y or 0, z = p.z or 0 }
    end
    return u.pos or { x = 0, y = 0, z = 0 }
end

local function dist2D(a, b)
    local dx = (a.x or 0) - (b.x or 0)
    local dy = (a.y or 0) - (b.y or 0)
    return math.sqrt(dx * dx + dy * dy)
end

local function getHpPct(u)
    if not isValid(u) then return 0 end
    if u.GetHealthPercent then return u:GetHealthPercent() end
    if u.GetHealth and u.GetMaxHealth then
        local mx = u:GetMaxHealth() or 0
        return mx > 0 and ((u:GetHealth() or 0) / mx * 100) or 0
    end
    return 100
end

local function heroKindFromUnit(u)
    local name = (isValid(u) and u.GetUnitName and u:GetUnitName()) or ""
    return name:gsub("^npc_dota_hero_", "")
end

local function getTargetKind(u)
    if not isValid(u) then return "creep" end
    if u.boss or u.wcCategory == "boss" then return "boss" end
    local name = (u.GetUnitName and u:GetUnitName()) or ""
    if name:find("captain", 1, true) then return "captain" end
    if name:find("shaman", 1, true) or name:find("priest", 1, true) or name:find("wizard", 1, true) then
        return "caster"
    end
    return "creep"
end

local function findNearestEnemy(runtime, h)
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    local hp = getPos(h)
    local best, bestDist, nearCount = nil, math.huge, 0
    for i = 1, #foes do
        local e = foes[i]
        if isAlive(e) then
            local d = dist2D(hp, getPos(e))
            if d < 420 then nearCount = nearCount + 1 end
            if d < bestDist then
                bestDist = d
                best = e
            end
        end
    end
    if not best then return nil, 1200.0, 0 end
    return best, bestDist, nearCount
end

local function checkAllyUnderFire(runtime, selfUnit)
    for pid = 0, 3 do
        local a = runtime.team and runtime.team[pid]
        if a and a ~= selfUnit and isAlive(a) then
            if getHpPct(a) < 42.0 then
                return true
            end
        end
    end
    return false
end

local function buildLegalActionNames(legal)
    local out = {}
    for i = 1, #ACTIONS do
        local a = ACTIONS[i]
        if legal[a] then out[#out + 1] = a end
    end
    return out
end

local CONTROL_CAST_SET = {
    wc_sven_storm_bolt = true,
    sven_storm_bolt = true,
    wc_anchor = true,
    puck_dream_coil = true,
    drow_ranger_wave_of_silence = true,
    pudge_meat_hook = true,
    wc_reverse_hook = true,
    pudge_dismember = true,
    puck_waning_rift = true,
}

local DEFENSIVE_CAST_SET = {
    sven_warcry = true,
    wc_phase = true,
    puck_phase_shift = true,
    bounty_hunter_wind_walk = true,
    juggernaut_healing_ward = true,
    wisp_tether = true,
    wc_link = true,
    wisp_overcharge = true,
}

local ALLY_PEEL_CAST_SET = {
    wc_sven_storm_bolt = true,
    sven_storm_bolt = true,
    wc_anchor = true,
    puck_dream_coil = true,
    drow_ranger_wave_of_silence = true,
    juggernaut_healing_ward = true,
    wisp_tether = true,
    wc_link = true,
}

local function classifyHeroOrder(unit, order, targetDist, nearEnemy, prefRange, retreatHpPct, allyUnderFire, legal)
    local ot = order.OrderType
    local hpPct = getHpPct(unit)
    local isRanged = (unit._isRanged == true) or (unit.IsRangedAttacker and unit:IsRangedAttacker() == true)
    local castName = nil
    local action = nil

    if ot == DOTA_UNIT_ORDER_CAST_POSITION or ot == DOTA_UNIT_ORDER_CAST_TARGET or ot == DOTA_UNIT_ORDER_CAST_NO_TARGET or ot == DOTA_UNIT_ORDER_CAST_TOGGLE then
        local ab = EntIndexToHScript and order.AbilityIndex and EntIndexToHScript(order.AbilityIndex) or nil
        castName = (ab and ab.GetAbilityName and ab:GetAbilityName()) or order.AbilityName
        if castName and allyUnderFire and legal.peel_ally and ALLY_PEEL_CAST_SET[castName] then
            action = "peel_ally"
        elseif castName and CONTROL_CAST_SET[castName] then
            action = "cast_control"
        elseif castName and DEFENSIVE_CAST_SET[castName] then
            action = "cast_defensive"
        else
            action = "cast_damage"
        end
    elseif ot == DOTA_UNIT_ORDER_MOVE_TO_POSITION then
        local movingAway = false
        if nearEnemy and order.Position then
            local up = getPos(unit)
            local ep = getPos(nearEnemy)
            local dxM = (order.Position.x or up.x) - up.x
            local dyM = (order.Position.y or up.y) - up.y
            local dxA = up.x - ep.x
            local dyA = up.y - ep.y
            if (dxM * dxA + dyM * dyA) > 0 then movingAway = true end
        end
        if legal.retreat_low_hp and hpPct <= retreatHpPct and movingAway then
            action = "retreat_low_hp"
        elseif legal.retreat_low_hp and hpPct < 35 and movingAway then
            action = "retreat_low_hp"
        else
            action = "kite_range"
        end
    elseif ot == DOTA_UNIT_ORDER_ATTACK_TARGET then
        if isRanged then
            if math.abs(targetDist - prefRange) <= 140 then
                action = "hold_attack"
            elseif targetDist < prefRange - 140 then
                action = "kite_range"
            else
                action = "engage_melee"
            end
        else
            if targetDist <= 220 then
                action = "engage_melee"
            else
                action = "engage_melee"
            end
        end
    elseif ot == DOTA_UNIT_ORDER_HOLD_POSITION or ot == DOTA_UNIT_ORDER_STOP then
        action = "hold_attack"
    end

    if not action or not legal[action] then
        return nil, castName
    end
    return action, castName
end

local function makeRichHeroContext(runtime, hero, pid, profiler, teamBoard, now)
    local nearEnemy, targetDist, nearCount = findNearestEnemy(runtime, hero)
    if not nearEnemy then return nil, nil end
    local allyUnderFire = checkAllyUnderFire(runtime, hero)
    local summary = profiler:getSummary(pid)
    local readiness = runtime.modules.MirrorCopies.getAbilityReadiness(hero, summary, targetDist, allyUnderFire)
    local cs = {
        id = "hero_" .. tostring(pid),
        profilePlayerId = pid,
        entity = hero,
        hpPct = getHpPct(hero),
    }
    local worldCtx = {
        time = now,
        targetDist = targetDist,
        clustered = (nearCount >= 2),
        allyUnderFire = allyUnderFire,
        hasDamageReady = readiness.hasDamageReady,
        hasControlReady = readiness.hasControlReady,
        hasDefensiveReady = readiness.hasDefensiveReady,
        hasAllyDefensiveReady = readiness.hasAllyDefensiveReady,
    }
    local obs, mask, legal, info = MirrorPolicyBridge.buildObservation(cs, worldCtx, profiler, teamBoard)
    return {
        cs = cs,
        worldCtx = worldCtx,
        obs = obs,
        mask = mask,
        legal = legal,
        info = info,
        nearEnemy = nearEnemy,
        targetDist = targetDist,
        nearCount = nearCount,
        allyUnderFire = allyUnderFire,
    }
end

local function copyProfileTables(srcProfiler, dstProfiler)
    dstProfiler:reset()
    for pid, p in pairs(srcProfiler.profiles or {}) do
        local cp = {}
        for k, v in pairs(p) do
            if type(v) == "table" then
                local t = {}
                for tk, tv in pairs(v) do
                    if type(tv) == "table" then
                        local inner = {}
                        for ik, iv in pairs(tv) do inner[ik] = iv end
                        t[tk] = inner
                    else
                        t[tk] = tv
                    end
                end
                cp[k] = t
            else
                cp[k] = v
            end
        end
        dstProfiler.profiles[pid] = cp
    end
end

local function formatRecordJson(rec)
    return json.encode({
        split = rec.split,
        seed = rec.seed,
        source = rec.source,
        style_id = rec.style_id,
        hero = rec.hero,
        encounter = rec.encounter,
        time = math.floor(rec.time * 1000 + 0.5) / 1000,
        obs = json.array(rec.obs),
        mask = json.array(rec.mask),
        target_action = rec.target_action,
        profile_dist = json.array(rec.profile_dist),
    })
end

local function collectHeroControllerEpisode(opts)
    local rt = Runtime.create({
        repoRoot = ROOT,
        seed = opts.seed,
        teamPreset = opts.teamPreset,
        heroes = opts.heroes,
        giftMode = "all4",
    })
    local richProfiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })
    local heroBridge = HeroPolicyBridge.new({
        mode = (opts.controller == "exported_hero_policy") and "lua_policy" or "scripted",
        policyPath = opts.heroPolicyPath,
        heroStrategy = (opts.controller == "exported_hero_policy") and "balanced" or opts.controller,
    })
    heroBridge:attach(rt, {
        mode = (opts.controller == "exported_hero_policy") and "lua_policy" or "scripted",
        policyPath = opts.heroPolicyPath,
        heroStrategy = (opts.controller == "exported_hero_policy") and "balanced" or opts.controller,
    })

    local records = {}
    local lastRecAt = {}
    local origExecOrder = _G.ExecuteOrderFromTable
    _G.ExecuteOrderFromTable = function(order)
        if type(order) == "table" and order.Units then
            local unit = nil
            if order.Units["0"] then
                unit = EntIndexToHScript(order.Units["0"])
            elseif order.Units[1] then
                unit = EntIndexToHScript(order.Units[1])
            end
            if isAlive(unit) and unit.IsRealHero and unit:IsRealHero() then
                local pid = unit:GetPlayerOwnerID()
                local now = GameRules:GetGameTime()
                local ctx = makeRichHeroContext(rt, unit, pid, richProfiler, {}, now)
                if ctx then
                    local action, castName = classifyHeroOrder(
                        unit, order, ctx.targetDist, ctx.nearEnemy,
                        ctx.info.prefRange, ctx.info.retreatHpPct,
                        ctx.allyUnderFire, ctx.legal
                    )
                    if action then
                        local prevRec = lastRecAt[pid] or -10
                        local pDist = MirrorPolicyBridge.maskAndNormalizeDist(ctx.info.dist, ctx.mask)
                        -- Snapshot BEFORE recording into richProfiler (zero target leakage)
                        if (now - prevRec) >= 0.25 and (now - rt.encounterStartedAt) >= 1.5 then
                            lastRecAt[pid] = now
                            records[#records + 1] = {
                                split = opts.split,
                                seed = opts.seed,
                                source = "hero_controller",
                                style_id = opts.controller,
                                hero = heroKindFromUnit(unit),
                                encounter = opts.encounter,
                                time = now - rt.encounterStartedAt,
                                obs = ctx.obs,
                                mask = ctx.mask,
                                target_action = ACTION_TO_IDX0[action],
                                profile_dist = pDist,
                            }
                        end
                        local targetKind = getTargetKind(ctx.nearEnemy)
                        local bucket = (rt.manager and rt.manager:isBossFight()) and "pve_boss" or "pve_normal"
                        richProfiler:recordOpportunity(pid, {
                            heroName = unit:GetUnitName(),
                            chosenAction = action,
                            castName = castName,
                            time = now,
                            bucket = bucket,
                            coarseCtx = ctx.info.coarseCtx,
                            hpPct = ctx.info.hpPct,
                            range = ctx.targetDist,
                            reactionDelay = 0.20,
                            targetKind = targetKind,
                            legalActions = buildLegalActionNames(ctx.legal),
                        })
                    end
                end
            end
        end
        return origExecOrder(order)
    end

    local okRun, errRun = pcall(function()
        rt:startEncounter(opts.encounter)
        local ticks = math.floor((opts.duration or 22.0) / 0.1 + 0.5)
        for _ = 1, ticks do
            local now = rt:tick(0.1)
            local st = rt.manager and rt.manager:getState()
            if not st or not st.active then break end
            if now >= (heroBridge._nextStep or 0) then
                heroBridge._nextStep = now + 0.2
                heroBridge:step(rt, 0.2)
            end
        end
    end)

    _G.ExecuteOrderFromTable = origExecOrder
    local errs = rt.adapter.getStats().runtimeErrors or 0
    if not okRun then
        error("collectHeroControllerEpisode failed: " .. tostring(errRun))
    end
    return records, errs
end

-- Context-grounded action distribution for a live synthetic-profile hero so the hero
-- genuinely respects preferredRange / retreatHpPct / peel_ally while staying true to its profile.
local function computeStyledExecDist(pProfile, info, mask)
    local out = {}
    local sum = 0.0
    local td = info.targetDist
    local pr = info.prefRange
    local hp = info.hpPct
    local retHp = info.retreatHpPct
    local allyUnderFire = info.allyUnderFire
    local bb = info.boardBoost or {}

    for i = 1, #ACTIONS do
        local a = ACTIONS[i]
        if mask[i] > 0.5 then
            local w = pProfile[i] or 0.0
            local mult = 1.0
            if a == "engage_melee" then
                if td > pr + 220 then mult = 1.65
                elseif td < pr - 100 then mult = 0.55 end
                if hp < retHp then mult = mult * 0.35 end
            elseif a == "kite_range" then
                if td < pr - 100 then mult = 1.65
                elseif td > pr + 200 then mult = 0.25 end
            elseif a == "hold_attack" then
                if math.abs(td - pr) <= 130 then mult = 1.55
                elseif td > pr + 280 then mult = 0.55 end
            elseif a == "retreat_low_hp" then
                if hp <= retHp then mult = 2.2
                else mult = 0.35 end
            elseif a == "cast_defensive" then
                if hp < 55 or allyUnderFire then mult = 1.75
                else mult = 0.70 end
            elseif a == "peel_ally" then
                if allyUnderFire then mult = 1.65 + (bb.peel_ally or 0) * 0.5
                else mult = 0.0 end
            elseif a == "cast_damage" then
                if (bb.cast_damage or 0) > 0 then mult = 1.35 end
            elseif a == "cast_control" then
                if (bb.cast_control or 0) > 0 then mult = 1.35 end
            end
            local val = math.max(0.0, w * mult)
            out[i] = val
            sum = sum + val
        else
            out[i] = 0.0
        end
    end

    if sum <= 0.0 then
        return pProfile
    end
    for i = 1, #ACTIONS do
        out[i] = out[i] / sum
    end
    return out
end

local function collectSyntheticProfileEpisode(opts)
    local rt = Runtime.create({
        repoRoot = ROOT,
        seed = opts.seed,
        heroes = opts.heroes,
        giftMode = "all4",
    })
    -- Isolate synthetic profiles in a dedicated profiler so Radiant order filter never overwrites them
    rt.profiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })
    local synthProfiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })
    local rng = makeRng(opts.seed * 31 + 17)
    local styleByPid = {}
    for pid = 0, 3 do
        local sid = opts.styles[pid + 1]
        local heroUnit = rt.team[pid]
        styleByPid[pid] = sid
        synthProfiler:loadSyntheticProfile(pid, sid, heroUnit and heroUnit:GetUnitName() or "npc_dota_hero_sven")
    end

    local records = {}
    local teamBoard = {}
    local nextActAt = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 }
    local commitUntil = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 }
    local lastAction = {}
    local reqCooldowns = { [0] = {}, [1] = {}, [2] = {}, [3] = {} }
    local center = (rt.modules.Arena and rt.modules.Arena.center) or { x = 0, y = 0, z = -128 }
    local Mirror = rt.modules.MirrorCopies

    local okRun, errRun = pcall(function()
        rt:startEncounter(opts.encounter)
        -- On a subset of live training/val fights, start as a mid-brawl snapshot (wounded HP)
        -- so real low_hp / allyUnderFire / peel_request / retreat_low_hp combat states are well covered.
        if opts.midBrawlHp then
            for pid = 0, 3 do
                local h = rt.team[pid]
                if isAlive(h) and h.SetHealth and h.GetMaxHealth then
                    local frac = 0.22 + rng:next() * 0.58 -- 22%..80% HP
                    h:SetHealth(math.max(1, math.floor(h:GetMaxHealth() * frac)))
                end
            end
        end
        local ticks = math.floor((opts.duration or 20.0) / 0.1 + 0.5)
        for _ = 1, ticks do
            local now = rt:tick(0.1)
            local st = rt.manager and rt.manager:getState()
            if not st or not st.active then break end

            -- Simulate real MirrorCopies teamBoard peel requests when any ally drops below 42% HP
            for i = #teamBoard, 1, -1 do
                if teamBoard[i].expiresAt <= now then table.remove(teamBoard, i) end
            end
            for pid = 0, 3 do
                local h = rt.team[pid]
                if isAlive(h) and getHpPct(h) < Mirror.CFG.peelHpPct then
                    local cd = reqCooldowns[pid].peel_request or 0
                    if now >= cd then
                        reqCooldowns[pid].peel_request = now + Mirror.CFG.peelRequestCooldown
                        teamBoard[#teamBoard + 1] = {
                            fromId = "hero_" .. tostring(pid),
                            kind = "peel_request",
                            expiresAt = now + Mirror.CFG.requestTTL,
                        }
                    end
                end
            end

            for pid = 0, 3 do
                local h = rt.team[pid]
                if isAlive(h) and now >= nextActAt[pid] then
                    local ctx = makeRichHeroContext(rt, h, pid, synthProfiler, teamBoard, now)
                    if ctx then
                        local pProfile = MirrorPolicyBridge.maskAndNormalizeDist(ctx.info.dist, ctx.mask)
                        local pExec = computeStyledExecDist(pProfile, ctx.info, ctx.mask)
                        local chosenIdx1 = rng:sampleCategorical(pExec)
                        local action = ACTIONS[chosenIdx1]

                        if (now - rt.encounterStartedAt) >= 0.6 then
                            records[#records + 1] = {
                                split = opts.split,
                                seed = opts.seed,
                                source = "synthetic_live",
                                style_id = styleByPid[pid],
                                hero = heroKindFromUnit(h),
                                encounter = opts.encounter,
                                time = now - rt.encounterStartedAt,
                                obs = ctx.obs,
                                mask = ctx.mask,
                                target_action = chosenIdx1 - 1,
                                profile_dist = pProfile,
                            }
                        end

                        -- Execute chosen action live on the hero so combat geometry evolves authentically
                        local allies = {}
                        for apid = 0, 3 do
                            if apid ~= pid and isAlive(rt.team[apid]) then
                                allies[#allies + 1] = { entity = rt.team[apid] }
                            end
                        end
                        local cState = {
                            id = "hero_" .. tostring(pid),
                            profilePlayerId = pid,
                            entity = h,
                            arenaCenter = { x = center.x or 0, y = center.y or 0, z = center.z or -128 },
                            lastAction = lastAction[pid],
                            commitUntil = commitUntil[pid],
                        }
                        local okAct = Mirror.executeAction(cState, action, { entity = ctx.nearEnemy }, ctx.info.summary, {
                            now = now,
                            center = cState.arenaCenter,
                            allies = allies,
                            forced = (action == "retreat_low_hp" or action == "peel_ally"),
                            allowEmergencyBreak = (action == "retreat_low_hp" or action == "peel_ally"),
                            allyUnderFire = ctx.allyUnderFire,
                        })
                        if okAct then
                            lastAction[pid] = action
                            commitUntil[pid] = cState.commitUntil
                        end
                        local delay = math.max(0.20, ctx.info.reactionDelay or 0.20)
                        nextActAt[pid] = now + delay
                    end
                end
            end
        end
    end)

    local errs = rt.adapter.getStats().runtimeErrors or 0
    if not okRun then
        error("collectSyntheticProfileEpisode failed: " .. tostring(errRun))
    end
    return records, errs
end

local function writeJsonl(path, allRecords)
    local fh, err = io.open(path, "wb")
    assert(fh ~= nil, "Failed to open output JSONL '" .. tostring(path) .. "': " .. tostring(err))
    for i = 1, #allRecords do
        fh:write(formatRecordJson(allRecords[i]))
        fh:write("\n")
    end
    fh:close()
end

local function runCollect(args)
    local outPath = args.out or (ROOT .. "/simulation/runs/mirror_demos.jsonl")
    local heroPolicyPath = args.heroPolicy or (ROOT .. "/simulation/lua/exported_hero_policy.lua")
    local maxTrainCtrl = tonumber(args.maxTrainEps) or #TRAIN_SEEDS_CTRL
    local maxTrainSynth = tonumber(args.maxTrainEps) or #TRAIN_SEEDS_SYNTH
    local maxVal = tonumber(args.maxValEps) or #VAL_SEEDS
    local ctrlDuration = tonumber(args.duration) or 22.0
    local synthDuration = tonumber(args.synthDuration) or 20.0

    local allRecords = {}
    local totalErrors = 0
    local countsBySplit = { train = 0, val = 0 }
    local countsBySource = { hero_controller = 0, synthetic_live = 0 }
    local countsByHero = {}
    local countsByStyle = {}
    local countsByAction = {}
    local usedSeeds = { train = {}, val = {} }

    local function appendRecs(recs, errs, split, seed)
        totalErrors = totalErrors + errs
        usedSeeds[split][seed] = true
        for i = 1, #recs do
            local r = recs[i]
            allRecords[#allRecords + 1] = r
            countsBySplit[r.split] = (countsBySplit[r.split] or 0) + 1
            countsBySource[r.source] = (countsBySource[r.source] or 0) + 1
            countsByHero[r.hero] = (countsByHero[r.hero] or 0) + 1
            countsByStyle[r.style_id] = (countsByStyle[r.style_id] or 0) + 1
            local aName = ACTIONS[r.target_action + 1]
            countsByAction[aName] = (countsByAction[aName] or 0) + 1
        end
    end

    local presets = { "v1_classic", "v2_core" }
    -- 1. Real hero controllers (train: seeds 100..2999)
    for i = 1, math.min(maxTrainCtrl, #TRAIN_SEEDS_CTRL) do
        local seed = TRAIN_SEEDS_CTRL[i]
        assert(seed >= 100 and seed <= 2999, "Train seed out of 100..2999: " .. tostring(seed))
        local preset = presets[((i - 1) % #presets) + 1]
        local ctrl = HERO_CONTROLLERS[((i - 1) % #HERO_CONTROLLERS) + 1]
        local enc = COLLECT_ENCOUNTERS[((i - 1) % #COLLECT_ENCOUNTERS) + 1]
        local recs, errs = collectHeroControllerEpisode({
            split = "train",
            seed = seed,
            teamPreset = preset,
            controller = ctrl,
            encounter = enc,
            duration = ctrlDuration,
            heroPolicyPath = heroPolicyPath,
        })
        appendRecs(recs, errs, "train", seed)
    end

    -- 2. 4 PlayerProfiler.SYNTHETIC_PROFILES driving live hero decision contexts (train: seeds 100..2999)
    for i = 1, math.min(maxTrainSynth, #TRAIN_SEEDS_SYNTH) do
        local seed = TRAIN_SEEDS_SYNTH[i]
        assert(seed >= 100 and seed <= 2999, "Train seed out of 100..2999: " .. tostring(seed))
        local hero = ALL_HEROES[((i - 1) % #ALL_HEROES) + 1]
        local enc = COLLECT_ENCOUNTERS[((i - 1) % #COLLECT_ENCOUNTERS) + 1]
        local heroes = { hero, hero, hero, hero }
        -- Rotate style assignment across slots
        local styles = {}
        for s = 0, 3 do
            styles[s + 1] = SYNTHETIC_IDS[((s + i - 1) % #SYNTHETIC_IDS) + 1]
        end
        local recs, errs = collectSyntheticProfileEpisode({
            split = "train",
            seed = seed,
            heroes = heroes,
            styles = styles,
            encounter = enc,
            duration = synthDuration,
            midBrawlHp = ((i % 2) == 0),
        })
        appendRecs(recs, errs, "train", seed)
    end

    -- 3. Validation split (strictly seeds 6150..6165) — mix of real hero controllers + synthetic live profiles
    for i = 1, math.min(maxVal, #VAL_SEEDS) do
        local seed = VAL_SEEDS[i]
        assert(seed >= 6150 and seed <= 6165, "Val seed out of 6150..6165: " .. tostring(seed))
        if (i % 2) == 1 then
            local preset = presets[((math.floor((i - 1) / 2)) % #presets) + 1]
            local ctrl = HERO_CONTROLLERS[((math.floor((i - 1) / 2)) % #HERO_CONTROLLERS) + 1]
            local enc = COLLECT_ENCOUNTERS[((i - 1) % #COLLECT_ENCOUNTERS) + 1]
            local recs, errs = collectHeroControllerEpisode({
                split = "val",
                seed = seed,
                teamPreset = preset,
                controller = ctrl,
                encounter = enc,
                duration = ctrlDuration,
                heroPolicyPath = heroPolicyPath,
            })
            appendRecs(recs, errs, "val", seed)
        else
            local hero = ALL_HEROES[((math.floor((i - 1) / 2)) % #ALL_HEROES) + 1]
            local enc = COLLECT_ENCOUNTERS[((i - 1) % #COLLECT_ENCOUNTERS) + 1]
            local styles = {}
            for s = 0, 3 do
                styles[s + 1] = SYNTHETIC_IDS[((s + i - 1) % #SYNTHETIC_IDS) + 1]
            end
            local recs, errs = collectSyntheticProfileEpisode({
                split = "val",
                seed = seed,
                heroes = { hero, hero, hero, hero },
                styles = styles,
                encounter = enc,
                duration = synthDuration,
                midBrawlHp = ((i % 4) == 0),
            })
            appendRecs(recs, errs, "val", seed)
        end
    end

    -- Verify strict train/val/test disjointness
    for s in pairs(usedSeeds.train) do
        assert(not usedSeeds.val[s], "Seed leak between train and val: " .. tostring(s))
        assert(s < 6200 or s > 6215, "Train leaked into test seeds 6200..6215: " .. tostring(s))
    end
    for s in pairs(usedSeeds.val) do
        assert(s < 6200 or s > 6215, "Val leaked into test seeds 6200..6215: " .. tostring(s))
    end

    writeJsonl(outPath, allRecords)

    local trainSeedList, valSeedList = {}, {}
    for s in pairs(usedSeeds.train) do trainSeedList[#trainSeedList + 1] = s end
    for s in pairs(usedSeeds.val) do valSeedList[#valSeedList + 1] = s end
    table.sort(trainSeedList)
    table.sort(valSeedList)

    print(json.encode({
        ok = true,
        output_path = outPath,
        total_records = #allRecords,
        runtime_errors = totalErrors,
        splits = countsBySplit,
        sources = countsBySource,
        heroes = countsByHero,
        styles = countsByStyle,
        actions = countsByAction,
        train_seed_count = #trainSeedList,
        train_seed_min = trainSeedList[1] or 0,
        train_seed_max = trainSeedList[#trainSeedList] or 0,
        val_seed_count = #valSeedList,
        val_seed_min = valSeedList[1] or 0,
        val_seed_max = valSeedList[#valSeedList] or 0,
    }))
    assert(totalErrors == 0, "mirror_demo_collector --collect observed runtimeErrors=" .. tostring(totalErrors))
end

local function newCopyTracker(label, styleId, prefRange)
    return {
        label = label,
        style_id = styleId,
        prefRange = prefRange,
        actionCounts = {},
        refDistSum = { 0, 0, 0, 0, 0, 0, 0, 0 },
        policyProbSum = { 0, 0, 0, 0, 0, 0, 0, 0 },
        distances = {},
        decisions = 0,
        policyProbDecisions = 0,
    }
end

local function recordCopyDecision(tracker, ev)
    if not tracker then return end
    tracker.decisions = tracker.decisions + 1
    tracker.actionCounts[ev.action] = (tracker.actionCounts[ev.action] or 0) + 1
    local pRef = MirrorPolicyBridge.maskAndNormalizeDist(ev.info.dist, ev.mask)
    for i = 1, #ACTIONS do
        tracker.refDistSum[i] = tracker.refDistSum[i] + pRef[i]
    end
    if ev.probs then
        tracker.policyProbDecisions = tracker.policyProbDecisions + 1
        for i = 1, #ACTIONS do
            tracker.policyProbSum[i] = tracker.policyProbSum[i] + (ev.probs[i] or 0.0)
        end
    end
    if type(ev.info.targetDist) == "number" then
        tracker.distances[#tracker.distances + 1] = ev.info.targetDist
    end
    if ev.info.prefRange then
        tracker.prefRange = ev.info.prefRange
    end
end

local function finalizeCopyTracker(tracker)
    local n = math.max(1, tracker.decisions)
    local refMap = {}
    for i = 1, #ACTIONS do
        refMap[ACTIONS[i]] = tracker.refDistSum[i] / n
    end
    local m = MirrorPolicyBridge.computeBehavioralMetrics(
        tracker.actionCounts,
        refMap,
        tracker.distances,
        tracker.prefRange,
        nil
    )
    local policyProbTvd, policyProbCos = nil, nil
    if tracker.policyProbDecisions > 0 then
        local probMap = {}
        for i = 1, #ACTIONS do
            probMap[ACTIONS[i]] = tracker.policyProbSum[i] / tracker.policyProbDecisions
        end
        policyProbTvd = MirrorPolicyBridge.actionTVD(probMap, refMap)
        policyProbCos = MirrorPolicyBridge.actionCosineSim(probMap, refMap)
    end
    return {
        label = tracker.label,
        style_id = tracker.style_id,
        pref_range = tracker.prefRange,
        decisions = tracker.decisions,
        action_tvd = m.action_tvd,
        action_cosine_sim = m.action_cosine_sim,
        range_mae = m.range_mae,
        policy_prob_tvd = policyProbTvd,
        policy_prob_cosine_sim = policyProbCos,
        mirror_dist = m.mirror_dist,
        target_dist = m.target_dist,
        action_counts = json.object(tracker.actionCounts),
    }
end

local function meanField(items, key)
    local sum, cnt = 0.0, 0
    for i = 1, #items do
        local v = items[i][key]
        if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then
            sum = sum + v
            cnt = cnt + 1
        end
    end
    return (cnt > 0) and (sum / cnt) or 0.0
end

local function meanAndSE(values)
    local n = #values
    if n == 0 then return 0.0, 0.0 end
    local sum = 0.0
    for i = 1, n do sum = sum + values[i] end
    local mean = sum / n
    if n == 1 then return mean, 0.0 end
    local ss = 0.0
    for i = 1, n do
        local d = values[i] - mean
        ss = ss + d * d
    end
    local var = ss / (n - 1)
    return mean, math.sqrt(var / n)
end

-- Same-hero 4-style live Act III mirror_copies evaluation on one seed
local function evalSyntheticSeed(seed, heroKind, mode, policyPath, duration)
    local rt = Runtime.create({
        repoRoot = ROOT,
        seed = seed,
        heroes = { heroKind, heroKind, heroKind, heroKind },
        giftMode = "all4",
    })
    -- Keep Radiant hero order telemetry separated from frozen synthetic profiles in Profiler.shared
    rt.profiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })
    local P = Profiler.shared
    P:reset()
    local trackers = {}
    for pid = 0, 3 do
        local sid = SYNTHETIC_IDS[pid + 1]
        local heroUnit = rt.team[pid]
        P:loadSyntheticProfile(pid, sid, heroUnit and heroUnit:GetUnitName() or ("npc_dota_hero_" .. heroKind))
        local spec = Profiler.SYNTHETIC_PROFILES[sid]
        trackers["mirror_" .. tostring(pid)] = newCopyTracker(heroKind .. ":" .. sid, sid, spec.preferredRange)
    end

    local heroBridge = HeroPolicyBridge.new({
        mode = "scripted",
        heroStrategy = "balanced",
    })
    heroBridge:attach(rt, { mode = "scripted", heroStrategy = "balanced" })

    local mirrorBridge = MirrorPolicyBridge.new({
        mode = mode,
        policyPath = policyPath,
        allowFallback = false,
        onDecision = function(ev)
            local cid = ev.copyState and ev.copyState.id
            local tr = cid and trackers[cid] or nil
            if tr then recordCopyDecision(tr, ev) end
        end,
    })
    mirrorBridge:attach(rt.modules.MirrorCopies)

    local okRun, errRun = pcall(function()
        rt:startEncounter("mirror_copies")
        local ticks = math.floor((duration or 25.0) / 0.1 + 0.5)
        for _ = 1, ticks do
            local now = rt:tick(0.1)
            local st = rt.manager and rt.manager:getState()
            if not st or not st.active then break end
            if now >= (heroBridge._nextStep or 0) then
                heroBridge._nextStep = now + 0.2
                heroBridge:step(rt, 0.2)
            end
        end
    end)

    mirrorBridge:detach()
    local errs = (rt.adapter.getStats().runtimeErrors or 0) + (mirrorBridge.policyErrors or 0)
    if not okRun then
        error("evalSyntheticSeed(" .. tostring(seed) .. "," .. mode .. ") failed: " .. tostring(errRun))
    end

    local perCopy = {}
    local styleDistMap = {}
    for pid = 0, 3 do
        local cid = "mirror_" .. tostring(pid)
        local fin = finalizeCopyTracker(trackers[cid])
        perCopy[#perCopy + 1] = fin
        styleDistMap[fin.style_id] = fin.mirror_dist
    end
    local styleDistTvd, pairwise = MirrorPolicyBridge.computePairwiseTVD(styleDistMap)

    local probTvdVals, probCosVals = {}, {}
    for i = 1, #perCopy do
        if perCopy[i].policy_prob_tvd ~= nil then probTvdVals[#probTvdVals + 1] = perCopy[i].policy_prob_tvd end
        if perCopy[i].policy_prob_cosine_sim ~= nil then probCosVals[#probCosVals + 1] = perCopy[i].policy_prob_cosine_sim end
    end

    return {
        seed = seed,
        hero = heroKind,
        mode = mode,
        action_tvd = meanField(perCopy, "action_tvd"),
        action_cosine_sim = meanField(perCopy, "action_cosine_sim"),
        range_mae = meanField(perCopy, "range_mae"),
        style_distinguishability_tvd = styleDistTvd,
        policy_prob_tvd = (#probTvdVals > 0) and (function() local m = meanAndSE(probTvdVals); return m end)() or nil,
        policy_prob_cosine_sim = (#probCosVals > 0) and (function() local m = meanAndSE(probCosVals); return m end)() or nil,
        pairwise_style_tvd = pairwise,
        total_decisions = mirrorBridge.decisions,
        runtime_errors = errs,
        per_copy = json.array(perCopy),
    }
end

-- Real hero-bot profile live Act III mirror_copies evaluation on one seed:
-- Phase 1: run trolls fight so real hero controller populates PlayerProfiler with genuine orders & ranges.
-- Phase 2: freeze those real profiles in Profiler.shared and run Act III mirror_copies against them.
local function evalRealHeroSeed(seed, teamPreset, controller, heroPolicyPath, mode, policyPath, warmupDur, evalDur)
    local rt = Runtime.create({
        repoRoot = ROOT,
        seed = seed,
        teamPreset = teamPreset,
        giftMode = "all4",
    })
    local richProfiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })
    local heroBridge = HeroPolicyBridge.new({
        mode = (controller == "exported_hero_policy") and "lua_policy" or "scripted",
        policyPath = heroPolicyPath,
        heroStrategy = (controller == "exported_hero_policy") and "balanced" or controller,
    })
    heroBridge:attach(rt, {
        mode = (controller == "exported_hero_policy") and "lua_policy" or "scripted",
        policyPath = heroPolicyPath,
        heroStrategy = (controller == "exported_hero_policy") and "balanced" or controller,
    })

    local origExecOrder = _G.ExecuteOrderFromTable
    local captureWarmup = true
    _G.ExecuteOrderFromTable = function(order)
        if captureWarmup and type(order) == "table" and order.Units then
            local unit = order.Units["0"] and EntIndexToHScript(order.Units["0"])
                or (order.Units[1] and EntIndexToHScript(order.Units[1]))
            if isAlive(unit) and unit.IsRealHero and unit:IsRealHero() then
                local pid = unit:GetPlayerOwnerID()
                local now = GameRules:GetGameTime()
                local ctx = makeRichHeroContext(rt, unit, pid, richProfiler, {}, now)
                if ctx then
                    local action, castName = classifyHeroOrder(
                        unit, order, ctx.targetDist, ctx.nearEnemy,
                        ctx.info.prefRange, ctx.info.retreatHpPct,
                        ctx.allyUnderFire, ctx.legal
                    )
                    if action then
                        richProfiler:recordOpportunity(pid, {
                            heroName = unit:GetUnitName(),
                            chosenAction = action,
                            castName = castName,
                            time = now,
                            bucket = "pve_normal",
                            coarseCtx = ctx.info.coarseCtx,
                            hpPct = ctx.info.hpPct,
                            range = ctx.targetDist,
                            reactionDelay = 0.20,
                            targetKind = getTargetKind(ctx.nearEnemy),
                            legalActions = buildLegalActionNames(ctx.legal),
                        })
                    end
                end
            end
        end
        return origExecOrder(order)
    end

    local mirrorBridge = nil
    local trackers = {}
    local okRun, errRun = pcall(function()
        -- Phase 1: warmup trolls fight to populate real PlayerProfiler
        rt:startEncounter("trolls")
        local wTicks = math.floor((warmupDur or 18.0) / 0.1 + 0.5)
        for _ = 1, wTicks do
            local now = rt:tick(0.1)
            local st = rt.manager and rt.manager:getState()
            if not st or not st.active then break end
            if now >= (heroBridge._nextStep or 0) then
                heroBridge._nextStep = now + 0.2
                heroBridge:step(rt, 0.2)
            end
        end

        captureWarmup = false
        -- Cleanly conclude trolls and heal heroes before Act III mirror_copies
        if rt.manager and rt.manager:getState() and rt.manager:getState().active then
            pcall(rt.manager.abort, rt.manager, "warmup_done")
        end
        if rt.modules.Arena and rt.modules.Arena.clear then pcall(rt.modules.Arena.clear) end
        for pid = 0, 3 do
            local h = rt.team[pid]
            if isValid(h) then
                if not h:IsAlive() and h.RespawnHero then
                    h:RespawnHero(false, false)
                end
                if h.SetHealth and h.GetMaxHealth then h:SetHealth(h:GetMaxHealth()) end
                if h.SetMana and h.GetMaxMana then h:SetMana(h:GetMaxMana()) end
            end
        end

        -- Freeze richProfiler snapshots into Profiler.shared while redirecting live orders to a separate profiler
        copyProfileTables(richProfiler, Profiler.shared)
        rt.profiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })

        for pid = 0, 3 do
            local h = rt.team[pid]
            local sum = Profiler.shared:getSummary(pid) or { preferredRange = 420 }
            trackers["mirror_" .. tostring(pid)] = newCopyTracker(
                heroKindFromUnit(h) .. ":" .. controller,
                controller,
                sum.preferredRange
            )
        end

        mirrorBridge = MirrorPolicyBridge.new({
            mode = mode,
            policyPath = policyPath,
            allowFallback = false,
            onDecision = function(ev)
                local cid = ev.copyState and ev.copyState.id
                local tr = cid and trackers[cid] or nil
                if tr then recordCopyDecision(tr, ev) end
            end,
        })
        mirrorBridge:attach(rt.modules.MirrorCopies)

        rt:startEncounter("mirror_copies")
        local eTicks = math.floor((evalDur or 25.0) / 0.1 + 0.5)
        for _ = 1, eTicks do
            local now = rt:tick(0.1)
            local st = rt.manager and rt.manager:getState()
            if not st or not st.active then break end
            if now >= (heroBridge._nextStep or 0) then
                heroBridge._nextStep = now + 0.2
                heroBridge:step(rt, 0.2)
            end
        end
    end)

    _G.ExecuteOrderFromTable = origExecOrder
    if mirrorBridge then mirrorBridge:detach() end
    local errs = (rt.adapter.getStats().runtimeErrors or 0) + (mirrorBridge and mirrorBridge.policyErrors or 0)
    if not okRun then
        error("evalRealHeroSeed(" .. tostring(seed) .. "," .. mode .. ") failed: " .. tostring(errRun))
    end

    local perCopy = {}
    for pid = 0, 3 do
        perCopy[#perCopy + 1] = finalizeCopyTracker(trackers["mirror_" .. tostring(pid)])
    end
    local probTvdVals, probCosVals = {}, {}
    for i = 1, #perCopy do
        if perCopy[i].policy_prob_tvd ~= nil then probTvdVals[#probTvdVals + 1] = perCopy[i].policy_prob_tvd end
        if perCopy[i].policy_prob_cosine_sim ~= nil then probCosVals[#probCosVals + 1] = perCopy[i].policy_prob_cosine_sim end
    end

    return {
        seed = seed,
        team_preset = teamPreset,
        controller = controller,
        mode = mode,
        action_tvd = meanField(perCopy, "action_tvd"),
        action_cosine_sim = meanField(perCopy, "action_cosine_sim"),
        range_mae = meanField(perCopy, "range_mae"),
        policy_prob_tvd = (#probTvdVals > 0) and (function() local m = meanAndSE(probTvdVals); return m end)() or nil,
        policy_prob_cosine_sim = (#probCosVals > 0) and (function() local m = meanAndSE(probCosVals); return m end)() or nil,
        total_decisions = mirrorBridge and mirrorBridge.decisions or 0,
        runtime_errors = errs,
        per_copy = json.array(perCopy),
    }
end

local function summarizeSuite(records, includeDistinguishability)
    local tvds, coss, maes, distTvds, probTvds, probCoss = {}, {}, {}, {}, {}, {}
    local actionDistSum = {}
    for _, a in ipairs(ACTIONS) do actionDistSum[a] = 0.0 end
    local totalCopies = 0
    local totalDecisions = 0
    local totalErrors = 0

    for i = 1, #records do
        local r = records[i]
        tvds[#tvds + 1] = r.action_tvd
        coss[#coss + 1] = r.action_cosine_sim
        maes[#maes + 1] = r.range_mae
        if includeDistinguishability and r.style_distinguishability_tvd ~= nil then
            distTvds[#distTvds + 1] = r.style_distinguishability_tvd
        end
        if r.policy_prob_tvd ~= nil then probTvds[#probTvds + 1] = r.policy_prob_tvd end
        if r.policy_prob_cosine_sim ~= nil then probCoss[#probCoss + 1] = r.policy_prob_cosine_sim end
        totalDecisions = totalDecisions + (r.total_decisions or 0)
        totalErrors = totalErrors + (r.runtime_errors or 0)
        for j = 1, #(r.per_copy or {}) do
            local c = r.per_copy[j]
            totalCopies = totalCopies + 1
            for _, a in ipairs(ACTIONS) do
                actionDistSum[a] = actionDistSum[a] + ((c.mirror_dist and c.mirror_dist[a]) or 0.0)
            end
        end
    end

    local meanActionDist = {}
    if totalCopies > 0 then
        for _, a in ipairs(ACTIONS) do
            meanActionDist[a] = actionDistSum[a] / totalCopies
        end
    end

    local tvdM, tvdSE = meanAndSE(tvds)
    local cosM, cosSE = meanAndSE(coss)
    local maeM, maeSE = meanAndSE(maes)
    local out = {
        episodes = #records,
        total_decisions = totalDecisions,
        runtime_errors = totalErrors,
        action_tvd_mean = tvdM,
        action_tvd_se = tvdSE,
        action_cosine_sim_mean = cosM,
        action_cosine_sim_se = cosSE,
        range_mae_mean = maeM,
        range_mae_se = maeSE,
        action_distribution = meanActionDist,
    }
    if includeDistinguishability then
        local dM, dSE = meanAndSE(distTvds)
        out.style_distinguishability_tvd_mean = dM
        out.style_distinguishability_tvd_se = dSE
    end
    if #probTvds > 0 then
        local pTM, pTSE = meanAndSE(probTvds)
        local pCM, pCSE = meanAndSE(probCoss)
        out.policy_prob_tvd_mean = pTM
        out.policy_prob_tvd_se = pTSE
        out.policy_prob_cosine_sim_mean = pCM
        out.policy_prob_cosine_sim_se = pCSE
    end
    return out
end

local function computePairedDeltas(baseRecords, polRecords, includeDistinguishability)
    assert(#baseRecords == #polRecords, "Paired delta count mismatch")
    local dTvd, dCos, dMae, dDist = {}, {}, {}, {}
    for i = 1, #baseRecords do
        dTvd[#dTvd + 1] = polRecords[i].action_tvd - baseRecords[i].action_tvd
        dCos[#dCos + 1] = polRecords[i].action_cosine_sim - baseRecords[i].action_cosine_sim
        dMae[#dMae + 1] = polRecords[i].range_mae - baseRecords[i].range_mae
        if includeDistinguishability then
            dDist[#dDist + 1] = polRecords[i].style_distinguishability_tvd - baseRecords[i].style_distinguishability_tvd
        end
    end
    local dtM, dtSE = meanAndSE(dTvd)
    local dcM, dcSE = meanAndSE(dCos)
    local dmM, dmSE = meanAndSE(dMae)
    local out = {
        action_tvd_delta_mean = dtM,
        action_tvd_delta_se = dtSE,
        action_cosine_sim_delta_mean = dcM,
        action_cosine_sim_delta_se = dcSE,
        range_mae_delta_mean = dmM,
        range_mae_delta_se = dmSE,
    }
    if includeDistinguishability then
        local ddM, ddSE = meanAndSE(dDist)
        out.style_distinguishability_tvd_delta_mean = ddM
        out.style_distinguishability_tvd_delta_se = ddSE
    end
    return out
end

local function runEval(args)
    local seedStart = tonumber(args.seedStart) or 6200
    local seedEnd = tonumber(args.seedEnd) or 6215
    local policyPath = args.policy or (ROOT .. "/simulation/lua/exported_mirror_policy.lua")
    local heroPolicyPath = args.heroPolicy or (ROOT .. "/simulation/lua/exported_hero_policy.lua")
    local evalMode = args.mode or "both"
    local duration = tonumber(args.duration) or 25.0
    local warmup = tonumber(args.warmup) or 18.0

    local modes = (evalMode == "both") and { "baseline", "lua_policy" } or { evalMode }
    local synthByMode = { baseline = {}, lua_policy = {} }
    local realByMode = { baseline = {}, lua_policy = {} }
    local totalErrors = 0
    local presets = { "v1_classic", "v2_core" }

    local seeds = {}
    for s = seedStart, seedEnd do seeds[#seeds + 1] = s end

    for idx = 1, #seeds do
        local seed = seeds[idx]
        local hero = ALL_HEROES[((idx - 1) % #ALL_HEROES) + 1]
        local preset = presets[((idx - 1) % #presets) + 1]
        local ctrl = HERO_CONTROLLERS[((idx - 1) % #HERO_CONTROLLERS) + 1]

        for _, m in ipairs(modes) do
            local sr = evalSyntheticSeed(seed, hero, m, policyPath, duration)
            synthByMode[m][#synthByMode[m] + 1] = sr
            totalErrors = totalErrors + sr.runtime_errors

            local rr = evalRealHeroSeed(seed, preset, ctrl, heroPolicyPath, m, policyPath, warmup, duration)
            realByMode[m][#realByMode[m] + 1] = rr
            totalErrors = totalErrors + rr.runtime_errors
        end
    end

    local result = {
        ok = (totalErrors == 0),
        seed_start = seedStart,
        seed_end = seedEnd,
        seed_count = #seeds,
        policy_path = policyPath,
        runtime_errors = totalErrors,
        synthetic_4style = {},
        real_hero_bots = {},
    }
    for _, m in ipairs(modes) do
        result.synthetic_4style[m] = summarizeSuite(synthByMode[m], true)
        result.real_hero_bots[m] = summarizeSuite(realByMode[m], false)
    end
    if evalMode == "both" then
        result.synthetic_4style.paired_delta_trained_minus_baseline = computePairedDeltas(
            synthByMode.baseline, synthByMode.lua_policy, true
        )
        result.real_hero_bots.paired_delta_trained_minus_baseline = computePairedDeltas(
            realByMode.baseline, realByMode.lua_policy, false
        )
    end

    local encoded = json.encode(result)
    if args.out then
        local fh, err = io.open(args.out, "wb")
        assert(fh ~= nil, "Failed to write eval output '" .. tostring(args.out) .. "': " .. tostring(err))
        fh:write(encoded)
        fh:close()
    end
    print(encoded)
    assert(totalErrors == 0, "mirror_demo_collector --eval observed runtimeErrors=" .. tostring(totalErrors))
end

local function parseArgs(argv)
    local out = { cmd = nil }
    local i = 1
    while i <= #argv do
        local a = argv[i]
        if a == "--collect" then out.cmd = "collect"
        elseif a == "--eval" then out.cmd = "eval"
        elseif a == "--out" then i = i + 1; out.out = argv[i]
        elseif a == "--policy" then i = i + 1; out.policy = argv[i]
        elseif a == "--hero-policy" then i = i + 1; out.heroPolicy = argv[i]
        elseif a == "--mode" then i = i + 1; out.mode = argv[i]
        elseif a == "--seed-start" then i = i + 1; out.seedStart = argv[i]
        elseif a == "--seed-end" then i = i + 1; out.seedEnd = argv[i]
        elseif a == "--duration" then i = i + 1; out.duration = argv[i]
        elseif a == "--synth-duration" then i = i + 1; out.synthDuration = argv[i]
        elseif a == "--warmup" then i = i + 1; out.warmup = argv[i]
        elseif a == "--max-train-eps" then i = i + 1; out.maxTrainEps = argv[i]
        elseif a == "--max-val-eps" then i = i + 1; out.maxValEps = argv[i]
        else
            error("Unknown argument: " .. tostring(a))
        end
        i = i + 1
    end
    return out
end

local args = parseArgs(arg or {})
if args.cmd == "collect" then
    runCollect(args)
elseif args.cmd == "eval" then
    runEval(args)
else
    error("Usage: luajit-cli.exe simulation/lua/mirror_demo_collector.lua [--collect|--eval] [options]")
end
