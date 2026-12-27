-- Autonomous Multi-Stage Simulation Runner (Winter Coop Simulation Lab)
-- Runs real Winter Coop encounters end-to-end:
--   SETUP_HEROES -> NORMAL_ENCOUNTER:trolls -> TRANSITION_REST -> BOSS_ENCOUNTER:ogre_duo
-- Includes Hang/Softlock/No-Progress Detector, Viewer Trace Recorder (0.2s frames),
-- exact 64-bit FNV-1a replay hash, repro-check, synthetic softlock test, and benchmark.

local function detectRoot()
    local info = debug.getinfo(1, "S")
    local src = (info and info.source or ""):gsub("^@", ""):gsub("\\", "/")
    local root = src:match("^(.*)/simulation/lua/sim_runner%.lua$")
    if root and #root > 0 then return root end
    return "."
end

local ROOT = detectRoot()
local SIM_LUA = ROOT .. "/simulation/lua"
local VSCRIPTS = ROOT .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
if not package.path:find(VSCRIPTS .. "/?.lua", 1, true) then
    package.path = SIM_LUA .. "/?.lua;" .. VSCRIPTS .. "/?.lua;" .. VSCRIPTS .. "/?/init.lua;" .. package.path
end

local bit = bit or rawget(_G, "bit")
local json = require("json")
local Runtime = require("wc_runtime")
local HeroBots = require("hero_bots")
local HordePolicyBridge = require("horde_policy_bridge")
local HordeAI = require("winter.ai.horde_ai")

local SimRunner = {}

-- Exact 64-bit FNV-1a using four 16-bit limbs (no IEEE-754 rounding loss in Lua 5.1/LuaJIT).
local function makeFnv1a64()
    -- Offset basis: 0xcbf29ce484222325
    local h0, h1, h2, h3 = 0x2325, 0x8422, 0x9ce4, 0xcbf2
    -- Prime: 0x00000100000001b3
    local p0, p1 = 0x01b3, 0x0100 -- limb 0 (2^0) and limb 2 (2^32)? Wait: 0x100 is at bit 40!
    -- Exact limbs of 0x00000100_000001b3:
    --   bit 0..15:  0x01b3
    --   bit 16..31: 0x0000
    --   bit 32..47: 0x0100
    --   bit 48..63: 0x0000
    local function updateByte(b)
        h0 = bit.bxor(h0, b)
        -- Multiply (h3,h2,h1,h0) by (0, p1=0x0100 at limb 2, 0, p0=0x01b3 at limb 0) mod 2^64
        local t0 = h0 * p0
        local t1 = h1 * p0
        local t2 = h2 * p0 + h0 * p1
        local t3 = h3 * p0 + h1 * p1

        local r0 = t0 % 65536
        t1 = t1 + math.floor(t0 / 65536)
        local r1 = t1 % 65536
        t2 = t2 + math.floor(t1 / 65536)
        local r2 = t2 % 65536
        t3 = t3 + math.floor(t2 / 65536)
        local r3 = t3 % 65536
        h0, h1, h2, h3 = r0, r1, r2, r3
    end

    local hasher = {}
    function hasher:update(str)
        if type(str) ~= "string" then str = tostring(str) end
        for i = 1, #str do
            updateByte(string.byte(str, i))
        end
    end
    function hasher:hex()
        return string.format("%04x%04x%04x%04x", h3, h2, h1, h0)
    end
    return hasher
end

local function makePureLuaFnvFallback()
    -- Same exact 16-bit limb FNV-1a using pure arithmetic xor if bit lib ever missing
    local function bxor16(a, b)
        local r, p = 0, 1
        for _ = 0, 15 do
            local aa, bb = a % 2, b % 2
            if aa ~= bb then r = r + p end
            a = (a - aa) / 2
            b = (b - bb) / 2
            p = p * 2
        end
        return r
    end
    local h0, h1, h2, h3 = 0x2325, 0x8422, 0x9ce4, 0xcbf2
    local p0, p1 = 0x01b3, 0x0100
    local hasher = {}
    function hasher:update(str)
        if type(str) ~= "string" then str = tostring(str) end
        for i = 1, #str do
            h0 = bxor16(h0, string.byte(str, i))
            local t0 = h0 * p0
            local t1 = h1 * p0
            local t2 = h2 * p0 + h0 * p1
            local t3 = h3 * p0 + h1 * p1
            h0 = t0 % 65536
            t1 = t1 + math.floor(t0 / 65536)
            h1 = t1 % 65536
            t2 = t2 + math.floor(t1 / 65536)
            h2 = t2 % 65536
            t3 = t3 + math.floor(t2 / 65536)
            h3 = t3 % 65536
        end
    end
    function hasher:hex()
        return string.format("%04x%04x%04x%04x", h3, h2, h1, h0)
    end
    return hasher
