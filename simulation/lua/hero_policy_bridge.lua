-- Allied Hero MARL Policy Bridge (Winter Coop Simulation Lab — Stage 4)
-- Implements the frozen contract in simulation/docs/STAGE4_CONTRACT.md §5:
--   - OBS_DIM = 44 (strict fairness — zero hidden safe room, zero future RNG)
--   - GLOBAL_DIM = 10 (centralized critic context, training only)
--   - ACT_DIM = 10 (executed exclusively via real ExecuteOrderFromTable orders)
--   - DRAFT_FEAT_DIM = 12 (3x3 gift draft candidate scoring)
-- Supports modes:
--   - "scripted": delegates all 4 heroes to scripted HeroBots / extended 7-hero logic
--   - "external": executes per-hero actions 0..9 provided by Python RL ("h_0".."h_3")
--   - "lua_policy": executes exported_hero_policy.lua directly with load-once caching
--   - "mixed": subset of heroes controlled by external/lua_policy, remainder scripted with team pings

local ArenaCfg = require("winter.arena_cfg")
local HordeAI = require("winter.ai.horde_ai")
local HeroBots = require("hero_bots")
local json = require("json")

local Bridge = {}
Bridge.__index = Bridge

Bridge.OBS_DIM = 44
Bridge.OBS_DIM_V3 = 55
Bridge.GLOBAL_DIM = 10
Bridge.ACT_DIM = 10
Bridge.DRAFT_FEAT_DIM = 12
Bridge.VISION_RADIUS = 1350.0

Bridge.HERO_ORDER = {
    "sven",
    "drow_ranger",
    "wisp",
    "pudge",
    "juggernaut",
    "puck",
    "bounty_hunter",
}

