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
local HeroPolicyBridge = require("hero_policy_bridge")
local DirectorPolicyBridge = require("director_policy_bridge")
local MirrorPolicyBridge = require("mirror_policy_bridge")
local GreevilPolicyBridge = require("greevil_policy_bridge")
local EconomyPolicyBridge = require("economy_policy_bridge")
local GiftDraft = require("gift_draft")
local RestEconomy = require("rest_economy_driver")
local HordeAI = require("winter.ai.horde_ai")

local SimRunner = {}

local BOSS_SCENARIOS = {
    ogre_duo = true,
    boss_ogre_duo = true,
    treant = true,
    boss_treant = true,
    enigma = true,
    boss_enigma = true,
    razor = true,
    boss_razor = true,
    jakiro = true,
    boss_jakiro = true,
    aa = true,
    ancient_apparition = true,
    boss_ancient_apparition = true,
    et = true,
    elder_titan = true,
    boss_elder_titan = true,
    mirror = true,
    mirror_copies = true,
    boss_mirror_copies = true,
}

local ENCOUNTER_DISPLAY = {
    trolls = "trolls",
    forest = "forest",
    bears = "bears",
    mechanical = "mechanical",
    mech = "mechanical",
    wolf = "wolf",
    ghost = "ghost",
    stone = "stone",
    winged = "winged",
    walrus = "walrus",
    meepo = "meepo",
    boss_ogre_duo = "ogre_duo",
    ogre = "ogre_duo",
    ogre_duo = "ogre_duo",
    treant = "treant",
    boss_treant = "treant",
    boss_enigma = "enigma",
    enigma = "enigma",
    boss_razor = "razor",
    razor = "razor",
    boss_jakiro = "jakiro",
    jakiro = "jakiro",
    boss_ancient_apparition = "aa",
    ancient_apparition = "aa",
    aa = "aa",
    boss_elder_titan = "et",
    elder_titan = "et",
    et = "et",
    boss_mirror_copies = "mirror_copies",
    mirror_copies = "mirror_copies",
    mirror = "mirror_copies",
}

local BASE_FOUR_HEROES = {
    juggernaut = true,
    puck = true,
    bounty_hunter = true,
    sven = true,
}

local function normalizeGiftMode(raw)
    if raw == nil or raw == "" then
        return "all4", false
    end
    local m = tostring(raw)
    if m == "all" or m == "all4" then
        return "all4", false
    elseif m == "draft" then
        return "draft", false
    elseif m == "none" then
        return "draft", true
    end
    error("Invalid gift mode: " .. m)
end