end

local function newHasher()
    if bit and bit.bxor then return makeFnv1a64() end
    return makePureLuaFnvFallback()
end

local function round1(v)
    if type(v) ~= "number" or v ~= v then return 0 end
    return math.floor(v * 10 + 0.5) / 10
end

local function round2(v)
    if type(v) ~= "number" or v ~= v then return 0 end
    return math.floor(v * 100 + 0.5) / 100
end

local function round3(v)
    if type(v) ~= "number" or v ~= v then return 0 end
    return math.floor(v * 1000 + 0.5) / 1000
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

local function shortUnitName(u, fallback)
    local n = (u and u.GetUnitName and u:GetUnitName()) or fallback or "unit"
    n = n:gsub("^npc_dota_hero_", ""):gsub("^npc_winter_", "")
    return n
end

local function unitTraceId(u)
    if not u then return nil end
    local idx = u.entindex and u:entindex() or 0
    if u.IsRealHero and u:IsRealHero() then
        return "h_" .. tostring(u:GetPlayerOwnerID())
    end
    if u.boss then
        return "b_" .. tostring(idx)
    end
    return "e_" .. tostring(idx)
end

local function inferRole(u)
    if not u then return "melee" end
    if u.IsRealHero and u:IsRealHero() then return "hero" end
    if u.boss or u.wcCategory == "boss" then return "boss" end
    return HordeAI.inferRole(u)
end

local function readBaseSha(root)
    local fh = io.open(root .. "/.git", "rb")
    if not fh then return "worktree" end
    local line = fh:read("*l") or ""
    fh:close()
    local gitDir = line:match("^gitdir:%s*(.+)$")
    if gitDir then
        gitDir = gitDir:gsub("%s+$", "")
        local hfh = io.open(gitDir .. "/HEAD", "rb")
        if hfh then
            local head = (hfh:read("*l") or ""):gsub("%s+$", "")
            hfh:close()
            if head:match("^[0-9a-f]+$") then return head:sub(1, 12) end
            local ref = head:match("^ref:%s*(.+)$")
            if ref then
                local rfh = io.open(gitDir .. "/" .. ref, "rb")
                if rfh then
                    local sha = (rfh:read("*l") or ""):gsub("%s+$", "")
                    rfh:close()
                    if #sha >= 7 then return sha:sub(1, 12) end
                end
            end
        end
    end
    return "worktree"
end

local function ensureParentDir(filePath)
    local norm = filePath:gsub("/", "\\")
    local dir = norm:match("^(.*)\\[^\\]+$")
    if dir and #dir > 0 then
        os.execute('if not exist "' .. dir .. '" mkdir "' .. dir .. '" >nul 2>nul')
    end
end

local function countAliveForces(runtime)
    local aliveHeroes, aliveEnemies, totalHeroes = 0, 0, 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            totalHeroes = totalHeroes + 1
            if isAlive(h) then aliveHeroes = aliveHeroes + 1 end
        end
    end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        if isAlive(foes[i]) then aliveEnemies = aliveEnemies + 1 end
    end
    local pending = #((runtime.modules and runtime.modules.Arena and runtime.modules.Arena.pending) or {})
    return aliveHeroes, aliveEnemies, pending, totalHeroes
end

