-- PudgeJuniorAI Utility Optimization Bridge (Track 9A - Part 1)
-- Non-invasively tunes REAL winter/ai/pudge_junior_ai.lua parameters & UtilityAI weights
-- WITHOUT modifying winter/* or s2_adapter.lua.
--
-- Documented s2_adapter.lua compatibility note (applied identically to baseline & optimized):
--   In simulation/lua/s2_adapter.lua:5383, DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE is assigned a
--   sequential enum value whose bit overlaps DOTA_ABILITY_BEHAVIOR_PASSIVE (2), causing
--   wc_reverse_hook:IsPassive() to falsely return true on Pudge Junior in headless simulation.
--   This bridge overrides ONLY Junior's wc_reverse_hook.IsPassive -> false identically for
--   both baseline and optimized evaluations (zero changes to cooldowns, mana, damage, or range).

local PJ = require("winter.ai.pudge_junior_ai")

local Bridge = {}
Bridge.__index = Bridge

-- Exact parameter specification (14 bounded Utility AI parameters).
-- NEVER includes hookMinRange, hookMaxRange, hookWidth, hookLinePad, respawnTime, or cooldowns.
-- threatReactionDelay stays strictly inside KB human-like 300-650ms window [0.30, 0.65].
Bridge.PARAM_SPECS = {
    { key = "hysteresisBonus",     kind = "cfg", lo = 0.04,  hi = 0.30,   default = 0.12 },
    { key = "retreatHpPct",        kind = "cfg", lo = 16.0,  hi = 44.0,   default = 28.0 },
    { key = "safeHpPct",           kind = "cfg", lo = 38.0,  hi = 72.0,   default = 50.0 },
    { key = "threatReactionDelay", kind = "cfg", lo = 0.30,  hi = 0.65,   default = 0.38 },
    { key = "hazardDodgeStep",     kind = "cfg", lo = 190.0, hi = 380.0,  default = 275.0 },
    { key = "followIdealDist",     kind = "cfg", lo = 200.0, hi = 460.0,  default = 310.0 },
    { key = "followMaxDist",       kind = "cfg", lo = 480.0, hi = 900.0,  default = 660.0 },
    { key = "leashMaxDist",        kind = "cfg", lo = 820.0, hi = 1280.0, default = 1080.0 },
    { key = "repositionSideDist",  kind = "cfg", lo = 140.0, hi = 340.0,  default = 220.0 },
    { key = "rotEngageRange",      kind = "cfg", lo = 180.0, hi = 320.0,  default = 240.0 },
    { key = "hookWeight",          kind = "utl", lo = 0.75,  hi = 1.50,   default = 1.00 },
    { key = "peelWeight",          kind = "utl", lo = 0.00,  hi = 0.45,   default = 0.00 },
    { key = "hazardWeight",        kind = "utl", lo = 0.75,  hi = 1.50,   default = 1.00 },
    { key = "meleeWeight",         kind = "utl", lo = 0.70,  hi = 1.40,   default = 1.00 },
}

Bridge.PARAM_DIM = #Bridge.PARAM_SPECS

-- Exact required Co-op Companion Quality fitness weights
Bridge.FITNESS_WEIGHTS = {
    ally_peel_and_hook_value = 0.35,
    companion_survival_and_hazard_avoid = 0.30,
    team_combat_contribution = 0.20,
    leash_discipline = 0.15,
}

-- Fixed objective leash band (never moves when parameters change!)
local FIXED_LEASH_MIN = 150.0
local FIXED_LEASH_IDEAL_MAX = 680.0
local FIXED_LEASH_HARD_MAX = 1200.0
local LOW_ALLY_HP_RATIO = 0.72
local PEEL_THREAT_RADIUS = 420.0

local _ORIG_PJ_CFG = nil
local _ORIG_APPLY_DAMAGE = nil
local _ACTIVE_BRIDGE = nil
local _KILL_LISTENER_INSTALLED = false

local function isFinite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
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
    return u.alive ~= false
end

local function posOf(u)
    if not isValid(u) then return nil end
    if u.GetAbsOrigin then
        local ok, p = pcall(u.GetAbsOrigin, u)
        if ok and p and isFinite(p.x) and isFinite(p.y) then return p end
    end
    return nil
end

local function dist2D(a, b)
    if not a or not b then return math.huge end
    local dx = (a.x or 0) - (b.x or 0)
    local dy = (a.y or 0) - (b.y or 0)
    local d = math.sqrt(dx * dx + dy * dy)
    return isFinite(d) and d or math.huge
end

local function hpRatioOf(u)
    if not isAlive(u) then return 0.0 end
    local hp = u.GetHealth and u:GetHealth() or 0
    local mx = u.GetMaxHealth and u:GetMaxHealth() or 1
    if not isFinite(mx) or mx <= 0 then return 0.0 end
    return clamp(hp / mx, 0.0, 1.0)
end

local function snapshotOrigCfg()
    if _ORIG_PJ_CFG then return end
    _ORIG_PJ_CFG = {}
    for _, sp in ipairs(Bridge.PARAM_SPECS) do
        if sp.kind == "cfg" then
            _ORIG_PJ_CFG[sp.key] = PJ.cfg[sp.key]
        end
    end
end

function Bridge.restoreOrigCfg()
    if not _ORIG_PJ_CFG then return end
    for k, v in pairs(_ORIG_PJ_CFG) do
        PJ.cfg[k] = v
    end
end

function Bridge.defaultParams()
    local out = {}
    for _, sp in ipairs(Bridge.PARAM_SPECS) do
        out[sp.key] = sp.default
    end
    return out
end

function Bridge.normalizeParams(raw)
    local out = {}
    if type(raw) == "table" then
        if #raw == Bridge.PARAM_DIM then
            for i, sp in ipairs(Bridge.PARAM_SPECS) do
                out[sp.key] = clamp(tonumber(raw[i]), sp.lo, sp.hi)
            end
        else
            for _, sp in ipairs(Bridge.PARAM_SPECS) do
                local v = raw[sp.key]
                out[sp.key] = (v ~= nil) and clamp(tonumber(v), sp.lo, sp.hi) or sp.default
            end
        end
    else
        for _, sp in ipairs(Bridge.PARAM_SPECS) do
            out[sp.key] = sp.default
        end
    end
    -- Structural ordering invariants
    if out.safeHpPct < out.retreatHpPct + 8.0 then
        out.safeHpPct = clamp(out.retreatHpPct + 8.0, 38.0, 72.0)
    end
    if out.leashMaxDist < out.followMaxDist + 140.0 then
        out.leashMaxDist = clamp(out.followMaxDist + 140.0, 820.0, 1280.0)
    end
    if out.followIdealDist > out.followMaxDist - 120.0 then
        out.followIdealDist = clamp(out.followMaxDist - 120.0, 200.0, 460.0)
    end
    return out
end

local function isEnemyThreateningLowAlly(enemy, ctx)
    if not isAlive(enemy) or not ctx then return false, 0.0 end
    local ep = posOf(enemy)
    if not ep then return false, 0.0 end
    local bestUrgency = 0.0
    local found = false
    for _, ally in ipairs(ctx.allies or {}) do
        if ally ~= ctx.son and isAlive(ally) then
            local hr = hpRatioOf(ally)
            if hr < LOW_ALLY_HP_RATIO then
                local ap = posOf(ally)
                if ap and dist2D(ep, ap) <= PEEL_THREAT_RADIUS then
                    found = true
                    local urg = clamp((LOW_ALLY_HP_RATIO - hr) / LOW_ALLY_HP_RATIO, 0.15, 1.0)
                    if urg > bestUrgency then bestUrgency = urg end
                end
            end
        end
    end
    return found, bestUrgency
end

local function findBestPeelEnemy(ctx)
    if not ctx or not isAlive(ctx.son) then return nil, 0.0 end
    local sp = posOf(ctx.son)
    if not sp then return nil, 0.0 end
    local bestE, bestScore = nil, 0.0
    for _, e in ipairs(ctx.enemies or {}) do
        if isAlive(e) then
            local ep = posOf(e)
            if ep then
                local threatens, urg = isEnemyThreateningLowAlly(e, ctx)
                if threatens then
                    local d = dist2D(sp, ep)
                    if d <= (PJ.cfg.meleeChaseRange or 1150) then
                        local sc = urg * (1.2 - 0.5 * clamp(d / 1150.0, 0.0, 1.0))
                        if sc > bestScore then
                            bestScore = sc
                            bestE = e
                        end
                    end
                end
            end
        end
    end
    return bestE, bestScore
end

local function installGlobalHooks()
    if not _ORIG_APPLY_DAMAGE and type(ApplyDamage) == "function" then
        _ORIG_APPLY_DAMAGE = ApplyDamage
        ApplyDamage = function(spec)
            local res = _ORIG_APPLY_DAMAGE(spec)
            local b = _ACTIVE_BRIDGE
            if b and b._active and type(spec) == "table" and isFinite(res) and res > 0 then
                b:_onDamageDealt(spec, res)
            end
            return res
        end
    end
    if not _KILL_LISTENER_INSTALLED and type(ListenToGameEvent) == "function" then
        _KILL_LISTENER_INSTALLED = true
        ListenToGameEvent("entity_killed", function(ev)
            local b = _ACTIVE_BRIDGE
            if b and b._active and ev then
                b:_onEntityKilled(ev)
            end
        end, nil)
    end
end

function Bridge.new(opts)
    opts = opts or {}
    snapshotOrigCfg()
    local self = setmetatable({
        mode = tostring(opts.mode or "default"),
        params = Bridge.defaultParams(),
        policyPath = opts.policyPath,
        runtime = nil,
        fatherPid = nil,
        father = nil,
        giftMod = nil,
        son = nil,
        _wrappedAI = nil,
        _active = false,
        _stats = {},
    }, Bridge)
    if opts.params then
        self:setParams(opts.params)
    end
    return self
end

function Bridge:setParams(rawParams)
    self.params = Bridge.normalizeParams(rawParams)
    -- Apply real PJ.cfg keys immediately
    for _, sp in ipairs(Bridge.PARAM_SPECS) do
        if sp.kind == "cfg" then
            PJ.cfg[sp.key] = self.params[sp.key]
        end
    end
    if self._wrappedAI then
        self._wrappedAI.hysteresisBonus = self.params.hysteresisBonus
    end
end

function Bridge:loadWeightsFile(path)
    local norm = tostring(path or ""):gsub("\\", "/")
    local chunk, err = loadfile(norm)
    if not chunk then
        error("Failed to load Pudge Junior weights '" .. norm .. "': " .. tostring(err))
    end
    local mod = chunk()
    assert(type(mod) == "table" and type(mod.apply) == "function",
        "Exported Pudge Junior weights must return table with apply(cfg)")
    local cfgCopy = {}
    for _, sp in ipairs(Bridge.PARAM_SPECS) do
        if sp.kind == "cfg" then cfgCopy[sp.key] = PJ.cfg[sp.key] end
    end
    local _, utl = mod.apply(cfgCopy)
    local merged = {}
    for _, sp in ipairs(Bridge.PARAM_SPECS) do
        if sp.kind == "cfg" then
            merged[sp.key] = cfgCopy[sp.key]
        elseif type(utl) == "table" and utl[sp.key] ~= nil then
            merged[sp.key] = utl[sp.key]
        elseif type(mod.WEIGHTS) == "table" and mod.WEIGHTS[sp.key] ~= nil then
            merged[sp.key] = mod.WEIGHTS[sp.key]
        else
            merged[sp.key] = sp.default
        end
    end
    self:setParams(merged)
    return mod
end

function Bridge:_resetStats()
    self._stats = {
        elapsed = 0.0,
        sonSpawned = false,
        sonSpawnAt = nil,
        totalSonTicks = 0,
        sonAliveTicks = 0,
        sonCombatTicks = 0,
        sonHpSum = 0.0,
        sonHazardTicks = 0,
        sonDodgeTicks = 0,
        sonIdleWhileCombatTicks = 0,
        sonDamageDealt = 0.0,
        teamDamageDealt = 0.0,
        sonDamageTaken = 0.0,
        sonKills = 0,
        sonDeaths = 0,
        hookCasts = 0,
        hookHits = 0,
        hookPeelHits = 0,
        dismemberCasts = 0,
        dismemberHits = 0,
        fleshHeapCasts = 0,
        peelActionEvents = 0,
        peelDamageEvents = 0,
        lowAllyWindowCount = 0,
        lowAllyPeelWindowHit = false,
        nextWindowAt = 0.0,
        fatherBandSum = 0.0,
        allyProxSum = 0.0,
        leashSamples = 0,
        shimApplied = 0,
        runtimeErrors = 0,
        prevActionId = nil,
        prevSonAlive = true,
        actionCounts = {},
    }
end

function Bridge:attach(runtime)
    self.runtime = runtime
    self:_resetStats()
    self.fatherPid = nil
    self.father = nil
    self.giftMod = nil
    self.son = nil
    self._wrappedAI = nil
    self._active = true
    _ACTIVE_BRIDGE = self

    -- Locate father Pudge dynamically (works across any team preset containing pudge)
    if runtime and runtime.heroGifts then
        for pid = 0, 3 do
            local m = runtime.heroGifts[pid]
            if m and m.kind == "pudge" then
                self.fatherPid = pid
                self.giftMod = m
                self.father = runtime.team and runtime.team[pid] or m.h
                break
            end
        end
    end
    installGlobalHooks()
    -- Apply current params to real PJ.cfg
    self:setParams(self.params)
end

function Bridge:detach()
    self._active = false
    if _ACTIVE_BRIDGE == self then _ACTIVE_BRIDGE = nil end
    Bridge.restoreOrigCfg()
    self._wrappedAI = nil
    self.son = nil
end

function Bridge:_isSon(ent)
    if not ent or not isValid(ent) then return false end
    if self.son and ent == self.son then return true end
    return ent.wcSon == true
end

function Bridge:_isAllyHero(ent)
    if not ent or not isValid(ent) or ent.winterFoe then return false end
    if self:_isSon(ent) then return false end
    local team = self.runtime and self.runtime.team
    if team then
        for pid = 0, 3 do
            if team[pid] == ent then return true end
        end
    end
    return false
end

function Bridge:_isEnemyThreateningAnyLowAlly(victim)
    if not victim or not isAlive(victim) or not victim.winterFoe then return false end
    local vp = posOf(victim)
    if not vp then return false end
    local team = self.runtime and self.runtime.team
    if not team then return false end
    for pid = 0, 3 do
        local h = team[pid]
        if isAlive(h) and hpRatioOf(h) < LOW_ALLY_HP_RATIO then
            local hp = posOf(h)
            if hp and dist2D(vp, hp) <= PEEL_THREAT_RADIUS then
                return true
            end
        end
    end
    return false
end

function Bridge:_onDamageDealt(spec, dealt)
    local st = self._stats
    local atk = spec.attacker
    local vic = spec.victim
    if not isValid(vic) then return end

    if self:_isSon(vic) then
        st.sonDamageTaken = st.sonDamageTaken + dealt
    end

    local isTeamAtk = self:_isSon(atk) or self:_isAllyHero(atk)
    if isTeamAtk and vic.winterFoe then
        st.teamDamageDealt = st.teamDamageDealt + dealt
    end

    if self:_isSon(atk) and vic.winterFoe then
        st.sonDamageDealt = st.sonDamageDealt + dealt
        local abName = ""
        if spec.ability and spec.ability.GetAbilityName then
            local ok, nm = pcall(spec.ability.GetAbilityName, spec.ability)
            if ok and type(nm) == "string" then abName = nm end
        end
        local isPeel = self:_isEnemyThreateningAnyLowAlly(vic)
        if isPeel then
            st.peelDamageEvents = st.peelDamageEvents + 1
            st.lowAllyPeelWindowHit = true
        end
        if abName == "pudge_meat_hook" or abName == "wc_reverse_hook" then
            st.hookHits = st.hookHits + 1
            if isPeel then st.hookPeelHits = st.hookPeelHits + 1 end
        elseif abName == "pudge_dismember" then
            st.dismemberHits = st.dismemberHits + 1
        end
    end
end

function Bridge:_onEntityKilled(ev)
    local st = self._stats
    local vic = EntIndexToHScript and EntIndexToHScript(ev.entindex_killed) or nil
    local atk = EntIndexToHScript and EntIndexToHScript(ev.entindex_attacker) or nil
    if vic and isValid(vic) and vic.winterFoe and atk and self:_isSon(atk) then
        st.sonKills = st.sonKills + 1
    end
end

function Bridge:_ensureSonShimAndWrap()
    local m = self.giftMod
    if not m then return end
    local son = m.son
    if not isValid(son) then return end
    if self.son ~= son then
        self.son = son
        if not self._stats.sonSpawned then
            self._stats.sonSpawned = true
            self._stats.sonSpawnAt = self.runtime and self.runtime.adapter and self.runtime.adapter.getTime() or 0
        end
    end

    -- Minimal documented s2_adapter.lua:5383 workaround (applied identically to baseline & optimized)
    if son.FindAbilityByName then
        local rh = son:FindAbilityByName("wc_reverse_hook")
        if rh and not rh._pjReverseHookShim then
            rh._pjReverseHookShim = true
            rh.IsPassive = function() return false end
            self._stats.shimApplied = self._stats.shimApplied + 1
        end
    end

    -- Wrap real UtilityAI evaluate callbacks non-invasively (once per AI instance)
    local ai = m.sonAI
    if ai and self._wrappedAI ~= ai and type(ai.actions) == "table" then
        self._wrappedAI = ai
        ai.hysteresisBonus = self.params.hysteresisBonus
        local bridge = self

        local function wrapAction(id, fn)
            local spec = ai.actions[id]
            if not spec or spec._pjWrapped or type(spec.evaluate) ~= "function" then return end
            local origEval = spec.evaluate
            spec._pjWrapped = true
            spec.evaluate = function(ctx, st)
                local rawScore, payload, reason = origEval(ctx, st)
                if not isFinite(rawScore) or rawScore <= 0 then
                    return rawScore, payload, reason
                end
                return fn(rawScore, payload, reason, ctx, st)
            end
        end

        wrapAction("dodge_hazard", function(score, payload, reason)
            return score * (bridge.params.hazardWeight or 1.0), payload, reason
        end)

        wrapAction("cast_hook", function(score, payload, reason, ctx)
            local s = score * (bridge.params.hookWeight or 1.0)
            local pw = bridge.params.peelWeight or 0.0
            if pw > 0.0 and payload and payload.target then
                local thr, urg = isEnemyThreateningLowAlly(payload.target, ctx)
                if thr then
                    s = s + pw * urg
                else
                    -- Check if another clear hook target is actively threatening a low-HP ally
                    local bestPeel = findBestPeelEnemy(ctx)
                    if bestPeel and bestPeel ~= payload.target then
                        local sp = posOf(ctx.son)
                        local bp = posOf(bestPeel)
                        if sp and bp then
                            local blockers = {}
                            local allySet = {}
                            if isAlive(ctx.father) then blockers[#blockers + 1] = ctx.father; allySet[ctx.father] = true end
                            for _, a in ipairs(ctx.allies or {}) do
                                if a ~= ctx.son and a ~= ctx.father and isAlive(a) then
                                    blockers[#blockers + 1] = a; allySet[a] = true
                                end
                            end
                            for _, e in ipairs(ctx.enemies or {}) do
                                if e ~= bestPeel and isAlive(e) then blockers[#blockers + 1] = e end
                            end
                            local ev = PJ.evaluateHookShot(sp, bp, blockers, ctx.father, PJ.cfg, allySet)
                            if ev and ev.clear then
                                local _, bUrg = isEnemyThreateningLowAlly(bestPeel, ctx)
                                local altScore = (ev.score * (bridge.params.hookWeight or 1.0)) + pw * bUrg
                                if altScore > s then
                                    s = altScore
                                    payload = { target = bestPeel, pos = bp, reverse = payload.reverse }
                                    reason = "peel_hook"
                                end
                            end
                        end
                    end
                end
            end
            return s, payload, reason
        end)

        wrapAction("reposition_for_hook", function(score, payload, reason)
            return score * (bridge.params.hookWeight or 1.0), payload, reason
        end)

        wrapAction("cast_dismember", function(score, payload, reason, ctx)
            local pw = bridge.params.peelWeight or 0.0
            if pw > 0.0 and payload and payload.target then
                local thr, urg = isEnemyThreateningLowAlly(payload.target, ctx)
                if thr then
                    return score + pw * 0.85 * urg, payload, reason
                end
                local sp = posOf(ctx.son)
                local dRange = PJ.cfg.dismemberRange or 235
                local peelE, _ = findBestPeelEnemy(ctx)
                if sp and peelE and dist2D(sp, posOf(peelE)) <= dRange then
                    local _, bUrg = isEnemyThreateningLowAlly(peelE, ctx)
                    return score + pw * 0.85 * bUrg, { target = peelE }, "peel_dismember"
                end
            end
            return score, payload, reason
        end)

        wrapAction("melee_attack", function(score, payload, reason, ctx)
            local s = score * (bridge.params.meleeWeight or 1.0)
            local pw = bridge.params.peelWeight or 0.0
            if pw > 0.0 and payload then
                local peelE, pScore = findBestPeelEnemy(ctx)
                if peelE then
                    if payload.target == peelE then
                        s = s + pw * 0.65 * math.min(1.0, pScore)
                    elseif not ctx.forcedTarget then
                        payload = { target = peelE }
                        s = s + pw * 0.65 * math.min(1.0, pScore)
                        reason = "peel_melee"
                    end
                end
            end
            return s, payload, reason
        end)
    end
end

function Bridge:beforeTick()
    if not self._active then return end
    self:_ensureSonShimAndWrap()
end

function Bridge:afterTick(dt)
    if not self._active then return end
    local rt = self.runtime
    if not rt then return end
    local st = self._stats
    local stepDt = tonumber(dt) or 0.1
    st.elapsed = st.elapsed + stepDt

    self:_ensureSonShimAndWrap()

    local son = self.son
    if not son or not isValid(son) then return end
    st.totalSonTicks = st.totalSonTicks + 1

    local alive = isAlive(son)
    if st.prevSonAlive and not alive then
        st.sonDeaths = st.sonDeaths + 1
    end
    st.prevSonAlive = alive
    if not alive then return end

    st.sonAliveTicks = st.sonAliveTicks + 1
    st.sonHpSum = st.sonHpSum + hpRatioOf(son)

    local foes = (rt.modules and rt.modules.Arena and rt.modules.Arena.foes) or {}
    local aliveFoes = 0
    for i = 1, #foes do
        if isAlive(foes[i]) then aliveFoes = aliveFoes + 1 end
    end
    local inCombat = aliveFoes > 0
    if inCombat then st.sonCombatTicks = st.sonCombatTicks + 1 end

    local ai = self.giftMod and self.giftMod.sonAI or nil
    local cur = ai and ai.current or nil
    local curAct = (cur and cur.action and cur.action.id) or "none"
    st.actionCounts[curAct] = (st.actionCounts[curAct] or 0) + 1

    if curAct ~= st.prevActionId then
        if curAct == "cast_hook" then
            st.hookCasts = st.hookCasts + 1
        elseif curAct == "cast_dismember" then
            st.dismemberCasts = st.dismemberCasts + 1
        elseif curAct == "cast_flesh_heap" then
            st.fleshHeapCasts = st.fleshHeapCasts + 1
        end
        if (curAct == "cast_hook" or curAct == "cast_dismember" or curAct == "melee_attack") and cur and cur.payload and cur.payload.target then
            if self:_isEnemyThreateningAnyLowAlly(cur.payload.target) then
                st.peelActionEvents = st.peelActionEvents + 1
                st.lowAllyPeelWindowHit = true
            end
        end
    end
    st.prevActionId = curAct

    if curAct == "dodge_hazard" then
        st.sonDodgeTicks = st.sonDodgeTicks + 1
    end
    if inCombat and (curAct == "none" or curAct:sub(1, 6) == "bored_" or (curAct == "retreat_low_hp" and hpRatioOf(son) > 0.55)) then
        st.sonIdleWhileCombatTicks = st.sonIdleWhileCombatTicks + 1
    end

    -- Check active hazard exposure (enemy/boss hazards + boss active attacks)
    local sp = posOf(son)
    if sp then
        local hazards = (rt.manager and rt.manager.objects and rt.manager.objects.getHazards and rt.manager.objects:getHazards()) or {}
        local sonTeam = son.GetTeamNumber and son:GetTeamNumber() or 2
        local inHazard = false
        for i = 1, #hazards do
            local hz = hazards[i]
            if type(hz) == "table" and hz.pos then
                local hzTeam = hz.team
                if hzTeam == nil or hzTeam ~= sonTeam then
                    local rad = math.max(0, tonumber(hz.radius) or 200)
                    if dist2D(sp, hz.pos) <= rad then
                        inHazard = true
                        break
                    end
                end
            end
        end
        if inHazard then
            st.sonHazardTicks = st.sonHazardTicks + 1
        end

        -- Fixed objective leash discipline measurement
        if isAlive(self.father) then
            local fp = posOf(self.father)
            if fp then
                local df = dist2D(sp, fp)
                local bandScore = 1.0
                if df < FIXED_LEASH_MIN then
                    bandScore = clamp(df / FIXED_LEASH_MIN, 0.25, 1.0)
                elseif df > FIXED_LEASH_IDEAL_MAX then
                    bandScore = clamp(1.0 - (df - FIXED_LEASH_IDEAL_MAX) / (FIXED_LEASH_HARD_MAX - FIXED_LEASH_IDEAL_MAX), 0.0, 1.0)
                end
                st.fatherBandSum = st.fatherBandSum + bandScore

                local minAllyD = math.huge
                for pid = 0, 3 do
                    local ally = rt.team and rt.team[pid]
                    if isAlive(ally) then
                        local ap = posOf(ally)
                        if ap then
                            local da = dist2D(sp, ap)
                            if da < minAllyD then minAllyD = da end
                        end
                    end
                end
                local proxScore = 1.0 - clamp(math.max(0.0, minAllyD - 500.0) / 700.0, 0.0, 1.0)
                st.allyProxSum = st.allyProxSum + proxScore
                st.leashSamples = st.leashSamples + 1
            end
        end
    end

    -- Track 1.0s low-HP ally threat windows honestly
    if st.elapsed >= st.nextWindowAt then
        st.nextWindowAt = st.elapsed + 1.0
        local threatened = false
        for pid = 0, 3 do
            local h = rt.team and rt.team[pid]
            if isAlive(h) and hpRatioOf(h) < LOW_ALLY_HP_RATIO then
                local hp = posOf(h)
                if hp then
                    for i = 1, #foes do
                        local e = foes[i]
                        if isAlive(e) then
                            local ep = posOf(e)
                            if ep and dist2D(ep, hp) <= PEEL_THREAT_RADIUS then
                                threatened = true
                                break
                            end
                        end
                    end
                end
            end
            if threatened then break end
        end
        if threatened then
            st.lowAllyWindowCount = st.lowAllyWindowCount + 1
            st.lowAllyPeelWindowHit = false
        end
    end
end

function Bridge:getEpisodeMetrics()
    local st = self._stats
    local rt = self.runtime
    local totalTicks = math.max(1, st.totalSonTicks)
    local aliveTicks = math.max(1, st.sonAliveTicks)
    local combatTicks = math.max(1, st.sonCombatTicks)

    -- 1. ally_peel_and_hook_value (weight 0.35)
    local hookHitScore = clamp(st.hookHits / 3.0, 0.0, 1.0)
    local hookCastScore = clamp(st.hookCasts / 4.0, 0.0, 1.0)
    local hookValue = clamp(0.80 * hookHitScore + 0.20 * hookCastScore, 0.0, 1.0)
    local peelScore
    if st.lowAllyWindowCount > 0 then
        local peelRate = clamp((st.peelActionEvents + 0.5 * st.peelDamageEvents + st.hookPeelHits) / (st.lowAllyWindowCount * 2.0), 0.0, 1.0)
        local dismBonus = clamp(st.dismemberCasts / 2.0, 0.0, 1.0)
        peelScore = clamp(0.80 * peelRate + 0.20 * dismBonus, 0.0, 1.0)
    else
        -- No ally ever dropped below 72% HP in danger; evaluate proactive hook-peel + dismember cleanly
        peelScore = clamp(0.55 * clamp(st.dismemberCasts / 2.0, 0.0, 1.0) + 0.45 * clamp(st.hookHits / 2.0, 0.0, 1.0), 0.0, 1.0)
    end
    local allyPeelAndHook = 0.55 * hookValue + 0.45 * peelScore

    -- 2. companion_survival_and_hazard_avoid (weight 0.30)
    local aliveFrac = clamp(st.sonAliveTicks / totalTicks, 0.0, 1.0)
    local hpHealth = clamp(st.sonHpSum / aliveTicks, 0.0, 1.0)
    local hazardAvoid = clamp(1.0 - (st.sonHazardTicks / aliveTicks) * 2.5, 0.0, 1.0)
    local activeScore = clamp(1.0 - (st.sonIdleWhileCombatTicks / combatTicks) * 2.0, 0.0, 1.0)
    local survivalAndAvoid = 0.40 * aliveFrac + 0.25 * hpHealth + 0.20 * hazardAvoid + 0.15 * activeScore

    -- 3. team_combat_contribution (weight 0.20)
    local dmgShare = clamp((st.sonDamageDealt / math.max(1.0, st.teamDamageDealt)) / 0.22, 0.0, 1.0)
    local dmgAbs = clamp(st.sonDamageDealt / 6000.0, 0.0, 1.0)
    local killScore = clamp(st.sonKills / 4.0, 0.0, 1.0)
    local combatContrib = 0.45 * dmgShare + 0.30 * dmgAbs + 0.25 * killScore

    -- 4. leash_discipline (weight 0.15)
    local leashSamples = math.max(1, st.leashSamples)
    local fatherBand = st.fatherBandSum / leashSamples
    local allyProx = st.allyProxSum / leashSamples
    local leashDisc = 0.70 * fatherBand + 0.30 * allyProx

    local fitness =
        Bridge.FITNESS_WEIGHTS.ally_peel_and_hook_value * allyPeelAndHook +
        Bridge.FITNESS_WEIGHTS.companion_survival_and_hazard_avoid * survivalAndAvoid +
        Bridge.FITNESS_WEIGHTS.team_combat_contribution * combatContrib +
        Bridge.FITNESS_WEIGHTS.leash_discipline * leashDisc

    local adStats = (rt and rt.adapter and rt.adapter.getStats and rt.adapter.getStats()) or {}
    local rtErrs = (adStats.runtimeErrors or 0) + (st.runtimeErrors or 0)

    return {
        fitness = round6(fitness),
        ally_peel_and_hook_value = round6(allyPeelAndHook),
        companion_survival_and_hazard_avoid = round6(survivalAndAvoid),
        team_combat_contribution = round6(combatContrib),
        leash_discipline = round6(leashDisc),
        son_spawned = st.sonSpawned,
        son_alive_frac = round6(aliveFrac),
        son_mean_hp_ratio = round6(hpHealth),
        son_hazard_ticks = st.sonHazardTicks,
        son_dodge_ticks = st.sonDodgeTicks,
        son_idle_combat_ticks = st.sonIdleWhileCombatTicks,
        son_damage_dealt = round6(st.sonDamageDealt),
        team_damage_dealt = round6(st.teamDamageDealt),
        son_damage_share = round6(st.sonDamageDealt / math.max(1.0, st.teamDamageDealt)),
        son_damage_taken = round6(st.sonDamageTaken),
        son_kills = st.sonKills,
        son_deaths = st.sonDeaths,
        team_enemy_kills = rt and rt.enemyKills or 0,
        team_hero_deaths = rt and rt.heroDeaths or 0,
        hook_casts = st.hookCasts,
        hook_hits = st.hookHits,
        hook_peel_hits = st.hookPeelHits,
        dismember_casts = st.dismemberCasts,
        dismember_hits = st.dismemberHits,
        flesh_heap_casts = st.fleshHeapCasts,
        peel_action_events = st.peelActionEvents,
        peel_damage_events = st.peelDamageEvents,
        low_ally_windows = st.lowAllyWindowCount,
        father_band_score = round6(fatherBand),
        ally_prox_score = round6(allyProx),
        hook_shim_applied = st.shimApplied,
        action_counts = st.actionCounts,
        duration_s = round6(st.elapsed),
        runtime_errors = rtErrs,
    }
end

-- Persistent stdio JSON-line worker for train_pudge_junior_cma.py
function Bridge.runWorker()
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

    local json = require("json")
    local Runtime = require("wc_runtime")
    local HeroBots = require("hero_bots")

    local function send(obj)
        real_stdout:write(json.encode(obj) .. "\n")
        real_stdout:flush()
    end

    local runtime = nil
    local bridge = Bridge.new()
    local cachedWeightsPath = nil

    send({ ok = true, event = "ready", bridge = "pudge_junior_policy_bridge", param_dim = Bridge.PARAM_DIM })

    while true do
        local line = io.stdin:read("*l")
        if not line then break end
        if #line > 0 then
            local okDec, req = pcall(json.decode, line)
            if not okDec or type(req) ~= "table" then
                send({ ok = false, error = "invalid_json: " .. tostring(req) })
            else
                local cmd = req.cmd
                if cmd == "ping" then
                    send({ ok = true, pong = true, param_dim = Bridge.PARAM_DIM })
                elseif cmd == "close" then
                    bridge:detach()
                    send({ ok = true, closed = true })
                    break
                elseif cmd == "eval_episode" then
                    local okRun, res = pcall(function()
                        local seed = tonumber(req.seed) or 100
                        local scenario = tostring(req.scenario or "trolls")
                        local maxSimS = tonumber(req.max_sim_s) or ((scenario == "ogre_duo") and 40.0 or 30.0)
                        local subDt = tonumber(req.sub_dt) or 0.1
                        local strategy = tostring(req.hero_strategy or "balanced")

                        bridge:detach()
                        if req.mode == "lua_file" and req.weights_path then
                            bridge:loadWeightsFile(req.weights_path)
                            cachedWeightsPath = req.weights_path
                        elseif req.mode == "baseline" then
                            bridge:setParams(Bridge.defaultParams())
                        elseif req.params then
                            bridge:setParams(req.params)
                        else
                            bridge:setParams(Bridge.defaultParams())
                        end

                        if not runtime then
                            runtime = Runtime.create({
                                seed = seed,
                                scenario = scenario,
                                teamPreset = "v2_core",
                                giftMode = "all4",
                            })
                        else
                            runtime:reset({
                                seed = seed,
                                scenario = scenario,
                                teamPreset = "v2_core",
                                giftMode = "all4",
                            })
                        end

                        bridge:attach(runtime)
                        local bots = HeroBots.new({ strategy = strategy })
                        local steps = math.floor(maxSimS / subDt + 0.5)
                        local outcome = "horizon"
                        for _ = 1, steps do
                            bots:step(runtime, subDt)
                            bridge:beforeTick()
                            runtime:tick(subDt)
                            bridge:afterTick(subDt)
                            if runtime.manager and runtime.manager:isComplete() then
                                outcome = "victory"
                                break
                            end
                            local aliveHeroes = 0
                            for pid = 0, 3 do
                                if isAlive(runtime.team and runtime.team[pid]) then
                                    aliveHeroes = aliveHeroes + 1
                                end
                            end
                            if aliveHeroes == 0 then
                                outcome = "wipe"
                                break
                            end
                        end

                        local metrics = bridge:getEpisodeMetrics()
                        metrics.seed = seed
                        metrics.scenario = scenario
                        metrics.outcome = outcome
                        metrics.mode = tostring(req.mode or "params")
                        metrics.hero_strategy = strategy
                        bridge:detach()
                        return metrics
                    end)
                    if okRun then
                        send({ ok = true, metrics = res })
                    else
                        pcall(bridge.detach, bridge)
                        send({ ok = false, error = tostring(res) })
                    end
                else
                    send({ ok = false, error = "unknown_cmd: " .. tostring(cmd) })
                end
            end
        end
    end
end

return Bridge