-- Full lossless 18-hero order for Gen-3 55-D observations:
--   heroes 1..7  -> obs[1..7]
--   heroes 8..18 -> obs[45..55] (with obs[1..7] cleared to 0.0)
Bridge.HERO_ORDER_18 = {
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

Bridge.HERO_ID_18 = {}
for idx = 1, #Bridge.HERO_ORDER_18 do
    Bridge.HERO_ID_18[Bridge.HERO_ORDER_18[idx]] = idx
end

Bridge.HERO_INDEX = {
    -- Original 7-D canonical hero/archetype basis (OBS_DIM stays 44 for exported_hero_policy.lua compatibility)
    sven = 1,
    drow_ranger = 2,
    wisp = 3,
    pudge = 4,
    juggernaut = 5,
    puck = 6,
    bounty_hunter = 7,
    -- 11 additional active beta heroes mapped to closest canonical role slot in 1..7
    lycan = 1,
    brewmaster = 1,
    templar_assassin = 2,
    silencer = 2,
    chen = 3,
    earth_spirit = 4,
    primal_beast = 4,
    faceless_void = 5,
    lich = 6,
    techies = 6,
    batrider = 6,
}

Bridge.HERO_ARCHETYPE = {
    sven = { melee = true, ranged = false, support = false, standoff = 150.0, kiteDist = 0.0 },
    drow_ranger = { melee = false, ranged = true, support = false, standoff = 590.0, kiteDist = 420.0 },
    wisp = { melee = false, ranged = true, support = true, standoff = 500.0, kiteDist = 380.0 },
    pudge = { melee = true, ranged = false, support = false, standoff = 155.0, kiteDist = 0.0 },
    juggernaut = { melee = true, ranged = false, support = false, standoff = 150.0, kiteDist = 0.0 },
    puck = { melee = false, ranged = true, support = false, standoff = 560.0, kiteDist = 420.0 },
    bounty_hunter = { melee = true, ranged = false, support = false, standoff = 150.0, kiteDist = 0.0 },
    lich = { melee = false, ranged = true, support = true, standoff = 540.0, kiteDist = 390.0 },
    lycan = { melee = true, ranged = false, support = false, standoff = 150.0, kiteDist = 0.0 },
    techies = { melee = false, ranged = true, support = false, standoff = 640.0, kiteDist = 450.0 },
    brewmaster = { melee = true, ranged = false, support = false, standoff = 150.0, kiteDist = 0.0 },
    chen = { melee = false, ranged = true, support = true, standoff = 560.0, kiteDist = 410.0 },
    earth_spirit = { melee = true, ranged = false, support = false, standoff = 155.0, kiteDist = 0.0 },
    templar_assassin = { melee = false, ranged = true, support = false, standoff = 260.0, kiteDist = 190.0 },
    faceless_void = { melee = true, ranged = false, support = false, standoff = 150.0, kiteDist = 0.0 },
    primal_beast = { melee = true, ranged = false, support = false, standoff = 155.0, kiteDist = 0.0 },
    batrider = { melee = false, ranged = true, support = false, standoff = 400.0, kiteDist = 290.0 },
    silencer = { melee = false, ranged = true, support = false, standoff = 580.0, kiteDist = 410.0 },
}

Bridge.ACTION_NAMES = {
    [0] = "ATTACK_NEAREST",
    [1] = "FOCUS_PRIORITY",
    [2] = "CAST_PRIMARY",
    [3] = "CAST_CONTROL_ULT",
    [4] = "CAST_UTILITY_DEFENSE",
    [5] = "KITE_SAFE_SPACE",
    [6] = "EVADE_HAZARD",
    [7] = "PEEL_LOW_ALLY",
    [8] = "REGROUP_TEAM",
    [9] = "FLANK_BACKLINE",
}

Bridge.ACTION_SHORT = {
    [0] = "ATK_NEAR",
    [1] = "FOCUS",
    [2] = "CAST_PRI",
    [3] = "CAST_ULT",
    [4] = "CAST_DEF",
    [5] = "KITE",
    [6] = "EVADE",
    [7] = "PEEL",
    [8] = "REGROUP",
    [9] = "FLANK",
}

-- 4 logical ability slots per hero (matches gift slots 1..4 for dynamic transformation detection)
local HERO_SLOT_SPECS = {
    sven = {
        { names = { "wc_sven_storm_bolt", "sven_storm_bolt" }, transformed = "wc_sven_storm_bolt", passive = false },
        { names = { "sven_great_cleave" }, transformed = nil, passive = true },
        { names = { "sven_warcry" }, transformed = nil, passive = false },
        { names = { "sven_gods_strength" }, transformed = nil, passive = false },
    },
    drow_ranger = {
        { names = { "drow_ranger_frost_arrows" }, transformed = nil, passive = false },
        { names = { "drow_ranger_wave_of_silence" }, transformed = nil, passive = false },
        { names = { "wc_drow_slide_multishot", "drow_ranger_multishot" }, transformed = "wc_drow_slide_multishot", passive = false },
        { names = { "drow_ranger_marksmanship" }, transformed = nil, passive = true },
    },
    wisp = {
        { names = { "wc_link", "wisp_tether" }, transformed = "wc_link", passive = false },
        { names = { "wc_rotate", "wisp_spirits" }, transformed = "wc_rotate", passive = false },
        { names = { "wisp_overcharge" }, transformed = nil, passive = false },
        { names = { "wc_move", "wisp_relocate" }, transformed = "wc_move", passive = false },
    },
    pudge = {
        { names = { "wc_reverse_hook", "pudge_meat_hook" }, transformed = "wc_reverse_hook", passive = false },
        { names = { "pudge_rot" }, transformed = nil, passive = false },
        { names = { "pudge_dismember" }, transformed = nil, passive = false },
        { names = { "pudge_flesh_heap" }, transformed = nil, passive = false },
    },
    juggernaut = {
        { names = { "wc_dash", "juggernaut_blade_fury" }, transformed = "wc_dash", passive = false },
        { names = { "wc_dance", "juggernaut_blade_dance" }, transformed = "wc_dance", passive = false },
        { names = { "juggernaut_healing_ward" }, transformed = nil, passive = false },
        { names = { "wc_steps", "juggernaut_omni_slash" }, transformed = "wc_steps", passive = false },
    },
    puck = {
        { names = { "wc_orb", "puck_illusory_orb" }, transformed = "wc_orb", passive = false },
        { names = { "puck_waning_rift" }, transformed = nil, passive = false },
        { names = { "wc_phase", "puck_phase_shift" }, transformed = "wc_phase", passive = false },
        { names = { "wc_anchor", "puck_dream_coil" }, transformed = "wc_anchor", passive = false },
    },
    bounty_hunter = {
        { names = { "wc_toss", "bounty_hunter_shuriken_toss" }, transformed = "wc_toss", passive = false },
        { names = { "bounty_hunter_jinada" }, transformed = nil, passive = false },
        { names = { "bounty_hunter_wind_walk" }, transformed = nil, passive = false },
        { names = { "wc_track", "bounty_hunter_track" }, transformed = "wc_track", passive = false },
    },
    lich = {
        { names = { "wc_snow", "lich_frost_nova" }, transformed = "wc_snow", passive = false },
        { names = { "lich_frost_shield" }, transformed = nil, passive = false },
        { names = { "wc_orbit", "lich_chain_frost" }, transformed = "wc_orbit", passive = false },
        { names = { "lich_sinister_gaze" }, transformed = nil, passive = false },
    },
    lycan = {
        { names = { "lycan_summon_wolves" }, transformed = nil, passive = false },
        { names = { "lycan_howl" }, transformed = nil, passive = false },
        { names = { "lycan_shapeshift" }, transformed = nil, passive = false },
        { names = { "wc_lycan_pounce", "lycan_feral_impulse" }, transformed = "wc_lycan_pounce", passive = false },
    },
    techies = {
        { names = { "wc_techies_sticky_bomb", "techies_sticky_bomb" }, transformed = "wc_techies_sticky_bomb", passive = false },
        { names = { "wc_techies_reactive_tazer", "techies_reactive_tazer" }, transformed = "wc_techies_reactive_tazer", passive = false },
        { names = { "wc_techies_suicide", "techies_suicide" }, transformed = "wc_techies_suicide", passive = false },
        { names = { "techies_land_mines" }, transformed = nil, passive = false },
    },
    brewmaster = {
        { names = { "wc_clap", "brewmaster_thunder_clap" }, transformed = "wc_clap", passive = false },
        { names = { "brewmaster_cinder_brew" }, transformed = nil, passive = false },
        { names = { "brewmaster_drunken_brawler" }, transformed = nil, passive = false },
        { names = { "brewmaster_primal_split", "wc_element" }, transformed = nil, passive = false },
    },
    chen = {
        { names = { "wc_pen", "chen_penitence" }, transformed = "wc_pen", passive = false },
        { names = { "wc_tame", "chen_holy_persuasion" }, transformed = "wc_tame", passive = false },
        { names = { "wc_favor", "chen_divine_favor" }, transformed = "wc_favor", passive = false },
        { names = { "chen_hand_of_god" }, transformed = nil, passive = false },
    },
    earth_spirit = {
        { names = { "earth_spirit_boulder_smash" }, transformed = nil, passive = false },
        { names = { "earth_spirit_magnetize" }, transformed = nil, passive = false },
        { names = { "wc_gripstone", "earth_spirit_geomagnetic_grip" }, transformed = "wc_gripstone", passive = false },
        { names = { "wc_rolling", "earth_spirit_rolling_boulder" }, transformed = "wc_rolling", passive = false },
    },
    templar_assassin = {
        { names = { "templar_assassin_refraction" }, transformed = nil, passive = false },
        { names = { "templar_assassin_meld" }, transformed = nil, passive = false },
        { names = { "templar_assassin_psionic_trap" }, transformed = nil, passive = false },
        { names = { "templar_assassin_psi_blades" }, transformed = nil, passive = true },
    },
    faceless_void = {
        { names = { "faceless_void_time_walk" }, transformed = nil, passive = false },
        { names = { "wc_dilate", "faceless_void_time_dilation" }, transformed = "wc_dilate", passive = false },
        { names = { "wc_zone", "faceless_void_chronosphere" }, transformed = "wc_zone", passive = false },
        { names = { "faceless_void_time_lock" }, transformed = nil, passive = true },
    },
    primal_beast = {
        { names = { "wc_momentum", "primal_beast_onslaught" }, transformed = "wc_momentum", passive = false },
        { names = { "wc_primal_beast_trample", "primal_beast_trample" }, transformed = "wc_primal_beast_trample", passive = false },
        { names = { "wc_primal_beast_rock_throw", "primal_beast_rock_throw" }, transformed = "wc_primal_beast_rock_throw", passive = false },
        { names = { "wc_primal_beast_pulverize", "primal_beast_pulverize" }, transformed = "wc_primal_beast_pulverize", passive = false },
    },
    batrider = {
        { names = { "batrider_sticky_napalm" }, transformed = nil, passive = false },
        { names = { "wc_airraid", "batrider_flamebreak" }, transformed = "wc_airraid", passive = false },
        { names = { "wc_fire", "batrider_firefly" }, transformed = "wc_fire", passive = false },
        { names = { "batrider_flaming_lasso" }, transformed = nil, passive = false },
    },
    silencer = {
        { names = { "silencer_curse_of_the_silent" }, transformed = nil, passive = false },
        { names = { "wc_vow", "silencer_glaives_of_wisdom" }, transformed = "wc_vow", passive = false },
        { names = { "silencer_last_word" }, transformed = nil, passive = false },
        { names = { "silencer_global_silence" }, transformed = nil, passive = false },
    },
}

local ROLE_PRIORITY = {
    support = 5,
    caster = 4,
    captain = 3,
    boss = 2,
    ranged = 1,
    melee = 0,
}

local COMMON_COMBAT = {
    flawless = true,
    panic_attack = true,
    guardian_golem = true,
    second_wind = true,
    rune_stash = true,
}

local COMMON_ECON = {
    merchants_favor = true,
    roomy_backpack = true,
    heritage = true,
    rune_stash = true,
}

local FALLBACK_ANGLES = { 0, 0.65, -0.65, 1.3, -1.3, 2.0, -2.0 }

local QUADRANT_ANGLES = {
    [0] = math.rad(225),
    [1] = math.rad(315),
    [2] = math.rad(135),
    [3] = math.rad(45),
}

local BASE_FOUR_HEROES = {
    juggernaut = true,
    puck = true,
    bounty_hunter = true,
    sven = true,
}

local function clamp(v, lo, hi)
    if type(v) ~= "number" or v ~= v then return lo end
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

local function getPos(u)
    if not isValid(u) then return { x = 0, y = 0, z = 0 } end
    if u.GetAbsOrigin then
        local p = u:GetAbsOrigin()
        return { x = p.x or 0, y = p.y or 0, z = p.z or 0 }
    end
    return u.pos or { x = 0, y = 0, z = 0 }
end

local function toVec(x, y, z)
    if Vector then return Vector(x or 0, y or 0, z or 0) end
    return { x = x or 0, y = y or 0, z = z or 0 }
end

local function dist2D(a, b)
    local dx = (a.x or 0) - (b.x or 0)
    local dy = (a.y or 0) - (b.y or 0)
    return math.sqrt(dx * dx + dy * dy)
end

local function normalize2D(dx, dy)
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1e-4 then return 1.0, 0.0, 0.0 end
    return dx / len, dy / len, len
end

local function heroIdStr(pid)
    return "h_" .. tostring(pid)
end

local function heroKind(h)
    local name = (h and h.GetUnitName and h:GetUnitName()) or ""
    if name:find("sven", 1, true) then return "sven" end
    if name:find("drow_ranger", 1, true) then return "drow_ranger" end
    if name:find("wisp", 1, true) then return "wisp" end
    if name:find("pudge", 1, true) then return "pudge" end
    if name:find("juggernaut", 1, true) then return "juggernaut" end
    if name:find("puck", 1, true) then return "puck" end
    if name:find("bounty_hunter", 1, true) then return "bounty_hunter" end
    if name:find("lich", 1, true) then return "lich" end
    if name:find("lycan", 1, true) then return "lycan" end
    if name:find("techies", 1, true) then return "techies" end
    if name:find("brewmaster", 1, true) then return "brewmaster" end
    if name:find("chen", 1, true) then return "chen" end
    if name:find("earth_spirit", 1, true) then return "earth_spirit" end
    if name:find("templar_assassin", 1, true) then return "templar_assassin" end
    if name:find("faceless_void", 1, true) then return "faceless_void" end
    if name:find("primal_beast", 1, true) then return "primal_beast" end
    if name:find("batrider", 1, true) then return "batrider" end
    if name:find("silencer", 1, true) then return "silencer" end
    return "sven"
end

local function inferEnemyRole(u)
    if not u then return "melee" end
    if u.boss or u.wcCategory == "boss" then return "boss" end
    return HordeAI.inferRole(u)
end

local function getAttackRange(u)
    if not isValid(u) then return 150.0 end
    if u.Script_GetAttackRange then
        local ok, r = pcall(u.Script_GetAttackRange, u)
        if ok and type(r) == "number" and r > 0 then return r end
    end
    if u.GetBaseAttackRange then
        local ok, r = pcall(u.GetBaseAttackRange, u)
        if ok and type(r) == "number" and r > 0 then return r end
    end
    return u._isRanged and 600.0 or 150.0
end

local function isDisabled(h)
    if not isAlive(h) then return true end
    if h.IsStunned and h:IsStunned() then return true end
    if h.IsHexed and h:IsHexed() then return true end
    if h.IsSilenced and h:IsSilenced() then return true end
    if h.IsRooted and h:IsRooted() then return true end
    return false
end

local function isSilencedOrCC(h)
    if not isAlive(h) then return true end
    if h.IsStunned and h:IsStunned() then return true end
    if h.IsHexed and h:IsHexed() then return true end
    if h.IsSilenced and h:IsSilenced() then return true end
    return false
end

local function isHostileHazard(hz, hero)
    if not hz or not hz.pos or (tonumber(hz.radius) or 0) <= 0 then return false end
    local heroTeam = (hero and hero.GetTeamNumber and hero:GetTeamNumber()) or (DOTA_TEAM_GOODGUYS or 2)
    if hz.team ~= nil then
        return hz.team ~= heroTeam
    end
    local owner = hz.owner
    if owner and isValid(owner) then
        if owner.winterFoe == true or owner.boss == true then return true end
        if owner.GetTeamNumber and owner:GetTeamNumber() ~= heroTeam then return true end
    end
    local k = tostring(hz.kind or "")
    if k:find("troll", 1, true) or k:find("net", 1, true) or k:find("ogre", 1, true)
        or k:find("smash", 1, true) or k:find("leap", 1, true) or k:find("rock", 1, true)
        or k:find("fissure", 1, true) or k:find("blood_rite", 1, true) or k:find("calling", 1, true)
        or k:find("black_hole", 1, true) or k:find("malefice", 1, true) or k:find("pulse", 1, true)
        or k:find("storm", 1, true) or k:find("static", 1, true) or k:find("plasma", 1, true) then
        return true
    end
    return false
end

local function clampSafePos(runtime, x, y, z)
    local center = (runtime and runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }
    local clamped = ArenaCfg.clampPointToCourt(center, { x = x, y = y, z = z or center.z or -128 }, 120)
    local nav = runtime and runtime.nav
    if nav and nav.clampWalkable then
        local cx, cy, cz = nav:clampWalkable(clamped.x, clamped.y, 48)
        return toVec(cx, cy, cz)
    end
    return toVec(clamped.x, clamped.y, clamped.z or center.z or -128)
end

local function getCastRange(ab, fallback)
    if ab and ab.GetCastRange then
        local ok, r = pcall(ab.GetCastRange, ab, nil, nil)
        if ok and type(r) == "number" and r > 0 then return r end
    end
    return fallback or 600.0
end

local function findAbilityReady(h, names)
    if not isAlive(h) or isSilencedOrCC(h) or not h.FindAbilityByName then return nil, false end
    for i = 1, #names do
        local name = names[i]
        local ab = h:FindAbilityByName(name)
        if ab and (not ab.IsNull or not ab:IsNull()) then
            local hidden = (ab.IsHidden and ab:IsHidden()) == true
            local passive = (ab.IsPassive and ab:IsPassive()) == true
            local activated = (ab.IsActivated == nil) or (ab:IsActivated() == true)
            local lvl = (ab.GetLevel and ab:GetLevel()) or 0
            if not hidden and not passive and activated and lvl > 0 then
                local ready = true
                if ab.IsFullyCastable then
                    ready = ab:IsFullyCastable() == true
                elseif ab.IsCooldownReady then
                    ready = ab:IsCooldownReady() == true
                elseif ab.GetCooldownTimeRemaining then
                    ready = (tonumber(ab:GetCooldownTimeRemaining()) or 0) <= 0.05
                end
                if ready then
                    local isTransformed = (name:sub(1, 3) == "wc_")
                    return ab, isTransformed, name
                end
            end
        end
    end
    return nil, false, nil
end

local function isChenTameableEnemy(runtime, u)
    if not isAlive(u) then return false end
    local bi = runtime and runtime.modules and runtime.modules.BossImmunity
    if not bi then
        bi = package.loaded["winter.boss_immunity"]
    end
    if bi and type(bi.isTameableByChen) == "function" then
        local okT, resT = pcall(bi.isTameableByChen, u)
        if okT then return resT == true end
    end
    if u.boss or u.isBoss or u.wcBoss then return false end
    if u.wcCategory == "boss" or u.wcCategory == "captain" then return false end
    if u.captain or u.isCaptain then return false end
    if u.wc == "mirror_copy" or u.wcMirror or u.mirrorCopy then return false end
    if (u.IsHero and u:IsHero()) or (u.IsConsideredHero and u:IsConsideredHero()) or (u.IsRealHero and u:IsRealHero()) then
        return false
    end
    if u.winterFoe ~= true then return false end
    local uname = tostring((u.GetUnitName and u:GetUnitName()) or u._name or ""):lower()
    if uname:find("boss", 1, true) or uname:find("captain", 1, true) or uname:find("mirror", 1, true)
        or uname:find("ogre_brute", 1, true) or uname:find("ogre_frostmage", 1, true)
        or uname:find("elder_titan", 1, true) or uname:find("aa_snowman", 1, true)
        or uname:find("generator", 1, true) or uname:find("enchanted_tree", 1, true) then
        return false
    end
    return true
end

local inspectGiftMod

local function getActivePuckOrb(runtime, pid, h, now)
    local m = inspectGiftMod(runtime, pid, h)
    if m and m.orb and not m.orb.cancelled and m.orb.p and now < (m.orb.finish or 0) then
        local p = m.orb.p
        return { x = p.x or 0, y = p.y or 0, z = p.z or 0 }, m.orb, true
    end
    if h and h._nativePuckOrb and not h._nativePuckOrb.cancelled and h._nativePuckOrb.pos and now < (h._nativePuckOrb.finish or 0) then
        local p = h._nativePuckOrb.pos
        return { x = p.x or 0, y = p.y or 0, z = p.z or 0 }, h._nativePuckOrb, false
    end
    return nil, nil, false
end

local function isPosInsideHostileHazard(pos, hazards, h, extraMargin)
    if not pos or type(hazards) ~= "table" then return false, nil end
    local pad = tonumber(extraMargin) or 45.0
    for i = 1, #hazards do
        local hz = hazards[i]
        if isHostileHazard(hz, h) then
            local r = tonumber(hz.radius) or 160.0
            if dist2D(pos, hz.pos) <= (r + pad) then
                return true, hz
            end
        end
    end
    return false, nil
end

local function findCastableItem(h, itemName)
    if not isAlive(h) or isSilencedOrCC(h) or not h.GetItemInSlot then return nil end
    for slot = 0, 5 do
        local it = h:GetItemInSlot(slot)
        if it and (not it.IsNull or not it:IsNull()) then
            local nm = (it.GetAbilityName and it:GetAbilityName()) or it._name
            if nm == itemName then
                local ready = (it.IsFullyCastable and it:IsFullyCastable() == true)
                if ready then return it end
            end
        end
    end
    return nil
end

inspectGiftMod = function(runtime, pid, h)
    if runtime and runtime.heroGifts and runtime.heroGifts[pid] then
        return runtime.heroGifts[pid]
    end
    if h and h.FindModifierByName then
        return h:FindModifierByName("modifier_winter_gifts")
    end
    return nil
end

local function countGifts(runtime, pid, h)
    local m = inspectGiftMod(runtime, pid, h)
    local personalCount = 0
    local onFlags = { 0, 0, 0, 0 }
    if m and type(m.on) == "table" then
        for i = 1, 4 do
            if m.on[i] == 1 then
                personalCount = personalCount + 1
                onFlags[i] = 1
            end
        end
    end
    local commonCount = 0
    local cg = runtime and runtime.modules and runtime.modules.CommonGifts
    if not cg then
        local ok, mod = pcall(require, "winter.common_gifts")
        if ok then cg = mod end
    end
    if cg and type(cg.countActive) == "function" then
        local okC, c = pcall(cg.countActive, pid)
        if okC and type(c) == "number" then commonCount = c end
    end
    return personalCount, commonCount, onFlags, m
end

local function inspectAbilitySlots(h, kind, onFlags)
    local specs = HERO_SLOT_SPECS[kind]
    local ready = { 0.0, 0.0, 0.0, 0.0 }
    local transformed = { 0.0, 0.0, 0.0, 0.0 }
    if not specs or not isValid(h) or not h.FindAbilityByName then
        return ready, transformed
    end

    for slot = 1, 4 do
        local spec = specs[slot]
        local isTrans = (onFlags and onFlags[slot] == 1) and true or false
        local foundAb = nil
        local foundName = nil
        for i = 1, #spec.names do
            local abName = spec.names[i]
            local ab = h:FindAbilityByName(abName)
            if ab and (not ab.IsNull or not ab:IsNull()) then
                local hidden = (ab.IsHidden and ab:IsHidden()) == true
                if not hidden then
                    foundAb = ab
                    foundName = abName
                    if spec.transformed and abName == spec.transformed then
                        isTrans = true
                    end
                    break
                end
            end
        end
        if foundAb then
            local lvl = (foundAb.GetLevel and foundAb:GetLevel()) or 0
            if lvl > 0 then
                if spec.passive or (foundAb.IsPassive and foundAb:IsPassive()) then
                    ready[slot] = 1.0
                elseif foundAb.IsFullyCastable then
                    ready[slot] = foundAb:IsFullyCastable() and 1.0 or 0.0
                elseif foundAb.IsCooldownReady then
                    ready[slot] = foundAb:IsCooldownReady() and 1.0 or 0.0
                elseif foundAb.GetCooldownTimeRemaining then
                    ready[slot] = ((tonumber(foundAb:GetCooldownTimeRemaining()) or 0) <= 0.05) and 1.0 or 0.0
                end
            end
        elseif h.GetAbilityByIndex then
            -- Fallback scan for unexpected swapped abilities
            local idxAb = h:GetAbilityByIndex(slot - 1)
            if idxAb and (not idxAb.IsNull or not idxAb:IsNull()) then
                local nm = (idxAb.GetAbilityName and idxAb:GetAbilityName()) or ""
                if nm:sub(1, 3) == "wc_" then isTrans = true end
                local hidden = (idxAb.IsHidden and idxAb:IsHidden()) == true
                local lvl = (idxAb.GetLevel and idxAb:GetLevel()) or 0
                if not hidden and lvl > 0 then
                    if idxAb.IsFullyCastable then
                        ready[slot] = idxAb:IsFullyCastable() and 1.0 or 0.0
                    elseif idxAb.IsCooldownReady then
                        ready[slot] = idxAb:IsCooldownReady() and 1.0 or 0.0
                    end
                end
            end
        end
        transformed[slot] = isTrans and 1.0 or 0.0
    end
    return ready, transformed
end

local function normalizeControlledSet(pids)
    local set = {}
    if type(pids) ~= "table" then return set end
    local isArray = (#pids > 0)
    if isArray then
        for i = 1, #pids do
            local p = tonumber(pids[i])
            if p ~= nil then set[math.floor(p)] = true end
        end
    else
        for k, v in pairs(pids) do
            if v then
                local p = tonumber(k)
                if p == nil and type(k) == "string" then
                    p = tonumber(k:match("^h_(%d+)$"))
                end
                if p ~= nil then set[math.floor(p)] = true end
            end
        end
    end
    return set
end

local function countSet(set)
    local n = 0
    for _, v in pairs(set or {}) do
        if v then n = n + 1 end
    end
    return n
end

local function loadExportedHeroPolicy(root, explicitPath)
    local candidates = {}
    if explicitPath and #explicitPath > 0 then
        candidates[#candidates + 1] = explicitPath
    end
    if root and #root > 0 then
        candidates[#candidates + 1] = root .. "/simulation/lua/exported_hero_policy.lua"
    end
    candidates[#candidates + 1] = "simulation/lua/exported_hero_policy.lua"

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
                return nil, "invalid_module:" .. tostring(mod or err)
            end
            return nil, "load_error:" .. tostring(err)
        end
    end
    return nil, "missing"
end

local function countEnemiesNear(enemies, pos, radius)
    local cnt = 0
    local rSq = radius * radius
    for i = 1, #enemies do
        local dx = enemies[i].pos.x - pos.x
        local dy = enemies[i].pos.y - pos.y
        if (dx * dx + dy * dy) <= rSq then cnt = cnt + 1 end
    end
    return cnt
end

local function selectBestClusterTarget(hPos, enemies, castRange, splashRadius, fallback)
    local best, bestScore = nil, -1
    for i = 1, #enemies do
        local e = enemies[i]
        if dist2D(hPos, e.pos) <= castRange then
            local clus = countEnemiesNear(enemies, e.pos, splashRadius)
            if e.role == "boss" or e.role == "captain" or e.role == "support" then
                clus = clus + 1
            end
            local score = clus * 100 - (e.idx * 1e-4)
            if score > bestScore then
                bestScore = score
                best = e
            end
        end
    end
    if best then return best end
    if fallback and dist2D(hPos, fallback.pos) <= castRange then
        return fallback
    end
    return nil
end

local function deterministicNormal()
    if RandomFloat then
        local u1 = math.max(1e-6, RandomFloat(0.0, 1.0))
        local u2 = RandomFloat(0.0, 1.0)
        return math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2)
    end
    return 0.0
end

local function updateDrowAimTarget(h, targetPos, now)
    if not h or not targetPos then return end
    local v = toVec(targetPos.x, targetPos.y, targetPos.z or 0)
    if type(h.wcDrowAim) == "table" then
        h.wcDrowAim.targetPos = v
        h.wcDrowAim.updatedAt = now
    else
        h.wcDrowAim = { targetPos = v, updatedAt = now }
    end
end

local function findTeamHeroByPid(runtime, pid)
    return runtime and runtime.team and runtime.team[pid] or nil
end

local function resolveManager(runtime)
    return (runtime and runtime.manager) or (runtime and runtime.encounters) or nil
end

function Bridge.new(opts)
    opts = opts or {}
    local mode = tostring(opts.mode or "scripted")
    local controlledSet = normalizeControlledSet(opts.controlledHeroPids)
    local isV3Obs = (opts.obsMode == "v3_55") or (opts.obsDim == Bridge.OBS_DIM_V3)
    local self = setmetatable({
        runtime = nil,
        heroBots = opts.heroBots,
        mode = mode,
        syncMode = tostring(opts.syncMode or "live_decide"),
        heroStrategy = tostring(opts.heroStrategy or (opts.heroBots and opts.heroBots.strategy) or "balanced"),
        obsMode = isV3Obs and "v3_55" or "v1_44",
        obsDim = isV3Obs and Bridge.OBS_DIM_V3 or Bridge.OBS_DIM,
        policyPath = opts.policyPath,
        policy = nil,
        policyLoaded = false,
        policyLoadCount = 0,
        policyStatus = "unloaded",
        controlledHeroPids = controlledSet,
        controlledBackend = tostring(opts.controlledBackend or (opts.policyPath and "lua_policy" or "external")),
        useBridgeScripted = opts.useBridgeScripted == true,
        obsNoiseStd = tonumber(opts.obsNoiseStd) or 0.0,
        orderInterval = tonumber(opts.orderInterval) or 0.25,
        castInterval = tonumber(opts.castInterval) or 0.30,
        reactionDelay = tonumber(opts.reactionDelay) or 0.18,
        externalActions = {},
        syncedLuaActions = {},
        teamPing = { mode = 0.0, x = 0.0, y = 0.0, expiresAt = -1 },
        states = {},
        prevHeroState = {},
        enemyPrevPos = {},
        pendingDmgDealt = {},
        pendingDmgTaken = {},
        pendingAllyHeal = {},
        pendingAllyPeel = {},
        pendingEnemyKills = 0,
        pendingBossKills = 0,
        pendingBossHpDelta = 0.0,
        lastTotalBossHp = nil,
        actionCounts = {},
        eventTokens = {},
        hurtToken = nil,
        killToken = nil,
        ep = nil,
        _attached = false,
        _ownsHeroBots = false,
    }, Bridge)
    if not self.heroBots then
        self.heroBots = HeroBots.new({ strategy = self.heroStrategy })
        self._ownsHeroBots = true
    end
    self:_resetStats()
    return self
end

function Bridge:_resetStats()
    self.states = {}
    self.prevHeroState = {}
    self.enemyPrevPos = {}
    self.pendingDmgDealt = {}
    self.pendingDmgTaken = {}
    self.pendingAllyHeal = {}
    self.pendingAllyPeel = {}
    self.pendingEnemyKills = 0
    self.pendingBossKills = 0
    self.pendingBossHpDelta = 0.0
    self.lastTotalBossHp = nil
    self.externalActions = {}
    self.syncedLuaActions = {}
    self.teamPing = { mode = 0.0, x = 0.0, y = 0.0, expiresAt = -1 }
    self.actionCounts = {}
    for a = 0, Bridge.ACT_DIM - 1 do
        self.actionCounts[tostring(a)] = 0
    end
    self.ep = {
        decisions = 0,
        rewardSum = 0.0,
        rCombatSum = 0.0,
        rSurvSum = 0.0,
        rTeamSum = 0.0,
        rAbilitySum = 0.0,
        hazardOpportunities = 0,
        hazardDodges = 0,
        hazardExposureCount = 0,
        abilityCasts = 0,
        abilityHits = 0,
        allyHealsOrPeels = 0,
        ordersSent = 0,
        scriptedFallbacks = 0,
        heroDeaths = 0,
        enemyKills = 0,
        bossKills = 0,
        victory = false,
    }
end

function Bridge:setTeamPing(mode, x, y, ttl)
    local m = clamp(tonumber(mode) or 0.0, -1.0, 1.0)
    local now = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0.0
    local exp = (ttl ~= nil and tonumber(ttl) and tonumber(ttl) > 0) and (now + tonumber(ttl)) or -1
    self.teamPing = {
        mode = m,
        x = tonumber(x) or 0.0,
        y = tonumber(y) or 0.0,
        expiresAt = exp,
    }
end

function Bridge:clearTeamPing()
    self.teamPing = { mode = 0.0, x = 0.0, y = 0.0, expiresAt = -1 }
end

function Bridge:setControlledHeroPids(pids, backend)
    self.controlledHeroPids = normalizeControlledSet(pids)
    if backend ~= nil then
        local b = tostring(backend)
        if b == "external" or b == "lua_policy" then
            self.controlledBackend = b
        end
    end
end

function Bridge:getObsDim()
    return self.obsDim or Bridge.OBS_DIM
end

function Bridge:setMode(mode, policyPath, opts)
    opts = opts or {}
    local m = tostring(mode or "scripted")
    if m ~= "scripted" and m ~= "external" and m ~= "lua_policy" and m ~= "mixed" then
        error("HeroPolicyBridge:setMode invalid mode: " .. m)
    end
    local prevPath = self.policyPath
    self.mode = m
    if opts.syncMode ~= nil then
        local sm = tostring(opts.syncMode)
        if sm ~= "live_decide" and sm ~= "step_sync" then
            error("HeroPolicyBridge:setMode invalid syncMode: " .. sm)
        end
        self.syncMode = sm
        self.syncedLuaActions = {}
    end
    if policyPath ~= nil then
        self.policyPath = policyPath
    elseif m ~= "lua_policy" and m ~= "mixed" then
        self.policyPath = nil
    end
    if opts.controlledHeroPids ~= nil then
        self.controlledHeroPids = normalizeControlledSet(opts.controlledHeroPids)
    end
    if opts.controlledBackend ~= nil then
        local b = tostring(opts.controlledBackend)
        if b ~= "external" and b ~= "lua_policy" then
            error("HeroPolicyBridge:setMode invalid controlledBackend: " .. b)
        end
        self.controlledBackend = b
    elseif m == "mixed" and policyPath ~= nil and #tostring(policyPath) > 0 then
        self.controlledBackend = "lua_policy"
    end
    if opts.heroStrategy ~= nil then
        self.heroStrategy = tostring(opts.heroStrategy)
        if self.heroBots and self.heroBots.setStrategy then
            self.heroBots:setStrategy(self.heroStrategy)
        end
    end

    local needsLuaPolicy = (m == "lua_policy") or (m == "mixed" and self.controlledBackend == "lua_policy")
    if needsLuaPolicy then
        local pathChanged = (policyPath ~= nil and policyPath ~= prevPath)
        if not self.policyLoaded or pathChanged then
            local root = self.runtime and self.runtime.root or "."
            local pol, info = loadExportedHeroPolicy(root, self.policyPath)
            self.policyLoadCount = (self.policyLoadCount or 0) + 1
            if pol then
                self.policy = pol
                self.policyLoaded = true
                self.policyStatus = tostring(info)
                if pol.OBS_DIM == Bridge.OBS_DIM_V3 then
                    self.obsDim = Bridge.OBS_DIM_V3
                    self.obsMode = "v3_55"
                else
                    self.obsDim = Bridge.OBS_DIM
                    self.obsMode = "v1_44"
                end
            else
                self.policy = nil
                self.policyLoaded = false
                self.policyStatus = tostring(info)
                self.obsDim = Bridge.OBS_DIM
                self.obsMode = "v1_44"
            end
        elseif self.policy and self.policy.OBS_DIM == Bridge.OBS_DIM_V3 then
            self.obsDim = Bridge.OBS_DIM_V3
            self.obsMode = "v3_55"
        else
            self.obsDim = Bridge.OBS_DIM
            self.obsMode = "v1_44"
        end
    elseif opts.obsMode == "v3_55" or opts.obsDim == Bridge.OBS_DIM_V3 then
        self.obsDim = Bridge.OBS_DIM_V3
        self.obsMode = "v3_55"
    elseif opts.obsMode == "v1_44" or opts.obsDim == Bridge.OBS_DIM then
        self.obsDim = Bridge.OBS_DIM
        self.obsMode = "v1_44"
    elseif m == "external" or m == "scripted" or m == "mixed" then
        self.obsDim = Bridge.OBS_DIM
        self.obsMode = "v1_44"
    end
    return self.policyLoaded
end

function Bridge:setSyncMode(mode)
    local m = tostring(mode or "live_decide")
    if m ~= "live_decide" and m ~= "step_sync" then
        error("HeroPolicyBridge:setSyncMode invalid syncMode: " .. m)
    end
    if self.syncMode ~= m then
        self.syncMode = m
        self.syncedLuaActions = {}
    end
    return self.syncMode
end

function Bridge:prepareSyncedLuaActions(runtime)
    self.syncedLuaActions = {}
    local usesLua = (self.mode == "lua_policy") or (self.mode == "mixed" and self.controlledBackend == "lua_policy")
    if not usesLua or self.syncMode ~= "step_sync" then
        return self.syncedLuaActions
    end
    if not (self.policyLoaded and self.policy and type(self.policy.act) == "function") then
        return self.syncedLuaActions
    end
    runtime = runtime or self.runtime
    if not runtime or not runtime.team then return self.syncedLuaActions end
    local snap = runtime.getWorldSnapshot and runtime:getWorldSnapshot(false) or nil
    local applyNoise = (self.obsNoiseStd > 0)
    for pid = 0, 3 do
        local h = findTeamHeroByPid(runtime, pid)
        if isAlive(h) and self:_heroBackend(pid) == "lua_policy" then
            local obs, meta = self:buildHeroObs(pid, runtime, snap, applyNoise)
            local st = self:_heroState(pid)
            local mask = self:buildActionMask(runtime, h, meta.kind, st, meta)
            local ok, a = pcall(self.policy.act, obs, mask)
            if ok and type(a) == "number" then
                self.syncedLuaActions[heroIdStr(pid)] = math.floor(clamp(a, 0, Bridge.ACT_DIM - 1))
            end
        end
    end
    return self.syncedLuaActions
end

function Bridge:setExternalActions(actionMap)
    local clean = {}
    if type(actionMap) == "table" then
        for k, v in pairs(actionMap) do
            local num = tonumber(v)
            if num ~= nil then
                num = math.floor(num)
                if num >= 0 and num < Bridge.ACT_DIM then
                    local key = tostring(k)
                    clean[key] = num
                    local pidOnly = key:match("^h_(%d+)$")
                    if pidOnly then clean[pidOnly] = num end
                end
            end
        end
    end
    self.externalActions = clean
end

function Bridge:_unbindEvents()
    local mgr = resolveManager(self.runtime)
    if mgr and mgr.events then
        for i = 1, #self.eventTokens do
            local rec = self.eventTokens[i]
            pcall(mgr.events.off, mgr.events, rec.kind, rec.tok)
        end
    end
    self.eventTokens = {}
    if StopListeningToGameEvent then
        if self.hurtToken ~= nil then
            pcall(StopListeningToGameEvent, self.hurtToken)
            self.hurtToken = nil
        end
        if self.killToken ~= nil then
            pcall(StopListeningToGameEvent, self.killToken)
            self.killToken = nil
        end
    end
end

function Bridge:_bindEvents(runtime)
    self:_unbindEvents()
    self.runtime = runtime
    local mgr = resolveManager(runtime)
    if mgr and mgr.events then
        local function sub(kind, fn)
            local tok = mgr.events:on(kind, fn)
            self.eventTokens[#self.eventTokens + 1] = { kind = kind, tok = tok }
        end
        sub("boss_died", function()
            self.pendingBossKills = self.pendingBossKills + 1
            self.ep.bossKills = self.ep.bossKills + 1
        end)
    end
    if ListenToGameEvent and EntIndexToHScript then
        self.hurtToken = ListenToGameEvent("entity_hurt", function(ev)
            if not ev then return end
            local dmg = tonumber(ev.damage) or 0
            if dmg <= 0 then return end
            local victim = EntIndexToHScript(ev.entindex_killed)
            local attacker = EntIndexToHScript(ev.entindex_attacker)
            if attacker and isValid(attacker) and attacker.IsRealHero and attacker:IsRealHero() then
                local aPid = attacker:GetPlayerOwnerID()
                if victim and isValid(victim) and victim.winterFoe then
                    self.pendingDmgDealt[aPid] = (self.pendingDmgDealt[aPid] or 0) + dmg
                    -- Credit spell impact ONLY on real ability-inflicted damage (never auto-attacks!) and once per cast.
                    local infIdx = tonumber(ev.entindex_inflictor) or 0
                    if infIdx > 0 then
                        local st = self:_heroState(aPid)
                        local now = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
                        if (not st.lastCastCredited) and (now - (st.lastCastAt or -100)) <= 2.5 then
                            st.castImpactPending = true
                            st.castImpactBonus = st.lastCastTransformed and 0.30 or 0.22
                            st.lastCastCredited = true
                        end
                    end
                end
            end
            if victim and isValid(victim) and victim.IsRealHero and victim:IsRealHero() then
                local vPid = victim:GetPlayerOwnerID()
                self.pendingDmgTaken[vPid] = (self.pendingDmgTaken[vPid] or 0) + dmg
            end
        end, nil)

        self.killToken = ListenToGameEvent("entity_killed", function(ev)
            if not ev then return end
            local victim = EntIndexToHScript(ev.entindex_killed)
            if not victim or not isValid(victim) then return end
            if victim.IsRealHero and victim:IsRealHero() then
                local vPid = victim:GetPlayerOwnerID()
                self.ep.heroDeaths = self.ep.heroDeaths + 1
                local st = self:_heroState(vPid)
                st.diedThisStep = true
            elseif victim.winterFoe then
                self.pendingEnemyKills = self.pendingEnemyKills + 1
                self.ep.enemyKills = self.ep.enemyKills + 1
            end
        end, nil)
    end
end

function Bridge:attach(runtime, opts)
    opts = opts or {}
    if self._attached then self:detach() end
    self.runtime = runtime
    if opts.heroBots then
        self.heroBots = opts.heroBots
        self._ownsHeroBots = false
    end
    if opts.obsNoiseStd ~= nil then
        self.obsNoiseStd = tonumber(opts.obsNoiseStd) or 0.0
    elseif runtime and runtime.domainRand then
        self.obsNoiseStd = 0.02
    else
        self.obsNoiseStd = 0.0
    end
    if opts.mode or opts.policyPath or opts.controlledHeroPids or opts.controlledBackend or opts.heroStrategy then
        self:setMode(opts.mode or self.mode or "scripted", opts.policyPath, opts)
    end
    self:resetEpisode(runtime)
    self:_bindEvents(runtime)
    self._attached = true
    return self
end

function Bridge:detach()
    self:_unbindEvents()
    self._attached = false
end

function Bridge:resetEpisode(runtime)
    if runtime then self.runtime = runtime end
    self:_resetStats()
    if self.heroBots and self.heroBots.reset then
        self.heroBots:reset({ strategy = self.heroStrategy })
    end
    if self.runtime and self.runtime.domainRand then
        self.obsNoiseStd = 0.02
    elseif self.runtime then
        self.obsNoiseStd = 0.0
    end
    local needsLuaPolicy = (self.mode == "lua_policy") or (self.mode == "mixed" and self.controlledBackend == "lua_policy")
    if needsLuaPolicy and not self.policyLoaded then
        self:setMode(self.mode, self.policyPath)
    end
    if self._attached and self.runtime then
        self:_bindEvents(self.runtime)
    end
end

function Bridge:_heroState(pid)
    local st = self.states[pid]
    if not st then
        st = {
            lastOrderAt = -100,
            lastCastAt = -100,
            lastItemAt = -100,
            lastJauntAt = -100,
            lastStoneAt = -100,
            lastSummonMicroAt = -100,
            lastCastTransformed = false,
            lastCastCredited = false,
            castImpactPending = false,
            castImpactBonus = 0.0,
            orbCastAt = -100,
            lastAction = nil,
            prevAction = nil,
            chosenAction = nil,
            orbitSign = (pid % 2 == 0) and 1 or -1,
            hazardSeen = {},
            diedThisStep = false,
        }
        self.states[pid] = st
    end
    return st
end

-- Collect alive enemies; when `alliesForVision` is provided, enforces shared Dota 2 allied day vision (1800u).
local DESTRUCTIBLE_OBJECTIVE_NAMES = {
    npc_winter_meepo_hole = true,
    npc_winter_aa_snowman = true,
    npc_winter_enchanted_tree = true,
    npc_winter_phoenix_egg = true,
}

function Bridge:_collectEnemies(runtime, alliesForVision)
    local list = {}
    local seenIdx = {}
    local foes = (runtime and runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    local teamVision = 1800.0
    local function tryAddEnemy(u, fallbackIdx, forcedRole)
        if not isAlive(u) then return end
        if (u.IsInvulnerable and u:IsInvulnerable()) or (u.IsOutOfGame and u:IsOutOfGame()) then return end
        local idx = (u.entindex and u:entindex()) or fallbackIdx
        if seenIdx[idx] then return end
        local p = getPos(u)
        local visible = true
        if alliesForVision and #alliesForVision > 0 then
            visible = false
            for a = 1, #alliesForVision do
                if dist2D(alliesForVision[a].pos, p) <= teamVision then
                    visible = true
                    break
                end
            end
        end
        if not visible then return end
        seenIdx[idx] = true
        local hp = (u.GetHealth and u:GetHealth()) or 1
        local maxHp = math.max(1, (u.GetMaxHealth and u:GetMaxHealth()) or 1)
        local prevP = self.enemyPrevPos[idx]
        local vx, vy = 0.0, 0.0
        if prevP then
            vx = prevP.x and (p.x - prevP.x) or 0.0
            vy = prevP.y and (p.y - prevP.y) or 0.0
        end
        list[#list + 1] = {
            unit = u,
            pos = p,
            vx = vx,
            vy = vy,
            hp = hp,
            maxHp = maxHp,
            hpPct = clamp(hp / maxHp, 0.0, 1.0),
            isBoss = (u.boss == true or u.wcCategory == "boss"),
            role = forcedRole or inferEnemyRole(u),
            idx = idx,
        }
    end
    for i = 1, #foes do
        tryAddEnemy(foes[i], i, nil)
    end
    -- Also include enemy destructible encounter objectives (Meepo holes, AA snowmen, Treant trees)
    if runtime and runtime.adapter and runtime.adapter.getUnits then
        local allUnits = runtime.adapter.getUnits() or {}
        local objUnits = {}
        for i = 1, #allUnits do
            local u = allUnits[i]
            if isAlive(u) and u.GetTeamNumber and u:GetTeamNumber() ~= 2 then
                local uname = u.GetUnitName and u:GetUnitName() or ""
                if DESTRUCTIBLE_OBJECTIVE_NAMES[uname] then
                    objUnits[#objUnits + 1] = u
                end
            end
        end
        table.sort(objUnits, function(a, b)
            return ((a.entindex and a:entindex()) or 0) < ((b.entindex and b:entindex()) or 0)
        end)
        for i = 1, #objUnits do
            tryAddEnemy(objUnits[i], 90000 + i, "support")
        end
    end
    return list
end

function Bridge:_collectAliveHeroes(runtime)
    local list = {}
    for pid = 0, 3 do
        local h = findTeamHeroByPid(runtime, pid)
        if isAlive(h) then
            local hp = (h.GetHealth and h:GetHealth()) or 1
            local maxHp = math.max(1, (h.GetMaxHealth and h:GetMaxHealth()) or 1)
            list[#list + 1] = {
                pid = pid,
                id = heroIdStr(pid),
                unit = h,
                pos = getPos(h),
                kind = heroKind(h),
                hp = hp,
                maxHp = maxHp,
                hpPct = clamp(hp / maxHp, 0.0, 1.0),
            }
        end
    end
    return list
end

function Bridge:_getHazards(runtime, snap)
    if snap and snap.hazards then return snap.hazards end
    if runtime and runtime.getWorldSnapshot then
        local s = runtime:getWorldSnapshot(false)
        return (s and s.hazards) or {}
    end
    return {}
end

function Bridge:_pickPriorityEnemy(hPos, enemies)
    local nearest, nearDist = nil, math.huge
    local prio, prioScore = nil, -math.huge
    for i = 1, #enemies do
        local e = enemies[i]
        local d = dist2D(hPos, e.pos)
        if d < nearDist or (math.abs(d - nearDist) < 1e-4 and (nearest == nil or e.idx < nearest.idx)) then
            nearDist = d
            nearest = e
        end
        local rPrio = ROLE_PRIORITY[e.role] or 0
        local sc = rPrio * 1000.0 + (1.0 - e.hpPct) * 240.0 - d * 0.35 - (e.idx * 1e-4)
        if sc > prioScore then
            prioScore = sc
            prio = e
        end
    end
    return nearest, nearDist, prio
end

function Bridge:_isHeroControlled(pid)
    if self.mode == "external" or self.mode == "lua_policy" then
        return true
    elseif self.mode == "mixed" then
        return self.controlledHeroPids[pid] == true
    end
    return false
end

function Bridge:_heroBackend(pid)
    if self.mode == "external" then return "external" end
    if self.mode == "lua_policy" then return "lua_policy" end
    if self.mode == "mixed" and self.controlledHeroPids[pid] then
        return self.controlledBackend
    end
    return "scripted"
end

function Bridge:_issueOrder(h, order, label, target, isTransformedCast)
    if not isValid(h) or not ExecuteOrderFromTable then return false end
    order.Issuer = order.Issuer or (h.GetPlayerOwnerID and h:GetPlayerOwnerID()) or -1
    order.Units = order.Units or { ["0"] = h:entindex() }
    local ok = ExecuteOrderFromTable(order)
    if ok then
        self.ep.ordersSent = self.ep.ordersSent + 1
        local ot = order.OrderType
        if ot == (DOTA_UNIT_ORDER_CAST_POSITION or 5)
            or ot == (DOTA_UNIT_ORDER_CAST_TARGET or 6)
            or ot == (DOTA_UNIT_ORDER_CAST_NO_TARGET or 8)
            or ot == (DOTA_UNIT_ORDER_CAST_TOGGLE or 9) then
            self.ep.abilityCasts = self.ep.abilityCasts + 1
            local pid = h.GetPlayerOwnerID and h:GetPlayerOwnerID()
            if pid ~= nil then
                local st = self:_heroState(pid)
                local now = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
                st.lastCastAt = now
                st.lastCastTransformed = isTransformedCast == true
                st.lastCastCredited = false
                if self.heroBots and self.heroBots.castsByAbility and order.AbilityName then
                    self.heroBots.castsByAbility[order.AbilityName] = (self.heroBots.castsByAbility[order.AbilityName] or 0) + 1
                end
            end
        end
    end
    h.wcBotAction = label or h.wcBotAction or "IDLE"
    h.wcBotReason = label or h.wcBotReason or "IDLE"
    h.wcBotTarget = target
    return ok == true
end

function Bridge:_orderMove(h, st, now, posVec, label, target)
    local cur = getPos(h)
    if dist2D(cur, posVec) < 18 then
        h.wcBotAction = label or "HOLD"
        h.wcBotTarget = target
        return false
    end
    st.lastOrderAt = now
    return self:_issueOrder(h, {
        OrderType = DOTA_UNIT_ORDER_MOVE_TO_POSITION or 1,
        Position = posVec,
    }, label, target, false)
end

function Bridge:_orderAttack(h, st, now, target, label)
    if not isAlive(target) then return false end
    st.lastOrderAt = now
    return self:_issueOrder(h, {
        OrderType = DOTA_UNIT_ORDER_ATTACK_TARGET or 4,
        TargetIndex = target:entindex(),
    }, label or "ATTACK", target, false)
end

function Bridge:_orderCastPos(h, st, now, ab, posVec, label, target, isTrans)
    st.lastOrderAt = now
    local abName = ab.GetAbilityName and ab:GetAbilityName() or nil
    return self:_issueOrder(h, {
        OrderType = DOTA_UNIT_ORDER_CAST_POSITION or 5,
        AbilityIndex = ab:entindex(),
        AbilityName = abName,
        Position = posVec,
    }, label or "CAST", target, isTrans)
end

function Bridge:_orderCastTarget(h, st, now, ab, target, label, isTrans)
    if not isAlive(target) then return false end
    st.lastOrderAt = now
    local abName = ab.GetAbilityName and ab:GetAbilityName() or nil
    return self:_issueOrder(h, {
        OrderType = DOTA_UNIT_ORDER_CAST_TARGET or 6,
        AbilityIndex = ab:entindex(),
        AbilityName = abName,
        TargetIndex = target:entindex(),
    }, label or "CAST", target, isTrans)
end

function Bridge:_orderCastNoTarget(h, st, now, ab, label, target, isTrans)
    st.lastOrderAt = now
    local abName = ab.GetAbilityName and ab:GetAbilityName() or nil
    return self:_issueOrder(h, {
        OrderType = DOTA_UNIT_ORDER_CAST_NO_TARGET or 8,
        AbilityIndex = ab:entindex(),
        AbilityName = abName,
    }, label or "CAST", target, isTrans)
end

function Bridge:_orderCastToggle(h, st, now, ab, label, target, isTrans)
    st.lastOrderAt = now
    local abName = ab.GetAbilityName and ab:GetAbilityName() or nil
    return self:_issueOrder(h, {
        OrderType = DOTA_UNIT_ORDER_CAST_TOGGLE or 9,
        AbilityIndex = ab:entindex(),
        AbilityName = abName,
    }, label or "TOGGLE", target, isTrans)
end

-- Build hero observation: 44-float legacy (v1_44) or 55-float lossless 18-hero identity (v3_55).
function Bridge:buildHeroObs(pid, runtime, snap, applyNoise)
    runtime = runtime or self.runtime
    local h = findTeamHeroByPid(runtime, pid)
    local obsDim = self.obsDim or Bridge.OBS_DIM
    local obs = {}
    for i = 1, obsDim do obs[i] = 0.0 end
    if not isValid(h) then
        return obs, { pid = pid, alive = false, kind = "sven", hazards = {} }
    end

    local now = (snap and snap.time) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0.0
    local center = (runtime and runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }
    local kind = heroKind(h)
    local hPos = getPos(h)
    local hp = (h.GetHealth and h:GetHealth()) or 0
    local maxHp = math.max(1, (h.GetMaxHealth and h:GetMaxHealth()) or 1)
    local mana = (h.GetMana and h:GetMana()) or 0
    local maxMana = (h.GetMaxMana and h:GetMaxMana()) or 0
    local atkRange = getAttackRange(h)

    -- 0..6 (1..7) [+ 44..54 (45..55) in v3_55]: hero_id_onehot
    if obsDim == Bridge.OBS_DIM_V3 then
        local id18 = Bridge.HERO_ID_18[kind] or 1
        if id18 <= 7 then
            obs[id18] = 1.0
        else
            obs[37 + id18] = 1.0
        end
    else
        local hIdx = Bridge.HERO_INDEX[kind] or 1
        obs[hIdx] = 1.0
    end

    local allies = self:_collectAliveHeroes(runtime)
    local enemies = self:_collectEnemies(runtime, allies)
    local nearestEnemy, nearEnemyDist, prioEnemy = self:_pickPriorityEnemy(hPos, enemies)

    -- 7..12 (8..13): [hp_pct, mana_pct, dist_center/1920, atk_range/800, is_cc_or_silenced, nearest_enemy_dist/1350]
    obs[8] = clamp(hp / maxHp, 0.0, 1.0)
    obs[9] = (maxMana > 0) and clamp(mana / maxMana, 0.0, 1.0) or 0.0
    obs[10] = clamp(dist2D(hPos, center) / 1920.0, 0.0, 1.5)
    obs[11] = clamp(atkRange / 800.0, 0.0, 1.5)
    obs[12] = isDisabled(h) and 1.0 or 0.0
    obs[13] = nearestEnemy and clamp(nearEnemyDist / Bridge.VISION_RADIUS, 0.0, 1.5) or 1.5

    -- 13..20 (14..21): [ready_0..3, is_transformed_0..3]
    local personalCount, commonCount, onFlags = countGifts(runtime, pid, h)
    local readySlots, transSlots = inspectAbilitySlots(h, kind, onFlags)
    for s = 1, 4 do
        obs[13 + s] = readySlots[s]
        obs[17 + s] = transSlots[s]
    end

    -- 21..22 (22..23): [personal_count/2, common_count/3]
    obs[22] = clamp(personalCount / 2.0, 0.0, 2.0)
    obs[23] = clamp(commonCount / 3.0, 0.0, 2.0)

    -- 23..28 (24..29): nearest & lowest-HP alive ally (allies collected above for shared team vision)
    local nearAlly, nearAllyDist = nil, math.huge
    local lowAlly, lowAllyHp = nil, math.huge
    local teamCx, teamCy, teamCnt = 0.0, 0.0, 0
    for i = 1, #allies do
        local a = allies[i]
        teamCx = teamCx + a.pos.x
        teamCy = teamCy + a.pos.y
        teamCnt = teamCnt + 1
        if a.pid ~= pid then
            local d = dist2D(hPos, a.pos)
            if d < nearAllyDist or (math.abs(d - nearAllyDist) < 1e-4 and (nearAlly == nil or a.pid < nearAlly.pid)) then
                nearAllyDist = d
                nearAlly = a
            end
            if a.hpPct < lowAllyHp or (math.abs(a.hpPct - lowAllyHp) < 1e-4 and (lowAlly == nil or a.pid < lowAlly.pid)) then
                lowAllyHp = a.hpPct
                lowAlly = a
            end
        end
    end
    if nearAlly then
        obs[24] = clamp((nearAlly.pos.x - hPos.x) / Bridge.VISION_RADIUS, -1.5, 1.5)
        obs[25] = clamp((nearAlly.pos.y - hPos.y) / Bridge.VISION_RADIUS, -1.5, 1.5)
        obs[26] = nearAlly.hpPct
    end
    if lowAlly then
        obs[27] = clamp((lowAlly.pos.x - hPos.x) / Bridge.VISION_RADIUS, -1.5, 1.5)
        obs[28] = clamp((lowAlly.pos.y - hPos.y) / Bridge.VISION_RADIUS, -1.5, 1.5)
        obs[29] = lowAlly.hpPct
    end

    -- 29..37 (30..38): nearest & priority enemy
    if nearestEnemy then
        obs[30] = clamp((nearestEnemy.pos.x - hPos.x) / Bridge.VISION_RADIUS, -1.5, 1.5)
        obs[31] = clamp((nearestEnemy.pos.y - hPos.y) / Bridge.VISION_RADIUS, -1.5, 1.5)
        obs[32] = clamp(nearEnemyDist / Bridge.VISION_RADIUS, 0.0, 1.5)
        obs[33] = nearestEnemy.hpPct
        obs[34] = nearestEnemy.isBoss and 1.0 or 0.0
    end
    if prioEnemy then
        local pd = dist2D(hPos, prioEnemy.pos)
        obs[35] = clamp((prioEnemy.pos.x - hPos.x) / Bridge.VISION_RADIUS, -1.5, 1.5)
        obs[36] = clamp((prioEnemy.pos.y - hPos.y) / Bridge.VISION_RADIUS, -1.5, 1.5)
        obs[37] = clamp(pd / Bridge.VISION_RADIUS, 0.0, 1.5)
        obs[38] = prioEnemy.hpPct
    end

    -- 38..40 (39..41): nearest hostile enemy/boss hazard
    local hazards = self:_getHazards(runtime, snap)
    local worstProx = 0.0
    local escX, escY = 0.0, 0.0
    local nearestHz = nil
    for i = 1, #hazards do
        local hz = hazards[i]
        if isHostileHazard(hz, h) then
            local r = tonumber(hz.radius) or 160.0
            local d = dist2D(hPos, hz.pos)
            local inner = r + 60.0
            local outer = r + 260.0
            local prox = 0.0
            if d <= inner then
                prox = 1.0
            elseif d < outer then
                prox = (outer - d) / (outer - inner)
            end
            if prox > worstProx then
                worstProx = prox
                nearestHz = hz
                local ux, uy, len = normalize2D(hPos.x - hz.pos.x, hPos.y - hz.pos.y)
                if len < 2.0 then
                    local ang = (pid % 4) * (math.pi * 0.5)
                    ux, uy = math.cos(ang), math.sin(ang)
                end
                escX, escY = ux, uy
            end
        end
    end
    obs[39] = clamp(worstProx, 0.0, 1.0)
    obs[40] = clamp(escX, -1.0, 1.0)
    obs[41] = clamp(escY, -1.0, 1.0)

    -- 41..43 (42..44): human/team ping command vector
    local ping = self.teamPing
    if ping and ping.mode ~= 0.0 and (ping.expiresAt < 0 or now <= ping.expiresAt) then
        obs[42] = clamp(ping.mode, -1.0, 1.0)
        obs[43] = clamp((ping.x - hPos.x) / Bridge.VISION_RADIUS, -1.0, 1.0)
        obs[44] = clamp((ping.y - hPos.y) / Bridge.VISION_RADIUS, -1.0, 1.0)
    else
        if ping and ping.expiresAt > 0 and now > ping.expiresAt then
            ping.mode = 0.0
        end
    end

    if applyNoise and self.obsNoiseStd > 0 then
        local std = self.obsNoiseStd
        -- Preserve discrete flags (hero onehot, cc, ready, transformed, gift counts, boss flag, ping mode)
        for i = 8, 41 do
            if i ~= 12 and (i < 14 or i > 23) and i ~= 34 then
                local lo = (i == 8 or i == 9 or i == 10 or i == 11 or i == 13
                    or i == 26 or i == 29 or i == 32 or i == 33 or i == 37 or i == 38 or i == 39) and 0.0 or -1.5
                local hi = (i == 8 or i == 9 or i == 26 or i == 29 or i == 33 or i == 38 or i == 39) and 1.0 or 1.5
                obs[i] = clamp(obs[i] + deterministicNormal() * std, lo, hi)
            end
        end
    end

    local teamCentroid = (teamCnt > 0) and { x = teamCx / teamCnt, y = teamCy / teamCnt, z = hPos.z } or hPos
    local meta = {
        pid = pid,
        alive = isAlive(h),
        unit = h,
        kind = kind,
        origin = hPos,
        hp = hp,
        maxHp = maxHp,
        hpPct = clamp(hp / maxHp, 0.0, 1.0),
        atkRange = atkRange,
        onFlags = onFlags,
        personalCount = personalCount,
        commonCount = commonCount,
        allies = allies,
        nearAlly = nearAlly,
        lowAlly = lowAlly,
        teamCentroid = teamCentroid,
        enemies = enemies,
        nearestEnemy = nearestEnemy,
        nearEnemyDist = nearestEnemy and nearEnemyDist or 9999,
        prioEnemy = prioEnemy,
        hazardProx = worstProx,
        nearestHazard = nearestHz,
        hazards = hazards,
        escVec = { x = escX, y = escY },
        now = now,
    }
    return obs, meta
end

-- Build 10-float centralized hero critic context (training only).
function Bridge:buildGlobalObs(runtime, snap)
    runtime = runtime or self.runtime
    local M = runtime and runtime.modules
    local allies = self:_collectAliveHeroes(runtime)
    local enemies = self:_collectEnemies(runtime)

    local aliveHeroes = #allies
    local hpSum, hpMaxSum = 0.0, 0.0
    local positions = {}
    for i = 1, aliveHeroes do
        hpSum = hpSum + allies[i].hp
        hpMaxSum = hpMaxSum + allies[i].maxHp
        positions[#positions + 1] = allies[i].pos
    end

    local aliveEnemies = 0
    local aliveBosses = 0
    local bossHp, bossMaxHp = 0.0, 0.0
    for i = 1, #enemies do
        if enemies[i].isBoss then
            aliveBosses = aliveBosses + 1
            bossHp = bossHp + enemies[i].hp
            bossMaxHp = bossMaxHp + enemies[i].maxHp
        else
            aliveEnemies = aliveEnemies + 1
        end
    end

    local pairDistSum, pairCount = 0.0, 0
    for i = 1, #positions do
        for j = i + 1, #positions do
            pairDistSum = pairDistSum + dist2D(positions[i], positions[j])
            pairCount = pairCount + 1
        end
    end
    local spread = (pairCount > 0) and (pairDistSum / pairCount) or 0.0

    local tel = (snap and snap.telemetry) or {}
    local now = (snap and snap.time) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 10.0
    local started = (runtime and runtime.encounterStartedAt) or 10.0
    local elapsed = math.max(0.0, now - started)

    local totalHearts = 0
    if M and M.Run and M.Run.hearts and runtime.runState then
        for pid = 0, 3 do
            local ok, hr = pcall(M.Run.hearts, runtime.runState, pid)
            if ok and type(hr) == "number" then totalHearts = totalHearts + hr end
        end
    else
        totalHearts = aliveHeroes * 3
    end

    local mgr = resolveManager(runtime)
    local isBossStage = (aliveBosses > 0) or (mgr and mgr.isBossFight and mgr:isBossFight() == true)

    local g = json.array({
        clamp(aliveHeroes / 4.0, 0.0, 1.0),
        (hpMaxSum > 0) and clamp(hpSum / hpMaxSum, 0.0, 1.0) or 0.0,
        clamp(aliveEnemies / 16.0, 0.0, 1.0),
        clamp(aliveBosses / 2.0, 0.0, 1.0),
        (bossMaxHp > 0) and clamp(bossHp / bossMaxHp, 0.0, 1.0) or 0.0,
        clamp(tonumber(tel.intensity) or 0.0, 0.0, 1.0),
        clamp(elapsed / 90.0, 0.0, 1.0),
        clamp(totalHearts / 12.0, 0.0, 1.0),
        clamp(spread / 1920.0, 0.0, 1.0),
        isBossStage and 1.0 or 0.0,
    })
    return g
end

function Bridge:_computeHazardEscapePos(runtime, hPos, hz, escX, escY)
    local r = tonumber(hz and hz.radius) or 160.0
    local step = r + 150.0
    local baseAng = math.atan2(escY, escX)
    for i = 1, #FALLBACK_ANGLES do
        local a = baseAng + FALLBACK_ANGLES[i]
        local cand = clampSafePos(runtime, hPos.x + math.cos(a) * step, hPos.y + math.sin(a) * step, hPos.z)
        if not hz or dist2D(cand, hz.pos) >= r + 40.0 then
            return cand
        end
    end
    return clampSafePos(runtime, hPos.x + escX * step, hPos.y + escY * step, hPos.z)
end

function Bridge:_findBestAttackerOnAlly(ally, enemies)
    if not ally then return nil end
    local best, bestDist = nil, math.huge
    for i = 1, #enemies do
        local e = enemies[i]
        local tgt = (e.unit.GetAttackTarget and e.unit:GetAttackTarget()) or e.unit.wcAiTarget
        local d = dist2D(ally.pos, e.pos)
        local bonus = (tgt == ally.unit) and -350.0 or 0.0
        local score = d + bonus
        if score < bestDist then
            bestDist = score
            best = e
        end
    end
    return best
end

function Bridge:_castPrimary(runtime, h, kind, st, meta)
    local now = meta.now
    local hPos = meta.origin
    local target = meta.prioEnemy or meta.nearestEnemy
    local enemies = meta.enemies

    if kind == "sven" then
        local ab, isTrans = findAbilityReady(h, { "wc_sven_storm_bolt", "sven_storm_bolt" })
        if ab and #enemies > 0 then
            local cr = getCastRange(ab, 600)
            local pick = selectBestClusterTarget(hPos, enemies, cr, 255, target)
            if pick then
                return self:_orderCastTarget(h, st, now, ab, pick.unit, "BOLT", isTrans or meta.onFlags[1] == 1)
            end
        end
    elseif kind == "drow_ranger" then
        local ab, isTrans = findAbilityReady(h, { "wc_drow_slide_multishot", "drow_ranger_multishot" })
        if ab and target then
            local cr = getCastRange(ab, 850)
            local pick = selectBestClusterTarget(hPos, enemies, cr + 250, 260, target) or target
            local aimPos = clampSafePos(runtime, pick.pos.x, pick.pos.y, pick.pos.z)
            if isTrans or meta.onFlags[3] == 1 then
                updateDrowAimTarget(h, aimPos, now)
            end
            return self:_orderCastPos(h, st, now, ab, aimPos, "MULTISHOT", pick.unit, isTrans or meta.onFlags[3] == 1)
        end
        local frost, fTrans = findAbilityReady(h, { "drow_ranger_frost_arrows" })
        if frost and target and dist2D(hPos, target.pos) <= math.max(meta.atkRange + 40, getCastRange(frost, 625)) then
            return self:_orderCastTarget(h, st, now, frost, target.unit, "FROST_ARR", fTrans or meta.onFlags[1] == 1)
        end
    elseif kind == "wisp" then
        local ab, isTrans = findAbilityReady(h, { "wc_link", "wisp_tether" })
        local m = runtime and runtime.heroGifts and runtime.heroGifts[meta.pid]
        local links = (m and m.links) or nil
        local ally = nil
        -- Prefer an unlinked injured/nearest ally so Io does not toggle-break an active wc_link.
        if ab and ab:GetAbilityName() == "wc_link" and links then
            if meta.lowAlly and not links[meta.lowAlly.unit] then
                ally = meta.lowAlly
            elseif meta.nearAlly and not links[meta.nearAlly.unit] then
                ally = meta.nearAlly
            elseif meta.allies then
                for i = 1, #meta.allies do
                    if not links[meta.allies[i].unit] then
                        ally = meta.allies[i]
                        break
                    end
                end
            end
        else
            ally = meta.lowAlly or meta.nearAlly
        end
        if ab and ally then
            local cr = getCastRange(ab, 1200)
            if dist2D(hPos, ally.pos) <= cr then
                local ok = self:_orderCastTarget(h, st, now, ab, ally.unit, "TETHER", isTrans or meta.onFlags[1] == 1)
                if ok then
                    self.ep.allyHealsOrPeels = self.ep.allyHealsOrPeels + 1
                    self.pendingAllyHeal[meta.pid] = (self.pendingAllyHeal[meta.pid] or 0) + 1.0
                end
                return ok
            end
        end
    elseif kind == "pudge" then
        local ab, isTrans = findAbilityReady(h, { "wc_reverse_hook", "pudge_meat_hook" })
        if ab and target then
            local cr = getCastRange(ab, 1200)
            local d = dist2D(hPos, target.pos)
            if d <= cr then
                -- Lead target lightly using observed velocity between steps
                local leadX = target.pos.x + (target.vx or 0) * 1.5
                local leadY = target.pos.y + (target.vy or 0) * 1.5
                local aim = clampSafePos(runtime, leadX, leadY, target.pos.z)
                if isTrans or meta.onFlags[1] == 1 then
                    h.wcForceHook = true
                    h.wcForceHookUntil = now + 1.0
                end
                return self:_orderCastPos(h, st, now, ab, aim, "HOOK", target.unit, isTrans or meta.onFlags[1] == 1)
            end
        end
    elseif kind == "juggernaut" then
        local ab, isTrans = findAbilityReady(h, { "wc_dash", "juggernaut_blade_fury" })
        if ab and target then
            if isTrans then
                local cr = getCastRange(ab, 900)
                if dist2D(hPos, target.pos) <= cr then
                    local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
                    return self:_orderCastPos(h, st, now, ab, pt, "DASH", target.unit, true)
                end
            else
                return self:_orderCastNoTarget(h, st, now, ab, "BLADE_FURY", target.unit, meta.onFlags[1] == 1)
            end
        end
    elseif kind == "puck" then
        local ab, isTrans = findAbilityReady(h, { "wc_orb", "puck_illusory_orb" })
        if ab and target then
            local cr = math.min(getCastRange(ab, 1950), 1150)
            if dist2D(hPos, target.pos) <= cr then
                local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
                if self:_orderCastPos(h, st, now, ab, pt, "ORB", target.unit, isTrans or meta.onFlags[1] == 1) then
                    st.orbCastAt = now
                    return true
                end
            end
        end
    elseif kind == "bounty_hunter" then
        local ab, isTrans = findAbilityReady(h, { "wc_toss", "bounty_hunter_shuriken_toss" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 525) then
            return self:_orderCastTarget(h, st, now, ab, target.unit, "TOSS", isTrans or meta.onFlags[1] == 1)
        end
    elseif kind == "lich" then
        local ab, isTrans = findAbilityReady(h, { "wc_snow", "lich_frost_nova" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 600) then
            if isTrans then
                return self:_orderCastPos(h, st, now, ab, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "SNOWBALL", target.unit, true)
            end
            return self:_orderCastTarget(h, st, now, ab, target.unit, "NOVA", meta.onFlags[1] == 1)
        end
    elseif kind == "lycan" then
        local ab, isTrans = findAbilityReady(h, { "wc_lycan_pounce" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 760) then
            return self:_orderCastTarget(h, st, now, ab, target.unit, "POUNCE", isTrans or meta.onFlags[4] == 1)
        end
        local wolves = findAbilityReady(h, { "lycan_summon_wolves" })
        if wolves then
            return self:_orderCastNoTarget(h, st, now, wolves, "WOLVES", target and target.unit or nil, meta.onFlags[2] == 1)
        end
    elseif kind == "techies" then
        -- Note: wc_techies_sticky_bomb is DOTA_ABILITY_BEHAVIOR_PASSIVE in npc_abilities_custom.txt (auto-attack replacement),
        -- so findAbilityReady keeps it aligned while falling through to castable techies_sticky_bomb / techies_land_mines.
        local ab, isTrans = findAbilityReady(h, { "wc_techies_sticky_bomb", "techies_sticky_bomb", "techies_land_mines" })
        if ab and target then
            local cr = getCastRange(ab, 1000)
            local pick = selectBestClusterTarget(hPos, enemies, cr, 250, target)
            if pick then
                return self:_orderCastPos(h, st, now, ab, clampSafePos(runtime, pick.pos.x, pick.pos.y, pick.pos.z), "BOMB", pick.unit, isTrans or meta.onFlags[1] == 1)
            end
        end
    elseif kind == "brewmaster" then
        local ab, isTrans = findAbilityReady(h, { "wc_clap", "brewmaster_thunder_clap" })
        if ab and target and dist2D(hPos, target.pos) <= 420 then
            return self:_orderCastNoTarget(h, st, now, ab, "CLAP", target.unit, isTrans or meta.onFlags[1] == 1)
        end
        local brew = findAbilityReady(h, { "brewmaster_cinder_brew" })
        if brew and target and dist2D(hPos, target.pos) <= getCastRange(brew, 850) then
            return self:_orderCastPos(h, st, now, brew, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "BREW", target.unit, meta.onFlags[2] == 1)
        end
    elseif kind == "chen" then
        local ab, isTrans = findAbilityReady(h, { "wc_pen", "chen_penitence" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 800) then
            return self:_orderCastTarget(h, st, now, ab, target.unit, "PENIT", isTrans or meta.onFlags[1] == 1)
        end
    elseif kind == "earth_spirit" then
        -- Place a Stone Remnant proactively near the target cluster if ready & no nearby remnant exists (throttled >= 2.0s)
        local stoneCaller = ((now - (st.lastStoneAt or -100)) >= 2.0) and findAbilityReady(h, { "earth_spirit_stone_caller" }) or nil
        if stoneCaller and target and dist2D(hPos, target.pos) <= getCastRange(stoneCaller, 1100) then
            local hasNearbyStone = false
            local placed = h._placedStones or {}
            for si = #placed, 1, -1 do
                local stUnit = placed[si]
                if not isAlive(stUnit) then
                    table.remove(placed, si)
                elseif dist2D(getPos(stUnit), target.pos) <= 280 then
                    hasNearbyStone = true
                    break
                end
            end
            if not hasNearbyStone then
                if self:_orderCastPos(h, st, now, stoneCaller, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "STONE", target.unit, false) then
                    st.lastStoneAt = now
                    return true
                end
            end
        end
        local ab, isTrans = findAbilityReady(h, { "wc_rolling", "earth_spirit_rolling_boulder", "earth_spirit_boulder_smash" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 750) then
            local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
            if ab:GetAbilityName() == "earth_spirit_boulder_smash" then
                return self:_orderCastTarget(h, st, now, ab, target.unit, "SMASH", meta.onFlags[1] == 1)
            end
            return self:_orderCastPos(h, st, now, ab, pt, "ROLL", target.unit, isTrans or meta.onFlags[4] == 1)
        end
    elseif kind == "templar_assassin" then
        local meld = findAbilityReady(h, { "templar_assassin_meld" })
        if meld and target and dist2D(hPos, target.pos) <= math.max(300, meta.atkRange + 40) then
            return self:_orderCastNoTarget(h, st, now, meld, "MELD", target.unit, meta.onFlags[2] == 1)
        end
        local trap = findAbilityReady(h, { "templar_assassin_psionic_trap" })
        if trap and target and dist2D(hPos, target.pos) <= getCastRange(trap, 1200) then
            return self:_orderCastPos(h, st, now, trap, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "TRAP", target.unit, meta.onFlags[3] == 1)
        end
    elseif kind == "faceless_void" then
        local tw = findAbilityReady(h, { "faceless_void_time_walk" })
        if tw and target and dist2D(hPos, target.pos) <= getCastRange(tw, 650) then
            return self:_orderCastPos(h, st, now, tw, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "TIMEWLK", target.unit, meta.onFlags[1] == 1)
        end
    elseif kind == "primal_beast" then
        local ab, isTrans = findAbilityReady(h, { "wc_primal_beast_trample", "primal_beast_trample", "primal_beast_onslaught" })
        if ab and target then
            local nm = ab:GetAbilityName()
            if nm == "primal_beast_trample" then
                if dist2D(hPos, target.pos) <= 320 then
                    return self:_orderCastNoTarget(h, st, now, ab, "TRAMPLE", target.unit, meta.onFlags[2] == 1)
                end
            elseif nm == "wc_primal_beast_trample" then
                if dist2D(hPos, target.pos) <= getCastRange(ab, 950) then
                    return self:_orderCastPos(h, st, now, ab, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "PB_RUSH", target.unit, isTrans or meta.onFlags[2] == 1)
                end
            elseif dist2D(hPos, target.pos) <= getCastRange(ab, 950) then
                return self:_orderCastPos(h, st, now, ab, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "PB_RUSH", target.unit, meta.onFlags[1] == 1)
            end
        end
    elseif kind == "batrider" then
        local nap = findAbilityReady(h, { "batrider_sticky_napalm" })
        if nap and target and dist2D(hPos, target.pos) <= getCastRange(nap, 700) then
            return self:_orderCastPos(h, st, now, nap, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "NAPALM", target.unit, meta.onFlags[1] == 1)
        end
    elseif kind == "silencer" then
        local curse = findAbilityReady(h, { "silencer_curse_of_the_silent" })
        if curse and target and dist2D(hPos, target.pos) <= getCastRange(curse, 1000) then
            local pick = selectBestClusterTarget(hPos, enemies, getCastRange(curse, 1000), 425, target) or target
            return self:_orderCastPos(h, st, now, curse, clampSafePos(runtime, pick.pos.x, pick.pos.y, pick.pos.z), "CURSE", pick.unit, meta.onFlags[1] == 1)
        end
    end
    return false
end

function Bridge:_castControlUlt(runtime, h, kind, st, meta)
    local now = meta.now
    local hPos = meta.origin
    local target = meta.prioEnemy or meta.nearestEnemy
    local enemies = meta.enemies

    if kind == "drow_ranger" then
        local ab = findAbilityReady(h, { "drow_ranger_wave_of_silence" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 900) then
            local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
            return self:_orderCastPos(h, st, now, ab, pt, "GUST", target.unit, meta.onFlags[2] == 1)
        end
    elseif kind == "wisp" then
        local ab, isTrans = findAbilityReady(h, { "wc_rotate", "wisp_spirits" })
        if ab then
            return self:_orderCastNoTarget(h, st, now, ab, "SPIRITS", target and target.unit or nil, isTrans or meta.onFlags[2] == 1)
        end
    elseif kind == "pudge" then
        local ab = findAbilityReady(h, { "pudge_dismember" })
        if ab and target then
            local cr = getCastRange(ab, 260)
            local pick = (dist2D(hPos, target.pos) <= cr) and target or (meta.nearestEnemy and dist2D(hPos, meta.nearestEnemy.pos) <= cr and meta.nearestEnemy) or nil
            if pick then
                return self:_orderCastTarget(h, st, now, ab, pick.unit, "DISMEM", meta.onFlags[3] == 1)
            end
        end
    elseif kind == "juggernaut" then
        local ab, isTrans = findAbilityReady(h, { "wc_steps", "juggernaut_omni_slash" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 900) then
            if isTrans then
                local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
                return self:_orderCastPos(h, st, now, ab, pt, "STEPS", target.unit, true)
            else
                return self:_orderCastTarget(h, st, now, ab, target.unit, "OMNI", meta.onFlags[4] == 1)
            end
        end
    elseif kind == "puck" then
        local ab, isTrans = findAbilityReady(h, { "wc_anchor", "puck_dream_coil" })
        if ab and target then
            local cr = getCastRange(ab, 750)
            local pick = selectBestClusterTarget(hPos, enemies, cr, 375, target)
            if pick then
                local pt = clampSafePos(runtime, pick.pos.x, pick.pos.y, pick.pos.z)
                return self:_orderCastPos(h, st, now, ab, pt, "COIL", pick.unit, isTrans or meta.onFlags[4] == 1)
            end
        end
    elseif kind == "sven" then
        local ab = findAbilityReady(h, { "sven_warcry" })
        if ab then
            return self:_orderCastNoTarget(h, st, now, ab, "WARCRY", target and target.unit or nil, meta.onFlags[3] == 1)
        end
    elseif kind == "bounty_hunter" then
        local ab, isTrans = findAbilityReady(h, { "wc_track", "bounty_hunter_track" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 1000) then
            return self:_orderCastTarget(h, st, now, ab, target.unit, "TRACK", isTrans or meta.onFlags[4] == 1)
        end
    elseif kind == "lich" then
        local ab, isTrans = findAbilityReady(h, { "wc_orbit", "lich_chain_frost" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 750) then
            return self:_orderCastTarget(h, st, now, ab, target.unit, "CHFROST", isTrans or meta.onFlags[3] == 1)
        end
    elseif kind == "lycan" then
        local ab = findAbilityReady(h, { "lycan_shapeshift" })
        if ab and target then
            return self:_orderCastNoTarget(h, st, now, ab, "SHAPESH", target.unit, meta.onFlags[4] == 1)
        end
    elseif kind == "techies" then
        local ab, isTrans = findAbilityReady(h, { "wc_techies_suicide", "techies_suicide", "techies_land_mines" })
        if ab and target then
            local cr = getCastRange(ab, 900)
            local pick = selectBestClusterTarget(hPos, enemies, cr, 380, target)
            if pick then
                return self:_orderCastPos(h, st, now, ab, clampSafePos(runtime, pick.pos.x, pick.pos.y, pick.pos.z), "BLAST", pick.unit, isTrans or meta.onFlags[3] == 1)
            end
        end
    elseif kind == "brewmaster" then
        -- Support Package 6 cyclic active R (wc_brew_earth_boulder / fire_fury / storm_tornado / void_pull)
        local cyc, cycTrans = findAbilityReady(h, { "wc_brew_earth_boulder", "wc_brew_fire_fury", "wc_brew_storm_tornado", "wc_brew_void_pull" })
        if cyc and target then
            local nm = cyc:GetAbilityName()
            if nm == "wc_brew_fire_fury" then
                return self:_orderCastNoTarget(h, st, now, cyc, "BREW_FIRE", target.unit, true)
            elseif dist2D(hPos, target.pos) <= getCastRange(cyc, 850) then
                return self:_orderCastPos(h, st, now, cyc, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "BREW_CYC", target.unit, true)
            end
        end
        local ab = findAbilityReady(h, { "brewmaster_primal_split" })
        if ab and target and (ab.IsActivated == nil or ab:IsActivated()) then
            return self:_orderCastNoTarget(h, st, now, ab, "SPLIT", target.unit, meta.onFlags[4] == 1)
        end
        local brew = findAbilityReady(h, { "brewmaster_cinder_brew" })
        if brew and target and dist2D(hPos, target.pos) <= getCastRange(brew, 850) then
            return self:_orderCastPos(h, st, now, brew, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "BREW", target.unit, meta.onFlags[2] == 1)
        end
    elseif kind == "chen" then
        local ab = findAbilityReady(h, { "chen_hand_of_god" })
        if ab and (meta.hpPct < 0.85 or (meta.lowAlly and meta.lowAlly.hpPct < 0.80)) then
            local ok = self:_orderCastNoTarget(h, st, now, ab, "HANDGOD", meta.lowAlly and meta.lowAlly.unit or nil, false)
            if ok then
                self.ep.allyHealsOrPeels = self.ep.allyHealsOrPeels + 1
                self.pendingAllyHeal[meta.pid] = (self.pendingAllyHeal[meta.pid] or 0) + 1.2
            end
            return ok
        end
    elseif kind == "earth_spirit" then
        local mag = findAbilityReady(h, { "earth_spirit_magnetize" })
        if mag and target and dist2D(hPos, target.pos) <= 360 then
            return self:_orderCastNoTarget(h, st, now, mag, "MAGNET", target.unit, false)
        end
        local grip, isTrans = findAbilityReady(h, { "wc_gripstone", "earth_spirit_geomagnetic_grip" })
        if grip and target and dist2D(hPos, target.pos) <= getCastRange(grip, 1000) then
            return self:_orderCastPos(h, st, now, grip, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "GRIP", target.unit, isTrans or meta.onFlags[3] == 1)
        end
    elseif kind == "templar_assassin" then
        local trap = findAbilityReady(h, { "templar_assassin_psionic_trap" })
        if trap and target and dist2D(hPos, target.pos) <= getCastRange(trap, 1200) then
            return self:_orderCastPos(h, st, now, trap, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "PSITRAP", target.unit, meta.onFlags[3] == 1)
        end
    elseif kind == "faceless_void" then
        local ab, isTrans = findAbilityReady(h, { "wc_zone", "faceless_void_chronosphere" })
        if ab and target then
            local cr = getCastRange(ab, 550)
            local pick = selectBestClusterTarget(hPos, enemies, cr, 450, target)
            if pick then
                return self:_orderCastPos(h, st, now, ab, clampSafePos(runtime, pick.pos.x, pick.pos.y, pick.pos.z), "CHRONO", pick.unit, isTrans or meta.onFlags[3] == 1)
            end
        end
    elseif kind == "primal_beast" then
        local pulv, isTrans = findAbilityReady(h, { "wc_primal_beast_pulverize", "primal_beast_pulverize" })
        if pulv and target and dist2D(hPos, target.pos) <= getCastRange(pulv, 220) then
            return self:_orderCastTarget(h, st, now, pulv, target.unit, "PULVER", isTrans or meta.onFlags[4] == 1)
        end
        local rock, rTrans = findAbilityReady(h, { "wc_primal_beast_rock_throw", "primal_beast_rock_throw" })
        if rock and target and dist2D(hPos, target.pos) <= getCastRange(rock, 1200) then
            return self:_orderCastPos(h, st, now, rock, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "ROCK", target.unit, rTrans or meta.onFlags[3] == 1)
        end
    elseif kind == "batrider" then
        local rel = findAbilityReady(h, { "wc_lasso_release" })
        if rel then
            return self:_orderCastNoTarget(h, st, now, rel, "LASSO_REL", target and target.unit or nil, true)
        end
        local lasso = findAbilityReady(h, { "batrider_flaming_lasso" })
        if lasso and target and dist2D(hPos, target.pos) <= getCastRange(lasso, 240) then
            return self:_orderCastTarget(h, st, now, lasso, target.unit, "LASSO", meta.onFlags[4] == 1)
        end
        local air, isTrans = findAbilityReady(h, { "wc_airraid", "batrider_flamebreak" })
        if air and target then
            if isTrans then
                return self:_orderCastNoTarget(h, st, now, air, "AIRRAID", target.unit, true)
            elseif dist2D(hPos, target.pos) <= getCastRange(air, 1200) then
                return self:_orderCastPos(h, st, now, air, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "FLMBK", target.unit, meta.onFlags[2] == 1)
            end
        end
    elseif kind == "silencer" then
        local gs = findAbilityReady(h, { "silencer_global_silence" })
        if gs and target then
            return self:_orderCastNoTarget(h, st, now, gs, "GLOBAL", target.unit, meta.onFlags[4] == 1)
        end
    end
    return false
end

-- Evaluate whether Puck should tactically recast Illusory Orb -> Ethereal Jaunt right now.
-- Returns: shouldJaunt (bool), reason (string), orbPos (table|nil), jauntAb (ability|nil)
function Bridge:evaluatePuckJaunt(runtime, pid, h, meta)
    local now = meta.now or ((GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0)
    local st = self:_heroState(pid)
    if (now - (st.lastJauntAt or -100)) < 0.9 then
        return false, "jaunt_hysteresis", nil, nil
    end
    local orbPos, orbObj, isWcOrb = getActivePuckOrb(runtime, pid, h, now)
    if not orbPos or not orbObj then
        return false, "no_active_orb", nil, nil
    end
    local jauntNames = isWcOrb and { "wc_jaunt", "puck_ethereal_jaunt" } or { "puck_ethereal_jaunt", "wc_jaunt" }
    local jauntAb = findAbilityReady(h, jauntNames)
    if not jauntAb then
        return false, "jaunt_not_ready", orbPos, nil
    end
    local disp = dist2D(meta.origin, orbPos)
    if disp < 240.0 then
        return false, "orb_too_close", orbPos, jauntAb
    end
    -- HARD HAZARD GUARD: never Jaunt into a hostile enemy/boss AoE hazard!
    local hazards = meta.hazards or self:_getHazards(runtime, nil)
    if isPosInsideHostileHazard(orbPos, hazards, h, 45.0) then
        return false, "hazard_at_orb", orbPos, jauntAb
    end
    local nearCntAtOrb = countEnemiesNear(meta.enemies or {}, orbPos, 220.0)
    if (meta.hazardProx or 0) >= 0.35 then
        return true, "escape_hazard", orbPos, jauntAb
    end
    local nearest = meta.nearestEnemy
    if meta.hpPct < 0.62 and nearest then
        local curThreatDist = dist2D(meta.origin, nearest.pos)
        local orbThreatDist = dist2D(orbPos, nearest.pos)
        if orbThreatDist >= curThreatDist + 180.0 then
            return true, "escape_burst", orbPos, jauntAb
        end
    end
    if disp >= 300.0 and nearCntAtOrb <= 2 then
        if nearest and dist2D(meta.origin, nearest.pos) <= 280.0 and dist2D(orbPos, nearest.pos) >= 340.0 then
            return true, "kite_reposition", orbPos, jauntAb
        end
        local prio = meta.prioEnemy
        if prio and dist2D(meta.origin, prio.pos) > 580.0 and dist2D(orbPos, prio.pos) <= 580.0 and dist2D(orbPos, prio.pos) >= 220.0 then
            return true, "flank_reposition", orbPos, jauntAb
        end
        if (orbObj.finish - now) <= 0.70 and disp >= 320.0 then
            return true, "safe_end_of_flight", orbPos, jauntAb
        end
    end
    return false, "hold_jaunt", orbPos, jauntAb
end

-- Tactical active/consumable item execution (strictly situational; no spam / no raw-cast reward).
function Bridge:tryUseTacticalItem(runtime, h, pid, st, meta)
    local now = meta.now
    if (now - (st.lastItemAt or -100)) < 0.6 then return false end
    if not isAlive(h) or isSilencedOrCC(h) then return false end
    local hPos = meta.origin
    local maxMana = math.max(1, (h.GetMaxMana and h:GetMaxMana()) or 1)
    local manaPct = clamp(((h.GetMana and h:GetMana()) or 0) / maxMana, 0.0, 1.0)
    local nearCnt = countEnemiesNear(meta.enemies or {}, hPos, 500)
    local arch = Bridge.HERO_ARCHETYPE[meta.kind] or Bridge.HERO_ARCHETYPE.sven
    local target = meta.prioEnemy or meta.nearestEnemy

    local function castNoTgt(it, tag)
        st.lastItemAt = now
        return self:_orderCastNoTarget(h, st, now, it, "ITEM:" .. tag, target and target.unit or nil, false)
    end
    local function castTgt(it, tgtUnit, tag)
        st.lastItemAt = now
        return self:_orderCastTarget(h, st, now, it, tgtUnit, "ITEM:" .. tag, false)
    end
    local function castPos(it, posVec, tag)
        st.lastItemAt = now
        return self:_orderCastPos(h, st, now, it, posVec, "ITEM:" .. tag, target and target.unit or nil, false)
    end

    -- 1. Defensive / Survival
    if (meta.hazardProx or 0) >= 0.65 or (meta.hpPct < 0.55 and nearCnt >= 2) then
        local bkb = findCastableItem(h, "item_black_king_bar")
        if bkb then return castNoTgt(bkb, "bkb") end
    end
    local wand = findCastableItem(h, "item_magic_wand")
    if wand and (wand.GetCurrentCharges and wand:GetCurrentCharges() >= 5) and (meta.hpPct < 0.58 or manaPct < 0.35) then
        return castNoTgt(wand, "magic_wand")
    end
    if meta.hpPct < 0.48 then
        local hpPot = findCastableItem(h, "item_dark_carnival_health_potion")
        if hpPot then return castNoTgt(hpPot, "hp_potion") end
    end
    if manaPct < 0.30 then
        local mpPot = findCastableItem(h, "item_dark_carnival_mana_potion")
        if mpPot then return castNoTgt(mpPot, "mana_potion") end
    end
    if meta.hpPct < 0.72 or (meta.lowAlly and meta.lowAlly.hpPct < 0.70 and dist2D(hPos, meta.lowAlly.pos) <= 1200) then
        local mek = findCastableItem(h, "item_mekansm")
        if mek then return castNoTgt(mek, "mekansm") end
    end
    if meta.hpPct < 0.58 or (meta.lowAlly and meta.lowAlly.hpPct < 0.50 and dist2D(hPos, meta.lowAlly.pos) <= 600) then
        local glim = findCastableItem(h, "item_glimmer_cape")
        if glim then
            local dst = (meta.lowAlly and meta.lowAlly.hpPct < meta.hpPct and dist2D(hPos, meta.lowAlly.pos) <= 600) and meta.lowAlly.unit or h
            return castTgt(glim, dst, "glimmer_cape")
        end
    end
    if meta.hpPct < 0.48 and meta.nearEnemyDist <= 300 then
        local ghost = findCastableItem(h, "item_ghost")
        if ghost then return castNoTgt(ghost, "ghost") end
    end
    if (meta.hazardProx or 0) >= 0.65 or (meta.hpPct < 0.50 and meta.nearEnemyDist <= 280) then
        local fs = findCastableItem(h, "item_force_staff")
        if fs then return castTgt(fs, h, "force_staff") end
    end
    if meta.hpPct < 0.55 and meta.nearEnemyDist >= 380 and not (h.HasModifier and h:HasModifier("modifier_flask_healing")) then
        local flask = findCastableItem(h, "item_flask")
        if flask then return castTgt(flask, h, "flask") end
    end
    if manaPct < 0.40 and meta.nearEnemyDist >= 380 and not (h.HasModifier and h:HasModifier("modifier_clarity_potion")) then
        local clar = findCastableItem(h, "item_clarity")
        if clar then return castTgt(clar, h, "clarity") end
    end

    -- 2. Offensive / Mobility
    if countEnemiesNear(meta.enemies or {}, hPos, 750) >= 2 then
        local shiva = findCastableItem(h, "item_shivas_guard")
        if shiva then return castNoTgt(shiva, "shivas") end
    end
    if target and not target.isBoss then
        if dist2D(hPos, target.pos) <= 900 then
            local orchid = findCastableItem(h, "item_orchid")
            if orchid then return castTgt(orchid, target.unit, "orchid") end
        end
        if dist2D(hPos, target.pos) <= 1100 then
            local atos = findCastableItem(h, "item_rod_of_atos")
            if atos then return castTgt(atos, target.unit, "atos") end
        end
    end
    if target and (meta.nearEnemyDist > (meta.atkRange + 140) or (arch.ranged and meta.nearEnemyDist < 260)) then
        local pb = findCastableItem(h, "item_phase_boots")
        if pb then return castNoTgt(pb, "phase_boots") end
    end
    if target and arch.melee and (now >= (h._lastBlinkLockAt or 0)) then
        local td = dist2D(hPos, target.pos)
        if td >= 450 and td <= 1150 then
            local blink = findCastableItem(h, "item_blink")
            if blink then
                local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
                if not isPosInsideHostileHazard({ x = pt.x, y = pt.y }, meta.hazards, h, 40) then
                    return castPos(blink, pt, "blink")
                end
            end
        end
    end
    return false
end

-- Micro-control allied summons (Chen tamed flock & Lycan wolves) cleanly via real ExecuteOrderFromTable orders.
function Bridge:microSummons(runtime, h, pid, st, meta)
    local now = meta.now
    if (now - (st.lastSummonMicroAt or -100)) < 0.45 then return 0 end
    if #meta.enemies == 0 then return 0 end
    local orders = 0
    local peelTgt = (meta.lowAlly and meta.lowAlly.hpPct < 0.70) and self:_findBestAttackerOnAlly(meta.lowAlly, meta.enemies) or nil
    local focusTgt = peelTgt or meta.prioEnemy or meta.nearestEnemy
    if not focusTgt or not isAlive(focusTgt.unit) then return 0 end

    if meta.kind == "chen" then
        local m = inspectGiftMod(runtime, pid, h)
        local flockUnits = {}
        local seen = {}
        if m and type(m.flock) == "table" then
            for u in pairs(m.flock) do
                if isAlive(u) and not seen[u] then seen[u] = true; flockUnits[#flockUnits + 1] = u end
            end
        end
        if type(h._chenSummons) == "table" then
            for i = 1, #h._chenSummons do
                local u = h._chenSummons[i]
                if isAlive(u) and not seen[u] then seen[u] = true; flockUnits[#flockUnits + 1] = u end
            end
        end
        table.sort(flockUnits, function(a, b) return ((a.entindex and a:entindex()) or 0) < ((b.entindex and b:entindex()) or 0) end)
        for i = 1, #flockUnits do
            local su = flockUnits[i]
            if ExecuteOrderFromTable then
                local ok = ExecuteOrderFromTable({
                    OrderType = DOTA_UNIT_ORDER_ATTACK_TARGET or 4,
                    Units = { ["0"] = su:entindex() },
                    TargetIndex = focusTgt.unit:entindex(),
                    Issuer = pid,
                })
                if ok then orders = orders + 1 end
            end
        end
    elseif meta.kind == "lycan" then
        local wolves = {}
        local seen = {}
        if type(h._lycanWolves) == "table" then
            for i = 1, #h._lycanWolves do
                local u = h._lycanWolves[i]
                if isAlive(u) and not seen[u] then seen[u] = true; wolves[#wolves + 1] = u end
            end
        end
        if runtime and runtime.adapter and runtime.adapter.getUnits then
            local allU = runtime.adapter.getUnits() or {}
            local heroTeam = (h.GetTeamNumber and h:GetTeamNumber()) or 2
            for i = 1, #allU do
                local u = allU[i]
                if isAlive(u) and not seen[u] and u.GetTeamNumber and u:GetTeamNumber() == heroTeam
                    and u.GetPlayerOwnerID and u:GetPlayerOwnerID() == pid then
                    local nm = (u.GetUnitName and u:GetUnitName()) or ""
                    if nm:find("lycan_wolf", 1, true) or nm:find("spirit_wolf", 1, true) then
                        seen[u] = true
                        wolves[#wolves + 1] = u
                    end
                end
            end
        end
        table.sort(wolves, function(a, b) return ((a.entindex and a:entindex()) or 0) < ((b.entindex and b:entindex()) or 0) end)
        for i = 1, #wolves do
            local w = wolves[i]
            local tgtObj = (i % 2 == 0 and meta.prioEnemy and isAlive(meta.prioEnemy.unit)) and meta.prioEnemy or focusTgt
            if ExecuteOrderFromTable then
                local ok = ExecuteOrderFromTable({
                    OrderType = DOTA_UNIT_ORDER_ATTACK_TARGET or 4,
                    Units = { ["0"] = w:entindex() },
                    TargetIndex = tgtObj.unit:entindex(),
                    Issuer = pid,
                })
                if ok then orders = orders + 1 end
            end
        end
    end
    if orders > 0 then st.lastSummonMicroAt = now end
    return orders
end

function Bridge:_castUtilityDefense(runtime, h, kind, st, meta)
    local now = meta.now
    local hPos = meta.origin
    local target = meta.nearestEnemy or meta.prioEnemy

    if kind == "wisp" then
        -- Toggle Spirits In/Out dynamically based on enemy range
        if meta.nearestEnemy then
            local m = inspectGiftMod(runtime, meta.pid, h)
            local spiritsOn = (m and m.rad ~= nil) or (h._nativeSpiritsActiveUntil and meta.now < h._nativeSpiritsActiveUntil)
            if spiritsOn then
                if meta.nearEnemyDist <= 400 then
                    local sIn = findAbilityReady(h, { "wc_inward", "wisp_spirits_in" })
                    if sIn and (not sIn.GetToggleState or not sIn:GetToggleState()) then
                        return self:_orderCastNoTarget(h, st, now, sIn, "SPIRITS_IN", meta.nearestEnemy.unit, sIn:GetAbilityName() == "wc_inward")
                    end
                elseif meta.nearEnemyDist >= 480 then
                    local sOut = findAbilityReady(h, { "wc_outward", "wisp_spirits_out" })
                    if sOut and (not sOut.GetToggleState or not sOut:GetToggleState()) then
                        return self:_orderCastNoTarget(h, st, now, sOut, "SPIRITS_OUT", meta.nearestEnemy.unit, sOut:GetAbilityName() == "wc_outward")
                    end
                end
            end
        end
        local oc = findAbilityReady(h, { "wisp_overcharge" })
        if oc then
            local ok = self:_orderCastNoTarget(h, st, now, oc, "OVERCHG", meta.lowAlly and meta.lowAlly.unit or nil, meta.onFlags[3] == 1)
            if ok then
                self.ep.allyHealsOrPeels = self.ep.allyHealsOrPeels + 1
                self.pendingAllyHeal[meta.pid] = (self.pendingAllyHeal[meta.pid] or 0) + 0.6
            end
            return ok
        end
        local mv, isTrans = findAbilityReady(h, { "wc_move", "wisp_relocate" })
        if mv and meta.lowAlly and (meta.hpPct < 0.55 or meta.lowAlly.hpPct < 0.45) then
            local dst = clampSafePos(runtime, meta.teamCentroid.x + 120, meta.teamCentroid.y + 120, hPos.z)
            return self:_orderCastPos(h, st, now, mv, dst, "PORTAL", meta.lowAlly.unit, isTrans or meta.onFlags[4] == 1)
        end
    elseif kind == "drow_ranger" then
        -- Enable frost arrows autocast if present, and cast multishot slide or kite back if crowded
        local fa = h.FindAbilityByName and h:FindAbilityByName("drow_ranger_frost_arrows")
        if fa and fa.GetAutoCastState and fa.ToggleAutoCast and not fa:GetAutoCastState() and (fa.GetLevel and fa:GetLevel() > 0) then
            pcall(fa.ToggleAutoCast, fa)
        end
        local slide, isTrans = findAbilityReady(h, { "wc_drow_slide_multishot" })
        if slide and target and dist2D(hPos, target.pos) <= 450 then
            local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
            updateDrowAimTarget(h, pt, now)
            return self:_orderCastPos(h, st, now, slide, pt, "SLIDE_MS", target.unit, isTrans)
        end
        local gust = findAbilityReady(h, { "drow_ranger_wave_of_silence" })
        if gust and target and dist2D(hPos, target.pos) <= 480 then
            local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
            return self:_orderCastPos(h, st, now, gust, pt, "GUST_DEF", target.unit, meta.onFlags[2] == 1)
        end
    elseif kind == "pudge" then
        local rot = findAbilityReady(h, { "pudge_rot" })
        if rot then
            local gift2 = (meta.onFlags[2] == 1)
            local rotOn = (rot.GetToggleState and rot:GetToggleState()) == true
            local nearCnt = countEnemiesNear(meta.enemies, hPos, 320)
            if gift2 then
                if (not rotOn) and (nearCnt >= 1 or meta.hazardProx > 0.3) and meta.hpPct > 0.30 then
                    return self:_orderCastToggle(h, st, now, rot, "GAS_PUSH", target and target.unit or nil, true)
                elseif rotOn and (nearCnt == 0 and meta.hazardProx <= 0.1 or meta.hpPct < 0.22) then
                    return self:_orderCastToggle(h, st, now, rot, "ROT_OFF", target and target.unit or nil, true)
                end
            elseif (not rotOn and nearCnt >= 1 and meta.hpPct > 0.38) or (rotOn and (nearCnt == 0 or meta.hpPct < 0.28)) then
                return self:_orderCastToggle(h, st, now, rot, rotOn and "ROT_OFF" or "ROT_ON", target and target.unit or nil, false)
            end
        end
        local fh = findAbilityReady(h, { "pudge_flesh_heap" })
        if fh then
            return self:_orderCastNoTarget(h, st, now, fh, "FLESH_HP", target and target.unit or nil, false)
        end
    elseif kind == "juggernaut" then
        local dance, isTrans = findAbilityReady(h, { "wc_dance" })
        if dance then
            return self:_orderCastNoTarget(h, st, now, dance, "DANCE", target and target.unit or nil, isTrans)
        end
        local ward = findAbilityReady(h, { "juggernaut_healing_ward" })
        if ward and (meta.hpPct < 0.80 or (meta.lowAlly and meta.lowAlly.hpPct < 0.75)) then
            local pt = clampSafePos(runtime, meta.teamCentroid.x, meta.teamCentroid.y, hPos.z)
            local ok = self:_orderCastPos(h, st, now, ward, pt, "WARD", meta.lowAlly and meta.lowAlly.unit or nil, meta.onFlags[3] == 1)
            if ok then
                self.ep.allyHealsOrPeels = self.ep.allyHealsOrPeels + 1
                self.pendingAllyHeal[meta.pid] = (self.pendingAllyHeal[meta.pid] or 0) + 0.8
            end
            return ok
        end
    elseif kind == "puck" then
        -- Tactical Jaunt BEFORE Phase Shift when orb is safe & advantageous (and strictly holds Jaunt if orb is inside a hazard!)
        local doJaunt, jReason, _, jauntAb = self:evaluatePuckJaunt(runtime, meta.pid, h, meta)
        if doJaunt and jauntAb then
            st.orbCastAt = -100
            st.lastJauntAt = now
            return self:_orderCastNoTarget(h, st, now, jauntAb, "JAUNT:" .. tostring(jReason), target and target.unit or nil, jauntAb:GetAbilityName() == "wc_jaunt")
        end
        local phase, isTrans = findAbilityReady(h, { "wc_phase", "puck_phase_shift" })
        if phase then
            return self:_orderCastNoTarget(h, st, now, phase, "PHASE", target and target.unit or nil, isTrans or meta.onFlags[3] == 1)
        end
        local rift = findAbilityReady(h, { "puck_waning_rift" })
        if rift and target and dist2D(hPos, target.pos) <= 450 then
            local pt = clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z)
            return self:_orderCastPos(h, st, now, rift, pt, "RIFT", target.unit, meta.onFlags[2] == 1)
        end
    elseif kind == "sven" then
        local gs = findAbilityReady(h, { "sven_gods_strength" })
        if gs and target then
            return self:_orderCastNoTarget(h, st, now, gs, "GODSTR", target.unit, meta.onFlags[4] == 1)
        end
        local wc = findAbilityReady(h, { "sven_warcry" })
        if wc then
            return self:_orderCastNoTarget(h, st, now, wc, "WARCRY", target and target.unit or nil, meta.onFlags[3] == 1)
        end
    elseif kind == "bounty_hunter" then
        local ww = findAbilityReady(h, { "bounty_hunter_wind_walk" })
        if ww then
            return self:_orderCastNoTarget(h, st, now, ww, "SHADOW", target and target.unit or nil, meta.onFlags[3] == 1)
        end
        local jin = findAbilityReady(h, { "bounty_hunter_jinada" })
        if jin and target and dist2D(hPos, target.pos) <= 220 then
            return self:_orderCastTarget(h, st, now, jin, target.unit, "JINADA", meta.onFlags[2] == 1)
        end
    elseif kind == "lich" then
        local fs = findAbilityReady(h, { "lich_frost_shield" })
        if fs then
            local ally = (meta.lowAlly and dist2D(hPos, meta.lowAlly.pos) <= getCastRange(fs, 800)) and meta.lowAlly.unit or h
            local ok = self:_orderCastTarget(h, st, now, fs, ally, "FSHIELD", meta.onFlags[2] == 1)
            if ok and ally ~= h then
                self.ep.allyHealsOrPeels = self.ep.allyHealsOrPeels + 1
                self.pendingAllyHeal[meta.pid] = (self.pendingAllyHeal[meta.pid] or 0) + 0.7
            end
            return ok
        end
        local gaze = findAbilityReady(h, { "lich_sinister_gaze" })
        if gaze and target and dist2D(hPos, target.pos) <= getCastRange(gaze, 600) then
            return self:_orderCastTarget(h, st, now, gaze, target.unit, "GAZE", false)
        end
    elseif kind == "lycan" then
        local howl = findAbilityReady(h, { "lycan_howl" })
        if howl then
            return self:_orderCastNoTarget(h, st, now, howl, "HOWL", target and target.unit or nil, meta.onFlags[1] == 1)
        end
        local wolves = findAbilityReady(h, { "lycan_summon_wolves" })
        if wolves then
            return self:_orderCastNoTarget(h, st, now, wolves, "WOLVES", target and target.unit or nil, meta.onFlags[2] == 1)
        end
    elseif kind == "techies" then
        local tz, isTrans = findAbilityReady(h, { "wc_techies_reactive_tazer", "techies_reactive_tazer" })
        if tz and target then
            if isTrans then
                local cr = getCastRange(tz, 600)
                local ally = (meta.lowAlly and dist2D(hPos, meta.lowAlly.pos) <= cr) and meta.lowAlly.unit or h
                return self:_orderCastTarget(h, st, now, tz, ally, "TAZER", true)
            elseif dist2D(hPos, target.pos) <= 420 then
                return self:_orderCastNoTarget(h, st, now, tz, "TAZER", target.unit, meta.onFlags[2] == 1)
            end
        end
    elseif kind == "brewmaster" then
        local brew = findAbilityReady(h, { "brewmaster_cinder_brew" })
        if brew and target and dist2D(hPos, target.pos) <= getCastRange(brew, 850) then
            return self:_orderCastPos(h, st, now, brew, clampSafePos(runtime, target.pos.x, target.pos.y, target.pos.z), "BREW", target.unit, meta.onFlags[2] == 1)
        end
        local brawler = findAbilityReady(h, { "brewmaster_drunken_brawler" })
        if brawler then
            local curStance = h._brewStance or 1
            local wantStance = (meta.hpPct < 0.60) and 1 or ((meta.nearEnemyDist > 260) and 2 or 3)
            if curStance ~= wantStance then
                return self:_orderCastNoTarget(h, st, now, brawler, "STANCE", target and target.unit or nil, meta.onFlags[3] == 1)
            end
        end
    elseif kind == "chen" then
        local fav, isTrans = findAbilityReady(h, { "wc_favor", "chen_divine_favor" })
        if fav then
            local ally = (meta.lowAlly and dist2D(hPos, meta.lowAlly.pos) <= getCastRange(fav, 800)) and meta.lowAlly.unit or h
            local ok = self:_orderCastTarget(h, st, now, fav, ally, "FAVOR", isTrans or meta.onFlags[3] == 1)
            if ok then
                self.ep.allyHealsOrPeels = self.ep.allyHealsOrPeels + 1
                self.pendingAllyHeal[meta.pid] = (self.pendingAllyHeal[meta.pid] or 0) + 0.8
            end
            return ok
        end
        -- Strictly target ONLY valid tameable small/medium creeps (BossImmunity.isTameableByChen fail-closed!)
        local tame, tTrans = findAbilityReady(h, { "wc_tame", "chen_holy_persuasion" })
        if tame then
            local cr = getCastRange(tame, 600)
            for i = 1, #(meta.enemies or {}) do
                local e = meta.enemies[i]
                if dist2D(hPos, e.pos) <= cr and isChenTameableEnemy(runtime, e.unit) then
                    return self:_orderCastTarget(h, st, now, tame, e.unit, "TAME", tTrans or meta.onFlags[2] == 1)
                end
            end
        end
    elseif kind == "earth_spirit" then
        local smash = findAbilityReady(h, { "earth_spirit_boulder_smash" })
        if smash and target and dist2D(hPos, target.pos) <= getCastRange(smash, 300) then
            return self:_orderCastTarget(h, st, now, smash, target.unit, "SMASH", meta.onFlags[1] == 1)
        end
    elseif kind == "templar_assassin" then
        local ref = findAbilityReady(h, { "templar_assassin_refraction" })
        if ref then
            return self:_orderCastNoTarget(h, st, now, ref, "REFRACT", target and target.unit or nil, meta.onFlags[1] == 1)
        end
    elseif kind == "faceless_void" then
        local dil, isTrans = findAbilityReady(h, { "wc_dilate", "faceless_void_time_dilation" })
        if dil and target and dist2D(hPos, target.pos) <= 775 then
            return self:_orderCastNoTarget(h, st, now, dil, "DILATE", target.unit, isTrans)
        end
    elseif kind == "primal_beast" then
        local up = findAbilityReady(h, { "primal_beast_uproar" })
        if up then
            return self:_orderCastNoTarget(h, st, now, up, "UPROAR", target and target.unit or nil, false)
        end
    elseif kind == "batrider" then
        local ff, isTrans = findAbilityReady(h, { "wc_fire", "batrider_firefly" })
        if ff then
            if ff.IsToggle and ff:IsToggle() then
                local on = (ff.GetToggleState and ff:GetToggleState()) == true
                if (not on and meta.hpPct > 0.45 and target ~= nil) or (on and (meta.hpPct < 0.30 or target == nil)) then
                    return self:_orderCastToggle(h, st, now, ff, on and "FIRE_OFF" or "FIRE_ON", target and target.unit or nil, isTrans or meta.onFlags[3] == 1)
                end
            else
                return self:_orderCastNoTarget(h, st, now, ff, "FIREFLY", target and target.unit or nil, isTrans or meta.onFlags[3] == 1)
            end
        end
    elseif kind == "silencer" then
        local lw = findAbilityReady(h, { "silencer_last_word" })
        if lw and target and dist2D(hPos, target.pos) <= getCastRange(lw, 900) then
            return self:_orderCastTarget(h, st, now, lw, target.unit, "LASTWRD", meta.onFlags[3] == 1)
        end
        local vow, isTrans = findAbilityReady(h, { "wc_vow" })
        if vow and vow.IsToggle and vow:IsToggle() then
            local on = (vow.GetToggleState and vow:GetToggleState()) == true
            if (not on and target ~= nil) then
                return self:_orderCastToggle(h, st, now, vow, "VOW_ON", target.unit, isTrans or meta.onFlags[2] == 1)
            end
        end
    end
    return false
end

-- Build strict 10-element legality mask (1=legal, 0=masked) so spell actions cannot dominate via fallbacks.
function Bridge:_canCastPrimary(runtime, h, kind, meta)
    local hPos = meta.origin
    local target = meta.prioEnemy or meta.nearestEnemy
    if kind == "sven" then
        local ab = findAbilityReady(h, { "wc_sven_storm_bolt", "sven_storm_bolt" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 600)
    elseif kind == "drow_ranger" then
        local ab = findAbilityReady(h, { "wc_drow_slide_multishot", "drow_ranger_multishot" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 850) + 250 then return true end
        local frost = findAbilityReady(h, { "drow_ranger_frost_arrows" })
        return frost ~= nil and target ~= nil and dist2D(hPos, target.pos) <= math.max(meta.atkRange + 40, getCastRange(frost, 625))
    elseif kind == "wisp" then
        local ab = findAbilityReady(h, { "wc_link", "wisp_tether" })
        if not ab then return false end
        local m = runtime and runtime.heroGifts and runtime.heroGifts[meta.pid]
        local links = (m and m.links) or nil
        local cr = getCastRange(ab, 1200)
        for i = 1, #(meta.allies or {}) do
            local a = meta.allies[i]
            if a.pid ~= meta.pid and dist2D(hPos, a.pos) <= cr then
                if ab:GetAbilityName() ~= "wc_link" or (not links or not links[a.unit]) then return true end
            end
        end
        return false
    elseif kind == "pudge" then
        local ab = findAbilityReady(h, { "wc_reverse_hook", "pudge_meat_hook" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 1200)
    elseif kind == "juggernaut" then
        local ab, isTrans = findAbilityReady(h, { "wc_dash", "juggernaut_blade_fury" })
        if not ab or not target then return false end
        if isTrans then return dist2D(hPos, target.pos) <= getCastRange(ab, 900) end
        return dist2D(hPos, target.pos) <= 420
    elseif kind == "puck" then
        local ab = findAbilityReady(h, { "wc_orb", "puck_illusory_orb" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= math.min(getCastRange(ab, 1950), 1150)
    elseif kind == "bounty_hunter" then
        local ab = findAbilityReady(h, { "wc_toss", "bounty_hunter_shuriken_toss" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 525)
    elseif kind == "lich" then
        local ab = findAbilityReady(h, { "wc_snow", "lich_frost_nova" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 600)
    elseif kind == "lycan" then
        local ab = findAbilityReady(h, { "wc_lycan_pounce" })
        if ab and target and dist2D(hPos, target.pos) <= getCastRange(ab, 760) then return true end
        return findAbilityReady(h, { "lycan_summon_wolves" }) ~= nil and target ~= nil
    elseif kind == "techies" then
        local ab = findAbilityReady(h, { "wc_techies_sticky_bomb", "techies_sticky_bomb", "techies_land_mines" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 1000)
    elseif kind == "brewmaster" then
        local ab = findAbilityReady(h, { "wc_clap", "brewmaster_thunder_clap" })
        if ab and target and dist2D(hPos, target.pos) <= 420 then return true end
        local brew = findAbilityReady(h, { "brewmaster_cinder_brew" })
        return brew ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(brew, 850)
    elseif kind == "chen" then
        local ab = findAbilityReady(h, { "wc_pen", "chen_penitence" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 800)
    elseif kind == "earth_spirit" then
        if findAbilityReady(h, { "earth_spirit_stone_caller" }) ~= nil and target and dist2D(hPos, target.pos) <= 1100 then return true end
        local ab = findAbilityReady(h, { "wc_rolling", "earth_spirit_rolling_boulder", "earth_spirit_boulder_smash" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 750)
    elseif kind == "templar_assassin" then
        local meld = findAbilityReady(h, { "templar_assassin_meld" })
        if meld and target and dist2D(hPos, target.pos) <= math.max(300, meta.atkRange + 40) then return true end
        local trap = findAbilityReady(h, { "templar_assassin_psionic_trap" })
        return trap ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(trap, 1200)
    elseif kind == "faceless_void" then
        local tw = findAbilityReady(h, { "faceless_void_time_walk" })
        return tw ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(tw, 650)
    elseif kind == "primal_beast" then
        local ab = findAbilityReady(h, { "wc_primal_beast_trample", "primal_beast_trample", "primal_beast_onslaught" })
        if not ab or not target then return false end
        if ab:GetAbilityName() == "primal_beast_trample" then return dist2D(hPos, target.pos) <= 320 end
        return dist2D(hPos, target.pos) <= getCastRange(ab, 950)
    elseif kind == "batrider" then
        local nap = findAbilityReady(h, { "batrider_sticky_napalm" })
        return nap ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(nap, 700)
    elseif kind == "silencer" then
        local curse = findAbilityReady(h, { "silencer_curse_of_the_silent" })
        return curse ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(curse, 1000)
    end
    return false
end

function Bridge:_canCastControlUlt(runtime, h, kind, meta)
    local hPos = meta.origin
    local target = meta.prioEnemy or meta.nearestEnemy
    if kind == "drow_ranger" then
        local ab = findAbilityReady(h, { "drow_ranger_wave_of_silence" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 900)
    elseif kind == "wisp" then
        local ab = findAbilityReady(h, { "wc_rotate", "wisp_spirits" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= 900
    elseif kind == "pudge" then
        local ab = findAbilityReady(h, { "pudge_dismember" })
        return ab ~= nil and meta.nearestEnemy ~= nil and dist2D(hPos, meta.nearestEnemy.pos) <= getCastRange(ab, 260)
    elseif kind == "juggernaut" then
        local ab = findAbilityReady(h, { "wc_steps", "juggernaut_omni_slash" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 900)
    elseif kind == "puck" then
        local ab = findAbilityReady(h, { "wc_anchor", "puck_dream_coil" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 750)
    elseif kind == "sven" then
        local ab = findAbilityReady(h, { "sven_warcry" })
        return ab ~= nil and target ~= nil
    elseif kind == "bounty_hunter" then
        local ab = findAbilityReady(h, { "wc_track", "bounty_hunter_track" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 1000)
    elseif kind == "lich" then
        local ab = findAbilityReady(h, { "wc_orbit", "lich_chain_frost" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 750)
    elseif kind == "lycan" then
        return findAbilityReady(h, { "lycan_shapeshift" }) ~= nil and target ~= nil
    elseif kind == "techies" then
        local ab = findAbilityReady(h, { "wc_techies_suicide", "techies_suicide", "techies_land_mines" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 900)
    elseif kind == "brewmaster" then
        local cyc = findAbilityReady(h, { "wc_brew_earth_boulder", "wc_brew_fire_fury", "wc_brew_storm_tornado", "wc_brew_void_pull" })
        if cyc and target and (cyc:GetAbilityName() == "wc_brew_fire_fury" or dist2D(hPos, target.pos) <= getCastRange(cyc, 850)) then return true end
        local ab = findAbilityReady(h, { "brewmaster_primal_split" })
        if ab and target and (ab.IsActivated == nil or ab:IsActivated()) then return true end
        local brew = findAbilityReady(h, { "brewmaster_cinder_brew" })
        return brew ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(brew, 850)
    elseif kind == "chen" then
        local ab = findAbilityReady(h, { "chen_hand_of_god" })
        return ab ~= nil and (meta.hpPct < 0.85 or (meta.lowAlly ~= nil and meta.lowAlly.hpPct < 0.80))
    elseif kind == "earth_spirit" then
        local mag = findAbilityReady(h, { "earth_spirit_magnetize" })
        if mag and target and dist2D(hPos, target.pos) <= 360 then return true end
        local grip = findAbilityReady(h, { "wc_gripstone", "earth_spirit_geomagnetic_grip" })
        return grip ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(grip, 1000)
    elseif kind == "templar_assassin" then
        local trap = findAbilityReady(h, { "templar_assassin_psionic_trap" })
        return trap ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(trap, 1200)
    elseif kind == "faceless_void" then
        local ab = findAbilityReady(h, { "wc_zone", "faceless_void_chronosphere" })
        return ab ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(ab, 550)
    elseif kind == "primal_beast" then
        local pulv = findAbilityReady(h, { "wc_primal_beast_pulverize", "primal_beast_pulverize" })
        if pulv and target and dist2D(hPos, target.pos) <= getCastRange(pulv, 220) then return true end
        local rock = findAbilityReady(h, { "wc_primal_beast_rock_throw", "primal_beast_rock_throw" })
        return rock ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(rock, 1200)
    elseif kind == "batrider" then
        if findAbilityReady(h, { "wc_lasso_release" }) ~= nil then return true end
        local lasso = findAbilityReady(h, { "batrider_flaming_lasso" })
        if lasso and target and dist2D(hPos, target.pos) <= getCastRange(lasso, 240) then return true end
        local air, isTrans = findAbilityReady(h, { "wc_airraid", "batrider_flamebreak" })
        if air and target then
            return isTrans or dist2D(hPos, target.pos) <= getCastRange(air, 1200)
        end
        return false
    elseif kind == "silencer" then
        return findAbilityReady(h, { "silencer_global_silence" }) ~= nil and target ~= nil
    end
    return false
end

function Bridge:_canCastUtilityDefense(runtime, h, kind, st, meta)
    local hPos = meta.origin
    local target = meta.nearestEnemy or meta.prioEnemy
    local now = meta.now
    if kind == "wisp" then
        if findAbilityReady(h, { "wisp_overcharge" }) ~= nil then return true end
        local mv = findAbilityReady(h, { "wc_move", "wisp_relocate" })
        return mv ~= nil and meta.lowAlly ~= nil and (meta.hpPct < 0.55 or meta.lowAlly.hpPct < 0.45)
    elseif kind == "drow_ranger" then
        local slide = findAbilityReady(h, { "wc_drow_slide_multishot" })
        if slide and target and dist2D(hPos, target.pos) <= 450 then return true end
        local gust = findAbilityReady(h, { "drow_ranger_wave_of_silence" })
        return gust ~= nil and target ~= nil and dist2D(hPos, target.pos) <= 480
    elseif kind == "pudge" then
        local rot = findAbilityReady(h, { "pudge_rot" })
        if rot then
            local gift2 = (meta.onFlags[2] == 1)
            local rotOn = (rot.GetToggleState and rot:GetToggleState()) == true
            local nearCnt = countEnemiesNear(meta.enemies, hPos, 320)
            if gift2 then
                if (not rotOn) and (nearCnt >= 1 or meta.hazardProx > 0.3) and meta.hpPct > 0.30 then return true end
                if rotOn and (nearCnt == 0 and meta.hazardProx <= 0.1 or meta.hpPct < 0.22) then return true end
            elseif (not rotOn and nearCnt >= 1 and meta.hpPct > 0.38) or (rotOn and (nearCnt == 0 or meta.hpPct < 0.28)) then
                return true
            end
        end
        return findAbilityReady(h, { "pudge_flesh_heap" }) ~= nil
    elseif kind == "juggernaut" then
        if findAbilityReady(h, { "wc_dance" }) ~= nil then return true end
        local ward = findAbilityReady(h, { "juggernaut_healing_ward" })
        return ward ~= nil and (meta.hpPct < 0.80 or (meta.lowAlly and meta.lowAlly.hpPct < 0.75))
    elseif kind == "puck" then
        if self:evaluatePuckJaunt(runtime, meta.pid, h, meta) then return true end
        if findAbilityReady(h, { "wc_phase", "puck_phase_shift" }) ~= nil then return true end
        local rift = findAbilityReady(h, { "puck_waning_rift" })
        return rift ~= nil and target ~= nil and dist2D(hPos, target.pos) <= 450
    elseif kind == "sven" then
        if findAbilityReady(h, { "sven_gods_strength" }) ~= nil and target ~= nil then return true end
        return findAbilityReady(h, { "sven_warcry" }) ~= nil and target ~= nil
    elseif kind == "bounty_hunter" then
        if findAbilityReady(h, { "bounty_hunter_wind_walk" }) ~= nil then return true end
        local jin = findAbilityReady(h, { "bounty_hunter_jinada" })
        return jin ~= nil and target ~= nil and dist2D(hPos, target.pos) <= 220
    elseif kind == "lich" then
        if findAbilityReady(h, { "lich_frost_shield" }) ~= nil then return true end
        local gaze = findAbilityReady(h, { "lich_sinister_gaze" })
        return gaze ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(gaze, 600)
    elseif kind == "lycan" then
        return findAbilityReady(h, { "lycan_howl", "lycan_summon_wolves" }) ~= nil
    elseif kind == "techies" then
        local tz, isTrans = findAbilityReady(h, { "wc_techies_reactive_tazer", "techies_reactive_tazer" })
        if not tz or not target then return false end
        if isTrans then return true end
        return dist2D(hPos, target.pos) <= 420
    elseif kind == "brewmaster" then
        local brew = findAbilityReady(h, { "brewmaster_cinder_brew" })
        if brew and target and dist2D(hPos, target.pos) <= getCastRange(brew, 850) then return true end
        local brawler = findAbilityReady(h, { "brewmaster_drunken_brawler" })
        if brawler then
            local curStance = h._brewStance or 1
            local wantStance = (meta.hpPct < 0.60) and 1 or ((meta.nearEnemyDist > 260) and 2 or 3)
            if curStance ~= wantStance then return true end
        end
        return false
    elseif kind == "chen" then
        if findAbilityReady(h, { "wc_favor", "chen_divine_favor" }) ~= nil then return true end
        local tame = findAbilityReady(h, { "wc_tame", "chen_holy_persuasion" })
        if tame then
            local cr = getCastRange(tame, 600)
            for i = 1, #(meta.enemies or {}) do
                local e = meta.enemies[i]
                if dist2D(hPos, e.pos) <= cr and isChenTameableEnemy(runtime, e.unit) then return true end
            end
        end
        return false
    elseif kind == "earth_spirit" then
        local smash = findAbilityReady(h, { "earth_spirit_boulder_smash" })
        return smash ~= nil and target ~= nil and dist2D(hPos, target.pos) <= getCastRange(smash, 300)
    elseif kind == "templar_assassin" then
        return findAbilityReady(h, { "templar_assassin_refraction" }) ~= nil
    elseif kind == "faceless_void" then
        local dil = findAbilityReady(h, { "wc_dilate", "faceless_void_time_dilation" })
        return dil ~= nil and target ~= nil and dist2D(hPos, target.pos) <= 775
    elseif kind == "primal_beast" then
        return findAbilityReady(h, { "primal_beast_uproar" }) ~= nil
    elseif kind == "batrider" then
        local ff = findAbilityReady(h, { "wc_fire", "batrider_firefly" })
        if not ff then return false end
        if ff.IsToggle and ff:IsToggle() then
            local on = (ff.GetToggleState and ff:GetToggleState()) == true
            return (not on and meta.hpPct > 0.45 and target ~= nil) or (on and (meta.hpPct < 0.30 or target == nil))
        end
        return true
    elseif kind == "silencer" then
        local lw = findAbilityReady(h, { "silencer_last_word" })
        if lw and target and dist2D(hPos, target.pos) <= getCastRange(lw, 900) then return true end
        local vow = findAbilityReady(h, { "wc_vow" })
        if vow and vow.IsToggle and vow:IsToggle() then
            local on = (vow.GetToggleState and vow:GetToggleState()) == true
            return (not on and target ~= nil)
        end
        return false
    end
    return false
end

function Bridge:buildActionMask(runtime, h, kind, st, meta)
    local hasNearest = meta.nearestEnemy ~= nil
    local hasPrio = (meta.prioEnemy or meta.nearestEnemy) ~= nil
    local mask = {
        1,                                                                           -- 0: ATTACK_NEAREST (or blind fog-of-war patrol if no enemy visible)
        hasPrio and 1 or 0,                                                          -- 1: FOCUS_PRIORITY
        self:_canCastPrimary(runtime, h, kind, meta) and 1 or 0,                     -- 2: CAST_PRIMARY
        self:_canCastControlUlt(runtime, h, kind, meta) and 1 or 0,                  -- 3: CAST_CONTROL_ULT
        self:_canCastUtilityDefense(runtime, h, kind, st, meta) and 1 or 0,          -- 4: CAST_UTILITY_DEFENSE
        hasNearest and 1 or 0,                                                       -- 5: KITE_SAFE_SPACE
        ((meta.nearestHazard ~= nil and meta.hazardProx > 0.05) or (hasNearest and meta.hpPct < 0.45 and meta.nearEnemyDist <= 500)) and 1 or 0, -- 6: EVADE_HAZARD
        (hasNearest and meta.lowAlly ~= nil and meta.lowAlly.hpPct < 0.85) and 1 or 0, -- 7: PEEL_LOW_ALLY
        1,                                                                           -- 8: REGROUP_TEAM (always legal; blind patrol if grouped & no visible enemy)
        hasPrio and 1 or 0,                                                          -- 9: FLANK_BACKLINE
    }
    return mask
end

function Bridge:_executeHeroAction(runtime, h, pid, actionId, meta)
    local st = self:_heroState(pid)
    local now = meta.now
    local hPos = meta.origin
    local kind = meta.kind
    local arch = Bridge.HERO_ARCHETYPE[kind] or Bridge.HERO_ARCHETYPE.sven
    local nearest = meta.nearestEnemy
    local prio = meta.prioEnemy or nearest
    local label = Bridge.ACTION_SHORT[actionId] or "ATK_NEAR"

    if actionId == 0 then
        -- ATTACK_NEAREST
        if nearest then
            return self:_orderAttack(h, st, now, nearest.unit, label)
        end
        -- Fog-of-war blind arena patrol when no enemy is within 1800u vision
        local patrolPts = { { 0, 0 }, { 900, 900 }, { -900, 900 }, { -900, -900 }, { 900, -900 } }
        local wpIdx = (math.floor(now / 4.0) + pid) % #patrolPts + 1
        local wp = patrolPts[wpIdx]
        local c = clampSafePos(runtime, wp[1], wp[2], hPos.z)
        return self:_orderMove(h, st, now, c, "PATROL", nil)

    elseif actionId == 1 then
        -- FOCUS_PRIORITY
        if prio then
            return self:_orderAttack(h, st, now, prio.unit, label)
        end
        return false

    elseif actionId == 2 then
        -- CAST_PRIMARY (strictly spell cast; no omnibus attack fallback!)
        return self:_castPrimary(runtime, h, kind, st, meta)

    elseif actionId == 3 then
        -- CAST_CONTROL_ULT (strictly spell cast; no omnibus attack fallback!)
        return self:_castControlUlt(runtime, h, kind, st, meta)

    elseif actionId == 4 then
        -- CAST_UTILITY_DEFENSE (strictly utility/defense cast; no omnibus attack/evade fallback!)
        return self:_castUtilityDefense(runtime, h, kind, st, meta)

    elseif actionId == 5 then
        -- KITE_SAFE_SPACE: move away from enemy melee centroid toward optimal attack range
        local sx, sy, cnt = 0.0, 0.0, 0
        for i = 1, #meta.enemies do
            local e = meta.enemies[i]
            if (e.role == "melee" or e.role == "captain" or e.role == "boss") and dist2D(hPos, e.pos) <= 750 then
                sx = sx + e.pos.x
                sy = sy + e.pos.y
                cnt = cnt + 1
            end
        end
        local tx, ty
        if cnt > 0 then
            tx, ty = sx / cnt, sy / cnt
        elseif nearest then
            tx, ty = nearest.pos.x, nearest.pos.y
        else
            return false
        end
        local ux, uy = normalize2D(hPos.x - tx, hPos.y - ty)
        local orthX, orthY = -uy * st.orbitSign * 0.3, ux * st.orbitSign * 0.3
        local kx, ky = normalize2D(ux + orthX, uy + orthY)
        local step = arch.ranged and math.max(200, arch.standoff - math.min(arch.standoff, meta.nearEnemyDist) + 160) or 240
        local pt = clampSafePos(runtime, hPos.x + kx * step, hPos.y + ky * step, hPos.z)
        return self:_orderMove(h, st, now, pt, label, prio and prio.unit or nil)

    elseif actionId == 6 then
        -- EVADE_HAZARD
        local inHazard = (meta.nearestHazard ~= nil and meta.hazardProx > 0.05)
        if inHazard then
            local esc = self:_computeHazardEscapePos(runtime, hPos, meta.nearestHazard, meta.escVec.x, meta.escVec.y)
            return self:_orderMove(h, st, now, esc, label, prio and prio.unit or nil)
        elseif nearest then
            local center = (runtime and runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = hPos.z }
            if meta.nearEnemyDist <= 420 then
                -- Back off with center-pull + tangent so hero never pins itself in a corner.
                local ux, uy = normalize2D(hPos.x - nearest.pos.x, hPos.y - nearest.pos.y)
                local cx, cy = normalize2D((center.x or 0) - hPos.x, (center.y or 0) - hPos.y)
                local ox, oy = -uy * st.orbitSign, ux * st.orbitSign
                local kx, ky = normalize2D(ux * 0.45 + cx * 0.35 + ox * 0.40, uy * 0.45 + cy * 0.35 + oy * 0.40)
                local esc = clampSafePos(runtime, hPos.x + kx * 220, hPos.y + ky * 220, hPos.z)
                return self:_orderMove(h, st, now, esc, label, nearest.unit)
            end
            -- Zero active hazards and no threat within 420u: reposition toward center / safe attack range instead of corner-locking.
            local safeMax = arch.ranged and (arch.standoff + 80) or 360
            if meta.nearEnemyDist > safeMax then
                if dist2D(hPos, center) > 420 then
                    local cx, cy = normalize2D((center.x or 0) - hPos.x, (center.y or 0) - hPos.y)
                    local pt = clampSafePos(runtime, hPos.x + cx * 240, hPos.y + cy * 240, hPos.z)
                    return self:_orderMove(h, st, now, pt, label, nearest.unit)
                end
                return self:_orderAttack(h, st, now, nearest.unit, label)
            end
            local ux, uy = normalize2D(hPos.x - nearest.pos.x, hPos.y - nearest.pos.y)
            local cx, cy = normalize2D((center.x or 0) - hPos.x, (center.y or 0) - hPos.y)
            local kx, ky = normalize2D(ux * 0.45 + cx * 0.55, uy * 0.45 + cy * 0.55)
            local pt = clampSafePos(runtime, hPos.x + kx * 180, hPos.y + ky * 180, hPos.z)
            return self:_orderMove(h, st, now, pt, label, nearest.unit)
        end
        return false

    elseif actionId == 7 then
        -- PEEL_LOW_ALLY (credit peel/heal ONLY after actual order succeeds!)
        local ally = meta.lowAlly
        if ally then
            local attacker = self:_findBestAttackerOnAlly(ally, meta.enemies)
            local threatNear = (attacker ~= nil and dist2D(ally.pos, attacker.pos) <= 480)
            if kind == "wisp" then
                local ab, isTrans = findAbilityReady(h, { "wc_link", "wisp_tether" })
                local m = runtime and runtime.heroGifts and runtime.heroGifts[pid]
                local alreadyLinked = (ab and ab:GetAbilityName() == "wc_link" and m and m.links and m.links[ally.unit])
                if ab and (not alreadyLinked) and dist2D(hPos, ally.pos) <= getCastRange(ab, 1200) then
                    local ok = self:_orderCastTarget(h, st, now, ab, ally.unit, "PEEL_LINK", isTrans or meta.onFlags[1] == 1)
                    if ok then
                        self.ep.allyHealsOrPeels = self.ep.allyHealsOrPeels + 1
                        self.pendingAllyHeal[pid] = (self.pendingAllyHeal[pid] or 0) + 1.0
                    end
                    return ok
                end
                local ux, uy = normalize2D(hPos.x - ally.pos.x, hPos.y - ally.pos.y)
                local pt = clampSafePos(runtime, ally.pos.x + ux * 200, ally.pos.y + uy * 200, hPos.z)
                return self:_orderMove(h, st, now, pt, "PEEL_IO", ally.unit)
            elseif attacker then
                local ok = false
                if arch.melee then
                    -- Intercept the threat directly when > 210u away instead of parking beside the ally in a corner.
                    ok = self:_orderAttack(h, st, now, attacker.unit, label)
                else
                    ok = self:_orderAttack(h, st, now, attacker.unit, label)
                end
                if ok and threatNear and ally.hpPct < 0.75 then
                    self.ep.allyHealsOrPeels = self.ep.allyHealsOrPeels + 1
                    self.pendingAllyPeel[pid] = (self.pendingAllyPeel[pid] or 0) + 1.0
                end
                return ok
            else
                local pt = clampSafePos(runtime, ally.pos.x + 110, ally.pos.y + 110, hPos.z)
                return self:_orderMove(h, st, now, pt, label, ally.unit)
            end
        end
        return false

    elseif actionId == 8 then
        -- REGROUP_TEAM (obeys active human/team ping target when present!)
        local ping = self.teamPing
        if ping and ping.mode ~= 0.0 and (ping.expiresAt < 0 or now <= ping.expiresAt) then
            local pPos = clampSafePos(runtime, ping.x, ping.y, hPos.z)
            if ping.mode > 0 and prio and dist2D(hPos, pPos) <= 320 and dist2D(prio.pos, pPos) <= 600 then
                return self:_orderAttack(h, st, now, prio.unit, "PING_ATK")
            end
            return self:_orderMove(h, st, now, pPos, (ping.mode > 0) and "PING_GO" or "PING_RET", prio and prio.unit or nil)
        end
        local c = clampSafePos(runtime, meta.teamCentroid.x, meta.teamCentroid.y, hPos.z)
        if dist2D(hPos, c) > 150 then
            return self:_orderMove(h, st, now, c, label, nil)
        end
        if nearest then return self:_orderAttack(h, st, now, nearest.unit, "ATK_FB") end
        -- Already regrouped with no visible enemies in 1800u vision -> blind arena search patrol
        local patrolPts = { { 0, 0 }, { 900, 900 }, { -900, 900 }, { -900, -900 }, { 900, -900 } }
        local wpIdx = (math.floor(now / 4.0) + pid) % #patrolPts + 1
        local wp = patrolPts[wpIdx]
        return self:_orderMove(h, st, now, clampSafePos(runtime, wp[1], wp[2], hPos.z), "PATROL", nil)

    elseif actionId == 9 then
        -- FLANK_BACKLINE
        local tgt = prio or nearest
        if not tgt then return false end
        local d = dist2D(hPos, tgt.pos)
        local ideal = arch.ranged and math.max(380, arch.standoff * 0.9) or 145
        if d <= (arch.ranged and arch.standoff + 40 or 200) and (tgt.role == "support" or tgt.role == "caster" or tgt.role == "boss") then
            return self:_orderAttack(h, st, now, tgt.unit, label)
        end
        local cx, cy = meta.teamCentroid.x, meta.teamCentroid.y
        local bx, by = normalize2D(tgt.pos.x - cx, tgt.pos.y - cy)
        local ox, oy = -by * st.orbitSign, bx * st.orbitSign
        local fx = tgt.pos.x + (ox * 0.85 + bx * 0.5) * ideal
        local fy = tgt.pos.y + (oy * 0.85 + by * 0.5) * ideal
        local pt = clampSafePos(runtime, fx, fy, hPos.z)
        return self:_orderMove(h, st, now, pt, label, tgt.unit)
    end

    if nearest then
        return self:_orderAttack(h, st, now, nearest.unit, "ATK_NEAR")
    end
    return false
end

-- Scripted teammate AI for extended heroes (drow_ranger, wisp, pudge) and fallback for all 7.
function Bridge:_driveScriptedHero(runtime, h, pid, meta)
    local st = self:_heroState(pid)
    local now = meta.now
    local hPos = meta.origin
    local kind = meta.kind
    local arch = Bridge.HERO_ARCHETYPE[kind] or Bridge.HERO_ARCHETYPE.sven
    local strat = self.heroStrategy

    -- 1. Urgent hazard dodge (Puck evaluates tactical Jaunt FIRST before Phase Shift!)
    if kind == "puck" then
        local doJaunt, jReason, _, jauntAb = self:evaluatePuckJaunt(runtime, pid, h, meta)
        if doJaunt and jauntAb then
            st.orbCastAt = -100
            st.lastJauntAt = now
            return self:_orderCastNoTarget(h, st, now, jauntAb, "JAUNT:" .. tostring(jReason), meta.nearestEnemy and meta.nearestEnemy.unit or nil, jauntAb:GetAbilityName() == "wc_jaunt")
        end
    end
    if meta.nearestHazard and meta.hazardProx >= 0.72 then
        local esc = self:_computeHazardEscapePos(runtime, hPos, meta.nearestHazard, meta.escVec.x, meta.escVec.y)
        if kind == "puck" then
            local phase = findAbilityReady(h, { "wc_phase", "puck_phase_shift" })
            if phase then return self:_orderCastNoTarget(h, st, now, phase, "PHASE_ESC", nil, meta.onFlags[3] == 1) end
        elseif kind == "juggernaut" then
            local dash = findAbilityReady(h, { "wc_dash" })
            if dash then return self:_orderCastPos(h, st, now, dash, esc, "DASH_ESC", nil, true) end
        end
        if self:tryUseTacticalItem(runtime, h, pid, st, meta) then return true end
        return self:_orderMove(h, st, now, esc, "DODGE", meta.nearestEnemy and meta.nearestEnemy.unit or nil)
    end

    -- 1b. Situational active/consumable item use (defensive survival & tactical engage)
    if self:tryUseTacticalItem(runtime, h, pid, st, meta) then return true end

    -- 2. Emit realistic teammate ping in mixed mode when a hero is critically low or a boss/support is present
    if self.mode == "mixed" and not self:_isHeroControlled(pid) then
        if meta.lowAlly and meta.lowAlly.hpPct < 0.35 then
            self:setTeamPing(-1.0, meta.teamCentroid.x, meta.teamCentroid.y, 1.5)
        elseif meta.prioEnemy and (meta.prioEnemy.role == "support" or meta.prioEnemy.role == "boss") then
            self:setTeamPing(1.0, meta.prioEnemy.pos.x, meta.prioEnemy.pos.y, 1.5)
        end
    end

    -- 3. Role-appropriate ability casts (respecting castInterval)
    if (now - st.lastCastAt) >= self.castInterval then
        if kind == "wisp" then
            if meta.lowAlly and meta.lowAlly.hpPct < 0.90 then
                local ok = self:_castPrimary(runtime, h, kind, st, meta)
                if ok then return true end
            end
            if meta.lowAlly and meta.lowAlly.hpPct < 0.70 then
                local ok = self:_castUtilityDefense(runtime, h, kind, st, meta)
                if ok then return true end
            end
            if meta.nearestEnemy and meta.nearEnemyDist <= 750 then
                local ok = self:_castControlUlt(runtime, h, kind, st, meta)
                if ok then return true end
            end
            local m = inspectGiftMod(runtime, pid, h)
            if meta.nearestEnemy and ((m and m.rad ~= nil) or (h._nativeSpiritsActiveUntil and now < h._nativeSpiritsActiveUntil)) then
                if self:_castUtilityDefense(runtime, h, kind, st, meta) then return true end
            end
        elseif kind == "drow_ranger" then
            if meta.nearestEnemy and meta.nearEnemyDist <= 420 then
                local ok = self:_castControlUlt(runtime, h, kind, st, meta)
                if ok then return true end
            end
            if meta.prioEnemy and dist2D(hPos, meta.prioEnemy.pos) <= 900 then
                local ok = self:_castPrimary(runtime, h, kind, st, meta)
                if ok then return true end
            end
        elseif kind == "pudge" then
            if meta.prioEnemy and dist2D(hPos, meta.prioEnemy.pos) <= 1000 and dist2D(hPos, meta.prioEnemy.pos) >= 240 then
                local ok = self:_castPrimary(runtime, h, kind, st, meta)
                if ok then return true end
            end
            if meta.nearestEnemy and meta.nearEnemyDist <= 280 then
                if self:_castControlUlt(runtime, h, kind, st, meta) then return true end
                if self:_castUtilityDefense(runtime, h, kind, st, meta) then return true end
            end
        elseif kind == "chen" then
            if meta.lowAlly and meta.lowAlly.hpPct < 0.85 then
                if self:_castControlUlt(runtime, h, kind, st, meta) then return true end
                if self:_castUtilityDefense(runtime, h, kind, st, meta) then return true end
            end
            if meta.prioEnemy and self:_castPrimary(runtime, h, kind, st, meta) then return true end
            -- Opportunistically tame a valid nearby creep (strictly filtered by isChenTameableEnemy!)
            local tame = findAbilityReady(h, { "wc_tame", "chen_holy_persuasion" })
            if tame then
                local cr = getCastRange(tame, 600)
                for i = 1, #(meta.enemies or {}) do
                    local e = meta.enemies[i]
                    if dist2D(hPos, e.pos) <= cr and isChenTameableEnemy(runtime, e.unit) then
                        return self:_orderCastTarget(h, st, now, tame, e.unit, "TAME", tame:GetAbilityName() == "wc_tame")
                    end
                end
            end
        else
            -- Standard & extended heroes when invoked directly via Bridge:step
            if meta.prioEnemy then
                if self:_castPrimary(runtime, h, kind, st, meta) then return true end
                if (meta.hpPct < 0.65 or kind == "brewmaster" or kind == "batrider" or kind == "lycan" or kind == "techies") and self:_castUtilityDefense(runtime, h, kind, st, meta) then return true end
                if meta.prioEnemy.isBoss or #meta.enemies >= 2 then
                    if self:_castControlUlt(runtime, h, kind, st, meta) then return true end
                end
            end
        end
    end

    if (now - st.lastOrderAt) < self.orderInterval then
        return false
    end

    -- 4. Positioning / attack respecting strategy
    local target = (strat == "aggressive_focus") and (meta.prioEnemy or meta.nearestEnemy) or (meta.nearestEnemy or meta.prioEnemy)
    if strat == "kiting_split" and meta.nearestEnemy and meta.nearEnemyDist < 320 and arch.ranged then
        local qAng = QUADRANT_ANGLES[pid] or (pid * math.pi * 0.5)
        local center = (runtime and runtime.modules and runtime.modules.Arena and runtime.modules.Arena.center) or { x = 0, y = 0, z = -128 }
        local hx, hy = (center.x or 0) + math.cos(qAng) * 460, (center.y or 0) + math.sin(qAng) * 460
        local ax, ay = normalize2D(hPos.x - meta.nearestEnemy.pos.x, hPos.y - meta.nearestEnemy.pos.y)
        local qx, qy = normalize2D(hx - hPos.x, hy - hPos.y)
        local kx, ky = normalize2D(ax * 0.78 + qx * 0.22, ay * 0.78 + qy * 0.22)
        return self:_orderMove(h, st, now, clampSafePos(runtime, hPos.x + kx * 260, hPos.y + ky * 260, hPos.z), "KITE", meta.nearestEnemy.unit)
    end
    if strat == "deathball" and dist2D(hPos, meta.teamCentroid) > 260 then
        return self:_orderMove(h, st, now, clampSafePos(runtime, meta.teamCentroid.x, meta.teamCentroid.y, hPos.z), "DEATHBALL", target and target.unit or nil)
    end
    if kind == "wisp" and meta.lowAlly and dist2D(hPos, meta.lowAlly.pos) > 480 then
        return self:_orderMove(h, st, now, clampSafePos(runtime, meta.lowAlly.pos.x, meta.lowAlly.pos.y, hPos.z), "ESCORT", meta.lowAlly.unit)
    end
    if arch.ranged and target and dist2D(hPos, target.pos) < arch.kiteDist then
        local ux, uy = normalize2D(hPos.x - target.pos.x, hPos.y - target.pos.y)
        local tx, ty = -uy * st.orbitSign * 0.35, ux * st.orbitSign * 0.35
        local kx, ky = normalize2D(ux + tx, uy + ty)
        return self:_orderMove(h, st, now, clampSafePos(runtime, hPos.x + kx * 230, hPos.y + ky * 230, hPos.z), "STANDOFF", target.unit)
    end
    if target then
        return self:_orderAttack(h, st, now, target.unit, "SCRIPT_ATK")
    end
    -- Fog-of-war blind arena patrol when no enemy is within 1800u vision
    local patrolPts = { { 0, 0 }, { 900, 900 }, { -900, 900 }, { -900, -900 }, { 900, -900 } }
    local wpIdx = (math.floor(now / 4.0) + pid) % #patrolPts + 1
    local wp = patrolPts[wpIdx]
    return self:_orderMove(h, st, now, clampSafePos(runtime, wp[1], wp[2], hPos.z), "PATROL", nil)
end

-- Look up temporary wc_orbit sub-abilities (wc_jump / wc_exit) without rejecting bitmask quirks on IsPassive().
local function findOrbitAbility(h, name)
    if not isAlive(h) or isSilencedOrCC(h) or not h.FindAbilityByName then return nil end
    local ab = h:FindAbilityByName(name)
    if not ab or (ab.IsNull and ab:IsNull()) then return nil end
    if ab.IsHidden and ab:IsHidden() then return nil end
    local lvl = (ab.GetLevel and ab:GetLevel()) or 0
    if lvl <= 0 then return nil end
    if ab.IsActivated and not ab:IsActivated() then return nil end
    if ab.IsCooldownReady then
        if not ab:IsCooldownReady() then return nil end
    elseif ab.GetCooldownTimeRemaining and (tonumber(ab:GetCooldownTimeRemaining()) or 0) > 0.05 then
        return nil
    end
    return ab
end

-- Prevent Lich from remaining stuck orbiting a corpse or idling forever inside wc_orbit.
function Bridge:_tryHandleLichOrbit(runtime, h, pid, st, meta)
    local isOrbiting = (h.wcOrbit ~= nil)
        or (h.HasModifier and (h:HasModifier("modifier_wc_lich_orbit") or h:HasModifier("modifier_wc_orbit")))
        or (h.IsInvulnerable and h:IsInvulnerable())
    if not isOrbiting then
        st.lichOrbitSince = nil
        return false
    end
    local now = meta.now
    if st.lichOrbitSince == nil then
        st.lichOrbitSince = now
    end
    local orb = h.wcOrbit
    local arrived = (orb == nil) or (orb.arrived ~= nil)
    if not arrived then
        return false
    end
    if (now - (st.lastOrderAt or -100)) < 0.25 then
        return false
    end
    local curTarget = orb and orb.target or nil
    local targetDead = (orb ~= nil) and (curTarget == nil or not isAlive(curTarget))
    local noEnemyNear = (meta.nearestEnemy == nil) or (meta.nearEnemyDist > 450.0)
    local staleOrbit = (now - st.lichOrbitSince) >= 2.0
    if not (targetDead or noEnemyNear or staleOrbit) then
        return false
    end
    local jumpAb = findOrbitAbility(h, "wc_jump")
    if jumpAb and (orb == nil or (orb.left or 0) >= 1) then
        local cr = getCastRange(jumpAb, 750)
        local bestJump, bestDist = nil, math.huge
        for i = 1, #meta.enemies do
            local e = meta.enemies[i]
            if e.unit ~= curTarget and isAlive(e.unit) then
                local d = dist2D(meta.origin, e.pos)
                if d <= cr and d < bestDist then
                    bestDist = d
                    bestJump = e
                end
            end
        end
        if bestJump then
            local ok = self:_orderCastTarget(h, st, now, jumpAb, bestJump.unit, "JUMP", true)
            if ok then
                st.lichOrbitSince = now
                return true
            end
        end
    end
    local exitAb = findOrbitAbility(h, "wc_exit")
    if exitAb then
        local ok = self:_orderCastNoTarget(h, st, now, exitAb, "ORBIT_EXIT", nil, true)
        if ok then
            st.lichOrbitSince = nil
            return true
        end
    end
    return false
end

-- Step all 4 heroes for the current tick (delegates baseline 4 heroes to HeroBots when in scripted mode).
function Bridge:step(runtime, dt)
    runtime = runtime or self.runtime
    if not runtime or not runtime.team then return 0 end
    local snap = runtime.getWorldSnapshot and runtime:getWorldSnapshot(false) or nil
    local acted = 0

    -- If pure scripted mode and all 4 heroes are baseline-4, delegate directly to HeroBots (unless useBridgeScripted is set).
    if self.mode == "scripted" and self.heroBots and not self.useBridgeScripted then
        local allBase4 = true
        for pid = 0, 3 do
            local h = findTeamHeroByPid(runtime, pid)
            if isAlive(h) and not BASE_FOUR_HEROES[heroKind(h)] then
                allBase4 = false
                break
            end
        end
        if allBase4 then
            return self.heroBots:step(runtime, dt)
        end
    end

    for pid = 0, 3 do
        local h = findTeamHeroByPid(runtime, pid)
        if isAlive(h) then
            local backend = self:_heroBackend(pid)
            -- Only draw observation noise when Lua actually evaluates the policy live (prevents wasted PRNG draws in external/step_sync).
            local drawNoiseNow = (backend == "lua_policy") and (self.syncMode ~= "step_sync")
            local obs, meta = self:buildHeroObs(pid, runtime, snap, drawNoiseNow)
            local st = self:_heroState(pid)
            local actionId = nil

            -- Live cursor update for Package 9 Drow Ranger non-channeling sliding Multishot (G3)
            if meta.kind == "drow_ranger" and (h.wcDrowSlideSession and h.wcDrowSlideSession.active and not h.wcDrowSlideSession.cleaned
                or (h.HasModifier and h:HasModifier("modifier_wc_drow_slide"))) then
                local pick = meta.prioEnemy or meta.nearestEnemy
                if pick then
                    updateDrowAimTarget(h, clampSafePos(runtime, pick.pos.x, pick.pos.y, pick.pos.z), meta.now)
                end
            end

            -- Autonomous micro-commands for Chen's tamed flock & Lycan's wolves
            if meta.kind == "chen" or meta.kind == "lycan" then
                self:microSummons(runtime, h, pid, st, meta)
            end

            -- Emit team emergency/focus pings consistently across all modes when an ally is critical.
            if meta.lowAlly and meta.lowAlly.hpPct < 0.35 and (self.teamPing.expiresAt < 0 or meta.now > self.teamPing.expiresAt) then
                self:setTeamPing(-1.0, meta.teamCentroid.x, meta.teamCentroid.y, 1.5)
            end

            if meta.kind == "lich" and not isSilencedOrCC(h) and self:_tryHandleLichOrbit(runtime, h, pid, st, meta) then
                acted = acted + 1
            elseif backend == "external" then
                actionId = self.externalActions[heroIdStr(pid)]
                if actionId == nil then actionId = self.externalActions[tostring(pid)] end
                if actionId == nil then
                    self.ep.scriptedFallbacks = self.ep.scriptedFallbacks + 1
                    if self:_driveScriptedHero(runtime, h, pid, meta) then acted = acted + 1 end
                end
            elseif backend == "lua_policy" then
                if self.syncMode == "step_sync" then
                    actionId = self.syncedLuaActions[heroIdStr(pid)]
                elseif self.policyLoaded and self.policy and self.policy.act then
                    local mask = self:buildActionMask(runtime, h, meta.kind, st, meta)
                    local ok, a = pcall(self.policy.act, obs, mask)
                    if ok and type(a) == "number" then
                        actionId = math.floor(clamp(a, 0, Bridge.ACT_DIM - 1))
                    end
                end
                if actionId == nil then
                    self.ep.scriptedFallbacks = self.ep.scriptedFallbacks + 1
                    if self:_driveScriptedHero(runtime, h, pid, meta) then acted = acted + 1 end
                end
            else
                if self:_driveScriptedHero(runtime, h, pid, meta) then acted = acted + 1 end
            end

            if actionId ~= nil and not isDisabled(h) then
                if self:_executeHeroAction(runtime, h, pid, actionId, meta) then
                    acted = acted + 1
                end
                local key = tostring(actionId)
                self.actionCounts[key] = (self.actionCounts[key] or 0) + 1
                st.chosenAction = actionId
            end
        end
    end
    return acted
end

function Bridge:computeHeroReward(pid, meta, prev, sharedKillCredit, bossHpBonus)
    local st = self:_heroState(pid)
    local hPos = meta.origin
    local arch = Bridge.HERO_ARCHETYPE[meta.kind] or Bridge.HERO_ARCHETYPE.sven
    local disp = prev and dist2D(hPos, { x = prev.lastX, y = prev.lastY }) or 0.0

    -- 1. r_combat_progress (capped damage + team-shared kill credit + boss HP progress)
    local dmgDealt = self.pendingDmgDealt[pid] or 0.0
    self.pendingDmgDealt[pid] = nil
    local rCombat = clamp(math.min(dmgDealt / 120.0, 1.0) * 0.35 + (sharedKillCredit or 0.0) + (bossHpBonus or 0.0), 0.0, 1.25)

    -- 2. r_survival_dodge (clean dodge bonus, hazard exposure penalty, dmg penalty, death -1.0)
    local rSurv = 0.0
    local hazExposed = (meta.hazardProx or 0.0) >= 0.80
    local prevHaz = (prev and prev.lastHazProx) or 0.0
    if hazExposed then
        rSurv = rSurv - 0.35
        self.ep.hazardExposureCount = self.ep.hazardExposureCount + 1
    end
    if prevHaz >= 0.80 then
        self.ep.hazardOpportunities = self.ep.hazardOpportunities + 1
        if (meta.hazardProx or 0.0) < 0.40 then
            rSurv = rSurv + 0.25
            self.ep.hazardDodges = self.ep.hazardDodges + 1
        end
    end
    local dmgTaken = self.pendingDmgTaken[pid] or 0.0
    self.pendingDmgTaken[pid] = nil
    if dmgTaken > 0 and meta.maxHp > 0 then
        rSurv = rSurv - math.min(dmgTaken / meta.maxHp, 0.50) * 0.60
    end
    if st.diedThisStep then
        rSurv = rSurv - 1.0
        st.diedThisStep = false
    end
    rSurv = clamp(rSurv, -1.5, 0.35)

    -- 3. r_teamwork_role (role fidelity, verified peels/heals, ping following, anti-stall/oscillation)
    local rTeam = 0.0
    local healCredit = self.pendingAllyHeal[pid] or 0.0
    self.pendingAllyHeal[pid] = nil
    local peelCredit = self.pendingAllyPeel[pid] or 0.0
    self.pendingAllyPeel[pid] = nil
    if meta.kind == "wisp" then
        if healCredit > 0 then rTeam = rTeam + 0.25 end
        if meta.lowAlly and dist2D(hPos, meta.lowAlly.pos) <= 480 then
            rTeam = rTeam + 0.12
        end
    elseif arch.melee then
        if meta.lowAlly and meta.nearestEnemy and meta.nearEnemyDist <= 280 then
            rTeam = rTeam + 0.15
        end
        if peelCredit > 0 then
            rTeam = rTeam + 0.12
        end
        if meta.kind == "bounty_hunter" and meta.unit and meta.unit.wcBotTarget then
            local tgtRole = inferEnemyRole(meta.unit.wcBotTarget)
            if tgtRole == "support" or tgtRole == "caster" or tgtRole == "captain" or tgtRole == "boss" then
                rTeam = rTeam + 0.12
            end
        end
    elseif arch.ranged then
        if peelCredit > 0 then
            rTeam = rTeam + 0.10
        end
        if meta.nearestEnemy then
            if meta.nearEnemyDist >= 380 and meta.nearEnemyDist <= 720 then
                rTeam = rTeam + 0.18
            elseif meta.nearEnemyDist < 220 then
                rTeam = rTeam - 0.18
            end
        end
    end

    local ping = self.teamPing
    if ping and ping.mode ~= 0.0 and (ping.expiresAt < 0 or meta.now <= ping.expiresAt) and prev then
        local prevPingDist = dist2D({ x = prev.lastX, y = prev.lastY }, { x = ping.x, y = ping.y })
        local curPingDist = dist2D(hPos, { x = ping.x, y = ping.y })
        if curPingDist < prevPingDist - 25.0 or (ping.mode > 0 and curPingDist <= 360.0) then
            rTeam = rTeam + 0.15
        end
    end

    local attacking = (meta.unit and meta.unit._atkState == "windup") or (meta.nearestEnemy ~= nil and meta.nearEnemyDist <= (meta.atkRange + 60.0))
    if (not attacking) and (not isDisabled(meta.unit)) and disp < 6.0 then
        rTeam = rTeam - 0.08
    end
    local curAct = st.chosenAction
    if curAct ~= nil and st.lastAction ~= nil and st.prevAction ~= nil then
        if curAct ~= st.lastAction and curAct == st.prevAction then
            rTeam = rTeam - 0.05
        end
    end
    rTeam = clamp(rTeam, -0.35, 0.45)

    -- 4. r_ability_usage (credit when spell cast actually lands damage/heal/control!)
    local rAbility = 0.0
    if st.castImpactPending then
        rAbility = clamp(st.castImpactBonus or 0.22, 0.0, 0.35)
        st.castImpactPending = false
        st.castImpactBonus = 0.0
        self.ep.abilityHits = self.ep.abilityHits + 1
    elseif healCredit > 0 and (meta.now - (st.lastCastAt or -100)) <= 1.0 then
        rAbility = st.lastCastTransformed and 0.28 or 0.20
        self.ep.abilityHits = self.ep.abilityHits + 1
    end

    local total = rCombat + rSurv + rTeam + rAbility
    local ep = self.ep
    ep.decisions = ep.decisions + 1
    ep.rewardSum = ep.rewardSum + total
    ep.rCombatSum = ep.rCombatSum + rCombat
    ep.rSurvSum = ep.rSurvSum + rSurv
    ep.rTeamSum = ep.rTeamSum + rTeam
    ep.rAbilitySum = ep.rAbilitySum + rAbility

    return total, {
        r_combat_progress = rCombat,
        r_survival_dodge = rSurv,
        r_teamwork_role = rTeam,
        r_ability_usage = rAbility,
        dmg_dealt = dmgDealt,
        dmg_taken = dmgTaken,
        hazard_exposed = hazExposed and 1 or 0,
        action_id = curAct,
    }
end

function Bridge:stepRewardAndCollect(runtime, opts)
    opts = opts or {}
    runtime = runtime or self.runtime
    local includeRewards = opts.includeRewards ~= false
    local applyNoise = (self.obsNoiseStd > 0) and (self.mode == "external" or self.mode == "lua_policy" or self.mode == "mixed")
    local snap = runtime and runtime.getWorldSnapshot and runtime:getWorldSnapshot(true) or nil
    local globalObs = self:buildGlobalObs(runtime, snap)

    -- Refresh enemy velocities for hook leading
    local enemiesNow = self:_collectEnemies(runtime)
    for i = 1, #enemiesNow do
        local e = enemiesNow[i]
        self.enemyPrevPos[e.idx] = { x = e.pos.x, y = e.pos.y }
    end

    -- Team-shared kill credit & boss HP delta
    local aliveHeroes = self:_collectAliveHeroes(runtime)
    local aliveCnt = math.max(1, #aliveHeroes)
    local sharedKillCredit = (self.pendingEnemyKills * 0.25 + self.pendingBossKills * 0.60) / aliveCnt
    self.pendingEnemyKills = 0
    self.pendingBossKills = 0

    local curBossHp = 0.0
    local hasBoss = false
    for i = 1, #enemiesNow do
        if enemiesNow[i].isBoss then
            hasBoss = true
            curBossHp = curBossHp + enemiesNow[i].hp
        end
    end
    local bossHpBonus = 0.0
    if hasBoss then
        if self.lastTotalBossHp ~= nil and curBossHp < self.lastTotalBossHp then
            bossHpBonus = clamp((self.lastTotalBossHp - curBossHp) / 1500.0, 0.0, 0.40) / aliveCnt
        end
        self.lastTotalBossHp = curBossHp
    else
        self.lastTotalBossHp = nil
    end

    local mgr = resolveManager(runtime)
    if mgr and mgr.isComplete and mgr:isComplete() then
        self.ep.victory = true
    end

    local agents = json.object({})
    for pid = 0, 3 do
        local h = findTeamHeroByPid(runtime, pid)
        if isValid(h) then
            local alive = isAlive(h)
            local hid = heroIdStr(pid)
            local obs, meta = self:buildHeroObs(pid, runtime, snap, applyNoise and self:_isHeroControlled(pid))
            local prev = self.prevHeroState[pid]
            local st = self:_heroState(pid)
            local rew, comp = 0.0, {}

            if includeRewards and (alive or st.diedThisStep) then
                rew, comp = self:computeHeroReward(pid, meta, prev, sharedKillCredit, bossHpBonus)
            end

            if not prev then
                prev = {}
                self.prevHeroState[pid] = prev
            end
            prev.lastX = meta.origin.x
            prev.lastY = meta.origin.y
            prev.lastHazProx = meta.hazardProx or 0.0
            prev.lastObs = obs
            if st.chosenAction ~= nil then
                st.prevAction = st.lastAction
                st.lastAction = st.chosenAction
                st.chosenAction = nil
            end

            -- In mixed mode, still report scripted heroes in metrics if requested; mark controlled flag explicitly.
            local actMask = self:buildActionMask(runtime, h, meta.kind, st, meta)
            agents[hid] = {
                obs = json.array(obs),
                action_mask = json.array(actMask),
                role = meta.kind,
                reward = rew,
                alive = alive,
                controlled = self:_isHeroControlled(pid),
                metrics = json.object(comp),
            }
        end
    end

    return {
        global_obs = globalObs,
        agents = agents,
        metrics = self:getEpisodeMetrics(),
    }
end

-- Build 12-float feature vector per offered gift candidate (STAGE4_CONTRACT.md §5.5).
function Bridge:buildDraftCandidateFeatures(pid, candidate, ctx)
    ctx = ctx or {}
    local h = findTeamHeroByPid(self.runtime, pid)
    local kind = ctx.heroKind or heroKind(h)
    local arch = Bridge.HERO_ARCHETYPE[kind] or Bridge.HERO_ARCHETYPE.sven
    local personalOwned = tonumber(ctx.ownedPersonal) or 0
    if ctx.ownedPersonal == nil and h then
        personalOwned = countGifts(self.runtime, pid, h)
    end
    local isPersonal = (candidate and candidate.kind == "personal") and 1.0 or 0.0
    local isTrans = (candidate and (candidate.transforming == true or candidate.is_transforming == true)) and 1.0 or 0.0
    local slotNorm = (isPersonal > 0.5) and clamp((tonumber(candidate.id) or tonumber(candidate.slot) or 1) / 4.0, 0.0, 1.0) or 0.0
    local cid = tostring((candidate and candidate.id) or "")
    local cCombat = (isPersonal < 0.5 and COMMON_COMBAT[cid]) and 1.0 or 0.0
    local cEcon = (isPersonal < 0.5 and COMMON_ECON[cid]) and 1.0 or 0.0
    local draftStage = clamp((tonumber(ctx.stage) or 1) / 3.0, 0.0, 1.0)
    local teamAvgHp = clamp(tonumber(ctx.teamAvgHp) or 1.0, 0.0, 1.0)
    local hasBossNext = ctx.hasBossNext and 1.0 or 0.0

    return json.array({
        isPersonal,
        isTrans,
        slotNorm,
        cCombat,
        cEcon,
        arch.melee and 1.0 or 0.0,
        arch.ranged and 1.0 or 0.0,
        arch.support and 1.0 or 0.0,
        draftStage,
        clamp(personalOwned / 2.0, 0.0, 1.0),
        teamAvgHp,
        hasBossNext,
    })
end

function Bridge:buildDraftCandidatesFeatures(pid, offered, ctx)
    local out = {}
    for i = 1, #(offered or {}) do
        out[i] = self:buildDraftCandidateFeatures(pid, offered[i], ctx)
    end
    return json.array(out)
end

-- Choose 0-based gift index from candidate feature vectors (or offered candidate dicts).
function Bridge:pickGift(candFeats, opts)
    opts = opts or {}
    if type(candFeats) ~= "table" or #candFeats == 0 then return 0 end
    if self.policyLoaded and self.policy and type(self.policy.pickGift) == "function" then
        local ok, idx = pcall(self.policy.pickGift, candFeats)
        if ok and type(idx) == "number" then
            local c = math.floor(idx)
            if c >= 0 and c < #candFeats then
                return c
            end
        end
    end
    -- Deterministic fallback: prefer transforming personal gift, then personal gift, then combat common gift
    local bestIdx, bestScore = 0, -math.huge
    for i = 1, #candFeats do
        local f = candFeats[i]
        local sc = 0.0
        if type(f) == "table" then
            if f.kind ~= nil then
                sc = (f.kind == "personal" and 1.0 or 0.0)
                    + ((f.transforming == true) and 2.0 or 0.0)
                    + (COMMON_COMBAT[tostring(f.id or "")] and 0.5 or 0.0)
            else
                sc = (tonumber(f[1]) or 0.0) * 1.0
                    + (tonumber(f[2]) or 0.0) * 2.0
                    + (tonumber(f[4]) or 0.0) * 0.5
            end
        end
        if sc > bestScore then
            bestScore = sc
            bestIdx = i - 1
        end
    end
    return bestIdx
end

function Bridge:getEpisodeMetrics()
    local ep = self.ep
    local n = math.max(1, ep.decisions)
    local hasDec = ep.decisions > 0
    local ac = json.object({})
    for a = 0, Bridge.ACT_DIM - 1 do
        local k = tostring(a)
        ac[k] = self.actionCounts[k] or 0
    end
    local mixedCount = 0
    if self.mode == "mixed" then
        mixedCount = countSet(self.controlledHeroPids)
    elseif self.mode == "external" or self.mode == "lua_policy" then
        mixedCount = 4
    end
    local runtimeKills = (self.runtime and self.runtime.enemyKills) or ep.enemyKills
    local runtimeDeaths = (self.runtime and self.runtime.heroDeaths) or ep.heroDeaths
    local botOrders = (self.mode == "scripted" and self.heroBots and self.heroBots.ordersSent) or 0
    local botCasts = (self.mode == "scripted" and self.heroBots and self.heroBots.castsSent) or 0

    return {
        decisions = ep.decisions,
        mean_reward = hasDec and (ep.rewardSum / n) or 0.0,
        total_reward = ep.rewardSum,
        r_combat_progress = hasDec and (ep.rCombatSum / n) or 0.0,
        r_survival_dodge = hasDec and (ep.rSurvSum / n) or 0.0,
        r_teamwork_role = hasDec and (ep.rTeamSum / n) or 0.0,
        r_ability_usage = hasDec and (ep.rAbilitySum / n) or 0.0,
        hazard_dodge_rate = (ep.hazardOpportunities > 0) and (ep.hazardDodges / ep.hazardOpportunities) or 1.0,
        hazard_exposure_rate = hasDec and (ep.hazardExposureCount / n) or 0.0,
        ability_casts = ep.abilityCasts + botCasts,
        ability_hits = ep.abilityHits,
        ally_heals_or_peels = ep.allyHealsOrPeels,
        orders_sent = ep.ordersSent + botOrders,
        scripted_fallbacks = ep.scriptedFallbacks,
        hero_deaths = runtimeDeaths,
        enemy_kills = runtimeKills,
        boss_kills = ep.bossKills,
        victory = ep.victory == true,
        action_counts = ac,
        policy_mode = self.mode,
        policy_loaded = self.policyLoaded,
        policy_load_count = self.policyLoadCount or 0,
        mixed_learned_count = mixedCount,
    }
end

Bridge.HERO_SLOT_SPECS = HERO_SLOT_SPECS
return Bridge
