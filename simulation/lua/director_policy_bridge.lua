-- AI Director Dramaturgy & Pacing Policy Bridge (Track 6A-1)
-- Implements simulation/docs/STAGE6_CONTRACT.md without modifying winter/ai/director.lua.
-- Wraps runtime.aiDirector non-invasively at 2.0s decision cadence; strictly non-rubber-banding
-- (never alters enemy/hero stats, HP, damage, gold, or resources).

local Bridge = {}
Bridge.__index = Bridge

Bridge.OBS_DIM = 24
Bridge.ACT_DIM = 6
Bridge.DECISION_CADENCE = 2.0
Bridge.HERO_OVERLOAD_THRESHOLD = 0.75
Bridge.CREST_MIN_RESERVE = 0.45
Bridge.CREST_MIN_ALIVE = 3
Bridge.MOTIF_WINDOW = 5

Bridge.ACTION_NAMES = {
    [0] = "BUILD_PRESSURE",
    [1] = "ESCALATE_CREST",
    [2] = "COOP_SYNERGY",
    [3] = "BREATHER_RESPITE",
    [4] = "TRIUMPH_SURGE",
    [5] = "DEFER_BASELINE",
}

Bridge.STATE_ORDER = { "OPEN", "RISE", "CREST", "DRAIN", "SPACE" }
Bridge.STATE_TO_IDX = { OPEN = 1, RISE = 2, CREST = 3, DRAIN = 4, SPACE = 5 }

Bridge.MOTIF_ORDER = { "pressure", "crisis", "cooperation", "triumph", "respite" }
Bridge.MOTIF_TO_IDX = { pressure = 1, crisis = 2, cooperation = 3, triumph = 4, respite = 5 }

Bridge.ACTION_SPECS = {
    [0] = { state = "RISE", motif = "pressure", respite = false },
    [1] = { state = "CREST", motif = "crisis", respite = false },
    [2] = { state = "RISE", motif = "cooperation", respite = false },
    [3] = { state = "SPACE", motif = "respite", respite = true },
    [4] = { state = "DRAIN", motif = "triumph", respite = false },
    [5] = { defer = true, respite = false },
}

-- Contract reward weights (STAGE6_CONTRACT.md Track 6A-1)
Bridge.REWARD_WEIGHTS = {
    tension_arc = 0.35,
    respite_fairness = 0.25,
    motif_variety = 0.25,
    unfair_wipe = -0.30,
    close_call = 0.15,
}

-- Ideal effective-intensity bands by pacingState
local TENSION_BANDS = {
    OPEN = { lo = 0.15, hi = 0.50 },
    RISE = { lo = 0.35, hi = 0.75 },
    CREST = { lo = 0.58, hi = 0.84 },
    DRAIN = { lo = 0.25, hi = 0.60 },
    SPACE = { lo = 0.18, hi = 0.45 },
}

local LOG_5 = math.log(5)

local function isFinite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function finiteOr(v, fallback)
    if isFinite(v) then return v end
    return fallback
end

local function clamp(v, lo, hi)
    if not isFinite(v) then return lo end
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function round6(v)
    if not isFinite(v) then return 0.0 end
    return math.floor(v * 1e6 + 0.5) / 1e6
end

local function normalizedEntropy(counts, total)
    if total <= 0 then return 0.0 end
    local h = 0.0
    for i = 1, 5 do
        local c = counts[Bridge.MOTIF_ORDER[i]] or 0
        if c > 0 then
            local p = c / total
            h = h - p * math.log(p)
        end
    end
    return clamp(h / LOG_5, 0.0, 1.0)
end