local function splitCsv(raw)
    if type(raw) == "table" then return raw end
    if type(raw) ~= "string" or #raw == 0 then return nil end
    local out = {}
    for tok in raw:gmatch("[^,]+") do
        local t = tok:match("^%s*(.-)%s*$")
        if #t > 0 then out[#out + 1] = t end
    end
    return (#out > 0) and out or nil
end

local function hasOnlyBaseFour(runtime)
    local loadouts = runtime and runtime.heroLoadouts or {}
    if #loadouts == 0 then return true end
    for i = 1, #loadouts do
        if not BASE_FOUR_HEROES[loadouts[i].kind] then
            return false
        end
    end
    return true
end

local function formatDraftEvent(ev)
    if type(ev) ~= "table" then return ev end
    return {
        t = ev.t,
        type = ev.type,
        hero_id = ev.hero_id,
        hero = ev.hero,
        stage = ev.stage,
        offered = json.array(ev.offered or {}),
        chosen_idx = ev.chosen_idx,
        chosen_kind = ev.chosen_kind,
        chosen_id = ev.chosen_id,
        chosen_title = ev.chosen_title,
        owned_personal = json.array(ev.owned_personal or {}),
        owned_common = json.array(ev.owned_common or {}),
    }
end

local function runDraftStageAndRecord(runtime, stageIndex, nextEncId, heroBridge, pendingEvents, giftDraftEvents)
    runtime.nextEncounterId = nextEncId
    runtime.nextIsBoss = (BOSS_SCENARIOS[nextEncId] == true)
    local chooserFn = nil
    if heroBridge then
        chooserFn = function(pid, _, offer)
            local feats = {}
            for i = 1, #offer do
                feats[i] = offer[i].feat or GiftDraft.buildCandidateFeature(runtime, pid, offer[i], stageIndex)
            end
            local idx0 = heroBridge:pickGift(feats)
            return math.max(1, math.min(#offer, (tonumber(idx0) or 0) + 1))
        end
    end
    local events = GiftDraft.runDraftStage(runtime, stageIndex, chooserFn)
    for i = 1, #events do
        local formatted = formatDraftEvent(events[i])
        pendingEvents[#pendingEvents + 1] = formatted
        giftDraftEvents[#giftDraftEvents + 1] = formatted
    end
    return events
end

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

local function captureFrozenCooldowns(runtime)
    local frozen = {}
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) and h.GetAbilityCount and h.GetAbilityByIndex then
            local map = {}
            for i = 0, h:GetAbilityCount() - 1 do
                local ab = h:GetAbilityByIndex(i)
                if ab and ab.GetAbilityName and ab.GetCooldownTimeRemaining then
                    local rem = tonumber(ab:GetCooldownTimeRemaining()) or 0
                    if rem > 0.01 then
                        map[ab:GetAbilityName()] = rem
                    end
                end
            end
            frozen[pid] = map
        end
    end
    return frozen
end

local function restoreFrozenCooldowns(runtime, frozen)
    if not frozen then return end
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        local map = frozen[pid]
        if isValid(h) and map and h.FindAbilityByName then
            for abName, rem in pairs(map) do
                local ab = h:FindAbilityByName(abName)
                if ab and ab.StartCooldown and rem > 0.01 then
                    ab:StartCooldown(rem)
                end
            end
        end
    end
end

local function respawnHeroOnSpot(runtime, pid, resetCooldowns)
    local h = runtime.team and runtime.team[pid]
    if not isValid(h) then return false end
    local M = runtime.modules
    if not isAlive(h) then
        local pos = getPos(h)
        if h.RespawnHero then h:RespawnHero() end
        if h.SetAbsOrigin then h:SetAbsOrigin(Vector(pos.x, pos.y, pos.z)) end
    end
    if resetCooldowns then
        h:SetHealth(h:GetMaxHealth())
        h:SetMana(h:GetMaxMana())
        if h.GetAbilityCount and h.GetAbilityByIndex then
            for i = 0, h:GetAbilityCount() - 1 do
                local ab = h:GetAbilityByIndex(i)
                if ab and ab.EndCooldown then ab:EndCooldown() end
            end
        end
    end
    if M and M.Run and M.Run.up then
        M.Run.up(runtime.runState, pid)
    end
    return true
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
        local pid = u.GetPlayerOwnerID and u:GetPlayerOwnerID() or -1
        if pid >= 0 then
            return "h_" .. tostring(pid)
        end
        return "mc_" .. tostring(idx)
    end
    if u.boss then
        return "b_" .. tostring(idx)
    end
    return "e_" .. tostring(idx)
end

local function floorInt(v)
    if type(v) ~= "number" or v ~= v then return 0 end
    return math.floor(v + 0.5)
end

local function collectHeroSnowflakeIds(runtime, pid)
    local out = {}
    local seen = {}
    local M = runtime and runtime.modules
    local items = M and M.Snowflakes and M.Snowflakes.playerItems and M.Snowflakes.playerItems[pid]
    if type(items) == "table" then
        local keys = {}
        for k in pairs(items) do keys[#keys + 1] = k end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        for _, k in ipairs(keys) do
            local rec = items[k]
            if type(rec) == "table" and type(rec.sockets) == "table" then
                for _, sock in ipairs(rec.sockets) do
                    if type(sock) == "table" then
                        local sid = sock.flakeId and tostring(sock.flakeId)
                            or (sock.defect and ("defect:" .. tostring(sock.defect)) or nil)
                        if sid and sid ~= "" and not seen[sid] then
                            seen[sid] = true
                            out[#out + 1] = sid
                        end
                    end
                end
            end
        end
    end
    return out
end

local function collectHeroGiftIds(runtime, pid)
    local out = {}
    local M = runtime and runtime.modules
    local mg = runtime and runtime.heroGifts and runtime.heroGifts[pid]
    if mg and type(mg.on) == "table" then
        local prefix = tostring(mg.kind or "hero") .. "_g"
        for s = 1, 4 do
            if mg.on[s] == 1 then
                out[#out + 1] = prefix .. tostring(s)
            end
        end
    end
    if M and M.CommonGifts and type(M.CommonGifts.listActive) == "function" then
        local okC, listC = pcall(M.CommonGifts.listActive, pid)
        if okC and type(listC) == "table" then
            local cids = {}
            for _, g in ipairs(listC) do
                local gid = type(g) == "table" and (g.id or g.key or g.name) or g
                if gid ~= nil and tostring(gid) ~= "" then
                    cids[#cids + 1] = "c:" .. tostring(gid)
                end
            end
            table.sort(cids)
            for i = 1, #cids do out[#out + 1] = cids[i] end
        end
    end
    return out
end

local function collectHeroItems(h)
    local out = {}
    if h and h.GetItemInSlot then
        for s = 0, 8 do
            local it = h:GetItemInSlot(s)
            if it and (not it.IsNull or not it:IsNull()) then
                local nm = it.GetAbilityName and it:GetAbilityName() or tostring(it._name or "")
                if nm ~= "" then
                    out[#out + 1] = nm:gsub("^item_", "")
                end
            end
        end
    end
    return out
end

local function collectHeroAbilities(h, compact)
    local out = {}
    if h and h.GetAbilityCount and h.GetAbilityByIndex then
        local cnt = h:GetAbilityCount()
        for i = 0, cnt - 1 do
            local ab = h:GetAbilityByIndex(i)
            if ab and (not ab.IsNull or not ab:IsNull()) then
                local hidden = ab.IsHidden and ab:IsHidden() == true
                local nm = ab.GetAbilityName and ab:GetAbilityName() or ""
                if (not hidden) and nm ~= "" and nm ~= "generic_hidden" then
                    local rem = ab.GetCooldownTimeRemaining and (tonumber(ab:GetCooldownTimeRemaining()) or 0) or 0
                    local maxCd = ab.GetCooldown and (tonumber(ab:GetCooldown()) or 0) or 0
                    local ready = (ab.IsFullyCastable and ab:IsFullyCastable() == true) or false
                    local row = {
                        name = nm,
                        cd = round1(math.max(0, rem)),
                    }
                    if (not compact) or maxCd > 0 then row.max_cd = round1(math.max(0, maxCd)) end
                    if (not compact) or ready then row.ready = ready end
                    out[#out + 1] = row
                end
            end
        end
    end
    return out
end

local function inferEnemyCategory(u)
    if not u then return "small" end
    if u.wcCategory and tostring(u.wcCategory) ~= "" then
        return tostring(u.wcCategory)
    end
    if u.boss then return "boss" end
    local role = (HordeAI and HordeAI.inferRole and HordeAI.inferRole(u)) or "melee"
    if role == "captain" then return "captain" end
    if u.tags then
        if u.tags.summon == true or u.tags.split == true then return "boss_summon" end
    end
    if role == "caster" or role == "support" then return "medium" end
    return "small"
end

local function collectEnemyAbilities(u)
    local out = {}
    if not (u and u.GetAbilityCount and u.GetAbilityByIndex) then return out end
    local cnt = math.min(8, u:GetAbilityCount() or 0)
    for i = 0, cnt - 1 do
        local ab = u:GetAbilityByIndex(i)
        if ab and (not ab.IsNull or not ab:IsNull()) then
            local nm = ab.GetAbilityName and ab:GetAbilityName() or ""
            if nm ~= "" and nm ~= "generic_hidden" then
                out[#out + 1] = nm
            end
        end
    end
    return out
end

local function isEnemyTamed(u)
    if not isValid(u) then return false end
    if u.wcTamed then return true end
    if u.GetTeamNumber and u:GetTeamNumber() == DOTA_TEAM_GOODGUYS and not (u.IsRealHero and u:IsRealHero()) then
        return true
    end
    return false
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
    if not filePath or #filePath == 0 then return end
    if package.config:sub(1, 1) == "\\" then
        local norm = filePath:gsub("/", "\\")
        local dir = norm:match("^(.*)\\[^\\]+$")
        if dir and #dir > 0 then
            os.execute('if not exist "' .. dir .. '" mkdir "' .. dir .. '" >nul 2>nul')
        end
        return
    end
    local dir = filePath:match("^(.*)/[^/]+$")
    if not dir or #dir == 0 then return end
    local quoted = "'" .. dir:gsub("'", "'\\''") .. "'"
    local ok, _, code = os.execute("mkdir -p -- " .. quoted)
    assert(ok == true or ok == 0, "Failed to create parent directory '" .. dir .. "' (exit=" .. tostring(code or ok) .. ")")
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

local function collectFrame(runtime, elapsed, stageName, pendingEvents, bridge, traceOpts)
    traceOpts = traceOpts or {}
    local includeLegacyUnits = (traceOpts.omitUnits ~= true)
    local snap = runtime:getWorldSnapshot(false)
    local tel = (snap and snap.telemetry) or {}
    local aiDir = runtime.aiDirector
    local hordeSummary = runtime.manager and runtime.manager.hordeAI and runtime.manager.hordeAI:getSummary() or {}
    local dens = runtime.getDensityTelemetry and runtime:getDensityTelemetry() or {}
    local M = runtime.modules
    local rs = runtime.runState

    local curSpawnedTotal = (tonumber(dens.primarySpawned) or 0) + (tonumber(dens.summonedSpawned) or 0)
    local prevSpawnedTotal = traceOpts.prevSpawnedTotal or curSpawnedTotal
    local spawnsThisTick = math.max(0, curSpawnedTotal - prevSpawnedTotal)
    traceOpts.prevSpawnedTotal = curSpawnedTotal

    local lastDec = nil
    if aiDir and type(aiDir.decisionLog) == "table" and #aiDir.decisionLog > 0 then
        lastDec = aiDir.decisionLog[#aiDir.decisionLog]
    end
    local dirState = (aiDir and aiDir.pacingState) or "IDLE"
    local dirMotif = (aiDir and aiDir.motif) or nil
    local dirIntensity = round3(tonumber(tel.intensity) or 0)
    local dirReason = (type(lastDec) == "table" and (lastDec.reason or lastDec.kind)) or nil
    local dirTargetLive = (dens.actProfile and tonumber(dens.actProfile.waveSizeTarget)) or tonumber(dens.liveCap) or 0
    if dirState == "CREST" or dirState == "PRESSURE" then
        dirTargetLive = tonumber(dens.liveCap) or dirTargetLive
    elseif dirState == "EASE" or dirState == "RESPITE" then
        dirTargetLive = math.floor((tonumber(dens.liveCap) or 0) * 0.55)
    elseif dirState == "BUILD" or dirState == "BUILD_UP" then
        dirTargetLive = math.floor((tonumber(dens.liveCap) or 0) * 0.8)
    end

    local units = includeLegacyUnits and {} or nil
    local heroes = {}
    local enemies = {}
    local unitPosByName = {}
    local unitTeamByName = {}
    local unitIdByRef = {}

    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            local hid = "h_" .. tostring(pid)
            local p = getPos(h)
            local tgt = h:GetAttackTarget() or h.wcBotTarget
            local goal = h._moveGoal
            local alive = isAlive(h)
            local lives = (M and M.Run and M.Run.hearts and rs) and (tonumber(M.Run.hearts(rs, pid)) or 0) or 0
            local gold = h.GetGold and floorInt(h:GetGold()) or 0
            local lastAction = h.wcBotAction or (alive and "IDLE" or "KO")
            local lastReason = h.wcBotReason or lastAction
            local uname = h.GetUnitName and h:GetUnitName() or shortUnitName(h)
            unitPosByName[uname] = p
            unitTeamByName[uname] = "hero"
            unitIdByRef[h] = hid

            local hItems = collectHeroItems(h)
            local hGifts = collectHeroGiftIds(runtime, pid)
            local hFlakes = collectHeroSnowflakeIds(runtime, pid)
            local hEntry = {
                id = hid,
                name = shortUnitName(h),
                alive = alive,
                x = floorInt(p.x),
                y = floorInt(p.y),
                hp = floorInt(h:GetHealth()),
                max_hp = floorInt(h:GetMaxHealth()),
                mana = floorInt(h:GetMana()),
                max_mana = floorInt(h:GetMaxMana()),
                target_id = (tgt and isValid(tgt)) and unitTraceId(tgt) or nil,
                tx = goal and floorInt(goal.x) or nil,
                ty = goal and floorInt(goal.y) or nil,
                gold = gold,
                lives = lives,
                abilities = json.array(collectHeroAbilities(h, not includeLegacyUnits)),
                last_action = lastAction,
            }
            if includeLegacyUnits or #hItems > 0 then hEntry.items = json.array(hItems) end
            if includeLegacyUnits or #hGifts > 0 then hEntry.gifts = json.array(hGifts) end
            if includeLegacyUnits or #hFlakes > 0 then hEntry.snowflakes = json.array(hFlakes) end
            if includeLegacyUnits or (lastReason ~= nil and lastReason ~= lastAction) then
                hEntry.last_reason = lastReason
            end
            if includeLegacyUnits then
                hEntry.tactic = lastAction
            end
            heroes[#heroes + 1] = hEntry

            if units then
                units[#units + 1] = {
                    id = hid,
                    name = shortUnitName(h),
                    team = "hero",
                    role = "hero",
                    alive = alive,
                    x = round1(p.x),
                    y = round1(p.y),
                    hp = round1(h:GetHealth()),
                    max_hp = round1(h:GetMaxHealth()),
                    mana = round1(h:GetMana()),
                    max_mana = round1(h:GetMaxMana()),
                    target_id = (tgt and isValid(tgt)) and unitTraceId(tgt) or nil,
                    action = lastAction,
                    tx = goal and round1(goal.x) or nil,
                    ty = goal and round1(goal.y) or nil,
                }
            end
        end
    end

    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    local seenEnIds = {}
    local function pushEnemyUnit(u, forceTamed)
        if not isValid(u) then return end
        local eidx = u.entindex and u:entindex() or u
        if seenEnIds[eidx] then return end
        seenEnIds[eidx] = true
        local alive = isAlive(u)
        local p = getPos(u)
        local role = inferRole(u)
        local cat = inferEnemyCategory(u)
        local tgt = (u.GetAttackTarget and u:GetAttackTarget()) or u.wcAiTarget
        local goal = u._moveGoal
        local uid = unitTraceId(u)
        local tactic = u.wcAiActionLabel or u.wcAiTactic or u.wcTactic or (u.boss and (u.wcBusy and "BOSS_CAST" or "BOSS_ATK") or "IDLE")
        local uname = u.GetUnitName and u:GetUnitName() or shortUnitName(u)
        local tamed = forceTamed or isEnemyTamed(u)
        if alive then
            unitPosByName[uname] = p
            unitTeamByName[uname] = tamed and "hero" or "enemy"
            unitIdByRef[u] = uid
            local enState = tamed and "tamed" or (u.wcBusy and "casting" or (u.IsStunned and u:IsStunned() and "stunned" or nil))
            local enEntry = {
                id = uid,
                unit_name = uname,
                category = cat,
                role = role,
                x = floorInt(p.x),
                y = floorInt(p.y),
                hp = floorInt(u:GetHealth()),
                max_hp = floorInt(u:GetMaxHealth()),
                target_id = (tgt and isValid(tgt)) and unitTraceId(tgt) or nil,
                tactic = tamed and (u.wcChenState or "FOLLOW") or tactic,
            }
            if enState then enEntry.state = enState end
            if cat == "boss" or cat == "captain" or cat == "medium" then
                local abs = collectEnemyAbilities(u)
                if #abs > 0 then enEntry.abilities = json.array(abs) end
            end
            if tamed then enEntry.team = "hero" end
            if goal and (cat == "boss" or cat == "captain") then
                enEntry.tx = floorInt(goal.x)
                enEntry.ty = floorInt(goal.y)
            end
            enemies[#enemies + 1] = enEntry
        end

        if units and not forceTamed then
            units[#units + 1] = {
                id = uid,
                name = shortUnitName(u),
                team = "enemy",
                role = role,
                alive = alive,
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
    for i = 1, #foes do
        pushEnemyUnit(foes[i], false)
    end
    -- Include Chen's tamed creeps stored in heroGifts[pid].flock (removed from Arena.foes by winter/chen.lua:166)
    for pid = 0, 3 do
        local mg = runtime.heroGifts and runtime.heroGifts[pid]
        if mg and type(mg.flock) == "table" then
            for fu in pairs(mg.flock) do
                pushEnemyUnit(fu, true)
            end
        end
    end

    table.sort(heroes, function(a, b) return a.id < b.id end)
    table.sort(enemies, function(a, b) return a.id < b.id end)
    if units then
        table.sort(units, function(a, b) return a.id < b.id end)
    end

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
                x = floorInt(hz.pos.x),
                y = floorInt(hz.pos.y),
                radius = floorInt(hz.radius),
            }
        end
    end
    table.sort(hazards, function(a, b)
        if a.id ~= b.id then return a.id < b.id end
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)

    -- Compact active projectiles (tracking + linear + Puck wc_orb!)
    local projectiles = {}
    local projRaw = runtime.getProjectileTelemetry and runtime:getProjectileTelemetry() or { tracking = {}, linear = {} }
    local maxProj = traceOpts.maxProjectiles or 48
    for _, tp in ipairs(projRaw.tracking or {}) do
        if #projectiles >= maxProj then break end
        local tPos = tp.target and unitPosByName[tp.target] or nil
        local sTeam = (tp.source and unitTeamByName[tp.source]) or "enemy"
        local kind = tp.ability and tostring(tp.ability) or "attack"
        projectiles[#projectiles + 1] = {
            id = "t_" .. tostring(tp.id or #projectiles),
            kind = kind,
            owner = tp.source and tp.source:gsub("^npc_dota_hero_", ""):gsub("^npc_winter_", "") or nil,
            team = sTeam,
            x = floorInt(tp.x),
            y = floorInt(tp.y),
            r = 16,
            target_x = tPos and floorInt(tPos.x) or nil,
            target_y = tPos and floorInt(tPos.y) or nil,
        }
    end
    for _, lp in ipairs(projRaw.linear or {}) do
        if #projectiles >= maxProj then break end
        local sTeam = (lp.source and unitTeamByName[lp.source]) or "enemy"
        local kind = lp.ability and tostring(lp.ability) or "linear"
        projectiles[#projectiles + 1] = {
            id = "l_" .. tostring(lp.id or #projectiles),
            kind = kind,
            owner = lp.source and lp.source:gsub("^npc_dota_hero_", ""):gsub("^npc_winter_", "") or nil,
            team = sTeam,
            x = floorInt(lp.x),
            y = floorInt(lp.y),
            vx = floorInt(lp.vx),
            vy = floorInt(lp.vy),
            r = floorInt(math.max(12, tonumber(lp.radius) or 40)),
        }
    end
    -- Include Puck's custom wc_orb explicitly if active in modifier_winter_gifts
    for pid = 0, 3 do
        local mg = runtime.heroGifts and runtime.heroGifts[pid]
        if mg and mg.kind == "puck" and mg.orb and not mg.orb.cancelled and mg.orb.p then
            local vel = mg.orb.v or mg.orb.dir
            projectiles[#projectiles + 1] = {
                id = "orb_" .. tostring(pid),
                kind = "wc_orb",
                owner = "puck",
                team = "hero",
                x = floorInt(mg.orb.p.x),
                y = floorInt(mg.orb.p.y),
                vx = vel and floorInt((vel.x or 0) * ((mg.orb.v and 1) or (tonumber(mg.orb.speed) or 650))) or nil,
                vy = vel and floorInt((vel.y or 0) * ((mg.orb.v and 1) or (tonumber(mg.orb.speed) or 650))) or nil,
                r = 225,
            }
        end
    end

    local frame = {
        t = round2(elapsed),
        stage = stageName,
        density = {
            act = tonumber(dens.act) or 1,
            mode = tostring(dens.densityMode or "pkg9"),
            live = tonumber(dens.liveEnemies) or #enemies,
            cap = tonumber(dens.liveCap) or 80,
            primary = tonumber(dens.primarySpawned) or 0,
            summons = tonumber(dens.summonedSpawned) or 0,
            pending = tonumber(dens.pendingSpawns) or 0,
            peak = tonumber(dens.peakLiveEnemies) or #enemies,
        },
        director = {
            phase = dirState,
            state = dirState,
            motif = dirMotif,
            tension = dirIntensity,
            intensity = dirIntensity,
            target_live = dirTargetLive,
            reason = dirReason,
            spawns_this_tick = spawnsThisTick,
            tokens_active = tonumber(hordeSummary.activeTokens) or 0,
        },
        heroes = json.array(heroes),
        enemies = json.array(enemies),
        projectiles = json.array(projectiles),
        hazards = json.array(hazards),
        events = json.array(pendingEvents or {}),
    }
    if units then
        frame.units = json.array(units)
    end
    return frame
end

local function makeEventSink(getPendingEvents, getElapsed)
    return function(evType, src, detail)
        local buf = getPendingEvents()
        buf[#buf + 1] = {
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

local function awardRestEconomy(runtime, killRatio, fightIndex, allowDeadZeroHeart, fightDeaths)
    local M = runtime.modules
    local fIdx = fightIndex or 1
    local totalAwarded = 0
    local aliveHeroes = 0
    local hasCommon = M.CommonGifts and type(M.CommonGifts.has) == "function"
    local downs = tonumber(fightDeaths) or 0
    local stars = (downs == 0) and 3 or ((downs == 1) and 2 or ((downs <= 3) and 1 or 0))
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) and (allowDeadZeroHeart or isAlive(h)) then
            if isAlive(h) then aliveHeroes = aliveHeroes + 1 end
            local hearts = M.Run.hearts(runtime.runState, pid)
            local hasHeritage = hasCommon and (M.CommonGifts.has(pid, "heritage") == true) or false
            local gold = M.Economy.computeFightReward(fIdx, stars, killRatio, hearts, hasHeritage)
            if gold > 0 then
                h:ModifyGold(gold, true, DOTA_ModifyGold_Unspecified)
                totalAwarded = totalAwarded + gold
            end
        end
    end
    return totalAwarded, aliveHeroes
end

-- Execute a complete simulation run:
--   - default demo: trolls -> rest -> ogre_duo (preserves exact Stage 1-3 behavior/hashes)
--   - releaseCampaign=true: DRAFT_1 -> trolls -> REST_NORMAL -> forest -> REST_NORMAL -> ogre_duo
--       -> REST_BOSS+DRAFT_2 -> bears -> REST_NORMAL -> enigma -> REST_BOSS+DRAFT_3 -> mechanical
--   - scenario=<id>: single encounter/boss run (with DRAFT_1 if giftMode=="draft")
function SimRunner.run(opts)
    opts = opts or {}
    local seed = tonumber(opts.seed) or 42
    local policyMode = tostring(opts.policy or "baseline")
    local heroPolicyMode = tostring(opts.heroPolicy or "scripted")
    local directorPolicyMode = tostring(opts.directorPolicy or "baseline")
    local mirrorPolicyMode = tostring(opts.mirrorPolicy or "baseline")
    local greevilPolicyMode = tostring(opts.greevilPolicy or "baseline")
    local economyPolicyMode = tostring(opts.economyPolicy or "heuristic")
    assert(directorPolicyMode == "baseline" or directorPolicyMode == "lua_policy", "Invalid directorPolicy: " .. directorPolicyMode)
    assert(mirrorPolicyMode == "baseline" or mirrorPolicyMode == "lua_policy", "Invalid mirrorPolicy: " .. mirrorPolicyMode)
    assert(greevilPolicyMode == "baseline" or greevilPolicyMode == "lua_policy", "Invalid greevilPolicy: " .. greevilPolicyMode)
    assert(economyPolicyMode == "heuristic" or economyPolicyMode == "lua_policy" or economyPolicyMode == "no_spend", "Invalid economyPolicy: " .. economyPolicyMode)
    local directorPolicyPath = (opts.directorPolicyPath and #tostring(opts.directorPolicyPath) > 0) and tostring(opts.directorPolicyPath) or (SIM_LUA .. "/exported_director_policy.lua")
    local mirrorPolicyPath = (opts.mirrorPolicyPath and #tostring(opts.mirrorPolicyPath) > 0) and tostring(opts.mirrorPolicyPath) or (SIM_LUA .. "/exported_mirror_policy.lua")
    local greevilPolicyPath = (opts.greevilPolicyPath and #tostring(opts.greevilPolicyPath) > 0) and tostring(opts.greevilPolicyPath) or (SIM_LUA .. "/exported_greevil_policy.lua")
    local economyPolicyPath = (opts.economyPolicyPath and #tostring(opts.economyPolicyPath) > 0) and tostring(opts.economyPolicyPath) or (SIM_LUA .. "/exported_economy_policy.lua")
    local strategy = tostring(opts.heroStrategy or opts.strategy or "balanced")
    local recordTrace = opts.recordTrace ~= false
    local act1Campaign = opts.act1Campaign == true
    local fullCampaign = (not act1Campaign) and (opts.fullCampaign == true)
    local releaseCampaign = act1Campaign or fullCampaign or (opts.releaseCampaign == true)
    local frameDt = tonumber(opts.frameDt) or (act1Campaign and 0.45 or 0.2)
    local stepDt = 0.1
    local trollsDuration = tonumber(opts.normalDuration) or tonumber(opts.trollsDuration) or (act1Campaign and 25.0 or 35.0)
    local maxStageTime = tonumber(opts.maxStageTime) or 120.0
    local noProgressLimit = tonumber(opts.noProgressLimit) or 18.0
    local singleScenarioRaw = (not releaseCampaign and opts.scenario and #tostring(opts.scenario) > 0) and tostring(opts.scenario) or nil
    local singleScenario = singleScenarioRaw and (ENCOUNTER_DISPLAY[singleScenarioRaw] or singleScenarioRaw) or nil

    local defaultGift = releaseCampaign and "draft" or "all4"
    local giftMode, skipDraft = normalizeGiftMode(opts.giftMode or defaultGift)
    local rawHeroes = splitCsv(opts.heroes)
    local defaultPreset = (rawHeroes == nil and releaseCampaign) and "v2_core" or "v1_classic"
    local teamPreset = opts.teamPreset or (rawHeroes == nil and defaultPreset or nil)

    local densityMode = (opts.densityMode == "legacy") and "legacy" or "pkg9"
    local runtime = Runtime.create({
        repoRoot = ROOT,
        seed = seed,
        profile = opts.profile or "inner_3840",
        domainRand = opts.domainRand == true,
        orderCadence = opts.orderCadence or 0.2,
        teamPreset = teamPreset or "custom",
        heroes = rawHeroes,
        giftMode = giftMode,
        releaseRules = releaseCampaign or (giftMode == "draft"),
        densityMode = densityMode,
        act = opts.act or 1,
    })

    local heroBots = HeroBots.new({ strategy = strategy })
    local bridge = HordePolicyBridge.new({ mode = policyMode, policyPath = opts.policyPath })
    bridge:attach(runtime, { mode = policyMode, policyPath = opts.policyPath })

    local useHeroBridge = releaseCampaign
        or (singleScenario ~= nil)
        or (heroPolicyMode ~= "scripted")
        or (not hasOnlyBaseFour(runtime))
    local heroBridge = nil
    if useHeroBridge then
        heroBridge = HeroPolicyBridge.new({
            mode = heroPolicyMode,
            policyPath = opts.heroPolicyPath,
            heroStrategy = strategy,
            heroBots = heroBots,
        })
        heroBridge:attach(runtime, {
            mode = heroPolicyMode,
            policyPath = opts.heroPolicyPath,
            heroStrategy = strategy,
        })
    end

    -- Optional Stage 8 full-stack specialized pure-Lua AI bridges (default modes leave existing runs 100% untouched)
    local directorBridge = nil
    local directorDecisionsTotal = 0
    local nextDirectorDecisionAt = 0.0
    local prevDirectorAction = nil
    if directorPolicyMode == "lua_policy" then
        directorBridge = DirectorPolicyBridge.new({
            mode = "lua_policy",
            policyPath = directorPolicyPath,
        })
    end

    local mirrorBridge = nil
    if mirrorPolicyMode == "lua_policy" then
        mirrorBridge = MirrorPolicyBridge.new({
            mode = "lua_policy",
            policyPath = mirrorPolicyPath,
            samplingMode = "sample",
            rngSeed = seed + 303,
        })
    end

    local greevilBridge = nil
    local savedEvacHooks = nil
    local greevilDecisionsTotal = 0
    local greevilLatchesTotal = 0
    local hordeDecisionsTotal = 0
    local heroDecisionsTotal = 0
    local heroOrdersTotal = 0
    local heroCastsTotal = 0
    if greevilPolicyMode == "lua_policy" then
        greevilBridge = GreevilPolicyBridge.new({
            mode = "lua_policy",
            syncMode = "live_decide",
            policyPath = greevilPolicyPath,
        })
    end

    local economyBridge = nil
    local economyDecisionsTotal = 0
    if economyPolicyMode == "lua_policy" or economyPolicyMode == "no_spend" then
        economyBridge = EconomyPolicyBridge.new({
            mode = economyPolicyMode,
            policyPath = economyPolicyPath,
        })
        if economyPolicyMode == "lua_policy" then
            assert(economyBridge.policy ~= nil, "Failed to load economy Lua policy: " .. tostring(economyPolicyPath))
        end
    end

    local heroNamesOut = {}
    for i = 1, #(runtime.heroLoadouts or {}) do
        heroNamesOut[i] = runtime.heroLoadouts[i].name
    end

    local elapsed = 0.0
    local nextFrameAt = 0.0
    local pendingEvents = {}
    local giftDraftEvents = {}
    local frames = {}
    local hasher = newHasher()
    local emitEvent = makeEventSink(function() return pendingEvents end, function() return elapsed end)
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

    -- Build deterministic stage plan
    local stagePlan = {}
    local stages = {}
    if act1Campaign then
        -- Owner Mandate §9 exact continuous Act I sequence:
        -- Draft 1 -> wolf -> evac_wolf -> rest_normal -> ghost -> evac_ghost -> rest_normal
        --         -> trolls -> evac_trolls -> rest_normal -> ogre_duo
        stagePlan = {
            { kind = "fight", id = "wolf", isBoss = false, budgetIdx = 1, act = 1, normalIdx = 1 },
            { kind = "evacuation", id = "evac_wolf", act = 1, normalIdx = 1 },
            { kind = "rest_normal", id = "rest_normal", dur = 1.2, act = 1, normalIdx = 1 },
            { kind = "fight", id = "ghost", isBoss = false, budgetIdx = 2, act = 1, normalIdx = 2 },
            { kind = "evacuation", id = "evac_ghost", act = 1, normalIdx = 2 },
            { kind = "rest_normal", id = "rest_normal", dur = 1.2, act = 1, normalIdx = 2 },
            { kind = "fight", id = "trolls", isBoss = false, budgetIdx = 3, act = 1, normalIdx = 3 },
            { kind = "evacuation", id = "evac_trolls", act = 1, normalIdx = 3 },
            { kind = "rest_normal", id = "rest_normal", dur = 1.2, act = 1, normalIdx = 3 },
            { kind = "fight", id = "ogre_duo", isBoss = true, budgetIdx = 4, act = 1, normalIdx = 3 },
        }
        stages = { "wolf", "evac_wolf", "rest_normal", "ghost", "evac_ghost", "rest_normal", "trolls", "evac_trolls", "rest_normal", "ogre_duo" }
    elseif fullCampaign then
        -- Full 14-stage Act I -> Act II -> Act III playthrough from real winter/progression.lua!
        local camp = runtime.modules.Progression.buildCampaign(runtime.modules.RNG.stream("director"))
        local list = (camp and camp.stages) or {}
        local normIdx = 0
        local fightBudget = 0
        local draftStageNum = 1
        for i = 1, #list do
            local st = list[i]
            local actNum = tonumber(st.act) or 1
            if st.kind == "normal" then
                normIdx = normIdx + 1
                fightBudget = fightBudget + 1
                local encId = ENCOUNTER_DISPLAY[st.encounterId] or st.encounterId
                stagePlan[#stagePlan + 1] = { kind = "fight", id = encId, isBoss = false, budgetIdx = fightBudget, act = actNum, normalIdx = normIdx }
                stages[#stages + 1] = encId
                stagePlan[#stagePlan + 1] = { kind = "evacuation", id = "evac_" .. encId, act = actNum, normalIdx = normIdx }
                stages[#stages + 1] = "evac_" .. encId
                stagePlan[#stagePlan + 1] = { kind = "rest_normal", id = "rest_normal", dur = 1.2, act = actNum, normalIdx = normIdx }
                stages[#stages + 1] = "rest_normal"
            elseif st.kind == "boss" then
                fightBudget = fightBudget + 1
                local encId = ENCOUNTER_DISPLAY[st.encounterId] or st.encounterId
                draftStageNum = draftStageNum + 1
                local nextEnc = list[i + 1] and list[i + 1].encounterId or nil
                stagePlan[#stagePlan + 1] = { kind = "fight", id = encId, isBoss = true, budgetIdx = fightBudget, act = actNum, normalIdx = normIdx }
                stages[#stages + 1] = encId
                stagePlan[#stagePlan + 1] = { kind = "rest_boss", id = "rest_boss", dur = 1.5, draftStage = (draftStageNum <= 3) and draftStageNum or nil, nextEncId = nextEnc, act = math.min(3, actNum + 1), normalIdx = normIdx }
                stages[#stages + 1] = "rest_boss"
            elseif st.kind == "duels" then
                stagePlan[#stagePlan + 1] = { kind = "duels", id = "duels", act = actNum, normalIdx = normIdx }
                stages[#stages + 1] = "duels"
            elseif st.kind == "final_boss" then
                stagePlan[#stagePlan + 1] = { kind = "fight", id = "mirror_copies", isBoss = true, isFinalBoss = true, budgetIdx = 11, act = 3, normalIdx = normIdx }
                stages[#stages + 1] = "mirror_copies"
            end
        end
    elseif releaseCampaign then
        stagePlan = {
            { kind = "fight", id = "trolls", isBoss = false, budgetIdx = 1, act = 1, normalIdx = 1 },
            { kind = "rest_normal", id = "rest_normal", dur = 1.2, act = 1, normalIdx = 1 },
            { kind = "fight", id = "forest", isBoss = false, budgetIdx = 2, act = 1, normalIdx = 2 },
            { kind = "rest_normal", id = "rest_normal", dur = 1.2, act = 1, normalIdx = 2 },
            { kind = "fight", id = "ogre_duo", isBoss = true, budgetIdx = 4, act = 1, normalIdx = 3 },
            { kind = "rest_boss", id = "rest_boss", dur = 1.5, draftStage = 2, nextEncId = "bears", act = 2, normalIdx = 3 },
            { kind = "fight", id = "bears", isBoss = false, budgetIdx = 5, act = 2, normalIdx = 4 },
            { kind = "rest_normal", id = "rest_normal", dur = 1.2, act = 2, normalIdx = 4 },
            { kind = "fight", id = "enigma", isBoss = true, budgetIdx = 8, act = 2, normalIdx = 6 },
            { kind = "rest_boss", id = "rest_boss", dur = 1.5, draftStage = 3, nextEncId = "mechanical", act = 3, normalIdx = 6 },
            { kind = "fight", id = "mechanical", isBoss = false, budgetIdx = 9, act = 3, normalIdx = 7 },
        }
        stages = { "trolls", "rest_normal", "forest", "rest_normal", "ogre_duo", "rest_boss", "bears", "rest_normal", "enigma", "rest_boss", "mechanical" }
    elseif singleScenario then
        stagePlan = {
            { kind = "fight", id = singleScenario, isBoss = (BOSS_SCENARIOS[singleScenario] == true), budgetIdx = 1 },
        }
        stages = { singleScenario }
    else
        stagePlan = {
            { kind = "fight", id = "trolls", isBoss = false, budgetIdx = 1 },
            { kind = "rest_legacy", id = "rest", dur = 1.2 },
            { kind = "fight", id = "ogre_duo", isBoss = true, budgetIdx = 4 },
        }
        stages = { "trolls", "rest", "ogre_duo" }
    end

    local stageIndex = 1
    local curStage = stagePlan[1]
    local stageName = curStage.id
    local stageStartedAt = 0.0
    local outcome = nil
    local outcomeReason = ""
    local goldAwarded = 0
    local economyTotals = {
        goldSpent = 0,
        itemsBought = 0,
        heartsBought = 0,
        sceptersBought = 0,
        shardsBought = 0,
        snowflakesBought = 0,
        defectsRemoved = 0,
        rerollsUsed = 0,
        npcActions = 0,
        mephistoAccepted = 0,
        yaykinTaken = 0,
        oracleCards = 0,
        yaykinSettled = 0,
    }
    local function accumEconomy(s)
        if type(s) ~= "table" then return end
        for k, v in pairs(economyTotals) do
            economyTotals[k] = v + (tonumber(s[k]) or 0)
        end
    end

    local function detachDirectorIfActive()
        if directorBridge and directorBridge._attached then
            if prevDirectorAction ~= nil then
                directorBridge:stepRewardAndObserve(runtime, prevDirectorAction)
                prevDirectorAction = nil
            end
            directorBridge:detach()
        end
    end

    local function attachStageAIBridges(stageDef, nowElapsed)
        detachDirectorIfActive()
        if stageDef and stageDef.kind == "fight" then
            if (not stageDef.isBoss) and directorBridge then
                directorBridge:attach(runtime, {
                    mode = "lua_policy",
                    policyPath = directorPolicyPath,
                })
                nextDirectorDecisionAt = nowElapsed
                prevDirectorAction = nil
            end
            if stageDef.id == "mirror_copies" and mirrorBridge and runtime.modules and runtime.modules.MirrorCopies then
                mirrorBridge:attach(runtime.modules.MirrorCopies)
            end
        end
    end

    local function resetCombatBridgesForNextStage()
        local bm = bridge:getEpisodeMetrics()
        hordeDecisionsTotal = hordeDecisionsTotal + (tonumber(bm and bm.decisions) or 0)
        bridge:resetEpisode(runtime)
        if heroBridge then
            local hm = heroBridge:getEpisodeMetrics()
            heroDecisionsTotal = heroDecisionsTotal + (tonumber(hm and hm.decisions) or 0)
            heroOrdersTotal = heroOrdersTotal + (tonumber(hm and hm.orders_sent) or 0)
            heroCastsTotal = heroCastsTotal + (tonumber(hm and hm.ability_casts) or 0)
            heroBridge:resetEpisode(runtime)
        end
    end

    local function finalizeGreevilBridgeIfActive()
        if greevilBridge and greevilBridge._attached then
            local gm = greevilBridge:getEpisodeMetrics()
            greevilDecisionsTotal = greevilDecisionsTotal + (tonumber(gm and gm.decisions) or 0)
            greevilLatchesTotal = greevilLatchesTotal + (tonumber(gm and gm.latches_per_ep) or 0)
            local evac = runtime.modules and runtime.modules.Evacuation
            greevilBridge:detach()
            -- Evac.setHooks() iterates pairs(hooks), which skips nil keys in Lua; restore all 5 slots explicitly so wrappers never stack.
            if evac and evac.hooks and savedEvacHooks then
                for _, k in ipairs({ "onEvacStart", "onHeroLatched", "onHeroDetached", "onOldYearDelivery", "onEvacCleanup" }) do
                    evac.hooks[k] = savedEvacHooks[k]
                end
            end
            savedEvacHooks = nil
        end
    end

    local function runConfiguredRest(restInfo)
        if not economyBridge then
            return RestEconomy.runRestPhase(runtime, restInfo)
        end
        local ctx = economyBridge:beginRestPhase(runtime, restInfo)
        if economyPolicyMode == "no_spend" then
            for pid = 0, 3 do
                local h = runtime.team and runtime.team[pid]
                if isValid(h) then
                    economyDecisionsTotal = economyDecisionsTotal + 1
                    economyBridge:finishHeroRest(runtime, pid, ctx)
                end
            end
            return ctx.summary
        end
        for pid = 0, 3 do
            local h = runtime.team and runtime.team[pid]
            if isValid(h) then
                for _ = 1, economyBridge.maxDecisionsPerHero do
                    local obs, mask = economyBridge:buildObsAndMask(runtime, pid, ctx)
                    local chosen = economyBridge:selectLuaAction(obs, mask)
                    local executed = economyBridge:executeAction(runtime, pid, chosen, ctx, mask)
                    economyDecisionsTotal = economyDecisionsTotal + 1
                    if restInfo.emitEvent and executed ~= 6 then
                        restInfo.emitEvent("shop", "h_" .. tostring(pid), "eco_rl:" .. tostring(EconomyPolicyBridge.ACTION_NAMES[executed] or executed))
                    end
                    if executed == 6 then break end
                end
                economyBridge:finishHeroRest(runtime, pid, ctx)
            end
        end
        return ctx.summary
    end
    local orphansAfterRest = 0
    local r8Evac = opts.r8Evac == true
    local evacuationStatsList = {}
    local restEndsAt = 0
    local frozenRestCds = nil
    local reinfCancelled = false
    local stageKillsAtStart = 0
    local stageDeathsAtStart = 0
    local trollsHordeMetrics = nil
    local lastBudgetIdx = 1
    local reviveCount = 0
    local wipeCount = 0

    -- Hang / Softlock detector state
    local lastProgressAt = 0.0
    local lastProgressDmg = 0.0
    local lastProgressKills = 0
    local lastProgressHeroDeaths = 0
    local bestDistSinceProgress = math.huge
    local totalTicks = 0
    local bridgeRewardAccum = 0

    local liveTel = {
        traceOpts = {
            omitUnits = act1Campaign,
            prevSpawnedTotal = 0,
            maxProjectiles = act1Campaign and 36 or 48,
        },
        peakGlobal = 0,
        peakByStage = {},
        puckOrbCasts = 0,
        puckJauntDisplacements = 0,
        chenTamedSmallMedium = 0,
        chenTamedIllegal = 0,
        seenTamedEnts = {},
        prevHeroPos = {},
        prevHeroAbCd = {},
        prevHeroItemCd = {},
        lastCastEvAt = {},
        oobSince = nil,
        emptyActiveSince = nil,
        softlockInjected = false,
    }

    local function resetProgress()
        local stats = runtime.adapter.getStats()
        lastProgressAt = elapsed
        lastProgressDmg = stats.damageDealt or 0
        lastProgressKills = runtime.enemyKills or 0
        lastProgressHeroDeaths = runtime.heroDeaths or 0
        bestDistSinceProgress = meanHeroEnemyDistance(runtime) or math.huge
        liveTel.oobSince = nil
        liveTel.emptyActiveSince = nil
    end

    function liveTel.track()
        local densNow = runtime.getDensityTelemetry and runtime:getDensityTelemetry() or nil
        if densNow then
            local liveNow = tonumber(densNow.liveEnemies) or 0
            local peakNow = tonumber(densNow.peakLiveEnemies) or liveNow
            if peakNow > liveTel.peakGlobal then liveTel.peakGlobal = peakNow end
            if curStage and curStage.kind == "fight" then
                if peakNow > (liveTel.peakByStage[stageName] or 0) then
                    liveTel.peakByStage[stageName] = peakNow
                end
            end
        end
        for pid = 0, 3 do
            local h = runtime.team and runtime.team[pid]
            if isValid(h) and isAlive(h) then
                local p = getPos(h)
                local hname = shortUnitName(h)
                local prevP = liveTel.prevHeroPos[pid]
                if hname == "puck" and prevP then
                    local disp = dist2D(prevP, p)
                    if disp >= 180 then
                        liveTel.puckJauntDisplacements = liveTel.puckJauntDisplacements + 1
                        emitEvent("cast", "h_" .. tostring(pid), string.format("wc_jaunt disp=%.0fu", disp))
                    end
                end
                liveTel.prevHeroPos[pid] = { x = p.x, y = p.y, z = p.z }

                -- Detect hero ability casts via cooldown jump
                liveTel.prevHeroAbCd[pid] = liveTel.prevHeroAbCd[pid] or {}
                if h.GetAbilityCount and h.GetAbilityByIndex then
                    for i = 0, h:GetAbilityCount() - 1 do
                        local ab = h:GetAbilityByIndex(i)
                        if ab and (not ab.IsNull or not ab:IsNull()) and ab.GetAbilityName and ab.GetCooldownTimeRemaining then
                            local nm = ab:GetAbilityName()
                            local rem = tonumber(ab:GetCooldownTimeRemaining()) or 0
                            local prev = liveTel.prevHeroAbCd[pid][nm] or 0
                            if rem > 0.35 and prev <= 0.1 then
                                if nm == "wc_orb" or nm == "puck_illusory_orb" then
                                    liveTel.puckOrbCasts = liveTel.puckOrbCasts + 1
                                end
                                local k = tostring(pid) .. ":" .. nm
                                if (not liveTel.lastCastEvAt[k]) or (elapsed - liveTel.lastCastEvAt[k]) >= 1.2 then
                                    liveTel.lastCastEvAt[k] = elapsed
                                    emitEvent("cast", "h_" .. tostring(pid), nm)
                                end
                            end
                            liveTel.prevHeroAbCd[pid][nm] = rem
                        end
                    end
                end

                -- Detect active item uses via cooldown jump
                liveTel.prevHeroItemCd[pid] = liveTel.prevHeroItemCd[pid] or {}
                if h.GetItemInSlot then
                    for s = 0, 5 do
                        local it = h:GetItemInSlot(s)
                        if it and (not it.IsNull or not it:IsNull()) and it.GetAbilityName and it.GetCooldownTimeRemaining then
                            local nm = it:GetAbilityName()
                            local rem = tonumber(it:GetCooldownTimeRemaining()) or 0
                            local prev = liveTel.prevHeroItemCd[pid][nm] or 0
                            if rem > 0.35 and prev <= 0.1 then
                                emitEvent("item", "h_" .. tostring(pid), nm:gsub("^item_", ""))
                            end
                            liveTel.prevHeroItemCd[pid][nm] = rem
                        end
                    end
                end
            else
                liveTel.prevHeroPos[pid] = nil
            end
        end

        -- Track Chen tames & verify zero bosses/captains ever tamed (check Arena.foes AND heroGifts[pid].flock!)
        local function checkTamed(u, keyFallback)
            if not (isValid(u) and isEnemyTamed(u)) then return end
            local eidx = u.entindex and u:entindex() or keyFallback
            if liveTel.seenTamedEnts[eidx] then return end
            liveTel.seenTamedEnts[eidx] = true
            local cat = inferEnemyCategory(u)
            local un = u.GetUnitName and u:GetUnitName() or shortUnitName(u)
            if cat == "boss" or cat == "captain" or cat == "boss_summon" or u.boss then
                liveTel.chenTamedIllegal = liveTel.chenTamedIllegal + 1
                emitEvent("warn", unitTraceId(u), "ILLEGAL_TAME:" .. tostring(un) .. " (" .. cat .. ")")
            else
                liveTel.chenTamedSmallMedium = liveTel.chenTamedSmallMedium + 1
                emitEvent("phase", unitTraceId(u), "tamed " .. tostring(un) .. " (" .. cat .. ")")
            end
        end
        local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
        for i = 1, #foes do
            checkTamed(foes[i], i)
        end
        for pid = 0, 3 do
            local mg = runtime.heroGifts and runtime.heroGifts[pid]
            if mg and type(mg.flock) == "table" then
                for fu in pairs(mg.flock) do
                    checkTamed(fu, fu)
                end
            end
        end
    end

    local function snapshotFrame(force)
        if not force and elapsed < nextFrameAt - 1e-6 then return end
        nextFrameAt = elapsed + frameDt
        local frame = collectFrame(runtime, elapsed, stageName, pendingEvents, bridge, liveTel.traceOpts)
        pendingEvents = {}
        -- Update deterministic replay hash even when trace frames aren't kept in memory
        local frameJson = json.encode(frame)
        hasher:update(frameJson)
        if recordTrace then
            frames[#frames + 1] = frame
        end
    end

    local function stepHeroes(dt)
        if heroBridge then
            heroBridge:step(runtime, dt)
        else
            heroBots:step(runtime, dt)
        end
    end

    local function processRevivesAndWipe(now)
        local M = runtime.modules
        local rs = runtime.runState
        -- Individual 3-heart on-spot revive after 4s WITHOUT CD reset (winter/run.lua).
        if releaseCampaign and rs and rs.waiting then
            for pid = 0, 3 do
                local waitAt = rs.waiting[pid]
                if waitAt and now >= waitAt then
                    local h = runtime.team and runtime.team[pid]
                    if isValid(h) and not isAlive(h) then
                        respawnHeroOnSpot(runtime, pid, false)
                        reviveCount = reviveCount + 1
                        emitEvent("phase", "h_" .. tostring(pid), "revived on spot (hearts=" .. tostring(M.Run.hearts(rs, pid)) .. ", CDs preserved)")
                    else
                        M.Run.up(rs, pid)
                    end
                end
            end
        end

        local aliveHeroes = countAliveForces(runtime)
        if not releaseCampaign then
            if aliveHeroes == 0 then
                outcome = "LEGITIMATE_WIPE"
                outcomeReason = "all_heroes_dead_in_" .. stageName
                emitEvent("death", "team", "LEGITIMATE_WIPE in " .. stageName)
                return true
            end
            return false
        end

        if M.Run.wipe(rs, aliveHeroes) then
            local rescued, wipeReason = M.Run.handleWipe(rs, { 0, 1, 2, 3 })
            wipeCount = wipeCount + 1
            if rescued then
                detachDirectorIfActive()
                finalizeGreevilBridgeIfActive()
                if curStage.kind == "evacuation" or runtime.evacLiveEnemies or (runtime.modules.Evacuation and runtime.modules.Evacuation.state and runtime.modules.Evacuation.state.active) then
                    local evStW = runtime.getEvacuationStats and runtime:getEvacuationStats() or nil
                    if type(evStW) == "table" and r8Evac then
                        evacuationStatsList[#evacuationStatsList + 1] = {
                            stage = stageName,
                            mode = evStW.mode,
                            cleared = false,
                            aborted_reason = "first_wipe_recovery",
                            combat_steps = evStW.combatSteps or 0,
                            live_enemy_ticks = evStW.liveEnemyTicks or 0,
                            peak_live_enemies = evStW.peakLiveEnemies or 0,
                            spawns_during_evac = evStW.spawnsDuringEvac or 0,
                            damage_dealt_during_evac = round1(evStW.damageDealtDuringEvac or 0),
                            latch_ticks = evStW.latchTicks or 0,
                            self_rescue_orders = evStW.selfRescueOrders or 0,
                            ally_rescue_orders = evStW.allyRescueOrders or 0,
                            evac_ability_casts = evStW.evacAbilityCasts or 0,
                            evac_item_casts = evStW.evacItemCasts or 0,
                            old_year_deliveries = evStW.oldYearDeliveries or 0,
                            all_safe_detached = false,
                        }
                    end
                    runtime.evacLiveEnemies = false
                    runtime.runState.returning = false
                    if runtime.modules.Evacuation and runtime.modules.Evacuation.cleanup then
                        pcall(runtime.modules.Evacuation.cleanup, "first_wipe_recovery")
                    end
                end
                emitEvent("warn", "team", "1st full wipe emergency rescue! (0 stars)")
                if runtime.manager and runtime.manager:getState() and runtime.manager:getState().active then
                    runtime.manager:finish("first_wipe_recovery")
                end
                for pid = 0, 3 do
                    local hW = runtime.team and runtime.team[pid]
                    if isValid(hW) then hW.deathPlace = nil end
                    respawnHeroOnSpot(runtime, pid, true)
                end
                -- Advance past the failed fight with 0 stars (skipping evacuation on wipe rescue -> rest_normal)
                if stageIndex < #stagePlan then
                    stageIndex = stageIndex + 1
                    curStage = stagePlan[stageIndex]
                    if curStage.kind == "evacuation" and stageIndex < #stagePlan then
                        stageIndex = stageIndex + 1
                        curStage = stagePlan[stageIndex]
                    end
                    stageName = curStage.id
                    stageStartedAt = elapsed
                    if curStage.kind == "rest_normal" or curStage.kind == "rest_boss" then
                        if curStage.kind == "rest_boss" and giftMode == "draft" and not skipDraft and curStage.draftStage then
                            runDraftStageAndRecord(runtime, curStage.draftStage, curStage.nextEncId, heroBridge, pendingEvents, giftDraftEvents)
                        end
                        local restSum = runConfiguredRest({
                            act = curStage.act or 1,
                            normalIndex = curStage.normalIdx or 1,
                            isBossRest = (curStage.kind == "rest_boss"),
                            emitEvent = emitEvent,
                        })
                        accumEconomy(restSum)
                        frozenRestCds = (curStage.kind == "rest_normal") and captureFrozenCooldowns(runtime) or nil
                        restEndsAt = elapsed + (curStage.dur or 1.2)
                    elseif curStage.kind == "duels" then
                        runtime:startDuels()
                    else
                        reinfCancelled = false
                        stageKillsAtStart = runtime.enemyKills or 0
                        stageDeathsAtStart = runtime.heroDeaths or 0
                        runtime:startEncounter(curStage.id, { act = curStage.act or opts.act or 1 })
                        resetCombatBridgesForNextStage()
                        attachStageAIBridges(curStage, elapsed)
                    end
                    resetProgress()
                else
                    -- Final stage 1st-wipe emergency rescue retry (Package 4 Opus C1 1-retry cap)
                    reinfCancelled = false
                    stageKillsAtStart = runtime.enemyKills or 0
                    stageDeathsAtStart = runtime.heroDeaths or 0
                    runtime:startEncounter(curStage.id, { act = curStage.act or opts.act or 1 })
                    resetCombatBridgesForNextStage()
                    attachStageAIBridges(curStage, elapsed)
                    emitEvent("warn", stageName, "final boss 1st-wipe emergency retry started")
                    resetProgress()
                    return false
                end
                return true
            else
                outcome = "LEGITIMATE_WIPE"
                outcomeReason = tostring(wipeReason or "second_wipe_defeat") .. "_in_" .. stageName
                emitEvent("death", "team", "2nd full wipe -> LEGITIMATE_WIPE in " .. stageName)
                return true
            end
        end
        return false
    end

    local function enterNextStageAfterFight(fightKills)
        detachDirectorIfActive()
        local prevStage = curStage
        lastBudgetIdx = prevStage.budgetIdx or 1
        local _, remEnemiesNow = countAliveForces(runtime)
        local killRatio = prevStage.isBoss and 1.0 or math.min(1.0, fightKills / math.max(1.0, fightKills + remEnemiesNow))
        local fightDeaths = math.max(0, (runtime.heroDeaths or 0) - (stageDeathsAtStart or 0))

        if stageIndex >= #stagePlan then
            if releaseCampaign or singleScenario then
                local gained = awardRestEconomy(runtime, killRatio, lastBudgetIdx, releaseCampaign, fightDeaths)
                goldAwarded = goldAwarded + gained
                outcome = "VICTORY"
                outcomeReason = act1Campaign and "act1_campaign_cleared" or (releaseCampaign and "release_campaign_cleared" or ("scenario_cleared:" .. stageName))
                emitEvent("stage", "victory", stageName .. " cleared! +" .. tostring(gained) .. "g")
            else
                outcome = "VICTORY"
                outcomeReason = "all_stages_cleared"
                emitEvent("stage", "victory", "Ogre Duo defeated!")
            end
            return
        end

        stageIndex = stageIndex + 1
        curStage = stagePlan[stageIndex]
        stageName = curStage.id
        stageStartedAt = elapsed
        local gained, hAlive = awardRestEconomy(runtime, killRatio, lastBudgetIdx, releaseCampaign, fightDeaths)
        goldAwarded = goldAwarded + gained

        if curStage.kind == "evacuation" then
            local prevStars = (fightDeaths == 0) and 3 or ((fightDeaths == 1) and 2 or ((fightDeaths <= 3) and 1 or 0))
            accumEconomy(RestEconomy.onFightComplete(runtime, { stars = prevStars, isBoss = false, emitEvent = emitEvent }))
            runtime:startEvacuation(r8Evac and { liveEnemies = true } or nil)
            if greevilBridge and runtime.modules and runtime.modules.Evacuation and runtime.modules.Evacuation.state and runtime.modules.Evacuation.state.ai then
                local evacHooks = runtime.modules.Evacuation.hooks or {}
                savedEvacHooks = {
                    onEvacStart = evacHooks.onEvacStart,
                    onHeroLatched = evacHooks.onHeroLatched,
                    onHeroDetached = evacHooks.onHeroDetached,
                    onOldYearDelivery = evacHooks.onOldYearDelivery,
                    onEvacCleanup = evacHooks.onEvacCleanup,
                }
                greevilBridge:attach(runtime, {
                    mode = "lua_policy",
                    syncMode = "live_decide",
                    policyPath = greevilPolicyPath,
                })
            end
            emitEvent("stage", stageName, prevStage.id .. " cleared! +" .. tostring(gained) .. "g -> Evacuation (16 Greevils + Old Year)")
        elseif curStage.kind == "duels" then
            runtime:startDuels()
            emitEvent("stage", stageName, "Act II Duel Tournament started!")
        elseif curStage.kind == "rest_legacy" then
            resetHeroCooldownsAndHeal(runtime)
            local _, remEnemies, remPending = countAliveForces(runtime)
            orphansAfterRest = remEnemies + remPending
            assert(hAlive > 0, "REST invariant failed: no alive heroes")
            assert(goldAwarded > 0, "REST invariant failed: zero gold awarded")
            assert(orphansAfterRest == 0, "REST invariant failed: orphan enemies=" .. tostring(orphansAfterRest))
            restEndsAt = elapsed + (curStage.dur or 1.2)
            emitEvent("stage", "rest", "trolls cleared! +" .. tostring(gained) .. "g, healed & CDs reset")
        elseif curStage.kind == "rest_normal" then
            -- Release-rules normal rest: NO auto HP/mana refill, frozen cooldowns, real Shop + Snowflakes + Rest NPCs!
            local prevStars = (fightDeaths == 0) and 3 or ((fightDeaths == 1) and 2 or ((fightDeaths <= 3) and 1 or 0))
            accumEconomy(RestEconomy.onFightComplete(runtime, { stars = prevStars, isBoss = prevStage.isBoss == true, emitEvent = emitEvent }))
            local restSum = runConfiguredRest({
                act = curStage.act or 1,
                normalIndex = curStage.normalIdx or 1,
                isBossRest = false,
                emitEvent = emitEvent,
            })
            accumEconomy(restSum)
            frozenRestCds = captureFrozenCooldowns(runtime)
            local _, remEnemies, remPending = countAliveForces(runtime)
            orphansAfterRest = remEnemies + remPending
            assert(orphansAfterRest == 0, "REST_NORMAL invariant failed: orphan enemies=" .. tostring(orphansAfterRest))
            restEndsAt = elapsed + (curStage.dur or 1.2)
            emitEvent("stage", "rest_normal", prevStage.id .. " cleared! +" .. tostring(gained) .. "g, spent " .. tostring(restSum.goldSpent or 0) .. "g (" .. tostring(restSum.itemsBought or 0) .. " items, no heal, CDs frozen)")
        elseif curStage.kind == "rest_boss" then
            -- Release-rules boss rest: full HP/mana/CD reset + revive + Gift Draft 2/3 + real Shop/Snowflakes/NPCs!
            local prevStars = (fightDeaths == 0) and 3 or ((fightDeaths == 1) and 2 or ((fightDeaths <= 3) and 1 or 0))
            accumEconomy(RestEconomy.onFightComplete(runtime, { stars = prevStars, isBoss = true, emitEvent = emitEvent }))
            for pid = 0, 3 do
                respawnHeroOnSpot(runtime, pid, true)
            end
            frozenRestCds = nil
            local _, remEnemies, remPending = countAliveForces(runtime)
            orphansAfterRest = remEnemies + remPending
            assert(orphansAfterRest == 0, "REST_BOSS invariant failed: orphan enemies=" .. tostring(orphansAfterRest))
            restEndsAt = elapsed + (curStage.dur or 1.5)
            emitEvent("stage", "rest_boss", prevStage.id .. " defeated! +" .. tostring(gained) .. "g, full restore")
            if giftMode == "draft" and not skipDraft and curStage.draftStage then
                runDraftStageAndRecord(runtime, curStage.draftStage, curStage.nextEncId, heroBridge, pendingEvents, giftDraftEvents)
            end
            local restSum = runConfiguredRest({
                act = curStage.act or 2,
                normalIndex = curStage.normalIdx or 3,
                isBossRest = true,
                emitEvent = emitEvent,
            })
            accumEconomy(restSum)
        end
        resetProgress()
    end

    -- Start Stage 1 (with DRAFT_1 in release/draft mode)
    emitEvent("stage", "setup", string.format(
        "4 heroes (%s), gift=%s, horde=%s, hero=%s, strat=%s",
        teamPreset or "custom", giftMode, policyMode, heroPolicyMode, strategy
    ))
    if giftMode == "draft" and not skipDraft then
        runDraftStageAndRecord(runtime, 1, curStage.id, heroBridge, pendingEvents, giftDraftEvents)
    end
    stageKillsAtStart = runtime.enemyKills or 0
    stageDeathsAtStart = runtime.heroDeaths or 0
    runtime:startEncounter(curStage.id, { act = curStage.act or opts.act or 1 })
    attachStageAIBridges(curStage, elapsed)
    resetProgress()

    -- Optional synthetic softlock injector for --test-softlock (state stored in liveTel)

    local function runOneStep()
        totalTicks = totalTicks + 1
        local okTick, errTick = xpcall(function()
            if curStage.kind == "fight" then
                if opts.injectSoftlock and stageName == "trolls" and not liveTel.softlockInjected then
                    local _, aliveEnNow = countAliveForces(runtime)
                    if aliveEnNow > 0 then
                        liveTel.softlockInjected = true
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
                        if heroBridge then heroBridge.mode = "scripted" end
                        for pid = 0, 3 do
                            local h = runtime.team[pid]
                            if isAlive(h) then h:Stop() end
                        end
                        emitEvent("warn", "softlock_test", "injected stuck out-of-bounds enemy")
                    end
                end

                stepHeroes(stepDt)
                local now = runtime:tick(stepDt)
                elapsed = elapsed + stepDt
                liveTel.track()

                -- Optional AI Director v2 PPO live pacing step (normal fights only, before evacuation/reinf cancel, 2.0s cadence)
                if directorBridge and directorBridge._attached and (not curStage.isBoss) and (not reinfCancelled) and elapsed >= nextDirectorDecisionAt - 1e-6 then
                    local _, aliveEnDir = countAliveForces(runtime)
                    if aliveEnDir > 0 then
                        if prevDirectorAction ~= nil then
                            directorBridge:stepRewardAndObserve(runtime, prevDirectorAction)
                        end
                        local dObs, dMask = directorBridge:buildObsAndMask(runtime, false)
                        local dAct = directorBridge:selectLuaAction(dObs, dMask)
                        prevDirectorAction = directorBridge:applyAction(runtime, dAct, runtime.adapter.getTime(), dMask)
                        directorDecisionsTotal = directorDecisionsTotal + 1
                        nextDirectorDecisionAt = elapsed + (directorBridge.decisionCadence or 2.0)
                    end
                end

                -- Collect periodic RL/behavioral metrics at 0.2s cadence
                if (totalTicks % 2) == 0 then
                    bridge:stepRewardAndCollect(runtime, { includeDeadThisStep = true })
                    local bm = bridge:getEpisodeMetrics()
                    bridgeRewardAccum = bm.total_reward or 0
                end

                if processRevivesAndWipe(now) then
                    return
                end

                local _, aliveEnemies, pending = countAliveForces(runtime)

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
                    liveTel.oobSince = liveTel.oobSince or elapsed
                    if (elapsed - liveTel.oobSince) >= 2.0 then
                        outcome = "SOFTLOCK_HANG"
                        outcomeReason = "enemy_unreachable_oob:" .. shortUnitName(oobUnit) .. "@" .. math.floor(oobPos.x) .. "," .. math.floor(oobPos.y)
                        emitEvent("softlock", unitTraceId(oobUnit), outcomeReason)
                        return
                    end
                else
                    liveTel.oobSince = nil
                end

                -- Stage completion checks
                local stageElapsed = elapsed - stageStartedAt
                if not curStage.isBoss then
                    local encSt = runtime.manager:getState()
                    local nextIsEvac = (stageIndex < #stagePlan) and (stagePlan[stageIndex + 1].kind == "evacuation")
                    if r8Evac and nextIsEvac and stageElapsed >= trollsDuration then
                        if stageName == "trolls" then
                            trollsHordeMetrics = bridge:getEpisodeMetrics()
                        end
                        local stageKills = math.max(0, (runtime.enemyKills or 0) - stageKillsAtStart)
                        emitEvent("phase", stageName, "R8 live evacuation opened under active enemies & spawns")
                        enterNextStageAfterFight(stageKills)
                        return
                    end
                    if not reinfCancelled and stageElapsed >= trollsDuration then
                        reinfCancelled = true
                        if directorBridge and directorBridge._attached then
                            local aiDir = runtime.manager and ((runtime.manager.getController and runtime.manager:getController()) or runtime.manager.director)
                            if aiDir then
                                if aiDir.clearOverrides then pcall(aiDir.clearOverrides, aiDir) end
                                if type(aiDir.overrides) == "table" then
                                    aiDir.overrides.pacingState = nil
                                    aiDir.overrides.motif = nil
                                end
                            end
                            directorBridge.respitePaused = false
                        end
                        runtime.manager:cancelReinforcements()
                        if encSt then
                            encSt.endsAt = GameRules:GetGameTime()
                        end
                        emitEvent("phase", stageName, "evacuation opened; reinforcements stopped, clear remaining foes")
                    end
                    local pol = encSt and encSt.reinforcementPolicy
                    local reinfActive = pol and pol.enabled == true
                    if reinfCancelled and aliveEnemies == 0 and pending == 0 then
                        if stageName == "trolls" then
                            trollsHordeMetrics = bridge:getEpisodeMetrics()
                        end
                        local stageKills = math.max(0, (runtime.enemyKills or 0) - stageKillsAtStart)
                        runtime.manager:finish(stageName .. "_cleared")
                        enterNextStageAfterFight(stageKills)
                        return
                    elseif (not reinfActive) and aliveEnemies == 0 and pending == 0 then
                        liveTel.emptyActiveSince = liveTel.emptyActiveSince or elapsed
                        if (elapsed - liveTel.emptyActiveSince) > 10.0 then
                            outcome = "SOFTLOCK_HANG"
                            outcomeReason = "encounter_empty_not_completing"
                            emitEvent("hang", stageName, outcomeReason)
                            return
                        end
                    else
                        liveTel.emptyActiveSince = nil
                    end
                else
                    if runtime.manager:isComplete() then
                        local stageKills = math.max(0, (runtime.enemyKills or 0) - stageKillsAtStart)
                        runtime.manager:finish(stageName .. "_cleared")
                        enterNextStageAfterFight(stageKills)
                        return
                    end
                    if aliveEnemies == 0 and pending == 0 then
                        liveTel.emptyActiveSince = liveTel.emptyActiveSince or elapsed
                        if (elapsed - liveTel.emptyActiveSince) > 10.0 then
                            outcome = "SOFTLOCK_HANG"
                            outcomeReason = "boss_dead_encounter_not_completing"
                            emitEvent("hang", stageName, outcomeReason)
                            return
                        end
                    else
                        liveTel.emptyActiveSince = nil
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

            elseif curStage.kind == "evacuation" then
                local evacDone, nowEv = runtime:tickEvacuation(stepDt)
                elapsed = elapsed + stepDt
                if processRevivesAndWipe(nowEv or runtime.adapter.getTime()) then
                    return
                end
                local stageElapsed = elapsed - stageStartedAt
                if evacDone or stageElapsed >= 45.0 then
                    finalizeGreevilBridgeIfActive()
                    local evSt = runtime.getEvacuationStats and runtime:getEvacuationStats() or nil
                    local evAborted = type(evSt) == "table" and evSt.abortedReason or nil
                    local evClearedClean = (evacDone == true) and (evAborted == nil)
                    if type(evSt) == "table" and r8Evac then
                        evacuationStatsList[#evacuationStatsList + 1] = {
                            stage = stageName,
                            mode = evSt.mode,
                            cleared = evClearedClean,
                            aborted_reason = evAborted or ((not evacDone) and "timeout" or nil),
                            combat_steps = evSt.combatSteps or 0,
                            live_enemy_ticks = evSt.liveEnemyTicks or 0,
                            peak_live_enemies = evSt.peakLiveEnemies or 0,
                            spawns_during_evac = evSt.spawnsDuringEvac or 0,
                            damage_dealt_during_evac = round1(evSt.damageDealtDuringEvac or 0),
                            latch_ticks = evSt.latchTicks or 0,
                            self_rescue_orders = evSt.selfRescueOrders or 0,
                            ally_rescue_orders = evSt.allyRescueOrders or 0,
                            evac_ability_casts = evSt.evacAbilityCasts or 0,
                            evac_item_casts = evSt.evacItemCasts or 0,
                            old_year_deliveries = evSt.oldYearDeliveries or 0,
                            all_safe_detached = (evSt.allSafeDetached == true),
                        }
                    end
                    if not evacDone then
                        runtime.evacLiveEnemies = false
                        if runtime.modules.Evacuation and runtime.modules.Evacuation.cleanup then
                            pcall(runtime.modules.Evacuation.cleanup, "timeout")
                        end
                        runtime.runState.returning = false
                        if runtime.manager and runtime.manager:getState() and runtime.manager:getState().active then
                            pcall(runtime.manager.finish, runtime.manager, "evac_timeout")
                        end
                    end
                    for pid = 0, 3 do
                        local h = runtime.team and runtime.team[pid]
                        if isValid(h) then
                            h.deathPlace = nil
                            if not isAlive(h) and runtime.modules.Run.hearts(runtime.runState, pid) > 0 then
                                respawnHeroOnSpot(runtime, pid, false)
                            end
                        end
                    end
                    local _, remEnemies, remPending = countAliveForces(runtime)
                    orphansAfterRest = remEnemies + remPending
                    if evAborted ~= nil then
                        emitEvent("warn", stageName, "Evacuation aborted: " .. tostring(evAborted))
                    else
                        emitEvent("stage", stageName, evClearedClean and "Evacuation cleared!" or "Evacuation timer elapsed")
                    end
                    if stageIndex < #stagePlan then
                        stageIndex = stageIndex + 1
                        curStage = stagePlan[stageIndex]
                        stageName = curStage.id
                        stageStartedAt = elapsed
                        local restSum = runConfiguredRest({
                            act = curStage.act or 1,
                            normalIndex = curStage.normalIdx or 1,
                            isBossRest = false,
                            emitEvent = emitEvent,
                        })
                        accumEconomy(restSum)
                        frozenRestCds = captureFrozenCooldowns(runtime)
                        restEndsAt = elapsed + (curStage.dur or 1.2)
                        resetProgress()
                    end
                end
            elseif curStage.kind == "duels" then
                local duelsDone = runtime:tickDuels(stepDt)
                elapsed = elapsed + stepDt
                local stageElapsed = elapsed - stageStartedAt
                if duelsDone or stageElapsed >= 150.0 then
                    if not duelsDone and runtime.modules.Duels and runtime.modules.Duels.stop then
                        pcall(runtime.modules.Duels.stop, "timeout")
                    end
                    emitEvent("stage", stageName, duelsDone and "Act II Duel Tournament finished!" or "Duel Tournament timed out")
                    if stageIndex < #stagePlan then
                        stageIndex = stageIndex + 1
                        curStage = stagePlan[stageIndex]
                        stageName = curStage.id
                        stageStartedAt = elapsed
                        reinfCancelled = false
                        stageKillsAtStart = runtime.enemyKills or 0
                        stageDeathsAtStart = runtime.heroDeaths or 0
                        runtime:startEncounter(curStage.id, { act = curStage.act or opts.act or 1 })
                        resetCombatBridgesForNextStage()
                        attachStageAIBridges(curStage, elapsed)
                        emitEvent("stage", stageName, (curStage.isBoss and "Boss encounter started!" or "Encounter started!"))
                        resetProgress()
                    end
                end
            else
                -- rest_legacy | rest_normal | rest_boss
                local now = runtime.adapter.step(stepDt)
                elapsed = elapsed + stepDt
                if curStage.kind == "rest_normal" and runtime.runState and runtime.runState.waiting then
                    for pid = 0, 3 do
                        local waitAt = runtime.runState.waiting[pid]
                        if waitAt and now >= waitAt then
                            local h = runtime.team and runtime.team[pid]
                            if isValid(h) and not isAlive(h) then
                                respawnHeroOnSpot(runtime, pid, false)
                                reviveCount = reviveCount + 1
                            else
                                runtime.modules.Run.up(runtime.runState, pid)
                            end
                        end
                    end
                end
                if elapsed >= restEndsAt then
                    if curStage.kind == "rest_normal" and frozenRestCds then
                        restoreFrozenCooldowns(runtime, frozenRestCds)
                        frozenRestCds = nil
                    end
                    stageIndex = stageIndex + 1
                    curStage = stagePlan[stageIndex]
                    stageName = curStage.id
                    stageStartedAt = elapsed
                    if curStage.kind == "duels" then
                        runtime:startDuels()
                        emitEvent("stage", stageName, "Act II Duel Tournament started!")
                    else
                        -- Return heroes who evacuated into outer safe rooms (|x|>1850 or |y|>1850) back into the arena
                        for pid = 0, 3 do
                            local h = runtime.team and runtime.team[pid]
                            if isAlive(h) then
                                local hp = h:GetAbsOrigin()
                                if math.abs(hp.x or 0) > 1850 or math.abs(hp.y or 0) > 1850 then
                                    local entry = Vector(-240 + pid * 160, -200, -128)
                                    if FindClearSpaceForUnit then
                                        FindClearSpaceForUnit(h, entry, true)
                                    else
                                        h:SetAbsOrigin(entry)
                                    end
                                    if h.Stop then h:Stop() end
                                end
                            end
                        end
                        reinfCancelled = false
                        stageKillsAtStart = runtime.enemyKills or 0
                        stageDeathsAtStart = runtime.heroDeaths or 0
                        runtime:startEncounter(curStage.id, { act = curStage.act or opts.act or 1 })
                        resetCombatBridgesForNextStage()
                        attachStageAIBridges(curStage, elapsed)
                        emitEvent("stage", stageName, (curStage.isBoss and "Boss encounter started!" or "Encounter started!"))
                    end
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
    local hardMaxSteps = math.ceil((maxStageTime * math.max(3, #stagePlan) + 60) / stepDt)
    for _ = 1, hardMaxSteps do
        if outcome ~= nil then break end
        runOneStep()
        snapshotFrame(outcome ~= nil)
    end
    if outcome == nil then
        outcome = "TIMEOUT"
        outcomeReason = "hard_step_limit"
    end

    -- Cleanup listeners & bridges
    StopListeningToGameEvent(hurtTok)
    unbindTraceEvents(runtime, evTokens)
    detachDirectorIfActive()
    finalizeGreevilBridgeIfActive()
    if mirrorBridge then mirrorBridge:detach() end
    local hordeMetrics = bridge:getEpisodeMetrics()
    local finalHordeDecisions = hordeDecisionsTotal + (tonumber(hordeMetrics and hordeMetrics.decisions) or 0)
    if (hordeMetrics.decisions or 0) == 0 and trollsHordeMetrics then
        hordeMetrics = trollsHordeMetrics
        bridgeRewardAccum = trollsHordeMetrics.total_reward or bridgeRewardAccum
    end
    local botSummary = heroBots:getSummary()
    local heroBridgeMetrics = heroBridge and heroBridge:getEpisodeMetrics() or nil
    local finalHeroOrders = heroOrdersTotal + (tonumber(heroBridgeMetrics and heroBridgeMetrics.orders_sent) or 0)
    local finalHeroCasts = heroCastsTotal + (tonumber(heroBridgeMetrics and heroBridgeMetrics.ability_casts) or 0)
    local finalHeroDecisionsRaw = heroDecisionsTotal + (tonumber(heroBridgeMetrics and heroBridgeMetrics.decisions) or 0)
    local finalHeroDecisions = (finalHeroDecisionsRaw > 0) and finalHeroDecisionsRaw or finalHeroOrders
    local stats = runtime.adapter.getStats()
    bridge:detach()
    if heroBridge then heroBridge:detach() end

    local finalBuild = {}
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            finalBuild[#finalBuild + 1] = {
                id = "h_" .. tostring(pid),
                hero = shortUnitName(h),
                alive = isAlive(h),
                hp = floorInt(h:GetHealth()),
                max_hp = floorInt(h:GetMaxHealth()),
                gold = h.GetGold and floorInt(h:GetGold()) or 0,
                lives = (runtime.modules and runtime.modules.Run and runtime.modules.Run.hearts and runtime.runState) and (tonumber(runtime.modules.Run.hearts(runtime.runState, pid)) or 0) or 0,
                items = json.array(collectHeroItems(h)),
                gifts = json.array(collectHeroGiftIds(runtime, pid)),
                snowflakes = json.array(collectHeroSnowflakeIds(runtime, pid)),
            }
        end
    end

    local replayHash = hasher:hex()
    local summary = {
        outcome = outcome,
        outcome_reason = outcomeReason,
        duration_s = round2(elapsed),
        replay_hash = replayHash,
        stages = json.array(stages),
        peak_live_enemies = liveTel.peakGlobal,
        peak_live_by_stage = liveTel.peakByStage,
        puck_orb_casts = liveTel.puckOrbCasts,
        puck_jaunt_displacements = liveTel.puckJauntDisplacements,
        chen_tamed_small_medium = liveTel.chenTamedSmallMedium,
        chen_tamed_illegal = liveTel.chenTamedIllegal,
        final_build = json.array(finalBuild),
        total_ticks = totalTicks,
        hero_deaths = runtime.heroDeaths or 0,
        enemy_kills = runtime.enemyKills or 0,
        total_damage_dealt = round1(stats.damageDealt or 0),
        hero_damage_taken = round1(stats.heroDamageTaken or 0),
        gold_awarded = goldAwarded,
        orphans_after_rest = orphansAfterRest,
        orders_sent = heroBridgeMetrics and heroBridgeMetrics.orders_sent or botSummary.orders_sent,
        abilities_cast = stats.abilitiesCast or 0,
        evacuation_stats = (#evacuationStatsList > 0) and json.array(evacuationStatsList) or nil,
        hero_casts_sent = heroBridgeMetrics and heroBridgeMetrics.ability_casts or botSummary.casts_sent,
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
        hero_policy_loaded = heroBridge and heroBridge.policyLoaded or false,
        runtime_errors = stats.runtimeErrors or 0,
        wipes = wipeCount,
        revives = reviveCount,
        gift_drafts = json.array(giftDraftEvents),
        economy = economyTotals,
        ai_stack = {
            horde_policy = policyMode,
            horde_policy_loaded = bridge.policyLoaded,
            horde_decisions = finalHordeDecisions,
            hero_policy = heroPolicyMode,
            hero_policy_loaded = heroBridge and heroBridge.policyLoaded or false,
            hero_decisions = finalHeroDecisions,
            hero_orders = finalHeroOrders,
            hero_casts = finalHeroCasts,
            director_policy = directorPolicyMode,
            director_policy_loaded = directorBridge and directorBridge.policyLoaded or false,
            director_decisions = directorDecisionsTotal,
            mirror_policy = mirrorPolicyMode,
            mirror_policy_loaded = mirrorBridge and mirrorBridge.policyLoaded or false,
            mirror_decisions = mirrorBridge and mirrorBridge.decisions or 0,
            greevil_policy = greevilPolicyMode,
            greevil_policy_loaded = greevilBridge and greevilBridge.policyLoaded or false,
            greevil_decisions = greevilDecisionsTotal,
            greevil_latches = greevilLatchesTotal,
            economy_policy = economyPolicyMode,
            economy_policy_loaded = (economyBridge and economyBridge.policy ~= nil) or false,
            economy_decisions = economyDecisionsTotal,
        },
    }
    if act1Campaign then
        summary.act1_completed = (outcome == "VICTORY")
    end

    local trace = {
        meta = {
            mode = act1Campaign and "act1_campaign" or (releaseCampaign and "release_campaign" or (singleScenario and "scenario" or "demo")),
            act = act1Campaign and 1 or (opts.act or 1),
            frame_dt = frameDt,
            seed = seed,
            policy = policyMode,
            horde_policy = policyMode,
            hero_policy = heroPolicyMode,
            director_policy = directorPolicyMode,
            mirror_policy = mirrorPolicyMode,
            greevil_policy = greevilPolicyMode,
            economy_policy = economyPolicyMode,
            hero_strategy = strategy,
            team_preset = teamPreset or "custom",
            heroes = json.array(heroNamesOut),
            gift_mode = giftMode,
            density_mode = densityMode,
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
        policyPath = nil,
        heroPolicy = "scripted",
        heroPolicyPath = nil,
        directorPolicy = "baseline",
        directorPolicyPath = nil,
        mirrorPolicy = "baseline",
        mirrorPolicyPath = nil,
        greevilPolicy = "baseline",
        greevilPolicyPath = nil,
        economyPolicy = "heuristic",
        economyPolicyPath = nil,
        strategy = "balanced",
        teamPreset = nil,
        heroes = nil,
        giftMode = nil,
        scenario = nil,
        releaseCampaign = false,
        act1Campaign = false,
        densityMode = "pkg9",
        act = 1,
        orderCadence = 0.2,
        out = ROOT .. "/simulation/artifacts/demo_run_trace.json",
        episodes = 3,
        trollsDuration = nil,
        normalDuration = nil,
        frameDt = nil,
        maxStageTime = 120.0,
    }
    local i = 1
    while i <= #argv do
        local a = argv[i]
        if a == "--demo" then opts.mode = "demo"
        elseif a == "--repro-check" then opts.mode = "repro"
        elseif a == "--test-softlock" then opts.mode = "softlock"
        elseif a == "--benchmark" then opts.mode = "benchmark"
        elseif a == "--release-campaign" then opts.releaseCampaign = true
        elseif a == "--full-campaign" then opts.fullCampaign = true; opts.releaseCampaign = true
        elseif a == "--act1-campaign" then opts.act1Campaign = true; opts.releaseCampaign = true; opts.act = 1
        elseif a == "--r8-evac" then opts.r8Evac = true
        elseif a == "--scenario" and argv[i + 1] then opts.scenario = argv[i + 1]; i = i + 1
        elseif a == "--team-preset" and argv[i + 1] then opts.teamPreset = argv[i + 1]; i = i + 1
        elseif a == "--heroes" and argv[i + 1] then opts.heroes = argv[i + 1]; i = i + 1
        elseif a == "--gift-mode" and argv[i + 1] then opts.giftMode = argv[i + 1]; i = i + 1
        elseif a == "--density-mode" and argv[i + 1] then opts.densityMode = argv[i + 1]; i = i + 1
        elseif a == "--act" and argv[i + 1] then opts.act = tonumber(argv[i + 1]) or 1; i = i + 1
        elseif a == "--out" and argv[i + 1] then opts.out = argv[i + 1]; i = i + 1
        elseif a == "--seed" and argv[i + 1] then opts.seed = tonumber(argv[i + 1]) or 42; i = i + 1
        elseif a == "--policy" and argv[i + 1] then opts.policy = argv[i + 1]; i = i + 1
        elseif a == "--policy-path" and argv[i + 1] then opts.policyPath = argv[i + 1]; i = i + 1
        elseif a == "--hero-policy" and argv[i + 1] then opts.heroPolicy = argv[i + 1]; i = i + 1
        elseif a == "--hero-policy-path" and argv[i + 1] then opts.heroPolicyPath = argv[i + 1]; i = i + 1
        elseif a == "--director-policy" and argv[i + 1] then opts.directorPolicy = argv[i + 1]; i = i + 1
        elseif a == "--director-policy-path" and argv[i + 1] then opts.directorPolicyPath = argv[i + 1]; i = i + 1
        elseif a == "--mirror-policy" and argv[i + 1] then opts.mirrorPolicy = argv[i + 1]; i = i + 1
        elseif a == "--mirror-policy-path" and argv[i + 1] then opts.mirrorPolicyPath = argv[i + 1]; i = i + 1
        elseif a == "--greevil-policy" and argv[i + 1] then opts.greevilPolicy = argv[i + 1]; i = i + 1
        elseif a == "--greevil-policy-path" and argv[i + 1] then opts.greevilPolicyPath = argv[i + 1]; i = i + 1
        elseif a == "--economy-policy" and argv[i + 1] then opts.economyPolicy = argv[i + 1]; i = i + 1
        elseif a == "--economy-policy-path" and argv[i + 1] then opts.economyPolicyPath = argv[i + 1]; i = i + 1
        elseif (a == "--strategy" or a == "--hero-strategy") and argv[i + 1] then opts.strategy = argv[i + 1]; i = i + 1
        elseif a == "--order-cadence" and argv[i + 1] then opts.orderCadence = tonumber(argv[i + 1]) or 0.2; i = i + 1
        elseif a == "--episodes" and argv[i + 1] then opts.episodes = math.max(1, tonumber(argv[i + 1]) or 3); i = i + 1
        elseif a == "--trolls-duration" and argv[i + 1] then opts.trollsDuration = tonumber(argv[i + 1]) or 35.0; i = i + 1
        elseif a == "--normal-duration" and argv[i + 1] then opts.normalDuration = tonumber(argv[i + 1]) or 28.0; i = i + 1
        elseif a == "--frame-dt" and argv[i + 1] then opts.frameDt = tonumber(argv[i + 1]) or 0.2; i = i + 1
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
    local runBase = {
        seed = opts.seed,
        policy = opts.policy,
        policyPath = opts.policyPath,
        heroPolicy = opts.heroPolicy,
        heroPolicyPath = opts.heroPolicyPath,
        directorPolicy = opts.directorPolicy,
        directorPolicyPath = opts.directorPolicyPath,
        mirrorPolicy = opts.mirrorPolicy,
        mirrorPolicyPath = opts.mirrorPolicyPath,
        greevilPolicy = opts.greevilPolicy,
        greevilPolicyPath = opts.greevilPolicyPath,
        economyPolicy = opts.economyPolicy,
        economyPolicyPath = opts.economyPolicyPath,
        strategy = opts.strategy,
        teamPreset = opts.teamPreset,
        heroes = opts.heroes,
        giftMode = opts.giftMode,
        scenario = opts.scenario,
        releaseCampaign = opts.releaseCampaign,
        fullCampaign = opts.fullCampaign,
        act1Campaign = opts.act1Campaign,
        r8Evac = opts.r8Evac,
        densityMode = opts.densityMode,
        act = opts.act,
        orderCadence = opts.orderCadence,
        trollsDuration = opts.trollsDuration,
        normalDuration = opts.normalDuration,
        frameDt = opts.frameDt,
        maxStageTime = opts.maxStageTime,
    }
    if opts.mode == "demo" then
        local t0 = os.clock()
        runBase.recordTrace = true
        local trace, summary, botSum = SimRunner.run(runBase)
        local wall = os.clock() - t0
        ensureParentDir(opts.out)
        local fh, err = io.open(opts.out, "wb")
        assert(fh, "Failed to open output trace file '" .. opts.out .. "': " .. tostring(err))
        fh:write(json.encode(trace))
        fh:close()
        print(string.format(
            "[SIM][DEMO] outcome=%s (%s) dur=%.2fs frames=%d hash=%s kills=%d hero_deaths=%d dmg=%.1f gold=%d orphans=%d orders=%d hero_casts=%d drafts=%d wipes=%d revives=%d peak_live=%d orb=%d jaunt=%d tamed_ok=%d tamed_bad=%d runtime_errors=%d wall=%.2fs out=%s",
            summary.outcome, summary.outcome_reason, summary.duration_s, #trace.frames,
            summary.replay_hash, summary.enemy_kills, summary.hero_deaths, summary.total_damage_dealt,
            summary.gold_awarded, summary.orphans_after_rest, summary.orders_sent, summary.hero_casts_sent,
            #(summary.gift_drafts or {}), summary.wipes or 0, summary.revives or 0,
            summary.peak_live_enemies or 0, summary.puck_orb_casts or 0, summary.puck_jaunt_displacements or 0,
            summary.chen_tamed_small_medium or 0, summary.chen_tamed_illegal or 0,
            summary.runtime_errors or 0, wall, opts.out
        ))
        local abParts = {}
        for k, v in pairs(botSum.casts_by_ability or {}) do
            abParts[#abParts + 1] = k .. "=" .. tostring(v)
        end
        table.sort(abParts)
        print("[SIM][DEMO] hero_abilities: " .. (#abParts > 0 and table.concat(abParts, ", ") or "none"))
        local aiSt = summary.ai_stack or {}
        print(string.format(
            "[SIM][DEMO] ai_stack: horde=%s(%d) hero=%s(%d) director=%s(%d) mirror=%s(%d) greevil=%s(%d,latches=%d) economy=%s(%d)",
            tostring(aiSt.horde_policy), tonumber(aiSt.horde_decisions) or 0,
            tostring(aiSt.hero_policy), tonumber(aiSt.hero_decisions) or 0,
            tostring(aiSt.director_policy), tonumber(aiSt.director_decisions) or 0,
            tostring(aiSt.mirror_policy), tonumber(aiSt.mirror_decisions) or 0,
            tostring(aiSt.greevil_policy), tonumber(aiSt.greevil_decisions) or 0, tonumber(aiSt.greevil_latches) or 0,
            tostring(aiSt.economy_policy), tonumber(aiSt.economy_decisions) or 0
        ))
        os.exit(summary.outcome == "SOFTLOCK_HANG" and 2 or 0)

    elseif opts.mode == "repro" then
        runBase.recordTrace = false
        local _, s1 = SimRunner.run(runBase)
        local _, s2 = SimRunner.run(runBase)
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
            runBase.seed = opts.seed + ep - 1
            runBase.recordTrace = false
            local _, summary = SimRunner.run(runBase)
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
