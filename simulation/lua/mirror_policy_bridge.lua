-- MirrorCopies Style-Conditioned Imitation Policy Bridge (Winter Coop Simulation Lab — Stage 6A-2)
-- Frozen contract: simulation/docs/STAGE6_CONTRACT.md (Track 6A-2)
-- Non-invasively hooks real Mirror.scoreActions (winter/ai/mirror_copies.lua) without editing winter/.
--   - OBS_DIM = 32 (16 combat context + 16 observed PlayerProfiler style features, bounded [-2, 2])
--   - ACT_DIM = 8 (exact Profiler.ACTIONS with strict legality mask matching Mirror.scoreActions)
--   - Modes: "baseline" (unmodified Mirror.scoreActions) | "lua_policy" (exported_mirror_policy.lua)

local Profiler = require("winter.ai.player_profiler")

local Bridge = {}
Bridge.__index = Bridge

Bridge.OBS_DIM = 32
Bridge.ACT_DIM = 8
Bridge.OBS_MIN = -2.0
Bridge.OBS_MAX = 2.0
Bridge.DEFAULT_TEMPERATURE = 0.85
Bridge.SUPPORTED_HEROES = {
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

Bridge.ACTIONS = {
    "engage_melee",
    "kite_range",
    "cast_damage",
    "cast_control",
    "cast_defensive",
    "peel_ally",
    "retreat_low_hp",
    "hold_attack",
}

Bridge.ACTION_TO_IDX0 = {}
for i = 1, #Bridge.ACTIONS do
    Bridge.ACTION_TO_IDX0[Bridge.ACTIONS[i]] = i - 1
end

Bridge.TARGET_BIASES = {
    "nearest",
    "lowest_hp",
    "backline",
    "peel_ally",
}

local DEFAULT_SUMMARY = {
    preferredRange = 420,
    retreatHpPct = 30,
    reactionDelay = 0.20,
    targetBias = "nearest",
    totalSamples = 0,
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

local function getEffectiveAttackRange(u)
    if not u then return nil end
    if u.Script_GetAttackRange then
        local okR, r = pcall(u.Script_GetAttackRange, u)
        if okR and isFiniteNum(r) and r > 0 then return r end
    end
    if u.GetAttackRange then
        local okR, r = pcall(u.GetAttackRange, u)
        if okR and isFiniteNum(r) and r > 0 then return r end
    end
    if u.IsRangedAttacker then
        local okA, isR = pcall(u.IsRangedAttacker, u)
        if okA then return isR and 550 or 150 end
    end
    return nil
end

local function derivePreferredRange(copyState, summary)
    if summary and summary.syntheticId and isFiniteNum(summary.preferredRange) then
        return summary.preferredRange
    end
    if summary and isFiniteNum(summary.preferredRange) and summary.preferredRange ~= 420 then
        return summary.preferredRange
    end
    local atkR = getEffectiveAttackRange(copyState and copyState.entity)
    if atkR then
        if atkR <= 300 then return math.max(150, atkR) end
        return math.min(680, math.max(420, atkR - 60))
    end
    return (summary and isFiniteNum(summary.preferredRange)) and summary.preferredRange or 420
end

local function computeBoardBoost(copyState, teamBoard, now)
    local boost = {
        peel_ally = 0.0,
        cast_damage = 0.0,
        cast_control = 0.0,
    }
    if type(teamBoard) ~= "table" then return boost end
    local seenReq = {}
    local myId = copyState and copyState.id
    for i = 1, #teamBoard do
        local req = teamBoard[i]
        if req and (req.expiresAt or 0) > now and req.fromId ~= myId and req.kind then
            local byKind = seenReq[req.kind]
            if not byKind then
                byKind = {}
                seenReq[req.kind] = byKind
            end
            local senderKey = (req.fromId ~= nil) and req.fromId or "__anon"
            if not byKind[senderKey] then
                byKind[senderKey] = true
                if req.kind == "peel_request" then
                    boost.peel_ally = boost.peel_ally + 1.0
                elseif req.kind == "focus_target" then
                    boost.cast_damage = boost.cast_damage + 0.8
                elseif req.kind == "combo_setup" then
                    boost.cast_control = boost.cast_control + 0.9
                end
            end
        end
    end
    return boost
end

local function getHpPctSafe(copyState)
    if copyState and isFiniteNum(copyState.hpPct) then
        return clamp(copyState.hpPct, 0, 100)
    end
    local u = copyState and copyState.entity
    if u then
        if u.GetHealthPercent then
            local ok, v = pcall(u.GetHealthPercent, u)
            if ok and isFiniteNum(v) then return clamp(v, 0, 100) end
        end
        if u.GetHealth and u.GetMaxHealth then
            local okH, hp = pcall(u.GetHealth, u)
            local okM, mx = pcall(u.GetMaxHealth, u)
            if okH and okM and isFiniteNum(hp) and isFiniteNum(mx) and mx > 0 then
                return clamp((hp / mx) * 100.0, 0, 100)
            end
        end
    end
    return 100.0
end

local function getManaPctSafe(copyState)
    if copyState and isFiniteNum(copyState.manaPct) then
        return clamp(copyState.manaPct, 0, 100)
    end
    local u = copyState and copyState.entity
    if u then
        if u.GetMana and u.GetMaxMana then
            local okM, mana = pcall(u.GetMana, u)
            local okMx, mx = pcall(u.GetMaxMana, u)
            if okM and okMx and isFiniteNum(mana) and isFiniteNum(mx) and mx > 0 then
                return clamp((mana / mx) * 100.0, 0, 100)
            end
        end
        if u.GetManaPercent then
            local ok, v = pcall(u.GetManaPercent, u)
            if ok and isFiniteNum(v) then return clamp(v, 0, 100) end
        end
    end
    return 100.0
end

--- Compute the exact 32-D bounded observation and 8-D legality mask matching Mirror.scoreActions.
-- Returns: obs (table[1..32]), mask (table[1..8] of 0/1), legal (dict), info (metadata table)
function Bridge.buildObservation(copyState, worldCtx, profiler, teamBoard)
    copyState = copyState or {}
    worldCtx = worldCtx or {}
    profiler = profiler or Profiler.shared

    local pid = copyState.profilePlayerId
    local hpPct = getHpPctSafe(copyState)
    local manaPct = getManaPctSafe(copyState)
    local clustered = worldCtx.clustered == true
    local coarseCtx = (hpPct < 35) and "low_hp" or (clustered and "clustered" or "duel")
    local dist = profiler:getActionDistribution(pid, coarseCtx, "std") or {}
    local summary = profiler:getSummary(pid) or {
        preferredRange = DEFAULT_SUMMARY.preferredRange,
        retreatHpPct = DEFAULT_SUMMARY.retreatHpPct,
        reactionDelay = DEFAULT_SUMMARY.reactionDelay,
        targetBias = DEFAULT_SUMMARY.targetBias,
        totalSamples = DEFAULT_SUMMARY.totalSamples,
    }
    local retreatHpPct = finiteOr(summary.retreatHpPct, DEFAULT_SUMMARY.retreatHpPct)
    local reactionDelay = finiteOr(summary.reactionDelay, DEFAULT_SUMMARY.reactionDelay)
    local totalSamples = math.max(0, finiteOr(summary.totalSamples, 0))
    local targetBias = summary.targetBias or "nearest"
    local prefRange = derivePreferredRange(copyState, summary)

    local targetDist = finiteOr(worldCtx.targetDist, 450.0)
    local allyUnderFire = worldCtx.allyUnderFire == true
    local hasDamageReady = worldCtx.hasDamageReady ~= false
    local hasControlReady = worldCtx.hasControlReady ~= false
    local hasDefensiveReady = worldCtx.hasDefensiveReady == true
    local hasAllyDefReady = worldCtx.hasAllyDefensiveReady == true
    local canPeel = hasControlReady or hasAllyDefReady
    if worldCtx.hasControlReady == nil and worldCtx.hasAllyDefensiveReady == nil then
        canPeel = hasDefensiveReady
    end

    local now = finiteOr(worldCtx.time, 0.0)
    local boardBoost = computeBoardBoost(copyState, teamBoard, now)

    local atkR = getEffectiveAttackRange(copyState.entity)
    local isRanged = false
    if copyState.isRanged ~= nil then
        isRanged = copyState.isRanged == true
    elseif atkR ~= nil then
        isRanged = atkR > 300
    elseif copyState.entity and copyState.entity.IsRangedAttacker then
        local okR, r = pcall(copyState.entity.IsRangedAttacker, copyState.entity)
        isRanged = okR and r == true
    else
        isRanged = prefRange > 300
    end

    local legal = {
        engage_melee = true,
        kite_range = true,
        cast_damage = hasDamageReady,
        cast_control = hasControlReady,
        cast_defensive = hasDefensiveReady,
        peel_ally = allyUnderFire and canPeel,
        retreat_low_hp = hpPct <= (retreatHpPct + 20.0),
        hold_attack = true,
    }

    local mask = {}
    for i = 1, Bridge.ACT_DIM do
        local a = Bridge.ACTIONS[i]
        mask[i] = legal[a] and 1 or 0
    end

    local obs = {
        -- Combat context [1..16]
        clamp(hpPct / 100.0, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp(manaPct / 100.0, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp(targetDist / 1200.0, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp(prefRange / 800.0, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp((targetDist - prefRange) / 600.0, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp((hpPct - retreatHpPct) / 100.0, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clustered and 1.0 or 0.0,
        allyUnderFire and 1.0 or 0.0,
        hasDamageReady and 1.0 or 0.0,
        hasControlReady and 1.0 or 0.0,
        hasDefensiveReady and 1.0 or 0.0,
        hasAllyDefReady and 1.0 or 0.0,
        clamp(boardBoost.peel_ally, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp(boardBoost.cast_damage, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp(boardBoost.cast_control, Bridge.OBS_MIN, Bridge.OBS_MAX),
        isRanged and 1.0 or 0.0,
        -- Observed PlayerProfiler style profile [17..32]
        0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        clamp(finiteOr(summary.preferredRange, prefRange) / 800.0, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp(retreatHpPct / 100.0, Bridge.OBS_MIN, Bridge.OBS_MAX),
        clamp(reactionDelay / 0.5, Bridge.OBS_MIN, Bridge.OBS_MAX),
        (targetBias == "nearest") and 1.0 or 0.0,
        (targetBias == "lowest_hp") and 1.0 or 0.0,
        (targetBias == "backline") and 1.0 or 0.0,
        (targetBias == "peel_ally") and 1.0 or 0.0,
        clamp(math.min(1.0, totalSamples / 60.0), Bridge.OBS_MIN, Bridge.OBS_MAX),
    }

    for i = 1, Bridge.ACT_DIM do
        local a = Bridge.ACTIONS[i]
        obs[16 + i] = clamp(finiteOr(dist[a], 0.0), Bridge.OBS_MIN, Bridge.OBS_MAX)
    end

    local info = {
        coarseCtx = coarseCtx,
        prefRange = prefRange,
        retreatHpPct = retreatHpPct,
        reactionDelay = reactionDelay,
        targetBias = targetBias,
        totalSamples = totalSamples,
        targetDist = targetDist,
        hpPct = hpPct,
        manaPct = manaPct,
        clustered = clustered,
        allyUnderFire = allyUnderFire,
        isRanged = isRanged,
        boardBoost = boardBoost,
        dist = dist,
        summary = summary,
        legal = legal,
        mask = mask,
    }
    return obs, mask, legal, info
end

function Bridge.softmaxMasked(logits, mask, temp)
    local t = finiteOr(temp, 1.0)
    if t < 1e-3 then t = 1e-3 end
    local invT = 1.0 / t
    local maxVal = -1e30
    for i = 1, Bridge.ACT_DIM do
        local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
        if ok then
            local v = finiteOr(logits and logits[i], -1e9)
            if v > maxVal then maxVal = v end
        end
    end
    local probs = {}
    local sumExp = 0.0
    for i = 1, Bridge.ACT_DIM do
        local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
        if ok then
            local v = finiteOr(logits and logits[i], -1e9)
            local e = math.exp(clamp((v - maxVal) * invT, -60.0, 0.0))
            probs[i] = e
            sumExp = sumExp + e
        else
            probs[i] = 0.0
        end
    end
    if sumExp > 0 then
        for i = 1, Bridge.ACT_DIM do
            probs[i] = probs[i] / sumExp
        end
    else
        local legalCnt = 0
        for i = 1, Bridge.ACT_DIM do
            local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
            if ok then legalCnt = legalCnt + 1 end
        end
        local u = (legalCnt > 0) and (1.0 / legalCnt) or (1.0 / Bridge.ACT_DIM)
        for i = 1, Bridge.ACT_DIM do
            local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
            probs[i] = (legalCnt == 0 or ok) and u or 0.0
        end
    end
    return probs
end

function Bridge.sampleFromProbs(probs, mask, rngU)
    local u = clamp(finiteOr(rngU, 0.5), 0.0, 1.0 - 1e-12)
    local acc = 0.0
    local lastLegalIdx1 = nil
    for i = 1, Bridge.ACT_DIM do
        local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
        if ok then
            local p = math.max(0.0, finiteOr(probs and probs[i], 0.0))
            if p > 0.0 then
                lastLegalIdx1 = i
                acc = acc + p
                if u < acc then
                    return i - 1
                end
            end
        end
    end
    if lastLegalIdx1 ~= nil then
        return lastLegalIdx1 - 1
    end
    for i = Bridge.ACT_DIM, 1, -1 do
        local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
        if ok then return i - 1 end
    end
    return 7 -- hold_attack safety fallback
end

function Bridge.maskAndNormalizeDist(rawDist, mask)
    local arr = {}
    local sum = 0.0
    for i = 1, Bridge.ACT_DIM do
        local a = Bridge.ACTIONS[i]
        local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
        local v = 0.0
        if ok then
            if rawDist then
                v = finiteOr(rawDist[a] ~= nil and rawDist[a] or rawDist[i], 0.0)
            end
            if v < 0.0 then v = 0.0 end
        end
        arr[i] = v
        sum = sum + v
    end
    if sum <= 0.0 then
        local legalCnt = 0
        for i = 1, Bridge.ACT_DIM do
            local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
            if ok then legalCnt = legalCnt + 1 end
        end
        local u = (legalCnt > 0) and (1.0 / legalCnt) or (1.0 / Bridge.ACT_DIM)
        for i = 1, Bridge.ACT_DIM do
            local ok = (mask == nil) or (mask[i] == true) or (type(mask[i]) == "number" and mask[i] > 0.5)
            arr[i] = (legalCnt == 0 or ok) and u or 0.0
        end
    else
        for i = 1, Bridge.ACT_DIM do
            arr[i] = arr[i] / sum
        end
    end
    return arr
end

function Bridge.normalizeCounts(counts)
    local out = {}
    local total = 0.0
    for i = 1, Bridge.ACT_DIM do
        local a = Bridge.ACTIONS[i]
        local c = 0.0
        if counts then
            c = finiteOr(counts[a] ~= nil and counts[a] or counts[i], 0.0)
        end
        if c < 0.0 then c = 0.0 end
        out[a] = c
        total = total + c
    end
    if total > 0.0 then
        for i = 1, Bridge.ACT_DIM do
            local a = Bridge.ACTIONS[i]
            out[a] = out[a] / total
        end
    end
    return out, total
end

function Bridge.distArrayToMap(arr)
    local out = {}
    for i = 1, Bridge.ACT_DIM do
        out[Bridge.ACTIONS[i]] = finiteOr(arr and arr[i], 0.0)
    end
    return out
end

function Bridge.actionTVD(distA, distB)
    local sumAbs = 0.0
    for i = 1, Bridge.ACT_DIM do
        local a = Bridge.ACTIONS[i]
        local va = finiteOr((distA and (distA[a] ~= nil and distA[a] or distA[i])) or 0.0, 0.0)
        local vb = finiteOr((distB and (distB[a] ~= nil and distB[a] or distB[i])) or 0.0, 0.0)
        sumAbs = sumAbs + math.abs(va - vb)
    end
    return 0.5 * sumAbs
end

function Bridge.actionCosineSim(distA, distB)
    local dot, normA, normB = 0.0, 0.0, 0.0
    for i = 1, Bridge.ACT_DIM do
        local a = Bridge.ACTIONS[i]
        local va = finiteOr((distA and (distA[a] ~= nil and distA[a] or distA[i])) or 0.0, 0.0)
        local vb = finiteOr((distB and (distB[a] ~= nil and distB[a] or distB[i])) or 0.0, 0.0)
        dot = dot + va * vb
        normA = normA + va * va
        normB = normB + vb * vb
    end
    local denom = math.sqrt(normA) * math.sqrt(normB)
    if denom <= 1e-12 then return 0.0 end
    return clamp(dot / denom, -1.0, 1.0)
end

function Bridge.computePairwiseTVD(styleDistMap)
    local keys = {}
    for k in pairs(styleDistMap or {}) do
        keys[#keys + 1] = k
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local pairwise = {}
    local sum = 0.0
    local cnt = 0
    for i = 1, #keys do
        for j = i + 1, #keys do
            local kA, kB = keys[i], keys[j]
            local tvd = Bridge.actionTVD(styleDistMap[kA], styleDistMap[kB])
            pairwise[tostring(kA) .. "__vs__" .. tostring(kB)] = tvd
            sum = sum + tvd
            cnt = cnt + 1
        end
    end
    return (cnt > 0) and (sum / cnt) or 0.0, pairwise
end

--- Compute behavioral fidelity metrics comparing Mirror Copy live behavior against target profile.
-- mirrorCounts: map[actionName] -> count (or already normalized distribution)
-- targetDist:   map[actionName] -> probability (or array[1..8])
-- distances:    array of observed live targetDist values
-- prefRange:    scalar preferredRange of the copied hero/profile
-- styleDists:   optional map[styleId] -> normalized action distribution for distinguishability TVD
function Bridge.computeBehavioralMetrics(mirrorCounts, targetDist, distances, prefRange, styleDists)
    local mirrorDist, totalCount = Bridge.normalizeCounts(mirrorCounts)
    local normTarget, targetSum = Bridge.normalizeCounts(targetDist)
    local tvd = (totalCount > 0 and targetSum > 0) and Bridge.actionTVD(mirrorDist, normTarget) or 1.0
    local cosSim = (totalCount > 0 and targetSum > 0) and Bridge.actionCosineSim(mirrorDist, normTarget) or 0.0

    local rangeMae = 0.0
    local dCount = (type(distances) == "table") and #distances or 0
    if dCount > 0 and isFiniteNum(prefRange) then
        local errSum = 0.0
        local validCnt = 0
        for i = 1, dCount do
            local d = distances[i]
            if isFiniteNum(d) then
                errSum = errSum + math.abs(d - prefRange)
                validCnt = validCnt + 1
            end
        end
        if validCnt > 0 then rangeMae = errSum / validCnt end
    end

    local styleTvd, pairwise = nil, nil
    if type(styleDists) == "table" then
        styleTvd, pairwise = Bridge.computePairwiseTVD(styleDists)
    end

    return {
        action_tvd = tvd,
        action_cosine_sim = cosSim,
        range_mae = rangeMae,
        style_distinguishability_tvd = styleTvd,
        pairwise_style_tvd = pairwise,
        mirror_dist = mirrorDist,
        target_dist = normTarget,
        sample_count = totalCount,
        distance_samples = dCount,
    }
end

local function detectDefaultPolicyPath()
    local info = debug.getinfo(1, "S")
    local src = (info and info.source or ""):gsub("^@", ""):gsub("\\", "/")
    local dir = src:match("^(.*)/[^/]+$")
    if dir and #dir > 0 then
        return dir .. "/exported_mirror_policy.lua"
    end
    return "simulation/lua/exported_mirror_policy.lua"
end

local function normalizeRngSeed(seed)
    local s = math.floor(math.abs(finiteOr(tonumber(seed), 1337))) % 2147483647
    if s == 0 then s = 1234567 end
    return s
end

function Bridge.new(opts)
    opts = opts or {}
    local samplingMode = tostring(opts.samplingMode or "sample")
    assert(samplingMode == "sample" or samplingMode == "argmax", "Unsupported mirror samplingMode: " .. samplingMode)
    local temp = finiteOr(tonumber(opts.temperature), Bridge.DEFAULT_TEMPERATURE)
    if temp < 1e-3 then temp = 1e-3 end
    local seed = normalizeRngSeed(opts.rngSeed or 1337)
    local self = setmetatable({
        mode = opts.mode or "baseline",
        policyPath = opts.policyPath or detectDefaultPolicyPath(),
        allowFallback = opts.allowFallback == true,
        samplingMode = samplingMode,
        temperature = temp,
        rngSeed = seed,
        _rngState = seed,
        _rng = opts.rng,
        policy = nil,
        policyLoaded = false,
        policyLoadCount = 0,
        policyErrors = 0,
        decisions = 0,
        onDecision = opts.onDecision,
        _mirror = nil,
        _origScoreActions = nil,
    }, Bridge)
    if self.mode == "lua_policy" then
        self:loadPolicy(self.policyPath)
    end
    return self
end

function Bridge:resetRng(seed)
    local s = normalizeRngSeed(seed ~= nil and seed or self.rngSeed)
    self.rngSeed = s
    self._rngState = s
    return self
end

function Bridge:_nextRng()
    local r = self._rng
    if type(r) == "function" then
        return clamp(finiteOr(r(), 0.5), 0.0, 1.0 - 1e-12)
    elseif type(r) == "table" and type(r.next) == "function" then
        return clamp(finiteOr(r:next(), 0.5), 0.0, 1.0 - 1e-12)
    end
    -- Isolated deterministic Park-Miller LCG (never touches global math.random)
    local state = (self._rngState * 48271) % 2147483647
    self._rngState = state
    return clamp(state / 2147483647.0, 0.0, 1.0 - 1e-12)
end

function Bridge:loadPolicy(policyPath)
    local path = policyPath or self.policyPath or detectDefaultPolicyPath()
    self.policyPath = path
    local chunk, loadErr = loadfile(path)
    if not chunk then
        self.policyLoaded = false
        self.policy = nil
        self.policyErrors = self.policyErrors + 1
        return false, "loadfile_failed: " .. tostring(loadErr)
    end
    local ok, mod = pcall(chunk)
    if not ok or type(mod) ~= "table" or (type(mod.act) ~= "function" and type(mod.forward) ~= "function") then
        self.policyLoaded = false
        self.policy = nil
        self.policyErrors = self.policyErrors + 1
        return false, "invalid_policy_module: " .. tostring(mod)
    end
    self.policy = mod
    self.policyLoaded = true
    self.policyLoadCount = self.policyLoadCount + 1
    return true, mod
end

function Bridge:setMode(mode, policyPath)
    mode = tostring(mode or "baseline")
    assert(mode == "baseline" or mode == "lua_policy", "Unsupported mirror bridge mode: " .. mode)
    self.mode = mode
    if policyPath then
        self.policyPath = policyPath
    end
    if mode == "lua_policy" and (not self.policyLoaded or policyPath ~= nil) then
        local ok, err = self:loadPolicy(self.policyPath)
        if not ok and not self.allowFallback then
            error("Failed to load mirror policy '" .. tostring(self.policyPath) .. "': " .. tostring(err))
        end
    end
    return self
end

local function selectBestLegalFromLogits(logits, mask)
    local bestIdx1, bestVal = nil, -1e30
    for i = 1, Bridge.ACT_DIM do
        if mask[i] > 0.5 then
            local v = finiteOr(logits and logits[i], -1e30)
            if bestIdx1 == nil or v > bestVal then
                bestVal = v
                bestIdx1 = i
            end
        end
    end
    if bestIdx1 == nil then
        bestIdx1 = 8 -- hold_attack fallback
        bestVal = finiteOr(logits and logits[8], 0.0)
    end
    return bestIdx1 - 1, bestVal
end

function Bridge:scoreActions(copyState, worldCtx, profiler, teamBoard)
    self.decisions = self.decisions + 1
    profiler = profiler or Profiler.shared

    if self.mode == "baseline" then
        assert(self._origScoreActions ~= nil, "MirrorPolicyBridge: original Mirror.scoreActions not attached")
        local obs, mask, legal, info = Bridge.buildObservation(copyState, worldCtx, profiler, teamBoard)
        local bestAction, bestScore, scores, summary = self._origScoreActions(copyState, worldCtx, profiler, teamBoard)
        if self.onDecision then
            self.onDecision({
                mode = "baseline",
                copyState = copyState,
                worldCtx = worldCtx,
                obs = obs,
                mask = mask,
                legal = legal,
                info = info,
                action = bestAction,
                score = bestScore,
                scores = scores,
                probs = nil,
                summary = summary,
            })
        end
        return bestAction, bestScore, scores, summary
    end

    -- "lua_policy" mode
    local obs, mask, legal, info = Bridge.buildObservation(copyState, worldCtx, profiler, teamBoard)
    if not self.policyLoaded or not self.policy then
        self.policyErrors = self.policyErrors + 1
        if self.allowFallback and self._origScoreActions then
            return self._origScoreActions(copyState, worldCtx, profiler, teamBoard)
        end
        error("MirrorPolicyBridge: lua_policy not loaded")
    end

    local useSample = (self.samplingMode == "sample")
    local rngU = useSample and self:_nextRng() or nil
    local hasActSample = (type(self.policy.act_sample) == "function")
    local hasAct = (type(self.policy.act) == "function")

    local okCall, idx0OrLogits, maybeLogits = pcall(function()
        if useSample and hasActSample then
            return self.policy.act_sample(obs, mask, rngU, self.temperature)
        elseif not useSample and hasAct then
            return self.policy.act(obs, mask)
        elseif type(self.policy.forward) == "function" then
            return self.policy.forward(obs)
        elseif hasAct then
            return self.policy.act(obs, mask)
        end
        error("policy lacks forward/act/act_sample")
    end)
    if not okCall then
        self.policyErrors = self.policyErrors + 1
        if self.allowFallback and self._origScoreActions then
            return self._origScoreActions(copyState, worldCtx, profiler, teamBoard)
        end
        error("MirrorPolicyBridge: policy inference error: " .. tostring(idx0OrLogits))
    end

    local logits = nil
    local idx0 = nil
    if (useSample and hasActSample) or (not useSample and hasAct) then
        idx0 = tonumber(idx0OrLogits)
        logits = maybeLogits
    elseif type(self.policy.forward) == "function" then
        logits = idx0OrLogits
        if useSample then
            local pTmp = Bridge.softmaxMasked(logits, mask, self.temperature)
            idx0 = Bridge.sampleFromProbs(pTmp, mask, rngU)
        else
            idx0 = selectBestLegalFromLogits(logits, mask)
        end
    else
        idx0 = tonumber(idx0OrLogits)
        logits = maybeLogits
    end

    if type(logits) ~= "table" then
        if type(self.policy.forward) == "function" then
            logits = self.policy.forward(obs)
        else
            logits = {}
        end
    end

    local evalTemp = useSample and self.temperature or 1.0
    local probs = Bridge.softmaxMasked(logits, mask, evalTemp)

    -- Enforce legality strictly in case a policy ever ignores mask
    local chosenIdx1 = (idx0 ~= nil) and (math.floor(idx0) + 1) or nil
    if chosenIdx1 == nil or chosenIdx1 < 1 or chosenIdx1 > Bridge.ACT_DIM or mask[chosenIdx1] <= 0.5 then
        local safeIdx0 = useSample
            and Bridge.sampleFromProbs(probs, mask, rngU)
            or selectBestLegalFromLogits(logits, mask)
        chosenIdx1 = safeIdx0 + 1
    end

    local scores = {}
    for i = 1, Bridge.ACT_DIM do
        if mask[i] > 0.5 then
            scores[Bridge.ACTIONS[i]] = finiteOr(logits[i], 0.0)
        end
    end
    local bestAction = Bridge.ACTIONS[chosenIdx1]
    local bestScore = finiteOr(scores[bestAction], 0.0)
    local summary = info.summary

    if self.onDecision then
        self.onDecision({
            mode = "lua_policy",
            samplingMode = self.samplingMode,
            temperature = evalTemp,
            rngU = rngU,
            copyState = copyState,
            worldCtx = worldCtx,
            obs = obs,
            mask = mask,
            legal = legal,
            info = info,
            action = bestAction,
            score = bestScore,
            scores = scores,
            probs = probs,
            summary = summary,
        })
    end

    return bestAction, bestScore, scores, summary
end

function Bridge:attach(mirrorModule)
    assert(type(mirrorModule) == "table" and type(mirrorModule.scoreActions) == "function",
        "MirrorPolicyBridge:attach expects winter.ai.mirror_copies module")
    if self._mirror == mirrorModule and self._origScoreActions ~= nil then
        return self
    end
    if self._mirror ~= nil then
        self:detach()
    end
    self._mirror = mirrorModule
    self._origScoreActions = mirrorModule.scoreActions
    mirrorModule._wcOrigScoreActions = mirrorModule._wcOrigScoreActions or mirrorModule.scoreActions
    local bridgeSelf = self
    mirrorModule.scoreActions = function(copyState, worldCtx, profiler, teamBoard)
        return bridgeSelf:scoreActions(copyState, worldCtx, profiler, teamBoard)
    end
    return self
end

function Bridge:detach()
    if self._mirror and self._origScoreActions then
        self._mirror.scoreActions = self._origScoreActions
    end
    self._mirror = nil
    self._origScoreActions = nil
    return self
end

return Bridge
