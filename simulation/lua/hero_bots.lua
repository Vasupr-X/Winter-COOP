-- Autonomous Hero Team Bots for Winter Coop Simulation Lab
-- Drives the 4 spawned heroes (juggernaut, puck, bounty_hunter, sven) exclusively
-- through real ExecuteOrderFromTable orders so PlayerProfiler captures real order
-- telemetry and real wc_* hero abilities execute with real cooldowns & mana.

local ArenaCfg = require("winter.arena_cfg")
local HordeAI = require("winter.ai.horde_ai")

local HeroBots = {}
HeroBots.__index = HeroBots

HeroBots.STRATEGIES = {
    balanced = true,
    deathball = true,
    kiting_split = true,
    aggressive_focus = true,
}

local ROLE_PRIORITY_AGGRESSIVE = {
    support = 5,
    caster = 4,
    captain = 3,
    boss = 2,
    ranged = 1,
    melee = 0,
}

local QUADRANT_ANGLES = {
    [0] = math.rad(225), -- juggernaut SW
    [1] = math.rad(315), -- puck SE
    [2] = math.rad(135), -- bounty_hunter NW
    [3] = math.rad(45),  -- sven NE
}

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

local function normalize2D(dx, dy)
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1e-4 then return 1, 0, 0 end
    return dx / len, dy / len, len
end

local function inferEnemyRole(u)
    if not u then return "melee" end
    if u.boss or u.wcCategory == "boss" then return "boss" end
    return HordeAI.inferRole(u)
end

local function clampSafePos(runtime, x, y, z)
    local center = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }
    local clamped = ArenaCfg.clampPointToCourt(center, { x = x, y = y, z = z or center.z or -128 }, 120)
    local nav = runtime.nav
    if nav and nav.clampWalkable then
        local cx, cy, cz = nav:clampWalkable(clamped.x, clamped.y, 48)
        return Vector(cx, cy, cz)
    end
    return Vector(clamped.x, clamped.y, clamped.z or center.z or -128)
end

local function heroKind(h)
    local name = (h.GetUnitName and h:GetUnitName()) or ""
    if name:find("juggernaut", 1, true) then return "juggernaut" end
    if name:find("puck", 1, true) then return "puck" end
    if name:find("bounty_hunter", 1, true) then return "bounty_hunter" end
    if name:find("sven", 1, true) then return "sven" end
    return "unknown"
end

local function isHostileHazard(hz, hero)
    if not hz or not hz.pos or (tonumber(hz.radius) or 0) <= 0 then return false end
    local heroTeam = (hero.GetTeamNumber and hero:GetTeamNumber()) or DOTA_TEAM_GOODGUYS
    if hz.team ~= nil then
        return hz.team ~= heroTeam
    end
    local owner = hz.owner
    if owner and isValid(owner) then
        if owner.winterFoe == true or owner.boss == true then return true end
        if owner.GetTeamNumber and owner:GetTeamNumber() ~= heroTeam then return true end
    end
    -- Encounter hazards from trolls / ogre_duo always target heroes if unowned.
    local k = tostring(hz.kind or "")
    if k:find("troll", 1, true) or k:find("net", 1, true) or k:find("ogre", 1, true)
        or k:find("smash", 1, true) or k:find("leap", 1, true) or k:find("rock", 1, true)
        or k:find("fissure", 1, true) or k:find("blood_rite", 1, true) or k:find("calling", 1, true) then
        return true
    end
    return false
end

local function abilityReady(h, abName)
    if not isAlive(h) or not h.FindAbilityByName then return nil end
    if h.IsStunned and h:IsStunned() then return nil end
    if h.IsHexed and h:IsHexed() then return nil end
    if h.IsSilenced and h:IsSilenced() then return nil end
    local ab = h:FindAbilityByName(abName)
    if not ab or (ab.IsNull and ab:IsNull()) then return nil end
    if ab.IsHidden and ab:IsHidden() then return nil end
    if ab.IsFullyCastable and not ab:IsFullyCastable() then return nil end
    return ab
end