local function loadLuaPolicyModule(path)
    assert(type(path) == "string" and #path > 0, "policyPath must be a non-empty string")
    local normalized = path:gsub("\\", "/")
    local chunk, err = loadfile(normalized)
    if not chunk then
        error("Failed to load Lua director policy '" .. normalized .. "': " .. tostring(err))
    end
    local mod = chunk()
    assert(type(mod) == "table" and type(mod.act) == "function",
        "Lua director policy must return a table with function act(obs, mask)")
    return mod
end

local function deriveContext(self, runtime, forceSnap)
    local snap = nil
    if runtime and runtime.getWorldSnapshot then
        local ok, s = pcall(runtime.getWorldSnapshot, runtime, forceSnap == true)
        if ok then
            snap = s
        else
            self.runtimeErrors = self.runtimeErrors + 1
        end
    end
    snap = snap or {}

    local enc = snap.encounter or {}
    local rawTel = snap.telemetry or {}
    local counters = rawTel.counters or {}
    local heals = math.max(0, finiteOr(tonumber(counters.heals), 0))
    local ccEvents = math.max(0, finiteOr(tonumber(counters.ccEvents), 0))
    local healSignal = clamp(heals / 8.0, 0.0, 1.0)
    local ccSignal = clamp(ccEvents / 6.0, 0.0, 1.0)
    local intensity = clamp(finiteOr(tonumber(rawTel.intensity), 0.0), 0.0, 1.0)
    local effectiveIntensity = clamp(intensity + healSignal * 0.14 - ccSignal * 0.10, 0.0, 1.0)
    local upcomingThreat = clamp(finiteOr(tonumber(rawTel.upcomingThreat), 0.0), 0.0, 1.0)
    local teamReserve = clamp(finiteOr(tonumber(rawTel.teamReserve), 1.0), 0.0, 1.0)

    local dir = runtime and runtime.aiDirector or nil
    local overloadThresh = (dir and dir.cfg and finiteOr(tonumber(dir.cfg.heroOverloadThreshold), Bridge.HERO_OVERLOAD_THRESHOLD))
        or Bridge.HERO_OVERLOAD_THRESHOLD
    local overloadedCount = 0
    local perHero = rawTel.perHeroIntensity or {}
    for _, v in pairs(perHero) do
        if finiteOr(tonumber(v), 0.0) >= overloadThresh then
            overloadedCount = overloadedCount + 1
        end
    end
    -- Include crisisHeroId if observer flagged a crisis hero not already above threshold
    if rawTel.crisisHeroId ~= nil then
        local cVal = finiteOr(tonumber(perHero[rawTel.crisisHeroId]), 0.0)
        if cVal < overloadThresh then
            overloadedCount = overloadedCount + 1
        end
    end
    overloadedCount = math.min(4, overloadedCount)

    local aliveHeroes = 0
    local hpSum = 0.0
    local minHeroHp = 1.0
    local sawAlive = false
    for _, h in ipairs(snap.heroes or {}) do
        if type(h) == "table" and h.alive then
            aliveHeroes = aliveHeroes + 1
            local frac = clamp(finiteOr(tonumber(h.hpPct), 0.0) / 100.0, 0.0, 1.0)
            hpSum = hpSum + frac
            if (not sawAlive) or frac < minHeroHp then
                minHeroHp = frac
                sawAlive = true
            end
        end
    end
    local avgHeroHp = sawAlive and (hpSum / aliveHeroes) or 0.0
    if not sawAlive then minHeroHp = 0.0 end

    local enemyCount = math.max(0, finiteOr(tonumber(snap.enemyCount), 0))
    local pendingCount = math.max(0, finiteOr(tonumber(snap.pendingCount), 0))
    local reservedCount = 0
    local now = finiteOr(tonumber(snap.time), (runtime and runtime.adapter and runtime.adapter.getTime()) or 0)
    if dir and dir.getReservedCount then
        reservedCount = math.max(0, finiteOr(tonumber(dir:getReservedCount(now)), 0))
    end

    local def = runtime and runtime.manager and runtime.manager.active and runtime.manager.active.definition or nil
    local runCfg = runtime and runtime.runState and runtime.modules and runtime.modules.Run and runtime.modules.Run.config or nil
    local cap = math.max(1, finiteOr(tonumber((def and def.cap) or (runCfg and runCfg.cap)), 64))

    local elapsed = math.max(0.0, finiteOr(tonumber(enc.elapsed), 0.0))
    local duration = math.max(1.0, finiteOr(tonumber(enc.duration), 180.0))
    local pacingState = (dir and dir.pacingState) or "OPEN"
    local motif = (dir and dir.motif) or "pressure"
    local stateEnteredAt = (dir and finiteOr(tonumber(dir.stateEnteredAt), now)) or now
    local dwell = math.max(0.0, now - stateEnteredAt)

    return {
        now = now,
        encActive = enc.active == true,
        evacuationOpen = enc.evacuationOpen == true,
        pacingState = pacingState,
        motif = motif,
        intensity = intensity,
        effectiveIntensity = effectiveIntensity,
        upcomingThreat = upcomingThreat,
        teamReserve = teamReserve,
        avgHeroHp = avgHeroHp,
        minHeroHp = minHeroHp,
        aliveHeroes = aliveHeroes,
        overloadedCount = overloadedCount,
        enemyCount = enemyCount,
        pendingCount = pendingCount,
        reservedCount = reservedCount,
        cap = cap,
        elapsed = elapsed,
        duration = duration,
        dwell = dwell,
    }
end

local function pushRecentMotif(self, motif)
    local key = Bridge.MOTIF_TO_IDX[motif] and motif or "pressure"
    self.recentMotifs[#self.recentMotifs + 1] = key
    if #self.recentMotifs > Bridge.MOTIF_WINDOW then
        table.remove(self.recentMotifs, 1)
    end
end

local function distinctMotifCount(list)
    local seen = {}
    local n = 0
    for i = 1, #list do
        local m = list[i]
        if m and not seen[m] then
            seen[m] = true
            n = n + 1
        end
    end
    return n
end

local function countWindowMotifs(list)
    local counts = {}
    for i = 1, #list do
        local m = list[i]
        counts[m] = (counts[m] or 0) + 1
    end
    return counts
end

function Bridge.new(opts)
    opts = opts or {}
    local mode = tostring(opts.mode or "baseline")
    assert(mode == "baseline" or mode == "external" or mode == "lua_policy",
        "Invalid DirectorPolicyBridge mode: " .. mode)
    local self = setmetatable({
        mode = mode,
        policyPath = opts.policyPath,
        decisionCadence = finiteOr(tonumber(opts.decisionCadence), Bridge.DECISION_CADENCE),
        policy = nil,
        policyLoaded = false,
        policyLoadCount = 0,
        _policyCache = {},
        _attached = false,
        _runtime = nil,
        _origOnTick = nil,
        _origQueueGroup = nil,
        _wrappedDir = nil,
        _wrappedMgr = nil,
        respitePaused = false,
        respitePauseUntil = -1,
        respitePausedRequests = 0,
        lastAction = 5,
        lastForcedAction = nil,
        runtimeErrors = 0,
        capViolations = 0,
        illegalActionFallbacks = 0,
    }, Bridge)
    self:_resetEpisodeCounters()
    if mode == "lua_policy" and self.policyPath then
        self:_ensurePolicyLoaded(self.policyPath)
    end
    return self
end

function Bridge:_resetEpisodeCounters()
    self.steps = 0
    self.episodeReturn = 0.0
    self.sumTensionArc = 0.0
    self.sumTensionArcNorm = 0.0
    self.sumRespiteFairness = 0.0
    self.sumRespiteFairnessNorm = 0.0
    self.sumMotifVariety = 0.0
    self.sumUnfairWipe = 0.0
    self.sumCloseCall = 0.0
    self.closeCallSteps = 0
    self.multiDeathEvents = 0
    self.teamWiped = false
    self.respitePaused = false
    self.respitePauseUntil = -1
    self.respitePausedRequests = 0
    self.capViolations = 0
    self.illegalActionFallbacks = 0
    self.prevDeaths = 0
    self.prevIntensity = 0.0
    self.prevPacingState = "OPEN"
    self.prevMotif = "pressure"
    self.stateDwellSteps = 0
    self.stateTransitions = 0
    self.motifSwitches = 0
    self.intensitySum = 0.0
    self.intensityMin = 1.0
    self.intensityMax = 0.0
    self.recentMotifs = {}
    self.episodeMotifCounts = {}
    self.stateCounts = {}
    self.actionCounts = {}
    for a = 0, Bridge.ACT_DIM - 1 do self.actionCounts[a] = 0 end
    for i = 1, #Bridge.MOTIF_ORDER do self.episodeMotifCounts[Bridge.MOTIF_ORDER[i]] = 0 end
    for i = 1, #Bridge.STATE_ORDER do self.stateCounts[Bridge.STATE_ORDER[i]] = 0 end
    self.stateCounts.OTHER = 0
    self.lastAction = 5
    self.lastForcedAction = nil
end

function Bridge:_ensurePolicyLoaded(path)
    assert(type(path) == "string" and #path > 0, "lua_policy mode requires policyPath")
    local key = path:gsub("\\", "/")
    local cached = self._policyCache[key]
    if cached then
        self.policy = cached
        self.policyPath = key
        self.policyLoaded = true
        return cached
    end
    local mod = loadLuaPolicyModule(key)
    self._policyCache[key] = mod
    self.policy = mod
    self.policyPath = key
    self.policyLoaded = true
    self.policyLoadCount = self.policyLoadCount + 1
    return mod
end

function Bridge:setMode(mode, policyPath)
    local m = tostring(mode or self.mode)
    assert(m == "baseline" or m == "external" or m == "lua_policy",
        "Invalid DirectorPolicyBridge mode: " .. m)
    self.mode = m
    if policyPath ~= nil and policyPath ~= "" then
        self.policyPath = policyPath
    end
    if self.mode == "lua_policy" then
        self:_ensurePolicyLoaded(self.policyPath)
    end
end

function Bridge:attach(runtime, opts)
    assert(runtime ~= nil, "DirectorPolicyBridge:attach requires runtime")
    if self._attached and self._runtime == runtime then
        if opts and (opts.mode or opts.policyPath) then
            self:setMode(opts.mode, opts.policyPath)
        end
        self:resetEpisode(runtime)
        return self
    end
    if self._attached then
        self:detach()
    end
    if opts and (opts.mode or opts.policyPath) then
        self:setMode(opts.mode, opts.policyPath)
    end

    self._runtime = runtime
    local dir = runtime.aiDirector
    local mgr = runtime.manager
    local bridge = self

    -- Wrap aiDirector:onTick non-invasively to observe/count errors without altering unmodified behavior
    if dir and type(dir.onTick) == "function" then
        self._wrappedDir = dir
        self._origOnTick = dir.onTick
        dir.onTick = function(dSelf, ctx, world, dt)
            local ok, res = pcall(bridge._origOnTick, dSelf, ctx, world, dt)
            if not ok then
                bridge.runtimeErrors = bridge.runtimeErrors + 1
                error(res, 0)
            end
            return res
        end
    end

    -- Wrap manager:queueGroup to enforce reinforcement pause during BREATHER_RESPITE
    -- and verify active + reserved <= cap invariant (never uses bypassLimits).
    if mgr and type(mgr.queueGroup) == "function" then
        self._wrappedMgr = mgr
        self._origQueueGroup = mgr.queueGroup
        mgr.queueGroup = function(mSelf, spec)
            local now = (runtime.adapter and runtime.adapter.getTime()) or 0
            local inRespite = (bridge.mode ~= "baseline")
                and bridge.respitePaused
                and now < (bridge.respitePauseUntil or -1)
            local cat = spec and spec.category or ""
            local wIdx = tonumber(spec and spec.waveIndex) or 0
            if inRespite and cat ~= "boss" and wIdx > 0 then
                bridge.respitePausedRequests = bridge.respitePausedRequests + 1
                return 0, "respite_paused"
            end
            local ok, a, b = pcall(bridge._origQueueGroup, mSelf, spec)
            if not ok then
                bridge.runtimeErrors = bridge.runtimeErrors + 1
                error(a, 0)
            end
            return a, b
        end
    end

    self._attached = true
    self:resetEpisode(runtime)
    return self
end

function Bridge:detach()
    if self._wrappedDir and self._origOnTick then
        self._wrappedDir.onTick = self._origOnTick
    end
    if self._wrappedMgr and self._origQueueGroup then
        self._wrappedMgr.queueGroup = self._origQueueGroup
    end
    self._wrappedDir = nil
    self._origOnTick = nil
    self._wrappedMgr = nil
    self._origQueueGroup = nil
    self._runtime = nil
    self._attached = false
    self.respitePaused = false
    self.respitePauseUntil = -1
end

function Bridge:resetEpisode(runtime)
    runtime = runtime or self._runtime
    self:_resetEpisodeCounters()
    self.runtimeErrors = 0
    if runtime and runtime.aiDirector then
        -- Ensure no leftover override carries across episodes
        if runtime.aiDirector.forcePacingState then runtime.aiDirector:forcePacingState(nil) end
        if runtime.aiDirector.forceMotif then runtime.aiDirector:forceMotif(nil) end
        local info = deriveContext(self, runtime, true)
        self.prevDeaths = runtime.heroDeaths or 0
        self.prevIntensity = info.effectiveIntensity
        self.prevPacingState = info.pacingState
        self.prevMotif = info.motif
        pushRecentMotif(self, info.motif)
    end
end

function Bridge:buildObsAndMask(runtime, forceSnap)
    runtime = runtime or self._runtime
    local info = deriveContext(self, runtime, forceSnap)
    local obs = {}
    for i = 1, Bridge.OBS_DIM do obs[i] = 0.0 end

    -- [1..6] pacingState one-hot (OPEN, RISE, CREST, DRAIN, SPACE, OTHER)
    local sIdx = Bridge.STATE_TO_IDX[info.pacingState] or 6
    obs[sIdx] = 1.0

    -- [7..11] motif one-hot (pressure, crisis, cooperation, triumph, respite)
    local mIdx = Bridge.MOTIF_TO_IDX[info.motif] or 1
    obs[6 + mIdx] = 1.0

    -- [12..15] Director telemetry signals
    obs[12] = clamp(info.intensity, 0.0, 1.0)
    obs[13] = clamp(info.effectiveIntensity, 0.0, 1.0)
    obs[14] = clamp(info.upcomingThreat, 0.0, 1.0)
    obs[15] = clamp(info.teamReserve, 0.0, 1.0)

    -- [16..19] Hero status signals
    obs[16] = clamp(info.avgHeroHp, 0.0, 1.0)
    obs[17] = clamp(info.minHeroHp, 0.0, 1.0)
    obs[18] = clamp(info.aliveHeroes / 4.0, 0.0, 1.0)
    obs[19] = clamp(info.overloadedCount / 4.0, 0.0, 1.0)

    -- [20..24] Load & pacing history signals
    obs[20] = clamp(info.enemyCount / 32.0, 0.0, 2.0)
    obs[21] = clamp(info.pendingCount / 16.0, 0.0, 2.0)
    obs[22] = clamp(info.elapsed / info.duration, 0.0, 2.0)
    obs[23] = clamp(info.dwell / 20.0, 0.0, 2.0)
    obs[24] = clamp(distinctMotifCount(self.recentMotifs) / 5.0, 0.0, 1.0)

    for i = 1, Bridge.OBS_DIM do
        obs[i] = round6(clamp(obs[i], -2.0, 2.0))
    end

    local mask
    if (not info.encActive) or info.evacuationOpen
        or info.pacingState == "EVAC" or info.pacingState == "DONE" then
        mask = { 0, 0, 0, 0, 0, 1 }
    else
        local canCrest = (info.teamReserve >= Bridge.CREST_MIN_RESERVE
            and info.aliveHeroes >= Bridge.CREST_MIN_ALIVE) and 1 or 0
        mask = { 1, canCrest, 1, 1, 1, 1 }
    end

    return obs, mask, info
end

function Bridge:selectLuaAction(obs, mask)
    if not self.policyLoaded or not self.policy then
        self:_ensurePolicyLoaded(self.policyPath)
    end
    local act0 = self.policy.act(obs, mask)
    local a = tonumber(act0)
    if not isFinite(a) then
        self.illegalActionFallbacks = self.illegalActionFallbacks + 1
        return 5
    end
    a = math.floor(a + 0.5)
    if a < 0 or a >= Bridge.ACT_DIM then
        self.illegalActionFallbacks = self.illegalActionFallbacks + 1
        return 5
    end
    if mask and (mask[a + 1] == 0 or mask[a + 1] == false) then
        self.illegalActionFallbacks = self.illegalActionFallbacks + 1
        return 5
    end
    return a
end

function Bridge:applyAction(runtime, actionId, nowOverride, precomputedMask)
    runtime = runtime or self._runtime
    local dir = runtime and runtime.aiDirector or nil
    if not dir then return 5 end

    local now = finiteOr(tonumber(nowOverride),
        (runtime.adapter and runtime.adapter.getTime()) or 0)

    if self.mode == "baseline" then
        self.respitePaused = false
        self.respitePauseUntil = -1
        self.lastAction = 5
        self.lastForcedAction = nil
        return 5
    end

    local mask = precomputedMask
    if not mask then
        local _, m = self:buildObsAndMask(runtime, false)
        mask = m
    end

    local a = tonumber(actionId)
    if not isFinite(a) then
        self.illegalActionFallbacks = self.illegalActionFallbacks + 1
        a = 5
    else
        a = math.floor(a + 0.5)
        if a < 0 or a >= Bridge.ACT_DIM or (mask and (mask[a + 1] == 0 or mask[a + 1] == false)) then
            self.illegalActionFallbacks = self.illegalActionFallbacks + 1
            a = 5
        end
    end

    local spec = Bridge.ACTION_SPECS[a]
    if spec.defer then
        dir:forcePacingState(nil)
        dir:forceMotif(nil)
        self.respitePaused = false
        self.respitePauseUntil = -1
        self.lastForcedAction = nil
    else
        -- Preserve stateEnteredAt when staying in the same pacingState so dwell reflects real time
        if dir.pacingState ~= spec.state or (dir.overrides and dir.overrides.pacingState ~= spec.state) then
            local prevState = dir.pacingState
            dir:forcePacingState(spec.state, now)
            if prevState ~= spec.state then
                dir.lastTransitionAt = now
            end
        end
        if dir.motif ~= spec.motif or (dir.overrides and dir.overrides.motif ~= spec.motif) then
            local prevMotif = dir.motif
            dir:forceMotif(spec.motif)
            if prevMotif ~= spec.motif then
                dir.motifHistory = dir.motifHistory or {}
                dir.motifHistory[#dir.motifHistory + 1] = spec.motif
                if #dir.motifHistory > 5 then
                    table.remove(dir.motifHistory, 1)
                end
            end
        end
        if spec.respite then
            self.respitePaused = true
            self.respitePauseUntil = now + self.decisionCadence + 0.05
        else
            self.respitePaused = false
            self.respitePauseUntil = -1
        end
        self.lastForcedAction = a
    end

    self.lastAction = a
    return a
end

function Bridge:stepRewardAndObserve(runtime, actionTaken)
    runtime = runtime or self._runtime
    local obs, mask, info = self:buildObsAndMask(runtime, true)
    local act = (self.mode == "baseline") and 5 or (tonumber(actionTaken) or self.lastAction or 5)
    if act < 0 or act >= Bridge.ACT_DIM then act = 5 end

    -- Track cap invariant (active + pending + reserved <= cap)
    if (info.enemyCount + info.pendingCount + info.reservedCount) > info.cap then
        self.capViolations = self.capViolations + 1
    end

    -- Track transitions & dwell
    local curState = info.pacingState
    local curMotif = info.motif
    if curState == self.prevPacingState then
        self.stateDwellSteps = self.stateDwellSteps + 1
    else
        self.stateTransitions = self.stateTransitions + 1
        self.stateDwellSteps = 1
    end
    if curMotif ~= self.prevMotif then
        self.motifSwitches = self.motifSwitches + 1
    end

    -- Update rolling motif window & episode distributions
    local motifKey = Bridge.MOTIF_TO_IDX[curMotif] and curMotif or "pressure"
    pushRecentMotif(self, motifKey)
    self.episodeMotifCounts[motifKey] = (self.episodeMotifCounts[motifKey] or 0) + 1
    local stateKey = Bridge.STATE_TO_IDX[curState] and curState or "OTHER"
    self.stateCounts[stateKey] = (self.stateCounts[stateKey] or 0) + 1
    self.actionCounts[act] = (self.actionCounts[act] or 0) + 1

    local I = info.effectiveIntensity
    self.intensitySum = self.intensitySum + I
    if I < self.intensityMin then self.intensityMin = I end
    if I > self.intensityMax then self.intensityMax = I end

    -- 1. r_tension_arc in [-1, 1]
    local band = TENSION_BANDS[curState] or TENSION_BANDS.RISE
    local mid = 0.5 * (band.lo + band.hi)
    local half = math.max(0.05, 0.5 * (band.hi - band.lo))
    local bandScore
    if I >= band.lo and I <= band.hi then
        local norm = (I - mid) / half
        bandScore = 1.0 - 0.2 * norm * norm
    else
        local dist = (I < band.lo) and (band.lo - I) or (I - band.hi)
        bandScore = math.max(-1.0, 0.8 - 4.0 * dist)
    end
    local needRespite = (info.avgHeroHp < 0.60) or (info.overloadedCount >= 2)
    -- Don't harshly penalize granting a breather while intensity is still decaying down from peak
    if curState == "SPACE" and needRespite and bandScore < 0 then
        bandScore = bandScore * 0.25
        if I < self.prevIntensity then
            bandScore = bandScore + 0.15
        end
    end
    if I < 0.12 then
        bandScore = bandScore - 0.55
    elseif I > 0.90 then
        bandScore = bandScore - 0.75
    end
    -- Mild stagnation penalty if camping the same pacing state > 8s (4 steps)
    if self.stateDwellSteps > 4 then
        bandScore = bandScore - 0.12 * math.min(4, self.stateDwellSteps - 4)
    end
    local rTension = clamp(bandScore, -1.0, 1.0)

    -- 2. r_respite_fairness in [-1, 1]
    local isRespite = (curState == "SPACE")
    local rRespite
    if isRespite then
        if needRespite then
            rRespite = 1.0
        elseif info.avgHeroHp > 0.85 and info.overloadedCount == 0 then
            rRespite = -1.0
        elseif info.avgHeroHp <= 0.72 then
            rRespite = 0.35
        else
            rRespite = -0.20
        end
    else
        if info.overloadedCount >= 2 and info.avgHeroHp < 0.50 then
            rRespite = -0.65
        elseif info.avgHeroHp < 0.60 then
            rRespite = -0.35
        elseif info.avgHeroHp > 0.80 and I >= 0.30 then
            rRespite = 0.25
        else
            rRespite = 0.0
        end
    end

    -- 3. r_motif_variety in [-1, 1]
    local wCounts = countWindowMotifs(self.recentMotifs)
    local hWin = normalizedEntropy(wCounts, #self.recentMotifs)
    local nWin = #self.recentMotifs
    local novelty
    if nWin >= 3 and self.recentMotifs[nWin] == self.recentMotifs[nWin - 1]
        and self.recentMotifs[nWin] == self.recentMotifs[nWin - 2] then
        novelty = -0.55
    elseif nWin >= 2 and self.recentMotifs[nWin] == self.recentMotifs[nWin - 1] then
        novelty = -0.15
    else
        novelty = 0.35
    end
    local rMotif = clamp(0.65 * (2.0 * hWin - 0.8) + 0.35 * (novelty / 0.55), -1.0, 1.0)

    -- 4. r_unfair_wipe in [0, 1] (subtracted via weight -0.30)
    local curDeaths = runtime and runtime.heroDeaths or 0
    local deathsThisStep = math.max(0, curDeaths - self.prevDeaths)
    local rWipe = 0.0
    if info.aliveHeroes == 0 then
        rWipe = 1.0
        self.teamWiped = true
    elseif deathsThisStep >= 2 then
        rWipe = 0.85
        self.multiDeathEvents = self.multiDeathEvents + 1
    elseif deathsThisStep == 1 then
        rWipe = 0.40
    elseif info.minHeroHp < 0.12 and info.overloadedCount >= 2 then
        rWipe = 0.15
    end

    -- 5. r_close_call in {0, 1}
    local isCloseCall = (info.aliveHeroes >= 3 and info.minHeroHp >= 0.20 and info.minHeroHp <= 0.55)
    local rClose = isCloseCall and 1.0 or 0.0
    if isCloseCall then
        self.closeCallSteps = self.closeCallSteps + 1
    end

    local w = Bridge.REWARD_WEIGHTS
    local reward = w.tension_arc * rTension
        + w.respite_fairness * rRespite
        + w.motif_variety * rMotif
        + w.unfair_wipe * rWipe
        + w.close_call * rClose

    -- Update accumulators
    self.steps = self.steps + 1
    self.episodeReturn = self.episodeReturn + reward
    self.sumTensionArc = self.sumTensionArc + rTension
    self.sumTensionArcNorm = self.sumTensionArcNorm + 0.5 * (rTension + 1.0)
    self.sumRespiteFairness = self.sumRespiteFairness + rRespite
    self.sumRespiteFairnessNorm = self.sumRespiteFairnessNorm + 0.5 * (rRespite + 1.0)
    self.sumMotifVariety = self.sumMotifVariety + rMotif
    self.sumUnfairWipe = self.sumUnfairWipe + rWipe
    self.sumCloseCall = self.sumCloseCall + rClose

    self.prevDeaths = curDeaths
    self.prevIntensity = I
    self.prevPacingState = curState
    self.prevMotif = curMotif

    -- Refresh obs[24] after pushing current step's motif so next decision sees updated diversity
    obs[24] = round6(clamp(distinctMotifCount(self.recentMotifs) / 5.0, 0.0, 1.0))

    local parts = {
        r_tension_arc = round6(rTension),
        r_respite_fairness = round6(rRespite),
        r_motif_variety = round6(rMotif),
        r_unfair_wipe = round6(rWipe),
        r_close_call = round6(rClose),
        intensity = round6(I),
        avg_hero_hp = round6(info.avgHeroHp),
        min_hero_hp = round6(info.minHeroHp),
        alive_heroes = info.aliveHeroes,
        overloaded_count = info.overloadedCount,
        pacing_state = curState,
        motif = curMotif,
    }

    return obs, mask, round6(reward), parts, info
end

function Bridge:getEpisodeMetrics(runtime)
    local n = math.max(1, self.steps)
    local denom = (self.steps > 0) and self.steps or 1
    local adapterErrs = 0
    if runtime and runtime.adapter and runtime.adapter.getStats then
        adapterErrs = runtime.adapter.getStats().runtimeErrors or 0
    end
    local actDist = {}
    local actTotal = 0
    for a = 0, Bridge.ACT_DIM - 1 do
        local c = self.actionCounts[a] or 0
        actDist[tostring(a)] = c
        actTotal = actTotal + c
    end
    local stateDist = {}
    for k, v in pairs(self.stateCounts) do
        stateDist[k] = v
    end
    local motifDist = {}
    for k, v in pairs(self.episodeMotifCounts) do
        motifDist[k] = v
    end
    local motifEntropy = normalizedEntropy(self.episodeMotifCounts, self.steps)
    local unfairWipe = (self.teamWiped or self.multiDeathEvents > 0) and 1.0 or 0.0

    return {
        mode = self.mode,
        policy_loaded = self.policyLoaded,
        policy_load_count = self.policyLoadCount,
        steps = self.steps,
        episode_return = round6(self.episodeReturn),
        drama_score = round6(self.episodeReturn / denom),
        tension_arc_score = round6(self.sumTensionArcNorm / denom),
        raw_tension_arc = round6(self.sumTensionArc / denom),
        respite_fairness = round6(self.sumRespiteFairnessNorm / denom),
        raw_respite_fairness = round6(self.sumRespiteFairness / denom),
        motif_variety_score = round6(0.5 * (self.sumMotifVariety / denom + 1.0)),
        motif_entropy = round6(motifEntropy),
        close_call_rate = round6(self.closeCallSteps / denom),
        unfair_wipe_rate = round6(unfairWipe),
        multi_death_events = self.multiDeathEvents,
        team_wiped = self.teamWiped,
        intensity_mean = round6(self.intensitySum / n),
        intensity_min = round6(self.steps > 0 and self.intensityMin or 0.0),
        intensity_max = round6(self.intensityMax),
        state_transitions = self.stateTransitions,
        motif_switches = self.motifSwitches,
        respite_paused_requests = self.respitePausedRequests,
        cap_violations = self.capViolations,
        illegal_action_fallbacks = self.illegalActionFallbacks,
        action_distribution = actDist,
        action_total = actTotal,
        state_distribution = stateDist,
        motif_distribution = motifDist,
        runtime_errors = self.runtimeErrors + adapterErrs,
    }
end

return Bridge
