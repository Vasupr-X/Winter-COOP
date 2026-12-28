-- Track 7C: Contextual Economy / Shop / Item / Snowflake / NPC Policy Bridge
-- Runs real multi-stage release-rules Winter Coop campaigns via wc_runtime.lua
-- strictly reusing winter/economy.lua, winter/snowflakes.lua, winter/npcs.lua,
-- winter/run.lua, winter/common_gifts.lua, gift_draft.lua, and rest_economy_driver.lua.
-- Does NOT modify any existing game or simulation file.

local GiftDraft = require("gift_draft")
local RestEconomy = require("rest_economy_driver")

local Bridge = {}
Bridge.__index = Bridge

Bridge.OBS_DIM = 18
Bridge.ACT_DIM = 7
Bridge.MAX_DECISIONS_PER_HERO = 4

Bridge.ACTION_NAMES = {
    [0] = "BUY_ITEM_COMPONENT",
    [1] = "BUY_HEART",
    [2] = "BUY_SNOWFLAKE",
    [3] = "REMOVE_DEFECT",
    [4] = "BUY_SCEPTER_OR_SHARD",
    [5] = "ACCEPT_NPC_DEAL",
    [6] = "FINISH_SAVE_GOLD",
}

-- Exact 3-role partition for all 18 approved Winter Coop heroes (obs[15..17] one-hot).
Bridge.HERO_ROLES = {
    drow_ranger = "carry",
    juggernaut = "carry",
    bounty_hunter = "carry",
    lycan = "carry",
    templar_assassin = "carry",
    faceless_void = "carry",
    puck = "caster",
    lich = "caster",
    techies = "caster",
    batrider = "caster",
    silencer = "caster",
    sven = "tank_support",
    pudge = "tank_support",
    brewmaster = "tank_support",
    earth_spirit = "tank_support",
    primal_beast = "tank_support",
    wisp = "tank_support",
    chen = "tank_support",
}

-- Role component preferences aligned strictly with winter/economy.lua Economy.COMPONENTS
local ROLE_ITEM_PREFS = {
    carry = {
        item_demon_edge = 3.0, item_sacred_relic = 3.2, item_eagle = 2.9,
        item_hyperstone = 2.8, item_mithril_hammer = 2.6, item_javelin = 2.5,
        item_claymore = 2.3, item_broadsword = 2.1, item_blades_of_attack = 2.0,
        item_gloves = 2.0, item_blade_of_alacrity = 2.2, item_boots_of_elves = 1.9,
        item_belt_of_strength = 1.5, item_ogre_axe = 1.6, item_chainmail = 1.3,
        item_platemail = 1.4, item_reaver = 1.7, item_staff_of_wizardry = 1.0,
        item_robe = 0.9, item_mystic_staff = 1.0,
    },
    caster = {
        item_mystic_staff = 3.1, item_staff_of_wizardry = 2.8, item_robe = 2.3,
        item_platemail = 2.4, item_ogre_axe = 2.0, item_hyperstone = 1.7,
        item_javelin = 2.1, item_mithril_hammer = 1.9, item_chainmail = 1.9,
        item_broadsword = 1.8, item_blade_of_alacrity = 1.6, item_boots_of_elves = 1.5,
        item_belt_of_strength = 1.7, item_reaver = 2.0, item_gloves = 1.5,
        item_blades_of_attack = 1.4, item_claymore = 1.5, item_demon_edge = 1.6,
        item_eagle = 1.6, item_sacred_relic = 1.9,
    },
    tank_support = {
        item_reaver = 3.0, item_platemail = 2.9, item_ogre_axe = 2.5,
        item_belt_of_strength = 2.2, item_chainmail = 2.2, item_hyperstone = 2.4,
        item_mithril_hammer = 2.3, item_broadsword = 2.1, item_demon_edge = 2.2,
        item_sacred_relic = 2.4, item_mystic_staff = 2.3, item_staff_of_wizardry = 2.0,
        item_robe = 1.7, item_javelin = 1.8, item_claymore = 1.7,
        item_blade_of_alacrity = 1.6, item_boots_of_elves = 1.5, item_gloves = 1.7,
        item_blades_of_attack = 1.7, item_eagle = 1.8,
    },
}

-- Component pairs strictly matching s2_adapter.lua ITEM_RECIPES
local RECIPE_PARTNERS = {
    item_ogre_axe = { "item_belt_of_strength", "item_mithril_hammer" },
    item_belt_of_strength = { "item_ogre_axe" },
    item_blade_of_alacrity = { "item_boots_of_elves" },
    item_boots_of_elves = { "item_blade_of_alacrity" },
    item_staff_of_wizardry = { "item_robe" },
    item_robe = { "item_staff_of_wizardry" },
    item_broadsword = { "item_chainmail", "item_blades_of_attack", "item_claymore" },
    item_chainmail = { "item_broadsword" },
    item_blades_of_attack = { "item_broadsword" },
    item_claymore = { "item_broadsword" },
    item_mithril_hammer = { "item_ogre_axe", "item_javelin", "item_mithril_hammer" },
    item_javelin = { "item_mithril_hammer", "item_demon_edge" },
    item_demon_edge = { "item_javelin", "item_lesser_crit", "item_sacred_relic" },
    item_sacred_relic = { "item_demon_edge" },
    item_platemail = { "item_hyperstone", "item_mystic_staff" },
    item_hyperstone = { "item_platemail", "item_maelstrom" },
    item_mystic_staff = { "item_platemail" },
}

-- Exact 16 combined upgraded items produced by s2_adapter.lua ITEM_RECIPES
Bridge.COMBINED_ITEMS = {
    item_sange = 1,
    item_yasha = 1,
    item_kaya = 1,
    item_sange_and_yasha = 1,
    item_blade_mail = 1,
    item_lesser_crit = 1,
    item_greater_crit = 1,
    item_bfury = 1,
    item_maelstrom = 1,
    item_mjollnir = 1,
    item_desolator = 1,
    item_black_king_bar = 1,
    item_monkey_king_bar = 1,
    item_assault = 1,
    item_shivas_guard = 1,
    item_rapier = 1,
}

Bridge.NORMAL_POOL = { "wolf", "ghost", "mechanical", "bears", "forest", "stone", "trolls" }
Bridge.BOSS_POOL = { "ogre_duo", "enigma", "razor" }

Bridge.REWARD_CFG = {
    stageClear = 1.0,
    bossKill = 1.5,
    heroDeath = -0.35,
    wipe = -1.0,
    combinedItem = 0.20,
    unresolvedDefect = -0.12,
    lowHeartReserve = 0.05,
    lowHeartThreshold = 2,
    reserveGoldThreshold = 800,
}

local function clamp(v, lo, hi)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
        return lo
    end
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

local function heroKind(h)
    if not isValid(h) then return "sven" end
    local n = (h.GetUnitName and h:GetUnitName()) or ""
    return n:gsub("^npc_dota_hero_", "")
end

local function sortItemUids(uids)
    table.sort(uids, function(a, b)
        local na = tonumber(tostring(a):match("^it_(%d+)$"))
        local nb = tonumber(tostring(b):match("^it_(%d+)$"))
        if na and nb then return na < nb end
        return tostring(a) < tostring(b)
    end)
end

local function heroHasItemByName(hero, targetName, startSlot, endSlot)
    if not isValid(hero) or type(hero.GetItemInSlot) ~= "function" then return false end
    for slot = (startSlot or 0), (endSlot or 14) do
        local okIt, it = pcall(hero.GetItemInSlot, hero, slot)
        if okIt and isValid(it) then
            local name = (it.GetAbilityName and it:GetAbilityName()) or (it.GetName and it:GetName()) or it.name
            if name == targetName then return true end
        end
    end
    return false
end

local function heroHasScepter(hero)
    if not isValid(hero) then return false end
    if hero.HasScepter then
        local ok, v = pcall(hero.HasScepter, hero)
        if ok and v == true then return true end
    end
    if hero.HasModifier then
        local ok1, v1 = pcall(hero.HasModifier, hero, "modifier_item_ultimate_scepter_consumed")
        if ok1 and v1 == true then return true end
        local ok2, v2 = pcall(hero.HasModifier, hero, "modifier_item_ultimate_scepter")
        if ok2 and v2 == true then return true end
    end
    return heroHasItemByName(hero, "item_ultimate_scepter", 0, 14)
