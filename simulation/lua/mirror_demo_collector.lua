-- MirrorCopies Imitation Demonstration Collector & Unseen Evaluator (Track 6A-2 v2)
-- Frozen contract: simulation/docs/STAGE6_CONTRACT.md (Track 6A-2)
-- Modes:
--   --collect : Runs live Winter Coop LuaJIT combat episodes across ALL 18 active beta heroes
--               and ALL 5 team presets (v1_classic, v2_core, v3_magic_summon, v4_control_burst, v5_skirmish)
--               under 6 real hero controllers (balanced, deathball, kiting_split, aggressive_focus,
--               exported_hero_policy.lua, exported_hero_policy_gen2.lua) producing >= 75% real
--               hero_controller demonstrations, plus <= 25% PlayerProfiler SYNTHETIC_PROFILES anchors.
--               Writes JSONL tuples (obs_32, mask_8, target_action_0..7, profile_dist_8, style_id)
--               with strictly disjoint seed splits:
--                 train: 100..2999 | val: 6150..6165 | (test 6200..6215 NEVER touched!)
--   --eval    : Runs live Act III mirror_copies combat episodes on strictly unseen seeds
--               6200..6215 comparing unmodified baseline mirror_copies.lua vs trained
--               exported_mirror_policy.lua (deterministic-PRNG T=0.85 sampling + argmax)
--               across BOTH real hero-bot profiles (all 5 presets / 18 heroes) AND 4 synthetic styles.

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
    "exported_hero_policy_gen2",
}
local TEAM_PRESETS = {
    "v1_classic",
    "v2_core",
    "v3_magic_summon",
    "v4_control_burst",
    "v5_skirmish",
}
local ALL_HEROES = {
    "sven",
    "drow_ranger",
    "wisp",
    "pudge",
    "juggernaut",
    "puck",
    "bounty_hunter",
    "lich",
    "lycan",
    "techies",
    "brewmaster",
    "chen",
    "earth_spirit",
    "templar_assassin",
    "faceless_void",
    "primal_beast",
    "batrider",
    "silencer",
}
local COLLECT_ENCOUNTERS = {
    "trolls", "forest", "bears", "mechanical", "wolf",
    "stone", "ogre_duo", "enigma", "jakiro", "mirror_copies",
}

local TRAIN_SEEDS_CTRL = {
    101, 131, 157, 181, 211, 241, 271, 307, 337, 367,
    397, 431, 463, 491, 521, 557, 587, 617, 647, 677,
    709, 739, 769, 809, 839, 877, 907, 941, 971, 1009,
    1039, 1069, 1103, 1151, 1187, 1223, 1259, 1291, 1327, 1367,
    1409, 1447, 1483, 1523, 1559, 1597, 1637, 1693, 1733, 1777,
    1811, 1861, 1901, 1949, 1993, 2039, 2083, 2129, 2179, 2221,
}
local TRAIN_SEEDS_SYNTH = {
    2267, 2309, 2347, 2383, 2423, 2459, 2503, 2543, 2579,
    2621, 2663, 2699, 2741, 2789, 2833, 2879, 2917, 2963,
}
local VAL_SEEDS = {
    6150, 6151, 6152, 6153, 6154, 6155, 6156, 6157,
    6158, 6159, 6160, 6161, 6162, 6163, 6164, 6165,
}
local DEFAULT_EVAL_TEMP = MirrorPolicyBridge.DEFAULT_TEMPERATURE or 0.85

local function resolveControllerConfig(controller, heroPolicyPath, heroPolicyGen2Path)
    if controller == "exported_hero_policy_gen2" then
        return "lua_policy", heroPolicyGen2Path or (ROOT .. "/simulation/lua/exported_hero_policy_gen2.lua"), "balanced"
    elseif controller == "exported_hero_policy" then
        return "lua_policy", heroPolicyPath or (ROOT .. "/simulation/lua/exported_hero_policy.lua"), "balanced"
    end
    return "scripted", heroPolicyPath, controller
