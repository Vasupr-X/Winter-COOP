-- Release-Rules Rest Economy, Shop, Snowflakes & Rest NPCs Driver (Stage 5A)
-- Strictly reuses real winter/economy.lua, winter/snowflakes.lua, winter/npcs.lua,
-- winter/common_gifts.lua, and winter/run.lua without modifying main-game code.

local RestEconomy = {}

-- Item role synergy preferences for autonomous bot purchasing (matches Economy.COMPONENTS + recipes)
local ROLE_ITEM_PREFS = {
    carry = {
        item_demon_edge = 3.0, item_relic = 3.2, item_sacred_relic = 3.2,
        item_hyperstone = 2.8, item_eagle = 2.8, item_mithril_hammer = 2.6,
        item_javelin = 2.5, item_claymore = 2.3, item_broadsword = 2.1,
        item_blades_of_attack = 2.0, item_gloves = 2.0, item_blade_of_alacrity = 2.2,
        item_lifesteal = 2.2, item_boots = 1.9, item_ogre_axe = 1.6,
        item_vitality_booster = 1.4, item_chainmail = 1.3,
    },
    frontline = {
        item_reaver = 3.0, item_platemail = 2.8, item_hyperstone = 2.5,
        item_demon_edge = 2.6, item_relic = 2.8, item_sacred_relic = 2.8,
        item_mithril_hammer = 2.4, item_ogre_axe = 2.3, item_vitality_booster = 2.2,
        item_helm_of_iron_will = 2.2, item_ring_of_health = 2.0, item_chainmail = 2.1,
        item_broadsword = 2.0, item_lifesteal = 2.0, item_boots = 1.9,
        item_cloak = 1.8, item_blades_of_attack = 1.8,
    },
    support = {
        item_mystic_staff = 2.8, item_ultimate_orb = 2.6, item_point_booster = 2.6,
        item_staff_of_wizardry = 2.3, item_vitality_booster = 2.2, item_platemail = 2.2,
        item_cloak = 2.1, item_ring_of_health = 2.0, item_void_stone = 2.0,
        item_energy_booster = 1.9, item_boots = 1.9, item_chainmail = 1.8,
        item_ogre_axe = 1.8, item_helm_of_iron_will = 1.9,
    },
}

local HERO_BUILD_ROLE = {
    drow_ranger = "carry",
    juggernaut = "carry",
    bounty_hunter = "carry",
    lycan = "carry",
    templar_assassin = "carry",
    faceless_void = "carry",
    silencer = "carry",
    sven = "frontline",
    pudge = "frontline",
    brewmaster = "frontline",
    earth_spirit = "frontline",
    primal_beast = "frontline",
    wisp = "support",
    puck = "support",
    lich = "support",
    techies = "support",
    chen = "support",
    batrider = "support",
}

-- Component pairs strictly matching winter/economy.lua Economy.COMPONENTS & s2_adapter.lua ITEM_RECIPES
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

local function sortItemUids(uids)
    table.sort(uids, function(a, b)
        local na = tonumber(tostring(a):match("^it_(%d+)$"))
        local nb = tonumber(tostring(b):match("^it_(%d+)$"))
        if na and nb then return na < nb end
        return tostring(a) < tostring(b)
    end)
end

local function isValid(u)
    return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function heroKind(h)
    if not isValid(h) then return "sven" end
    local n = (h.GetUnitName and h:GetUnitName()) or ""
    return n:gsub("^npc_dota_hero_", "")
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
    -- Exact schema expected by winter/economy.lua:384-402 & winter/snowflakes.lua:368-418!
    return {
        hero = kind,
        personalGifts = personalGifts,
        commonGifts = commonGifts,
        ownsShard = (h.HasShard and h:HasShard()) == true,
        ownsScepter = (h.HasScepter and h:HasScepter()) == true,
        heroEntity = h,
    }
end

local function collectInventorySet(h, maxActiveSlot)
    local maxSlot = maxActiveSlot or 5
    local set = {}
    local freeActive = 0
    for s = 0, 14 do
        local it = h:GetItemInSlot(s)
        if it and not it:IsNull() then
            local nm = it:GetAbilityName()
            set[nm] = (set[nm] or 0) + 1
        elseif s <= maxSlot then
            freeActive = freeActive + 1
        end
    end
    return set, freeActive
end

