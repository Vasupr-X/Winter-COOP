-- Hybrid HordeAI Policy Bridge (Winter Coop Simulation Lab)
-- Implements the frozen RL/MARL contract in simulation/docs/RL_CONTRACT.md (§1-§3)
-- WITHOUT modifying winter/ai/horde_ai.lua.
-- Enforces strict Alien: Isolation local perception (radius 1350u) for actor observations.

local ArenaCfg = require("winter.arena_cfg")
local HordeAI = require("winter.ai.horde_ai")
local Observer = require("winter.ai.observer")
local json = require("json")

local Bridge = {}
Bridge.__index = Bridge

Bridge.OBS_DIM = 28
Bridge.GLOBAL_DIM = 8
Bridge.ACT_DIM = 9
Bridge.VISION_RADIUS = 1350
Bridge.ALLY_QUERY_RADIUS = 900

Bridge.ACTION_NAMES = {
    [0] = "ENGAGE_PRIMARY_DIRECT",
    [1] = "FLANK_LEFT_PRIMARY",
    [2] = "FLANK_RIGHT_PRIMARY",
    [3] = "SWITCH_ALT_HERO",
    [4] = "STANDOFF_KITE_SMART",
    [5] = "ORBIT_PRESSURE",
    [6] = "SUPPORT_CLUSTER",
    [7] = "EVADE_HAZARD_SAFE",
    [8] = "COORDINATED_HOLD_STRIKE",
}

Bridge.ACTION_SHORT = {
    [0] = "ENGAGE",
    [1] = "FLANK_L",
    [2] = "FLANK_R",
    [3] = "SW_ALT",
    [4] = "KITE",
    [5] = "ORBIT",
    [6] = "CLUSTER",
    [7] = "EVADE",
    [8] = "HOLD_STR",
}

local ROLE_INDEX = {
    melee = 1,
    ranged = 2,
    caster = 3,
    support = 4,
    captain = 5,
}

local ROLE_BAND = {
    melee = { min = 0, ideal = 125, max = 210 },
    captain = { min = 0, ideal = 135, max = 220 },
    ranged = { min = 340, ideal = 510, max = 680 },
    caster = { min = 440, ideal = 600, max = 760 },
    support = { min = 280, ideal = 420, max = 620 },
}

local FALLBACK_ANGLES_DEG = { 0, 35, -35, 70, -70, 110, -110, 150, -150 }

local function clamp(v, lo, hi)
    if type(v) ~= "number" or v ~= v then return lo end
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function isValid(u)
    return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function isAlive(u)
    if not isValid(u) then return false end
    if u.IsAlive then return u:IsAlive() end
    return u._alive == true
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

local function angleDiffAbs(a, b)
    local d = (a - b) % (math.pi * 2)
    if d > math.pi then d = d - math.pi * 2 end
    return math.abs(d)
end

local function unitId(u)
    if not u then return "e_0" end
    if u.entindex then return "e_" .. tostring(u:entindex()) end
    return "e_" .. tostring(u.id or 0)
end

local function getUnitAttackRange(u)
    if not isValid(u) then return 150 end
    if u.Script_GetAttackRange then
        local ok, r = pcall(u.Script_GetAttackRange, u)
        if ok and type(r) == "number" and r > 0 then return r end
    end
    if u.GetBaseAttackRange then
        local ok, r = pcall(u.GetBaseAttackRange, u)
        if ok and type(r) == "number" and r > 0 then return r end
    end
    return 150
end

local function toVec(p)
    if Vector then return Vector(p.x or 0, p.y or 0, p.z or 0) end
    return { x = p.x or 0, y = p.y or 0, z = p.z or 0 }
end

local function isFriendlyHazardMeta(rawHz, unit)
    if not rawHz then return false end
    local uTeam = (unit and unit.GetTeamNumber and unit:GetTeamNumber()) or DOTA_TEAM_BADGUYS
    if rawHz.team ~= nil then
        return rawHz.team == uTeam
    end
    local owner = rawHz.owner
    if owner and isValid(owner) then
        if owner.winterFoe == true or owner.boss == true then return true end
        if owner.GetTeamNumber and owner:GetTeamNumber() == uTeam then return true end
    end
    return false
end

local function isWalkable(nav, pt, origin)
    if not pt or type(pt.x) ~= "number" or type(pt.y) ~= "number" then return false end
    if nav and nav.isTraversable then
        if not nav:isTraversable(pt.x, pt.y, 24) then return false end
        if origin and not nav:isTraversable((origin.x + pt.x) * 0.5, (origin.y + pt.y) * 0.5, 16) then
            return false
        end
        return true
    end
    if GridNav and GridNav.IsTraversable then
        return GridNav:IsTraversable(toVec(pt)) and (not GridNav.IsBlocked or not GridNav:IsBlocked(toVec(pt)))
    end
    return true
end

local function pickSafeCourtPos(runtime, origin, tx, ty, z)
    local center = (runtime and runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }
    local nav = runtime and runtime.nav
    local clamped = ArenaCfg.clampPointToCourt(center, { x = tx, y = ty, z = z or center.z or -128 }, 110)
    if isWalkable(nav, clamped, origin) then
        return clamped
    end
    if origin then
        local dx = clamped.x - origin.x
        local dy = clamped.y - origin.y
        local step = math.sqrt(dx * dx + dy * dy)
        if step > 1 then
            local baseAng = math.atan2(dy, dx)
            for i = 1, #FALLBACK_ANGLES_DEG do
                local a = baseAng + math.rad(FALLBACK_ANGLES_DEG[i])
                local cx = origin.x + math.cos(a) * step
                local cy = origin.y + math.sin(a) * step
                local cp = ArenaCfg.clampPointToCourt(center, { x = cx, y = cy, z = z or center.z or -128 }, 110)
                if isWalkable(nav, cp, origin) then
                    return cp
                end
            end
        end
    end
    if nav and nav.clampWalkable then
        local cx, cy, cz = nav:clampWalkable(clamped.x, clamped.y, 32)
        return { x = cx, y = cy, z = cz }
    end
    return clamped
end

local function hasRoleTokenCapacity(hordeAI, role, now)
    local poolName = HordeAI.ROLE_TOKEN_POOL and HordeAI.ROLE_TOKEN_POOL[role]
    if not poolName then return true end
    if hordeAI.pruneTokens then hordeAI:pruneTokens(now) end
    local spec = hordeAI.cfg and hordeAI.cfg.tokenPools and hordeAI.cfg.tokenPools[poolName]
    if not spec then return true end
    local holders = hordeAI.tokens and hordeAI.tokens[poolName]
    if not holders then return true end
    local count = 0
    for _, exp in pairs(holders) do
        if exp and exp > now then count = count + 1 end
    end
    return count < (spec.cap or 1)
end

local function deterministicNormal()
    -- Box-Muller using deterministic RandomFloat from s2_adapter.
    local u1 = math.max(1e-6, RandomFloat(0.0, 1.0))
    local u2 = RandomFloat(0.0, 1.0)
    return math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2)
end

