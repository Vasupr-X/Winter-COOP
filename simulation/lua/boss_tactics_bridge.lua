-- BossAI Hybrid Tactical Policy Bridge (Track 9A - Part 2)
-- Non-invasively wraps runtime.bossAI:selectAttack and runtime.aiDirector target/behavior hooks
-- WITHOUT modifying winter/* or s2_adapter.lua.
--
-- STRICT GAME-DESIGN INVARIANT:
--   NEVER alters boss HP, max HP, damage, cooldowns, telegraph durations, windup timers,
--   or counterplay windows.
--   Controls ONLY high-level tactical target prioritization & non-cast repositioning intent
--   when the boss is NOT mid-cast / mid-windup / busy / channeling / hard-CC'd.
--
-- Discrete actions (1.0s cadence):
--   0 = PRESSURE_NEAREST
--   1 = FOCUS_BACKLINE_RANGED
--   2 = SPLIT_TEAM_ZONE
--   3 = PRESSURE_LOW_HP_SAFE
--   4 = DEFER_BOSS_AI
--
-- Supports backwards-compatible 16-D obs (v1, frozen Stage 9 exported_boss_tactics_policy.lua)
-- and 28-D boss-conditioned obs (v2, Package 9 exported_boss_tactics_pkg9_v1.lua).
-- v2 auto-selects when loaded policy has M.OBS_DIM == 28 or opts.obsVersion == 2.

local ArenaCfg = require("winter.arena_cfg")

local Bridge = {}
Bridge.__index = Bridge

Bridge.OBS_DIM = 16
Bridge.OBS_DIM_V2 = 28
Bridge.ACT_DIM = 5
Bridge.DECISION_CADENCE = 1.0

Bridge.ACTION_NAMES = {
    [0] = "PRESSURE_NEAREST",
    [1] = "FOCUS_BACKLINE_RANGED",
    [2] = "SPLIT_TEAM_ZONE",
    [3] = "PRESSURE_LOW_HP_SAFE",
    [4] = "DEFER_BOSS_AI",
}

-- Exact Dramatic Boss Encounter Quality reward weights (NOT raw hero wipes!)
Bridge.REWARD_WEIGHTS = {
    target_pressure_spread = 0.35,
    telegraph_engagement_quality = 0.25,
    sustained_combat_tempo = 0.25,
    fair_danger_close_call = 0.15,
}

local LOG_4 = math.log(4)
local SAFE_LOW_HP_FLOOR = 0.20
local CLOSE_CALL_LO = 0.25
local CLOSE_CALL_HI = 0.60

local _ORIG_APPLY_DAMAGE = nil
local _ACTIVE_BRIDGE = nil
local _BOSS_IMMUNITY_MOD = nil

local function getBossImmunity()
    if _BOSS_IMMUNITY_MOD ~= nil then
        return _BOSS_IMMUNITY_MOD or nil
    end
    local ok, mod = pcall(require, "winter.boss_immunity")
    if ok and type(mod) == "table" then
        _BOSS_IMMUNITY_MOD = mod
        return mod
    end
    _BOSS_IMMUNITY_MOD = false
    return nil
end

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

local function isHardCC(u)
    if not isValid(u) then return false end
    local st = u.IsStunned and u:IsStunned() or false
    local hx = u.IsHexed and u:IsHexed() or false
    return st or hx
end

local function isBossBusyOrCasting(bossState, unit)
    if bossState and bossState.activeAttack ~= nil then return true end
    if not isValid(unit) then return true end
    if unit.wcBusy == true then return true end
    if unit.IsChanneling and unit:IsChanneling() then return true end
    if unit.IsCastingAbility and unit:IsCastingAbility() then return true end
    if isHardCC(unit) then return true end
    return false
end

local function posOf(u)
    if not isValid(u) then return nil end
    if u.GetAbsOrigin then
        local ok, p = pcall(u.GetAbsOrigin, u)
        if ok and p and isFinite(p.x) and isFinite(p.y) then
            return { x = p.x, y = p.y, z = isFinite(p.z) and p.z or 0 }
        end
    end
    return nil
end

local function toVec(x, y, z)
    if Vector then return Vector(x, y, z or 0) end
    return { x = x, y = y, z = z or 0 }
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

local function isRangedHero(h)
    if not isValid(h) then return false end
    if h._isRanged ~= nil then return h._isRanged == true end
    if h.Script_GetAttackRange then
        local ok, rng = pcall(h.Script_GetAttackRange, h)
        if ok and isFinite(rng) and rng >= 300 then return true end
    end
    return false
end

local function normalizedEntropy4(counts)
    local total = 0
    for pid = 0, 3 do total = total + (counts[pid] or 0) end
    if total <= 0 then return 0.0 end
    local h = 0.0
    for pid = 0, 3 do
        local c = counts[pid] or 0
        if c > 0 then
            local p = c / total
            h = h - p * math.log(p)
        end
    end
    return clamp(h / LOG_4, 0.0, 1.0)
end

local function loadLuaPolicyModule(path)
    local norm = tostring(path or ""):gsub("\\", "/")
    local chunk, err = loadfile(norm)
    if not chunk then
        error("Failed to load Lua boss tactics policy '" .. norm .. "': " .. tostring(err))
    end
    local mod = chunk()
    assert(type(mod) == "table" and type(mod.act) == "function",
        "Lua boss tactics policy must return a table with function act(obs)")
    return mod
end

local function installDamageHook()
    if _ORIG_APPLY_DAMAGE or type(ApplyDamage) ~= "function" then return end
    _ORIG_APPLY_DAMAGE = ApplyDamage
    ApplyDamage = function(spec)
        local res = _ORIG_APPLY_DAMAGE(spec)
        local b = _ACTIVE_BRIDGE
        if b and b._active and type(spec) == "table" and isFinite(res) and res > 0 then
            b:_onDamage(spec, res)
        end
        return res
    end
end

function Bridge.new(opts)
    opts = opts or {}
    local explicitV = (opts.obsVersion ~= nil)
    local obsV = (tonumber(opts.obsVersion) == 2) and 2 or 1
    return setmetatable({
        mode = tostring(opts.mode or "baseline"), -- baseline | external | lua_policy
        policyPath = opts.policyPath,
        policy = nil,
        obsVersion = obsV,
        _explicitObsVersion = explicitV,
        runtime = nil,
        currentAction = 4, -- DEFER_BOSS_AI by default
        _origBossSelectAttack = nil,
        _origDirSelectTarget = nil,
        _origDirSelectBehavior = nil,
        _origFilterMod = nil,
        _wrappedFilterMod = nil,
        _hookedBossAI = nil,
        _hookedDir = nil,
        _active = false,
        _bossSnapshots = {},
        _stats = {},
        _obsScratch = {},
        _bossOrderCooldowns = {},
        _bossTargetCache = {},
    }, Bridge)
end

function Bridge:getObsDim()
    return (self.obsVersion == 2) and Bridge.OBS_DIM_V2 or Bridge.OBS_DIM
end

function Bridge:setMode(mode, policyPath, opts)
    self.mode = tostring(mode or "baseline")
    if policyPath ~= nil then
        self.policyPath = policyPath
    end
    if opts and opts.obsVersion ~= nil then
        self._explicitObsVersion = true
        self.obsVersion = (tonumber(opts.obsVersion) == 2) and 2 or 1
    end
    if self.mode == "lua_policy" then
        assert(self.policyPath and #tostring(self.policyPath) > 0, "lua_policy mode requires policyPath")
        self.policy = loadLuaPolicyModule(self.policyPath)
        if not (opts and opts.obsVersion ~= nil) then
            if tonumber(self.policy.OBS_DIM) == Bridge.OBS_DIM_V2 then
                self.obsVersion = 2
            elseif not self._explicitObsVersion then
                self.obsVersion = 1
            end
        end
    else
        self.policy = nil
        if not (opts and opts.obsVersion ~= nil) and not self._explicitObsVersion then
            self.obsVersion = 1
        end
    end
end

function Bridge:_getEncState()
    local mgr = self.runtime and self.runtime.manager
    if mgr and mgr.getState then
        local ok, st = pcall(mgr.getState, mgr)
        if ok and type(st) == "table" then return st end
    end
    return nil
end

function Bridge:_identifyBossFamily()
    local enc = self:_getEncState()
    local encId = tostring((enc and enc.id) or "")
    if encId == "ogre_duo" or encId == "boss_ogre_duo" or encId == "ogre" then
        return "ogre_duo"
    elseif encId == "boss_enigma" or encId == "enigma" then
        return "enigma"
    elseif encId == "boss_razor" or encId == "razor" then
        return "razor"
    end
    local bosses = self:_getBosses()
    for _, b in ipairs(bosses) do
        local id = tostring((b and b.id) or "")
        local kind = tostring((b and b.kind) or "")
        local u = b and b.entity
        if id == "ogre_brute" or id == "ogre_frostmage" or kind == "ogre_brute" or kind == "ogre_frostmage" or (isValid(u) and u.wcDuo) then
            return "ogre_duo"
        elseif id == "enigma" or kind == "enigma" or (isValid(u) and u.wc == "enigma") then
            return "enigma"
        elseif id == "razor" or kind == "razor" or (isValid(u) and u.wc == "razor") then
            return "razor"
        end
    end
    return "other"
end

function Bridge:_getBossMechanicFlags()
    local enc = self:_getEncState()
    local family = self:_identifyBossFamily()
    local liveGens = 0
    local liveEidolons = 0
    local phaseOrRecovery = false
    local razorActive = false
    local enigmaActive = false
    local ogreHealChannel = false

    if enc and type(enc.razorState) == "table" then
        local rs = enc.razorState
        for _, g in ipairs(rs.generators or {}) do
            if isAlive(g) then liveGens = liveGens + 1 end
        end
        local hasLinks = type(rs.activeLinks) == "table" and #rs.activeLinks > 0
        local hasPlasma = type(rs.plasmaCasts) == "table" and #rs.plasmaCasts > 0
        razorActive = (rs.recoveryActive == true) or hasLinks or hasPlasma
        if razorActive then phaseOrRecovery = true end
    end

    if enc and type(enc.enigmaState) == "table" then
        local es = enc.enigmaState
        for _, e in ipairs(es.eidolons or {}) do
            if isAlive(e) then liveEidolons = liveEidolons + 1 end
        end
        local hasHole = type(es.activeHoles) == "table" and next(es.activeHoles) ~= nil
        enigmaActive = (es.merging == true) or hasHole
        if enigmaActive then phaseOrRecovery = true end
    end

    if enc and type(enc.ogreCtx) == "table" then
        local oc = enc.ogreCtx
        ogreHealChannel = (oc.healBeam ~= nil)
        if (oc.bruteEnraged == true) or (oc.mageSolo == true) or ogreHealChannel then
            phaseOrRecovery = true
        end
    end

    return {
        family = family,
        liveGenerators = liveGens,
        liveEidolons = liveEidolons,
        phaseOrRecovery = phaseOrRecovery,
        razorActive = razorActive,
        enigmaActive = enigmaActive,
        ogreHealChannel = ogreHealChannel,
    }
end

function Bridge:_isBossMechanicSafe(bossState, unit)
    if isBossBusyOrCasting(bossState, unit) then return false end
    local flags = self:_getBossMechanicFlags()
    local bid = bossState and bossState.id or nil
    if flags.family == "razor" and flags.razorActive then
        return false
    end
    if flags.family == "enigma" and flags.enigmaActive then
        return false
    end
    if flags.family == "ogre_duo" and flags.ogreHealChannel and bid == "ogre_frostmage" then
        return false
    end
    return true
end

function Bridge:_resetStats()
    self._stats = {
        elapsed = 0.0,
        steps = 0,
        lastAction = 4,
        actionCounts = { [0] = 0, [1] = 0, [2] = 0, [3] = 0, [4] = 0 },
        -- Running cumulative metrics
        rewardSum = 0.0,
        spreadSum = 0.0,
        telegraphQSum = 0.0,
        tempoSum = 0.0,
        closeCallSum = 0.0,
        unfairPenaltySum = 0.0,
        -- Target/damage pressure history
        recentHitEvents = {}, -- { { t=..., pid=... } }
        episodeHeroHitCounts = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 },
        episodeTargetCounts = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 },
        episodeHeroDmgTaken = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 },
        totalBossDmgDealt = 0.0,
        totalHeroDmgToBoss = 0.0,
        lastDmgEventAt = -100.0,
        lastBossHitAt = -100.0,
        prevHeroPos = {},
        prevHeroDeaths = 0,
        forcedMoveNormSum = 0.0,
        bossAttackHints = 0,
        bossAttackHintsDeferred = 0,
        nonCastOrdersIssued = 0,
        ccBlockedRecent = {},
        ccBlockedTotal = 0,
        ccLeakedTotal = 0,
        safeTargetSwitches = 0,
        mechanicOverridesBlocked = 0,
        telegraphViolations = 0,
        mutatedBossStats = 0,
        closeCallSteps = 0,
        multiDeathSteps = 0,
        heroDeathsTotal = 0,
        minHeroHpSeen = 1.0,
        recentUptimeWindow = {},
        runtimeErrors = 0,
    }
end

function Bridge:_snapshotBossInvariants()
    self._bossSnapshots = {}
    local rt = self.runtime
    if not rt or not rt.manager or not rt.manager.bosses then return end
    for _, b in ipairs(rt.manager.bosses:getBosses()) do
        if b and b.id then
            local patSnap = {}
            for patId, pat in pairs(b.patterns or {}) do
                patSnap[patId] = {
                    cooldown = pat.cooldown,
                    duration = pat.duration,
                }
            end
            self._bossSnapshots[b.id] = {
                maxHp = (isValid(b.entity) and b.entity.GetMaxHealth) and b.entity:GetMaxHealth() or nil,
                patterns = patSnap,
            }
        end
    end
end

function Bridge:_verifyBossInvariants()
    local rt = self.runtime
    if not rt or not rt.manager or not rt.manager.bosses then return end
    for _, b in ipairs(rt.manager.bosses:getBosses()) do
        local snap = b and self._bossSnapshots[b.id]
        if snap then
            if isValid(b.entity) and isAlive(b.entity) and snap.maxHp and b.entity.GetMaxHealth then
                if math.abs(b.entity:GetMaxHealth() - snap.maxHp) > 0.5 then
                    self._stats.mutatedBossStats = self._stats.mutatedBossStats + 1
                end
            end
            for patId, ps in pairs(snap.patterns) do
                local pat = b.patterns and b.patterns[patId]
                if pat then
                    if pat.cooldown ~= ps.cooldown or pat.duration ~= ps.duration then
                        self._stats.mutatedBossStats = self._stats.mutatedBossStats + 1
                    end
                end
            end
        end
    end
end

function Bridge:_getAliveHeroes()
    local list = {}
    local team = self.runtime and self.runtime.team
    if not team then return list end
    for pid = 0, 3 do
        local h = team[pid]
        if isAlive(h) then
            list[#list + 1] = { pid = pid, entity = h, pos = posOf(h), hp = hpRatioOf(h), ranged = isRangedHero(h) }
        end
    end
    return list
end

function Bridge:_getBosses()
    local rt = self.runtime
    if not rt or not rt.manager or not rt.manager.bosses then return {} end
    return rt.manager.bosses:getBosses()
end

function Bridge:_getBossByEntity(ent)
    for _, b in ipairs(self:_getBosses()) do
        if b.entity == ent then return b end
    end
    return nil
end

function Bridge:_recordHeroTargetSelection(pid)
    if pid ~= nil and pid >= 0 and pid <= 3 then
        self._stats.episodeTargetCounts[pid] = (self._stats.episodeTargetCounts[pid] or 0) + 1
        self._stats.recentHitEvents[#self._stats.recentHitEvents + 1] = { t = self._stats.elapsed, pid = pid }
    end
end

function Bridge:_onDamage(spec, dealt)
    local st = self._stats
    local vic = spec.victim
    local atk = spec.attacker
    if not isValid(vic) then return end

    local vicIsHero = false
    local vicPid = nil
    local team = self.runtime and self.runtime.team
    if team then
        for pid = 0, 3 do
            if team[pid] == vic then
                vicIsHero = true
                vicPid = pid
                break
            end
        end
    end

    local atkIsBoss = atk and isValid(atk) and (atk.boss == true or atk.winterFoe == true)
    local vicIsBoss = vic.boss == true

    if vicIsHero and atkIsBoss then
        st.totalBossDmgDealt = st.totalBossDmgDealt + dealt
        st.episodeHeroDmgTaken[vicPid] = (st.episodeHeroDmgTaken[vicPid] or 0) + dealt
        st.episodeHeroHitCounts[vicPid] = (st.episodeHeroHitCounts[vicPid] or 0) + 1
        st.recentHitEvents[#st.recentHitEvents + 1] = { t = st.elapsed, pid = vicPid }
        st.lastDmgEventAt = st.elapsed
    elseif vicIsBoss and atk and isValid(atk) then
        st.totalHeroDmgToBoss = st.totalHeroDmgToBoss + dealt
        st.lastBossHitAt = st.elapsed
    end
end

function Bridge:_chooseTacticalHero(bossPos, actionId)
    local heroes = self:_getAliveHeroes()
    if #heroes == 0 then return nil, nil end
    if actionId == 4 then return nil, nil end

    if actionId == 0 then
        -- PRESSURE_NEAREST
        local best, bestD = nil, math.huge
        for _, h in ipairs(heroes) do
            if h.pos then
                local d = dist2D(bossPos, h.pos)
                if d < bestD then best, bestD = h, d end
            end
        end
        if best then return best, best.pos end
    elseif actionId == 1 then
        -- FOCUS_BACKLINE_RANGED
        local bestRanged, bestRD = nil, -1.0
        local bestFar, bestFD = nil, -1.0
        for _, h in ipairs(heroes) do
            if h.pos then
                local d = dist2D(bossPos, h.pos)
                if d > bestFD then bestFar, bestFD = h, d end
                if h.ranged and d > bestRD then bestRanged, bestRD = h, d end
            end
        end
        local pick = bestRanged or bestFar
        if pick then return pick, pick.pos end
    elseif actionId == 2 then
        -- SPLIT_TEAM_ZONE: pick the hero at the densest local cluster (maximizes telegraph split pressure!)
        local best, bestScore = nil, -1.0
        for i = 1, #heroes do
            local hi = heroes[i]
            if hi.pos then
                local neighbors = 0
                local distSum = 0.0
                for j = 1, #heroes do
                    if i ~= j and heroes[j].pos then
                        local d = dist2D(hi.pos, heroes[j].pos)
                        if d < 520.0 then neighbors = neighbors + 1 end
                        distSum = distSum + d
                    end
                end
                local sc = neighbors * 1000.0 - distSum
                if sc > bestScore then best, bestScore = hi, sc end
            end
        end
        if best then return best, best.pos end
    elseif actionId == 3 then
        -- PRESSURE_LOW_HP_SAFE: lowest-HP alive hero strictly above 0.20 HP (fair exciting danger!)
        local bestSafe, bestHp = nil, 2.0
        local healthiest, highHp = nil, -1.0
        for _, h in ipairs(heroes) do
            if h.hp > highHp then healthiest, highHp = h, h.hp end
            if h.hp > SAFE_LOW_HP_FLOOR and h.hp < bestHp then
                bestSafe, bestHp = h, h.hp
            end
        end
        local pick = bestSafe or healthiest
        if pick then return pick, pick.pos end
    end
    return heroes[1], heroes[1].pos
end

function Bridge:_computeSplitZonePos(bossPos)
    local heroes = self:_getAliveHeroes()
    if #heroes == 0 or not bossPos then return nil end
    local cx, cy, n = 0.0, 0.0, 0
    for _, h in ipairs(heroes) do
        if h.pos then
            cx = cx + h.pos.x
            cy = cy + h.pos.y
            n = n + 1
        end
    end
    if n == 0 then return nil end
    cx, cy = cx / n, cy / n
    -- Approach toward a wedge slightly offset from team centroid perpendicular to boss-centroid ray
    local dx, dy = cx - bossPos.x, cy - bossPos.y
    local len = math.sqrt(dx * dx + dy * dy)
    local nx, ny = 1.0, 0.0
    if len > 1.0 then nx, ny = dx / len, dy / len end
    local side = (math.floor(self._stats.elapsed / 3.0) % 2 == 0) and 1.0 or -1.0
    local gx = cx - nx * 160.0 + (-ny) * side * 220.0
    local gy = cy - ny * 160.0 + nx * side * 220.0
    local center = (self.runtime and self.runtime.modules and self.runtime.modules.Arena and self.runtime.modules.Arena.center) or { x = 0, y = 0, z = 0 }
    local clamped = ArenaCfg.clampPointToCourt(center, toVec(gx, gy, bossPos.z or 0))
    return clamped
end

function Bridge:_installWrappers()
    local rt = self.runtime
    if not rt then return end
    installDamageHook()

    local bossAI = rt.bossAI
    if bossAI and self._hookedBossAI ~= bossAI then
        self._hookedBossAI = bossAI
        self._origBossSelectAttack = bossAI.selectAttack
        local bridge = self
        bossAI.selectAttack = function(selfAI, bossState, eligiblePatterns, ctx, world)
            local patId, origHint = bridge._origBossSelectAttack(selfAI, bossState, eligiblePatterns, ctx, world)
            if not bridge._active or not patId then
                return patId, origHint
            end
            bridge._stats.bossAttackHints = bridge._stats.bossAttackHints + 1

            -- STRICT INVARIANT: never override while mid-cast/mid-windup/busy
            local ent = bossState and bossState.entity
            if isBossBusyOrCasting(bossState, ent) then
                return patId, origHint
            end

            -- DEFER_BOSS_AI or baseline mode: pass through unmodified BossAI hint!
            local act = bridge.currentAction
            if bridge.mode == "baseline" or act == 4 then
                bridge._stats.bossAttackHintsDeferred = bridge._stats.bossAttackHintsDeferred + 1
                if origHint and origHint.playerId ~= nil then
                    bridge:_recordHeroTargetSelection(origHint.playerId)
                end
                return patId, origHint
            end

            -- v2 safety gate: never override attack target hints during signature mechanics/recovery/channel
            if bridge.obsVersion == 2 and not bridge:_isBossMechanicSafe(bossState, ent) then
                bridge._stats.mechanicOverridesBlocked = (bridge._stats.mechanicOverridesBlocked or 0) + 1
                bridge._stats.bossAttackHintsDeferred = bridge._stats.bossAttackHintsDeferred + 1
                if origHint and origHint.playerId ~= nil then
                    bridge:_recordHeroTargetSelection(origHint.playerId)
                end
                return patId, origHint
            end

            local bPos = posOf(ent)
            local pick, pickPos = bridge:_chooseTacticalHero(bPos, act)
            if not pick then
                return patId, origHint
            end
            bridge:_recordHeroTargetSelection(pick.pid)
            -- Preserve targetBoss hint (e.g. ogre_duo frost_shield) so boss rules stay 100% intact!
            local newHint = {
                target = pick.entity,
                pos = pickPos,
                playerId = pick.pid,
                targetBoss = origHint and origHint.targetBoss or nil,
                force = origHint and origHint.force or nil,
            }
            return patId, newHint
        end
    end

    local dir = rt.aiDirector
    if dir and self._hookedDir ~= dir then
        self._hookedDir = dir
        self._origDirSelectTarget = dir.selectTarget
        self._origDirSelectBehavior = dir.selectUnitBehavior
        local bridge = self

        dir.selectTarget = function(selfDir, unit, candidates, ctx, world)
            if not bridge._active or not isValid(unit) or not unit.boss then
                return bridge._origDirSelectTarget(selfDir, unit, candidates, ctx, world)
            end
            local bState = bridge:_getBossByEntity(unit)
            if isBossBusyOrCasting(bState, unit) then
                return bridge._origDirSelectTarget(selfDir, unit, candidates, ctx, world)
            end
            local act = bridge.currentAction
            if bridge.mode == "baseline" or act == 4 then
                return bridge._origDirSelectTarget(selfDir, unit, candidates, ctx, world)
            end
            -- v2 safety gate + per-boss switch cooldown to stop target ping-ponging mid-mechanic
            if bridge.obsVersion == 2 then
                if not bridge:_isBossMechanicSafe(bState, unit) then
                    bridge._stats.mechanicOverridesBlocked = (bridge._stats.mechanicOverridesBlocked or 0) + 1
                    return bridge._origDirSelectTarget(selfDir, unit, candidates, ctx, world)
                end
                local key = (bState and bState.id) or tostring(unit)
                local nowT = bridge._stats.elapsed or 0.0
                local cached = bridge._bossTargetCache[key]
                if cached and cached.act == act and (nowT - cached.t) < 1.0 and isAlive(cached.entity) then
                    return cached.entity
                end
                local pick = bridge:_chooseTacticalHero(posOf(unit), act)
                if pick and isAlive(pick.entity) then
                    if not cached or cached.entity ~= pick.entity then
                        bridge._stats.safeTargetSwitches = (bridge._stats.safeTargetSwitches or 0) + 1
                    end
                    bridge._bossTargetCache[key] = { entity = pick.entity, pid = pick.pid, act = act, t = nowT }
                    bridge:_recordHeroTargetSelection(pick.pid)
                    return pick.entity
                end
                return bridge._origDirSelectTarget(selfDir, unit, candidates, ctx, world)
            end
            local pick = bridge:_chooseTacticalHero(posOf(unit), act)
            if pick and isAlive(pick.entity) then
                bridge:_recordHeroTargetSelection(pick.pid)
                return pick.entity
            end
            return bridge._origDirSelectTarget(selfDir, unit, candidates, ctx, world)
        end

        dir.selectUnitBehavior = function(selfDir, unit, target, dist, ctx, world)
            if not bridge._active or not isValid(unit) or not unit.boss then
                return bridge._origDirSelectBehavior(selfDir, unit, target, dist, ctx, world)
            end
            local bState = bridge:_getBossByEntity(unit)
            if isBossBusyOrCasting(bState, unit) then
                return bridge._origDirSelectBehavior(selfDir, unit, target, dist, ctx, world)
            end
            local act = bridge.currentAction
            if bridge.mode == "baseline" or act ~= 2 then
                return bridge._origDirSelectBehavior(selfDir, unit, target, dist, ctx, world)
            end
            -- v2: never pull Enigma/Razor away from active mechanics; gate repositioning by safe idle window + cooldown
            if bridge.obsVersion == 2 then
                if not bridge:_isBossMechanicSafe(bState, unit) then
                    return bridge._origDirSelectBehavior(selfDir, unit, target, dist, ctx, world)
                end
                local key = (bState and bState.id) or tostring(unit)
                local nowT = bridge._stats.elapsed or 0.0
                local lastOrd = bridge._bossOrderCooldowns[key] or -100.0
                if (nowT - lastOrd) < 2.0 then
                    return bridge._origDirSelectBehavior(selfDir, unit, target, dist, ctx, world)
                end
                if dist and dist > 260.0 then
                    local zonePos = bridge:_computeSplitZonePos(posOf(unit))
                    if zonePos then
                        bridge._bossOrderCooldowns[key] = nowT
                        bridge._stats.nonCastOrdersIssued = bridge._stats.nonCastOrdersIssued + 1
                        return { action = "move", pos = zonePos }
                    end
                end
                return bridge._origDirSelectBehavior(selfDir, unit, target, dist, ctx, world)
            end
            -- SPLIT_TEAM_ZONE non-cast repositioning intent for Arena.step bosses (Enigma / Razor) (v1 legacy)
            if dist and dist > 260.0 then
                local zonePos = bridge:_computeSplitZonePos(posOf(unit))
                if zonePos then
                    bridge._stats.nonCastOrdersIssued = bridge._stats.nonCastOrdersIssued + 1
                    return { action = "move", pos = zonePos }
                end
            end
            return bridge._origDirSelectBehavior(selfDir, unit, target, dist, ctx, world)
        end
    end

    -- Non-invasive stack-safe CC-blocked observer for obsV2 feature 28 (does not alter filter outcome!)
    local BI = getBossImmunity()
    if BI and type(BI.filterModifierGained) == "function" and not self._wrappedFilterMod then
        self._origFilterMod = BI.filterModifierGained
        local bridge = self
        local wrapped = function(ft)
            local allow = bridge._origFilterMod(ft)
            if bridge._active and allow == false and ft and ft.entindex_parent_const and EntIndexToHScript then
                local okP, parent = pcall(EntIndexToHScript, ft.entindex_parent_const)
                if okP and isValid(parent) and BI.isBoss and BI.isBoss(parent) then
                    local st = bridge._stats
                    if st then
                        st.ccBlockedTotal = (st.ccBlockedTotal or 0) + 1
                        if st.ccBlockedRecent then
                            st.ccBlockedRecent[#st.ccBlockedRecent + 1] = st.elapsed or 0.0
                        end
                    end
                end
            end
            return allow
        end
        self._wrappedFilterMod = wrapped
        BI.filterModifierGained = wrapped
    end
end

function Bridge:attach(runtime)
    self.runtime = runtime
    self:_resetStats()
    self._bossOrderCooldowns = {}
    self._bossTargetCache = {}
    self.currentAction = 4
    self._active = true
    _ACTIVE_BRIDGE = self
    self:_installWrappers()
    self:_snapshotBossInvariants()

    -- Seed initial hero positions for displacement measurement
    for _, h in ipairs(self:_getAliveHeroes()) do
        if h.pos then self._stats.prevHeroPos[h.pid] = { x = h.pos.x, y = h.pos.y } end
    end
    self._stats.prevHeroDeaths = runtime and runtime.heroDeaths or 0
end

function Bridge:detach()
    self._active = false
    if _ACTIVE_BRIDGE == self then _ACTIVE_BRIDGE = nil end
    if self._hookedBossAI and self._origBossSelectAttack then
        self._hookedBossAI.selectAttack = self._origBossSelectAttack
    end
    if self._hookedDir then
        if self._origDirSelectTarget then self._hookedDir.selectTarget = self._origDirSelectTarget end
        if self._origDirSelectBehavior then self._hookedDir.selectUnitBehavior = self._origDirSelectBehavior end
    end
    local BI = getBossImmunity()
    if BI and self._wrappedFilterMod and BI.filterModifierGained == self._wrappedFilterMod and self._origFilterMod then
        BI.filterModifierGained = self._origFilterMod
    end
    self._hookedBossAI = nil
    self._hookedDir = nil
    self._origBossSelectAttack = nil
    self._origDirSelectTarget = nil
    self._origDirSelectBehavior = nil
    self._origFilterMod = nil
    self._wrappedFilterMod = nil
    self._bossOrderCooldowns = {}
    self._bossTargetCache = {}
end

function Bridge:applyAction(actionId)
    local a = math.floor(tonumber(actionId) or 4)
    if a < 0 or a >= Bridge.ACT_DIM then a = 4 end
    self.currentAction = a
    self._stats.lastAction = a
    self._stats.actionCounts[a] = (self._stats.actionCounts[a] or 0) + 1

    if self.mode == "baseline" or a == 4 then return a end

    -- Apply strictly guarded non-cast repositioning.
    -- v2 (Pkg9): NEVER fire blind 1 Hz MoveToTargetToAttack on non-wcDuo bosses (Enigma / Razor);
    --   those bosses are steered strictly via mechanic-safe bossAI.selectAttack & dir.selectTarget hooks.
    --   For wcDuo (ogre_duo), gate MoveToPosition to safe non-channel windows with a per-boss cooldown.
    -- v1 (legacy Stage 9): preserved verbatim for Stage 9 QA parity.
    for _, b in ipairs(self:_getBosses()) do
        local u = b and b.entity
        if b and b.alive and isValid(u) and isAlive(u) then
            local canAct = (self.obsVersion == 2) and self:_isBossMechanicSafe(b, u) or (not isBossBusyOrCasting(b, u))
            if canAct then
                local bPos = posOf(u)
                if bPos then
                    if self.obsVersion == 2 then
                        if u.wcDuo and u.MoveToPosition then
                            local key = b.id or tostring(u)
                            local nowT = self._stats.elapsed or 0.0
                            local lastOrd = self._bossOrderCooldowns[key] or -100.0
                            if (nowT - lastOrd) >= 1.5 then
                                if a == 2 then
                                    local zp = self:_computeSplitZonePos(bPos)
                                    if zp then
                                        u:MoveToPosition(zp)
                                        self._bossOrderCooldowns[key] = nowT
                                        self._stats.nonCastOrdersIssued = self._stats.nonCastOrdersIssued + 1
                                    end
                                elseif a == 1 or a == 3 then
                                    local pick, pickPos = self:_chooseTacticalHero(bPos, a)
                                    if pick and pickPos and dist2D(bPos, pickPos) > 220.0 then
                                        local center = (self.runtime and self.runtime.modules and self.runtime.modules.Arena and self.runtime.modules.Arena.center) or { x = 0, y = 0, z = 0 }
                                        local clamped = ArenaCfg.clampPointToCourt(center, toVec(pickPos.x, pickPos.y, pickPos.z or 0))
                                        u:MoveToPosition(clamped)
                                        self._bossOrderCooldowns[key] = nowT
                                        self._stats.nonCastOrdersIssued = self._stats.nonCastOrdersIssued + 1
                                        self:_recordHeroTargetSelection(pick.pid)
                                    end
                                end
                            end
                        end
                    else
                        if a == 2 and u.wcDuo and u.MoveToPosition then
                            local zp = self:_computeSplitZonePos(bPos)
                            if zp then
                                u:MoveToPosition(zp)
                                self._stats.nonCastOrdersIssued = self._stats.nonCastOrdersIssued + 1
                            end
                        elseif (a == 1 or a == 3) and u.wcDuo and u.MoveToPosition then
                            local pick, pickPos = self:_chooseTacticalHero(bPos, a)
                            if pick and pickPos and dist2D(bPos, pickPos) > 220.0 then
                                local center = (self.runtime and self.runtime.modules and self.runtime.modules.Arena and self.runtime.modules.Arena.center) or { x = 0, y = 0, z = 0 }
                                local clamped = ArenaCfg.clampPointToCourt(center, toVec(pickPos.x, pickPos.y, pickPos.z or 0))
                                u:MoveToPosition(clamped)
                                self._stats.nonCastOrdersIssued = self._stats.nonCastOrdersIssued + 1
                                self:_recordHeroTargetSelection(pick.pid)
                            end
                        elseif not u.wcDuo and (a == 0 or a == 1 or a == 3) and u.MoveToTargetToAttack then
                            local pick = self:_chooseTacticalHero(bPos, a)
                            if pick and isAlive(pick.entity) then
                                u:MoveToTargetToAttack(pick.entity)
                                self._stats.nonCastOrdersIssued = self._stats.nonCastOrdersIssued + 1
                                self:_recordHeroTargetSelection(pick.pid)
                            end
                        end
                    end
                end
            elseif self.obsVersion == 2 then
                self._stats.mechanicOverridesBlocked = (self._stats.mechanicOverridesBlocked or 0) + 1
            end
        end
    end
    return a
end

function Bridge:buildObs()
    local obs = self._obsScratch
    local heroes = self:_getAliveHeroes()
    local bosses = self:_getBosses()
    local st = self._stats

    local totalBosses = math.max(1, #bosses)
    local aliveBosses = 0
    local busyBosses = 0
    local bossHpSum = 0.0
    local bPosRef = nil
    for _, b in ipairs(bosses) do
        local u = b and b.entity
        if b and isValid(u) and isAlive(u) then
            aliveBosses = aliveBosses + 1
            bossHpSum = bossHpSum + hpRatioOf(u)
            if isBossBusyOrCasting(b, u) then busyBosses = busyBosses + 1 end
            if not bPosRef then bPosRef = posOf(u) end
        end
    end

    local aliveHeroes = #heroes
    local hpSum, hpMin, hpMax = 0.0, 1.0, 0.0
    local rangedAlive = 0
    local clustered = 0
    local distSum, minDist, maxDist = 0.0, math.huge, 0.0

    for i = 1, aliveHeroes do
        local h = heroes[i]
        hpSum = hpSum + h.hp
        if h.hp < hpMin then hpMin = h.hp end
        if h.hp > hpMax then hpMax = h.hp end
        if h.ranged then rangedAlive = rangedAlive + 1 end
        if h.pos then
            local nearAlly = math.huge
            for j = 1, aliveHeroes do
                if i ~= j and heroes[j].pos then
                    local da = dist2D(h.pos, heroes[j].pos)
                    if da < nearAlly then nearAlly = da end
                end
            end
            if nearAlly < 420.0 then clustered = clustered + 1 end
            if bPosRef then
                local db = dist2D(bPosRef, h.pos)
                distSum = distSum + db
                if db < minDist then minDist = db end
                if db > maxDist then maxDist = db end
            end
        end
    end
    if aliveHeroes == 0 then
        hpMin, hpMax = 0.0, 0.0
    end
    local hpMean = (aliveHeroes > 0) and (hpSum / aliveHeroes) or 0.0
    local avgDist = (aliveHeroes > 0 and bPosRef) and (distSum / aliveHeroes) or 600.0
    if minDist == math.huge then minDist = 600.0 end

    local hazards = (self.runtime and self.runtime.manager and self.runtime.manager.objects and self.runtime.manager.objects.getHazards and self.runtime.manager.objects:getHazards()) or {}
    local activeTelegraphs = 0
    local bossTeam = DOTA_TEAM_BADGUYS or 3
    for i = 1, #hazards do
        local hz = hazards[i]
        if type(hz) == "table" and (hz.telegraph or hz.team == bossTeam) then
            activeTelegraphs = activeTelegraphs + 1
        end
    end

    -- Prune recent hit window to last 12s
    local recentCounts = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 }
    local kept = {}
    for i = 1, #st.recentHitEvents do
        local ev = st.recentHitEvents[i]
        if st.elapsed - ev.t <= 12.0 then
            kept[#kept + 1] = ev
            recentCounts[ev.pid] = (recentCounts[ev.pid] or 0) + 1
        end
    end
    st.recentHitEvents = kept
    local entNorm = normalizedEntropy4(recentCounts)

    local uptimeSum = 0.0
    for i = 1, #st.recentUptimeWindow do uptimeSum = uptimeSum + st.recentUptimeWindow[i] end
    local recentUptime = (#st.recentUptimeWindow > 0) and (uptimeSum / #st.recentUptimeWindow) or 0.5

    obs[1]  = clamp((aliveBosses > 0 and (bossHpSum / aliveBosses) or 0.0) * 2.0 - 1.0, -2.0, 2.0)
    obs[2]  = clamp((aliveBosses / totalBosses) * 2.0 - 1.0, -2.0, 2.0)
    obs[3]  = clamp((aliveHeroes / 4.0) * 2.0 - 1.0, -2.0, 2.0)
    obs[4]  = clamp(hpMean * 2.0 - 1.0, -2.0, 2.0)
    obs[5]  = clamp(hpMin * 2.0 - 1.0, -2.0, 2.0)
    obs[6]  = clamp((hpMax - hpMin) * 2.0, -2.0, 2.0)
    obs[7]  = clamp((aliveHeroes > 0 and (clustered / aliveHeroes) or 0.0) * 2.0 - 1.0, -2.0, 2.0)
    obs[8]  = clamp((avgDist - 600.0) / 500.0, -2.0, 2.0)
    obs[9]  = clamp((minDist - 350.0) / 400.0, -2.0, 2.0)
    obs[10] = clamp((maxDist - 850.0) / 500.0, -2.0, 2.0)
    obs[11] = clamp(activeTelegraphs / 3.0 - 0.5, -2.0, 2.0)
    obs[12] = clamp((aliveBosses > 0 and (busyBosses / aliveBosses) or 0.0) * 2.0 - 1.0, -2.0, 2.0)
    obs[13] = clamp(entNorm * 2.0 - 1.0, -2.0, 2.0)
    obs[14] = clamp((aliveHeroes > 0 and (rangedAlive / aliveHeroes) or 0.0) * 2.0 - 1.0, -2.0, 2.0)
    obs[15] = clamp((st.lastAction / 2.0) - 1.0, -2.0, 2.0)
    obs[16] = clamp(recentUptime * 2.0 - 1.0, -2.0, 2.0)

    local outDim = self:getObsDim()
    if outDim == Bridge.OBS_DIM_V2 then
        local flags = self:_getBossMechanicFlags()
        local fam = flags.family

        -- Partner alive HP (for ogre_duo: min HP frac among pair when both alive, else 0.0)
        local partnerAliveHp = 0.0
        if fam == "ogre_duo" and aliveBosses >= 2 then
            local minBossHp = 1.0
            for _, b in ipairs(bosses) do
                local u = b and b.entity
                if b and isValid(u) and isAlive(u) then
                    local hr = hpRatioOf(u)
                    if hr < minBossHp then minBossHp = hr end
                end
            end
            partnerAliveHp = minBossHp
        end

        -- Prune recent blocked CC events to last 1.5s window (covers previous 1.0s decision slice cleanly)
        local keptCc = {}
        local ccList = st.ccBlockedRecent or {}
        for i = 1, #ccList do
            if (st.elapsed - ccList[i]) <= 1.5 then
                keptCc[#keptCc + 1] = ccList[i]
            end
        end
        st.ccBlockedRecent = keptCc

        local meleeAlive = math.max(0, aliveHeroes - rangedAlive)
        local rangedRatio = (aliveHeroes > 0) and (rangedAlive / aliveHeroes) or 0.0

        obs[17] = (fam == "ogre_duo") and 1.0 or 0.0
        obs[18] = (fam == "enigma") and 1.0 or 0.0
        obs[19] = (fam == "razor") and 1.0 or 0.0
        obs[20] = (fam == "other") and 1.0 or 0.0
        obs[21] = clamp(partnerAliveHp, 0.0, 1.0)
        obs[22] = clamp(flags.liveGenerators / 7.0, 0.0, 1.2)
        obs[23] = clamp(flags.liveEidolons / 12.0, 0.0, 1.2)
        obs[24] = flags.phaseOrRecovery and 1.0 or 0.0
        obs[25] = (busyBosses > 0) and 1.0 or 0.0
        obs[26] = clamp(rangedRatio, 0.0, 1.0)
        obs[27] = clamp(meleeAlive / 4.0, 0.0, 1.0)
        obs[28] = clamp(#keptCc / 5.0, 0.0, 1.0)
    end

    local copy = {}
    for i = 1, outDim do
        copy[i] = round6(obs[i] or 0.0)
    end
    return copy
end

function Bridge:checkBossCcLeaks()
    local BI = getBossImmunity()
    if not BI or type(BI.isBlockedModifier) ~= "function" then return 0 end
    local leaks = 0
    for _, b in ipairs(self:_getBosses()) do
        local u = b and b.entity
        if isAlive(u) and u.FindAllModifiers then
            local okM, mods = pcall(u.FindAllModifiers, u)
            if okM and type(mods) == "table" then
                for j = 1, #mods do
                    local m = mods[j]
                    if m and (not m.IsNull or not m:IsNull()) then
                        local mName = (m.GetName and m:GetName()) or ""
                        local caster = (m.GetCaster and m:GetCaster()) or nil
                        local okBlk, blk = pcall(BI.isBlockedModifier, mName, u, caster)
                        if okBlk and blk == true then
                            leaks = leaks + 1
                        end
                    end
                end
            end
        end
    end
    if leaks > 0 then
        self._stats.ccLeakedTotal = (self._stats.ccLeakedTotal or 0) + leaks
    end
    return leaks
end

function Bridge:stepReward(sliceDt)
    local st = self._stats
    st.elapsed = st.elapsed + (tonumber(sliceDt) or Bridge.DECISION_CADENCE)
    st.steps = st.steps + 1

    self:_verifyBossInvariants()
    self:checkBossCcLeaks()

    local heroes = self:_getAliveHeroes()
    local bosses = self:_getBosses()
    local aliveHeroes = #heroes

    -- 1. target_pressure_spread (0.35): recent hit/target entropy + forced hero displacement
    local recentCounts = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 }
    for i = 1, #st.recentHitEvents do
        local ev = st.recentHitEvents[i]
        if st.elapsed - ev.t <= 12.0 then
            recentCounts[ev.pid] = (recentCounts[ev.pid] or 0) + 1
        end
    end
    local spreadEnt = normalizedEntropy4(recentCounts)
    local moveSum, moveN = 0.0, 0
    for _, h in ipairs(heroes) do
        if h.pos then
            local prev = st.prevHeroPos[h.pid]
            if prev then
                moveSum = moveSum + clamp(dist2D(h.pos, prev) / 220.0, 0.0, 1.0)
                moveN = moveN + 1
            end
            st.prevHeroPos[h.pid] = { x = h.pos.x, y = h.pos.y }
        end
    end
    local forcedMove = (moveN > 0) and (moveSum / moveN) or 0.0
    st.forcedMoveNormSum = st.forcedMoveNormSum + forcedMove
    local targetPressureSpread = 0.60 * spreadEnt + 0.40 * forcedMove

    -- 2. telegraph_engagement_quality (0.25): reward telegraphs threatening multiple heroes without unfair stacking
    local hazards = (self.runtime and self.runtime.manager and self.runtime.manager.objects and self.runtime.manager.objects.getHazards and self.runtime.manager.objects:getHazards()) or {}
    local bossTeam = DOTA_TEAM_BADGUYS or 3
    local bestTelScore = 0.0
    local foundTel = false
    local overlappingSevere = 0
    for i = 1, #hazards do
        local hz = hazards[i]
        if type(hz) == "table" and hz.pos and (hz.telegraph or hz.team == bossTeam) then
            foundTel = true
            local rad = math.max(120.0, tonumber(hz.radius) or 220.0)
            local engaged = 0
            for _, h in ipairs(heroes) do
                if h.pos and dist2D(h.pos, hz.pos) <= rad + 260.0 then
                    engaged = engaged + 1
                end
            end
            local sc = (engaged >= 3) and 1.0 or ((engaged == 2) and 0.80 or ((engaged == 1) and 0.45 or 0.10))
            if sc > bestTelScore then bestTelScore = sc end
            if hz.telegraph and (tonumber(hz.severity) or 1) >= 2 then
                overlappingSevere = overlappingSevere + 1
            end
        end
    end
    local telegraphQ
    if foundTel then
        telegraphQ = bestTelScore
        if overlappingSevere >= 3 then telegraphQ = math.max(0.0, telegraphQ - 0.15) end
    else
        local inRange = 0
        for _, h in ipairs(heroes) do
            if h.pos then
                for _, b in ipairs(bosses) do
                    if b.alive and isAlive(b.entity) then
                        local bp = posOf(b.entity)
                        if bp and dist2D(h.pos, bp) <= 850.0 then
                            inRange = inRange + 1
                            break
                        end
                    end
                end
            end
        end
        telegraphQ = (aliveHeroes > 0) and (0.50 * (inRange / aliveHeroes)) or 0.0
    end

    -- 3. sustained_combat_tempo (0.25): active damage exchange + proximity (avoiding dead kite loops)
    local activeDmg = ((st.elapsed - st.lastDmgEventAt) <= 3.0 or (st.elapsed - st.lastBossHitAt) <= 3.0) and 1.0 or 0.0
    local minBossHeroDist = math.huge
    for _, b in ipairs(bosses) do
        if b.alive and isAlive(b.entity) then
            local bp = posOf(b.entity)
            if bp then
                for _, h in ipairs(heroes) do
                    if h.pos then
                        local d = dist2D(bp, h.pos)
                        if d < minBossHeroDist then minBossHeroDist = d end
                    end
                end
            end
        end
    end
    local closeContact = (minBossHeroDist <= 700.0) and 1.0 or clamp(1.0 - (minBossHeroDist - 700.0) / 600.0, 0.0, 1.0)
    local tempo = 0.55 * activeDmg + 0.45 * closeContact
    st.recentUptimeWindow[#st.recentUptimeWindow + 1] = activeDmg
    if #st.recentUptimeWindow > 8 then table.remove(st.recentUptimeWindow, 1) end

    -- 4. fair_danger_close_call (0.15): reward exciting close calls (0.25..0.60), penalize instant multi-deaths/wipes
    local minHp = 1.0
    if aliveHeroes > 0 then
        for _, h in ipairs(heroes) do
            if h.hp < minHp then minHp = h.hp end
        end
    else
        minHp = 0.0
    end
    if minHp < st.minHeroHpSeen then st.minHeroHpSeen = minHp end

    local closeCall
    if minHp >= CLOSE_CALL_LO and minHp <= CLOSE_CALL_HI then
        closeCall = 1.0
        st.closeCallSteps = st.closeCallSteps + 1
    elseif minHp > CLOSE_CALL_HI then
        closeCall = clamp(1.0 - (minHp - CLOSE_CALL_HI) / 0.40, 0.15, 1.0)
    else
        closeCall = clamp(minHp / CLOSE_CALL_LO, 0.0, 0.45)
    end

    local curDeaths = (self.runtime and self.runtime.heroDeaths) or 0
    local deathsThisStep = math.max(0, curDeaths - st.prevHeroDeaths)
    st.prevHeroDeaths = curDeaths
    st.heroDeathsTotal = curDeaths

    local unfairPenalty = 0.0
    if deathsThisStep >= 2 then
        unfairPenalty = unfairPenalty + 0.50 * (deathsThisStep - 1)
        st.multiDeathSteps = st.multiDeathSteps + 1
    end
    if aliveHeroes == 0 then
        unfairPenalty = unfairPenalty + 0.30
    end

    local reward =
        Bridge.REWARD_WEIGHTS.target_pressure_spread * targetPressureSpread +
        Bridge.REWARD_WEIGHTS.telegraph_engagement_quality * telegraphQ +
        Bridge.REWARD_WEIGHTS.sustained_combat_tempo * tempo +
        Bridge.REWARD_WEIGHTS.fair_danger_close_call * closeCall -
        unfairPenalty

    st.spreadSum = st.spreadSum + targetPressureSpread
    st.telegraphQSum = st.telegraphQSum + telegraphQ
    st.tempoSum = st.tempoSum + tempo
    st.closeCallSum = st.closeCallSum + closeCall
    st.unfairPenaltySum = st.unfairPenaltySum + unfairPenalty
    st.rewardSum = st.rewardSum + reward

    return round6(reward)
end

function Bridge:getEpisodeMetrics()
    local st = self._stats
    local n = math.max(1, st.steps)
    local epHitEntropy = normalizedEntropy4(st.episodeHeroHitCounts)
    local epTgtEntropy = normalizedEntropy4(st.episodeTargetCounts)
    local totalAct = 0
    local actDist = {}
    for a = 0, Bridge.ACT_DIM - 1 do
        local c = st.actionCounts[a] or 0
        totalAct = totalAct + c
    end
    for a = 0, Bridge.ACT_DIM - 1 do
        actDist[Bridge.ACTION_NAMES[a]] = (totalAct > 0) and round6((st.actionCounts[a] or 0) / totalAct) or 0.0
    end
    local adStats = (self.runtime and self.runtime.adapter and self.runtime.adapter.getStats and self.runtime.adapter.getStats()) or {}
    local rtErrs = (adStats.runtimeErrors or 0) + (st.runtimeErrors or 0)

    local bossHpRemSum, bossN = 0.0, 0
    for _, b in ipairs(self:_getBosses()) do
        bossN = bossN + 1
        bossHpRemSum = bossHpRemSum + ((b.alive and isAlive(b.entity)) and hpRatioOf(b.entity) or 0.0)
    end

    return {
        dramatic_score = round6(st.rewardSum / n),
        reward_sum = round6(st.rewardSum),
        target_pressure_spread = round6(st.spreadSum / n),
        telegraph_engagement_quality = round6(st.telegraphQSum / n),
        sustained_combat_tempo = round6(st.tempoSum / n),
        fair_danger_close_call = round6(st.closeCallSum / n),
        unfair_penalty = round6(st.unfairPenaltySum / n),
        episode_hit_entropy = round6(epHitEntropy),
        episode_target_entropy = round6(epTgtEntropy),
        mean_forced_move = round6(st.forcedMoveNormSum / n),
        close_call_steps = st.closeCallSteps,
        multi_death_steps = st.multiDeathSteps,
        hero_deaths = st.heroDeathsTotal,
        min_hero_hp_seen = round6(st.minHeroHpSeen),
        boss_avg_hp_remaining = round6(bossN > 0 and (bossHpRemSum / bossN) or 0.0),
        total_boss_dmg_dealt = round6(st.totalBossDmgDealt),
        total_hero_dmg_to_boss = round6(st.totalHeroDmgToBoss),
        boss_attack_hints = st.bossAttackHints,
        boss_attack_hints_deferred = st.bossAttackHintsDeferred,
        non_cast_orders_issued = st.nonCastOrdersIssued,
        safe_target_switches = st.safeTargetSwitches or 0,
        mechanic_overrides_blocked = st.mechanicOverridesBlocked or 0,
        boss_cc_blocked_internal = st.ccBlockedTotal or 0,
        boss_cc_blocked = st.ccBlockedTotal or 0,
        boss_cc_leaked = st.ccLeakedTotal or 0,
        obs_version = self.obsVersion,
        obs_dim = self:getObsDim(),
        telegraph_violations = st.telegraphViolations,
        mutated_boss_stats = st.mutatedBossStats,
        action_distribution = actDist,
        action_counts = {
            [0] = st.actionCounts[0] or 0,
            [1] = st.actionCounts[1] or 0,
            [2] = st.actionCounts[2] or 0,
            [3] = st.actionCounts[3] or 0,
            [4] = st.actionCounts[4] or 0,
        },
        steps = st.steps,
        duration_s = round6(st.elapsed),
        runtime_errors = rtErrs,
    }
end

-- Persistent stdio JSON-line worker for train_boss_tactics_ppo.py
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
    local HeroPolicyBridge = require("hero_policy_bridge")

    local function send(obj)
        real_stdout:write(json.encode(obj) .. "\n")
        real_stdout:flush()
    end

    local runtime = nil
    local heroBridge = nil
    local bossBridge = Bridge.new()
    local epState = {
        scenario = "ogre_duo",
        heroMode = "scripted",
        heroStrategy = "balanced",
        mode = "baseline",
        decisionDt = Bridge.DECISION_CADENCE,
        subDt = 0.1,
        maxSteps = 45,
        stepCount = 0,
        done = false,
        outcome = "init",
        lastObs = nil,
    }

    local function advanceSlice(dt)
        local remaining = math.max(0.0, dt)
        local sub = epState.subDt
        while remaining > 1e-6 do
            local chunk = math.min(sub, remaining)
            if heroBridge then heroBridge:step(runtime, chunk) end
            runtime:tick(chunk)
            bossBridge:checkBossCcLeaks()
            remaining = remaining - chunk
        end
    end

    local function checkDone()
        local aliveHeroes = 0
        for pid = 0, 3 do
            if isAlive(runtime.team and runtime.team[pid]) then aliveHeroes = aliveHeroes + 1 end
        end
        if aliveHeroes == 0 then return true, "wipe" end
        if runtime.manager and runtime.manager:isComplete() then return true, "heroes_win" end
        if epState.stepCount >= epState.maxSteps then return true, "horizon" end
        return false, "running"
    end

    local function initEpisode(req)
        local seed = tonumber(req.seed) or 200
        epState.scenario = tostring(req.scenario or "ogre_duo")
        epState.heroMode = tostring(req.hero_mode or "scripted")
        epState.heroStrategy = tostring(req.hero_strategy or "balanced")
        epState.mode = tostring(req.mode or "baseline")
        epState.decisionDt = tonumber(req.decision_dt) or Bridge.DECISION_CADENCE
        epState.subDt = tonumber(req.sub_dt) or 0.1
        epState.maxSteps = tonumber(req.max_steps) or 45
        epState.stepCount = 0
        epState.done = false
        epState.outcome = "running"

        local teamPreset = tostring(req.team_preset or "v2_core")
        local giftMode = tostring(req.gift_mode or "all4")
        local heroPolicyPath = req.hero_policy_path
        local act = tonumber(req.act) or 1
        local densityMode = tostring(req.density_mode or "pkg9")
        local orderCadence = tonumber(req.order_cadence) or 0.2
        local useBridgeScripted = (req.use_bridge_scripted == true)

        bossBridge:detach()
        bossBridge._explicitObsVersion = (req.obs_version ~= nil)
        if req.obs_version ~= nil then
            bossBridge.obsVersion = (tonumber(req.obs_version) == 2) and 2 or 1
        else
            bossBridge.obsVersion = 1
        end
        if epState.mode == "lua_policy" then
            bossBridge:setMode("lua_policy", req.policy_path, req.obs_version and { obsVersion = req.obs_version } or nil)
        else
            bossBridge:setMode(epState.mode, nil, req.obs_version and { obsVersion = req.obs_version } or nil)
        end

        if not runtime then
            runtime = Runtime.create({
                seed = seed,
                scenario = epState.scenario,
                teamPreset = teamPreset,
                giftMode = giftMode,
                act = act,
                densityMode = densityMode,
                orderCadence = orderCadence,
            })
        else
            runtime:reset({
                seed = seed,
                scenario = epState.scenario,
                teamPreset = teamPreset,
                giftMode = giftMode,
                act = act,
                densityMode = densityMode,
                orderCadence = orderCadence,
            })
        end
        epState.teamPreset = teamPreset
        epState.act = act
        epState.densityMode = densityMode

        if not heroBridge then
            heroBridge = HeroPolicyBridge.new({
                mode = "scripted",
                heroStrategy = epState.heroStrategy,
                useBridgeScripted = useBridgeScripted,
            })
        else
            heroBridge.useBridgeScripted = useBridgeScripted
        end
        heroBridge:attach(runtime)
        if epState.heroMode == "lua_policy" and heroPolicyPath then
            heroBridge:setMode("lua_policy", heroPolicyPath, { heroStrategy = epState.heroStrategy })
        else
            heroBridge:setMode("scripted", nil, { heroStrategy = epState.heroStrategy })
        end
        heroBridge:resetEpisode(runtime)

        bossBridge:attach(runtime)
        epState.lastObs = bossBridge:buildObs()
        return epState.lastObs
    end

    local function collectMetrics(seed)
        local m = bossBridge:getEpisodeMetrics()
        m.seed = seed
        m.scenario = epState.scenario
        m.team_preset = epState.teamPreset
        m.act = epState.act
        m.density_mode = epState.densityMode
        m.hero_mode = epState.heroMode
        m.hero_strategy = epState.heroStrategy
        m.mode = epState.mode
        m.outcome = epState.outcome
        return m
    end

    send({ ok = true, event = "ready", bridge = "boss_tactics_bridge", obs_dim = Bridge.OBS_DIM, obs_dim_v2 = Bridge.OBS_DIM_V2, act_dim = Bridge.ACT_DIM })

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
                    send({ ok = true, pong = true, obs_dim = Bridge.OBS_DIM, act_dim = Bridge.ACT_DIM })
                elseif cmd == "close" then
                    bossBridge:detach()
                    send({ ok = true, closed = true })
                    break
                elseif cmd == "reset" then
                    local okR, obs = pcall(initEpisode, req)
                    if okR then
                        send({ ok = true, obs = obs, done = false })
                    else
                        pcall(bossBridge.detach, bossBridge)
                        send({ ok = false, error = tostring(obs) })
                    end
                elseif cmd == "step" then
                    local okS, resp = pcall(function()
                        if epState.done then
                            return { obs = epState.lastObs, reward = 0.0, done = true, outcome = epState.outcome }
                        end
                        local act = bossBridge:applyAction(req.action)
                        advanceSlice(epState.decisionDt)
                        epState.stepCount = epState.stepCount + 1
                        local reward = bossBridge:stepReward(epState.decisionDt)
                        local nextObs = bossBridge:buildObs()
                        epState.lastObs = nextObs
                        local done, outcome = checkDone()
                        epState.done = done
                        epState.outcome = outcome
                        local out = { action = act, obs = nextObs, reward = reward, done = done, outcome = outcome }
                        if done then
                            out.metrics = collectMetrics(tonumber(req.seed) or 0)
                        end
                        return out
                    end)
                    if okS then
                        resp.ok = true
                        send(resp)
                    else
                        send({ ok = false, error = tostring(resp) })
                    end
                elseif cmd == "run_episode" then
                    local okE, res = pcall(function()
                        local obs = initEpisode(req)
                        local seed = tonumber(req.seed) or 200
                        local actionsTrace = {}
                        while not epState.done do
                            local act = 4
                            if epState.mode == "lua_policy" and bossBridge.policy then
                                act = bossBridge.policy.act(obs)
                            elseif epState.mode == "baseline" then
                                act = 4
                            end
                            bossBridge:applyAction(act)
                            actionsTrace[#actionsTrace + 1] = act
                            advanceSlice(epState.decisionDt)
                            epState.stepCount = epState.stepCount + 1
                            bossBridge:stepReward(epState.decisionDt)
                            obs = bossBridge:buildObs()
                            epState.lastObs = obs
                            local done, outcome = checkDone()
                            epState.done = done
                            epState.outcome = outcome
                        end
                        local m = collectMetrics(seed)
                        if req.include_trace then
                            m.actions_trace = actionsTrace
                        end
                        bossBridge:detach()
                        return m
                    end)
                    if okE then
                        send({ ok = true, metrics = res })
                    else
                        pcall(bossBridge.detach, bossBridge)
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