end

local function sortedKeys(t)
    local out = {}
    for k in pairs(t or {}) do out[#out + 1] = tostring(k) end
    table.sort(out)
    return out
end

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
    lich_sinister_gaze = true,
    brewmaster_thunder_clap = true,
    wc_clap = true,
    brewmaster_cinder_brew = true,
    chen_penitence = true,
    wc_pen = true,
    earth_spirit_boulder_smash = true,
    earth_spirit_rolling_boulder = true,
    wc_rolling = true,
    earth_spirit_geomagnetic_grip = true,
    wc_gripstone = true,
    templar_assassin_psionic_trap = true,
    faceless_void_time_dilation = true,
    wc_dilate = true,
    faceless_void_chronosphere = true,
    wc_zone = true,
    primal_beast_onslaught = true,
    wc_momentum = true,
    primal_beast_pulverize = true,
    wc_primal_beast_pulverize = true,
    primal_beast_rock_throw = true,
    wc_primal_beast_rock_throw = true,
    batrider_flamebreak = true,
    wc_airraid = true,
    batrider_flaming_lasso = true,
    silencer_last_word = true,
    silencer_global_silence = true,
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
    lich_frost_shield = true,
    lycan_howl = true,
    lycan_shapeshift = true,
    techies_reactive_tazer = true,
    wc_techies_reactive_tazer = true,
    brewmaster_drunken_brawler = true,
    chen_divine_favor = true,
    wc_favor = true,
    chen_hand_of_god = true,
    templar_assassin_refraction = true,
    faceless_void_time_walk = true,
    primal_beast_uproar = true,
    batrider_firefly = true,
    wc_fire = true,
}

local ALLY_PEEL_CAST_SET = {
    wc_sven_storm_bolt = true,
    sven_storm_bolt = true,
    wc_anchor = true,
    puck_dream_coil = true,
    puck_waning_rift = true,
    drow_ranger_wave_of_silence = true,
    pudge_dismember = true,
    juggernaut_healing_ward = true,
    wisp_tether = true,
    wc_link = true,
    lich_sinister_gaze = true,
    lich_frost_shield = true,
    brewmaster_thunder_clap = true,
    wc_clap = true,
    chen_penitence = true,
    wc_pen = true,
    chen_divine_favor = true,
    wc_favor = true,
    chen_hand_of_god = true,
    earth_spirit_boulder_smash = true,
    earth_spirit_rolling_boulder = true,
    wc_rolling = true,
    earth_spirit_geomagnetic_grip = true,
    wc_gripstone = true,
    faceless_void_time_dilation = true,
    wc_dilate = true,
    faceless_void_chronosphere = true,
    wc_zone = true,
    primal_beast_pulverize = true,
    wc_primal_beast_pulverize = true,
    primal_beast_rock_throw = true,
    wc_primal_beast_rock_throw = true,
    batrider_flamebreak = true,
    wc_airraid = true,
    batrider_flaming_lasso = true,
    silencer_last_word = true,
    silencer_global_silence = true,
}