local function promoteBackpackItems(h, maxActiveSlot)
    local maxSlot = maxActiveSlot or 5
    for s = maxSlot + 1, 14 do
        local it = h:GetItemInSlot(s)
        if it and not it:IsNull() then
            for a = 0, maxSlot do
                if not h:GetItemInSlot(a) then
                    if h.SwapItems then h:SwapItems(s, a) end
                    break
                end
            end
        end
    end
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
                -- Matches winter/economy.lua:690,696 (strictly sock.defect ~= nil)
                if type(sock) == "table" and sock.defect ~= nil then
                    return uid, sIdx
                end
            end
        end
    end
    return nil, nil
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
        -- Matches winter/economy.lua:705,735 (requires non-empty sockets, picks lowest passiveAmpPct)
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

local function scoreComponentOffer(offer, role, invSet)
    if not offer or offer.purchased then return -1e9 end
    local itemId = offer.itemId or offer.itemName
    local price = tonumber(offer.price) or 99999
    if not itemId or price <= 0 then return -1e9 end
    local prefs = ROLE_ITEM_PREFS[role] or ROLE_ITEM_PREFS.frontline
    local base = prefs[itemId] or 1.2
    -- Strong synergy bonus if this component combines with an item already in inventory!
    local partners = RECIPE_PARTNERS[itemId]
    if partners then
        for i = 1, #partners do
            if (invSet[partners[i]] or 0) > 0 then
                base = base + 2.5
                break
            end
        end
    end
    -- Discount bonus
    if offer.baseCost and price < offer.baseCost then
        base = base + 0.45
    end
    -- Slight penalty if carrying an attached defect or standalone negative
    if type(offer.socket) == "table" then
        if offer.socket.kind == "negative" then
            base = base - 0.65
        elseif offer.socket.defect ~= nil then
            base = base - 0.20
        elseif offer.socket.flakeId ~= nil then
            base = base + 0.55
        end
    end
    return base
end

function RestEconomy.reset(runtime)
    local M = runtime and runtime.modules
    if not M then return end
    if M.Economy and M.Economy.reset then pcall(M.Economy.reset) end
    if M.Snowflakes and M.Snowflakes.reset then pcall(M.Snowflakes.reset) end
    if M.NPCs and M.NPCs.reset then pcall(M.NPCs.reset) end
end

function RestEconomy.onHeroDeath(runtime, pid, hero)
    local M = runtime and runtime.modules
    if M and M.NPCs and M.NPCs.yaykinOnHeroDeath and isValid(hero) then
        pcall(M.NPCs.yaykinOnHeroDeath, pid, hero)
    end
end

function RestEconomy.onFightComplete(runtime, opts)
    opts = opts or {}
    local M = runtime and runtime.modules
    if not M then return {} end
    local NPCs = M.NPCs
    local rng = M.RNG.stream("npcs")
    local stars = tonumber(opts.stars) or 3
    local isBoss = opts.isBoss == true
    local emitEvent = opts.emitEvent
    local results = { oracleCards = 0, yaykinSettled = 0 }

    if NPCs then
        if NPCs.timberOnFightComplete then pcall(NPCs.timberOnFightComplete) end
        if NPCs.oracleOnFightComplete then pcall(NPCs.oracleOnFightComplete) end
        for pid = 0, 3 do
            local h = runtime.team and runtime.team[pid]
            if isValid(h) then
                -- Settle Oracle star prediction from previous rest (returns card, hit)
                if NPCs.oracleResolve then
                    local okO, card, hit = pcall(NPCs.oracleResolve, pid, stars, rng)
                    if okO and hit == true and type(card) == "table" then
                        results.oracleCards = results.oracleCards + 1
                        if NPCs.applyOracleCard then
                            pcall(NPCs.applyOracleCard, pid, h, card, runtime.runState, M.Run)
                        end
                        if emitEvent then
                            emitEvent("npc", "h_" .. tostring(pid), "Oracle card: " .. tostring(card.id or card.label or "card"))
                        end
                    end
                end
                -- Settle Yaykin Egg (yaykinSettle returns signed gold number; caller applies ModifyGold/SpendGold!)
                if isBoss and NPCs.yaykinSettle then
                    local okY, delta = pcall(NPCs.yaykinSettle, pid, true, h)
                    if okY and type(delta) == "number" and delta ~= 0 then
                        results.yaykinSettled = results.yaykinSettled + 1
                        if delta > 0 then
                            h:ModifyGold(delta, true, DOTA_ModifyGold_Unspecified or 0)
                        else
                            h:SpendGold(math.min(h:GetGold(), -delta), DOTA_ModifyGold_Unspecified or 0)
                        end
                        if emitEvent then
                            emitEvent("npc", "h_" .. tostring(pid), "Yaykin egg settled: " .. tostring(delta) .. "g")
                        end
                    end
                elseif (not isBoss) and NPCs.yaykinOnFightComplete then
                    local okF, reward, hatched = pcall(NPCs.yaykinOnFightComplete, pid, h)
                    if okF and hatched == true then
                        results.yaykinSettled = results.yaykinSettled + 1
                        if emitEvent then
                            emitEvent("npc", "h_" .. tostring(pid), "Yaykin egg hatched: +" .. tostring(reward or 0) .. "g")
                        end
                    end
                end
            end
        end
    end
    return results
