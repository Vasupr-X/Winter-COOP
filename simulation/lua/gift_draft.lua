-- Release-Rules 3x3 Gift Draft Engine (Winter Coop Simulation Lab Stage 4)
-- Strictly reuses real winter/common_gifts.lua and winter/gifts.lua (zero parallel gift tables).
-- Enforces KB §1.2, §1.4, §14.1: max 2 personal gifts per hero, max 3 total gifts,
-- 3 distinct eligible options per draft stage using deterministic winter/rng.lua.

-- Lazy-loaded after wc_runtime installs Source 2 globals so require("gift_draft") is order-independent.
local CommonGifts, Gifts, RNG
local function ensureDeps()
    if not CommonGifts then CommonGifts = require("winter.common_gifts") end
    if not Gifts then Gifts = require("winter.gifts") end
    if not RNG then RNG = require("winter.rng") end
end

local GiftDraft = {}

-- Configurable draft probabilities & role/gift metadata.
-- [П] Exact personal-vs-common weights and transforming flags for non-Lich heroes remain
-- configurable pending final owner KB ruling (lich#4 "Единая мана" is KB-confirmed).
GiftDraft.CFG = {
    personalOfferWeight = 0.60,
    prioritizeTransforming = true,
    maxPersonal = 2,
    maxTotal = 3,
    optionsPerOffer = 3,

    -- Personal gift slots that swap/transform base hero abilities in real Winter Coop scripts.
    -- KB-confirmed: lich#4. Other 17 active beta heroes derived from real swap()/R.swap()/kit transformations.
    TRANSFORMING_OR_SWAP_SLOTS = {
        juggernaut = { [1] = true, [2] = true, [4] = true },   -- wc_dash, wc_dance stances, Omnislash charges
        puck = { [1] = true, [3] = true, [4] = true },         -- wc_orb/wc_jaunt, wc_phase, wc_anchor
        bounty_hunter = { [1] = true, [2] = true, [4] = true }, -- wc_toss, Jinada poison wheel, wc_track
        sven = { [1] = true },                                 -- wc_sven_storm_bolt (4 bounces)
        drow_ranger = { [2] = true, [3] = true },              -- Gust П-wall, wc_drow_slide_multishot
        wisp = { [1] = true, [2] = true, [4] = true },         -- wc_link multi-tether, wc_rotate big spirit, wc_move portals
        pudge = { [1] = true, [2] = true, [4] = true },        -- wc_reverse_hook alt-cast, Rot gas push, Pudge Junior companion
        lich = { [1] = true, [3] = true, [4] = true },         -- wc_snow, wc_orbit, KB-confirmed "Единая мана"
        lycan = { [4] = true },                                -- wc_lycan_pounce (swaps Feral Impulse)
        techies = { [1] = true, [2] = true, [3] = true },      -- wc_techies_sticky_bomb, wc_techies_reactive_tazer, wc_techies_suicide
        brewmaster = { [1] = true, [4] = true },               -- wc_clap, Primal Split Spirit Shells (75/50/25/5%)
        chen = { [1] = true, [2] = true, [3] = true },         -- wc_pen, wc_tame, wc_favor
        earth_spirit = { [1] = true, [3] = true, [4] = true }, -- ranged statue kick, wc_gripstone, wc_rolling
        templar_assassin = {},                                 -- native kit with passive/hook enhancements
        faceless_void = { [3] = true },                        -- wc_zone (slot 2 cancelled in R7)
        primal_beast = { [1] = true, [2] = true, [3] = true, [4] = true }, -- wc_momentum, wc_primal_beast_trample, wc_primal_beast_rock_throw, wc_primal_beast_pulverize
        batrider = { [2] = true, [3] = true },                 -- wc_airraid, wc_fire
        silencer = { [2] = true },                             -- wc_vow (swaps Glaives of Wisdom)
    },

    COMMON_COMBAT = {
        flawless = true,
        panic_attack = true,
        guardian_golem = true,
        second_wind = true,
        rune_stash = true,
    },

    COMMON_ECON = {
        merchants_favor = true,
        roomy_backpack = true,
        heritage = true,
        rune_stash = true,
    },

    MELEE_HEROES = {
        juggernaut = true,
        bounty_hunter = true,
        sven = true,
        pudge = true,
        lycan = true,
        brewmaster = true,
        earth_spirit = true,
        faceless_void = true,
        primal_beast = true,
    },

    RANGED_HEROES = {
        puck = true,
        drow_ranger = true,
        wisp = true,
        lich = true,
        techies = true,
        chen = true,
        templar_assassin = true,
        batrider = true,
        silencer = true,
    },

    SUPPORT_HEROES = {
        wisp = true,
        sven = true,
        lich = true,
        chen = true,
    },

    BOSS_IDS = {
        ogre_duo = true,
        boss_ogre_duo = true,
        enigma = true,
        boss_enigma = true,
        razor = true,
        boss_razor = true,
    },
}

local function clamp(v, lo, hi)
    if type(v) ~= "number" or v ~= v then return lo end
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function countOwnedPersonal(m)
    if not m or type(m.on) ~= "table" then return 0 end
    local c = 0
    for i = 1, 4 do
        if m.on[i] == 1 then c = c + 1 end
    end
    return c
end

local function ownedPersonalList(m)
    local out = {}
    if not m or type(m.on) ~= "table" then return out end
    for i = 1, 4 do
        if m.on[i] == 1 then out[#out + 1] = i end
    end
    return out
end

local function isTransformingSlot(kind, slot)
    local map = GiftDraft.CFG.TRANSFORMING_OR_SWAP_SLOTS[kind]
    return map ~= nil and map[slot] == true
end

local function computeTeamAvgHp(runtime)
    if not runtime or type(runtime.team) ~= "table" then return 1.0 end
    local hpSum, maxSum = 0, 0
    for pid = 0, 3 do
        local h = runtime.team[pid]
        if h and (not h.IsNull or not h:IsNull()) then
            local maxHp = (h.GetMaxHealth and h:GetMaxHealth()) or 0
            local hp = (h.IsAlive and h:IsAlive() and h.GetHealth and h:GetHealth()) or 0
            if maxHp > 0 then
                maxSum = maxSum + maxHp
                hpSum = hpSum + math.max(0, math.min(maxHp, hp))
            end
        end
    end
    if maxSum <= 0 then return 1.0 end
    return clamp(hpSum / maxSum, 0.0, 1.0)
end

local function hasBossNext(runtime, stageIndex)
    if runtime then
        if runtime.nextIsBoss ~= nil then
            return runtime.nextIsBoss == true and 1.0 or 0.0
        end
        if runtime.nextEncounterId and GiftDraft.CFG.BOSS_IDS[runtime.nextEncounterId] then
            return 1.0
        end
    end
    -- Mini-campaign drafts occur before trolls (1), after ogre_duo before bears (2), after enigma before mechanical (3).
    return 0.0
end

-- Exact 12-float candidate feature vector matching STAGE4_CONTRACT.md §5.5:
-- [is_personal, is_transforming, slot_norm, common_is_combat, common_is_econ,
--  hero_is_melee, hero_is_ranged, hero_is_support, draft_stage/3,
--  owned_personal/2, team_avg_hp, has_boss_next]
function GiftDraft.buildCandidateFeature(runtime, pid, opt, stageIndex)
    ensureDeps()
    local m = runtime and runtime.heroGifts and runtime.heroGifts[pid] or nil
    local kind = (m and m.kind) or ""
    if kind == "" and runtime and runtime.team and runtime.team[pid] then
        local name = runtime.team[pid].GetUnitName and runtime.team[pid]:GetUnitName() or ""
        kind = name:gsub("^npc_dota_hero_", "")
    end

    local isPersonal = (opt and opt.kind == "personal") and 1.0 or 0.0
    local isTransform = (opt and opt.transforming == true) and 1.0 or 0.0
    local slotNorm = (isPersonal > 0.5 and opt and opt.slot) and clamp(tonumber(opt.slot) / 4.0, 0.0, 1.0) or 0.0
    local commonCombat = (opt and opt.kind == "common" and GiftDraft.CFG.COMMON_COMBAT[opt.id] == true) and 1.0 or 0.0
    local commonEcon = (opt and opt.kind == "common" and GiftDraft.CFG.COMMON_ECON[opt.id] == true) and 1.0 or 0.0
    local isMelee = (GiftDraft.CFG.MELEE_HEROES[kind] == true) and 1.0 or 0.0
    local isRanged = (GiftDraft.CFG.RANGED_HEROES[kind] == true) and 1.0 or 0.0
    local isSupport = (GiftDraft.CFG.SUPPORT_HEROES[kind] == true) and 1.0 or 0.0
    local stageNorm = clamp((tonumber(stageIndex) or 1) / 3.0, 0.0, 1.0)
    local ownedPersNorm = clamp(countOwnedPersonal(m) / 2.0, 0.0, 1.0)
    local teamAvgHp = computeTeamAvgHp(runtime)
    local bossNext = hasBossNext(runtime, stageIndex)

    return {
        isPersonal,
        isTransform,
        slotNorm,
        commonCombat,
        commonEcon,
        isMelee,
        isRanged,
        isSupport,
        stageNorm,
        ownedPersNorm,
        teamAvgHp,
        bossNext,
    }
end

local function removeAt(list, idx)
    local val = list[idx]
    table.remove(list, idx)
    return val
end

local function pickRandom(list, rng)
    if #list == 0 then return nil end
    local idx = rng:range(1, #list)
    return removeAt(list, idx)
end

-- Generate 3 distinct eligible options for hero `pid` at draft `stageIndex` using deterministic winter.rng.
function GiftDraft.generateOffer(runtime, pid, stageIndex)
    ensureDeps()
    assert(runtime and runtime.heroGifts, "GiftDraft.generateOffer requires runtime.heroGifts")
    local m = runtime.heroGifts[pid]
    if not m then return {} end
    local kind = m.kind
    local personalCount = countOwnedPersonal(m)
    local rng = RNG.stream("gift_draft")

    local meta = Gifts.SLOT_META[kind] or {}
    local limit = math.max(0, math.min(4, tonumber(m.limit) or #meta or 4))
    local canPersonal = CommonGifts.canAcquirePersonal(pid, personalCount, "game")

    local transformPool = {}
    local otherPersonalPool = {}
    if canPersonal then
        for slot = 1, limit do
            local info = meta[slot]
            local isCancelled = info and info.cancelled == 1
            if not isCancelled and (not m.on or m.on[slot] ~= 1) then
                local isTrans = isTransformingSlot(kind, slot)
                local entry = {
                    kind = "personal",
                    id = slot,
                    slot = slot,
                    title = (info and info.title) or ("Подарок " .. tostring(slot)),
                    summary = (info and info.summary) or "",
                    transforming = isTrans,
                }
                if isTrans then
                    transformPool[#transformPool + 1] = entry
                else
                    otherPersonalPool[#otherPersonalPool + 1] = entry
                end
            end
        end
    end

    local commonPool = {}
    for _, g in ipairs(CommonGifts.CATALOG) do
        local okCommon = CommonGifts.canAcquire(pid, g.id, personalCount, "game")
        if okCommon then
            commonPool[#commonPool + 1] = {
                kind = "common",
                id = g.id,
                slot = nil,
                title = g.title,
                summary = g.summary,
                transforming = false,
            }
        end
    end

    local remainingPersonal = {}
    local chosen = {}
    local targetCount = GiftDraft.CFG.optionsPerOffer or 3

    -- Priority rule: while personalCount < 2 and unowned transforming/swap gifts remain,
    -- guarantee at least 1 offered slot is an unowned transforming/slot-swapping personal gift.
    if GiftDraft.CFG.prioritizeTransforming and canPersonal and #transformPool > 0 then
        local first = pickRandom(transformPool, rng)
        if first then
            chosen[#chosen + 1] = first
        end
    end

    for i = 1, #transformPool do remainingPersonal[#remainingPersonal + 1] = transformPool[i] end
    for i = 1, #otherPersonalPool do remainingPersonal[#remainingPersonal + 1] = otherPersonalPool[i] end

    while #chosen < targetCount do
        local wantPersonal = (rng:float() < (GiftDraft.CFG.personalOfferWeight or 0.60))
        local pick = nil
        if wantPersonal and #remainingPersonal > 0 then
            pick = pickRandom(remainingPersonal, rng)
        elseif #commonPool > 0 then
            pick = pickRandom(commonPool, rng)
        elseif #remainingPersonal > 0 then
            pick = pickRandom(remainingPersonal, rng)
        else
            break
        end
        if pick then
            chosen[#chosen + 1] = pick
        else
            break
        end
    end

    -- Fisher-Yates shuffle deterministically so prioritized transforming gifts are not stuck at index 1.
    for i = #chosen, 2, -1 do
        local j = rng:range(1, i)
        chosen[i], chosen[j] = chosen[j], chosen[i]
    end

    for i = 1, #chosen do
        chosen[i].feat = GiftDraft.buildCandidateFeature(runtime, pid, chosen[i], stageIndex)
    end

    return chosen
end

-- Apply chosen option (1-based choiceIdx in 1..#offer) via REAL Gifts.sync or CommonGifts.grant.
-- Returns structured `gift_draft` trace event matching STAGE4_CONTRACT.md §2.
function GiftDraft.applyChoice(runtime, pid, offer, choiceIdx, stageIndex)
    ensureDeps()
    assert(runtime and runtime.heroGifts, "GiftDraft.applyChoice requires runtime.heroGifts")
    assert(type(offer) == "table" and #offer > 0, "GiftDraft.applyChoice requires non-empty offer")
    local m = runtime.heroGifts[pid]
    assert(m ~= nil, "GiftDraft.applyChoice missing heroGifts for pid " .. tostring(pid))

    local idx = math.floor(tonumber(choiceIdx) or 0)
    assert(idx >= 1 and idx <= #offer, "GiftDraft.applyChoice choiceIdx out of bounds: " .. tostring(choiceIdx))
    local pick = offer[idx]
    local personalCount = countOwnedPersonal(m)

    if pick.kind == "personal" then
        local okP, errP = CommonGifts.canAcquirePersonal(pid, personalCount, "game")
        assert(okP, "Cannot acquire personal gift for pid=" .. tostring(pid) .. ": " .. tostring(errP))
        assert(m.on[pick.slot] ~= 1, "Duplicate personal gift slot=" .. tostring(pick.slot) .. " for pid=" .. tostring(pid))
        m.on[pick.slot] = 1
        if Gifts.mods then Gifts.mods[pid] = m end
        Gifts.sync(pid, m)
    elseif pick.kind == "common" then
        local okC, errC = CommonGifts.grant(pid, pick.id, personalCount, "game")
        assert(okC, "Cannot grant common gift '" .. tostring(pick.id) .. "' for pid=" .. tostring(pid) .. ": " .. tostring(errC))
    else
        error("Unknown gift option kind: " .. tostring(pick.kind))
    end

    local offeredSummary = {}
    for i = 1, #offer do
        local o = offer[i]
        offeredSummary[#offeredSummary + 1] = {
            kind = o.kind,
            id = o.id,
            title = o.title,
            transforming = o.transforming == true,
        }
    end

    local tNow = 0
    if runtime.adapter and runtime.adapter.getTime then
        tNow = runtime.adapter.getTime()
    elseif GameRules and GameRules.GetGameTime then
        tNow = GameRules:GetGameTime()
    end

    return {
        t = tNow,
        type = "gift_draft",
        hero_id = "h_" .. tostring(pid),
        hero = m.kind,
        stage = tonumber(stageIndex) or 1,
        offered = offeredSummary,
        chosen_idx = idx,
        chosen_kind = pick.kind,
        chosen_id = pick.id,
        chosen_title = pick.title,
        owned_personal = ownedPersonalList(m),
        owned_common = CommonGifts.listActive(pid),
    }
end

local function defaultChooser(pid, hero, offer, stageIndex)
    -- Prefer transforming personal gift -> any personal gift -> combat common gift -> index 1.
    for i = 1, #offer do
        if offer[i].kind == "personal" and offer[i].transforming then return i end
    end
    for i = 1, #offer do
        if offer[i].kind == "personal" then return i end
    end
    for i = 1, #offer do
        if offer[i].kind == "common" and GiftDraft.CFG.COMMON_COMBAT[offer[i].id] then return i end
    end
    return 1
end

-- Execute a full draft stage for all 4 heroes deterministically (pid = 0..3).
function GiftDraft.runDraftStage(runtime, stageIndex, chooserFn)
    ensureDeps()
    local events = {}
    for pid = 0, 3 do
        local h = runtime and runtime.team and runtime.team[pid]
        local m = runtime and runtime.heroGifts and runtime.heroGifts[pid]
        if h and m and (not h.IsNull or not h:IsNull()) then
            local offer = GiftDraft.generateOffer(runtime, pid, stageIndex)
            if #offer > 0 then
                local idx = chooserFn and chooserFn(pid, h, offer, stageIndex) or defaultChooser(pid, h, offer, stageIndex)
                events[#events + 1] = GiftDraft.applyChoice(runtime, pid, offer, idx, stageIndex)
            end
        end
    end
    return events
end

-- Reset helper (mirrors CommonGifts.reset for clean draft reruns).
function GiftDraft.reset()
    ensureDeps()
    CommonGifts.reset()
end

return GiftDraft