end

local function heroHasShard(hero)
    if not isValid(hero) then return false end
    if hero.HasModifier then
        local ok, v = pcall(hero.HasModifier, hero, "modifier_item_aghanims_shard")
        if ok and v == true then return true end
    end
    return heroHasItemByName(hero, "item_aghanims_shard", 0, 14)
end

local function getExtraBackpackSlots(M, pid)
    if M and M.CommonGifts and type(M.CommonGifts.getExtraBackpackSlots) == "function" then
        local okEx, ex = pcall(M.CommonGifts.getExtraBackpackSlots, pid)
        if okEx and type(ex) == "number" then
            return math.max(0, math.min(3, math.floor(ex)))
        end
    end
    return 0
end

local function collectInventoryInfo(h, maxActiveSlot)
    local maxSlot = maxActiveSlot or 5
    local set = {}
    local freeActive = 0
    local activeCount = 0
    local freeTotal = 0
    for s = 0, 14 do
        local it = h.GetItemInSlot and h:GetItemInSlot(s) or nil
        if isValid(it) then
            local nm = (it.GetAbilityName and it:GetAbilityName()) or it.name
            if nm then set[nm] = (set[nm] or 0) + 1 end
            if s <= maxSlot then activeCount = activeCount + 1 end
        else
            freeTotal = freeTotal + 1
            if s <= maxSlot then freeActive = freeActive + 1 end
        end
    end
    return set, freeActive, activeCount, freeTotal
end

local function promoteBackpackItems(h, maxActiveSlot)
    local maxSlot = maxActiveSlot or 5
    for s = maxSlot + 1, 14 do
        local it = h:GetItemInSlot(s)
        if isValid(it) then
            for a = 0, maxSlot do
                if not h:GetItemInSlot(a) then
                    if h.SwapItems then h:SwapItems(s, a) end
                    break
                end
            end
        end
    end
end

local function buildHeroCtx(runtime, pid, h)
    local M = runtime and runtime.modules
    local m = runtime and runtime.heroGifts and runtime.heroGifts[pid]
    local kind = (m and m.kind) or heroKind(h)
    local personalGifts = {}
    if m and type(m.on) == "table" then
        for i = 1, 4 do
            if m.on[i] == 1 then personalGifts[i] = true end
        end
    end
    local commonGifts = {}
    if M and M.CommonGifts and type(M.CommonGifts.listActive) == "function" then
        local okC, list = pcall(M.CommonGifts.listActive, pid)
        if okC and type(list) == "table" then
            for _, cid in ipairs(list) do
                if cid then commonGifts[cid] = true end
            end
        end
    end
    return {
        hero = kind,
        personalGifts = personalGifts,
        commonGifts = commonGifts,
        ownsShard = heroHasShard(h),
        ownsScepter = heroHasScepter(h),
        heroEntity = h,
    }
end

local function canOfferCombine(itemId, invSet)
    local partners = RECIPE_PARTNERS[itemId]
    if not partners then return false end
    for i = 1, #partners do
        if (invSet[partners[i]] or 0) > 0 then
            return true
        end
    end
    return false
end