local function meanHeroEnemyDistance(runtime)
    local hs, es = {}, {}
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isAlive(h) then hs[#hs + 1] = getPos(h) end
    end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        if isAlive(foes[i]) then es[#es + 1] = getPos(foes[i]) end
    end
    if #hs == 0 or #es == 0 then return nil end
    local sum, cnt = 0, 0
    for i = 1, #hs do
        local best = math.huge
        for j = 1, #es do
            local d = dist2D(hs[i], es[j])
            if d < best then best = d end
        end
        sum = sum + best
        cnt = cnt + 1
    end
    return (cnt > 0) and (sum / cnt) or nil
end

local function checkEnemyOutOfBounds(runtime)
    local nav = runtime.nav
    if not nav then return nil end
    local checkFn = nav.isInStaticWalkable or nav.isTraversable
    if not checkFn then return nil end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if isAlive(u) then
            local p = getPos(u)
            if not checkFn(nav, p.x, p.y, 0) then
                return u, p
            end
        end
    end
    return nil
end

local function collectFrame(runtime, elapsed, stageName, pendingEvents, bridge)
    local snap = runtime:getWorldSnapshot(false)
    local tel = (snap and snap.telemetry) or {}
    local aiDir = runtime.aiDirector
    local hordeSummary = runtime.manager and runtime.manager.hordeAI and runtime.manager.hordeAI:getSummary() or {}

    local units = {}
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            local p = getPos(h)
            local tgt = h:GetAttackTarget() or h.wcBotTarget
            local goal = h._moveGoal
            units[#units + 1] = {
                id = unitTraceId(h),
                name = shortUnitName(h),
                team = "hero",
                role = "hero",
                alive = isAlive(h),
                x = round1(p.x),
                y = round1(p.y),
                hp = round1(h:GetHealth()),
                max_hp = round1(h:GetMaxHealth()),
                mana = round1(h:GetMana()),
                max_mana = round1(h:GetMaxMana()),
                target_id = (tgt and isValid(tgt)) and unitTraceId(tgt) or nil,
                action = h.wcBotAction or (isAlive(h) and "IDLE" or "KO"),
                tx = goal and round1(goal.x) or nil,
                ty = goal and round1(goal.y) or nil,
            }
        end
    end

    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if isValid(u) then
            local p = getPos(u)
            local role = inferRole(u)
            local tgt = (u.GetAttackTarget and u:GetAttackTarget()) or u.wcAiTarget
            local goal = u._moveGoal
            units[#units + 1] = {
                id = unitTraceId(u),
                name = shortUnitName(u),
                team = "enemy",
                role = role,
                alive = isAlive(u),
                x = round1(p.x),
                y = round1(p.y),
                hp = round1(u:GetHealth()),
                max_hp = round1(u:GetMaxHealth()),
                mana = round1(u:GetMana()),
                max_mana = round1(u:GetMaxMana()),
                target_id = (tgt and isValid(tgt)) and unitTraceId(tgt) or nil,
                action = u.wcAiActionLabel or (u.boss and (u.wcBusy and "BOSS_CAST" or "BOSS_ATK") or nil),
                tx = goal and round1(goal.x) or nil,
                ty = goal and round1(goal.y) or nil,
            }
        end
    end

    table.sort(units, function(a, b) return a.id < b.id end)

    local hazards = {}
    for _, hz in ipairs((snap and snap.hazards) or {}) do
        if hz and hz.pos and (tonumber(hz.radius) or 0) > 0 then
            local owner = hz.owner
            local team = "enemy"
            if owner and isValid(owner) and owner.GetTeamNumber and owner:GetTeamNumber() == DOTA_TEAM_GOODGUYS then
                team = "hero"
            elseif hz.team == DOTA_TEAM_GOODGUYS then
                team = "hero"
            end
            hazards[#hazards + 1] = {
                id = tostring(hz.id or "hz"),
                kind = tostring(hz.kind or "hazard"),
                team = team,
                x = round1(hz.pos.x),
                y = round1(hz.pos.y),
                radius = round1(hz.radius),
            }
        end
    end
    table.sort(hazards, function(a, b)
        if a.id ~= b.id then return a.id < b.id end
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)

    local frame = {
        t = round2(elapsed),
        stage = stageName,
        director = {
            phase = (aiDir and aiDir.pacingState) or "IDLE",
            intensity = round3(tonumber(tel.intensity) or 0),
            tokens_active = tonumber(hordeSummary.activeTokens) or 0,
        },
        units = json.array(units),
        hazards = json.array(hazards),
        events = json.array(pendingEvents or {}),
    }
    return frame
end

local function makeEventSink(pendingEvents, getElapsed)
    return function(evType, src, detail)
        pendingEvents[#pendingEvents + 1] = {
            t = round2(getElapsed()),
            type = tostring(evType),
            src = tostring(src or ""),
            detail = tostring(detail or ""),
        }
    end
end

local function bindTraceEvents(runtime, emitEvent)
    local tokens = {}
    local evBus = runtime.manager and runtime.manager.events
    if not evBus then return tokens end

    local function sub(kind, fn)
        local tok = evBus:on(kind, fn)
        tokens[#tokens + 1] = { kind = kind, tok = tok }
    end

    sub("encounter_started", function(ev)
        local d = ev and ev.data or {}
        emitEvent("stage", d.encounterId or "enc", "started (" .. tostring(d.participants or 4) .. " heroes)")
    end)
    sub("captain_spawned", function(ev)
        local d = ev and ev.data or {}
        emitEvent("phase", "captain", "queued " .. tostring(d.kind or "captain"))
    end)
    sub("reinforcement_triggered", function(ev)
        local d = ev and ev.data or {}
        emitEvent("phase", "wave_" .. tostring(d.wave or 0), "spawned " .. tostring(d.count or 0))
    end)
    sub("boss_phase_changed", function(ev)
        local d = ev and ev.data or {}
        emitEvent("phase", d.bossId or "boss", "phase -> " .. tostring(d.phase or d.newPhase or "?"))
    end)
    sub("boss_attack_started", function(ev)
        local d = ev and ev.data or {}
        emitEvent("cast", d.bossId or "boss", tostring(d.attackId or "attack"))
    end)
    sub("boss_died", function(ev)
        local d = ev and ev.data or {}
        emitEvent("death", d.bossId or "boss", "boss defeated")
    end)
    sub("hero_down", function(ev)
        local d = ev and ev.data or {}
        emitEvent("death", "h_" .. tostring(d.playerId or "?"), "hero KO (hearts=" .. tostring(d.heartsLeft or 0) .. ")")
    end)
    sub("unit_died", function(ev)
        local d = ev and ev.data or {}
        if d.kind == "troll_thief" then
            emitEvent("death", "troll_thief", "thief killed (+gold)")
        end
    end)
    return tokens
end

local function unbindTraceEvents(runtime, tokens)
    local evBus = runtime.manager and runtime.manager.events
    if not evBus then return end
    for i = 1, #(tokens or {}) do
        pcall(evBus.off, evBus, tokens[i].kind, tokens[i].tok)
    end
end

local function resetHeroCooldownsAndHeal(runtime)
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isAlive(h) then
            h:SetHealth(h:GetMaxHealth())
            h:SetMana(h:GetMaxMana())
            if h.GetAbilityCount and h.GetAbilityByIndex then
                for i = 0, h:GetAbilityCount() - 1 do
                    local ab = h:GetAbilityByIndex(i)
                    if ab and ab.EndCooldown then ab:EndCooldown() end
                end
            end
        end
    end
end

local function awardRestEconomy(runtime, killRatio)
    local M = runtime.modules
    local totalAwarded = 0
    local aliveHeroes = 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isAlive(h) then
            aliveHeroes = aliveHeroes + 1
            local hearts = M.Run.hearts(runtime.runState, pid)
            local stars = math.max(1, math.min(3, 3 - (runtime.heroDeaths or 0)))
            local gold = M.Economy.computeFightReward(1, stars, killRatio, hearts, false)
            if gold > 0 then
                h:ModifyGold(gold, true, DOTA_ModifyGold_Unspecified)
                totalAwarded = totalAwarded + gold
            end
        end
    end
    return totalAwarded, aliveHeroes
end

-- Execute a complete multi-stage simulation run (trolls -> rest -> ogre_duo).
function SimRunner.run(opts)
    opts = opts or {}
    local seed = tonumber(opts.seed) or 42
    local policyMode = tostring(opts.policy or "baseline")
    local strategy = tostring(opts.strategy or "balanced")
    local recordTrace = opts.recordTrace ~= false
    local frameDt = 0.2
    local stepDt = 0.1
    local trollsDuration = tonumber(opts.trollsDuration) or 35.0
    local maxStageTime = tonumber(opts.maxStageTime) or 120.0
    local noProgressLimit = tonumber(opts.noProgressLimit) or 18.0

    local runtime = Runtime.create({
        repoRoot = ROOT,
        seed = seed,
        profile = opts.profile or "inner_3840",
        domainRand = opts.domainRand == true,
        orderCadence = opts.orderCadence or 0.2,
    })

    local heroBots = HeroBots.new({ strategy = strategy })
    local bridge = HordePolicyBridge.new({ mode = policyMode, policyPath = opts.policyPath })
    bridge:attach(runtime, { mode = policyMode, policyPath = opts.policyPath })

    local elapsed = 0.0
    local nextFrameAt = 0.0
    local pendingEvents = {}
    local frames = {}
    local hasher = newHasher()
    local emitEvent = makeEventSink(pendingEvents, function() return elapsed end)
    local evTokens = bindTraceEvents(runtime, emitEvent)

    -- Track ability casts / hero hurts selectively without flooding events
    local lastDmgEventAt = -10
    local hurtTok = ListenToGameEvent("entity_hurt", function(ev)
        if not ev or (elapsed - lastDmgEventAt) < 1.5 then return end
        local v = EntIndexToHScript(ev.entindex_killed)
        if v and not v:IsNull() and (v.IsRealHero and v:IsRealHero() or v.boss) then
            local dmg = tonumber(ev.damage) or 0
            if dmg >= 100 then
                lastDmgEventAt = elapsed
                emitEvent("damage", unitTraceId(v), math.floor(dmg + 0.5) .. " dmg")
            end
        end
    end, nil)

    local stages = { "trolls", "rest", "ogre_duo" }
    local stageIndex = 1
    local stageName = "trolls"
    local stageStartedAt = 0.0
    local outcome = nil
    local outcomeReason = ""
    local goldAwarded = 0
    local orphansAfterRest = 0
    local restEndsAt = 0
    local trollsReinfCancelled = false
    local trollsKillsAtStart = 0
    local trollsHordeMetrics = nil

    -- Hang / Softlock detector state
    local lastProgressAt = 0.0
    local lastProgressDmg = 0.0
    local lastProgressKills = 0
    local lastProgressHeroDeaths = 0
    local bestDistSinceProgress = math.huge
    local oobSince = nil
    local emptyActiveSince = nil
    local totalTicks = 0
    local bridgeRewardAccum = 0
    local bridgeSteps = 0

    local function resetProgress()
        local stats = runtime.adapter.getStats()
        lastProgressAt = elapsed
        lastProgressDmg = stats.damageDealt or 0
        lastProgressKills = runtime.enemyKills or 0
        lastProgressHeroDeaths = runtime.heroDeaths or 0
        bestDistSinceProgress = meanHeroEnemyDistance(runtime) or math.huge
        oobSince = nil
        emptyActiveSince = nil
    end

    local function snapshotFrame(force)
        if not force and elapsed < nextFrameAt - 1e-6 then return end
        nextFrameAt = elapsed + frameDt
        local frame = collectFrame(runtime, elapsed, stageName, pendingEvents, bridge)
        pendingEvents = {}
        -- Update deterministic replay hash even when trace frames aren't kept in memory
        local frameJson = json.encode(frame)
        hasher:update(frameJson)
        if recordTrace then
            frames[#frames + 1] = frame
        end
    end

    -- Start Stage 1: Trolls
    emitEvent("stage", "setup", "4 heroes (" .. strategy .. "), policy=" .. policyMode)
    runtime:startEncounter("trolls")
    resetProgress()

    -- Optional synthetic softlock injector for --test-softlock
    local softlockInjected = false

    local function runOneStep()
        totalTicks = totalTicks + 1
        local okTick, errTick = xpcall(function()
            if stageName == "trolls" or stageName == "ogre_duo" then
                if opts.injectSoftlock and stageName == "trolls" and not softlockInjected then
                    local _, aliveEnNow = countAliveForces(runtime)
                    if aliveEnNow > 0 then
                        softlockInjected = true
                        local foes = runtime.modules.Arena.foes or {}
                        for i = 1, #foes do
                            local u = foes[i]
                            if isAlive(u) then
                                u:SetAbsOrigin(Vector(9500, 9500, 0))
                                u.wcAiPaused = true
                                u:Stop()
                            end
                        end
                        runtime.modules.Arena.pending = {}
                        runtime.manager:cancelReinforcements()
                        local encSt = runtime.manager:getState()
                        if encSt then
                            encSt.endsAt = GameRules:GetGameTime()
                            encSt.captainSpawned = true
                        end
                        heroBots.enabled = false
                        for pid = 0, 3 do
                            local h = runtime.team[pid]
                            if isAlive(h) then h:Stop() end
                        end
                        emitEvent("warn", "softlock_test", "injected stuck out-of-bounds enemy")
                    end
                end

                heroBots:step(runtime, stepDt)
                runtime:tick(stepDt)
                elapsed = elapsed + stepDt

                -- Collect periodic RL/behavioral metrics at 0.2s cadence
                if (totalTicks % 2) == 0 then
                    bridge:stepRewardAndCollect(runtime, { includeDeadThisStep = true })
                    local bm = bridge:getEpisodeMetrics()
                    bridgeRewardAccum = bm.total_reward or 0
                    bridgeSteps = bm.decisions or 0
                end

                local aliveHeroes, aliveEnemies, pending = countAliveForces(runtime)
                if aliveHeroes == 0 then
                    outcome = "LEGITIMATE_WIPE"
                    outcomeReason = "all_heroes_dead_in_" .. stageName
                    emitEvent("death", "team", "LEGITIMATE_WIPE in " .. stageName)
                    return
                end

                -- Hang / softlock checks
                local stats = runtime.adapter.getStats()
                local curDmg = stats.damageDealt or 0
                local curKills = runtime.enemyKills or 0
                local curDeaths = runtime.heroDeaths or 0
                local curDist = meanHeroEnemyDistance(runtime)
                local progressed = false
                if curDmg > lastProgressDmg + 0.5 then
                    lastProgressDmg = curDmg
                    progressed = true
                end
                if curKills > lastProgressKills then
                    lastProgressKills = curKills
                    progressed = true
                end
                if curDeaths > lastProgressHeroDeaths then
                    lastProgressHeroDeaths = curDeaths
                    progressed = true
                end
                if curDist and curDist < bestDistSinceProgress - 60 then
                    bestDistSinceProgress = curDist
                    progressed = true
                end
                if progressed then
                    lastProgressAt = elapsed
                    if curDist then bestDistSinceProgress = curDist end
                end

                -- Check enemy stuck outside walkable map
                local oobUnit, oobPos = checkEnemyOutOfBounds(runtime)
                if oobUnit then
                    oobSince = oobSince or elapsed
                    if (elapsed - oobSince) >= 2.0 then
                        outcome = "SOFTLOCK_HANG"
                        outcomeReason = "enemy_unreachable_oob:" .. shortUnitName(oobUnit) .. "@" .. math.floor(oobPos.x) .. "," .. math.floor(oobPos.y)
                        emitEvent("softlock", unitTraceId(oobUnit), outcomeReason)
                        return
                    end
                else
                    oobSince = nil
                end

                -- Stage completion checks
                local stageElapsed = elapsed - stageStartedAt
                if stageName == "trolls" then
                    local encSt = runtime.manager:getState()
                    if not trollsReinfCancelled and stageElapsed >= trollsDuration then
                        trollsReinfCancelled = true
                        runtime.manager:cancelReinforcements()
                        if encSt then
                            encSt.endsAt = GameRules:GetGameTime()
                        end
                        emitEvent("phase", "trolls", "evacuation opened; reinforcements stopped, clear remaining foes")
                    end
                    local pol = encSt and encSt.reinforcementPolicy
                    local reinfActive = pol and pol.enabled == true
                    if trollsReinfCancelled and aliveEnemies == 0 and pending == 0 then
                        -- Transition to REST stage
                        trollsHordeMetrics = bridge:getEpisodeMetrics()
                        local trollsKills = math.max(0, (runtime.enemyKills or 0) - trollsKillsAtStart)
                        runtime.manager:finish("trolls_cleared")
                        local killRatio = math.min(1.0, trollsKills / 12.0)
                        local gained, hAlive = awardRestEconomy(runtime, killRatio)
                        goldAwarded = goldAwarded + gained
                        resetHeroCooldownsAndHeal(runtime)
                        local _, remEnemies, remPending = countAliveForces(runtime)
                        orphansAfterRest = remEnemies + remPending
                        assert(hAlive > 0, "REST invariant failed: no alive heroes")
                        assert(goldAwarded > 0, "REST invariant failed: zero gold awarded")
                        assert(orphansAfterRest == 0, "REST invariant failed: orphan enemies=" .. tostring(orphansAfterRest))
                        stageIndex = 2
                        stageName = "rest"
                        stageStartedAt = elapsed
                        restEndsAt = elapsed + 1.2
                        emitEvent("stage", "rest", "trolls cleared! +" .. tostring(gained) .. "g, healed & CDs reset")
                        resetProgress()
                        return
                    elseif (not reinfActive) and aliveEnemies == 0 and pending == 0 then
                        emptyActiveSince = emptyActiveSince or elapsed
                        if (elapsed - emptyActiveSince) > 10.0 then
                            outcome = "SOFTLOCK_HANG"
                            outcomeReason = "encounter_empty_not_completing"
                            emitEvent("hang", stageName, outcomeReason)
                            return
                        end
                    else
                        emptyActiveSince = nil
                    end
                elseif stageName == "ogre_duo" then
                    if runtime.manager:isComplete() then
                        runtime.manager:finish("ogre_duo_cleared")
                        outcome = "VICTORY"
                        outcomeReason = "all_stages_cleared"
                        emitEvent("stage", "victory", "Ogre Duo defeated!")
                        return
                    end
                    if aliveEnemies == 0 and pending == 0 then
                        emptyActiveSince = emptyActiveSince or elapsed
                        if (elapsed - emptyActiveSince) > 10.0 then
                            outcome = "SOFTLOCK_HANG"
                            outcomeReason = "boss_dead_encounter_not_completing"
                            emitEvent("hang", "ogre_duo", outcomeReason)
                            return
                        end
                    else
                        emptyActiveSince = nil
                    end
                end

                if (elapsed - lastProgressAt) >= noProgressLimit then
                    outcome = "SOFTLOCK_HANG"
                    outcomeReason = "no_progress_" .. tostring(noProgressLimit) .. "s"
                    emitEvent("hang", stageName, outcomeReason)
                    return
                end

                if stageElapsed >= maxStageTime then
                    if opts.stopAfterStageTimeout ~= false then
                        outcome = "TIMEOUT"
                        outcomeReason = "max_stage_time_" .. tostring(maxStageTime) .. "s_in_" .. stageName
                        emitEvent("warn", stageName, outcomeReason)
                        return
                    end
                end

            elseif stageName == "rest" then
                runtime.adapter.step(stepDt)
                elapsed = elapsed + stepDt
                if elapsed >= restEndsAt then
                    stageIndex = 3
                    stageName = "ogre_duo"
                    stageStartedAt = elapsed
                    runtime:startEncounter("ogre_duo")
                    bridge:resetEpisode(runtime)
                    emitEvent("stage", "ogre_duo", "Boss encounter started!")
                    resetProgress()
                end
            end
        end, debug.traceback)

        if not okTick then
            outcome = "SOFTLOCK_HANG"
            outcomeReason = "lua_runtime_error:" .. tostring(errTick):gsub("[\r\n]+", " | "):sub(1, 240)
            emitEvent("softlock", "runtime", outcomeReason)
        end
    end

    snapshotFrame(true)
    local hardMaxSteps = math.ceil((maxStageTime * 3 + 30) / stepDt)
    for _ = 1, hardMaxSteps do
        if outcome ~= nil then break end
        runOneStep()
        snapshotFrame(outcome ~= nil)
    end
    if outcome == nil then
        outcome = "TIMEOUT"
        outcomeReason = "hard_step_limit"
    end

    -- Cleanup listeners & bridge
    StopListeningToGameEvent(hurtTok)
    unbindTraceEvents(runtime, evTokens)
    local hordeMetrics = bridge:getEpisodeMetrics()
    if (hordeMetrics.decisions or 0) == 0 and trollsHordeMetrics then
        hordeMetrics = trollsHordeMetrics
        bridgeRewardAccum = trollsHordeMetrics.total_reward or bridgeRewardAccum
    end
    local botSummary = heroBots:getSummary()
    local stats = runtime.adapter.getStats()
    bridge:detach()

    local replayHash = hasher:hex()
    local summary = {
        outcome = outcome,
        outcome_reason = outcomeReason,
        duration_s = round2(elapsed),
        replay_hash = replayHash,
        stages = json.array(stages),
        total_ticks = totalTicks,
        hero_deaths = runtime.heroDeaths or 0,
        enemy_kills = runtime.enemyKills or 0,
        total_damage_dealt = round1(stats.damageDealt or 0),
        hero_damage_taken = round1(stats.heroDamageTaken or 0),
        gold_awarded = goldAwarded,
        orphans_after_rest = orphansAfterRest,
        orders_sent = botSummary.orders_sent,
        abilities_cast = stats.abilitiesCast or 0,
        hero_casts_sent = botSummary.casts_sent,
        hero_dodges = botSummary.dodges_triggered,
        mean_angular_spread = round3(hordeMetrics.mean_angular_spread or 0),
        clumping_rate = round3(hordeMetrics.clumping_rate or 0),
        role_fidelity = round3(hordeMetrics.role_fidelity or 0),
        pressure_balance = round3(hordeMetrics.pressure_balance or 0),
        hazard_exposure_rate = round3(hordeMetrics.hazard_exposure_rate or 0),
        stall_rate = round3(hordeMetrics.stall_rate or 0),
        mean_reward = round3(hordeMetrics.mean_reward or 0),
        total_reward = round2(bridgeRewardAccum),
        policy_loaded = bridge.policyLoaded,
    }

    local trace = {
        meta = {
            seed = seed,
            policy = policyMode,
            hero_strategy = strategy,
            base_sha = readBaseSha(ROOT),
            arena = {
                court_half = 1920,
                curb_half = 2160,
                court_limit = 1720,
            },
        },
        summary = summary,
        frames = json.array(frames),
    }
    return trace, summary, botSummary, hordeMetrics
end

-- ============================================================================
-- CLI Entrypoint
-- ============================================================================

local function parseArgs(argv)
    local opts = {
        mode = "demo",
        seed = 42,
        policy = "baseline",
        strategy = "balanced",
        out = ROOT .. "/simulation/artifacts/demo_run_trace.json",
        episodes = 3,
        trollsDuration = 35.0,
        maxStageTime = 120.0,
    }
    local i = 1
    while i <= #argv do
        local a = argv[i]
        if a == "--demo" then opts.mode = "demo"
        elseif a == "--repro-check" then opts.mode = "repro"
        elseif a == "--test-softlock" then opts.mode = "softlock"
        elseif a == "--benchmark" then opts.mode = "benchmark"
        elseif a == "--out" and argv[i + 1] then opts.out = argv[i + 1]; i = i + 1
        elseif a == "--seed" and argv[i + 1] then opts.seed = tonumber(argv[i + 1]) or 42; i = i + 1
        elseif a == "--policy" and argv[i + 1] then opts.policy = argv[i + 1]; i = i + 1
        elseif a == "--strategy" and argv[i + 1] then opts.strategy = argv[i + 1]; i = i + 1
        elseif a == "--episodes" and argv[i + 1] then opts.episodes = math.max(1, tonumber(argv[i + 1]) or 3); i = i + 1
        elseif a == "--trolls-duration" and argv[i + 1] then opts.trollsDuration = tonumber(argv[i + 1]) or 35.0; i = i + 1
        elseif a == "--max-stage-time" and argv[i + 1] then opts.maxStageTime = tonumber(argv[i + 1]) or 120.0; i = i + 1
        end
        i = i + 1
    end
    return opts
end

local function isMainScript()
    if type(arg) ~= "table" or not arg[0] then return false end
    local s = arg[0]:gsub("\\", "/")
    return s:match("sim_runner%.lua$") ~= nil
end

if isMainScript() then
    local opts = parseArgs(arg)
    if opts.mode == "demo" then
        local t0 = os.clock()
        local trace, summary, botSum = SimRunner.run({
            seed = opts.seed,
            policy = opts.policy,
            strategy = opts.strategy,
            trollsDuration = opts.trollsDuration,
            maxStageTime = opts.maxStageTime,
            recordTrace = true,
        })
        local wall = os.clock() - t0
        ensureParentDir(opts.out)
        local fh, err = io.open(opts.out, "wb")
        assert(fh, "Failed to open output trace file '" .. opts.out .. "': " .. tostring(err))
        fh:write(json.encode(trace))
        fh:close()
        print(string.format(
            "[SIM][DEMO] outcome=%s (%s) dur=%.2fs frames=%d hash=%s kills=%d hero_deaths=%d dmg=%.1f gold=%d orphans=%d orders=%d hero_casts=%d wall=%.2fs out=%s",
            summary.outcome, summary.outcome_reason, summary.duration_s, #trace.frames,
            summary.replay_hash, summary.enemy_kills, summary.hero_deaths, summary.total_damage_dealt,
            summary.gold_awarded, summary.orphans_after_rest, summary.orders_sent, summary.hero_casts_sent,
            wall, opts.out
        ))
        local abParts = {}
        for k, v in pairs(botSum.casts_by_ability or {}) do
            abParts[#abParts + 1] = k .. "=" .. tostring(v)
        end
        table.sort(abParts)
        print("[SIM][DEMO] hero_abilities: " .. (#abParts > 0 and table.concat(abParts, ", ") or "none"))
        os.exit(summary.outcome == "SOFTLOCK_HANG" and 2 or 0)

    elseif opts.mode == "repro" then
        local _, s1 = SimRunner.run({
            seed = opts.seed,
            policy = opts.policy,
            strategy = opts.strategy,
            trollsDuration = opts.trollsDuration,
            maxStageTime = opts.maxStageTime,
            recordTrace = false,
        })
        local _, s2 = SimRunner.run({
            seed = opts.seed,
            policy = opts.policy,
            strategy = opts.strategy,
            trollsDuration = opts.trollsDuration,
            maxStageTime = opts.maxStageTime,
            recordTrace = false,
        })
        local matchHash = (s1.replay_hash == s2.replay_hash)
        local matchSummary = (json.encode(s1) == json.encode(s2))
        print(string.format("[SIM][REPRO] seed=%d hash1=%s hash2=%s hash_match=%s summary_match=%s outcome=%s",
            opts.seed, s1.replay_hash, s2.replay_hash, tostring(matchHash), tostring(matchSummary), s1.outcome))
        if not matchHash or not matchSummary then
            print("[SIM][REPRO] FAIL: non-deterministic replay detected!")
            os.exit(1)
        end
        print("[SIM][REPRO] PASS: exact deterministic replay verified.")
        os.exit(0)

    elseif opts.mode == "softlock" then
        local _, summary = SimRunner.run({
            seed = opts.seed,
            policy = opts.policy,
            strategy = opts.strategy,
            trollsDuration = opts.trollsDuration,
            maxStageTime = 60.0,
            noProgressLimit = 18.0,
            injectSoftlock = true,
            recordTrace = false,
        })
        print(string.format("[SIM][SOFTLOCK] outcome=%s reason=%s dur=%.2fs",
            summary.outcome, summary.outcome_reason, summary.duration_s))
        if summary.outcome ~= "SOFTLOCK_HANG" then
            print("[SIM][SOFTLOCK] FAIL: expected SOFTLOCK_HANG, got " .. tostring(summary.outcome))
            os.exit(1)
        end
        print("[SIM][SOFTLOCK] PASS: softlock classified cleanly as SOFTLOCK_HANG.")
        os.exit(0)

    elseif opts.mode == "benchmark" then
        local totalSimSec = 0
        local totalTicks = 0
        local t0 = os.clock()
        for ep = 1, opts.episodes do
            local _, summary = SimRunner.run({
                seed = opts.seed + ep - 1,
                policy = opts.policy,
                strategy = opts.strategy,
                trollsDuration = opts.trollsDuration,
                maxStageTime = opts.maxStageTime,
                recordTrace = false,
            })
            totalSimSec = totalSimSec + (summary.duration_s or 0)
            totalTicks = totalTicks + (summary.total_ticks or 0)
        end
        local wall = math.max(1e-6, os.clock() - t0)
        print(string.format("[SIM][BENCH] episodes=%d sim_sec=%.2f wall_sec=%.3f sim_per_wall=%.2fx ticks=%d ticks_per_sec=%.1f",
            opts.episodes, totalSimSec, wall, totalSimSec / wall, totalTicks, totalTicks / wall))
        os.exit(0)
    end
end

return SimRunner
