-- GreevilAI Evacuation Pack Coordination Policy Bridge (Winter Coop Simulation Lab)
-- Implements Track 6A-3 from simulation/docs/STAGE6_CONTRACT.md WITHOUT modifying winter/.
-- Non-invasively wraps evac.state.ai:planTick(greevils, heroes, safeRoomPos, now) and chains
-- Evac.hooks so real winter/evacuation.lua physics, drag, 1-hit detach, and Old Year run untouched.
--
-- Hard rule invariants strictly enforced on EVERY command:
--   maxLatchedPerHero = 4
--   jumpTriggerDist   = 600
--   jumpFixedDist     = 800
--   perHeroJumpStagger = 0.65
--   isNavFree(dest)   (fail-closed on GridNav errors/blocked/NaN)
--   Zero future-input cheating (uses ONLY observed hero positions & GreevilAI:updateHeroVelocities)

local ArenaCfg = require("winter.arena_cfg")
local GreevilAI = require("winter.ai.greevil_ai")
local json = require("json")

local Bridge = {}
Bridge.__index = Bridge

Bridge.OBS_DIM = 20
Bridge.GLOBAL_DIM = 8
Bridge.ACT_DIM = 5

Bridge.ACTION_NAMES = {
    [0] = "PURSUE_NEAREST",
    [1] = "INTERCEPT_SAFE_ROOM",
    [2] = "FLANK_LEFT",
    [3] = "FLANK_RIGHT",
    [4] = "HARASS_RESCUER",
}

local ROLE_BY_ACTION = {
    [0] = "pursuer",
    [1] = "interceptor",
    [2] = "flanker",
    [3] = "flanker",
    [4] = "rescuer_harasser",
}

local ACTION_BY_ROLE = {
    pursuer = 0,
    interceptor = 1,
    flanker = 2,
    rescuer_harasser = 4,
}

-- Frozen hard rules matching winter/ai/greevil_ai.lua DEFAULTS
Bridge.HARD_RULES = {
    maxLatchedPerHero = 4,
    jumpTriggerDist = 600,
    jumpFixedDist = 800,
    jumpWindup = 0.25,
    perHeroJumpStagger = 0.65,
    flankOffsetDist = 340,
}

local REWARD_WEIGHTS = {
    latch = 0.35,
    intercept = 0.25,
    spread = 0.20,
    rescuer = 0.20,
}