end

-- Execute a complete release-rules rest phase for all 4 heroes (Shop + Hearts + Snowflakes + Rest NPCs).
function RestEconomy.runRestPhase(runtime, opts)
    opts = opts or {}
    local M = runtime and runtime.modules
    if not M or not M.Economy then return {} end

    local Economy = M.Economy
    local Snowflakes = M.Snowflakes
    local NPCs = M.NPCs
    local RunMod = M.Run
    local rs = runtime.runState
    local act = math.max(1, math.min(3, tonumber(opts.act) or 1))
    local normalIndex = math.max(1, tonumber(opts.normalIndex) or 1)
    local emitEvent = opts.emitEvent
    local shopRng = M.RNG.stream("economy")
    local npcRng = M.RNG.stream("npcs")

    local summary = {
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
    }

    local stageNpcs = (NPCs and NPCs.getRestNpcsForStage) and NPCs.getRestNpcsForStage(normalIndex, act) or {}
    local hasNpc = {}
    for _, nm in ipairs(stageNpcs) do hasNpc[nm] = true end
    if NPCs and hasNpc.master and NPCs.resetMasterVisit then
        pcall(NPCs.resetMasterVisit)
    end

    local eggTakenThisRest = false
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if isValid(h) then
            local kind = heroKind(h)
            local role = HERO_BUILD_ROLE[kind] or "frontline"
            local heroCtx = buildHeroCtx(runtime, pid, h)
            local goldBefore = h:GetGold()

            -- Reconcile existing inventory with Snowflakes first
            if Snowflakes and Snowflakes.reconcileInventory then
                pcall(Snowflakes.reconcileInventory, pid, h, { allowCombine = true })
            end

            -- Claim Master escrow if returning to Master
            if NPCs and hasNpc.master and NPCs.claimMasterEscrow then
                pcall(NPCs.claimMasterEscrow, pid, h, npcRng)
            end

            -- 1. Generate per-player shop using real Economy.generateShop
            local ownedRecipes = {}
            local shop = Economy.generateShop(pid, act, heroCtx, ownedRecipes, shopRng, h, NPCs and NPCs.state or nil)

            -- 2. Buy a Heart if below 3 hearts and affordable (800g)
            if RunMod and rs and Economy.purchaseHeart then
                local hearts = RunMod.hearts(rs, pid)
                if hearts < 3 and h:GetGold() >= (Economy.CFG.heartCost or 800) then
                    local okH, infoH = pcall(Economy.purchaseHeart, pid, h, rs, RunMod)
                    if okH and infoH then
                        summary.heartsBought = summary.heartsBought + 1
                        if emitEvent then
                            emitEvent("shop", "h_" .. tostring(pid), "bought Heart (" .. tostring(RunMod.hearts(rs, pid)) .. " hearts)")
                        end
                    end
                end
            end

            -- 3. Inspect Special Offers (Scepter > Shard > Defect Remover > Passive Amp > Snowflake)
            if shop and type(shop.specials) == "table" then
                for sIdx, offer in ipairs(shop.specials) do
                    if offer and not offer.purchased and h:GetGold() >= (tonumber(offer.price) or 999999) then
                        local bought = false
                        local label = nil
                        if offer.kind == "scepter" and not h:HasScepter() then
                            local res = Economy.purchaseShopSlot(pid, "specials", sIdx, h, Snowflakes)
                            if res and res.ok then
                                bought = true
                                summary.sceptersBought = summary.sceptersBought + 1
                                label = "Aghanim's Scepter (" .. tostring(offer.price) .. "g)"
                            end
                        elseif offer.kind == "shard" and not h:HasShard() then
                            local res = Economy.purchaseShopSlot(pid, "specials", sIdx, h, Snowflakes)
                            if res and res.ok then
                                bought = true
                                summary.shardsBought = summary.shardsBought + 1
                                label = "Aghanim's Shard (" .. tostring(offer.price) .. "g)"
                            end
                        elseif offer.kind == "defect_remover" and Snowflakes then
                            local defUid, defSock = findFirstDefect(Snowflakes, pid)
                            if defUid then
                                local res = Economy.purchaseShopSlot(pid, "specials", sIdx, h, Snowflakes, defUid, defSock)
                                if res and res.ok then
                                    bought = true
                                    summary.defectsRemoved = summary.defectsRemoved + 1
                                    label = "Defect Remover (" .. tostring(offer.price) .. "g)"
                                end
                            end
                        elseif offer.kind == "passive_amp" and Snowflakes then
                            local ampUid = findBestPassiveAmpTarget(Snowflakes, pid)
                            if ampUid then
                                local res = Economy.purchaseShopSlot(pid, "specials", sIdx, h, Snowflakes, ampUid)
                                if res and res.ok then
                                    bought = true
                                    summary.snowflakesBought = summary.snowflakesBought + 1
                                    label = "Passive Amp " .. tostring(offer.rarity or "") .. " (" .. tostring(offer.price) .. "g)"
                                end
                            end
                        elseif offer.kind == "snowflake" and Snowflakes and h:GetGold() >= (tonumber(offer.price) or 0) + 600 then
                            local res = Economy.purchaseShopSlot(pid, "specials", sIdx, h, Snowflakes)
                            if res and res.ok then
                                bought = true
                                summary.snowflakesBought = summary.snowflakesBought + 1
                                label = "Snowflake " .. tostring(offer.flakeId or "") .. " (" .. tostring(offer.price) .. "g)"
                            end
                        end
                        if bought and emitEvent and label then
                            emitEvent("shop", "h_" .. tostring(pid), "bought " .. label)
                        end
                    end
                end
            end

            -- 4. Purchase Component Offers (up to 3 items per rest, prioritizing recipe synergy & role stats)
            local extraSlots = 0
            if M.CommonGifts and type(M.CommonGifts.getExtraBackpackSlots) == "function" then
                local okEx, ex = pcall(M.CommonGifts.getExtraBackpackSlots, pid)
                if okEx and type(ex) == "number" then extraSlots = math.max(0, math.min(3, math.floor(ex))) end
            end
            local maxActiveSlot = 5 + extraSlots

            local function buyBestColumns()
                local boughtHere = 0
                for _ = 1, 3 do
                    local curShop = Economy.shops[pid]
                    if not curShop or type(curShop.columns) ~= "table" then break end
                    promoteBackpackItems(h, maxActiveSlot)
                    local invSet, freeActive = collectInventorySet(h, maxActiveSlot)
                    if freeActive <= 0 then break end
                    local bestIdx, bestScore = nil, -1e9
                    for cIdx, offer in ipairs(curShop.columns) do
                        if offer and not offer.purchased and h:GetGold() >= (tonumber(offer.price) or 999999) then
                            local sc = scoreComponentOffer(offer, role, invSet)
                            if sc > bestScore then
                                bestScore = sc
                                bestIdx = cIdx
                            end
                        end
                    end
                    if not bestIdx then break end
                    local offer = curShop.columns[bestIdx]
                    local res = Economy.purchaseShopSlot(pid, "columns", bestIdx, h, Snowflakes)
                    if res and res.ok then
                        boughtHere = boughtHere + 1
                        summary.itemsBought = summary.itemsBought + 1
                        promoteBackpackItems(h, maxActiveSlot)
                        if emitEvent then
                            emitEvent("shop", "h_" .. tostring(pid), "bought " .. tostring(offer.itemId or offer.itemName) .. " (" .. tostring(offer.price) .. "g)")
                        end
                    else
                        break
                    end
                end
                return boughtHere
            end

            buyBestColumns()
            -- Optional 1 reroll (respects freeRerollsLeft & real shop.rerolls; captures all 3 return values!)
            local _, freeAfter = collectInventorySet(h, maxActiveSlot)
            local curShop = Economy.shops[pid]
            if freeAfter >= 1 and curShop and Economy.rerollShop then
                local freeLeft = tonumber(curShop.freeRerollsLeft) or 0
                local rCost = Economy.computeRerollCost(act, curShop.rerolls or 0, freeLeft)
                if freeLeft > 0 or (h:GetGold() >= 1400 and h:GetGold() >= rCost + 900) then
                    local okR, newShop, rErr, paidCost = pcall(Economy.rerollShop, pid, h:GetGold(), heroCtx, ownedRecipes, shopRng, h)
                    if okR and type(newShop) == "table" and not rErr then
                        local pay = tonumber(paidCost) or 0
                        if pay > 0 then h:SpendGold(pay, DOTA_ModifyGold_PurchaseItem or 1) end
                        summary.rerollsUsed = summary.rerollsUsed + 1
                        buyBestColumns()
                    end
                end
            end

            -- 5. Rest NPC Interactions (Oracle, Mephistopheles, Yaykin)
            if NPCs then
                -- Oracle: predict next fight stars (available every rest)
                if hasNpc.oracle and NPCs.oraclePredict then
                    local pred = (h:GetHealthPercent() >= 70) and 3 or 2
                    local okP = pcall(NPCs.oraclePredict, pid, pred)
                    if okP then summary.npcActions = summary.npcActions + 1 end
                end
                -- Mephistopheles: rollMephistoVisit returns { offers = { d1, d2 }, accepted = false }
                if hasNpc.mephistopheles and NPCs.rollMephistoVisit and NPCs.acceptMephistoDeal then
                    local hearts = (RunMod and rs) and RunMod.hearts(rs, pid) or 3
                    if hearts >= 2 then
                        local okM, visit = pcall(NPCs.rollMephistoVisit, pid, npcRng, h)
                        local offerList = (okM and type(visit) == "table" and type(visit.offers) == "table") and visit.offers or nil
                        if offerList and #offerList > 0 and offerList[1] and offerList[1].id then
                            local okA, resA = pcall(NPCs.acceptMephistoDeal, pid, offerList[1].id, h)
                            if okA and resA == true then
                                summary.npcActions = summary.npcActions + 1
                                summary.mephistoAccepted = summary.mephistoAccepted + 1
                                if emitEvent then
                                    emitEvent("npc", "h_" .. tostring(pid), "Mephisto deal: " .. tostring(offerList[1].id))
                                end
                            end
                        end
                    end
                end
                -- Yaykin: yaykinTakeEgg returns st (with st.hasEgg == true), NOT { ok = true }!
                if hasNpc.yaykin and (not eggTakenThisRest) and NPCs.yaykinTakeEgg then
                    local hearts = (RunMod and rs) and RunMod.hearts(rs, pid) or 3
                    local _, freeSlots = collectInventorySet(h, 5)
                    if hearts >= 3 and freeSlots >= 2 and h:GetHealthPercent() >= 80 then
                        local okY, eggSt = pcall(NPCs.yaykinTakeEgg, pid, act, act >= 2, h)
                        if okY and type(eggSt) == "table" and eggSt.hasEgg == true then
                            eggTakenThisRest = true
                            summary.npcActions = summary.npcActions + 1
                            summary.yaykinTaken = summary.yaykinTaken + 1
                            if emitEvent then
                                emitEvent("npc", "h_" .. tostring(pid), "took Yaykin Egg (Act " .. tostring(act) .. ")")
                            end
                        end
                    end
                end
            end

            -- 6. Reconcile & apply all Snowflake/Defect/PassiveAmp bonuses to hero
            if Snowflakes then
                if Snowflakes.reconcileInventory then
                    pcall(Snowflakes.reconcileInventory, pid, h, { allowCombine = true })
                end
                if Snowflakes.applyToHero then
                    pcall(Snowflakes.applyToHero, pid, h)
                end
            end
            h:CalculateStatBonus(true)

            local goldAfter = h:GetGold()
            if goldBefore > goldAfter then
                summary.goldSpent = summary.goldSpent + (goldBefore - goldAfter)
            end
        end
    end

    return summary
end

return RestEconomy