local function findFirstDefect(Snowflakes, pid)
    local items = Snowflakes and Snowflakes.playerItems and Snowflakes.playerItems[pid]
    if type(items) ~= "table" then return nil, nil end
    local uids = {}
    for uid in pairs(items) do uids[#uids + 1] = uid end
    sortItemUids(uids)
    for _, uid in ipairs(uids) do
        local rec = items[uid]
        if type(rec) == "table" and type(rec.sockets) == "table" then
            for sIdx, sock in ipairs(rec.sockets) do
                if type(sock) == "table" and sock.defect ~= nil then
                    return uid, sIdx
                end
            end
        end
    end
    return nil, nil
end

local function findFirstStandaloneNegative(Snowflakes, pid)
    local items = Snowflakes and Snowflakes.playerItems and Snowflakes.playerItems[pid]
    if type(items) ~= "table" then return nil, nil end
    local uids = {}
    for uid in pairs(items) do uids[#uids + 1] = uid end
    sortItemUids(uids)
    for _, uid in ipairs(uids) do
        local rec = items[uid]
        if type(rec) == "table" and type(rec.sockets) == "table" then
            for sIdx, sock in ipairs(rec.sockets) do
                if type(sock) == "table" and sock.kind == "negative" then
                    return uid, sIdx
                end
            end
        end
    end
    return nil, nil
end

local function findFirstDefectiveItem(Snowflakes, pid)
    local uid, sIdx = findFirstStandaloneNegative(Snowflakes, pid)
    if uid then return uid, sIdx end
    return findFirstDefect(Snowflakes, pid)
end

local function findBestPassiveAmpTarget(Snowflakes, pid)
    local items = Snowflakes and Snowflakes.playerItems and Snowflakes.playerItems[pid]
    if type(items) ~= "table" then return nil end
    local uids = {}
    for uid in pairs(items) do uids[#uids + 1] = uid end
    sortItemUids(uids)
    local bestUid, bestAmp = nil, math.huge
    for _, uid in ipairs(uids) do
        local rec = items[uid]
        if type(rec) == "table" and type(rec.sockets) == "table" and #rec.sockets > 0 then
            local curAmp = tonumber(rec.passiveAmpPct) or 0
            if curAmp < bestAmp then
                bestAmp = curAmp
                bestUid = uid
            end
        end
    end
    return bestUid
end

local function findOpenSocketItem(Snowflakes, pid)
    local items = Snowflakes and Snowflakes.playerItems and Snowflakes.playerItems[pid]
    if type(items) ~= "table" then return nil end
    local uids = {}
    for uid in pairs(items) do uids[#uids + 1] = uid end
    sortItemUids(uids)
    for _, uid in ipairs(uids) do
        local rec = items[uid]
        if type(rec) == "table" and rec.missingSince == nil then
            local maxS = math.max(1, math.floor(tonumber(rec.maxSockets) or 1))
            local curS = (type(rec.sockets) == "table") and #rec.sockets or 0
            if curS < maxS then
                return uid
            end
        end
    end
    return nil
end

local function autoSocketFromStash(Snowflakes, pid, heroCtx)
    if not Snowflakes or type(Snowflakes.socketFromStash) ~= "function" then return 0 end
    local socketed = 0
    local stash = Snowflakes.playerStash and Snowflakes.playerStash[pid]
    if type(stash) ~= "table" or #stash == 0 then return 0 end
    local uids = {}
    for i = 1, #stash do
        if stash[i] and stash[i].stashUid then
            uids[#uids + 1] = { stashUid = stash[i].stashUid, kind = stash[i].kind }
        end
    end
    for _, info in ipairs(uids) do
        local targetUid = (info.kind == "passive_amp")
            and findBestPassiveAmpTarget(Snowflakes, pid)
            or findOpenSocketItem(Snowflakes, pid)
        if targetUid then
            local okS, resS = pcall(Snowflakes.socketFromStash, pid, info.stashUid, targetUid, heroCtx)
            if okS and resS == true then
                socketed = socketed + 1
            end
        end
    end
    return socketed
end

local function countSnowflakesAndDefects(Snowflakes, pid, h)
    local flakeCount = 0
    local attachedDefects = 0
    local standaloneNegs = 0
    if Snowflakes then
        if Snowflakes.aggregateStats then
            local okA, agg = pcall(Snowflakes.aggregateStats, pid, h)
            if okA and type(agg) == "table" then
                flakeCount = tonumber(agg.snowflakeCount) or 0
            end
        end
        local stash = Snowflakes.playerStash and Snowflakes.playerStash[pid]
        if type(stash) == "table" then
            for i = 1, #stash do
                if stash[i] and stash[i].kind == "snowflake" then
                    flakeCount = flakeCount + 1
                end
            end
        end
        local items = Snowflakes.playerItems and Snowflakes.playerItems[pid]
        if type(items) == "table" then
            for _, rec in pairs(items) do
                if type(rec) == "table" and rec.missingSince == nil and type(rec.sockets) == "table" then
                    for _, sock in ipairs(rec.sockets) do
                        if type(sock) == "table" then
                            if sock.defect ~= nil then
                                attachedDefects = attachedDefects + 1
                            elseif sock.kind == "negative" then
                                standaloneNegs = standaloneNegs + 1
                            end
                        end
                    end
                end
            end
        end
    end
    return flakeCount, attachedDefects, standaloneNegs, (attachedDefects + standaloneNegs)
end

local function countTeamCombinedItems(runtime)
    local total = 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) and type(h.GetItemInSlot) == "function" then
            for s = 0, 14 do
                local it = h:GetItemInSlot(s)
                if isValid(it) then
                    local nm = (it.GetAbilityName and it:GetAbilityName()) or it.name
                    if nm and Bridge.COMBINED_ITEMS[nm] then
                        total = total + Bridge.COMBINED_ITEMS[nm]
                    end
                end
            end
        end
    end
    return total
end

local function countTeamUnresolvedDefects(runtime)
    local M = runtime and runtime.modules
    local Snowflakes = M and M.Snowflakes
    if not Snowflakes then return 0 end
    local total = 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            local _, _, _, totalDef = countSnowflakesAndDefects(Snowflakes, pid, h)
            total = total + totalDef
        end
    end
    return total
end

local function countLowHeartReserves(runtime)
    local M = runtime and runtime.modules
    local RunMod = M and M.Run
    local rs = runtime and runtime.runState
    local cfg = Bridge.REWARD_CFG
    if not RunMod or not rs then return 0 end
    local count = 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            local hearts = RunMod.hearts(rs, pid)
            local gold = (h.GetGold and h:GetGold()) or 0
            if hearts <= cfg.lowHeartThreshold and gold >= cfg.reserveGoldThreshold then
                count = count + 1
            end
        end
    end
    return count
end

local function scoreComponentOffer(offer, role, invSet)
    if not offer or offer.purchased then return -1e9 end
    local itemId = offer.itemId or offer.itemName
    local price = tonumber(offer.price) or 99999
    if not itemId or price <= 0 then return -1e9 end
    local prefs = ROLE_ITEM_PREFS[role] or ROLE_ITEM_PREFS.tank_support
    local base = prefs[itemId] or 1.2
    if canOfferCombine(itemId, invSet) then
        base = base + 2.6
    end
    if offer.baseCost and price < offer.baseCost then
        base = base + 0.45
    elseif offer.baseCost and price > offer.baseCost * 1.15 then
        base = base - 0.25
    end
    if type(offer.socket) == "table" then
        if offer.socket.kind == "negative" then
            base = base - 0.85
        elseif offer.socket.defect ~= nil then
            base = base - 0.25
        elseif offer.socket.flakeId ~= nil then
            base = base + 0.65
        end
    end
    return base
end

local function loadExportedPolicy(root, explicitPath)
    local candidates = {}
    if explicitPath and #explicitPath > 0 then
        candidates[#candidates + 1] = explicitPath
    end
    if root and #root > 0 then
        candidates[#candidates + 1] = root .. "/simulation/lua/exported_economy_policy.lua"
    end
    candidates[#candidates + 1] = "simulation/lua/exported_economy_policy.lua"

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

local function makeEmptyActionCounts()
    local c = {}
    for a = 0, Bridge.ACT_DIM - 1 do c[a] = 0 end
    return c
end

local function makeEmptySummary()
    return {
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
        oraclePredicted = 0,
        masterServices = 0,
        oracleCards = 0,
        yaykinSettled = 0,
    }
end

local function accumSummary(dst, src)
    if type(src) ~= "table" then return end
    for k, v in pairs(src) do
        if type(v) == "number" then
            dst[k] = (dst[k] or 0) + v
        end
    end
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
                    if rem > 0.01 then map[ab:GetAbilityName()] = rem end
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
        local pos = (h.GetAbsOrigin and h:GetAbsOrigin()) or Vector(0, 0, -128)
        if h.RespawnHero then h:RespawnHero(false, false) end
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

local function countAliveForces(runtime)
    local aliveHeroes, aliveEnemies = 0, 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isAlive(h) then aliveHeroes = aliveHeroes + 1 end
    end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        if isAlive(foes[i]) then aliveEnemies = aliveEnemies + 1 end
    end
    local pending = #((runtime.modules and runtime.modules.Arena and runtime.modules.Arena.pending) or {})
    return aliveHeroes, aliveEnemies, pending
end

local function awardFightGold(runtime, killRatio, fightIndex, fightDeaths)
    local M = runtime.modules
    local totalAwarded = 0
    local downs = tonumber(fightDeaths) or 0
    local stars = (downs == 0) and 3 or ((downs == 1) and 2 or ((downs <= 3) and 1 or 0))
    local hasCommon = M.CommonGifts and type(M.CommonGifts.has) == "function"
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            local hearts = M.Run.hearts(runtime.runState, pid)
            local hasHeritage = hasCommon and (M.CommonGifts.has(pid, "heritage") == true) or false
            local gold = M.Economy.computeFightReward(fightIndex, stars, killRatio, hearts, hasHeritage)
            if gold > 0 then
                h:ModifyGold(gold, true, DOTA_ModifyGold_Unspecified or 0)
                totalAwarded = totalAwarded + gold
            end
        end
    end
    return totalAwarded, stars
end

local function runGiftDraft(runtime, stageIndex, nextEncId, isBoss, heroBridge)
    runtime.nextEncounterId = nextEncId
    runtime.nextIsBoss = isBoss == true
    local chooserFn = nil
    if heroBridge and type(heroBridge.pickGift) == "function" then
        chooserFn = function(pid, _, offer)
            local feats = {}
            for i = 1, #offer do
                feats[i] = offer[i].feat or GiftDraft.buildCandidateFeature(runtime, pid, offer[i], stageIndex)
            end
            local idx0 = heroBridge:pickGift(feats)
            return math.max(1, math.min(#offer, (tonumber(idx0) or 0) + 1))
        end
    end
    GiftDraft.runDraftStage(runtime, stageIndex, chooserFn)
end

-- Helper to construct a deterministic Act I progression:
--   Normal 1 -> Rest 1 -> Normal 2 -> Rest 2 -> Boss 1 -> Boss Rest -> Normal 3
-- Uses a pure local Park-Miller PRNG seeded from runtime.seed so stage plans are
-- 100% identical across no_spend, heuristic, lua_policy, and external modes.
function Bridge.buildStagePlan(runtime, opts)
    opts = opts or {}
    if type(opts.stagePlan) == "table" and #opts.stagePlan > 0 then
        return opts.stagePlan
    end
    local seedVal = math.floor(math.abs(tonumber(runtime and runtime.seed) or 1)) % 2147483646 + 1
    local function nextInt()
        local q, r, MOD, MUL = 44488, 3399, 2147483647, 48271
        local hi = math.floor(seedVal / q)
        local lo = seedVal - hi * q
        local t = MUL * lo - r * hi
        if t <= 0 then t = t + MOD end
        seedVal = t
        return seedVal
    end
    local function pickIdx(n)
        return (nextInt() % n) + 1
    end
    -- Warm two steps to decorrelate consecutive integer seeds cleanly
    nextInt()
    nextInt()

    local normPool = {}
    for i = 1, #Bridge.NORMAL_POOL do normPool[i] = Bridge.NORMAL_POOL[i] end
    local n1 = opts.normal1 or table.remove(normPool, pickIdx(#normPool))
    local n2 = opts.normal2 or table.remove(normPool, pickIdx(#normPool))
    local n3 = opts.normal3 or table.remove(normPool, pickIdx(#normPool))
    local b1 = opts.boss1 or Bridge.BOSS_POOL[pickIdx(#Bridge.BOSS_POOL)]

    return {
        { kind = "fight", id = n1, isBoss = false, act = 1, normalIdx = 1, budgetIdx = 1, stageProgress = 1 },
        { kind = "rest",  id = "rest_1", isBossRest = false, act = 1, normalIdx = 1, stageProgress = 1 },
        { kind = "fight", id = n2, isBoss = false, act = 1, normalIdx = 2, budgetIdx = 2, stageProgress = 2 },
        { kind = "rest",  id = "rest_2", isBossRest = false, act = 1, normalIdx = 2, stageProgress = 2 },
        { kind = "fight", id = b1, isBoss = true,  act = 1, normalIdx = 2, budgetIdx = 4, stageProgress = 3 },
        { kind = "rest",  id = "boss_rest", isBossRest = true, act = 2, normalIdx = 3, stageProgress = 3, draftStage = 2, nextEncId = n3 },
        { kind = "fight", id = n3, isBoss = false, act = 2, normalIdx = 4, budgetIdx = 5, stageProgress = 4 },
    }
end

function Bridge.new(opts)
    opts = opts or {}
    local mode = tostring(opts.mode or "lua_policy")
    if mode == "trained_economy_lua" then mode = "lua_policy" end
    if mode == "no_spend_baseline" then mode = "no_spend" end
    if mode == "heuristic_driver" then mode = "heuristic" end
    local self = setmetatable({
        mode = mode,
        policyPath = opts.policyPath,
        policy = nil,
        policySource = nil,
        maxDecisionsPerHero = math.max(1, math.floor(tonumber(opts.maxDecisionsPerHero) or Bridge.MAX_DECISIONS_PER_HERO)),
        normalDuration = tonumber(opts.normalDuration) or 28.0,
        normalCleanupLimit = tonumber(opts.normalCleanupLimit) or 32.0,
        maxBossTime = tonumber(opts.maxBossTime) or 160.0,
        subDt = tonumber(opts.subDt) or 0.1,
    }, Bridge)
    if mode == "lua_policy" then
        self:loadPolicy(opts.root, opts.policyPath)
    end
    return self
end

function Bridge:loadPolicy(root, explicitPath)
    local mod, src = loadExportedPolicy(root, explicitPath or self.policyPath)
    if mod then
        self.policy = mod
        self.policySource = src
        return true, src
    end
    self.policy = nil
    self.policySource = src
    return false, src
end

function Bridge:setMode(mode, root, policyPath)
    local m = tostring(mode or self.mode)
    if m == "trained_economy_lua" then m = "lua_policy" end
    if m == "no_spend_baseline" then m = "no_spend" end
    if m == "heuristic_driver" then m = "heuristic" end
    self.mode = m
    if policyPath ~= nil then self.policyPath = policyPath end
    if m == "lua_policy" then
        local ok, src = self:loadPolicy(root, self.policyPath)
        assert(ok, "Failed to load exported economy policy: " .. tostring(src))
    end
end

-- Prepare real rest-phase state (NPCs, Master escrow claim, per-hero shops & Mephisto rolls ONCE per rest).
function Bridge:beginRestPhase(runtime, stageDef)
    local M = runtime.modules
    local Economy = M.Economy
    local Snowflakes = M.Snowflakes
    local NPCs = M.NPCs
    local act = math.max(1, math.min(3, tonumber(stageDef.act) or 1))
    local normalIndex = math.max(1, tonumber(stageDef.normalIdx) or 1)
    local shopRng = M.RNG.stream("economy")
    local npcRng = M.RNG.stream("npcs")

    local stageNpcs = (NPCs and NPCs.getRestNpcsForStage) and NPCs.getRestNpcsForStage(normalIndex, act) or {}
    local hasNpc = {}
    for _, nm in ipairs(stageNpcs) do hasNpc[nm] = true end
    if NPCs and hasNpc.master and NPCs.resetMasterVisit then
        pcall(NPCs.resetMasterVisit)
    end

    local ctx = {
        act = act,
        normalIndex = normalIndex,
        stageProgress = tonumber(stageDef.stageProgress) or normalIndex,
        isBossRest = stageDef.isBossRest == true,
        hasNpc = hasNpc,
        oracleDone = {},
        mephistoRolled = {},
        mephistoDone = {},
        eggTakenThisRest = false,
        goldBefore = {},
        summary = makeEmptySummary(),
        actionCounts = makeEmptyActionCounts(),
        shopRng = shopRng,
        npcRng = npcRng,
    }

    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            ctx.goldBefore[pid] = (h.GetGold and h:GetGold()) or 0
            local heroCtx = buildHeroCtx(runtime, pid, h)
            if Snowflakes and Snowflakes.reconcileInventory then
                pcall(Snowflakes.reconcileInventory, pid, h, { allowCombine = true })
            end
            if NPCs and hasNpc.master and NPCs.claimMasterEscrow then
                pcall(NPCs.claimMasterEscrow, pid, h, npcRng)
            end
            if Economy and Economy.generateShop then
                Economy.generateShop(pid, act, heroCtx, {}, shopRng, h, NPCs and NPCs.state or nil)
            end
            if NPCs and hasNpc.mephistopheles and NPCs.rollMephistoVisit then
                local okM, visit = pcall(NPCs.rollMephistoVisit, pid, npcRng, h)
                if okM and type(visit) == "table" then
                    ctx.mephistoRolled[pid] = visit
                end
            end
        end
    end

    return ctx
end

function Bridge:finishHeroRest(runtime, pid, ctx)
    local M = runtime.modules
    local Snowflakes = M.Snowflakes
    local h = runtime.team and runtime.team[pid]
    if not isValid(h) then return end
    local extraSlots = getExtraBackpackSlots(M, pid)
    local maxActiveSlot = 5 + extraSlots
    promoteBackpackItems(h, maxActiveSlot)
    local heroCtx = buildHeroCtx(runtime, pid, h)
    if Snowflakes then
        if Snowflakes.reconcileInventory then
            pcall(Snowflakes.reconcileInventory, pid, h, { allowCombine = true })
        end
        autoSocketFromStash(Snowflakes, pid, heroCtx)
        if Snowflakes.applyToHero then
            pcall(Snowflakes.applyToHero, pid, h)
        end
    end
    if h.CalculateStatBonus then h:CalculateStatBonus(true) end
    local gBefore = ctx.goldBefore[pid] or 0
    local gAfter = (h.GetGold and h:GetGold()) or 0
    if gBefore > gAfter then
        ctx.summary.goldSpent = ctx.summary.goldSpent + (gBefore - gAfter)
    end
end

-- Helper checks for exact legality mask & action execution
local function findBestComponentOffer(Economy, pid, h, role, invSet, freeActive)
    local shop = Economy and Economy.shops and Economy.shops[pid]
    if not shop or type(shop.columns) ~= "table" then return nil, -1e9 end
    local gold = (h.GetGold and h:GetGold()) or 0
    local bestIdx, bestScore = nil, -1e9
    for cIdx, offer in ipairs(shop.columns) do
        if offer and not offer.purchased then
            local price = tonumber(offer.price) or 999999
            local itemId = offer.itemId or offer.itemName
            if gold >= price and itemId and (freeActive > 0 or canOfferCombine(itemId, invSet)) then
                local sc = scoreComponentOffer(offer, role, invSet)
                if sc > bestScore then
                    bestScore = sc
                    bestIdx = cIdx
                end
            end
        end
    end
    return bestIdx, bestScore
end

local function canRerollForComponents(Economy, pid, h, freeActive, act)
    if freeActive <= 0 then return false end
    local shop = Economy and Economy.shops and Economy.shops[pid]
    if not shop or not Economy.rerollShop then return false end
    local allPurchased = true
    for _, offer in ipairs(shop.columns or {}) do
        if offer and not offer.purchased then allPurchased = false; break end
    end
    if not allPurchased then return false end
    local freeLeft = tonumber(shop.freeRerollsLeft) or 0
    local rCost = Economy.computeRerollCost(act, shop.rerolls or 0, freeLeft)
    local gold = (h.GetGold and h:GetGold()) or 0
    return freeLeft > 0 or gold >= (rCost + 450)
end

local function findAffordableSnowflakeOffer(Economy, Snowflakes, pid, h)
    local shop = Economy and Economy.shops and Economy.shops[pid]
    if not shop or type(shop.specials) ~= "table" or not Snowflakes then return nil, nil end
    local gold = (h.GetGold and h:GetGold()) or 0
    -- Prefer direct snowflake offer first, then passive_amp if hero owns a socketed item
    for sIdx, offer in ipairs(shop.specials) do
        if offer and not offer.purchased and offer.kind == "snowflake" and gold >= (tonumber(offer.price) or 999999) then
            return sIdx, "snowflake"
        end
    end
    local ampTarget = findBestPassiveAmpTarget(Snowflakes, pid)
    if ampTarget then
        for sIdx, offer in ipairs(shop.specials) do
            if offer and not offer.purchased and offer.kind == "passive_amp" and gold >= (tonumber(offer.price) or 999999) then
                return sIdx, "passive_amp", ampTarget
            end
        end
    end
    return nil, nil
end

local function findDefectRemovalOption(Economy, NPCs, Snowflakes, pid, h, ctx)
    if not Snowflakes then return nil end
    local gold = (h.GetGold and h:GetGold()) or 0
    local shop = Economy and Economy.shops and Economy.shops[pid]
    local defUid, defSock = findFirstDefect(Snowflakes, pid)
    if defUid and shop and type(shop.specials) == "table" then
        for sIdx, offer in ipairs(shop.specials) do
            if offer and not offer.purchased and offer.kind == "defect_remover" and gold >= (tonumber(offer.price) or 999999) then
                return { via = "shop", slotIdx = sIdx, itemUid = defUid, socketIdx = defSock }
            end
        end
    end
    if ctx and ctx.hasNpc and ctx.hasNpc.master and NPCs and NPCs.MASTER_SERVICES and NPCs.MASTER_SERVICES.delete then
        local used = NPCs.state and NPCs.state.masterUsed and NPCs.state.masterUsed[pid]
        if not (used and used.delete) then
            local mCost = tonumber(NPCs.MASTER_SERVICES.delete.cost) or 400
            local anyUid, anySock = findFirstDefectiveItem(Snowflakes, pid)
            if anyUid and gold >= mCost then
                return { via = "master_delete", itemUid = anyUid, socketIdx = anySock, cost = mCost }
            end
        end
    end
    return nil
end

local function findScepterOrShardOffer(Economy, pid, h)
    local shop = Economy and Economy.shops and Economy.shops[pid]
    if not shop or type(shop.specials) ~= "table" then return nil, nil end
    local gold = (h.GetGold and h:GetGold()) or 0
    local hasScep = heroHasScepter(h)
    local hasShd = heroHasShard(h)
    if not hasScep then
        for sIdx, offer in ipairs(shop.specials) do
            if offer and not offer.purchased and offer.kind == "scepter" and gold >= (tonumber(offer.price) or 999999) then
                return sIdx, "scepter"
            end
        end
    end
    if not hasShd then
        for sIdx, offer in ipairs(shop.specials) do
            if offer and not offer.purchased and offer.kind == "shard" and gold >= (tonumber(offer.price) or 999999) then
                return sIdx, "shard"
            end
        end
    end
    return nil, nil
end

local function findAvailableNpcDeal(NPCs, Snowflakes, pid, h, ctx, freeActive6)
    if not NPCs or not ctx or not ctx.hasNpc then return nil end
    local gold = (h.GetGold and h:GetGold()) or 0
    if ctx.hasNpc.oracle and not ctx.oracleDone[pid] and NPCs.oraclePredict then
        return { kind = "oracle" }
    end
    if ctx.hasNpc.mephistopheles and not ctx.mephistoDone[pid] and NPCs.acceptMephistoDeal then
        local visit = ctx.mephistoRolled[pid] or (NPCs.state and NPCs.state.mephistoOffers and NPCs.state.mephistoOffers[pid])
        if visit and not visit.accepted and type(visit.offers) == "table" and visit.offers[1] and visit.offers[1].id then
            return { kind = "mephistopheles", offers = visit.offers }
        end
    end
    if ctx.hasNpc.yaykin and not ctx.eggTakenThisRest and NPCs.yaykinTakeEgg then
        local existing = NPCs.state and NPCs.state.yaykin and NPCs.state.yaykin[pid]
        local canTake = not (existing and (existing.hasEgg or existing.broken or not existing.settled))
        if canTake and freeActive6 >= 2 then
            return { kind = "yaykin" }
        end
    end
    if ctx.hasNpc.master and NPCs.useMasterService and Snowflakes then
        local used = NPCs.state and NPCs.state.masterUsed and NPCs.state.masterUsed[pid]
        local openUid = findOpenSocketItem(Snowflakes, pid)
        if openUid and not (used and used.fill) and gold >= (tonumber(NPCs.MASTER_SERVICES.fill.cost) or 800) then
            return { kind = "master_fill", itemUid = openUid }
        end
        local defUid = findFirstDefectiveItem(Snowflakes, pid)
        if defUid and not (used and used.replace) and gold >= (tonumber(NPCs.MASTER_SERVICES.replace.cost) or 600) then
            return { kind = "master_replace", itemUid = defUid }
        end
    end
    return nil
end

local function computeTeamVitals(runtime)
    local M = runtime and runtime.modules
    local RunMod = M and M.Run
    local rs = runtime and runtime.runState
    local minHearts = 5
    local hpSum, hpCnt = 0, 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            local hearts = (RunMod and rs) and RunMod.hearts(rs, pid) or 3
            if hearts < minHearts then minHearts = hearts end
            local hpPct = isAlive(h) and ((h.GetHealthPercent and h:GetHealthPercent()) or 100) or 0
            hpSum = hpSum + hpPct
            hpCnt = hpCnt + 1
        end
    end
    if hpCnt == 0 then return 0, 0 end
    return minHearts, (hpSum / hpCnt)
end

-- Exact 18-D bounded [-2, 2] observation vector + 7-D strict legality mask (0/1).
function Bridge:buildObsAndMask(runtime, pid, ctx)
    local M = runtime.modules
    local Economy = M.Economy
    local Snowflakes = M.Snowflakes
    local NPCs = M.NPCs
    local RunMod = M.Run
    local rs = runtime.runState
    local h = runtime.team and runtime.team[pid]
    assert(isValid(h), "EconomyPolicyBridge:buildObsAndMask invalid hero pid=" .. tostring(pid))

    local kind = heroKind(h)
    local role = Bridge.HERO_ROLES[kind] or "tank_support"
    local extraSlots = getExtraBackpackSlots(M, pid)
    local maxActiveSlot = 5 + extraSlots
    local invSet, freeActive, activeCount = collectInventoryInfo(h, maxActiveSlot)
    local _, freeActive6 = collectInventoryInfo(h, 5)

    local gold = (h.GetGold and h:GetGold()) or 0
    local hearts = (RunMod and rs) and RunMod.hearts(rs, pid) or 3
    local maxHearts = (RunMod and RunMod.config and RunMod.config.maxHearts) or (Economy.CFG and Economy.CFG.maxHearts) or 5
    local heartCost = (Economy.CFG and Economy.CFG.heartCost) or 800
    local hpPct = isAlive(h) and ((h.GetHealthPercent and h:GetHealthPercent()) or 100) or 0
    local flakeCount, attachedDefects, standaloneNegs, totalDefects = countSnowflakesAndDefects(Snowflakes, pid, h)
    local hasScep = heroHasScepter(h)
    local hasShd = heroHasShard(h)
    local teamMinHearts, teamAvgHp = computeTeamVitals(runtime)

    -- Strict 7-D legality mask (1-based for actions 0..6)
    local compIdx = findBestComponentOffer(Economy, pid, h, role, invSet, freeActive)
    local canBuyComp = (compIdx ~= nil) or canRerollForComponents(Economy, pid, h, freeActive, ctx.act)
    local canBuyHeart = (RunMod ~= nil and rs ~= nil and hearts < maxHearts and gold >= heartCost)
    local sfIdx = findAffordableSnowflakeOffer(Economy, Snowflakes, pid, h)
    local canBuySf = (sfIdx ~= nil)
    local remOpt = findDefectRemovalOption(Economy, NPCs, Snowflakes, pid, h, ctx)
    local canRemoveDef = (remOpt ~= nil)
    local ssIdx = findScepterOrShardOffer(Economy, pid, h)
    local canBuySS = (ssIdx ~= nil)
    local npcOpt = findAvailableNpcDeal(NPCs, Snowflakes, pid, h, ctx, freeActive6)
    local canNpc = (npcOpt ~= nil)

    local canAffordCheapestUpgrade = (canBuyComp or canBuySf or canBuySS)

    local obs = {
        clamp(gold / 5000.0, 0.0, 2.0),                                   -- [1] gold / 5000
        clamp(hearts / 3.0, 0.0, 2.0),                                    -- [2] hearts / 3
        clamp(hpPct / 100.0, 0.0, 1.0),                                   -- [3] hpPct / 100
        clamp(freeActive / 6.0, 0.0, 1.5),                                -- [4] freeInvSlots / 6
        clamp(flakeCount / 6.0, 0.0, 2.0),                                -- [5] snowflakeCount / 6
        clamp(totalDefects / 3.0, 0.0, 2.0),                              -- [6] defectCount / 3
        hasScep and 1.0 or 0.0,                                           -- [7] hasScepter
        hasShd and 1.0 or 0.0,                                            -- [8] hasShard
        clamp(activeCount / 6.0, 0.0, 1.5),                               -- [9] itemCount / 6
        clamp((ctx.act or 1) / 3.0, 0.0, 1.0),                            -- [10] act / 3
        clamp((ctx.stageProgress or 1) / 5.0, 0.0, 1.0),                  -- [11] stageProgress / 5
        ctx.isBossRest and 1.0 or 0.0,                                    -- [12] isBossRest
        clamp(teamMinHearts / 3.0, 0.0, 2.0),                             -- [13] teamMinHearts / 3
        clamp(teamAvgHp / 100.0, 0.0, 1.0),                               -- [14] teamAvgHp / 100
        (role == "carry") and 1.0 or 0.0,                                 -- [15] role=carry
        (role == "caster") and 1.0 or 0.0,                                -- [16] role=caster
        (role == "tank_support") and 1.0 or 0.0,                          -- [17] role=tank_support
        canAffordCheapestUpgrade and 1.0 or 0.0,                          -- [18] canAffordCheapestUpgrade
    }

    local mask = {
        canBuyComp and 1 or 0,
        canBuyHeart and 1 or 0,
        canBuySf and 1 or 0,
        canRemoveDef and 1 or 0,
        canBuySS and 1 or 0,
        canNpc and 1 or 0,
        1, -- FINISH_SAVE_GOLD always legal
    }

    local info = {
        pid = pid,
        hero = kind,
        role = role,
        gold = gold,
        hearts = hearts,
        hpPct = hpPct,
        freeInvSlots = freeActive,
        snowflakeCount = flakeCount,
        attachedDefects = attachedDefects,
        standaloneNegatives = standaloneNegs,
        defectCount = totalDefects,
        hasScepter = hasScep,
        hasShard = hasShd,
        act = ctx.act,
        stageProgress = ctx.stageProgress,
        isBossRest = ctx.isBossRest,
    }

    return obs, mask, info
end

function Bridge:selectLuaAction(obs, mask)
    if self.policy and type(self.policy.act) == "function" then
        local a = self.policy.act(obs, mask)
        if type(a) == "number" and a >= 0 and a < Bridge.ACT_DIM and mask[a + 1] == 1 then
            return a
        end
    end
    return 6
end

function Bridge:executeAction(runtime, pid, requestedAction, ctx, mask)
    local act = math.floor(tonumber(requestedAction) or 6)
    if act < 0 or act >= Bridge.ACT_DIM or (mask and mask[act + 1] == 0) then
        act = 6
    end

    local M = runtime.modules
    local Economy = M.Economy
    local Snowflakes = M.Snowflakes
    local NPCs = M.NPCs
    local RunMod = M.Run
    local rs = runtime.runState
    local h = runtime.team and runtime.team[pid]
    if not isValid(h) then
        ctx.actionCounts[6] = (ctx.actionCounts[6] or 0) + 1
        return 6, false
    end

    local kind = heroKind(h)
    local role = Bridge.HERO_ROLES[kind] or "tank_support"
    local extraSlots = getExtraBackpackSlots(M, pid)
    local maxActiveSlot = 5 + extraSlots
    local heroCtx = buildHeroCtx(runtime, pid, h)
    local invSet, freeActive = collectInventoryInfo(h, maxActiveSlot)
    local _, freeActive6 = collectInventoryInfo(h, 5)
    local succeeded = false

    if act == 0 then
        -- BUY_ITEM_COMPONENT
        if canRerollForComponents(Economy, pid, h, freeActive, ctx.act) then
            local curShop = Economy.shops[pid]
            local okR, newShop, rErr, paidCost = pcall(Economy.rerollShop, pid, h:GetGold(), heroCtx, {}, ctx.shopRng, h)
            if okR and type(newShop) == "table" and not rErr then
                local pay = tonumber(paidCost) or 0
                if pay > 0 then h:SpendGold(pay, DOTA_ModifyGold_PurchaseItem or 1) end
                ctx.summary.rerollsUsed = ctx.summary.rerollsUsed + 1
            end
        end
        local cIdx = findBestComponentOffer(Economy, pid, h, role, invSet, freeActive)
        if cIdx then
            local res = Economy.purchaseShopSlot(pid, "columns", cIdx, h, Snowflakes)
            if res and res.ok then
                succeeded = true
                ctx.summary.itemsBought = ctx.summary.itemsBought + 1
                promoteBackpackItems(h, maxActiveSlot)
                if Snowflakes then
                    autoSocketFromStash(Snowflakes, pid, buildHeroCtx(runtime, pid, h))
                    if Snowflakes.applyToHero then pcall(Snowflakes.applyToHero, pid, h) end
                end
                if h.CalculateStatBonus then h:CalculateStatBonus(true) end
            end
        end
    elseif act == 1 then
        -- BUY_HEART
        if RunMod and rs and Economy.purchaseHeart then
            local okH, boughtH = pcall(Economy.purchaseHeart, pid, h, rs, RunMod)
            if okH and boughtH == true then
                succeeded = true
                ctx.summary.heartsBought = ctx.summary.heartsBought + 1
            end
        end
    elseif act == 2 then
        -- BUY_SNOWFLAKE (real specials snowflake / passive_amp offer, auto-socketed from stash if open socket)
        local sIdx, sKind, ampTarget = findAffordableSnowflakeOffer(Economy, Snowflakes, pid, h)
        if sIdx then
            local res
            if sKind == "passive_amp" then
                res = Economy.purchaseShopSlot(pid, "specials", sIdx, h, Snowflakes, ampTarget)
            else
                res = Economy.purchaseShopSlot(pid, "specials", sIdx, h, Snowflakes)
            end
            if res and res.ok then
                succeeded = true
                ctx.summary.snowflakesBought = ctx.summary.snowflakesBought + 1
                if sKind == "snowflake" and Snowflakes then
                    autoSocketFromStash(Snowflakes, pid, heroCtx)
                end
                if Snowflakes and Snowflakes.applyToHero then pcall(Snowflakes.applyToHero, pid, h) end
                if h.CalculateStatBonus then h:CalculateStatBonus(true) end
            end
        end
    elseif act == 3 then
        -- REMOVE_DEFECT (Defect Remover special offer first, else Master delete service)
        local remOpt = findDefectRemovalOption(Economy, NPCs, Snowflakes, pid, h, ctx)
        if remOpt then
            if remOpt.via == "shop" then
                local res = Economy.purchaseShopSlot(pid, "specials", remOpt.slotIdx, h, Snowflakes, remOpt.itemUid, remOpt.socketIdx)
                if res and res.ok then
                    succeeded = true
                    ctx.summary.defectsRemoved = ctx.summary.defectsRemoved + 1
                end
            elseif remOpt.via == "master_delete" then
                local okD, did = pcall(NPCs.useMasterService, pid, "delete", {
                    hero = h,
                    itemUid = remOpt.itemUid,
                    socketIdx = remOpt.socketIdx,
                    heroCtx = heroCtx,
                })
                if okD and did == true then
                    succeeded = true
                    ctx.summary.defectsRemoved = ctx.summary.defectsRemoved + 1
                    ctx.summary.masterServices = ctx.summary.masterServices + 1
                end
            end
            if succeeded then
                if Snowflakes and Snowflakes.applyToHero then pcall(Snowflakes.applyToHero, pid, h) end
                if h.CalculateStatBonus then h:CalculateStatBonus(true) end
            end
        end
    elseif act == 4 then
        -- BUY_SCEPTER_OR_SHARD
        local sIdx, sKind = findScepterOrShardOffer(Economy, pid, h)
        if sIdx then
            local res = Economy.purchaseShopSlot(pid, "specials", sIdx, h, Snowflakes)
            if res and res.ok then
                succeeded = true
                if sKind == "scepter" then
                    ctx.summary.sceptersBought = ctx.summary.sceptersBought + 1
                else
                    ctx.summary.shardsBought = ctx.summary.shardsBought + 1
                end
                promoteBackpackItems(h, maxActiveSlot)
                if h.CalculateStatBonus then h:CalculateStatBonus(true) end
            end
        end
    elseif act == 5 then
        -- ACCEPT_NPC_DEAL (Oracle -> Mephistopheles -> Yaykin -> Master fill/replace)
        local npcOpt = findAvailableNpcDeal(NPCs, Snowflakes, pid, h, ctx, freeActive6)
        if npcOpt then
            if npcOpt.kind == "oracle" then
                local teamMinHearts, teamAvgHp = computeTeamVitals(runtime)
                local pred = (teamAvgHp >= 65 and teamMinHearts >= 2) and 3 or 2
                local okP = pcall(NPCs.oraclePredict, pid, pred)
                if okP then
                    ctx.oracleDone[pid] = true
                    succeeded = true
                    ctx.summary.npcActions = ctx.summary.npcActions + 1
                    ctx.summary.oraclePredicted = ctx.summary.oraclePredicted + 1
                end
            elseif npcOpt.kind == "mephistopheles" then
                -- Prefer safer trade-off deals if multiple offered (avoid heavy dmg_in / max_hp penalty for low-HP roles)
                local chosenDeal = npcOpt.offers[1]
                if npcOpt.offers[2] then
                    local function dealPenaltyScore(d)
                        local pen = d.penalty or {}
                        if pen.dmg_in_pct then return -3.0 end
                        if pen.max_hp_pct and pen.max_hp_pct < 0 then return -2.5 end
                        if pen.ms_pct and pen.ms_pct < 0 then return -1.5 end
                        if pen.magic_resist and pen.magic_resist < 0 then return -1.2 end
                        return -0.5
                    end
                    if dealPenaltyScore(npcOpt.offers[2]) > dealPenaltyScore(npcOpt.offers[1]) then
                        chosenDeal = npcOpt.offers[2]
                    end
                end
                local okA, resA = pcall(NPCs.acceptMephistoDeal, pid, chosenDeal.id, h)
                if okA and resA == true then
                    ctx.mephistoDone[pid] = true
                    succeeded = true
                    ctx.summary.npcActions = ctx.summary.npcActions + 1
                    ctx.summary.mephistoAccepted = ctx.summary.mephistoAccepted + 1
                end
            elseif npcOpt.kind == "yaykin" then
                local okY, eggSt = pcall(NPCs.yaykinTakeEgg, pid, ctx.act, ctx.act >= 2, h)
                if okY and type(eggSt) == "table" and eggSt.hasEgg == true then
                    ctx.eggTakenThisRest = true
                    succeeded = true
                    ctx.summary.npcActions = ctx.summary.npcActions + 1
                    ctx.summary.yaykinTaken = ctx.summary.yaykinTaken + 1
                end
            elseif npcOpt.kind == "master_fill" then
                local okF, filled = pcall(NPCs.useMasterService, pid, "fill", {
                    hero = h,
                    itemUid = npcOpt.itemUid,
                    heroCtx = heroCtx,
                })
                if okF and filled == true then
                    succeeded = true
                    ctx.summary.npcActions = ctx.summary.npcActions + 1
                    ctx.summary.masterServices = ctx.summary.masterServices + 1
                end
            elseif npcOpt.kind == "master_replace" then
                local okR, rep = pcall(NPCs.useMasterService, pid, "replace", {
                    hero = h,
                    itemUid = npcOpt.itemUid,
                    heroCtx = heroCtx,
                })
                if okR and rep == true then
                    succeeded = true
                    ctx.summary.npcActions = ctx.summary.npcActions + 1
                    ctx.summary.masterServices = ctx.summary.masterServices + 1
                end
            end
            if succeeded then
                if Snowflakes and Snowflakes.applyToHero then pcall(Snowflakes.applyToHero, pid, h) end
                if h.CalculateStatBonus then h:CalculateStatBonus(true) end
            end
        end
    else
        -- 6: FINISH_SAVE_GOLD
        succeeded = true
    end

    if not succeeded and act ~= 6 then
        act = 6
    end
    ctx.actionCounts[act] = (ctx.actionCounts[act] or 0) + 1
    return act, succeeded
end

-- Execute a single fight stage under release rules (4s on-spot revive with CDs preserved, 1st-wipe rescue vs 2nd-wipe defeat).
function Bridge:runFightStage(runtime, stageDef, heroBridge, hordeBridge, frozenRestCds)
    local M = runtime.modules
    local rs = runtime.runState
    local deathsBefore = runtime.heroDeaths or 0
    local killsBefore = runtime.enemyKills or 0

    if frozenRestCds then
        restoreFrozenCooldowns(runtime, frozenRestCds)
    end
    -- Ensure living heroes remain ready; revive waiting heroes with hearts on spot only when boss rest or timer elapsed.
    runtime:startEncounter(stageDef.id)
    if hordeBridge and hordeBridge.resetEpisode then hordeBridge:resetEpisode(runtime) end
    if heroBridge and heroBridge.resetEpisode then heroBridge:resetEpisode(runtime) end

    local stageElapsed = 0.0
    local reinfCancelled = false
    local outcome = "timeout"
    local wipesThisFight = 0
    local limit = stageDef.isBoss and self.maxBossTime or (self.normalDuration + self.normalCleanupLimit)
    local subDt = self.subDt

    while stageElapsed < limit do
        if heroBridge then heroBridge:step(runtime, subDt) end
        local now = runtime:tick(subDt)
        stageElapsed = stageElapsed + subDt

        -- Process individual 4s on-spot revives WITHOUT cooldown reset (winter/run.lua)
        if rs and rs.waiting then
            for pid = 0, 3 do
                local waitAt = rs.waiting[pid]
                if waitAt and now >= waitAt then
                    local h = runtime.team and runtime.team[pid]
                    if isValid(h) and not isAlive(h) then
                        respawnHeroOnSpot(runtime, pid, false)
                    else
                        M.Run.up(rs, pid)
                    end
                end
            end
        end

        local aliveHeroes, aliveEnemies, pending = countAliveForces(runtime)
        if M.Run.wipe(rs, aliveHeroes) then
            local rescued = M.Run.handleWipe(rs, { 0, 1, 2, 3 })
            wipesThisFight = wipesThisFight + 1
            if runtime.manager and runtime.manager:getState() and runtime.manager:getState().active then
                pcall(runtime.manager.finish, runtime.manager, rescued and "first_wipe_recovery" or "second_wipe_defeat")
            end
            if rescued then
                for pid = 0, 3 do respawnHeroOnSpot(runtime, pid, true) end
                outcome = "wipe_rescued"
            else
                outcome = "wipe_defeat"
            end
            break
        end

        if not stageDef.isBoss then
            local encSt = runtime.manager:getState()
            if not reinfCancelled and stageElapsed >= self.normalDuration then
                reinfCancelled = true
                runtime.manager:cancelReinforcements()
                if encSt then encSt.endsAt = GameRules:GetGameTime() end
            end
            if reinfCancelled and aliveEnemies == 0 and pending == 0 then
                runtime.manager:finish(stageDef.id .. "_cleared")
                outcome = "clear"
                break
            end
        else
            if runtime.manager:isComplete() then
                runtime.manager:finish(stageDef.id .. "_cleared")
                outcome = "clear"
                break
            end
        end
    end

    if outcome == "timeout" then
        if runtime.manager and runtime.manager:getState() and runtime.manager:getState().active then
            pcall(runtime.manager.finish, runtime.manager, stageDef.id .. "_timeout")
        end
    end

    local fightDeaths = math.max(0, (runtime.heroDeaths or 0) - deathsBefore)
    local fightKills = math.max(0, (runtime.enemyKills or 0) - killsBefore)
    local _, remEnemies = countAliveForces(runtime)
    local cleared = (outcome == "clear")
    local goldEarned = 0
    local stars = 0
    local npcRes = {}

    if cleared then
        local killRatio = stageDef.isBoss and 1.0 or math.min(1.0, fightKills / math.max(1.0, fightKills + remEnemies))
        goldEarned, stars = awardFightGold(runtime, killRatio, stageDef.budgetIdx or 1, fightDeaths)
        npcRes = RestEconomy.onFightComplete(runtime, { stars = stars, isBoss = stageDef.isBoss == true })
    elseif outcome == "timeout" then
        -- Partial timeout payout strictly reflects killRatio with 0 stars (no fake completion clear!)
        local killRatio = math.min(1.0, fightKills / math.max(1.0, fightKills + remEnemies))
        goldEarned, stars = awardFightGold(runtime, killRatio * 0.5, stageDef.budgetIdx or 1, math.max(4, fightDeaths))
        if runtime.modules.NPCs and runtime.modules.NPCs.timberOnFightComplete then
            pcall(runtime.modules.NPCs.timberOnFightComplete)
        end
    end

    return {
        id = stageDef.id,
        isBoss = stageDef.isBoss == true,
        outcome = outcome,
        cleared = cleared,
        bossKilled = cleared and (stageDef.isBoss == true),
        duration = stageElapsed,
        deaths = fightDeaths,
        kills = fightKills,
        wipes = wipesThisFight,
        goldEarned = goldEarned,
        stars = stars,
        oracleCards = npcRes.oracleCards or 0,
        yaykinSettled = npcRes.yaykinSettled or 0,
    }
end

function Bridge.computeCampaignReturn(stats)
    local cfg = Bridge.REWARD_CFG
    return (stats.stagesCleared or 0) * cfg.stageClear
        + (stats.bossKills or 0) * cfg.bossKill
        + (stats.heroDeaths or 0) * cfg.heroDeath
        + (stats.wipes or 0) * cfg.wipe
        + (stats.combinedItems or 0) * cfg.combinedItem
        + (stats.unresolvedDefects or 0) * cfg.unresolvedDefect
        + (stats.lowHeartReserves or 0) * cfg.lowHeartReserve
end

function Bridge.computeFightStepReward(fightRes)
    local cfg = Bridge.REWARD_CFG
    local r = 0.0
    if fightRes.cleared then r = r + cfg.stageClear end
    if fightRes.bossKilled then r = r + cfg.bossKill end
    r = r + (fightRes.deaths or 0) * cfg.heroDeath
    r = r + (fightRes.wipes or 0) * cfg.wipe
    return r
end

function Bridge.computeTerminalBonus(runtime)
    local cfg = Bridge.REWARD_CFG
    local combined = countTeamCombinedItems(runtime)
    local defects = countTeamUnresolvedDefects(runtime)
    local reserves = countLowHeartReserves(runtime)
    local bonus = combined * cfg.combinedItem + defects * cfg.unresolvedDefect + reserves * cfg.lowHeartReserve
    return bonus, combined, defects, reserves
end

function Bridge:runRestPhaseNonInteractive(runtime, stageDef, heroBridge)
    if stageDef.isBossRest then
        for pid = 0, 3 do respawnHeroOnSpot(runtime, pid, true) end
        if stageDef.draftStage then
            runGiftDraft(runtime, stageDef.draftStage, stageDef.nextEncId, false, heroBridge)
        end
    end

    if self.mode == "heuristic" then
        local sum = RestEconomy.runRestPhase(runtime, {
            act = stageDef.act or 1,
            normalIndex = stageDef.normalIdx or 1,
            isBossRest = stageDef.isBossRest == true,
        })
        return sum, makeEmptyActionCounts()
    end

    local ctx = self:beginRestPhase(runtime, stageDef)
    if self.mode == "no_spend" then
        for pid = 0, 3 do
            ctx.actionCounts[6] = (ctx.actionCounts[6] or 0) + 1
            self:finishHeroRest(runtime, pid, ctx)
        end
        return ctx.summary, ctx.actionCounts
    end

    -- lua_policy: up to K=maxDecisionsPerHero sequential decisions per hero
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            for _ = 1, self.maxDecisionsPerHero do
                local obs, mask = self:buildObsAndMask(runtime, pid, ctx)
                local chosen = self:selectLuaAction(obs, mask)
                local executed = self:executeAction(runtime, pid, chosen, ctx, mask)
                if executed == 6 then break end
            end
            self:finishHeroRest(runtime, pid, ctx)
        end
    end
    return ctx.summary, ctx.actionCounts
end

-- Run a full non-interactive multi-stage campaign episode (used for evaluation & baselines).
function Bridge:runEpisode(runtime, heroBridge, hordeBridge, opts)
    opts = opts or {}
    local stagePlan = Bridge.buildStagePlan(runtime, opts)
    local stats = {
        stagesCleared = 0,
        normalStagesCleared = 0,
        bossKills = 0,
        totalStages = 0,
        heroDeaths = 0,
        wipes = 0,
        goldEarned = 0,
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
        oraclePredicted = 0,
        masterServices = 0,
        oracleCards = 0,
        yaykinSettled = 0,
        combinedItems = 0,
        unresolvedDefects = 0,
        lowHeartReserves = 0,
        durationS = 0.0,
        defeated = false,
        stages = {},
        actionCounts = makeEmptyActionCounts(),
    }

    -- Release-rules Gift Draft 1 before Normal 1
    runGiftDraft(runtime, 1, stagePlan[1].id, stagePlan[1].isBoss, heroBridge)

    local frozenRestCds = nil
    for i = 1, #stagePlan do
        local st = stagePlan[i]
        if st.kind == "fight" then
            stats.totalStages = stats.totalStages + 1
            local fr = self:runFightStage(runtime, st, heroBridge, hordeBridge, frozenRestCds)
            frozenRestCds = nil
            stats.stages[#stats.stages + 1] = fr
            stats.durationS = stats.durationS + fr.duration
            stats.heroDeaths = stats.heroDeaths + fr.deaths
            stats.wipes = stats.wipes + fr.wipes
            stats.goldEarned = stats.goldEarned + fr.goldEarned
            stats.oracleCards = stats.oracleCards + fr.oracleCards
            stats.yaykinSettled = stats.yaykinSettled + fr.yaykinSettled
            if fr.cleared then
                stats.stagesCleared = stats.stagesCleared + 1
                if fr.isBoss then
                    stats.bossKills = stats.bossKills + 1
                else
                    stats.normalStagesCleared = stats.normalStagesCleared + 1
                end
            end
            if fr.outcome == "wipe_defeat" then
                stats.defeated = true
                break
            end
        elseif st.kind == "rest" then
            local sum, actCounts = self:runRestPhaseNonInteractive(runtime, st, heroBridge)
            accumSummary(stats, sum)
            for a = 0, Bridge.ACT_DIM - 1 do
                stats.actionCounts[a] = (stats.actionCounts[a] or 0) + (actCounts[a] or 0)
            end
            if st.isBossRest then
                frozenRestCds = nil
            else
                frozenRestCds = captureFrozenCooldowns(runtime)
            end
        end
    end

    local _, combined, defects, reserves = Bridge.computeTerminalBonus(runtime)
    stats.combinedItems = combined
    stats.unresolvedDefects = defects
    stats.lowHeartReserves = reserves
    stats.campaignReturn = Bridge.computeCampaignReturn(stats)
    local aStats = runtime.adapter and runtime.adapter.getStats and runtime.adapter.getStats() or {}
    stats.runtimeErrors = aStats.runtimeErrors or 0
    return stats
end

Bridge.runGiftDraft = runGiftDraft
Bridge.captureFrozenCooldowns = captureFrozenCooldowns
Bridge.respawnHeroOnSpot = respawnHeroOnSpot
Bridge.accumSummary = accumSummary
Bridge.makeEmptyActionCounts = makeEmptyActionCounts
Bridge.makeEmptySummary = makeEmptySummary

return Bridge