local function isFiniteNum(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function finiteOr(v, fallback)
    if isFiniteNum(v) then return v end
    return fallback
end

local function clamp(v, lo, hi)
    if not isFiniteNum(v) then return lo end
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function isValidPos(p)
    return p ~= nil and isFiniteNum(p.x) and isFiniteNum(p.y)
end

local function isValidEntity(ent)
    if ent == nil then return true end
    if (type(ent) == "userdata" or type(ent) == "table") and ent.IsNull then
        local ok, isNull = pcall(ent.IsNull, ent)
        return ok and not isNull
    end
    return true
end

local function isAliveHandle(ent)
    if ent == nil then return true end
    if not isValidEntity(ent) then return false end
    if ent.IsAlive then
        local ok, alive = pcall(ent.IsAlive, ent)
        return ok and alive == true
    end
    return true
end

local function toVec(x, y, z)
    if Vector then return Vector(x, y, z or 0) end
    return { x = x, y = y, z = z or 0 }
end

local function dist2D(a, b)
    if not isValidPos(a) or not isValidPos(b) then return math.huge end
    local dx = a.x - b.x
    local dy = a.y - b.y
    local d = math.sqrt(dx * dx + dy * dy)
    return isFiniteNum(d) and d or math.huge
end

local function normalize2D(dx, dy)
    if not isFiniteNum(dx) or not isFiniteNum(dy) then return 1.0, 0.0, 0.0 end
    local len = math.sqrt(dx * dx + dy * dy)
    if not isFiniteNum(len) or len < 0.001 then return 1.0, 0.0, 0.0 end
    return dx / len, dy / len, len
end

local function angleDiffAbs(a, b)
    local d = (a - b) % (math.pi * 2)
    if d > math.pi then d = d - math.pi * 2 end
    return math.abs(d)
end

local function heroKey(h)
    if not h then return nil end
    if h.entindex then return h:entindex() end
    return h.id or tostring(h)
end

local function clampGround(p, u)
    if not isValidPos(p) then return nil end
    if GetGroundPosition then
        local ok, gp = pcall(GetGroundPosition, toVec(p.x, p.y, finiteOr(p.z, 0)), u)
        if ok and isValidPos(gp) then return gp end
    end
    return { x = p.x, y = p.y, z = finiteOr(p.z, 0) }
end

-- Exact fail-closed nav check matching winter/ai/greevil_ai.lua:78
local function isNavFree(p)
    if not isValidPos(p) then return false end
    if not GridNav then return true end
    local v = toVec(p.x, p.y, finiteOr(p.z, 0))
    if GridNav.IsTraversable then
        local ok, trav = pcall(GridNav.IsTraversable, GridNav, v)
        if not ok or not trav then return false end
    end
    if GridNav.IsBlocked then
        local ok, blk = pcall(GridNav.IsBlocked, GridNav, v)
        if not ok or blk then return false end
    end
    return true
end

local function resolveArenaCenter(ai)
    if ai and isValidPos(ai.arenaCenter) then return ai.arenaCenter end
    local gEvac = GameRules and GameRules.WinterEvacuation
    local stCenter = gEvac and gEvac.state and gEvac.state.center
    if isValidPos(stCenter) then return stCenter end
    return { x = 0, y = 0, z = 0 }
end

-- Exact arena/outer-ring clamp matching winter/ai/greevil_ai.lua:116
local function clampToArena(ai, p, refPos)
    if not isValidPos(p) then return nil end
    local c = resolveArenaCenter(ai)
    local prof = ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
    local courtLim = (ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or 1720
    local z = finiteOr(p.z, 0)
    if refPos == nil or (isValidPos(refPos) and math.abs(refPos.x - c.x) <= courtLim and math.abs(refPos.y - c.y) <= courtLim) then
        local clamped = ArenaCfg.clampPointToCourt(c, { x = p.x, y = p.y, z = z })
        if not isValidPos(clamped) then return nil end
        return { x = clamped.x, y = clamped.y, z = finiteOr(clamped.z, z) }
    end
    local margin = (prof and prof.combat and prof.combat.courtPlayableMargin) or 200
    local worldHalf = (prof and prof.map and prof.map.worldBoundsHalf) or 6144
    local lim = math.max(400, worldHalf - margin)
    local dx = math.max(-lim, math.min(lim, p.x - c.x))
    local dy = math.max(-lim, math.min(lim, p.y - c.y))
    return { x = c.x + dx, y = c.y + dy, z = z }
end

local function pickNavSafeDest(ai, actionId, targetPos, safeRoomPos, flankVx, flankVy, unit)
    local z = finiteOr(targetPos.z, 0)
    local candidates = {}
    local function pushCand(x, y)
        local c = clampToArena(ai, { x = x, y = y, z = z }, targetPos)
        if c then candidates[#candidates + 1] = c end
    end

    if actionId == 1 and isValidPos(safeRoomPos) then
        -- INTERCEPT_SAFE_ROOM: position ahead of hero on safe-room vector
        local dx, dy = normalize2D(safeRoomPos.x - targetPos.x, safeRoomPos.y - targetPos.y)
        pushCand(targetPos.x + dx * 380, targetPos.y + dy * 380)
        pushCand(targetPos.x + dx * 210, targetPos.y + dy * 210)
        pushCand(targetPos.x + (-dy) * 200, targetPos.y + dx * 200)
        pushCand(targetPos.x + dy * 200, targetPos.y + (-dx) * 200)
    elseif actionId == 2 or actionId == 3 then
        -- FLANK_LEFT (+90 deg) / FLANK_RIGHT (-90 deg) relative to observed velocity / escape dir
        local side = (actionId == 2) and 1 or -1
        local off = finiteOr(ai.cfg and ai.cfg.flankOffsetDist, Bridge.HARD_RULES.flankOffsetDist)
        pushCand(targetPos.x + (-flankVy * side) * off, targetPos.y + (flankVx * side) * off)
        pushCand(targetPos.x + (-flankVy * side) * (off * 0.5), targetPos.y + (flankVx * side) * (off * 0.5))
        pushCand(targetPos.x + (flankVy * side) * off, targetPos.y + (-flankVx * side) * off)
        pushCand(targetPos.x + (flankVy * side) * (off * 0.5), targetPos.y + (-flankVx * side) * (off * 0.5))
    end

    pushCand(targetPos.x, targetPos.y)
    pushCand(targetPos.x + 120, targetPos.y)
    pushCand(targetPos.x - 120, targetPos.y)
    pushCand(targetPos.x, targetPos.y + 120)
    pushCand(targetPos.x, targetPos.y - 120)

    for i = 1, #candidates do
        local g = clampGround(candidates[i], unit)
        if g and isNavFree(g) then
            return { x = g.x, y = g.y, z = finiteOr(g.z, z) }
        end
    end
    return nil
end

local function loadExportedPolicy(root, explicitPath)
    local candidates = {}
    if explicitPath and #explicitPath > 0 then
        candidates[#candidates + 1] = explicitPath
    end
    if root and #root > 0 then
        candidates[#candidates + 1] = root .. "/simulation/lua/exported_greevil_policy.lua"
    end
    candidates[#candidates + 1] = "simulation/lua/exported_greevil_policy.lua"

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

function Bridge.new(opts)
    opts = opts or {}
    local syncMode = tostring(opts.syncMode or "live_decide")
    if syncMode ~= "live_decide" and syncMode ~= "step_sync" then
        error("GreevilPolicyBridge.new invalid syncMode: " .. syncMode)
    end
    return setmetatable({
        runtime = nil,
        evac = nil,
        ai = nil,
        origPlanTick = nil,
        origHooks = nil,
        mode = tostring(opts.mode or "baseline"),
        syncMode = syncMode,
        policyPath = opts.policyPath,
        policy = nil,
        policyLoaded = false,
        policyLoadCount = 0,
        policyStatus = "unloaded",
        maxEvacTime = tonumber(opts.maxEvacTime) or 35.0,
        externalActions = {},
        syncedLuaActions = {},
        ep = nil,
        _attached = false,
    }, Bridge)
end

function Bridge:_makeEmptyEpisode()
    local counts = {}
    for a = 0, Bridge.ACT_DIM - 1 do
        counts[tostring(a)] = 0
    end
    return {
        startedAt = nil,
        lastNow = 0,
        lastAvgHeroDist = nil,
        decisions = 0,
        stepCount = 0,
        actionCounts = counts,
        latchesTotal = 0,
        rescuesTotal = 0,
        deliveriesTotal = 0,
        deliveredHeroes = {},
        escapedHeroes = {},
        escapeDelayByHero = {},
        latchedGreevilsByHero = {},
        lastLatchCreditAt = {},
        -- Per-step accumulators cleared on reward flush
        pendingRewards = {},
        pendingRParts = {},
        prevActiveGreevils = {},
        pendingHeroEscapes = 0,
        pendingDeliveries = 0,
        pendingTeamLatches = 0,
        -- Episode reward & behavioral metric sums
        rLatchSum = 0.0,
        rInterceptSum = 0.0,
        rSpreadSum = 0.0,
        rRescuerSum = 0.0,
        rTotalSum = 0.0,
        rSampleCount = 0,
        interceptAlignSum = 0.0,
        interceptAlignCount = 0,
        angularSpreadSum = 0.0,
        angularSpreadCount = 0,
        angularCrowdingSum = 0.0,
        crowdingCount = 0,
        invariantViolations = 0,
        bridgeErrors = 0,
        unassignedFallbacks = 0,
        -- Per-greevil last known state
        lastObsByGreevil = {},
        lastActionByGreevil = {},
        safeRoomPos = nil,
        safeRoomRadius = 540,
        safeRoomId = nil,
        heroInitialKeys = {},
    }
end

function Bridge:_initPending(gid)
    local ep = self.ep
    if ep.pendingRewards[gid] == nil then
        ep.pendingRewards[gid] = 0.0
        ep.pendingRParts[gid] = {
            latch = 0.0,
            intercept = 0.0,
            spread = 0.0,
            rescuer = 0.0,
        }
    end
end

function Bridge:_addAgentReward(gid, rLatch, rIntercept, rSpread, rRescuer)
    local ep = self.ep
    self:_initPending(gid)
    local p = ep.pendingRParts[gid]
    local rl = finiteOr(rLatch, 0.0)
    local ri = finiteOr(rIntercept, 0.0)
    local rs = finiteOr(rSpread, 0.0)
    local rr = finiteOr(rRescuer, 0.0)
    p.latch = p.latch + rl
    p.intercept = p.intercept + ri
    p.spread = p.spread + rs
    p.rescuer = p.rescuer + rr
    local total = REWARD_WEIGHTS.latch * rl
        + REWARD_WEIGHTS.intercept * ri
        + REWARD_WEIGHTS.spread * rs
        + REWARD_WEIGHTS.rescuer * rr
    ep.pendingRewards[gid] = ep.pendingRewards[gid] + total
end

function Bridge:setMode(mode, policyPath)
    local m = tostring(mode or "baseline")
    if m ~= "baseline" and m ~= "external" and m ~= "lua_policy" then
        error("GreevilPolicyBridge:setMode invalid mode: " .. m)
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

function Bridge:setSyncMode(syncMode)
    local m = tostring(syncMode or "live_decide")
    if m ~= "live_decide" and m ~= "step_sync" then
        error("GreevilPolicyBridge:setSyncMode invalid syncMode: " .. m)
    end
    if self.syncMode ~= m then
        self.syncMode = m
        self.syncedLuaActions = {}
    end
    return self.syncMode
end

function Bridge:setExternalActions(actionMap)
    local clean = {}
    if type(actionMap) == "table" then
        for k, v in pairs(actionMap) do
            local num = tonumber(v)
            if isFiniteNum(num) then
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
    self.ep = self:_makeEmptyEpisode()
    self.externalActions = {}
    self.syncedLuaActions = {}
    if self.mode == "lua_policy" and not self.policyLoaded then
        self:setMode("lua_policy", self.policyPath)
    end
    -- Re-verify wrapper wasn't replaced
    local evac = self.runtime and self.runtime.modules and self.runtime.modules.Evacuation
    if self._attached and evac and evac.state and evac.state.ai then
        self.ai = evac.state.ai
    end
end

function Bridge:_snapshotSafeRoom()
    local evac = self.evac
    if evac and evac.state and evac.state.safeRoom and evac.state.safeRoom.pos then
        local sr = evac.state.safeRoom
        self.ep.safeRoomId = sr.id
        self.ep.safeRoomRadius = sr.radius or 540
        self.ep.safeRoomPos = { x = sr.pos.x, y = sr.pos.y, z = sr.pos.z or 0 }
        if self.ep.startedAt == nil then
            self.ep.startedAt = evac.state.startedAt or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
        end
    end
end

function Bridge:_hookCallbacks()
    local bridge = self
    local evac = self.evac
    if not evac or not evac.hooks then return end
    self.origHooks = {
        onEvacStart = evac.hooks.onEvacStart,
        onHeroLatched = evac.hooks.onHeroLatched,
        onHeroDetached = evac.hooks.onHeroDetached,
        onOldYearDelivery = evac.hooks.onOldYearDelivery,
        onEvacCleanup = evac.hooks.onEvacCleanup,
    }

    local function chain(name, payload)
        local orig = bridge.origHooks and bridge.origHooks[name]
        if type(orig) == "function" then
            local ok, res = pcall(orig, payload)
            if ok then return res end
            bridge.ep.bridgeErrors = bridge.ep.bridgeErrors + 1
        end
        return nil
    end

    evac.setHooks({
        onEvacStart = function(payload)
            if payload then
                bridge.ep.startedAt = payload.now
                bridge.ep.lastNow = payload.now
                if payload.safeRoom and payload.safeRoom.pos then
                    bridge.ep.safeRoomId = payload.safeRoom.id
                    bridge.ep.safeRoomRadius = payload.safeRoom.radius or 540
                    bridge.ep.safeRoomPos = {
                        x = payload.safeRoom.pos.x,
                        y = payload.safeRoom.pos.y,
                        z = payload.safeRoom.pos.z or 0,
                    }
                end
                bridge.ep.heroInitialKeys = {}
                for _, h in pairs(payload.team or {}) do
                    local hk = heroKey(h)
                    if hk ~= nil then bridge.ep.heroInitialKeys[hk] = true end
                end
            end
            return chain("onEvacStart", payload)
        end,
        onHeroLatched = function(payload)
            if payload then
                local ep = bridge.ep
                ep.latchesTotal = ep.latchesTotal + 1
                ep.pendingTeamLatches = ep.pendingTeamLatches + 1
                local cnt = tonumber(payload.latchedCount) or 1
                if cnt > Bridge.HARD_RULES.maxLatchedPerHero then
                    ep.invariantViolations = ep.invariantViolations + 1
                end
                local gid = payload.greevilId
                local hk = heroKey(payload.hero)
                if hk ~= nil and gid ~= nil then
                    ep.latchedGreevilsByHero[hk] = ep.latchedGreevilsByHero[hk] or {}
                    ep.latchedGreevilsByHero[hk][gid] = payload.now or ep.lastNow
                    ep.lastLatchCreditAt[hk] = { now = payload.now or ep.lastNow, gids = ep.latchedGreevilsByHero[hk] }
                end
                if gid ~= nil then
                    -- Prefer spreading across distinct heroes (slot 1 = 1.00, slot 2 = 0.85, slot 3 = 0.70, slot 4 = 0.55)
                    local slotBonus = math.max(0.45, 1.0 - 0.15 * math.max(0, cnt - 1))
                    bridge:_addAgentReward(gid, slotBonus, 0.0, 0.0, 0.0)
                end
            end
            return chain("onHeroLatched", payload)
        end,
        onHeroDetached = function(payload)
            if payload then
                local ep = bridge.ep
                if payload.stunned then
                    ep.rescuesTotal = ep.rescuesTotal + 1
                end
                local hk = heroKey(payload.hero)
                local gid = payload.greevilId
                if hk ~= nil and gid ~= nil and ep.latchedGreevilsByHero[hk] then
                    -- Preserve recent latchers for delivery attribution if unstunned detach occurs right before Old Year kill.
                    if payload.stunned then
                        ep.latchedGreevilsByHero[hk][gid] = nil
                    end
                end
            end
            return chain("onHeroDetached", payload)
        end,
        onOldYearDelivery = function(payload)
            if payload then
                local ep = bridge.ep
                ep.deliveriesTotal = ep.deliveriesTotal + 1
                ep.pendingDeliveries = ep.pendingDeliveries + 1
                local hk = heroKey(payload.hero)
                if hk ~= nil then
                    ep.deliveredHeroes[hk] = true
                    local credit = ep.latchedGreevilsByHero[hk]
                    if credit then
                        for gid in pairs(credit) do
                            bridge:_addAgentReward(gid, 0.35, 0.0, 0.0, 0.65)
                        end
                        ep.latchedGreevilsByHero[hk] = nil
                    end
                end
            end
            return chain("onOldYearDelivery", payload)
        end,
        onEvacCleanup = function(payload)
            bridge:_snapshotSafeRoom()
            if payload and payload.reason == "cleared" then
                local now = GameRules and GameRules.GetGameTime and GameRules:GetGameTime() or bridge.ep.lastNow
                local t0 = bridge.ep.startedAt or now
                local delay = math.max(0.0, now - t0)
                for hk in pairs(bridge.ep.heroInitialKeys) do
                    if bridge.ep.escapeDelayByHero[hk] == nil then
                        bridge.ep.escapeDelayByHero[hk] = delay
                    end
                end
            end
            return chain("onEvacCleanup", payload)
        end,
    })
end

function Bridge:attach(runtime, opts)
    opts = opts or {}
    if self._attached then self:detach() end
    self.runtime = runtime
    local evac = runtime and runtime.modules and runtime.modules.Evacuation
    assert(evac and evac.state and evac.state.ai, "GreevilPolicyBridge:attach requires runtime.modules.Evacuation.state.ai")
    assert(type(evac.state.ai.planTick) == "function", "GreevilPolicyBridge:attach requires ai.planTick")

    self.evac = evac
    self.ai = evac.state.ai
    self.origPlanTick = self.ai.planTick
    if opts.maxEvacTime ~= nil then
        self.maxEvacTime = tonumber(opts.maxEvacTime) or 35.0
    end
    if opts.syncMode ~= nil then
        self:setSyncMode(opts.syncMode)
    end
    self:setMode(opts.mode or self.mode or "baseline", opts.policyPath)
    self:resetEpisode(runtime)
    self:_hookCallbacks()

    local bridge = self
    self.ai.planTick = function(aiSelf, greevils, heroes, safeRoomPos, now)
        local ok, res = pcall(bridge._interceptPlanTick, bridge, aiSelf, greevils, heroes, safeRoomPos, now)
        if not ok then
            bridge.ep.bridgeErrors = bridge.ep.bridgeErrors + 1
            return bridge.origPlanTick(aiSelf, greevils, heroes, safeRoomPos, now)
        end
        return res
    end

    self._attached = true
    return self
end

function Bridge:detach()
    if self.ai and self.origPlanTick then
        self.ai.planTick = self.origPlanTick
    end
    if self.evac and self.origHooks then
        self.evac.setHooks(self.origHooks)
    end
    self.origPlanTick = nil
    self.origHooks = nil
    self.ai = nil
    self.evac = nil
    self._attached = false
end

-- Gather live snapshot directly from runtime / evac state (without invoking planTick).
function Bridge:_gatherLiveInputs(runtime)
    runtime = runtime or self.runtime
    local evac = self.evac or (runtime and runtime.modules and runtime.modules.Evacuation)
    local now = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
    local active = evac and evac.state and evac.state.active == true
    local room = active and evac.state.safeRoom or nil
    local safeRoomPos = (room and room.pos) or self.ep.safeRoomPos
    local roomRadius = (room and room.radius) or self.ep.safeRoomRadius or 540
    local greevils = active and evac.state.greevils or {}
    local heroInfos = {}
    local team = runtime and runtime.team or {}
    for _, h in pairs(team) do
        if isAliveHandle(h) and h.GetAbsOrigin then
            local hp = h:GetAbsOrigin()
            local hk = heroKey(h)
            local carrying = (self.ai and self.ai:getLatchedCount(hk) or 0) > 0
            local inside = safeRoomPos and (dist2D(hp, safeRoomPos) <= roomRadius) or false
            local inSafe = inside and not carrying
            heroInfos[#heroInfos + 1] = {
                key = hk,
                entity = h,
                pos = { x = hp.x, y = hp.y, z = hp.z or 0 },
                alive = true,
                inSafeRoom = inSafe,
                isRescuing = (now - (h.wcLastRescueAt or -10)) < 1.5,
            }
        end
    end
    table.sort(heroInfos, function(a, b) return tostring(a.key) < tostring(b.key) end)
    -- Update Greevil cached positions for accurate observations
    for i = 1, #greevils do
        local rec = greevils[i]
        if rec and rec.unit and isValidEntity(rec.unit) and rec.unit.GetAbsOrigin then
            local p = rec.unit:GetAbsOrigin()
            rec.pos = { x = p.x, y = p.y, z = p.z or 0 }
        end
    end
    return greevils, heroInfos, safeRoomPos, now, active
end

-- Build deterministic activeHero / freeGreevil / rescuer / totalLatched lists.
function Bridge:_partitionEntities(ai, greevils, heroes, now)
    local activeHeroes = {}
    local rescuers = {}
    local totalLatched = 0
    local safeCount = 0
    for _, h in ipairs(heroes or {}) do
        if type(h) == "table" and h.key ~= nil and h.alive and isValidPos(h.pos) and isAliveHandle(h.entity) then
            if h.inSafeRoom then
                safeCount = safeCount + 1
            else
                activeHeroes[#activeHeroes + 1] = h
                totalLatched = totalLatched + (ai:getLatchedCount(h.key) or 0)
                if h.isRescuing then rescuers[#rescuers + 1] = h end
            end
        end
    end
    table.sort(activeHeroes, function(a, b) return tostring(a.key) < tostring(b.key) end)
    table.sort(rescuers, function(a, b) return tostring(a.key) < tostring(b.key) end)

    local freeList = {}
    for _, g in ipairs(greevils or {}) do
        if type(g) == "table" and g.id ~= nil and g.state == "free" and isValidPos(g.pos)
            and isAliveHandle(g.unit) and finiteOr(g.stunnedUntil, 0) <= now then
            freeList[#freeList + 1] = g
        end
    end
    table.sort(freeList, function(a, b) return tostring(a.id) < tostring(b.id) end)
    return activeHeroes, rescuers, freeList, totalLatched, safeCount
end

-- 20-D per-free-Greevil observation strictly matching STAGE6_CONTRACT.md lines 67-72.
-- Uses ONLY current positions + ai.heroVelocity (observed past positions — zero future-input cheating!).
function Bridge:buildGreevilObs(ai, g, activeHeroes, rescuers, freeList, totalLatched, safeRoomPos, now)
    local obs = {}
    for i = 1, Bridge.OBS_DIM do obs[i] = 0.0 end

    local t0 = self.ep.startedAt or now
    local elapsedFrac = clamp((now - t0) / math.max(1.0, self.maxEvacTime), 0.0, 1.0)
    local maxLatch = math.min(Bridge.HARD_RULES.maxLatchedPerHero, finiteOr(ai.cfg and ai.cfg.maxLatchedPerHero, 4))
    local trigDist = finiteOr(ai.cfg and ai.cfg.jumpTriggerDist, Bridge.HARD_RULES.jumpTriggerDist)
    local staggerReq = finiteOr(ai.cfg and ai.cfg.perHeroJumpStagger, Bridge.HARD_RULES.perHeroJumpStagger)

    -- Nearest non-capped active hero (fallback to nearest active hero if all capped)
    local nearHero = nil
    local nearDist = math.huge
    for i = 1, #activeHeroes do
        local h = activeHeroes[i]
        local latched = ai:getLatchedCount(h.key) or 0
        if latched < maxLatch then
            local d = dist2D(g.pos, h.pos)
            if d < nearDist then
                nearDist = d
                nearHero = h
            end
        end
    end
    if not nearHero and #activeHeroes > 0 then
        for i = 1, #activeHeroes do
            local h = activeHeroes[i]
            local d = dist2D(g.pos, h.pos)
            if d < nearDist then
                nearDist = d
                nearHero = h
            end
        end
    end

    local safeRoom = isValidPos(safeRoomPos) and safeRoomPos or nil
    local align = 0.0
    local angularCrowding = 0.0
    local nearbyFree = 0
    local minSepDeg = 180.0

    -- [1..2]: rel (dx, dy) / 1500 to nearest non-capped hero
    if nearHero then
        obs[1] = clamp((nearHero.pos.x - g.pos.x) / 1500.0, -2.0, 2.0)
        obs[2] = clamp((nearHero.pos.y - g.pos.y) / 1500.0, -2.0, 2.0)
    end
    -- [3..4]: rel (dx, dy) / 1500 to revealed safe room
    if safeRoom then
        obs[3] = clamp((safeRoom.x - g.pos.x) / 1500.0, -2.0, 2.0)
        obs[4] = clamp((safeRoom.y - g.pos.y) / 1500.0, -2.0, 2.0)
    end
    -- [5..11]: target hero observed velocity, dist, distToSafeRoom, latchedCount, canJumpNow, staggerReady
    if nearHero then
        local vel = (ai.heroVelocity and ai.heroVelocity[nearHero.key]) or { vx = 0, vy = 0 }
        obs[5] = clamp(finiteOr(vel.vx, 0.0) / 600.0, -2.0, 2.0)
        obs[6] = clamp(finiteOr(vel.vy, 0.0) / 600.0, -2.0, 2.0)
        obs[7] = clamp(nearDist / 1000.0, 0.0, 2.0)
        local hRoomDist = safeRoom and dist2D(nearHero.pos, safeRoom) or 2000.0
        obs[8] = clamp(hRoomDist / 3000.0, 0.0, 2.0)
        local latched = ai:getLatchedCount(nearHero.key) or 0
        obs[9] = clamp(latched / 4.0, 0.0, 1.0)
        local lastJ = finiteOr(ai.heroLastJumpAt and ai.heroLastJumpAt[nearHero.key], -10.0)
        local staggerOk = (now - lastJ) >= staggerReq
        local cdOk = finiteOr(g.nextJumpAt, 0.0) <= now
        local canJump = (latched < maxLatch) and (nearDist <= trigDist) and cdOk and staggerOk
        obs[10] = canJump and 1.0 or 0.0
        obs[11] = staggerOk and 1.0 or 0.0

        -- [20]: isInterceptAligned = dot(dir(hero->safeRoom), dir(hero->greevil)) in [-1, 1]
        if safeRoom then
            local rx, ry, rLen = normalize2D(safeRoom.x - nearHero.pos.x, safeRoom.y - nearHero.pos.y)
            local gx, gy, gLen = normalize2D(g.pos.x - nearHero.pos.x, g.pos.y - nearHero.pos.y)
            if rLen > 0.001 and gLen > 0.001 then
                align = clamp(rx * gx + ry * gy, -1.0, 1.0)
            end
        end
    end

    -- [12..14]: anyRescuerVisible, rel (dx, dy) / 1500 to nearest rescuer
    if #rescuers > 0 then
        obs[12] = 1.0
        local nearResc, bestRD = nil, math.huge
        for i = 1, #rescuers do
            local r = rescuers[i]
            local d = dist2D(g.pos, r.pos)
            if d < bestRD then
                bestRD = d
                nearResc = r
            end
        end
        if nearResc then
            obs[13] = clamp((nearResc.pos.x - g.pos.x) / 1500.0, -2.0, 2.0)
            obs[14] = clamp((nearResc.pos.y - g.pos.y) / 1500.0, -2.0, 2.0)
        end
    end

    -- [15..16]: nearbyFreeGreevils / 6 (within 900u), angularCrowding (±30 deg around bearing from nearHero)
    local selfAng = nearHero and math.atan2(g.pos.y - nearHero.pos.y, g.pos.x - nearHero.pos.x) or 0.0
    local sectorRad = math.rad(30)
    local crowded = 0
    for i = 1, #freeList do
        local o = freeList[i]
        if o.id ~= g.id then
            local d = dist2D(g.pos, o.pos)
            if d <= 900.0 then
                nearbyFree = nearbyFree + 1
                if nearHero then
                    local oAng = math.atan2(o.pos.y - nearHero.pos.y, o.pos.x - nearHero.pos.x)
                    local diff = angleDiffAbs(selfAng, oAng)
                    local deg = math.deg(diff)
                    if deg < minSepDeg then minSepDeg = deg end
                    if diff <= sectorRad then crowded = crowded + 1 end
                end
            end
        end
    end
    if nearbyFree > 0 and nearHero then
        angularCrowding = clamp(crowded / nearbyFree, 0.0, 1.0)
    end
    obs[15] = clamp(nearbyFree / 6.0, 0.0, 2.0)
    obs[16] = angularCrowding

    -- [17..20]: totalLatchedTeam/12, heroesRemaining/4, evacElapsedFrac, isInterceptAligned
    obs[17] = clamp(totalLatched / 12.0, 0.0, 2.0)
    obs[18] = clamp(#activeHeroes / 4.0, 0.0, 1.0)
    obs[19] = elapsedFrac
    obs[20] = align

    -- Final safety clamp
    for i = 1, Bridge.OBS_DIM do
        obs[i] = clamp(obs[i], -2.0, 2.0)
    end

    local meta = {
        nearHero = nearHero,
        nearDist = nearDist,
        align = align,
        nearbyFree = nearbyFree,
        angularCrowding = angularCrowding,
        minSepDeg = minSepDeg,
        hasRescuer = #rescuers > 0,
    }
    return obs, meta
end

-- 8-D global critic state (bounded [-2, 2]).
function Bridge:buildGlobalObs(activeHeroes, rescuers, freeList, totalLatched, safeCount, safeRoomPos, now)
    local safeRoom = isValidPos(safeRoomPos) and safeRoomPos or nil
    local sumDist, minDist = 0.0, math.huge
    for i = 1, #activeHeroes do
        local d = safeRoom and dist2D(activeHeroes[i].pos, safeRoom) or 2000.0
        sumDist = sumDist + d
        if d < minDist then minDist = d end
    end
    local avgDist = (#activeHeroes > 0) and (sumDist / #activeHeroes) or 0.0
    if minDist == math.huge then minDist = 0.0 end
    local t0 = self.ep.startedAt or now
    local elapsedFrac = clamp((now - t0) / math.max(1.0, self.maxEvacTime), 0.0, 1.0)

    return json.array({
        clamp(#activeHeroes / 4.0, 0.0, 1.0),
        clamp(safeCount / 4.0, 0.0, 1.0),
        clamp(totalLatched / 12.0, 0.0, 2.0),
        clamp(#freeList / 16.0, 0.0, 1.0),
        clamp(avgDist / 4500.0, 0.0, 2.0),
        clamp(minDist / 4500.0, 0.0, 2.0),
        clamp(#rescuers / 4.0, 0.0, 1.0),
        elapsedFrac,
    })
end

function Bridge:prepareSyncedLuaActions(runtime)
    self.syncedLuaActions = {}
    if self.mode ~= "lua_policy" or self.syncMode ~= "step_sync" then
        return self.syncedLuaActions
    end
    if not (self.policyLoaded and self.policy and type(self.policy.act) == "function") then
        return self.syncedLuaActions
    end
    local greevils, heroes, safeRoomPos, now, active = self:_gatherLiveInputs(runtime)
    if not active then return self.syncedLuaActions end
    local ai = self.ai
    local activeHeroes, rescuers, freeList, totalLatched = self:_partitionEntities(ai, greevils, heroes, now)
    if #activeHeroes == 0 then return self.syncedLuaActions end
    for i = 1, #freeList do
        local g = freeList[i]
        local obs = self:buildGreevilObs(ai, g, activeHeroes, rescuers, freeList, totalLatched, safeRoomPos, now)
        local ok, a = pcall(self.policy.act, obs)
        if ok and isFiniteNum(a) then
            self.syncedLuaActions[g.id] = math.floor(clamp(a, 0, Bridge.ACT_DIM - 1))
        else
            self.ep.bridgeErrors = self.ep.bridgeErrors + 1
        end
    end
    return self.syncedLuaActions
end

function Bridge:_pickTargetForAction(ai, g, actionId, activeHeroes, rescuers, assignedCount, safeRoom, maxLatch)
    local openHeroes = {}
    for i = 1, #activeHeroes do
        local h = activeHeroes[i]
        if (ai:getLatchedCount(h.key) or 0) < maxLatch then
            openHeroes[#openHeroes + 1] = h
        end
    end
    if #openHeroes == 0 then return nil end

    if actionId == 4 and #rescuers > 0 then
        -- HARASS_RESCUER: nearest open rescuer
        local bestH, bestD = nil, math.huge
        for i = 1, #rescuers do
            local r = rescuers[i]
            if (ai:getLatchedCount(r.key) or 0) < maxLatch then
                local d = dist2D(g.pos, r.pos)
                if d < bestD then
                    bestD = d
                    bestH = r
                end
            end
        end
        if bestH then return bestH end
    end

    if actionId == 1 or actionId == 4 then
        -- INTERCEPT_SAFE_ROOM (or HARASS_RESCUER fallback): open hero closest to safe room
        local bestH, bestScore = nil, -1e9
        for i = 1, #openHeroes do
            local h = openHeroes[i]
            local dRoom = safeRoom and dist2D(h.pos, safeRoom) or 2000.0
            local dG = dist2D(g.pos, h.pos)
            local load = assignedCount[h.key] or 0
            local score = (5000.0 - dRoom) * 1.0 + (2500.0 - dG) * 0.25 - load * 240.0
            if score > bestScore then
                bestScore = score
                bestH = h
            end
        end
        return bestH
    end

    if actionId == 2 or actionId == 3 then
        -- FLANK_LEFT / FLANK_RIGHT: spread load gently across open runners
        local bestH, bestScore = nil, -1e9
        for i = 1, #openHeroes do
            local h = openHeroes[i]
            local dG = dist2D(g.pos, h.pos)
            local dRoom = safeRoom and dist2D(h.pos, safeRoom) or 2000.0
            local load = assignedCount[h.key] or 0
            local score = (3200.0 - dG) * 0.55 + (4500.0 - dRoom) * 0.35 - load * 340.0
            if score > bestScore then
                bestScore = score
                bestH = h
            end
        end
        return bestH
    end

    -- actionId == 0: PURSUE_NEAREST open hero
    local bestH, bestD = nil, math.huge
    for i = 1, #openHeroes do
        local h = openHeroes[i]
        local d = dist2D(g.pos, h.pos)
        if d < bestD then
            bestD = d
            bestH = h
        end
    end
    return bestH
end

function Bridge:_auditCommand(ai, g, cmd, targetPos, now)
    if not cmd then return end
    local maxLatch = math.min(Bridge.HARD_RULES.maxLatchedPerHero, finiteOr(ai.cfg and ai.cfg.maxLatchedPerHero, 4))
    local trigDist = finiteOr(ai.cfg and ai.cfg.jumpTriggerDist, Bridge.HARD_RULES.jumpTriggerDist)
    local fixedDist = finiteOr(ai.cfg and ai.cfg.jumpFixedDist, Bridge.HARD_RULES.jumpFixedDist)
    if cmd.targetHeroKey ~= nil and (ai:getLatchedCount(cmd.targetHeroKey) or 0) >= maxLatch then
        self.ep.invariantViolations = self.ep.invariantViolations + 1
    end
    if cmd.action == "jump" then
        if targetPos and dist2D(g.pos, targetPos) > trigDist + 1e-3 then
            self.ep.invariantViolations = self.ep.invariantViolations + 1
        end
        if math.abs(finiteOr(cmd.distance, -1) - fixedDist) > 1e-3 then
            self.ep.invariantViolations = self.ep.invariantViolations + 1
        end
    elseif cmd.action == "move" and cmd.pos then
        if not isNavFree(cmd.pos) then
            self.ep.invariantViolations = self.ep.invariantViolations + 1
        end
    end
end

function Bridge:_interceptPlanTick(ai, greevils, heroes, safeRoomPos, now)
    now = finiteOr(now, 0)
    self:_snapshotSafeRoom()
    self.ep.lastNow = now
    local safeRoom = isValidPos(safeRoomPos) and safeRoomPos or nil

    -- Track hero escapes cleanly (heroes who reached safe room without being carrying)
    for _, h in ipairs(heroes or {}) do
        if type(h) == "table" and h.key ~= nil and h.alive then
            self.ep.heroInitialKeys[h.key] = true
            if h.inSafeRoom and not self.ep.escapedHeroes[h.key] then
                self.ep.escapedHeroes[h.key] = true
                self.ep.pendingHeroEscapes = self.ep.pendingHeroEscapes + 1
                if self.ep.escapeDelayByHero[h.key] == nil then
                    self.ep.escapeDelayByHero[h.key] = math.max(0.0, now - (self.ep.startedAt or now))
                end
            end
        end
    end

    if self.mode == "baseline" then
        -- 100% unmodified winter/ai/greevil_ai.lua behavior
        local cmds = self.origPlanTick(ai, greevils, heroes, safeRoomPos, now)
        local activeHeroes, rescuers, freeList, totalLatched = self:_partitionEntities(ai, greevils, heroes, now)
        local heroPosByKey = {}
        for i = 1, #activeHeroes do heroPosByKey[activeHeroes[i].key] = activeHeroes[i].pos end
        for i = 1, #freeList do
            local g = freeList[i]
            local cmd = cmds and cmds[g.id] or nil
            if cmd then
                local a = ACTION_BY_ROLE[cmd.role] or 0
                if cmd.role == "flanker" and (i % 2 == 1) then a = 3 end
                self.ep.actionCounts[tostring(a)] = (self.ep.actionCounts[tostring(a)] or 0) + 1
                self.ep.lastActionByGreevil[g.id] = a
                self.ep.decisions = self.ep.decisions + 1
                self:_auditCommand(ai, g, cmd, heroPosByKey[cmd.targetHeroKey], now)
            end
        end
        return cmds
    end

    -- External or pure-Lua policy mode: strictly reuse GreevilAI:updateHeroVelocities (ZERO future input!)
    ai:updateHeroVelocities(heroes, now)
    local activeHeroes, rescuers, freeList, totalLatched = self:_partitionEntities(ai, greevils, heroes, now)
    local commands = {}

    -- Clean stale roles matching GreevilAI
    local seenG = {}
    for _, g in ipairs(greevils or {}) do
        if type(g) == "table" and g.id ~= nil then seenG[g.id] = true end
    end
    for gid in pairs(ai.roles) do
        if not seenG[gid] then ai.roles[gid] = nil end
    end

    if #activeHeroes == 0 then return commands end

    local maxLatch = math.min(Bridge.HARD_RULES.maxLatchedPerHero, finiteOr(ai.cfg and ai.cfg.maxLatchedPerHero, 4))
    local trigDist = finiteOr(ai.cfg and ai.cfg.jumpTriggerDist, Bridge.HARD_RULES.jumpTriggerDist)
    local fixedDist = finiteOr(ai.cfg and ai.cfg.jumpFixedDist, Bridge.HARD_RULES.jumpFixedDist)
    local windup = finiteOr(ai.cfg and ai.cfg.jumpWindup, Bridge.HARD_RULES.jumpWindup)
    local staggerReq = finiteOr(ai.cfg and ai.cfg.perHeroJumpStagger, Bridge.HARD_RULES.perHeroJumpStagger)

    local assignedCount = {}
    for i = 1, #activeHeroes do
        assignedCount[activeHeroes[i].key] = ai:getLatchedCount(activeHeroes[i].key) or 0
    end

    for i = 1, #freeList do
        local g = freeList[i]
        local obs = self:buildGreevilObs(ai, g, activeHeroes, rescuers, freeList, totalLatched, safeRoom, now)
        self.ep.lastObsByGreevil[g.id] = obs

        local actionId = nil
        if self.mode == "external" then
            actionId = self.externalActions[g.id]
            if actionId == nil then
                self.ep.unassignedFallbacks = self.ep.unassignedFallbacks + 1
                actionId = 0
            end
        elseif self.mode == "lua_policy" then
            if self.syncMode == "step_sync" then
                if self.syncedLuaActions[g.id] ~= nil then
                    actionId = self.syncedLuaActions[g.id]
                else
                    self.ep.unassignedFallbacks = self.ep.unassignedFallbacks + 1
                    actionId = 0
                end
            elseif self.policyLoaded and self.policy and type(self.policy.act) == "function" then
                local ok, a = pcall(self.policy.act, obs)
                if ok and isFiniteNum(a) then
                    actionId = math.floor(clamp(a, 0, Bridge.ACT_DIM - 1))
                else
                    self.ep.bridgeErrors = self.ep.bridgeErrors + 1
                    actionId = 0
                end
            else
                self.ep.unassignedFallbacks = self.ep.unassignedFallbacks + 1
                actionId = 0
            end
        end
        actionId = math.floor(clamp(actionId or 0, 0, Bridge.ACT_DIM - 1))

        local role = ROLE_BY_ACTION[actionId] or "pursuer"
        ai.roles[g.id] = role
        self.ep.actionCounts[tostring(actionId)] = (self.ep.actionCounts[tostring(actionId)] or 0) + 1
        self.ep.lastActionByGreevil[g.id] = actionId
        self.ep.decisions = self.ep.decisions + 1

        local targetH = self:_pickTargetForAction(ai, g, actionId, activeHeroes, rescuers, assignedCount, safeRoom, maxLatch)
        if targetH then
            assignedCount[targetH.key] = (assignedCount[targetH.key] or 0) + 1
            local d = dist2D(g.pos, targetH.pos)
            local lastJ = finiteOr(ai.heroLastJumpAt and ai.heroLastJumpAt[targetH.key], -10.0)
            local staggerOk = (now - lastJ) >= staggerReq
            local cdOk = finiteOr(g.nextJumpAt, 0.0) <= now
            local canJump = (ai:getLatchedCount(targetH.key) or 0) < maxLatch
                and d <= trigDist
                and cdOk
                and staggerOk

            local vel = (ai.heroVelocity and ai.heroVelocity[targetH.key]) or { vx = 0, vy = 0 }
            local vx, vy = finiteOr(vel.vx, 0.0), finiteOr(vel.vy, 0.0)
            local vLen = math.sqrt(vx * vx + vy * vy)

            if canJump then
                local aimX, aimY = targetH.pos.x, targetH.pos.y
                if actionId == 1 then
                    aimX = aimX + vx * 0.35
                    aimY = aimY + vy * 0.35
                    if vLen < 50.0 and safeRoom then
                        local rx, ry = normalize2D(safeRoom.x - targetH.pos.x, safeRoom.y - targetH.pos.y)
                        aimX = aimX + rx * 90.0
                        aimY = aimY + ry * 90.0
                    end
                elseif actionId == 2 or actionId == 3 then
                    local side = (actionId == 2) and 1 or -1
                    local fvx, fvy = vx, vy
                    if vLen < 20.0 and safeRoom then
                        fvx, fvy = normalize2D(safeRoom.x - targetH.pos.x, safeRoom.y - targetH.pos.y)
                    else
                        fvx, fvy = normalize2D(vx, vy)
                    end
                    local lat = math.min(55.0, d * 0.10)
                    aimX = aimX + vx * 0.22 + (-fvy * side) * lat
                    aimY = aimY + vy * 0.22 + (fvx * side) * lat
                elseif actionId == 4 then
                    aimX = aimX + vx * 0.20
                    aimY = aimY + vy * 0.20
                else
                    aimX = aimX + vx * 0.15
                    aimY = aimY + vy * 0.15
                end
                local dirX, dirY = normalize2D(aimX - g.pos.x, aimY - g.pos.y)
                ai.heroLastJumpAt[targetH.key] = now
                local cmd = {
                    action = "jump",
                    role = role,
                    targetHeroKey = targetH.key,
                    dir = { x = dirX, y = dirY, z = 0 },
                    distance = fixedDist,
                    windup = windup,
                }
                self:_auditCommand(ai, g, cmd, targetH.pos, now)
                commands[g.id] = cmd
            else
                local fvx, fvy
                if vLen >= 20.0 then
                    fvx, fvy = normalize2D(vx, vy)
                elseif safeRoom then
                    fvx, fvy = normalize2D(safeRoom.x - targetH.pos.x, safeRoom.y - targetH.pos.y)
                else
                    fvx, fvy = 1.0, 0.0
                end
                local dest = pickNavSafeDest(ai, actionId, targetH.pos, safeRoom, fvx, fvy, g.unit)
                if dest then
                    local cmd = {
                        action = "move",
                        role = role,
                        targetHeroKey = targetH.key,
                        pos = dest,
                    }
                    self:_auditCommand(ai, g, cmd, targetH.pos, now)
                    commands[g.id] = cmd
                end
            end
        end
    end

    return commands
end

-- Called by greevil_rl_worker.lua at reset and after every decision step (0.2s).
function Bridge:stepRewardAndCollect(runtime, opts)
    opts = opts or {}
    runtime = runtime or self.runtime
    local includeRewards = opts.includeRewards == true
    local done = opts.done == true
    local ai = self.ai
    local ep = self.ep
    local greevils, heroes, safeRoomPos, now, active = self:_gatherLiveInputs(runtime)
    local activeHeroes, rescuers, freeList, totalLatched, safeCount = self:_partitionEntities(ai, greevils, heroes, now)

    -- Compute average hero distance to safe room for progress-slowing reward
    local safeRoom = isValidPos(safeRoomPos) and safeRoomPos or nil
    local curAvgDist = nil
    if #activeHeroes > 0 and safeRoom then
        local sd = 0.0
        for i = 1, #activeHeroes do
            sd = sd + dist2D(activeHeroes[i].pos, safeRoom)
        end
        curAvgDist = sd / #activeHeroes
    end
    local deltaAvgDist = 0.0
    if includeRewards and ep.lastAvgHeroDist ~= nil and curAvgDist ~= nil then
        deltaAvgDist = curAvgDist - ep.lastAvgHeroDist
    end
    if curAvgDist ~= nil then
        ep.lastAvgHeroDist = curAvgDist
    end

    -- Build current per-Greevil observations & step coordination rewards
    local freeById = {}
    local metaById = {}
    local obsById = {}
    for i = 1, #freeList do
        local g = freeList[i]
        freeById[g.id] = g
        local obs, meta = self:buildGreevilObs(ai, g, activeHeroes, rescuers, freeList, totalLatched, safeRoom, now)
        obsById[g.id] = obs
        metaById[g.id] = meta
        ep.lastObsByGreevil[g.id] = obs
    end

    local globalObs = self:buildGlobalObs(activeHeroes, rescuers, freeList, totalLatched, safeCount, safeRoom, now)

    if includeRewards then
        ep.stepCount = ep.stepCount + 1
        local teamLatchBonus = 0.15 * math.min(3, ep.pendingTeamLatches)
        local progressTerm = clamp(deltaAvgDist / 120.0, -0.6, 0.8) * 0.5
        local escapePenalty = -0.35 * ep.pendingHeroEscapes
        local deliveryTeamBonus = 0.25 * ep.pendingDeliveries

        -- Track behavioral metrics & positioning rewards for free Greevils
        for i = 1, #freeList do
            local g = freeList[i]
            local meta = metaById[g.id]
            local nearHero = meta.nearHero
            local align = meta.align or 0.0
            local rIc = 0.0
            local rSp = 0.0
            local rResc = progressTerm + escapePenalty + deliveryTeamBonus

            if nearHero then
                local prox = clamp(1.0 - (meta.nearDist - 250.0) / 1400.0, 0.15, 1.0)
                if align > 0 then
                    rIc = align * prox
                else
                    rIc = align * 0.5 * prox
                end
                if meta.nearDist <= 650.0 and align > 0.2 then
                    rIc = rIc + 0.20
                end
                rIc = clamp(rIc, -1.0, 1.0)

                if meta.nearDist <= 1200.0 then
                    ep.interceptAlignSum = ep.interceptAlignSum + align
                    ep.interceptAlignCount = ep.interceptAlignCount + 1
                end

                local spread = 1.0 - (meta.angularCrowding or 0.0)
                if meta.nearbyFree == 0 then
                    rSp = 0.20
                else
                    rSp = clamp(1.0 - 1.5 * (meta.angularCrowding or 0.0), -0.8, 1.0)
                    ep.angularSpreadSum = ep.angularSpreadSum + spread
                    ep.angularSpreadCount = ep.angularSpreadCount + 1
                    ep.angularCrowdingSum = ep.angularCrowdingSum + (meta.angularCrowding or 0.0)
                    ep.crowdingCount = ep.crowdingCount + 1
                end
            end

            -- Rescuer harassment bonus
            if meta.hasRescuer and #rescuers > 0 then
                local minRD = math.huge
                for j = 1, #rescuers do
                    local d = dist2D(g.pos, rescuers[j].pos)
                    if d < minRD then minRD = d end
                end
                if minRD <= 650.0 then
                    rResc = rResc + 0.60
                end
            end
            rResc = clamp(rResc, -1.0, 1.5)

            self:_addAgentReward(g.id, teamLatchBonus, rIc, rSp, rResc)
        end

        -- Reset per-step counters after applying
        ep.pendingTeamLatches = 0
        ep.pendingHeroEscapes = 0
        ep.pendingDeliveries = 0
    end

    -- Collect IPC agents dictionary:
    --   - Always include currently free Greevils (obs + flush accumulated reward if they were pending)
    --   - When done=true, flush remaining pending rewards for all Greevils that acted during the episode
    local agents = {}
    local allIds = {}
    local seen = {}
    for i = 1, #freeList do
        local gid = freeList[i].id
        if not seen[gid] then seen[gid] = true; allIds[#allIds + 1] = gid end
    end
    if done then
        for gid in pairs(ep.prevActiveGreevils) do
            if not seen[gid] then seen[gid] = true; allIds[#allIds + 1] = gid end
        end
        for gid in pairs(ep.pendingRewards) do
            if not seen[gid] then seen[gid] = true; allIds[#allIds + 1] = gid end
        end
    end
    table.sort(allIds)

    local nextPrev = {}
    for gid in pairs(ep.prevActiveGreevils) do nextPrev[gid] = true end

    for i = 1, #allIds do
        local gid = allIds[i]
        local isFree = freeById[gid] ~= nil and active and not done
        local obs = obsById[gid] or ep.lastObsByGreevil[gid]
        if not obs then
            obs = {}
            for k = 1, Bridge.OBS_DIM do obs[k] = 0.0 end
        end

        local entry = {
            obs = json.array(obs),
            free = isFree,
            alive = isFree,
            state = isFree and "free" or "busy",
        }
        if includeRewards and (isFree or done) and (ep.prevActiveGreevils[gid] or ep.pendingRewards[gid] ~= nil) then
            local r = finiteOr(ep.pendingRewards[gid], 0.0)
            local p = ep.pendingRParts[gid] or { latch = 0, intercept = 0, spread = 0, rescuer = 0 }
            entry.reward = r
            entry.has_reward = true
            entry.r_parts = {
                r_latch_success = finiteOr(p.latch, 0.0),
                r_intercept_cutoff = finiteOr(p.intercept, 0.0),
                r_pack_spread = finiteOr(p.spread, 0.0),
                r_rescuer_disrupt = finiteOr(p.rescuer, 0.0),
            }
            ep.rLatchSum = ep.rLatchSum + finiteOr(p.latch, 0.0)
            ep.rInterceptSum = ep.rInterceptSum + finiteOr(p.intercept, 0.0)
            ep.rSpreadSum = ep.rSpreadSum + finiteOr(p.spread, 0.0)
            ep.rRescuerSum = ep.rRescuerSum + finiteOr(p.rescuer, 0.0)
            ep.rTotalSum = ep.rTotalSum + r
            ep.rSampleCount = ep.rSampleCount + 1
            ep.pendingRewards[gid] = 0.0
            ep.pendingRParts[gid] = { latch = 0.0, intercept = 0.0, spread = 0.0, rescuer = 0.0 }
            if done then nextPrev[gid] = nil end
        else
            entry.reward = 0.0
            entry.has_reward = false
        end

        if isFree then
            nextPrev[gid] = true
        end
        agents[gid] = entry
    end
    ep.prevActiveGreevils = nextPrev

    return {
        global_obs = globalObs,
        agents = agents,
        metrics = self:getEpisodeMetrics(),
    }
end

function Bridge:getEpisodeMetrics()
    local ep = self.ep or self:_makeEmptyEpisode()
    local totalAct = 0
    for a = 0, Bridge.ACT_DIM - 1 do
        totalAct = totalAct + (ep.actionCounts[tostring(a)] or 0)
    end
    local actDist = {}
    for a = 0, Bridge.ACT_DIM - 1 do
        local k = tostring(a)
        actDist[k] = (totalAct > 0) and ((ep.actionCounts[k] or 0) / totalAct) or 0.0
    end

    local delaySum, delayCnt = 0.0, 0
    local now = ep.lastNow or 0
    local t0 = ep.startedAt or now
    for hk in pairs(ep.heroInitialKeys) do
        local d = ep.escapeDelayByHero[hk]
        if d == nil then
            d = math.max(0.0, now - t0)
        end
        delaySum = delaySum + d
        delayCnt = delayCnt + 1
    end
    local avgEscapeDelay = (delayCnt > 0) and (delaySum / delayCnt) or 0.0

    local rs = ep.rSampleCount > 0 and ep.rSampleCount or 1
    local stats = self.runtime and self.runtime.adapter and self.runtime.adapter.getStats and self.runtime.adapter.getStats() or {}
    local runtimeErrs = (stats.runtimeErrors or 0) + (ep.bridgeErrors or 0)

    local deliveredCount = 0
    for _ in pairs(ep.deliveredHeroes) do deliveredCount = deliveredCount + 1 end

    return {
        policy_mode = self.mode,
        policy_loaded = self.policyLoaded,
        policy_load_count = self.policyLoadCount or 0,
        sync_mode = self.syncMode,
        safe_room_id = ep.safeRoomId or "unknown",
        decisions = ep.decisions,
        steps = ep.stepCount,
        latches_per_ep = ep.latchesTotal,
        rescues = ep.rescuesTotal,
        old_year_deliveries = ep.deliveriesTotal,
        heroes_delivered_unique = deliveredCount,
        avg_escape_delay_s = avgEscapeDelay,
        intercept_alignment = (ep.interceptAlignCount > 0) and (ep.interceptAlignSum / ep.interceptAlignCount) or 0.0,
        pack_angular_spread = (ep.angularSpreadCount > 0) and (ep.angularSpreadSum / ep.angularSpreadCount) or 0.0,
        angular_crowding = (ep.crowdingCount > 0) and (ep.angularCrowdingSum / ep.crowdingCount) or 0.0,
        r_latch_success = ep.rLatchSum / rs,
        r_intercept_cutoff = ep.rInterceptSum / rs,
        r_pack_spread = ep.rSpreadSum / rs,
        r_rescuer_disrupt = ep.rRescuerSum / rs,
        mean_step_reward = ep.rTotalSum / rs,
        invariant_violations = ep.invariantViolations,
        unassigned_fallbacks = ep.unassignedFallbacks,
        runtime_errors = runtimeErrs,
        action_distribution = actDist,
    }
end

return Bridge