local function getCastRange(ab, fallback)
    if ab and ab.GetCastRange then
        local ok, r = pcall(ab.GetCastRange, ab, nil, nil)
        if ok and type(r) == "number" and r > 0 then return r end
    end
    return fallback or 600
end

local function issueOrder(self, h, order, label, target)
    order.Issuer = order.Issuer or (h.GetPlayerOwnerID and h:GetPlayerOwnerID()) or -1
    order.Units = order.Units or { ["0"] = h:entindex() }
    local ok = ExecuteOrderFromTable(order)
    if ok then
        self.ordersSent = self.ordersSent + 1
        local ot = order.OrderType
        if ot == DOTA_UNIT_ORDER_CAST_POSITION
            or ot == DOTA_UNIT_ORDER_CAST_TARGET
            or ot == DOTA_UNIT_ORDER_CAST_NO_TARGET then
            self.castsSent = self.castsSent + 1
            if order.AbilityName then
                self.castsByAbility[order.AbilityName] = (self.castsByAbility[order.AbilityName] or 0) + 1
            end
        end
    end
    h.wcBotAction = label or h.wcBotAction or "IDLE"
    h.wcBotTarget = target
    return ok
end

local function orderMove(self, h, st, now, posVec, label, target)
    local cur = getPos(h)
    if dist2D(cur, posVec) < 18 then
        h.wcBotAction = label or "HOLD"
        h.wcBotTarget = target
        return false
    end
    st.lastOrderAt = now
    st.lastMovePos = { x = posVec.x, y = posVec.y }
    return issueOrder(self, h, {
        OrderType = DOTA_UNIT_ORDER_MOVE_TO_POSITION,
        Position = posVec,
    }, label, target)
end

local function orderAttack(self, h, st, now, target, label)
    if not isAlive(target) then return false end
    st.lastOrderAt = now
    st.lastMovePos = nil
    return issueOrder(self, h, {
        OrderType = DOTA_UNIT_ORDER_ATTACK_TARGET,
        TargetIndex = target:entindex(),
    }, label or "ATTACK", target)
end

local function orderCastPos(self, h, st, now, ab, posVec, label, target)
    st.lastCastAt = now
    st.lastOrderAt = now
    local abName = ab.GetAbilityName and ab:GetAbilityName() or nil
    return issueOrder(self, h, {
        OrderType = DOTA_UNIT_ORDER_CAST_POSITION,
        AbilityIndex = ab:entindex(),
        AbilityName = abName,
        Position = posVec,
    }, label or "CAST", target)
end

local function orderCastTarget(self, h, st, now, ab, target, label)
    if not isAlive(target) then return false end
    st.lastCastAt = now
    st.lastOrderAt = now
    local abName = ab.GetAbilityName and ab:GetAbilityName() or nil
    return issueOrder(self, h, {
        OrderType = DOTA_UNIT_ORDER_CAST_TARGET,
        AbilityIndex = ab:entindex(),
        AbilityName = abName,
        TargetIndex = target:entindex(),
    }, label or "CAST", target)
end

local function orderCastNoTarget(self, h, st, now, ab, label, target)
    st.lastCastAt = now
    st.lastOrderAt = now
    local abName = ab.GetAbilityName and ab:GetAbilityName() or nil
    return issueOrder(self, h, {
        OrderType = DOTA_UNIT_ORDER_CAST_NO_TARGET,
        AbilityIndex = ab:entindex(),
        AbilityName = abName,
    }, label or "CAST", target)
end

function HeroBots.new(opts)
    opts = opts or {}
    local strat = tostring(opts.strategy or "balanced")
    if not HeroBots.STRATEGIES[strat] then strat = "balanced" end
    local self = setmetatable({
        strategy = strat,
        reactionDelay = tonumber(opts.reactionDelay) or 0.22,
        orderInterval = tonumber(opts.orderInterval) or 0.25,
        castInterval = tonumber(opts.castInterval) or 0.35,
        enabled = opts.enabled ~= false,
        states = {},
        ordersSent = 0,
        castsSent = 0,
        dodgesTriggered = 0,
        castsByAbility = {},
        _lastStepAt = nil,
    }, HeroBots)
    return self