local function classifyHeroOrder(unit, order, targetDist, nearEnemy, prefRange, retreatHpPct, allyUnderFire, legal, isRangedOverride)
    local ot = order.OrderType
    local hpPct = getHpPct(unit)
    local isRanged = isRangedOverride
    if isRanged == nil then
        isRanged = (unit._isRanged == true) or (unit.IsRangedAttacker and unit:IsRangedAttacker() == true)
    end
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
            -- Already within melee attack envelope (150 range + hull radii ~= 220u): holding ground and trading blows.
            -- Beyond 220u: closing distance / initiating melee engagement.
            if targetDist <= 220 then
                action = "hold_attack"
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
    local ctrlMode, ctrlPolPath, ctrlStrat = resolveControllerConfig(opts.controller, opts.heroPolicyPath, opts.heroPolicyGen2Path)
    local heroBridge = HeroPolicyBridge.new({
        mode = ctrlMode,
        policyPath = ctrlPolPath,
        heroStrategy = ctrlStrat,
    })
    heroBridge:attach(rt, {
        mode = ctrlMode,
        policyPath = ctrlPolPath,
        heroStrategy = ctrlStrat,
    })
    local rng = makeRng(opts.seed * 19 + 7)

    local records = {}
    local lastRecAt = {}
    local teamBoard = {}
    local reqCooldowns = { [0] = {}, [1] = {}, [2] = {}, [3] = {} }
    local Mirror = rt.modules.MirrorCopies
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
                -- Mirror live MirrorCopies peel_request teamBoard entries without altering hero actions or labels.
                for i = #teamBoard, 1, -1 do
                    if teamBoard[i].expiresAt <= now then table.remove(teamBoard, i) end
                end
                for apid = 0, 3 do
                    local ah = rt.team and rt.team[apid]
                    if isAlive(ah) and getHpPct(ah) < Mirror.CFG.peelHpPct then
                        local cd = reqCooldowns[apid].peel_request or 0
                        if now >= cd then
                            reqCooldowns[apid].peel_request = now + Mirror.CFG.peelRequestCooldown
                            teamBoard[#teamBoard + 1] = {
                                fromId = "hero_" .. tostring(apid),
                                kind = "peel_request",
                                expiresAt = now + Mirror.CFG.requestTTL,
                            }
                        end
                    end
                end
                local ctx = makeRichHeroContext(rt, unit, pid, richProfiler, teamBoard, now)
                if ctx then
                    local action, castName = classifyHeroOrder(
                        unit, order, ctx.targetDist, ctx.nearEnemy,
                        ctx.info.prefRange, ctx.info.retreatHpPct,
                        ctx.allyUnderFire, ctx.legal, ctx.info.isRanged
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
        if opts.midBrawlHp then
            -- Realistic mid-brawl HP snapshot so real hero controllers generate genuine
            -- low-HP retreat, defensive-cast, and wounded-ally peel observations.
            for pid = 0, 3 do
                local h = rt.team[pid]
                if isAlive(h) and h.SetHealth and h.GetMaxHealth then
                    local frac = 0.24 + rng:next() * 0.56
                    h:SetHealth(math.max(1, math.floor(h:GetMaxHealth() * frac)))
                end
            end
        end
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
    local lastRecAt = { [0] = -10, [1] = -10, [2] = -10, [3] = -10 }
    local synthRecordGap = tonumber(opts.recordGap) or 0.60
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

                        if (now - rt.encounterStartedAt) >= 0.6 and (now - lastRecAt[pid]) >= synthRecordGap then
                            lastRecAt[pid] = now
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
    local heroPolicyGen2Path = args.heroPolicyGen2 or (ROOT .. "/simulation/lua/exported_hero_policy_gen2.lua")
    local maxTrainCtrl = tonumber(args.maxTrainEps) or #TRAIN_SEEDS_CTRL
    local maxTrainSynth = tonumber(args.maxTrainSynthEps) or tonumber(args.maxTrainEps) or #TRAIN_SEEDS_SYNTH
    local maxVal = tonumber(args.maxValEps) or #VAL_SEEDS
    local ctrlDuration = tonumber(args.duration) or 22.0
    local synthDuration = tonumber(args.synthDuration) or 18.0
    local synthRecordGap = tonumber(args.synthRecordGap) or 0.65

    local allRecords = {}
    local totalErrors = 0
    local countsBySplit = { train = 0, val = 0 }
    local countsBySource = { hero_controller = 0, synthetic_live = 0 }
    local countsBySplitSource = {
        train = { hero_controller = 0, synthetic_live = 0 },
        val = { hero_controller = 0, synthetic_live = 0 },
    }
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
            countsBySplitSource[r.split][r.source] = (countsBySplitSource[r.split][r.source] or 0) + 1
            countsByHero[r.hero] = (countsByHero[r.hero] or 0) + 1
            countsByStyle[r.style_id] = (countsByStyle[r.style_id] or 0) + 1
            local aName = ACTIONS[r.target_action + 1]
            countsByAction[aName] = (countsByAction[aName] or 0) + 1
        end
    end

    -- 1. Real hero controllers across ALL 5 team presets (18/18 heroes) & ALL 6 controllers (train: seeds 100..2999)
    for i = 1, math.min(maxTrainCtrl, #TRAIN_SEEDS_CTRL) do
        local seed = TRAIN_SEEDS_CTRL[i]
        assert(seed >= 100 and seed <= 2999, "Train seed out of 100..2999: " .. tostring(seed))
        local preset = TEAM_PRESETS[((i - 1) % #TEAM_PRESETS) + 1]
        local ctrl = HERO_CONTROLLERS[(math.floor((i - 1) / #TEAM_PRESETS) % #HERO_CONTROLLERS) + 1]
        local enc = COLLECT_ENCOUNTERS[((i - 1) % #COLLECT_ENCOUNTERS) + 1]
        local recs, errs = collectHeroControllerEpisode({
            split = "train",
            seed = seed,
            teamPreset = preset,
            controller = ctrl,
            encounter = enc,
            duration = ctrlDuration,
            heroPolicyPath = heroPolicyPath,
            heroPolicyGen2Path = heroPolicyGen2Path,
            midBrawlHp = ((i % 3) == 0),
        })
        appendRecs(recs, errs, "train", seed)
    end

    -- 2. Bounded <= 25% synthetic extreme-style anchors across all 18 heroes (train: seeds 100..2999)
    for i = 1, math.min(maxTrainSynth, #TRAIN_SEEDS_SYNTH) do
        local seed = TRAIN_SEEDS_SYNTH[i]
        assert(seed >= 100 and seed <= 2999, "Train seed out of 100..2999: " .. tostring(seed))
        local hero = ALL_HEROES[((i - 1) % #ALL_HEROES) + 1]
        local enc = COLLECT_ENCOUNTERS[((i - 1) % #COLLECT_ENCOUNTERS) + 1]
        local heroes = { hero, hero, hero, hero }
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
            recordGap = synthRecordGap,
            midBrawlHp = ((i % 2) == 0),
        })
        appendRecs(recs, errs, "train", seed)
    end

    -- 3. Validation split (strictly seeds 6150..6165): 12 real hero_controller eps (all 5 presets / 18 heroes) + 4 synthetic anchors
    local valN = math.min(maxVal, #VAL_SEEDS)
    local valCtrlCount = math.max(1, math.floor(valN * 0.75 + 0.5))
    if valN >= 16 then valCtrlCount = 12 end
    for i = 1, valN do
        local seed = VAL_SEEDS[i]
        assert(seed >= 6150 and seed <= 6165, "Val seed out of 6150..6165: " .. tostring(seed))
        if i <= valCtrlCount then
            local preset = TEAM_PRESETS[((i - 1) % #TEAM_PRESETS) + 1]
            local ctrl = HERO_CONTROLLERS[(math.floor((i - 1) / #TEAM_PRESETS) % #HERO_CONTROLLERS) + 1]
            local enc = COLLECT_ENCOUNTERS[((i - 1) % #COLLECT_ENCOUNTERS) + 1]
            local recs, errs = collectHeroControllerEpisode({
                split = "val",
                seed = seed,
                teamPreset = preset,
                controller = ctrl,
                encounter = enc,
                duration = ctrlDuration,
                heroPolicyPath = heroPolicyPath,
                heroPolicyGen2Path = heroPolicyGen2Path,
                midBrawlHp = ((i % 3) == 0),
            })
            appendRecs(recs, errs, "val", seed)
        else
            local si = i - valCtrlCount
            local hero = ALL_HEROES[((si * 4 - 1) % #ALL_HEROES) + 1]
            local enc = COLLECT_ENCOUNTERS[((i - 1) % #COLLECT_ENCOUNTERS) + 1]
            local styles = {}
            for s = 0, 3 do
                styles[s + 1] = SYNTHETIC_IDS[((s + si - 1) % #SYNTHETIC_IDS) + 1]
            end
            local recs, errs = collectSyntheticProfileEpisode({
                split = "val",
                seed = seed,
                heroes = { hero, hero, hero, hero },
                styles = styles,
                encounter = enc,
                duration = synthDuration,
                recordGap = synthRecordGap,
                midBrawlHp = ((si % 2) == 0),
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
    local heroesCovered = sortedKeys(countsByHero)
    local trTotal = math.max(1, countsBySplit.train)
    local vaTotal = math.max(1, countsBySplit.val)
    local totTotal = math.max(1, #allRecords)

    print(json.encode({
        ok = true,
        output_path = outPath,
        total_records = #allRecords,
        runtime_errors = totalErrors,
        splits = countsBySplit,
        sources = countsBySource,
        source_counts = {
            train = {
                hero_controller = countsBySplitSource.train.hero_controller,
                synthetic_live = countsBySplitSource.train.synthetic_live,
                hero_controller_fraction = countsBySplitSource.train.hero_controller / trTotal,
            },
            val = {
                hero_controller = countsBySplitSource.val.hero_controller,
                synthetic_live = countsBySplitSource.val.synthetic_live,
                hero_controller_fraction = countsBySplitSource.val.hero_controller / vaTotal,
            },
            total = {
                hero_controller = countsBySource.hero_controller,
                synthetic_live = countsBySource.synthetic_live,
                hero_controller_fraction = countsBySource.hero_controller / totTotal,
            },
        },
        hero_coverage_count = #heroesCovered,
        heroes_covered = json.array(heroesCovered),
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
local function evalSyntheticSeed(seed, heroKind, bridgeMode, policyPath, duration, samplingMode, temperature)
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
        mode = bridgeMode,
        policyPath = policyPath,
        allowFallback = false,
        samplingMode = samplingMode or "sample",
        temperature = temperature or DEFAULT_EVAL_TEMP,
        rngSeed = seed * 97 + 13,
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
        error("evalSyntheticSeed(" .. tostring(seed) .. "," .. bridgeMode .. ") failed: " .. tostring(errRun))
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
        heroes = json.array({ heroKind }),
        mode = bridgeMode,
        sampling_mode = (bridgeMode == "lua_policy") and (samplingMode or "sample") or "baseline",
        temperature = (bridgeMode == "lua_policy" and (samplingMode or "sample") == "sample") and (temperature or DEFAULT_EVAL_TEMP) or nil,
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
local function evalRealHeroSeed(seed, teamPreset, controller, heroPolicyPath, heroPolicyGen2Path, bridgeMode, policyPath, warmupDur, evalDur, samplingMode, temperature)
    local rt = Runtime.create({
        repoRoot = ROOT,
        seed = seed,
        teamPreset = teamPreset,
        giftMode = "all4",
    })
    local richProfiler = Profiler.new({ alpha = 6.0, minActionGap = 0.25 })
    local ctrlMode, ctrlPolPath, ctrlStrat = resolveControllerConfig(controller, heroPolicyPath, heroPolicyGen2Path)
    local heroBridge = HeroPolicyBridge.new({
        mode = ctrlMode,
        policyPath = ctrlPolPath,
        heroStrategy = ctrlStrat,
    })
    heroBridge:attach(rt, {
        mode = ctrlMode,
        policyPath = ctrlPolPath,
        heroStrategy = ctrlStrat,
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
                        ctx.allyUnderFire, ctx.legal, ctx.info.isRanged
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
    local heroSet = {}
    for pid = 0, 3 do
        local h = rt.team[pid]
        if isValid(h) then heroSet[heroKindFromUnit(h)] = true end
    end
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
            mode = bridgeMode,
            policyPath = policyPath,
            allowFallback = false,
            samplingMode = samplingMode or "sample",
            temperature = temperature or DEFAULT_EVAL_TEMP,
            rngSeed = seed * 101 + 29,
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
        error("evalRealHeroSeed(" .. tostring(seed) .. "," .. bridgeMode .. ") failed: " .. tostring(errRun))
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
        heroes = json.array(sortedKeys(heroSet)),
        controller = controller,
        mode = bridgeMode,
        sampling_mode = (bridgeMode == "lua_policy") and (samplingMode or "sample") or "baseline",
        temperature = (bridgeMode == "lua_policy" and (samplingMode or "sample") == "sample") and (temperature or DEFAULT_EVAL_TEMP) or nil,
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
    local heroSet = {}
    for _, a in ipairs(ACTIONS) do actionDistSum[a] = 0.0 end
    local totalCopies = 0
    local totalDecisions = 0
    local totalErrors = 0

    for i = 1, #records do
        local r = records[i]
        tvds[#tvds + 1] = r.action_tvd
        coss[#coss + 1] = r.action_cosine_sim
        maes[#maes + 1] = r.range_mae
        for _, hName in ipairs(r.heroes or {}) do heroSet[hName] = true end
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
    local heroesCovered = sortedKeys(heroSet)
    local out = {
        episodes = #records,
        total_decisions = totalDecisions,
        runtime_errors = totalErrors,
        hero_coverage_count = #heroesCovered,
        heroes_covered = json.array(heroesCovered),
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
    local heroPolicyGen2Path = args.heroPolicyGen2 or (ROOT .. "/simulation/lua/exported_hero_policy_gen2.lua")
    local evalMode = args.mode or "both"
    local duration = tonumber(args.duration) or 25.0
    local warmup = tonumber(args.warmup) or 18.0
    local temperature = tonumber(args.temperature) or DEFAULT_EVAL_TEMP

    local evalSpecs = {}
    if evalMode == "both" then
        evalSpecs = {
            { key = "baseline", bridgeMode = "baseline", samplingMode = "argmax" },
            { key = "lua_policy", bridgeMode = "lua_policy", samplingMode = "sample" },
            { key = "lua_policy_argmax", bridgeMode = "lua_policy", samplingMode = "argmax" },
        }
    elseif evalMode == "baseline" then
        evalSpecs = { { key = "baseline", bridgeMode = "baseline", samplingMode = "argmax" } }
    elseif evalMode == "lua_policy" then
        evalSpecs = { { key = "lua_policy", bridgeMode = "lua_policy", samplingMode = args.samplingMode or "sample" } }
    elseif evalMode == "lua_policy_argmax" then
        evalSpecs = { { key = "lua_policy_argmax", bridgeMode = "lua_policy", samplingMode = "argmax" } }
    else
        error("Unsupported --mode: " .. tostring(evalMode))
    end

    local synthByKey = {}
    local realByKey = {}
    for _, sp in ipairs(evalSpecs) do
        synthByKey[sp.key] = {}
        realByKey[sp.key] = {}
    end
    local totalErrors = 0
    local allHeroesSeen = {}

    local seeds = {}
    for s = seedStart, seedEnd do seeds[#seeds + 1] = s end

    for idx = 1, #seeds do
        local seed = seeds[idx]
        local hero = ALL_HEROES[((idx - 1) % #ALL_HEROES) + 1]
        local preset = TEAM_PRESETS[((idx - 1) % #TEAM_PRESETS) + 1]
        local ctrl = HERO_CONTROLLERS[((idx - 1) % #HERO_CONTROLLERS) + 1]

        for _, sp in ipairs(evalSpecs) do
            local sr = evalSyntheticSeed(seed, hero, sp.bridgeMode, policyPath, duration, sp.samplingMode, temperature)
            synthByKey[sp.key][#synthByKey[sp.key] + 1] = sr
            totalErrors = totalErrors + sr.runtime_errors
            for _, hName in ipairs(sr.heroes or {}) do allHeroesSeen[hName] = true end

            local rr = evalRealHeroSeed(seed, preset, ctrl, heroPolicyPath, heroPolicyGen2Path, sp.bridgeMode, policyPath, warmup, duration, sp.samplingMode, temperature)
            realByKey[sp.key][#realByKey[sp.key] + 1] = rr
            totalErrors = totalErrors + rr.runtime_errors
            for _, hName in ipairs(rr.heroes or {}) do allHeroesSeen[hName] = true end
        end
    end

    local heroesUnion = sortedKeys(allHeroesSeen)
    local result = {
        ok = (totalErrors == 0),
        seed_start = seedStart,
        seed_end = seedEnd,
        seed_count = #seeds,
        policy_path = policyPath,
        sampling_mode = "sample",
        sampling_temperature = temperature,
        hero_coverage_count = #heroesUnion,
        heroes_covered = json.array(heroesUnion),
        runtime_errors = totalErrors,
        synthetic_4style = {},
        real_hero_bots = {},
    }
    for _, sp in ipairs(evalSpecs) do
        local sSum = summarizeSuite(synthByKey[sp.key], true)
        local rSum = summarizeSuite(realByKey[sp.key], false)
        sSum.sampling_mode = (sp.bridgeMode == "lua_policy") and sp.samplingMode or "baseline"
        rSum.sampling_mode = (sp.bridgeMode == "lua_policy") and sp.samplingMode or "baseline"
        if sp.bridgeMode == "lua_policy" and sp.samplingMode == "sample" then
            sSum.temperature = temperature
            rSum.temperature = temperature
        end
        result.synthetic_4style[sp.key] = sSum
        result.real_hero_bots[sp.key] = rSum
    end
    if evalMode == "both" then
        result.synthetic_4style.paired_delta_trained_minus_baseline = computePairedDeltas(
            synthByKey.baseline, synthByKey.lua_policy, true
        )
        result.real_hero_bots.paired_delta_trained_minus_baseline = computePairedDeltas(
            realByKey.baseline, realByKey.lua_policy, false
        )
        result.synthetic_4style.paired_delta_argmax_minus_baseline = computePairedDeltas(
            synthByKey.baseline, synthByKey.lua_policy_argmax, true
        )
        result.real_hero_bots.paired_delta_argmax_minus_baseline = computePairedDeltas(
            realByKey.baseline, realByKey.lua_policy_argmax, false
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
        elseif a == "--hero-policy-gen2" then i = i + 1; out.heroPolicyGen2 = argv[i]
        elseif a == "--mode" then i = i + 1; out.mode = argv[i]
        elseif a == "--sampling-mode" then i = i + 1; out.samplingMode = argv[i]
        elseif a == "--temperature" then i = i + 1; out.temperature = argv[i]
        elseif a == "--seed-start" then i = i + 1; out.seedStart = argv[i]
        elseif a == "--seed-end" then i = i + 1; out.seedEnd = argv[i]
        elseif a == "--duration" then i = i + 1; out.duration = argv[i]
        elseif a == "--synth-duration" then i = i + 1; out.synthDuration = argv[i]
        elseif a == "--synth-record-gap" then i = i + 1; out.synthRecordGap = argv[i]
        elseif a == "--warmup" then i = i + 1; out.warmup = argv[i]
        elseif a == "--max-train-eps" then i = i + 1; out.maxTrainEps = argv[i]
        elseif a == "--max-train-synth-eps" then i = i + 1; out.maxTrainSynthEps = argv[i]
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