local function loadExportedPolicy(root, explicitPath)
    local candidates = {}
    if explicitPath and #explicitPath > 0 then
        candidates[#candidates + 1] = explicitPath
    end
    if root and #root > 0 then
        candidates[#candidates + 1] = root .. "/simulation/lua/exported_horde_policy.lua"
    end
    candidates[#candidates + 1] = "simulation/lua/exported_horde_policy.lua"

    for i = 1, #candidates do
        local p = candidates[i]
        local fh = io.open(p, "rb")
        if fh then
            fh:close()
            local chunk, err = loadfile(p)
            if chunk then
                local ok, mod = pcall(chunk)
                if ok and type(mod) == "table" and type(mod.act) == "function" then
                    return mod, p
                end
                return nil, "load_error:" .. tostring(mod)
            end
            return nil, "load_error:" .. tostring(err)
        end
    end
    return nil, "missing"
end

local function resolveHordeAI(runtime)
    if runtime and runtime.manager and runtime.manager.hordeAI then
        return runtime.manager.hordeAI
    end
    if runtime and runtime.encounters and runtime.encounters.hordeAI then
        return runtime.encounters.hordeAI
    end
    return nil
end

local function resolveManager(runtime)
    return (runtime and runtime.manager) or (runtime and runtime.encounters) or nil
end

function Bridge.new(opts)
    opts = opts or {}
    local syncMode = tostring(opts.syncMode or "live_decide")
    if syncMode ~= "live_decide" and syncMode ~= "step_sync" then
        error("HordePolicyBridge.new invalid syncMode: " .. syncMode)
    end
    return setmetatable({
        runtime = nil,
        hordeAI = nil,
        origDecide = nil,
        eventToken = nil,
        mode = opts.mode or "baseline",
        syncMode = syncMode,
        policyPath = opts.policyPath,
        policy = nil,
        policyLoaded = false,
        policyStatus = "unloaded",
        obsNoiseStd = tonumber(opts.obsNoiseStd) or 0.0,
        externalActions = {},
        syncedLuaActions = {},
        -- Per-episode telemetry & reward state
        prevUnitState = {},
        pendingDamageByUnit = {},
        seenUnits = {},
        heroPrevPos = {},
        actionCounts = {},
        ep = nil,
        _attached = false,
    }, Bridge)
end

function Bridge:_resetStats()
    self.prevUnitState = {}
    self.pendingDamageByUnit = {}
    self.seenUnits = {}
    self.heroPrevPos = {}
    self.actionCounts = {}
    for a = 0, Bridge.ACT_DIM - 1 do
        self.actionCounts[tostring(a)] = 0
    end
    self.ep = {
        decisions = 0,
        rewardSum = 0,
        rEncircleSum = 0,
        rRoleSum = 0,
        rPressureSum = 0,
        rSurvivalSum = 0,
        rEngageSum = 0,
        angularSpreadSum = 0,
        angularSpreadCount = 0,
        clumpCount = 0,
        roleHitCount = 0,
        pressureOkCount = 0,
        pressureEvalCount = 0,
        hazardExpCount = 0,
        stallCount = 0,
        totalHeroDmg = 0,
        heroDisplacement = 0,
        baselineFallbackCount = 0,
    }
end

function Bridge:setMode(mode, policyPath)
    local m = tostring(mode or "baseline")
    if m ~= "baseline" and m ~= "external" and m ~= "lua_policy" then
        error("HordePolicyBridge:setMode invalid mode: " .. m)
    end
    local prevPath = self.policyPath
    self.mode = m
    if policyPath ~= nil then
        self.policyPath = policyPath
    elseif m ~= "lua_policy" then
        self.policyPath = nil
    end
    if m == "lua_policy" then
        local pathChanged = (policyPath ~= nil and policyPath ~= prevPath)
        if not self.policyLoaded or pathChanged then
            local root = self.runtime and self.runtime.root or "."
            local pol, info = loadExportedPolicy(root, self.policyPath)
            self.policyLoadCount = (self.policyLoadCount or 0) + 1
            if pol then
                self.policy = pol
                self.policyLoaded = true
                self.policyStatus = tostring(info)
            else
                self.policy = nil
                self.policyLoaded = false
                self.policyStatus = tostring(info)
            end
        end
    end
    return self.policyLoaded
end

function Bridge:setSyncMode(mode)
    local m = tostring(mode or "live_decide")
    if m ~= "live_decide" and m ~= "step_sync" then
        error("HordePolicyBridge:setSyncMode invalid syncMode: " .. m)
    end
    if self.syncMode ~= m then
        self.syncMode = m
        self.syncedLuaActions = {}
    end
    return self.syncMode
end

function Bridge:prepareSyncedLuaActions(runtime)
    self.syncedLuaActions = {}
    if self.mode ~= "lua_policy" or self.syncMode ~= "step_sync" then
        return self.syncedLuaActions
    end
    if not (self.policyLoaded and self.policy and type(self.policy.act) == "function") then
        return self.syncedLuaActions
    end
    runtime = runtime or self.runtime
    if not runtime then return self.syncedLuaActions end

    local applyNoise = (self.obsNoiseStd > 0)
    local world = runtime:getWorldSnapshot(true)
    local worldTime = world and world.time or nil
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    local aliveList = {}
    for i = 1, #foes do
        local u = foes[i]
        if isValid(u) and not u.boss and isAlive(u) then
            aliveList[#aliveList + 1] = { uid = unitId(u), unit = u }
        end
    end
    table.sort(aliveList, function(a, b) return a.uid < b.uid end)

    for i = 1, #aliveList do
        local item = aliveList[i]
        local prev = self.prevUnitState[item.uid]
        local obs
        if applyNoise and prev and prev.lastObs and prev.lastObsTime == worldTime then
            obs = prev.lastObs
        else
            obs = self:buildUnitObs(item.unit, world, applyNoise)
        end
        local ok, a = pcall(self.policy.act, obs)
        if ok and type(a) == "number" then
            self.syncedLuaActions[item.uid] = math.floor(clamp(a, 0, Bridge.ACT_DIM - 1))
        end
    end
    return self.syncedLuaActions
end

function Bridge:setExternalActions(actionMap)
    local clean = {}
    if type(actionMap) == "table" then
        for k, v in pairs(actionMap) do
            local num = tonumber(v)
            if num ~= nil then
                num = math.floor(num)
                if num >= 0 and num < Bridge.ACT_DIM then
                    clean[tostring(k)] = num
                end
            end
        end
    end
    self.externalActions = clean
end

function Bridge:resetEpisode(runtime)
    if runtime then self.runtime = runtime end
    self:_resetStats()
    self.externalActions = {}
    self.syncedLuaActions = {}
    if self.runtime and self.runtime.domainRand then
        self.obsNoiseStd = 0.02
    elseif self.runtime then
        self.obsNoiseStd = 0.0
    end
    if self.mode == "lua_policy" and not self.policyLoaded then
        self:setMode("lua_policy", self.policyPath)
    end
    if self.runtime and self.runtime.team then
        for pid, h in pairs(self.runtime.team) do
            if isAlive(h) then
                local p = getPos(h)
                self.heroPrevPos[pid] = { x = p.x, y = p.y }
            end
        end
    end
end

function Bridge:attach(runtime, opts)
    opts = opts or {}
    if self._attached then self:detach() end
    self.runtime = runtime
    local hordeAI = resolveHordeAI(runtime)
    assert(hordeAI and type(hordeAI.decide) == "function", "HordePolicyBridge:attach requires runtime.manager.hordeAI.decide")
    self.hordeAI = hordeAI
    self.origDecide = hordeAI.decide

    if opts.obsNoiseStd ~= nil then
        self.obsNoiseStd = tonumber(opts.obsNoiseStd) or 0
    elseif runtime.domainRand then
        self.obsNoiseStd = 0.02
    else
        self.obsNoiseStd = 0.0
    end

    if opts.syncMode ~= nil then
        self:setSyncMode(opts.syncMode)
    end
    self:setMode(opts.mode or self.mode or "baseline", opts.policyPath)
    self:resetEpisode(runtime)

    -- Track exact per-unit hero damage for r_engagement_cap & episode telemetry.
    local mgr = resolveManager(runtime)
    if mgr and mgr.events then
        self.eventToken = mgr.events:on("hero_damaged", function(ev)
            local d = ev and ev.data
            if not d then return end
            local amt = tonumber(d.amount) or 0
            if amt <= 0 then return end
            self.ep.totalHeroDmg = self.ep.totalHeroDmg + amt
            local src = d.source
            if src and isValid(src) and src.winterFoe then
                local uid = unitId(src)
                self.pendingDamageByUnit[uid] = (self.pendingDamageByUnit[uid] or 0) + amt
            end
        end)
    end

    local bridge = self
    hordeAI.decide = function(aiSelf, unit, target, dist, world)
        return bridge:_interceptDecide(aiSelf, unit, target, dist, world)
    end
    self._attached = true
    return self
end

function Bridge:detach()
    if self.hordeAI and self.origDecide then
        self.hordeAI.decide = self.origDecide
    end
    local mgr = resolveManager(self.runtime)
    if mgr and mgr.events and self.eventToken then
        pcall(mgr.events.off, mgr.events, "hero_damaged", self.eventToken)
    end
    self.eventToken = nil
    self.origDecide = nil
    self.hordeAI = nil
    self._attached = false
end

-- Build 28-float local observation strictly from unit state + Observer.localPerception(world, unit, 1350).
function Bridge:buildUnitObs(unit, world, applyNoise)
    local runtime = self.runtime
    local hordeAI = self.hordeAI or resolveHordeAI(runtime)
    local now = (world and world.time) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
    local center = (runtime and runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }
    local lp = Observer.localPerception(world, unit, Bridge.VISION_RADIUS)
    local uPos = lp.origin
    local role = HordeAI.inferRole(unit)
    local rIdx = ROLE_INDEX[role] or 1

    local obs = {}
    for i = 1, Bridge.OBS_DIM do obs[i] = 0.0 end

    -- 0..4 (1..5): role_onehot
    obs[rIdx] = 1.0

    -- 5 (6): self_hp_pct
    local hp = (unit.GetHealth and unit:GetHealth()) or 1
    local maxHp = math.max(1, (unit.GetMaxHealth and unit:GetMaxHealth()) or 1)
    obs[6] = clamp(hp / maxHp, 0.0, 1.0)

    -- 6 (7): self_dist_center
    obs[7] = clamp(dist2D(uPos, center) / 1920.0, 0.0, 1.5)

    -- 7 (8): self_attack_range
    local atkRange = getUnitAttackRange(unit)
    obs[8] = clamp(atkRange / 800.0, 0.0, 1.0)

    -- 8 (9): token_available
    obs[9] = (hordeAI and hasRoleTokenCapacity(hordeAI, role, now)) and 1.0 or 0.0

    -- Count attackers on each visible hero strictly from local perception.
    local attackersByHero = {}
    local visHeroes = lp.visibleHeroes or {}
    local nearbyAllies900 = {}
    local minAllyDist = math.huge
    local woundedCount = 0
    local wSumX, wSumY = 0, 0

    for i = 1, #(lp.nearbyAllies or {}) do
        local ally = lp.nearbyAllies[i]
        local d = ally.distance or dist2D(uPos, ally.pos)
        if d <= Bridge.ALLY_QUERY_RADIUS then
            nearbyAllies900[#nearbyAllies900 + 1] = ally
            if d < minAllyDist then minAllyDist = d end
            local allyRole = ally.role or (ally.entity and HordeAI.inferRole(ally.entity)) or "melee"
            if (ally.hpPct or 100) < 78 or allyRole == "captain" then
                woundedCount = woundedCount + 1
                wSumX = wSumX + (ally.pos.x - uPos.x)
                wSumY = wSumY + (ally.pos.y - uPos.y)
            end
        end
        -- Tally which visible hero this ally is closest to / currently attacking.
        local aEnt = ally.entity
        local aTgt = (aEnt and isValid(aEnt) and ((aEnt.GetAttackTarget and aEnt:GetAttackTarget()) or aEnt.wcAiTarget)) or nil
        if aTgt then
            for j = 1, #visHeroes do
                if visHeroes[j].entity == aTgt then
                    local hk = visHeroes[j].playerId
                    attackersByHero[hk] = (attackersByHero[hk] or 0) + 1
                    break
                end
            end
        elseif #visHeroes > 0 then
            local bestHk, bestHd = nil, math.huge
            for j = 1, #visHeroes do
                local hd = dist2D(ally.pos, visHeroes[j].pos)
                if hd < bestHd then bestHd = hd; bestHk = visHeroes[j].playerId end
            end
            if bestHk ~= nil then
                attackersByHero[bestHk] = (attackersByHero[bestHk] or 0) + 1
            end
        end
    end

    -- Select primary_hero (nearest visible) and alt_hero (least-pressured other visible)
    local primary, alt = nil, nil
    local bestPrimDist = math.huge
    for i = 1, #visHeroes do
        local h = visHeroes[i]
        local d = h.distance or dist2D(uPos, h.pos)
        if d < bestPrimDist or (math.abs(d - bestPrimDist) < 1e-4 and (primary == nil or h.playerId < primary.playerId)) then
            bestPrimDist = d
            primary = h
        end
    end

    if #visHeroes > 1 and primary then
        local bestAtk, bestAltDist = math.huge, math.huge
        for i = 1, #visHeroes do
            local h = visHeroes[i]
            if h.entity ~= primary.entity then
                local ac = attackersByHero[h.playerId] or 0
                local d = h.distance or dist2D(uPos, h.pos)
                if ac < bestAtk or (ac == bestAtk and d < bestAltDist) then
                    bestAtk = ac
                    bestAltDist = d
                    alt = h
                end
            end
        end
    end

    -- 9..13 (10..14): primary_hero
    if primary then
        local dx = primary.pos.x - uPos.x
        local dy = primary.pos.y - uPos.y
        local d = primary.distance or dist2D(uPos, primary.pos)
        obs[10] = clamp(dx / Bridge.VISION_RADIUS, -1.0, 1.0)
        obs[11] = clamp(dy / Bridge.VISION_RADIUS, -1.0, 1.0)
        obs[12] = clamp(d / Bridge.VISION_RADIUS, 0.0, 1.0)
        obs[13] = clamp((primary.hpPct or 100) / 100.0, 0.0, 1.0)
        obs[14] = clamp((attackersByHero[primary.playerId] or 0) / 6.0, 0.0, 1.0)
    end

    -- 14..18 (15..19): alt_hero
    if alt then
        local dx = alt.pos.x - uPos.x
        local dy = alt.pos.y - uPos.y
        local d = alt.distance or dist2D(uPos, alt.pos)
        obs[15] = clamp(dx / Bridge.VISION_RADIUS, -1.0, 1.0)
        obs[16] = clamp(dy / Bridge.VISION_RADIUS, -1.0, 1.0)
        obs[17] = clamp(d / Bridge.VISION_RADIUS, 0.0, 1.0)
        obs[18] = clamp((alt.hpPct or 100) / 100.0, 0.0, 1.0)
        obs[19] = clamp((attackersByHero[alt.playerId] or 0) / 6.0, 0.0, 1.0)
    end

    -- 19 (20): nearby_allies_norm
    obs[20] = clamp(#nearbyAllies900 / 10.0, 0.0, 1.0)

    -- 20 (21): nearest_ally_dist
    local minAllyNorm = (#nearbyAllies900 > 0) and clamp(minAllyDist / 400.0, 0.0, 1.0) or 1.0
    obs[21] = minAllyNorm

    -- 21 (22): angular_crowding (±30° sector around bearing from primary hero)
    local angularCrowding = 0.0
    local minAngularSepDeg = 180.0
    if primary and #nearbyAllies900 > 0 then
        local selfAng = math.atan2(uPos.y - primary.pos.y, uPos.x - primary.pos.x)
        local sectorRad = math.rad(30)
        local crowded = 0
        for i = 1, #nearbyAllies900 do
            local ap = nearbyAllies900[i].pos
            local aAng = math.atan2(ap.y - primary.pos.y, ap.x - primary.pos.x)
            local diff = angleDiffAbs(selfAng, aAng)
            local deg = math.deg(diff)
            if deg < minAngularSepDeg then minAngularSepDeg = deg end
            if diff <= sectorRad then crowded = crowded + 1 end
        end
        angularCrowding = clamp(crowded / #nearbyAllies900, 0.0, 1.0)
    end
    obs[22] = angularCrowding

    -- 22 (23): wounded_allies_norm
    obs[23] = clamp(woundedCount / 6.0, 0.0, 1.0)

    -- 23..24 (24..25): wounded_centroid_rel
    local woundedCentroid = nil
    if woundedCount > 0 then
        local cx = wSumX / woundedCount
        local cy = wSumY / woundedCount
        obs[24] = clamp(cx / 900.0, -1.0, 1.0)
        obs[25] = clamp(cy / 900.0, -1.0, 1.0)
        woundedCentroid = { x = uPos.x + cx, y = uPos.y + cy, z = uPos.z }
    end

    -- 25..27 (26..28): hazard_proximity & hazard_escape_vec
    -- Cross-reference world.hazards only by id to skip own-team hazards (same rule as HordeAI).
    local rawHzById = {}
    for _, rh in ipairs((world and world.hazards) or {}) do
        if rh and rh.id then rawHzById[rh.id] = rh end
    end
    local worstHazProx = 0.0
    local escX, escY = 0.0, 0.0
    local nearestHazard = nil
    local sortedHazards = {}
    for i = 1, #(lp.nearbyHazards or {}) do
        sortedHazards[i] = lp.nearbyHazards[i]
    end
    table.sort(sortedHazards, function(a, b)
        return tostring(a.id or "") < tostring(b.id or "")
    end)
    for i = 1, #sortedHazards do
        local hz = sortedHazards[i]
        local rawHz = hz.id and rawHzById[hz.id] or nil
        if not isFriendlyHazardMeta(rawHz, unit) then
            local r = hz.radius or 0
            local d = dist2D(uPos, hz.pos)
            local inner = r + 60.0
            local outer = r + 260.0
            local prox = 0.0
            if d <= inner then
                prox = 1.0
            elseif d < outer then
                prox = (outer - d) / (outer - inner)
            end
            if prox > worstHazProx then
                worstHazProx = prox
                nearestHazard = hz
                local dx, dy = uPos.x - hz.pos.x, uPos.y - hz.pos.y
                local len = math.sqrt(dx * dx + dy * dy)
                if len < 1e-3 then
                    escX, escY = 1.0, 0.0
                else
                    escX, escY = dx / len, dy / len
                end
            end
        end
    end
    obs[26] = clamp(worstHazProx, 0.0, 1.0)
    obs[27] = clamp(escX, -1.0, 1.0)
    obs[28] = clamp(escY, -1.0, 1.0)

    -- Optional observation noise during domain randomization (preserves role onehot & token flag).
    if applyNoise and self.obsNoiseStd > 0 then
        local std = self.obsNoiseStd
        for i = 6, Bridge.OBS_DIM do
            if i ~= 9 then
                local lo = (i == 6 or i == 7 or i == 8 or i == 12 or i == 13 or i == 14
                    or i == 17 or i == 18 or i == 19 or i == 20 or i == 21 or i == 22
                    or i == 23 or i == 26) and 0.0 or -1.0
                local hi = (i == 7) and 1.5 or 1.0
                obs[i] = clamp(obs[i] + deterministicNormal() * std, lo, hi)
            end
        end
    end

    local meta = {
        role = role,
        origin = uPos,
        primary = primary,
        alt = alt,
        visibleHeroes = visHeroes,
        attackersByHero = attackersByHero,
        nearbyAlliesCount = #nearbyAllies900,
        minAllyDist = (#nearbyAllies900 > 0) and minAllyDist or 9999,
        angularCrowding = angularCrowding,
        minAngularSepDeg = minAngularSepDeg,
        woundedCount = woundedCount,
        woundedCentroid = woundedCentroid,
        hazardProx = worstHazProx,
        nearestHazard = nearestHazard,
        escVec = { x = escX, y = escY },
        atkRange = atkRange,
        now = now,
    }
    return obs, meta
end

function Bridge:buildGlobalObs(runtime, world)
    runtime = runtime or self.runtime
    world = world or (runtime and runtime.getWorldSnapshot and runtime:getWorldSnapshot(false)) or {}
    local aliveHeroes = 0
    local hpSum, hpMaxSum = 0, 0
    local heroPositions = {}
    local crisisFlag = 0.0
    for _, h in ipairs(world.heroes or {}) do
        if h.alive then
            aliveHeroes = aliveHeroes + 1
            hpSum = hpSum + (h.hp or 0)
            hpMaxSum = hpMaxSum + math.max(1, h.maxHp or 1)
            if (h.hpPct or 100) < 25 then crisisFlag = 1.0 end
            if h.pos then heroPositions[#heroPositions + 1] = h.pos end
        end
    end
    local aliveEnemies = 0
    for _, e in ipairs(world.enemies or {}) do
        if e.alive then aliveEnemies = aliveEnemies + 1 end
    end
    local tel = world.telemetry or {}
    if tel.crisisHeroId ~= nil then crisisFlag = 1.0 end

    local pairDistSum, pairCount = 0, 0
    for i = 1, #heroPositions do
        for j = i + 1, #heroPositions do
            pairDistSum = pairDistSum + dist2D(heroPositions[i], heroPositions[j])
            pairCount = pairCount + 1
        end
    end
    local meanSpread = (pairCount > 0) and (pairDistSum / pairCount) or 0
    local started = (runtime and runtime.encounterStartedAt) or 10.0
    local elapsed = math.max(0, (world.time or started) - started)

    local g = json.array({
        clamp(aliveHeroes / 4.0, 0.0, 1.0),
        (hpMaxSum > 0) and clamp(hpSum / hpMaxSum, 0.0, 1.0) or 0.0,
        clamp(aliveEnemies / 16.0, 0.0, 1.0),
        clamp(tonumber(tel.intensity) or 0.0, 0.0, 1.0),
        clamp(tonumber(tel.teamReserve) or 0.0, 0.0, 1.0),
        crisisFlag,
        clamp(elapsed / 90.0, 0.0, 1.0),
        clamp(meanSpread / 1920.0, 0.0, 1.0),
    })
    return g
end

function Bridge:_executeAction(aiSelf, unit, actionId, meta, fallbackTarget, world)
    local runtime = self.runtime
    local role = meta.role
    local band = ROLE_BAND[role] or ROLE_BAND.melee
    local uPos = meta.origin
    local prim = meta.primary
    local targetEnt = (prim and prim.entity) or fallbackTarget
    if not isAlive(targetEnt) then return nil, nil end
    local tPos = getPos(targetEnt)
    local label = Bridge.ACTION_SHORT[actionId] or "ENGAGE"

    if actionId == 0 then
        -- ENGAGE_PRIMARY_DIRECT: acquire perimeter slot for melee/captain, attack primary directly
        if role == "melee" or role == "captain" then
            local slot = aiSelf:acquireSlot(unit, targetEnt, world, meta.now)
            if slot and dist2D(uPos, slot.pos) > (aiSelf.cfg.slotMoveTolerance or 78) then
                return { action = "move", pos = toVec(pickSafeCourtPos(runtime, uPos, slot.pos.x, slot.pos.y, uPos.z)) }, targetEnt, label
            end
        end
        return { action = "attack", target = targetEnt }, targetEnt, label

    elseif actionId == 1 or actionId == 2 then
        -- FLANK_LEFT_PRIMARY (+55°) / FLANK_RIGHT_PRIMARY (-55°):
        -- Spread around target into an uncrowded angular sector, then commit attack once positioned!
        local sign = (actionId == 1) and 1 or -1
        local curDist = dist2D(uPos, tPos)
        local strikeRange = (role == "melee" or role == "captain") and 195 or math.min(band.max, meta.atkRange + 25)
        if (meta.angularCrowding or 0) < 0.28 and (meta.minAllyDist or 9999) >= 90 and curDist <= strikeRange and curDist >= band.min * 0.85 then
            return { action = "attack", target = targetEnt }, targetEnt, label
        end
        local dx, dy = uPos.x - tPos.x, uPos.y - tPos.y
        local baseAng = math.atan2(dy, dx)
        local targetAng = baseAng + sign * math.rad(55)
        local r = (role == "melee" or role == "captain") and 130 or math.min(band.ideal, math.max(band.min + 30, meta.atkRange * 0.90))
        local fx = tPos.x + math.cos(targetAng) * r
        local fy = tPos.y + math.sin(targetAng) * r
        local pt = pickSafeCourtPos(runtime, uPos, fx, fy, uPos.z)
        return { action = "move", pos = toVec(pt) }, targetEnt, label

    elseif actionId == 3 then
        -- SWITCH_ALT_HERO: redistribute pressure onto least-pressured alternate visible hero
        local chosen = (meta.alt and isAlive(meta.alt.entity)) and meta.alt.entity or targetEnt
        local cPos = getPos(chosen)
        local d = dist2D(uPos, cPos)
        if (role == "melee" or role == "captain") and d <= (aiSelf.cfg.nearZoneRadius or 480) then
            local slot = aiSelf:acquireSlot(unit, chosen, world, meta.now)
            if slot and dist2D(uPos, slot.pos) > (aiSelf.cfg.slotMoveTolerance or 78) then
                return { action = "move", pos = toVec(pickSafeCourtPos(runtime, uPos, slot.pos.x, slot.pos.y, uPos.z)) }, chosen, label
            end
        elseif (role == "ranged" or role == "caster") and d < band.min then
            local dx, dy = uPos.x - cPos.x, uPos.y - cPos.y
            local len = math.max(1, math.sqrt(dx * dx + dy * dy))
            local pt = pickSafeCourtPos(runtime, uPos, uPos.x + (dx / len) * 180, uPos.y + (dy / len) * 180, uPos.z)
            return { action = "retreat", pos = toVec(pt) }, chosen, label
        end
        return { action = "attack", target = chosen }, chosen, label

    elseif actionId == 4 then
        -- STANDOFF_KITE_SMART: position at optimal standoff away from weighted centroid of ALL visible heroes
        local wSum, cx, cy = 0, 0, 0
        for i = 1, #meta.visibleHeroes do
            local h = meta.visibleHeroes[i]
            local w = 1.0 / math.max(120.0, h.distance or dist2D(uPos, h.pos))
            cx = cx + h.pos.x * w
            cy = cy + h.pos.y * w
            wSum = wSum + w
        end
        if wSum <= 0 then return { action = "hold" }, targetEnt, label end
        cx, cy = cx / wSum, cy / wSum
        local dx, dy = uPos.x - cx, uPos.y - cy
        local len = math.sqrt(dx * dx + dy * dy)
        if len < 1e-3 then dx, dy, len = 1, 0, 1 end
        local ux, uy = dx / len, dy / len
        local curDist = dist2D(uPos, { x = cx, y = cy })
        local goalR = band.ideal
        if role == "melee" or role == "captain" then
            -- Melee using smart kite steps back out of clump (not a free attack shortcut)
            local pt = pickSafeCourtPos(runtime, uPos, uPos.x + ux * 200, uPos.y + uy * 200, uPos.z)
            return { action = "retreat", pos = toVec(pt) }, targetEnt, label
        end
        if curDist >= band.min and curDist <= band.max then
            -- Ranged/caster/support already at safe multi-hero standoff -> fire from safe band!
            return { action = "attack", target = targetEnt }, targetEnt, label
        elseif curDist > band.max + 30 then
            -- Slightly too far -> step in toward optimal standoff band
            local pt = pickSafeCourtPos(runtime, uPos, uPos.x - ux * 160, uPos.y - uy * 160, uPos.z)
            return { action = "move", pos = toVec(pt) }, targetEnt, label
        end
        local step = math.max(140, math.min(280, (goalR - curDist) + 110))
        local pt = pickSafeCourtPos(runtime, uPos, uPos.x + ux * step, uPos.y + uy * step, uPos.z)
        return { action = "retreat", pos = toVec(pt) }, targetEnt, label

    elseif actionId == 5 then
        -- ORBIT_PRESSURE: tangential strafe at optimal role range
        local uidNum = (unit.entindex and unit:entindex()) or 0
        local sign = (uidNum % 2 == 0) and 1 or -1
        local dx, dy = uPos.x - tPos.x, uPos.y - tPos.y
        local len = math.max(1, math.sqrt(dx * dx + dy * dy))
        local rx, ry = dx / len, dy / len
        local tx, ty = -ry * sign, rx * sign
        local desiredR = math.min(band.ideal, meta.atkRange > 250 and meta.atkRange * 0.9 or band.ideal)
        local radial = clamp((desiredR - len) / 220.0, -0.5, 0.5)
        local gx = uPos.x + (tx + rx * radial) * 185
        local gy = uPos.y + (ty + ry * radial) * 185
        local pt = pickSafeCourtPos(runtime, uPos, gx, gy, uPos.z)
        return { action = "move", pos = toVec(pt) }, targetEnt, label

    elseif actionId == 6 then
        -- SUPPORT_CLUSTER: move to 140u safe buffer near centroid of wounded/captain allies (keeping away from hero melee)
        if meta.woundedCentroid then
            local wc = meta.woundedCentroid
            local d = dist2D(uPos, wc)
            local heroDist = dist2D(uPos, tPos)
            if role == "support" and heroDist < 260 then
                -- Stay on the far side of wounded cluster away from nearest hero
                local hx, hy = wc.x - tPos.x, wc.y - tPos.y
                local hlen = math.max(1, math.sqrt(hx * hx + hy * hy))
                local pt = pickSafeCourtPos(runtime, uPos, wc.x + (hx / hlen) * 165, wc.y + (hy / hlen) * 165, uPos.z)
                return { action = "move", pos = toVec(pt) }, targetEnt, label
            end
            if d > 170 then
                local dx, dy = uPos.x - wc.x, uPos.y - wc.y
                local len = math.max(1, math.sqrt(dx * dx + dy * dy))
                local pt = pickSafeCourtPos(runtime, uPos, wc.x + (dx / len) * 140, wc.y + (dy / len) * 140, uPos.z)
                return { action = "move", pos = toVec(pt) }, targetEnt, label
            end
            if role == "support" then
                return { action = "hold" }, targetEnt, label
            end
            return { action = "attack", target = targetEnt }, targetEnt, label
        end
        return { action = "hold" }, targetEnt, label

    elseif actionId == 7 then
        -- EVADE_HAZARD_SAFE: strictly defensive hazard/danger evasion (NOT a free melee-attack shortcut!)
        if meta.nearestHazard and meta.hazardProx > 0.05 then
            local hz = meta.nearestHazard
            local escDist = (hz.radius or 160) + 140
            local pt = pickSafeCourtPos(runtime, uPos, hz.pos.x + meta.escVec.x * escDist, hz.pos.y + meta.escVec.y * escDist, uPos.z)
            return { action = "retreat", pos = toVec(pt) }, targetEnt, label
        end
        -- No active hazard: defensive step away from nearest hero
        local dx, dy = uPos.x - tPos.x, uPos.y - tPos.y
        local len = math.max(1, math.sqrt(dx * dx + dy * dy))
        local pt = pickSafeCourtPos(runtime, uPos, uPos.x + (dx / len) * 180, uPos.y + (dy / len) * 180, uPos.z)
        return { action = "retreat", pos = toVec(pt) }, targetEnt, label

    elseif actionId == 8 then
        -- COORDINATED_HOLD_STRIKE: request role/ability attack token; commit if granted, else hold disciplined spacing
        local granted = aiSelf:requestRoleToken(unit, role, meta.now)
        if granted then
            if role == "captain" then
                return nil, targetEnt, label
            end
            if role == "melee" then
                local slot = aiSelf:acquireSlot(unit, targetEnt, world, meta.now)
                if slot and dist2D(uPos, slot.pos) > (aiSelf.cfg.slotMoveTolerance or 78) then
                    return { action = "move", pos = toVec(pickSafeCourtPos(runtime, uPos, slot.pos.x, slot.pos.y, uPos.z)) }, targetEnt, label
                end
            end
            return { action = "attack", target = targetEnt }, targetEnt, label
        end
        local d = dist2D(uPos, tPos)
        if d < band.min then
            local dx, dy = uPos.x - tPos.x, uPos.y - tPos.y
            local len = math.max(1, math.sqrt(dx * dx + dy * dy))
            local pt = pickSafeCourtPos(runtime, uPos, uPos.x + (dx / len) * 140, uPos.y + (dy / len) * 140, uPos.z)
            return { action = "move", pos = toVec(pt) }, targetEnt, label
        elseif d <= band.max then
            return { action = "hold" }, targetEnt, label
        end
        return { action = "move", pos = toVec(pickSafeCourtPos(runtime, uPos, tPos.x, tPos.y, uPos.z)) }, targetEnt, label
    end

    return { action = "attack", target = targetEnt }, targetEnt, "ENGAGE"
end

function Bridge:_interceptDecide(aiSelf, unit, target, dist, world)
    if not isAlive(unit) or unit.boss then
        return self.origDecide(aiSelf, unit, target, dist, world)
    end

    local uid = unitId(unit)
    local role = HordeAI.inferRole(unit)
    local obs, meta = self:buildUnitObs(unit, world, self.mode == "external" or self.mode == "lua_policy")

    -- Clean guardrails: busy/stunned/rooted or no visible heroes -> delegate to native HordeAI.
    if unit.wcBusy or (unit.IsStunned and unit:IsStunned()) or (unit.IsRooted and unit:IsRooted()) or #meta.visibleHeroes == 0 then
        local cmd = self.origDecide(aiSelf, unit, target, dist, world)
        local baseLbl = "BASE_" .. role:sub(1, 5):upper()
        unit.wcAiActionLabel = (unit.wcBusy and "BUSY") or ((#meta.visibleHeroes == 0) and "ADVANCE") or baseLbl
        unit.wcAiTarget = target
        return cmd
    end

    local actionId = nil
    if self.mode == "external" then
        actionId = self.externalActions[uid]
        if actionId == nil then
            -- Fallback cleanly to baseline HordeAI for units spawned mid-step.
            self.ep.baselineFallbackCount = self.ep.baselineFallbackCount + 1
            local cmd = self.origDecide(aiSelf, unit, target, dist, world)
            unit.wcAiActionLabel = "BASE_" .. role:sub(1, 4):upper()
            unit.wcAiTarget = target
            self:_recordDecisionAction(unit, uid, nil, meta)
            return cmd
        end
    elseif self.mode == "lua_policy" then
        if self.syncMode == "step_sync" then
            actionId = self.syncedLuaActions[uid]
        elseif self.policyLoaded and self.policy then
            local ok, a = pcall(self.policy.act, obs)
            if ok and type(a) == "number" then
                actionId = math.floor(clamp(a, 0, Bridge.ACT_DIM - 1))
            end
        end
        if actionId == nil then
            self.ep.baselineFallbackCount = self.ep.baselineFallbackCount + 1
            local cmd = self.origDecide(aiSelf, unit, target, dist, world)
            unit.wcAiActionLabel = "BASE_" .. role:sub(1, 4):upper()
            unit.wcAiTarget = target
            self:_recordDecisionAction(unit, uid, nil, meta)
            return cmd
        end
    else
        -- "baseline" mode: execute real native HordeAI unchanged, record label for viewer/metrics.
        local cmd = self.origDecide(aiSelf, unit, target, dist, world)
        local diag = aiSelf.getUnitDiagnostics and aiSelf:getUnitDiagnostics(unit) or nil
        local lbl = "BASE_" .. role:sub(1, 4):upper()
        if diag and diag.reason then
            if diag.reason:find("kite", 1, true) then lbl = "BASE_KITE"
            elseif diag.reason:find("hazard", 1, true) then lbl = "BASE_EVADE"
            elseif diag.reason:find("support_escort", 1, true) then lbl = "BASE_ESC"
            elseif diag.reason:find("orbit", 1, true) then lbl = "BASE_ORBIT"
            end
        end
        unit.wcAiActionLabel = lbl
        unit.wcAiTarget = (cmd and cmd.target) or target
        self:_recordDecisionAction(unit, uid, nil, meta)
        return cmd
    end

    local cmd, chosenTarget, label = self:_executeAction(aiSelf, unit, actionId, meta, target, world)
    unit.wcAiActionLabel = label
    unit.wcAiTarget = chosenTarget or target
    self.actionCounts[tostring(actionId)] = (self.actionCounts[tostring(actionId)] or 0) + 1
    self:_recordDecisionAction(unit, uid, actionId, meta)
    return cmd
end

function Bridge:_recordDecisionAction(unit, uid, actionId, meta)
    local prev = self.prevUnitState[uid]
    if not prev then
        prev = {
            lastX = meta.origin.x,
            lastY = meta.origin.y,
            lastDist = meta.primary and meta.primary.distance or 9999,
            lastHazProx = meta.hazardProx or 0,
            lastAction = nil,
            prevAction = nil,
            lastObs = nil,
            role = meta.role,
        }
        self.prevUnitState[uid] = prev
    end
    prev.chosenAction = actionId
    prev.chosenTarget = unit.wcAiTarget
end

function Bridge:_computeUnitReward(u, uid, meta, prev)
    local role = meta.role
    local prim = meta.primary
    local tgtEnt = (u and u.wcAiTarget and isAlive(u.wcAiTarget)) and u.wcAiTarget or (prim and prim.entity)
    local d = prim and (prim.distance or dist2D(meta.origin, prim.pos)) or 9999
    if tgtEnt and isAlive(tgtEnt) then
        d = dist2D(meta.origin, getPos(tgtEnt))
    end
    local prevDist = (prev and prev.lastDist) or d
    local disp = prev and dist2D(meta.origin, { x = prev.lastX, y = prev.lastY }) or 0

    -- 1. r_encircle (+0.30 max / -0.25 clumping penalty)
    -- Only award positive encirclement credit when unit is actually in combat range for its role
    -- (prevents survival-horizon reward hacking by fleeing away from combat).
    local engageRadius = (role == "melee" or role == "captain") and 480.0 or 760.0
    local rEncircle = 0.0
    if prim and d <= engageRadius then
        local scale = (d <= 480.0) and 0.30 or 0.22
        rEncircle = scale * (1.0 - (meta.angularCrowding or 0.0))
    end
    local clumped = (meta.minAllyDist or 9999) < 85.0
    if clumped then
        rEncircle = rEncircle - 0.25
    end
    rEncircle = clamp(rEncircle, -0.25, 0.30)

    -- 2. r_role (+0.35..0.40 / -0.30)
    local rRole = 0.0
    local roleHit = false
    if role == "melee" or role == "captain" then
        if d <= 210 or (prevDist - d > 8.0) then
            rRole = 0.30
            roleHit = true
        elseif d > 240 and (d - prevDist > 10.0) then
            rRole = -0.25
        elseif d > 360 then
            rRole = -0.12
        end
    elseif role == "ranged" then
        if d >= 340 and d <= 680 then
            rRole = 0.35
            roleHit = true
        elseif d < 240 then
            rRole = -0.30
        elseif d > 740 and (d - prevDist > 8.0) then
            rRole = -0.15
        elseif d > 680 and (prevDist - d > 8.0) then
            rRole = 0.08
        end
    elseif role == "caster" then
        if d >= 440 and d <= 760 then
            rRole = 0.35
            roleHit = true
        elseif d < 240 then
            rRole = -0.30
        elseif d > 820 and (d - prevDist > 8.0) then
            rRole = -0.15
        elseif d > 760 and (prevDist - d > 8.0) then
            rRole = 0.08
        end
    elseif role == "support" then
        local auraCnt = 0
        local distToWounded = nil
        if meta.woundedCount and meta.woundedCount > 0 and meta.woundedCentroid then
            distToWounded = dist2D(meta.origin, meta.woundedCentroid)
            if distToWounded <= 300 then
                auraCnt = math.min(2, meta.woundedCount)
            end
        end
        if d < 220 then
            rRole = -0.25
        elseif d >= 260 then
            rRole = clamp((auraCnt / 2.0) * 0.40, 0.0, 0.40)
            if auraCnt > 0 or (d <= 620 and (not distToWounded or distToWounded <= 360)) then
                roleHit = true
            elseif distToWounded and distToWounded > 460 then
                rRole = -0.12
            end
        end
    end

    -- 3. r_pressure_balance (+0.20 / -0.35)
    -- Balanced-pressure credit requires being within engagement range (not fleeing at edge of map).
    local rPressure = 0.0
    local pressureOk = true
    local pressureEval = false
    if #meta.visibleHeroes >= 2 and tgtEnt then
        pressureEval = true
        local tgtPid, tgtHpPct = nil, 100
        for i = 1, #meta.visibleHeroes do
            if meta.visibleHeroes[i].entity == tgtEnt then
                tgtPid = meta.visibleHeroes[i].playerId
                tgtHpPct = meta.visibleHeroes[i].hpPct or 100
                break
            end
        end
        if tgtPid ~= nil then
            local atkCount = meta.attackersByHero[tgtPid] or 0
            local hasUnderloaded, hasHealthy = false, false
            for i = 1, #meta.visibleHeroes do
                local h = meta.visibleHeroes[i]
                if h.playerId ~= tgtPid then
                    if (meta.attackersByHero[h.playerId] or 0) <= 2 then hasUnderloaded = true end
                    if (h.hpPct or 100) > 50 then hasHealthy = true end
                end
            end
            if atkCount <= 4 and d <= engageRadius then
                rPressure = rPressure + 0.20
            elseif atkCount >= 6 and hasUnderloaded then
                rPressure = rPressure - 0.25
                pressureOk = false
            end
            if tgtHpPct < 25 and hasHealthy then
                rPressure = rPressure - 0.20
                pressureOk = false
            end
        end
    end
    rPressure = clamp(rPressure, -0.35, 0.25)

    -- 4. r_survival_flow (+0.30 / -0.45): strong hazard avoidance signal so HordeAI learns real AoE evasion
    local rSurv = 0.0
    local hazExposed = (meta.hazardProx or 0) >= 0.85
    if hazExposed then
        rSurv = rSurv - 0.45
    elseif prev and (prev.lastHazProx or 0) >= 0.85 and (meta.hazardProx or 0) < 0.5 then
        rSurv = rSurv + 0.30
    end
    local attacking = (u and u._atkState == "windup") or (prim ~= nil and d <= (meta.atkRange or 150) + 60)
    local disabled = (u and (u.wcBusy or (u.IsStunned and u:IsStunned()) or (u.IsRooted and u:IsRooted())))
    local stalled = (not attacking) and (not disabled) and (disp < 6.0)
    if stalled then
        rSurv = rSurv - 0.08
    end
    local curAct = prev and prev.chosenAction or nil
    if curAct ~= nil and prev and prev.lastAction ~= nil and prev.prevAction ~= nil then
        if curAct ~= prev.lastAction and curAct == prev.prevAction then
            rSurv = rSurv - 0.05
        end
    end
    rSurv = clamp(rSurv, -0.45, 0.30)

    -- 5. r_engagement_cap (+0.20 max)
    local dmgDelta = self.pendingDamageByUnit[uid] or 0
    self.pendingDamageByUnit[uid] = nil
    local activeStrikeBonus = (attacking and not disabled) and 0.06 or 0.0
    local rEngage = clamp(math.min(dmgDelta / 45.0, 1.0) * 0.20 + activeStrikeBonus, 0.0, 0.20)

    local total = rEncircle + rRole + rPressure + rSurv + rEngage

    -- Update episode behavioral aggregates
    local ep = self.ep
    ep.decisions = ep.decisions + 1
    ep.rewardSum = ep.rewardSum + total
    ep.rEncircleSum = ep.rEncircleSum + rEncircle
    ep.rRoleSum = ep.rRoleSum + rRole
    ep.rPressureSum = ep.rPressureSum + rPressure
    ep.rSurvivalSum = ep.rSurvivalSum + rSurv
    ep.rEngageSum = ep.rEngageSum + rEngage
    if prim then
        ep.angularSpreadSum = ep.angularSpreadSum + (1.0 - (meta.angularCrowding or 0.0))
        ep.angularSpreadCount = ep.angularSpreadCount + 1
    end
    if clumped then ep.clumpCount = ep.clumpCount + 1 end
    if roleHit then ep.roleHitCount = ep.roleHitCount + 1 end
    if pressureEval then
        ep.pressureEvalCount = ep.pressureEvalCount + 1
        if pressureOk then ep.pressureOkCount = ep.pressureOkCount + 1 end
    end
    if hazExposed then ep.hazardExpCount = ep.hazardExpCount + 1 end
    if stalled then ep.stallCount = ep.stallCount + 1 end

    return total, {
        r_encircle = rEncircle,
        r_role = rRole,
        r_pressure_balance = rPressure,
        r_survival_flow = rSurv,
        r_engagement_cap = rEngage,
        dmg_dealt = dmgDelta,
        clumped = clumped and 1 or 0,
        role_hit = roleHit and 1 or 0,
        hazard_exposed = hazExposed and 1 or 0,
        stalled = stalled and 1 or 0,
        action_id = curAct,
    }, d
end

-- Collects observations, step rewards (including units that died this step), and behavioral aggregates.
function Bridge:stepRewardAndCollect(runtime, opts)
    opts = opts or {}
    runtime = runtime or self.runtime
    local includeRewards = opts.includeRewards ~= false
    local applyNoise = (self.mode == "external" or self.mode == "lua_policy") and (self.obsNoiseStd > 0)
    local world = runtime:getWorldSnapshot(true)
    local globalObs = self:buildGlobalObs(runtime, world)

    -- Track hero displacement across decision steps.
    for pid, h in pairs(runtime.team or {}) do
        if isAlive(h) then
            local p = getPos(h)
            local prevP = self.heroPrevPos[pid]
            if prevP then
                self.ep.heroDisplacement = self.ep.heroDisplacement + dist2D(p, prevP)
            end
            self.heroPrevPos[pid] = { x = p.x, y = p.y }
        end
    end

    local agents = json.object({})
    local aliveMap = {}
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if isValid(u) and not u.boss and isAlive(u) then
            local uid = unitId(u)
            aliveMap[uid] = true
            local obs, meta = self:buildUnitObs(u, world, applyNoise)
            local prev = self.prevUnitState[uid]
            local rew, comp = 0.0, {}
            local curDist = meta.primary and meta.primary.distance or 9999
            if includeRewards then
                rew, comp, curDist = self:_computeUnitReward(u, uid, meta, prev)
            end
            if not prev then
                prev = {}
                self.prevUnitState[uid] = prev
            end
            prev.lastX = meta.origin.x
            prev.lastY = meta.origin.y
            prev.lastDist = curDist
            prev.lastHazProx = meta.hazardProx or 0
            if prev.chosenAction ~= nil then
                prev.prevAction = prev.lastAction
                prev.lastAction = prev.chosenAction
                prev.chosenAction = nil
            end
            prev.lastObs = obs
            prev.lastObsTime = world and world.time or nil
            prev.role = meta.role
            self.seenUnits[uid] = true

            agents[uid] = {
                obs = json.array(obs),
                role = meta.role,
                reward = rew,
                alive = true,
                metrics = json.object(comp),
            }
        end
    end

    -- Include units that died during this step so PettingZoo terminates them cleanly with final reward.
    if opts.includeDeadThisStep ~= false then
        local deadIds = {}
        for uid in pairs(self.seenUnits) do
            if not aliveMap[uid] then deadIds[#deadIds + 1] = uid end
        end
        table.sort(deadIds)
        for i = 1, #deadIds do
            local uid = deadIds[i]
            local prev = self.prevUnitState[uid]
            local dmgDelta = self.pendingDamageByUnit[uid] or 0
            self.pendingDamageByUnit[uid] = nil
            local finalRew = math.min(dmgDelta / 45.0, 1.0) * 0.20
            local lastObs = (prev and prev.lastObs) or nil
            if not lastObs then
                lastObs = {}
                for k = 1, Bridge.OBS_DIM do lastObs[k] = 0.0 end
            end
            agents[uid] = {
                obs = json.array(lastObs),
                role = (prev and prev.role) or "melee",
                reward = finalRew,
                alive = false,
                metrics = json.object({ dmg_dealt = dmgDelta, dead = 1 }),
            }
            self.seenUnits[uid] = nil
            self.prevUnitState[uid] = nil
        end
    end

    return {
        global_obs = globalObs,
        agents = agents,
        metrics = self:getEpisodeMetrics(),
    }
end

function Bridge:getEpisodeMetrics()
    local ep = self.ep
    local n = math.max(1, ep.decisions)
    local hasDecisions = ep.decisions > 0
    local ac = json.object({})
    for a = 0, Bridge.ACT_DIM - 1 do
        local k = tostring(a)
        ac[k] = self.actionCounts[k] or 0
    end
    return {
        decisions = ep.decisions,
        mean_angular_spread = (ep.angularSpreadCount > 0) and (ep.angularSpreadSum / ep.angularSpreadCount) or 0.0,
        clumping_rate = hasDecisions and (ep.clumpCount / n) or 0.0,
        role_fidelity = hasDecisions and (ep.roleHitCount / n) or 0.0,
        pressure_balance = (ep.pressureEvalCount > 0) and (ep.pressureOkCount / ep.pressureEvalCount) or 1.0,
        hazard_exposure_rate = hasDecisions and (ep.hazardExpCount / n) or 0.0,
        stall_rate = hasDecisions and (ep.stallCount / n) or 0.0,
        action_counts = ac,
        total_hero_dmg = ep.totalHeroDmg,
        hero_displacement = ep.heroDisplacement,
        total_reward = ep.rewardSum,
        mean_reward = hasDecisions and (ep.rewardSum / n) or 0.0,
        r_encircle_mean = hasDecisions and (ep.rEncircleSum / n) or 0.0,
        r_role_mean = hasDecisions and (ep.rRoleSum / n) or 0.0,
        r_pressure_balance_mean = hasDecisions and (ep.rPressureSum / n) or 0.0,
        r_survival_flow_mean = hasDecisions and (ep.rSurvivalSum / n) or 0.0,
        r_engagement_cap_mean = hasDecisions and (ep.rEngageSum / n) or 0.0,
        policy_mode = self.mode,
        policy_loaded = self.policyLoaded,
        policy_load_count = self.policyLoadCount or 0,
        baseline_fallbacks = ep.baselineFallbackCount,
    }
end

return Bridge