end

function HeroBots:reset(opts)
    opts = opts or {}
    if opts.strategy and HeroBots.STRATEGIES[opts.strategy] then
        self.strategy = opts.strategy
    end
    if opts.enabled ~= nil then
        self.enabled = opts.enabled == true
    end
    self.states = {}
    self.ordersSent = 0
    self.castsSent = 0
    self.dodgesTriggered = 0
    self.castsByAbility = {}
    self._lastStepAt = nil
end

function HeroBots:setStrategy(strategy)
    if HeroBots.STRATEGIES[strategy] then
        self.strategy = strategy
        return true
    end
    return false
end

function HeroBots:_heroState(pid)
    local st = self.states[pid]
    if not st then
        st = {
            lastOrderAt = -100,
            lastCastAt = -100,
            hazardSeen = {},
            orbCastAt = -100,
            lastMovePos = nil,
            orbitSign = (pid % 2 == 0) and 1 or -1,
        }
        self.states[pid] = st
    end
    return st
end

local DESTRUCTIBLE_OBJECTIVE_NAMES = {
    npc_winter_meepo_hole = true,
    npc_winter_aa_snowman = true,
    npc_winter_enchanted_tree = true,
    npc_winter_phoenix_egg = true,
}

function HeroBots:_collectEnemies(runtime)
    local list = {}
    local seen = {}
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if isAlive(u) and not (u.IsInvulnerable and u:IsInvulnerable()) and not (u.IsOutOfGame and u:IsOutOfGame()) then
            local idx = u:entindex()
            if not seen[idx] then
                seen[idx] = true
                list[#list + 1] = {
                    unit = u,
                    pos = getPos(u),
                    role = inferEnemyRole(u),
                    idx = idx,
                }
            end
        end
    end
    if runtime and runtime.adapter and runtime.adapter.getUnits then
        local allUnits = runtime.adapter.getUnits() or {}
        local objs = {}
        for i = 1, #allUnits do
            local u = allUnits[i]
            if isAlive(u) and u.GetTeamNumber and u:GetTeamNumber() ~= 2 then
                local uname = u.GetUnitName and u:GetUnitName() or ""
                if DESTRUCTIBLE_OBJECTIVE_NAMES[uname] then
                    objs[#objs + 1] = u
                end
            end
        end
        table.sort(objs, function(a, b) return a:entindex() < b:entindex() end)
        for i = 1, #objs do
            local u = objs[i]
            local idx = u:entindex()
            if not seen[idx] and not (u.IsInvulnerable and u:IsInvulnerable()) and not (u.IsOutOfGame and u:IsOutOfGame()) then
                seen[idx] = true
                list[#list + 1] = {
                    unit = u,
                    pos = getPos(u),
                    role = "support",
                    idx = idx,
                }
            end
        end
    end
    return list
end

function HeroBots:_collectAliveHeroes(runtime)
    local list = {}
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isAlive(h) then
            list[#list + 1] = {
                pid = pid,
                unit = h,
                pos = getPos(h),
                kind = heroKind(h),
            }
        end
    end
    return list
end

function HeroBots:_computeHazardDodge(runtime, h, st, now, hazards)
    local hPos = getPos(h)
    local activeIds = {}
    local urgent = nil
    local worstPen = -math.huge
    local sumEx, sumEy = 0, 0

    for i = 1, #hazards do
        local hz = hazards[i]
        if isHostileHazard(hz, h) then
            local id = hz.id or (tostring(hz.kind) .. ":" .. tostring(math.floor(hz.pos.x)) .. ":" .. tostring(math.floor(hz.pos.y)))
            activeIds[id] = true
            local r = tonumber(hz.radius) or 160
            local d = dist2D(hPos, hz.pos)
            local pad = r + 85
            if d < pad then
                local seenAt = st.hazardSeen[id]
                if not seenAt then
                    st.hazardSeen[id] = now
                    seenAt = now
                end
                if (now - seenAt) >= self.reactionDelay then
                    local dx, dy = hPos.x - hz.pos.x, hPos.y - hz.pos.y
                    local ux, uy, len = normalize2D(dx, dy)
                    if len < 2 then
                        local ang = (h:entindex() % 8) * (math.pi / 4)
                        ux, uy = math.cos(ang), math.sin(ang)
                    end
                    local pen = pad - d
                    sumEx = sumEx + ux * (1 + pen / 100)
                    sumEy = sumEy + uy * (1 + pen / 100)
                    if pen > worstPen then
                        worstPen = pen
                        urgent = hz
                    end
                end
            else
                st.hazardSeen[id] = nil
            end
        end
    end

    -- Prune expired hazard timers
    for id in pairs(st.hazardSeen) do
        if not activeIds[id] then st.hazardSeen[id] = nil end
    end

    if not urgent then return nil end
    local ex, ey = normalize2D(sumEx, sumEy)
    local step = (tonumber(urgent.radius) or 160) + 150
    -- Try direct escape, then angled fallback if blocked near curb.
    local baseAng = math.atan2(ey, ex)
    local angles = { 0, 0.7, -0.7, 1.4, -1.4 }
    for i = 1, #angles do
        local a = baseAng + angles[i]
        local cand = clampSafePos(runtime, hPos.x + math.cos(a) * step, hPos.y + math.sin(a) * step, hPos.z)
        if dist2D(cand, urgent.pos) >= (tonumber(urgent.radius) or 160) + 40 then
            return cand
        end
    end
    return clampSafePos(runtime, hPos.x + ex * step, hPos.y + ey * step, hPos.z)
end

function HeroBots:_countEnemiesNear(enemies, pos, radius)
    local cnt = 0
    local rSq = radius * radius
    for i = 1, #enemies do
        local dx = enemies[i].pos.x - pos.x
        local dy = enemies[i].pos.y - pos.y
        if (dx * dx + dy * dy) <= rSq then cnt = cnt + 1 end
    end
    return cnt
end

function HeroBots:_selectTarget(kind, hPos, enemies, deathballAnchor)
    if #enemies == 0 then return nil end
    local strat = self.strategy
    local best, bestScore = nil, -math.huge

    for i = 1, #enemies do
        local e = enemies[i]
        local d = dist2D(hPos, e.pos)
        local score = 0
        if strat == "aggressive_focus" then
            local prio = ROLE_PRIORITY_AGGRESSIVE[e.role] or 0
            score = prio * 1000 - d
        elseif strat == "deathball" then
            local da = deathballAnchor and dist2D(deathballAnchor, e.pos) or d
            score = -da - d * 0.15
        elseif strat == "kiting_split" then
            score = -d
            if e.role == "captain" or e.role == "boss" then score = score + 80 end
        else -- "balanced"
            if kind == "bounty_hunter" then
                local prio = ROLE_PRIORITY_AGGRESSIVE[e.role] or 0
                score = prio * 450 - d
            elseif kind == "sven" then
                local cluster = self:_countEnemiesNear(enemies, e.pos, 260)
                score = cluster * 180 - d
                if e.role == "boss" then score = score + 220 end
            elseif kind == "puck" then
                local cluster = self:_countEnemiesNear(enemies, e.pos, 320)
                score = cluster * 150 - math.abs(d - 560) * 0.8
            else -- juggernaut
                score = -d
                if e.role == "captain" then score = score + 260
                elseif e.role == "boss" then score = score + 200
                elseif e.role == "support" then score = score + 180 end
            end
        end
        -- Deterministic tie-break using entindex
        score = score - (e.idx * 1e-4)
        if score > bestScore then
            bestScore = score
            best = e
        end
    end
    return best
end

function HeroBots:_tryCastAbilities(runtime, h, kind, st, now, target, enemies, escapingHazard)
    if (now - st.lastCastAt) < self.castInterval then return false end
    if (h.IsStunned and h:IsStunned()) or (h.IsHexed and h:IsHexed()) or (h.IsSilenced and h:IsSilenced()) then
        return false
    end

    local hPos = getPos(h)
    local hpPct = (h.GetHealthPercent and h:GetHealthPercent()) or 100
    local tgtPos = target and target.pos or nil
    local tgtDist = tgtPos and dist2D(hPos, tgtPos) or math.huge
    local nearCount = self:_countEnemiesNear(enemies, hPos, 320)

    if kind == "juggernaut" then
        if escapingHazard then
            local dash = abilityReady(h, "wc_dash")
            if dash then
                return orderCastPos(self, h, st, now, dash, escapingHazard, "DASH_ESC", target and target.unit or nil)
            end
        end
        if target then
            local dance = abilityReady(h, "wc_dance")
            if dance and nearCount >= 1 then
                return orderCastNoTarget(self, h, st, now, dance, "DANCE", target.unit)
            end
            local dash = abilityReady(h, "wc_dash")
            if dash and tgtDist <= getCastRange(dash, 900) and (tgtDist >= 220 or nearCount >= 2 or target.role == "boss") then
                local castPt = clampSafePos(runtime, tgtPos.x, tgtPos.y, tgtPos.z)
                return orderCastPos(self, h, st, now, dash, castPt, "DASH", target.unit)
            end
            local steps = abilityReady(h, "wc_steps")
            if steps and tgtDist <= getCastRange(steps, 900) and (tgtDist >= 180 or target.role == "boss" or target.role == "captain") then
                local castPt = clampSafePos(runtime, tgtPos.x, tgtPos.y, tgtPos.z)
                return orderCastPos(self, h, st, now, steps, castPt, "STEPS", target.unit)
            end
        end
    elseif kind == "puck" then
        local phase = abilityReady(h, "wc_phase")
        if phase and (escapingHazard ~= nil or hpPct < 65 or nearCount >= 2) then
            return orderCastNoTarget(self, h, st, now, phase, "PHASE", target and target.unit or nil)
        end
        -- Opportunistic jaunt after launching orb when escaping or repositioning
        if (now - st.orbCastAt) >= 0.45 and (now - st.orbCastAt) <= 1.6 then
            local jaunt = abilityReady(h, "wc_jaunt")
            if jaunt and (escapingHazard ~= nil or nearCount >= 2) then
                st.orbCastAt = -100
                return orderCastNoTarget(self, h, st, now, jaunt, "JAUNT", target and target.unit or nil)
            end
        end
        if target then
            local anchor = abilityReady(h, "wc_anchor")
            if anchor and tgtDist <= getCastRange(anchor, 750) then
                local cluster = self:_countEnemiesNear(enemies, tgtPos, 375)
                if cluster >= 2 or target.role == "boss" or target.role == "captain" then
                    local castPt = clampSafePos(runtime, tgtPos.x, tgtPos.y, tgtPos.z)
                    return orderCastPos(self, h, st, now, anchor, castPt, "ANCHOR", target.unit)
                end
            end
            local orb = abilityReady(h, "wc_orb")
            if orb and tgtDist <= math.min(getCastRange(orb, 1950), 1150) then
                local castPt = clampSafePos(runtime, tgtPos.x, tgtPos.y, tgtPos.z)
                if orderCastPos(self, h, st, now, orb, castPt, "ORB", target.unit) then
                    st.orbCastAt = now
                    return true
                end
            end
        end
    elseif kind == "bounty_hunter" then
        if target then
            local toss = abilityReady(h, "wc_toss")
            if toss and tgtDist <= getCastRange(toss, 525) then
                return orderCastTarget(self, h, st, now, toss, target.unit, "TOSS")
            end
            local track = abilityReady(h, "wc_track")
            if track and tgtDist <= getCastRange(track, 1000) and (target.role == "boss" or target.role == "captain") then
                return orderCastTarget(self, h, st, now, track, target.unit, "TRACK")
            end
        end
    elseif kind == "sven" then
        if target then
            local bolt = abilityReady(h, "wc_sven_storm_bolt")
            if bolt then
                local cr = getCastRange(bolt, 600)
                -- Prefer highest-cluster enemy within cast range
                local bestBolt, bestClus = nil, -1
                for i = 1, #enemies do
                    local e = enemies[i]
                    if dist2D(hPos, e.pos) <= cr then
                        local clus = self:_countEnemiesNear(enemies, e.pos, 255)
                        if e.role == "boss" or e.role == "captain" then clus = clus + 1 end
                        if clus > bestClus then
                            bestClus = clus
                            bestBolt = e
                        end
                    end
                end
                if bestBolt and (bestClus >= 1 or dist2D(hPos, target.pos) <= cr) then
                    return orderCastTarget(self, h, st, now, bolt, bestBolt.unit, "STUN")
                end
            end
            local warcry = abilityReady(h, "sven_warcry")
            if warcry and nearCount >= 1 then
                return orderCastNoTarget(self, h, st, now, warcry, "WARCRY", target.unit)
            end
            local gs = abilityReady(h, "sven_gods_strength")
            if gs and (target.role == "boss" or nearCount >= 3) then
                return orderCastNoTarget(self, h, st, now, gs, "GODSTR", target.unit)
            end
        end
    end
    return false
end

function HeroBots:step(runtime, dt)
    if not self.enabled or not runtime or not runtime.team then return 0 end
    local now = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
    if self._lastStepAt and (now - self._lastStepAt) < 1e-4 then return 0 end
    self._lastStepAt = now

    local heroes = self:_collectAliveHeroes(runtime)
    if #heroes == 0 then return 0 end
    local enemies = self:_collectEnemies(runtime)
    local snap = runtime.getWorldSnapshot and runtime:getWorldSnapshot(false) or nil
    local hazards = (snap and snap.hazards) or {}
    local center = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }

    -- Shared anchor for deathball strategy (centroid nudged gently toward nearest enemy cluster).
    local deathballAnchor = nil
    if self.strategy == "deathball" then
        local sx, sy = 0, 0
        for i = 1, #heroes do
            sx = sx + heroes[i].pos.x
            sy = sy + heroes[i].pos.y
        end
        local ax, ay = sx / #heroes, sy / #heroes
        if #enemies > 0 then
            local nearE, nearD = enemies[1], math.huge
            for i = 1, #enemies do
                local d = dist2D({ x = ax, y = ay }, enemies[i].pos)
                if d < nearD then nearD = d; nearE = enemies[i] end
            end
            if nearD > 260 then
                local ux, uy = normalize2D(nearE.pos.x - ax, nearE.pos.y - ay)
                ax = ax + ux * math.min(180, nearD - 200)
                ay = ay + uy * math.min(180, nearD - 200)
            end
        end
        local av = clampSafePos(runtime, ax, ay, center.z or -128)
        deathballAnchor = { x = av.x, y = av.y, z = av.z }
    end

    local acted = 0
    for i = 1, #heroes do
        local rec = heroes[i]
        local h = rec.unit
        local pid = rec.pid
        local kind = rec.kind
        local hPos = rec.pos
        local st = self:_heroState(pid)

        local dodgePos = self:_computeHazardDodge(runtime, h, st, now, hazards)
        local target = self:_selectTarget(kind, hPos, enemies, deathballAnchor)

        -- Try defensive/offensive real wc_* casts (phase/dash escape can trigger immediately during dodge!)
        local didCast = self:_tryCastAbilities(runtime, h, kind, st, now, target, enemies, dodgePos)
        if didCast then
            acted = acted + 1
        elseif dodgePos then
            self.dodgesTriggered = self.dodgesTriggered + 1
            orderMove(self, h, st, now, dodgePos, "DODGE", target and target.unit or nil)
            acted = acted + 1
        elseif (now - st.lastOrderAt) >= self.orderInterval then
            if self.strategy == "kiting_split" then
                -- Claim distinct quadrant around center (~460u radius -> ~650u neighbor spacing).
                local qAng = QUADRANT_ANGLES[pid] or (pid * math.pi * 0.5)
                local homeX = (center.x or 0) + math.cos(qAng) * 460
                local homeY = (center.y or 0) + math.sin(qAng) * 460
                -- Check closest melee threat within 300u.
                local meleeThreat, meleeDist = nil, 300
                for j = 1, #enemies do
                    local e = enemies[j]
                    if e.role == "melee" or e.role == "captain" or e.role == "boss" then
                        local d = dist2D(hPos, e.pos)
                        if d < meleeDist then
                            meleeDist = d
                            meleeThreat = e
                        end
                    end
                end
                if meleeThreat then
                    local ax, ay = normalize2D(hPos.x - meleeThreat.pos.x, hPos.y - meleeThreat.pos.y)
                    -- Add gentle pull toward assigned quadrant to keep split formation.
                    local qx, qy = normalize2D(homeX - hPos.x, homeY - hPos.y)
                    local kx, ky = normalize2D(ax * 0.78 + qx * 0.22, ay * 0.78 + qy * 0.22)
                    local kitePos = clampSafePos(runtime, hPos.x + kx * 260, hPos.y + ky * 260, hPos.z)
                    orderMove(self, h, st, now, kitePos, "KITE", meleeThreat.unit)
                    acted = acted + 1
                elseif target then
                    local dHome = dist2D(hPos, { x = homeX, y = homeY })
                    if dHome > 420 then
                        local homeVec = clampSafePos(runtime, homeX, homeY, hPos.z)
                        orderMove(self, h, st, now, homeVec, "SPLIT", target.unit)
                    else
                        orderAttack(self, h, st, now, target.unit, "ATTACK")
                    end
                    acted = acted + 1
                else
                    local homeVec = clampSafePos(runtime, homeX, homeY, hPos.z)
                    orderMove(self, h, st, now, homeVec, "SPLIT", nil)
                end
            elseif self.strategy == "deathball" and deathballAnchor then
                local dAnchor = dist2D(hPos, deathballAnchor)
                if dAnchor > 260 then
                    local moveVec = clampSafePos(runtime, deathballAnchor.x, deathballAnchor.y, hPos.z)
                    orderMove(self, h, st, now, moveVec, "DEATHBALL", target and target.unit or nil)
                    acted = acted + 1
                elseif target then
                    orderAttack(self, h, st, now, target.unit, "FOCUS")
                    acted = acted + 1
                end
            elseif self.strategy == "aggressive_focus" then
                if target then
                    orderAttack(self, h, st, now, target.unit, "FOCUS")
                    acted = acted + 1
                end
            else -- "balanced"
                if kind == "puck" and target then
                    local d = dist2D(hPos, target.pos)
                    if d < 480 then
                        local ux, uy = normalize2D(hPos.x - target.pos.x, hPos.y - target.pos.y)
                        -- Slight tangential drift for natural kiting
                        local tx, ty = -uy * st.orbitSign * 0.35, ux * st.orbitSign * 0.35
                        local kx, ky = normalize2D(ux + tx, uy + ty)
                        local kitePos = clampSafePos(runtime, hPos.x + kx * 230, hPos.y + ky * 230, hPos.z)
                        orderMove(self, h, st, now, kitePos, "STANDOFF", target.unit)
                        acted = acted + 1
                    elseif d > 680 then
                        local ux, uy = normalize2D(target.pos.x - hPos.x, target.pos.y - hPos.y)
                        local movePos = clampSafePos(runtime, target.pos.x - ux * 560, target.pos.y - uy * 560, hPos.z)
                        orderMove(self, h, st, now, movePos, "POSITION", target.unit)
                        acted = acted + 1
                    else
                        orderAttack(self, h, st, now, target.unit, "ATTACK")
                        acted = acted + 1
                    end
                elseif target then
                    local lbl = (kind == "sven" and "FRONT")
                        or (kind == "bounty_hunter" and "HUNT")
                        or "ENGAGE"
                    orderAttack(self, h, st, now, target.unit, lbl)
                    acted = acted + 1
                end
            end
        end
    end

    -- Deterministic tiny random drift tie-breaker check (none needed unless idle)
    local _ = RandomFloat
    return acted
end

function HeroBots:getSummary()
    return {
        strategy = self.strategy,
        orders_sent = self.ordersSent,
        casts_sent = self.castsSent,
        dodges_triggered = self.dodgesTriggered,
        casts_by_ability = self.castsByAbility,
    }
end

return HeroBots
