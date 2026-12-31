-- Deterministic Headless Source 2 Lua API Emulation Layer (Winter Coop Simulation Lab)
-- Emulates clock, Park-Miller PRNG, unified sorted context thinks, real Valve KV parsing,
-- kinematics with turn rate & hull separation, auto-attack FSM, lethal ApplyDamage,
-- Lua modifier engine (including MOTION_HORIZONTAL/VERTICAL/BOTH), ability casting,
-- active tracking & linear ProjectileManager, and real map_nav / GridNav integration.

local bit = bit or rawget(_G, "bit")
if not bit then
    -- Minimal pure-Lua 32-bit bitwise fallback for non-LuaJIT Lua 5.1 interpreters
    bit = {}
    function bit.band(a, b)
        local r, p = 0, 1
        a, b = math.floor(a or 0), math.floor(b or 0)
        for _ = 0, 31 do
            local aa, bb = a % 2, b % 2
            if aa == 1 and bb == 1 then r = r + p end
            a = (a - aa) / 2
            b = (b - bb) / 2
            p = p * 2
        end
        return r
    end
    function bit.bor(a, b)
        local r, p = 0, 1
        a, b = math.floor(a or 0), math.floor(b or 0)
        for _ = 0, 31 do
            local aa, bb = a % 2, b % 2
            if aa == 1 or bb == 1 then r = r + p end
            a = (a - aa) / 2
            b = (b - bb) / 2
            p = p * 2
        end
        return r
    end
end

local S2Adapter = {}

-- ============================================================================
-- Valve KeyValues Parser
-- ============================================================================

local function parseKVFile(fullPath)
    local fh = io.open(fullPath, "rb")
    if not fh then return {} end
    local text = fh:read("*a")
    fh:close()
    -- Strip optional UTF-8 BOM
    if text:sub(1, 3) == "\239\187\191" then
        text = text:sub(4)
    end
    local tokens = {}
    local i, n = 1, #text
    while i <= n do
        local c = text:sub(i, i)
        if c == " " or c == "\t" or c == "\r" or c == "\n" then
            i = i + 1
        elseif c == "/" and text:sub(i + 1, i + 1) == "/" then
            local nl = text:find("\n", i, true)
            i = nl and (nl + 1) or (n + 1)
        elseif c == "{" or c == "}" then
            tokens[#tokens + 1] = c
            i = i + 1
        elseif c == '"' then
            local j = i + 1
            local buf = {}
            while j <= n do
                local ch = text:sub(j, j)
                if ch == "\\" and j < n then
                    buf[#buf + 1] = text:sub(j + 1, j + 1)
                    j = j + 2
                elseif ch == '"' then
                    j = j + 1
                    break
                else
                    buf[#buf + 1] = ch
                    j = j + 1
                end
            end
            tokens[#tokens + 1] = { str = table.concat(buf) }
            i = j
        else
            local j = i
            while j <= n and not text:sub(j, j):match("[%s{}\"]") do j = j + 1 end
            tokens[#tokens + 1] = { str = text:sub(i, j - 1) }
            i = j
        end
    end
    local idx = 1
    local function parseBlock()
        local t = {}
        while idx <= #tokens do
            local tok = tokens[idx]
            if tok == "}" then
                idx = idx + 1
                return t
            end
            if type(tok) ~= "table" then
                idx = idx + 1
            else
                local key = tok.str
                idx = idx + 1
                local val = tokens[idx]
                if val == "{" then
                    idx = idx + 1
                    t[key] = parseBlock()
                elseif type(val) == "table" then
                    idx = idx + 1
                    t[key] = val.str
                end
            end
        end
        return t
    end
    local root = parseBlock()
    local firstKey, firstVal = next(root)
    if firstKey and next(root, firstKey) == nil and type(firstVal) == "table" then
        return firstVal
    end
    return root
end

local function parseLevelValue(raw, level, defaultVal)
    if raw == nil then return defaultVal end
    if type(raw) == "number" then return raw end
    local s = tostring(raw)
    if s == "" then return defaultVal end
    local vals = {}
    for tok in s:gmatch("[^%s]+") do
        local num = tonumber(tok)
        if num ~= nil then vals[#vals + 1] = num end
    end
    if #vals == 0 then return defaultVal end
    local idx = math.max(1, math.min(#vals, math.floor(level or 1)))
    return vals[idx]
end

local function parseTableLevelValue(tblOrNum, level, defaultVal)
    if tblOrNum == nil then return defaultVal end
    if type(tblOrNum) == "number" then return tblOrNum end
    if type(tblOrNum) == "table" then
        local idx = math.max(1, math.min(#tblOrNum, math.floor(level or 1)))
        return tblOrNum[idx] ~= nil and tblOrNum[idx] or defaultVal
    end
    return parseLevelValue(tblOrNum, level, defaultVal)
end

-- ============================================================================
-- Compact Base Dota 2 Data (7 Stage-4 Heroes & Their Original Abilities)
-- ============================================================================

local HERO_BASE_STATS = {
    npc_dota_hero_juggernaut = {
        hp = 1850, hpRegen = 7.5, mana = 820, manaRegen = 3.8,
        armor = 13, mr = 25, dmgMin = 112, dmgMax = 118,
        attackRate = 1.15, attackPoint = 0.33, attackRange = 150,
        projSpeed = 0, projModel = "", moveSpeed = 330, hull = 24,
        ranged = false, turnRate = 0.9, str = 62, agi = 84, int = 38,
    },
    npc_dota_hero_puck = {
        hp = 1420, hpRegen = 5.0, mana = 1380, manaRegen = 7.5,
        armor = 8, mr = 25, dmgMin = 84, dmgMax = 94,
        attackRate = 1.35, attackPoint = 0.30, attackRange = 550,
        projSpeed = 900, projModel = "particles/units/heroes/hero_puck/puck_base_attack.vpcf",
        moveSpeed = 315, hull = 24, ranged = true, turnRate = 0.9,
        str = 46, agi = 54, int = 86,
    },
    npc_dota_hero_bounty_hunter = {
        hp = 1620, hpRegen = 6.0, mana = 900, manaRegen = 4.5,
        armor = 12, mr = 25, dmgMin = 98, dmgMax = 110,
        attackRate = 1.22, attackPoint = 0.32, attackRange = 150,
        projSpeed = 0, projModel = "", moveSpeed = 345, hull = 24,
        ranged = false, turnRate = 0.9, str = 54, agi = 74, int = 44,
    },
    npc_dota_hero_sven = {
        hp = 2250, hpRegen = 8.5, mana = 760, manaRegen = 3.5,
        armor = 15, mr = 25, dmgMin = 135, dmgMax = 145,
        attackRate = 1.35, attackPoint = 0.40, attackRange = 150,
        projSpeed = 0, projModel = "", moveSpeed = 335, hull = 24,
        ranged = false, turnRate = 0.7, str = 88, agi = 48, int = 36,
    },
    npc_dota_hero_drow_ranger = {
        hp = 1460, hpRegen = 5.0, mana = 740, manaRegen = 3.5,
        armor = 10, mr = 25, dmgMin = 108, dmgMax = 118,
        attackRate = 1.12, attackPoint = 0.30, attackRange = 625,
        projSpeed = 1250, projModel = "particles/units/heroes/hero_drow/drow_base_attack.vpcf",
        moveSpeed = 300, hull = 24, ranged = true, turnRate = 0.7,
        str = 48, agi = 88, int = 34,
    },
    npc_dota_hero_wisp = {
        hp = 1720, hpRegen = 6.5, mana = 980, manaRegen = 5.5,
        armor = 8, mr = 25, dmgMin = 78, dmgMax = 88,
        attackRate = 1.25, attackPoint = 0.30, attackRange = 500,
        projSpeed = 1200, projModel = "particles/units/heroes/hero_wisp/wisp_base_attack.vpcf",
        moveSpeed = 320, hull = 24, ranged = true, turnRate = 0.7,
        str = 64, agi = 46, int = 60,
    },
    npc_dota_hero_pudge = {
        hp = 2950, hpRegen = 11.0, mana = 680, manaRegen = 3.2,
        armor = 10, mr = 25, dmgMin = 124, dmgMax = 134,
        attackRate = 1.45, attackPoint = 0.50, attackRange = 175,
        projSpeed = 0, projModel = "", moveSpeed = 285, hull = 24,
        ranged = false, turnRate = 0.7, str = 116, agi = 34, int = 32,
    },
    npc_dota_hero_lich = {
        hp = 1520, hpRegen = 5.5, mana = 1320, manaRegen = 7.2,
        armor = 9, mr = 25, dmgMin = 88, dmgMax = 96,
        attackRate = 1.38, attackPoint = 0.46, attackRange = 550,
        projSpeed = 900, projModel = "particles/units/heroes/hero_lich/lich_base_attack.vpcf",
        moveSpeed = 305, hull = 24, ranged = true, turnRate = 0.7,
        str = 50, agi = 42, int = 92,
    },
    npc_dota_hero_lycan = {
        hp = 2120, hpRegen = 8.0, mana = 760, manaRegen = 3.8,
        armor = 13, mr = 25, dmgMin = 116, dmgMax = 126,
        attackRate = 1.25, attackPoint = 0.55, attackRange = 150,
        projSpeed = 0, projModel = "", moveSpeed = 320, hull = 24,
        ranged = false, turnRate = 0.6, str = 82, agi = 54, int = 44,
    },
    npc_dota_hero_techies = {
        hp = 1600, hpRegen = 5.8, mana = 1180, manaRegen = 6.5,
        armor = 11, mr = 25, dmgMin = 86, dmgMax = 94,
        attackRate = 1.40, attackPoint = 0.50, attackRange = 700,
        projSpeed = 900, projModel = "particles/units/heroes/hero_techies/techies_base_attack.vpcf",
        moveSpeed = 300, hull = 24, ranged = true, turnRate = 0.6,
        str = 54, agi = 42, int = 74,
    },
    npc_dota_hero_brewmaster = {
        hp = 2380, hpRegen = 8.8, mana = 860, manaRegen = 4.2,
        armor = 14, mr = 25, dmgMin = 120, dmgMax = 130,
        attackRate = 1.32, attackPoint = 0.35, attackRange = 150,
        projSpeed = 0, projModel = "", moveSpeed = 315, hull = 24,
        ranged = false, turnRate = 0.6, str = 88, agi = 54, int = 50,
    },
    npc_dota_hero_chen = {
        hp = 1680, hpRegen = 6.0, mana = 1240, manaRegen = 6.8,
        armor = 10, mr = 25, dmgMin = 86, dmgMax = 96,
        attackRate = 1.38, attackPoint = 0.50, attackRange = 600,
        projSpeed = 1100, projModel = "particles/units/heroes/hero_chen/chen_base_attack.vpcf",
        moveSpeed = 305, hull = 24, ranged = true, turnRate = 0.6,
        str = 60, agi = 46, int = 82,
    },
    npc_dota_hero_earth_spirit = {
        hp = 2280, hpRegen = 8.2, mana = 880, manaRegen = 4.4,
        armor = 13, mr = 25, dmgMin = 112, dmgMax = 122,
        attackRate = 1.35, attackPoint = 0.35, attackRange = 150,
        projSpeed = 0, projModel = "", moveSpeed = 305, hull = 24,
        ranged = false, turnRate = 0.6, str = 84, agi = 50, int = 52,
    },
    npc_dota_hero_templar_assassin = {
        hp = 1680, hpRegen = 6.2, mana = 820, manaRegen = 4.2,
        armor = 12, mr = 25, dmgMin = 118, dmgMax = 128,
        attackRate = 1.15, attackPoint = 0.30, attackRange = 260,
        projSpeed = 900, projModel = "particles/units/heroes/hero_templar_assassin/templar_assassin_base_attack.vpcf",
        moveSpeed = 315, hull = 24, ranged = true, turnRate = 0.7,
        str = 58, agi = 82, int = 46,
    },
    npc_dota_hero_faceless_void = {
        hp = 1920, hpRegen = 7.2, mana = 780, manaRegen = 3.6,
        armor = 14, mr = 25, dmgMin = 114, dmgMax = 124,
        attackRate = 1.16, attackPoint = 0.50, attackRange = 150,
        projSpeed = 0, projModel = "", moveSpeed = 310, hull = 24,
        ranged = false, turnRate = 1.0, str = 64, agi = 80, int = 40,
    },
    npc_dota_hero_primal_beast = {
        hp = 2850, hpRegen = 10.5, mana = 720, manaRegen = 3.5,
        armor = 14, mr = 25, dmgMin = 132, dmgMax = 142,
        attackRate = 1.48, attackPoint = 0.60, attackRange = 150,
        projSpeed = 0, projModel = "", moveSpeed = 315, hull = 24,
        ranged = false, turnRate = 0.6, str = 112, agi = 38, int = 38,
    },
    npc_dota_hero_batrider = {
        hp = 1780, hpRegen = 6.8, mana = 1040, manaRegen = 5.6,
        armor = 11, mr = 25, dmgMin = 92, dmgMax = 102,
        attackRate = 1.30, attackPoint = 0.30, attackRange = 400,
        projSpeed = 900, projModel = "particles/units/heroes/hero_batrider/batrider_base_attack.vpcf",
        moveSpeed = 325, hull = 24, ranged = true, turnRate = 0.9,
        str = 68, agi = 50, int = 68,
    },
    npc_dota_hero_silencer = {
        hp = 1600, hpRegen = 5.5, mana = 1260, manaRegen = 6.8,
        armor = 11, mr = 25, dmgMin = 100, dmgMax = 110,
        attackRate = 1.24, attackPoint = 0.50, attackRange = 600,
        projSpeed = 900, projModel = "particles/units/heroes/hero_silencer/silencer_base_attack.vpcf",
        moveSpeed = 300, hull = 24, ranged = true, turnRate = 0.6,
        str = 54, agi = 58, int = 92,
    },
}

local HERO_DEFAULT_ABILITIES = {
    npc_dota_hero_pudge = {
        { "pudge_meat_hook", 0 },
        { "pudge_rot", 0 },
        { "pudge_flesh_heap", 0 },
        { "pudge_dismember", 0 },
    },
    npc_dota_hero_drow_ranger = {
        { "drow_ranger_frost_arrows", 1 },
        { "drow_ranger_wave_of_silence", 1 },
        { "drow_ranger_multishot", 1 },
        { "drow_ranger_marksmanship", 1 },
    },
    npc_dota_hero_wisp = {
        { "wisp_tether", 1 },
        { "wisp_tether_break", 1 },
        { "wisp_spirits", 1 },
        { "wisp_spirits_in", 1 },
        { "wisp_spirits_out", 1 },
        { "wisp_overcharge", 1 },
        { "wisp_relocate", 1 },
    },
    npc_dota_hero_sven = {
        { "sven_storm_bolt", 1 },
        { "sven_great_cleave", 1 },
        { "sven_warcry", 1 },
        { "sven_gods_strength", 1 },
    },
    npc_dota_hero_juggernaut = {
        { "juggernaut_blade_fury", 1 },
        { "juggernaut_blade_dance", 1 },
        { "juggernaut_healing_ward", 1 },
        { "juggernaut_omni_slash", 1 },
    },
    npc_dota_hero_puck = {
        { "puck_illusory_orb", 1 },
        { "puck_waning_rift", 1 },
        { "puck_phase_shift", 1 },
        { "puck_ethereal_jaunt", 1 },
        { "puck_dream_coil", 1 },
    },
    npc_dota_hero_bounty_hunter = {
        { "bounty_hunter_shuriken_toss", 1 },
        { "bounty_hunter_jinada", 1 },
        { "bounty_hunter_wind_walk", 1 },
        { "bounty_hunter_track", 1 },
    },
    npc_dota_hero_lich = {
        { "lich_frost_nova", 1 },
        { "lich_frost_shield", 1 },
        { "lich_sinister_gaze", 1 },
        { "lich_chain_frost", 1 },
    },
    npc_dota_hero_lycan = {
        { "lycan_summon_wolves", 1 },
        { "lycan_howl", 1 },
        { "lycan_feral_impulse", 1 },
        { "lycan_shapeshift", 1 },
    },
    npc_dota_hero_techies = {
        { "techies_sticky_bomb", 1 },
        { "techies_reactive_tazer", 1 },
        { "techies_suicide", 1 },
        { "techies_land_mines", 1 },
    },
    npc_dota_hero_brewmaster = {
        { "brewmaster_thunder_clap", 1 },
        { "brewmaster_cinder_brew", 1 },
        { "brewmaster_drunken_brawler", 1 },
        { "brewmaster_primal_split", 1 },
    },
    npc_dota_hero_chen = {
        { "chen_penitence", 1 },
        { "chen_holy_persuasion", 1 },
        { "chen_divine_favor", 1 },
        { "chen_hand_of_god", 1 },
    },
    npc_dota_hero_earth_spirit = {
        { "earth_spirit_boulder_smash", 1 },
        { "earth_spirit_rolling_boulder", 1 },
        { "earth_spirit_geomagnetic_grip", 1 },
        { "earth_spirit_magnetize", 1 },
    },
    npc_dota_hero_templar_assassin = {
        { "templar_assassin_refraction", 1 },
        { "templar_assassin_meld", 1 },
        { "templar_assassin_psi_blades", 1 },
        { "templar_assassin_psionic_trap", 1 },
    },
    npc_dota_hero_faceless_void = {
        { "faceless_void_time_walk", 1 },
        { "faceless_void_time_dilation", 1 },
        { "faceless_void_time_lock", 1 },
        { "faceless_void_chronosphere", 1 },
    },
    npc_dota_hero_primal_beast = {
        { "primal_beast_onslaught", 1 },
        { "primal_beast_trample", 1 },
        { "primal_beast_uproar", 1 },
        { "primal_beast_rock_throw", 1 },
        { "primal_beast_pulverize", 1 },
    },
    npc_dota_hero_batrider = {
        { "batrider_sticky_napalm", 1 },
        { "batrider_flamebreak", 1 },
        { "batrider_firefly", 1 },
        { "batrider_flaming_lasso", 1 },
    },
    npc_dota_hero_silencer = {
        { "silencer_curse_of_the_silent", 1 },
        { "silencer_glaives_of_wisdom", 1 },
        { "silencer_last_word", 1 },
        { "silencer_global_silence", 1 },
    },
}

local BASE_ABILITY_KV = {
    -- Juggernaut
    juggernaut_blade_fury = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 30, 26, 22, 18 },
        manaCost = { 110, 110, 110, 110 },
        castRange = 0,
        maxLevel = 4,
        specials = {
            blade_fury_radius = 260,
            blade_fury_damage = { 90, 115, 140, 165 },
            duration = 5.0,
        },
    },
    juggernaut_omni_slash = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = { 120, 110, 100 },
        manaCost = { 200, 275, 350 },
        castRange = 350,
        maxLevel = 3,
        specials = {
            duration = { 3.0, 3.25, 3.5 },
            bonus_damage = { 30, 40, 50 },
            omni_slash_radius = 425,
        },
    },
    juggernaut_blade_dance = {
        behavior = "DOTA_ABILITY_BEHAVIOR_PASSIVE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 4,
        specials = {
            blade_dance_crit_chance = { 20, 25, 30, 35 },
            blade_dance_crit_mult = 190,
        },
    },
    juggernaut_healing_ward = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = 60, manaCost = { 140, 140, 140, 140 }, castRange = 350, maxLevel = 4,
        specials = {
            healing_ward_aura_radius = 500,
            healing_ward_heal_amount = { 2, 3, 4, 5 },
            duration = 25,
        },
    },
    -- Puck
    puck_illusory_orb = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = { 12, 11, 10, 9 },
        manaCost = { 90, 100, 110, 120 },
        castRange = 1950,
        castPoint = 0.1,
        maxLevel = 4,
        specials = {
            orb_speed = 650,
            max_distance = 1950,
            radius = 225,
            damage = { 75, 150, 225, 300 },
        },
    },
    puck_ethereal_jaunt = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 1,
        specials = {},
    },
    puck_phase_shift = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 8, 7.5, 7, 6.5 },
        manaCost = 0, castRange = 0, castPoint = 0.01, maxLevel = 4,
        specials = {
            duration = { 1.0, 1.75, 2.5, 3.25 },
        },
    },
    puck_waning_rift = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = { 16, 15, 14, 13 },
        manaCost = { 100, 110, 120, 130 },
        castRange = 400, maxLevel = 4,
        specials = {
            radius = 400,
            damage = { 70, 130, 190, 250 },
            silence_duration = { 1.5, 2.0, 2.5, 3.0 },
        },
    },
    puck_dream_coil = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = { 80, 75, 70 },
        manaCost = { 125, 175, 225 },
        castRange = 750, castPoint = 0.1, maxLevel = 3,
        specials = {
            coil_radius = 375,
            coil_break_radius = 600,
            coil_duration = { 6.0, 6.0, 6.0 },
            coil_initial_damage = { 150, 225, 300 },
            coil_break_damage = { 200, 300, 400 },
            coil_stun_duration = { 1.5, 2.25, 3.0 },
            attack_rate_pct = 90,
        },
    },
    -- Bounty Hunter
    bounty_hunter_shuriken_toss = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = 5,
        manaCost = { 75, 85, 95, 105 },
        castRange = { 375, 425, 475, 525 },
        castPoint = 0.3,
        maxLevel = 4,
        specials = {
            bonus_damage = { 100, 175, 250, 325 },
            speed = 1000,
            slow = { 25, 30, 35, 40 },
            slow_duration = 1.5,
            passthrough_width = 150,
            bounce_aoe = 1200,
        },
    },
    bounty_hunter_track = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = 4,
        manaCost = 60,
        castRange = 1000,
        maxLevel = 3,
        specials = {
            bonus_gold_self = { 130, 225, 320 },
            bonus_gold = { 40, 80, 120 },
            bonus_gold_radius = 1200,
            target_damage_amp = { 14, 18, 22 },
            duration = 30,
        },
    },
    bounty_hunter_jinada = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_AUTOCAST",
        cooldown = { 9, 7, 5, 3 },
        manaCost = 0, castRange = 150, maxLevel = 4,
        specials = {
            bonus_damage = { 70, 110, 150, 190 },
            gold_steal = { 12, 20, 28, 36 },
        },
    },
    bounty_hunter_wind_walk = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 15, 14, 13, 12 },
        manaCost = { 65, 65, 65, 65 },
        castRange = 0, maxLevel = 4,
        specials = {
            duration = { 20, 25, 30, 35 },
            fade_time = 0.25,
        },
    },
    -- Sven
    sven_storm_bolt = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = { 21, 18, 15, 12 },
        manaCost = { 110, 110, 110, 110 },
        castRange = 600,
        castPoint = 0.2,
        damage = { 95, 170, 245, 320 },
        maxLevel = 4,
        specials = {
            bolt_aoe = 255,
            bolt_speed = 1000,
            bolt_stun_duration = { 1.25, 1.5, 1.75, 2.0 },
            scepter_bonus_damage = 180,
        },
    },
    sven_great_cleave = {
        behavior = "DOTA_ABILITY_BEHAVIOR_PASSIVE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 4,
        specials = {
            great_cleave_damage = { 30, 50, 70, 90 },
            cleave_distance = 650,
        },
    },
    sven_warcry = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 32, 27, 22, 17 },
        manaCost = { 30, 40, 50, 60 },
        castRange = 0, maxLevel = 4,
        specials = {
            duration = 8.0,
            radius = 700,
            movespeed = { 10, 14, 18, 22 },
            bonus_armor = { 6, 9, 12, 15 },
        },
    },
    sven_gods_strength = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 110, 100, 90 },
        manaCost = { 100, 150, 200 },
        castRange = 0, maxLevel = 3,
        specials = {
            duration = 30.0,
            gods_strength_damage = { 110, 150, 190 },
        },
    },
    -- Drow Ranger
    drow_ranger_frost_arrows = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_AUTOCAST | DOTA_ABILITY_BEHAVIOR_ATTACK",
        cooldown = 0,
        manaCost = 12,
        castRange = 625,
        castPoint = 0.0,
        maxLevel = 4,
        specials = {
            frost_arrows_movement_speed = { -10, -25, -40, -55 },
            duration = 1.5,
            damage = { 6, 12, 18, 24 },
            frost_arrows_frost_damage = { 6, 12, 18, 24 },
            shard_stack_duration = 7,
            shard_max_stacks = 7,
            shard_bonus_damage_per_stack = 22,
            shard_regen_reduction_pct_per_stack = 13,
            shard_burst_radius = 650,
            shard_burst_damage_per_stack = 70,
            shard_burst_move_slow_pct = 40,
            shard_burst_slow_duration = 2,
        },
    },
    drow_ranger_wave_of_silence = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = { 16, 15, 14, 13 },
        manaCost = 90,
        castRange = 900,
        castPoint = 0.25,
        maxLevel = 4,
        specials = {
            wave_speed = 2000,
            wave_width = 250,
            wave_length = 900,
            silence_duration = { 3.0, 4.0, 5.0, 6.0 },
            knockback_distance_max = 450,
            knockback_duration = 0.6,
        },
    },
    drow_ranger_multishot = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_CHANNELLED",
        cooldown = { 26, 24, 22, 20 },
        manaCost = { 50, 70, 90, 110 },
        castRange = 0,
        castPoint = 0.0,
        channelTime = 1.75,
        maxLevel = 4,
        specials = {
            wave_count = 3,
            arrow_count_per_wave = 4,
            arrow_angle = 50,
            arrow_speed = 1300,
            arrow_width = 90,
            arrow_range_base = 475,
            arrow_range_multiplier = 1,
            arrow_damage_pct = { 80, 100, 120, 140 },
        },
    },
    drow_ranger_marksmanship = {
        behavior = "DOTA_ABILITY_BEHAVIOR_PASSIVE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 3,
        specials = {
            marksmanship_agility_bonus = { 30, 35, 40 },
            chance = { 20, 30, 40 },
            bonus_damage = { 50, 70, 90 },
        },
    },
    -- Io (wisp)
    wisp_tether = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = 12,
        manaCost = 40,
        castRange = 1000,
        castPoint = 0.01,
        maxLevel = 4,
        specials = {
            radius = 1000,
            tether_heal_amp = { 0.7, 0.9, 1.1, 1.3 },
            movespeed = { 6, 8, 10, 12 },
            latch_distance = 700,
        },
    },
    wisp_tether_break = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE | DOTA_ABILITY_BEHAVIOR_HIDDEN",
        cooldown = 1, manaCost = 0, castRange = 0, maxLevel = 1,
        specials = {},
    },
    wisp_spirits = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 26, 24, 22, 20 },
        manaCost = { 120, 130, 140, 150 },
        castRange = 0, maxLevel = 4,
        specials = {
            spirit_duration = 15,
            hero_hit_radius = 110,
            hero_damage = { 25, 50, 75, 100 },
            creep_damage = { 10, 20, 30, 40 },
        },
    },
    wisp_spirits_in = {
        behavior = "DOTA_ABILITY_BEHAVIOR_TOGGLE | DOTA_ABILITY_BEHAVIOR_IMMEDIATE | DOTA_ABILITY_BEHAVIOR_HIDDEN",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 1,
        specials = {},
    },
    wisp_spirits_out = {
        behavior = "DOTA_ABILITY_BEHAVIOR_TOGGLE | DOTA_ABILITY_BEHAVIOR_IMMEDIATE | DOTA_ABILITY_BEHAVIOR_HIDDEN",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 1,
        specials = {},
    },
    wisp_overcharge = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 25, 22, 19, 16 },
        manaCost = { 40, 50, 60, 70 },
        castRange = 0, maxLevel = 4,
        specials = {
            bonus_attack_speed = { 50, 70, 90, 110 },
            bonus_spell_amp = { 8, 10, 12, 14 },
            hp_regen = { 0.5, 0.6, 0.7, 0.8 },
            duration = 8.0,
        },
    },
    wisp_relocate = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = { 100, 90, 80 },
        manaCost = 175,
        castRange = 0, maxLevel = 3,
        specials = {
            cast_delay = 3.5,
            return_time = 12.0,
        },
    },
    -- Pudge
    pudge_meat_hook = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = { 18, 16, 14, 12 },
        manaCost = 110,
        castRange = { 1300, 1300, 1300, 1300 },
        castPoint = 0.3,
        maxLevel = 4,
        specials = {
            damage = { 150, 220, 290, 360 },
            hook_speed = 1450,
            hook_width = 100,
            hook_distance = 1300,
        },
    },
    pudge_rot = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_TOGGLE | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 4,
        specials = {
            rot_radius = 250,
            rot_slow = { -14, -20, -26, -32 },
            rot_damage = { 30, 60, 90, 120 },
            rot_tick = 0.2,
        },
    },
    pudge_flesh_heap = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 20, 18, 16, 14 },
        manaCost = { 35, 40, 45, 50 },
        castRange = 0, maxLevel = 4,
        specials = {
            damage_block = { 8, 14, 20, 26 },
            duration = 6.0,
            flesh_heap_strength_buff_amount = { 1.1, 1.4, 1.7, 2.0 },
        },
    },
    pudge_dismember = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_CHANNELLED",
        cooldown = { 30, 25, 20 },
        manaCost = { 100, 130, 170 },
        castRange = 160,
        castPoint = 0.3,
        channelTime = { 2.75, 2.75, 2.75 },
        maxLevel = 3,
        specials = {
            dismember_damage = { 80, 100, 120 },
            strength_damage = { 0.3, 0.6, 0.9 },
            ticks = 6,
        },
    },
    -- Lich
    lich_frost_nova = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = 7,
        manaCost = { 110, 130, 150, 170 },
        castRange = 600,
        maxLevel = 4,
        specials = {
            radius = 200,
            aoe_damage = { 80, 120, 160, 200 },
            damage = { 40, 80, 120, 160 },
            slow_movement_speed = -30,
            duration = 4.0,
        },
    },
    lich_frost_shield = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = { 30, 25, 20, 15 },
        manaCost = { 100, 110, 120, 130 },
        castRange = 800,
        maxLevel = 4,
        specials = {
            damage_reduction = { 30, 40, 50, 60 },
            damage = { 20, 30, 40, 50 },
            radius = 600,
            duration = 6.0,
        },
    },
    lich_sinister_gaze = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_CHANNELLED",
        cooldown = { 24, 21, 18, 15 },
        manaCost = { 50, 60, 70, 80 },
        castRange = 600,
        channelTime = { 1.3, 1.6, 1.9, 2.2 },
        maxLevel = 4,
        specials = { duration = { 1.3, 1.6, 1.9, 2.2 } },
    },
    lich_chain_frost = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 100, 80, 60 },
        manaCost = { 180, 300, 420 },
        castRange = 750,
        maxLevel = 3,
        specials = {
            damage = { 250, 400, 550 },
            jumps = { 10, 10, 10 },
            jump_range = 600,
            projectile_speed = 850,
        },
    },
    -- Lycan
    lycan_summon_wolves = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        cooldown = 30,
        manaCost = { 115, 120, 125, 130 },
        castRange = 0,
        maxLevel = 4,
        specials = {
            wolf_count = 2,
            wolf_duration = 55,
            wolf_damage = { 25, 36, 48, 60 },
            wolf_hp = { 320, 380, 440, 500 },
        },
    },
    lycan_howl = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        cooldown = { 22, 20, 18, 16 },
        manaCost = { 35, 40, 45, 50 },
        castRange = 0,
        maxLevel = 4,
        specials = {
            radius = 2000,
            armor = { -4, -5, -6, -7 },
            attack_damage_reduction = { -25, -30, -35, -40 },
            duration = 8.0,
        },
    },
    lycan_feral_impulse = {
        behavior = "DOTA_ABILITY_BEHAVIOR_PASSIVE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 4,
        specials = {
            bonus_damage = { 14, 26, 38, 50 },
            bonus_hp_regen = { 2, 4, 6, 8 },
        },
    },
    lycan_shapeshift = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 110, 95, 80 },
        manaCost = 100,
        castRange = 0,
        maxLevel = 3,
        specials = {
            duration = { 20, 24, 28 },
            speed = 550,
            bonus_health = { 200, 300, 400 },
        },
    },
    -- Techies
    techies_sticky_bomb = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = { 12, 10, 8, 6 },
        manaCost = { 100, 115, 130, 145 },
        castRange = 1000,
        maxLevel = 4,
        specials = {
            damage = { 90, 160, 230, 300 },
            radius = 250,
            duration = 2.0,
            slow = -25,
        },
    },
    techies_reactive_tazer = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        cooldown = { 28, 24, 20, 16 },
        manaCost = 60,
        castRange = 0,
        maxLevel = 4,
        specials = {
            stun_radius = 400,
            disarm_duration = { 2.4, 2.7, 3.0, 3.3 },
            damage = { 75, 125, 175, 225 },
            duration = 6.0,
        },
    },
    techies_suicide = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = { 39, 36, 33, 30 },
        manaCost = { 100, 125, 150, 175 },
        castRange = 1000,
        maxLevel = 4,
        specials = {
            damage = { 200, 300, 400, 500 },
            radius = 400,
            silence_duration = { 4, 5, 6, 7 },
        },
    },
    techies_land_mines = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 19, 17, 15 },
        manaCost = { 110, 140, 170 },
        castRange = 400,
        maxLevel = 3,
        specials = {
            damage = { 400, 575, 750 },
            radius = 500,
        },
    },
    -- Brewmaster
    brewmaster_thunder_clap = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        cooldown = { 16, 15, 14, 13 },
        manaCost = { 90, 100, 110, 120 },
        castRange = 0,
        maxLevel = 4,
        specials = {
            radius = 400,
            damage = { 90, 160, 230, 300 },
            movement_slow = -25,
            duration = 4.0,
        },
    },
    brewmaster_cinder_brew = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = { 22, 19, 16, 13 },
        manaCost = 80,
        castRange = 850,
        maxLevel = 4,
        specials = {
            radius = 400,
            total_damage = { 80, 140, 200, 260 },
            movement_slow = -24,
            duration = 5.0,
        },
    },
    brewmaster_drunken_brawler = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 4,
        specials = { bonus_armor = { 1, 3, 5, 7 }, duration = 6.0 },
    },
    brewmaster_primal_split = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 120, 110, 100 },
        manaCost = { 125, 150, 175 },
        castRange = 0,
        maxLevel = 3,
        specials = { duration = { 16, 18, 20 } },
    },
    -- Chen
    chen_penitence = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = { 14, 13, 12, 11 },
        manaCost = { 70, 75, 80, 85 },
        castRange = 800,
        maxLevel = 4,
        specials = {
            bonus_movement_speed = { -15, -20, -25, -30 },
            bonus_attack_speed = { 25, 50, 75, 100 },
            speed = 1200,
            duration = 6.0,
        },
    },
    chen_holy_persuasion = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = 15,
        manaCost = { 70, 90, 110, 130 },
        castRange = 600,
        maxLevel = 4,
        specials = {
            health_min = { 400, 550, 700, 850 },
            damage_bonus = { 12, 20, 28, 36 },
        },
    },
    chen_divine_favor = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = { 18, 16, 14, 12 },
        manaCost = 50,
        castRange = 800,
        maxLevel = 4,
        specials = {
            armor = { 6, 9, 12, 15 },
            heal_rate = { 10, 15, 20, 25 },
            aura_radius = 1200,
            duration = 8.0,
        },
    },
    chen_hand_of_god = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 140, 120, 100 },
        manaCost = { 250, 350, 450 },
        castRange = 0,
        maxLevel = 3,
        specials = {
            heal_amount = { 200, 350, 500 },
            hot_duration = 10,
        },
    },
    -- Earth Spirit
    earth_spirit_boulder_smash = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = { 22, 18, 14, 10 },
        manaCost = 100,
        castRange = 300,
        maxLevel = 4,
        specials = {
            rock_damage = { 120, 180, 240, 300 },
            rock_distance = 1200,
            slow = -50,
            duration = 2.0,
        },
    },
    earth_spirit_rolling_boulder = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = { 16, 12, 8, 4 },
        manaCost = 70,
        castRange = 800,
        maxLevel = 4,
        specials = {
            damage = { 60, 90, 120, 150 },
            stun_duration = { 0.8, 1.0, 1.2, 1.4 },
            distance = 750,
            radius = 160,
        },
    },
    earth_spirit_geomagnetic_grip = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = 13,
        manaCost = 75,
        castRange = 1100,
        maxLevel = 4,
        specials = {
            rock_damage = { 50, 100, 150, 200 },
            duration = { 2.0, 2.5, 3.0, 3.5 },
            radius = 180,
        },
    },
    earth_spirit_stone_caller = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = 0,
        manaCost = 0,
        castRange = 1100,
        maxLevel = 1,
        specials = {
            duration = 120.0,
        },
    },
    earth_spirit_magnetize = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 100, 90, 80 },
        manaCost = 100,
        castRange = 0,
        maxLevel = 3,
        specials = {
            cast_radius = 350,
            damage_per_second = { 45, 85, 125 },
            damage_duration = 6.0,
        },
    },
    -- Templar Assassin
    templar_assassin_refraction = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = 16,
        manaCost = 85,
        castRange = 0,
        maxLevel = 4,
        specials = {
            instances = { 3, 4, 5, 6 },
            bonus_damage = { 25, 45, 65, 85 },
            duration = 17.0,
        },
    },
    templar_assassin_meld = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = { 11, 9, 7, 5 },
        manaCost = { 35, 40, 45, 50 },
        castRange = 0,
        maxLevel = 4,
        specials = {
            bonus_damage = { 70, 115, 160, 205 },
            bonus_armor = { -3, -4.5, -6, -7.5 },
            duration = 10.0,
        },
    },
    templar_assassin_psi_blades = {
        behavior = "DOTA_ABILITY_BEHAVIOR_PASSIVE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 4,
        specials = {
            bonus_attack_range = { 80, 130, 180, 230 },
            attack_spill_range = { 550, 600, 650, 700 },
            attack_spill_pct = 100,
        },
    },
    templar_assassin_psionic_trap = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 11, 8, 5 },
        manaCost = 15,
        castRange = 1800,
        maxLevel = 3,
        specials = {
            trap_radius = 400,
            trap_bonus_damage = { 250, 350, 450 },
            movement_speed_min = 30,
        },
    },
    -- Faceless Void
    faceless_void_time_walk = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = { 24, 18, 12, 6 },
        manaCost = 40,
        castRange = 650,
        maxLevel = 4,
        specials = { range = 650, speed = 2400 },
    },
    faceless_void_time_dilation = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        cooldown = { 28, 24, 20, 16 },
        manaCost = { 60, 70, 80, 90 },
        castRange = 0,
        maxLevel = 4,
        specials = {
            radius = 775,
            duration = { 8, 9, 10, 11 },
            dps = { 20, 30, 40, 50 },
            slow = -12,
        },
    },
    faceless_void_time_lock = {
        behavior = "DOTA_ABILITY_BEHAVIOR_PASSIVE",
        cooldown = 0, manaCost = 0, castRange = 0, maxLevel = 4,
        specials = {
            chance_pct = { 12, 16, 20, 24 },
            bonus_damage = { 15, 25, 35, 45 },
            duration = 0.65,
        },
    },
    faceless_void_chronosphere = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 150, 130, 110 },
        manaCost = { 150, 225, 300 },
        castRange = 500,
        maxLevel = 3,
        specials = {
            radius = 500,
            duration = { 3.75, 4.25, 4.75 },
        },
    },
    -- Primal Beast
    primal_beast_onslaught = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT",
        cooldown = { 24, 21, 18, 15 },
        manaCost = 100,
        castRange = 1200,
        maxLevel = 4,
        specials = {
            knockback_damage = { 100, 180, 260, 340 },
            stun_duration = { 1.0, 1.3, 1.6, 1.9 },
            chargeup_radius = 190,
        },
    },
    primal_beast_trample = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        cooldown = { 28, 26, 24, 22 },
        manaCost = { 90, 95, 100, 105 },
        castRange = 0,
        maxLevel = 4,
        specials = {
            effect_radius = 250,
            base_damage = { 30, 45, 60, 75 },
            duration = 5.5,
        },
    },
    primal_beast_uproar = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        cooldown = 12,
        manaCost = 0,
        castRange = 0,
        maxLevel = 4,
        specials = {
            roar_duration = 7.0,
            radius = 900,
            bonus_damage_per_stack = { 10, 20, 30, 40 },
            armor_per_stack = { 1, 2, 3, 4 },
        },
    },
    primal_beast_rock_throw = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = 20,
        manaCost = 100,
        castRange = 1200,
        maxLevel = 1,
        specials = {
            impact_radius = 250,
            base_damage = 275,
            stun_duration = 1.5,
        },
    },
    primal_beast_pulverize = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_CHANNELLED",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 38, 34, 30 },
        manaCost = { 100, 115, 130 },
        castRange = 200,
        channelTime = { 2.3, 2.3, 2.3 },
        maxLevel = 3,
        specials = {
            damage = { 150, 215, 280 },
            splash_radius = 600,
            stun_duration = 1.0,
        },
    },
    -- Batrider
    batrider_sticky_napalm = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = 3,
        manaCost = 20,
        castRange = 700,
        maxLevel = 4,
        specials = {
            radius = 375,
            damage = { 6, 12, 18, 24 },
            movement_speed_pct = { -2, -3, -4, -5 },
            duration = 6.0,
        },
    },
    batrider_flamebreak = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = { 18, 17, 16, 15 },
        manaCost = 110,
        castRange = 1300,
        maxLevel = 4,
        specials = {
            explosion_radius = 400,
            damage_impact = { 40, 70, 100, 130 },
            damage_per_second = { 15, 20, 25, 30 },
            damage_duration = 3.0,
            knockback_distance = 120,
            knockback_duration = 0.25,
            knockback_height = 60,
            speed = 1200,
        },
    },
    batrider_firefly = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        cooldown = { 48, 43, 38, 33 },
        manaCost = 125,
        castRange = 0,
        maxLevel = 4,
        specials = {
            damage_per_second = { 25, 45, 65, 85 },
            radius = 200,
            duration = 15.0,
        },
    },
    batrider_flaming_lasso = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 100, 85, 70 },
        manaCost = { 150, 175, 200 },
        castRange = 200,
        maxLevel = 3,
        specials = { duration = { 2.5, 3.0, 3.5 } },
    },
    -- Silencer
    silencer_curse_of_the_silent = {
        behavior = "DOTA_ABILITY_BEHAVIOR_POINT | DOTA_ABILITY_BEHAVIOR_AOE",
        cooldown = { 20, 18, 16, 14 },
        manaCost = { 125, 135, 145, 155 },
        castRange = 1000,
        maxLevel = 4,
        specials = {
            radius = 425,
            damage = { 18, 28, 38, 48 },
            movespeed = -15,
            duration = 6.0,
        },
    },
    silencer_glaives_of_wisdom = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET | DOTA_ABILITY_BEHAVIOR_AUTOCAST | DOTA_ABILITY_BEHAVIOR_ATTACK",
        cooldown = 0,
        manaCost = 20,
        castRange = 600,
        maxLevel = 4,
        specials = {
            intellect_damage_pct = { 25, 45, 65, 85 },
            bounce_range = 600,
            bounce_count = 1,
        },
    },
    silencer_last_word = {
        behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        cooldown = { 22, 18, 14, 10 },
        manaCost = 100,
        castRange = 900,
        maxLevel = 4,
        specials = {
            damage = { 120, 160, 200, 240 },
            int_multiplier = { 1.0, 1.5, 2.0, 2.5 },
            duration = 4.0,
        },
    },
    silencer_global_silence = {
        behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        abilityType = "ABILITY_TYPE_ULTIMATE",
        cooldown = { 130, 115, 100 },
        manaCost = { 250, 350, 450 },
        castRange = 0,
        maxLevel = 3,
        specials = { duration = { 4.5, 5.25, 6.0 } },
    },
}

local HULL_BY_NAME = {
    DOTA_HULL_SIZE_SMALL = 16,
    DOTA_HULL_SIZE_REGULAR = 24,
    DOTA_HULL_SIZE_SIEGE = 32,
    DOTA_HULL_SIZE_HERO = 24,
    DOTA_HULL_SIZE_HUGE = 48,
    DOTA_HULL_SIZE_TOWER = 80,
    DOTA_HULL_SIZE_BUILDING = 96,
}

-- ============================================================================
-- Adapter Factory
-- ============================================================================

local function angleDiff(target, cur)
    local d = (target - cur) % (math.pi * 2)
    if d > math.pi then d = d - math.pi * 2 end
    return d
end

local function clamp(v, lo, hi)
    if type(v) ~= "number" or v ~= v then return lo end
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function S2Adapter.new(opts)
    opts = opts or {}
    local addonRoot = (opts.addonRoot or ""):gsub("\\", "/"):gsub("/+$", "")
    local mapNav = opts.mapNav
    local subStep = math.max(0.01, tonumber(opts.subStep) or 0.05)

    local physics = {
        turnRateScale = 1.0,
        moveSpeedScale = 1.0,
        windupScale = 1.0,
        hullSeparation = true,
    }
    if opts.physics then
        for k, v in pairs(opts.physics) do physics[k] = v end
    end

    -- Mutable simulation state
    local now = 10.0
    local nextEntIdx = 100
    local nextThinkSeq = 0
    local nextProjId = 1
    local nextParticleId = 1
    local nextAttackRecord = 1
    local nextListenerToken = 1
    local damageDepth = 0

    local MOD_PRIME = 2147483647
    local MUL_PRIME = 48271
    local rngState = 1234567

    local unitList = {}
    local entitiesByIdx = {}
    local namedEntities = {}     -- [name] = ent (includes et_tile_0_0..7_7 func_brush)
    local brushList = {}         -- deterministic list of func_brush entities
    local tempTrees = {}         -- deterministic list of CreateTempTree* entities
    local contextThinks = {}
    local activeParticles = {}
    local activeTrackProjs = {}
    local activeLinProjs = {}
    local gameEventListeners = {}
    local customEventListeners = {}
    local linkedModifiers = {}
    local netTables = {}
    local playerHeroes = {}
    local cameraTargets = {}
    local soundLog = {}
    local eventLog = {}
    local maxEventLog = opts.maxEventLog or 256
    local unitKV = {}
    local abilityKV = {}
    local kvLoaded = false

    local damageFilterFn = nil
    local damageFilterCtx = nil
    local orderFilterFn = nil
    local orderFilterCtx = nil
    local modGainedFilterFn = nil
    local modGainedFilterCtx = nil
    local modifyGoldFilterFn = nil
    local modifyGoldFilterCtx = nil

    local stats = {
        damageDealt = 0,
        damageTaken = 0,
        heroDamageTaken = 0,
        enemyDamageTaken = 0,
        kills = 0,
        heroDeaths = 0,
        enemyKills = 0,
        runtimeErrors = 0,
        abilitiesCast = 0,
        attacksLanded = 0,
        projectilesFired = 0,
        particlesCreated = 0,
        particlesDestroyed = 0,
    }

    local function pushEventLog(kind, payload)
        eventLog[#eventLog + 1] = { t = now, kind = kind, data = payload }
        if #eventLog > maxEventLog then
            table.remove(eventLog, 1)
        end
    end

    local function rngNextInt()
        local q = 44488
        local r = 3399
        local hi = math.floor(rngState / q)
        local lo = rngState - hi * q
        local t = MUL_PRIME * lo - r * hi
        if t <= 0 then t = t + MOD_PRIME end
        rngState = t
        return t
    end

    local function rngFloat()
        return (rngNextInt() - 1) / (MOD_PRIME - 1)
    end

    local function setSeed(seed)
        local s = math.floor(math.abs(tonumber(seed) or 42)) % (MOD_PRIME - 1) + 1
        if s <= 0 or s >= MOD_PRIME then s = 1234567 end
        rngState = s
        math.randomseed(s)
        local rngMod = package.loaded["winter.rng"]
        if rngMod and rngMod.setSeed then
            rngMod.setSeed(seed)
        end
        return s
    end

    setSeed(opts.seed or 42)

    local function ensureKVLoaded()
        if kvLoaded then return end
        kvLoaded = true
        if addonRoot ~= "" then
            unitKV = parseKVFile(addonRoot .. "/scripts/npc/npc_units_custom.txt")
            abilityKV = parseKVFile(addonRoot .. "/scripts/npc/npc_abilities_custom.txt")
        end
    end

    -- Forward declarations
    local makeUnit, makeAbility, makeItem, recomputeItemBonuses, initFloorBrushes, fireGameEvent, getUnitModifiersSorted, endChannelInternal

    -- Compact Dota 2 / Winter Coop item stat & recipe catalog (matches winter/economy.lua COMPONENTS)
    local ITEM_DATA = {
        -- Tier 1 components (exact Economy.COMPONENTS match)
        item_blades_of_attack   = { cost = 450,  dmg = 9 },
        item_boots              = { cost = 500,  ms = 45 },
        item_chainmail          = { cost = 550,  armor = 4 },
        item_cloak              = { cost = 800,  mr = 20 },
        item_gloves             = { cost = 450,  as = 20 },
        item_belt_of_strength   = { cost = 450,  str = 6 },
        item_boots_of_elves     = { cost = 450,  agi = 6 },
        item_robe               = { cost = 450,  int = 6 },
        item_ring_of_health     = { cost = 700,  hpRegen = 4.5 },
        item_void_stone         = { cost = 700,  manaRegen = 1.75 },
        item_ogre_axe           = { cost = 1000, str = 10 },
        item_blade_of_alacrity  = { cost = 1000, agi = 10 },
        item_staff_of_wizardry  = { cost = 1000, int = 10 },
        item_broadsword         = { cost = 1000, dmg = 15 },
        item_claymore           = { cost = 1350, dmg = 20 },
        item_javelin            = { cost = 900,  dmg = 18 },
        item_mithril_hammer     = { cost = 1600, dmg = 24 },
        item_vitality_booster   = { cost = 1000, hp = 250 },
        item_energy_booster     = { cost = 800,  mana = 250 },
        item_point_booster      = { cost = 1200, hp = 175, mana = 175 },
        item_lifesteal          = { cost = 900,  lifesteal = 18 },
        item_helm_of_iron_will  = { cost = 975,  armor = 6, hpRegen = 5 },
        -- Tier 2 components
        item_demon_edge         = { cost = 2200, dmg = 40 },
        item_hyperstone         = { cost = 2000, as = 60 },
        item_platemail          = { cost = 1400, armor = 10 },
        item_talisman_of_evasion= { cost = 1300, armor = 3 },
        item_ultimate_orb       = { cost = 2800, str = 15, agi = 15, int = 15 },
        item_reaver             = { cost = 2800, str = 25 },
        item_eagle              = { cost = 2800, agi = 25 },
        item_mystic_staff       = { cost = 2800, int = 25 },
        -- Tier 3 components
        item_relic              = { cost = 3400, dmg = 55 },
        item_sacred_relic       = { cost = 3400, dmg = 55 },
        -- Combined / Special items (with active metadata for ExecuteOrderFromTable execution)
        item_phase_boots        = { cost = 1500, ms = 50, dmg = 18, armor = 4, active = true, cooldown = 8, manaCost = 0, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_power_treads       = { cost = 1400, ms = 45, as = 25, str = 10, agi = 10, int = 10 },
        item_lesser_crit        = { cost = 2000, dmg = 38 },
        item_greater_crit       = { cost = 5100, dmg = 92 },
        item_desolator          = { cost = 3500, dmg = 55 },
        item_blade_mail         = { cost = 2100, dmg = 18, armor = 7, active = true, cooldown = 25, manaCost = 25, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_bfury              = { cost = 4100, dmg = 50, hpRegen = 7.5, manaRegen = 2.75 },
        item_maelstrom          = { cost = 2950, dmg = 38, as = 15 },
        item_mjollnir           = { cost = 5500, dmg = 42, as = 85 },
        item_vanguard           = { cost = 1700, hp = 275, hpRegen = 6, armor = 3 },
        item_black_king_bar     = { cost = 4050, str = 12, dmg = 26, mr = 10, active = true, cooldown = 95, manaCost = 50, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_monkey_king_bar    = { cost = 4700, dmg = 65, as = 45 },
        item_butterfly          = { cost = 5450, agi = 35, dmg = 30, as = 35, armor = 5 },
        item_heart              = { cost = 5200, str = 40, hp = 300, hpRegen = 18 },
        item_assault            = { cost = 5125, armor = 15, as = 65 },
        item_shivas_guard       = { cost = 5175, int = 25, armor = 16, hpRegen = 6, active = true, cooldown = 27, manaCost = 75, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_rapier             = { cost = 5950, dmg = 220 },
        item_sange              = { cost = 2000, str = 16, hpRegen = 4 },
        item_yasha              = { cost = 2000, agi = 16, as = 15, ms = 25 },
        item_kaya               = { cost = 2000, int = 16, manaRegen = 2.5 },
        item_sange_and_yasha    = { cost = 4000, str = 18, agi = 18, as = 25, ms = 32, hpRegen = 5 },
        item_ultimate_scepter   = { cost = 4200, str = 10, agi = 10, int = 10, hp = 175, mana = 175 },
        item_ultimate_scepter_2 = { cost = 4200, str = 10, agi = 10, int = 10, hp = 175, mana = 175 },
        item_aghanims_shard     = { cost = 1400 },
        -- Active & Consumable items (Winter Coop Simulation Lab P2-B)
        item_force_staff        = { cost = 2200, int = 10, hp = 175, active = true, cooldown = 19, manaCost = 150, castRange = 550, behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET" },
        item_blink              = { cost = 2250, active = true, cooldown = 15, manaCost = 0, castRange = 1200, behavior = "DOTA_ABILITY_BEHAVIOR_POINT" },
        item_orchid             = { cost = 3275, as = 35, int = 10, manaRegen = 3.5, dmg = 20, active = true, cooldown = 18, manaCost = 100, castRange = 900, behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET" },
        item_rod_of_atos        = { cost = 2750, hp = 250, int = 12, active = true, cooldown = 18, manaCost = 50, castRange = 1100, behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET" },
        item_glimmer_cape       = { cost = 2150, mr = 25, active = true, cooldown = 12, manaCost = 90, castRange = 600, behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET" },
        item_mekansm            = { cost = 1775, armor = 4, active = true, cooldown = 45, manaCost = 150, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_ghost              = { cost = 1500, str = 5, agi = 5, int = 5, active = true, cooldown = 22, manaCost = 0, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_magic_wand         = { cost = 450, str = 3, agi = 3, int = 3, active = true, cooldown = 15, manaCost = 0, charges = 0, maxCharges = 20, chargeBased = true, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_flask              = { cost = 100, active = true, cooldown = 0, manaCost = 0, castRange = 250, charges = 1, maxCharges = 1, consumable = true, behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET" },
        item_clarity            = { cost = 50, active = true, cooldown = 0, manaCost = 0, castRange = 250, charges = 1, maxCharges = 1, consumable = true, behavior = "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET" },
        -- Winter Coop custom potions (winter/potions.lua)
        item_dark_carnival_health_potion = { cost = 0, active = true, cooldown = 0, manaCost = 0, charges = 1, maxCharges = 1, consumable = true, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_dark_carnival_mana_potion   = { cost = 0, active = true, cooldown = 0, manaCost = 0, charges = 1, maxCharges = 1, consumable = true, behavior = "DOTA_ABILITY_BEHAVIOR_NO_TARGET | DOTA_ABILITY_BEHAVIOR_IMMEDIATE" },
        item_wc_yaykin_egg      = { cost = 0 },
        item_wc_yaykin_egg_slot = { cost = 0 },
    }

    -- Automatic recipe combinations strictly aligned with winter/economy.lua Economy.COMPONENTS
    local ITEM_RECIPES = {
        { result = "item_sange",            parts = { "item_ogre_axe", "item_belt_of_strength" } },
        { result = "item_yasha",            parts = { "item_blade_of_alacrity", "item_boots_of_elves" } },
        { result = "item_kaya",             parts = { "item_staff_of_wizardry", "item_robe" } },
        { result = "item_sange_and_yasha",  parts = { "item_sange", "item_yasha" } },
        { result = "item_blade_mail",       parts = { "item_broadsword", "item_chainmail" } },
        { result = "item_lesser_crit",      parts = { "item_broadsword", "item_blades_of_attack" } },
        { result = "item_greater_crit",     parts = { "item_lesser_crit", "item_demon_edge" } },
        { result = "item_bfury",            parts = { "item_broadsword", "item_claymore" } },
        { result = "item_maelstrom",        parts = { "item_javelin", "item_mithril_hammer" } },
        { result = "item_mjollnir",         parts = { "item_maelstrom", "item_hyperstone" } },
        { result = "item_desolator",        parts = { "item_mithril_hammer", "item_mithril_hammer" } },
        { result = "item_black_king_bar",   parts = { "item_ogre_axe", "item_mithril_hammer" } },
        { result = "item_monkey_king_bar",  parts = { "item_demon_edge", "item_javelin" } },
        { result = "item_assault",          parts = { "item_platemail", "item_hyperstone" } },
        { result = "item_shivas_guard",     parts = { "item_platemail", "item_mystic_staff" } },
        { result = "item_rapier",           parts = { "item_sacred_relic", "item_demon_edge" } },
    }

    -- Vector & QAngle implementation
    local VecMT = {}
    VecMT.__index = VecMT
    local function newVector(x, y, z)
        return setmetatable({ x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }, VecMT)
    end
    function VecMT:__add(b) return newVector(self.x + b.x, self.y + b.y, self.z + b.z) end
    function VecMT:__sub(b) return newVector(self.x - b.x, self.y - b.y, self.z - b.z) end
    function VecMT:__mul(s)
        if type(self) == "number" then return newVector(self * s.x, self * s.y, self * s.z) end
        if type(s) == "table" then return newVector(self.x * s.x, self.y * s.y, self.z * s.z) end
        return newVector(self.x * s, self.y * s, self.z * s)
    end
    function VecMT:__div(s) return newVector(self.x / s, self.y / s, self.z / s) end
    function VecMT:__unm() return newVector(-self.x, -self.y, -self.z) end
    function VecMT:__eq(b)
        return type(b) == "table" and self.x == b.x and self.y == b.y and self.z == b.z
    end
    function VecMT:__tostring()
        return string.format("Vector(%.2f, %.2f, %.2f)", self.x, self.y, self.z)
    end
    function VecMT:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
    function VecMT:Length() return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z) end
    function VecMT:Normalized()
        local l = self:Length()
        if l < 1e-6 then return newVector(1, 0, 0) end
        return newVector(self.x / l, self.y / l, self.z / l)
    end
    function VecMT:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
    function VecMT:Cross(b)
        return newVector(
            self.y * b.z - self.z * b.y,
            self.z * b.x - self.x * b.z,
            self.x * b.y - self.y * b.x
        )
    end

    local function newQAngle(p, y, r)
        return newVector(p or 0, y or 0, r or 0)
    end

    local function groundZ(x, y)
        if mapNav and mapNav.getGroundZ then
            return mapNav:getGroundZ(x, y)
        end
        return -128
    end

    local function isBehaviorFlag(mask, flag)
        return bit.band(mask or 0, flag or 0) ~= 0
    end

    local function parseBehaviorString(str)
        if type(str) == "number" then return str end
        if type(str) ~= "string" or str == "" then return 0 end
        local mask = 0
        for tok in str:gmatch("[A-Z0-9_]+") do
            local val = rawget(_G, tok)
            if type(val) == "number" then
                mask = bit.bor(mask, val)
            end
        end
        return mask
    end

    local function resolveModifierClass(name)
        local cls = rawget(_G, name)
        if type(cls) == "table" then return cls end
        local link = linkedModifiers[name]
        if link and link.path then
            local modPath = link.path:gsub("\\", "/"):gsub("/", "."):gsub("%.lua$", "")
            pcall(require, modPath)
            cls = rawget(_G, name)
            if type(cls) == "table" then return cls end
            -- Also try winter.<basename> if link path used legacy wc_* prefix
            local base = modPath:match("[^%.]+$")
            if base then
                pcall(require, "winter." .. base)
                cls = rawget(_G, name)
                if type(cls) == "table" then return cls end
            end
        end
        -- Built-in standard Dota / minimal encounter fallback modifiers
        if name == "modifier_stunned" then
            return { CheckState = function() return { [MODIFIER_STATE_STUNNED] = true } end, IsDebuff = function() return true end }
        elseif name == "modifier_silence" then
            return { CheckState = function() return { [MODIFIER_STATE_SILENCED] = true } end, IsDebuff = function() return true end }
        elseif name == "modifier_rooted" or name == "modifier_wc_troll_net_root" then
            return { CheckState = function() return { [MODIFIER_STATE_ROOTED] = true } end, IsDebuff = function() return true end }
        elseif name == "modifier_disarmed" then
            return { CheckState = function() return { [MODIFIER_STATE_DISARMED] = true } end, IsDebuff = function() return true end }
        elseif name == "modifier_wc_troll_thief_flee" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function() return 25 end,
            }
        elseif name == "modifier_wc_calling_slow" or name == "modifier_wc_spirit_siphon_slow" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function() return -15 end,
                IsDebuff = function() return true end,
            }
        elseif name == "modifier_rubick_fade_bolt_debuff" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE } end,
                GetModifierPreAttack_BonusDamage = function() return -20 end,
                IsDebuff = function() return true end,
            }
        elseif name == "modifier_bounty_hunter_wind_walk" then
            return {
                CheckState = function() return { [MODIFIER_STATE_INVISIBLE] = true } end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function() return 20 end,
            }
        elseif name == "modifier_sven_warcry" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS, MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierPhysicalArmorBonus = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("bonus_armor")) or 9 end,
                GetModifierMoveSpeedBonus_Percentage = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("movespeed")) or 14 end,
            }
        elseif name == "modifier_sven_gods_strength" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE } end,
                GetModifierBaseDamageOutgoing_Percentage = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("gods_strength_damage")) or 150 end,
            }
        elseif name == "modifier_wc_gas" then
            return {
                OnCreated = function(s, kv) s._slow = tonumber(kv and kv.slow) or -24 end,
                OnRefresh = function(s, kv) if kv and kv.slow ~= nil then s._slow = tonumber(kv.slow) or s._slow end end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function(s) return s._slow or -24 end,
                IsDebuff = function() return true end,
            }
        elseif name == "modifier_drow_ranger_frost_arrows_slow" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function(s)
                    local a = s:GetAbility()
                    local v = a and a:GetSpecialValueFor("frost_arrows_movement_speed") or 0
                    return (v ~= 0) and v or -25
                end,
                IsDebuff = function() return true end,
            }
        elseif name == "modifier_pudge_rot_slow" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function(s)
                    local a = s:GetAbility()
                    local v = a and a:GetSpecialValueFor("rot_slow") or 0
                    return (v ~= 0) and v or -24
                end,
                IsDebuff = function() return true end,
            }
        elseif name == "modifier_pudge_rot" then
            return {
                IsDebuff = function() return false end,
                OnCreated = function(s) s:StartIntervalThink(0.2) end,
                OnIntervalThink = function(s)
                    local p = s:GetParent()
                    local a = s:GetAbility()
                    if not p or p:IsNull() or not p:IsAlive() then s:Destroy(); return end
                    local r = (a and a:GetSpecialValueFor("rot_radius")) or 250
                    if r <= 0 then r = 250 end
                    local dps = (a and a:GetSpecialValueFor("rot_damage")) or 60
                    if dps <= 0 then dps = 60 end
                    local foes = FindUnitsInRadius(p:GetTeamNumber(), p:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                    for i = 1, #foes do
                        local u = foes[i]
                        if u and not u:IsNull() and u:IsAlive() then
                            ApplyDamage({ victim = u, attacker = p, ability = a, damage = dps * 0.2, damage_type = DAMAGE_TYPE_MAGICAL })
                            u:AddNewModifier(p, a, "modifier_pudge_rot_slow", { duration = 0.4 })
                        end
                    end
                    -- Non-lethal self rot damage on native base rot
                    if p:GetHealth() > 1 then
                        ApplyDamage({ victim = p, attacker = p, ability = a, damage = math.min(p:GetHealth() - 1, dps * 0.2), damage_type = DAMAGE_TYPE_MAGICAL, damage_flags = DOTA_DAMAGE_FLAG_NON_LETHAL })
                    end
                end,
                OnDestroy = function(s)
                    local p = s:GetParent()
                    if p and not p:IsNull() and p.StopSound then p:StopSound("Hero_Pudge.Rot") end
                end,
            }
        elseif name == "modifier_pudge_flesh_heap" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK } end,
                GetModifierTotal_ConstantBlock = function(s)
                    local a = s:GetAbility()
                    local v = a and a:GetSpecialValueFor("damage_block") or 14
                    return (v > 0) and v or 14
                end,
            }
        elseif name == "modifier_wisp_tether_haste" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function(s)
                    local a = s:GetAbility()
                    local v = a and a:GetSpecialValueFor("movespeed") or 8
                    return (v > 0) and v or 8
                end,
            }
        elseif name == "modifier_wisp_tether" then
            return {
                OnCreated = function(s, kv)
                    s._target = kv and kv.target or nil
                    s._guard = false
                end,
                OnRefresh = function(s, kv)
                    if kv and kv.target then s._target = kv.target end
                end,
                DeclareFunctions = function() return { MODIFIER_EVENT_ON_HEALTH_GAINED, MODIFIER_EVENT_ON_MANA_GAINED } end,
                OnHealthGained = function(s, ev)
                    local p = s:GetParent()
                    local tgt = s._target
                    if s._guard or not ev or ev.unit ~= p or not tgt or tgt:IsNull() or not tgt:IsAlive() then return end
                    local a = s:GetAbility()
                    local amp = (a and a:GetSpecialValueFor("tether_heal_amp")) or 1.0
                    if amp <= 0 then amp = 1.0 end
                    local gain = (tonumber(ev.gain) or 0) * amp
                    if gain > 0 then
                        s._guard = true
                        pcall(tgt.Heal, tgt, gain, a)
                        s._guard = false
                    end
                end,
                OnManaGained = function(s, ev)
                    local p = s:GetParent()
                    local tgt = s._target
                    if s._guard or not ev or ev.unit ~= p or not tgt or tgt:IsNull() or not tgt:IsAlive() then return end
                    local a = s:GetAbility()
                    local amp = (a and a:GetSpecialValueFor("tether_heal_amp")) or 1.0
                    if amp <= 0 then amp = 1.0 end
                    local gain = (tonumber(ev.gain) or 0) * amp
                    if gain > 0 then
                        s._guard = true
                        pcall(tgt.GiveMana, tgt, gain)
                        s._guard = false
                    end
                end,
                OnDestroy = function(s)
                    local p = s:GetParent()
                    if p and not p:IsNull() and p.StopSound then p:StopSound("Hero_Wisp.Tether") end
                    if s._target and not s._target:IsNull() then
                        s._target:RemoveModifierByName("modifier_wisp_tether_haste")
                    end
                end,
            }
        elseif name == "modifier_wisp_overcharge" then
            return {
                DeclareFunctions = function()
                    return {
                        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
                        MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
                        MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
                    }
                end,
                GetModifierAttackSpeedBonus_Constant = function(s)
                    local a = s:GetAbility()
                    local v = a and a:GetSpecialValueFor("bonus_attack_speed") or 70
                    return (v > 0) and v or 70
                end,
                GetModifierSpellAmplify_Percentage = function(s)
                    local a = s:GetAbility()
                    local v = a and a:GetSpecialValueFor("bonus_spell_amp") or 10
                    return (v > 0) and v or 10
                end,
                GetModifierConstantHealthRegen = function(s)
                    local p = s:GetParent()
                    local a = s:GetAbility()
                    local pct = (a and a:GetSpecialValueFor("hp_regen")) or 0.6
                    local maxHp = (p and p.GetMaxHealth and p:GetMaxHealth()) or 1000
                    return maxHp * (pct / 100.0)
                end,
            }
        elseif name == "modifier_drow_ranger_multishot" then
            return { IsHidden = function() return true end }
        elseif name == "modifier_lich_frost_shield" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE } end,
                GetModifierIncomingDamage_Percentage = function(s)
                    local a = s:GetAbility()
                    local dr = (a and a:GetSpecialValueFor("damage_reduction")) or 40
                    return -math.abs(dr)
                end,
            }
        elseif name == "modifier_lycan_howl" then
            return {
                IsDebuff = function() return true end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS, MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE } end,
                GetModifierPhysicalArmorBonus = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("armor")) or -5 end,
                GetModifierBaseDamageOutgoing_Percentage = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("attack_damage_reduction")) or -30 end,
            }
        elseif name == "modifier_lycan_shapeshift" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE, MODIFIER_PROPERTY_HEALTH_BONUS } end,
                GetModifierMoveSpeed_Absolute = function() return 550 end,
                GetModifierHealthBonus = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("bonus_health")) or 300 end,
            }
        elseif name == "modifier_brewmaster_cinder_brew" then
            return {
                IsDebuff = function() return true end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function() return -24 end,
            }
        elseif name == "modifier_chen_penitence" then
            return {
                IsDebuff = function() return true end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function() return -20 end,
            }
        elseif name == "modifier_chen_divine_favor_armor" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS, MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT } end,
                GetModifierPhysicalArmorBonus = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("armor")) or 9 end,
                GetModifierConstantHealthRegen = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("heal_rate")) or 15 end,
            }
        elseif name == "modifier_templar_assassin_refraction_damage" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE } end,
                GetModifierPreAttack_BonusDamage = function(s) local a = s:GetAbility(); return (a and a:GetSpecialValueFor("bonus_damage")) or 50 end,
            }
        elseif name == "modifier_primal_beast_uproar" then
            return {
                DeclareFunctions = function() return { MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE, MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS } end,
                GetModifierPreAttack_BonusDamage = function(s)
                    local a = s:GetAbility()
                    local per = (a and a:GetSpecialValueFor("bonus_damage_per_stack")) or 25
                    return per * math.max(1, s:GetStackCount())
                end,
                GetModifierPhysicalArmorBonus = function(s)
                    local a = s:GetAbility()
                    local per = (a and a:GetSpecialValueFor("armor_per_stack")) or 2
                    return per * math.max(1, s:GetStackCount())
                end,
            }
        elseif name == "modifier_wc_proxy_slow" then
            return {
                IsDebuff = function() return true end,
                OnCreated = function(s, kv) s._slow = tonumber(kv and kv.slow) or -30 end,
                OnRefresh = function(s, kv) if kv and kv.slow ~= nil then s._slow = tonumber(kv.slow) or s._slow end end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function(s) return s._slow or -30 end,
            }
        elseif name == "modifier_wc_chrono_haste" then
            return {
                IsDebuff = function() return false end,
                DeclareFunctions = function()
                    return { MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT, MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
                end,
                GetModifierAttackSpeedBonus_Constant = function() return 80 end,
                GetModifierMoveSpeedBonus_Percentage = function() return 35 end,
            }
        elseif name == "modifier_batrider_sticky_napalm" then
            return {
                IsDebuff = function() return true end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function() return -12 end,
            }
        elseif name == "modifier_batrider_firefly" then
            return {
                CheckState = function() return { [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true } end,
                OnCreated = function(s) s:StartIntervalThink(0.5) end,
                OnIntervalThink = function(s)
                    local p = s:GetParent()
                    local a = s:GetAbility()
                    if not p or p:IsNull() or not p:IsAlive() then s:Destroy(); return end
                    local dps = (a and a:GetSpecialValueFor("damage_per_second")) or 45
                    local r = (a and a:GetSpecialValueFor("radius")) or 200
                    local foes = FindUnitsInRadius(p:GetTeamNumber(), p:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                    for i = 1, #foes do
                        local u = foes[i]
                        if u and not u:IsNull() and u:IsAlive() then
                            ApplyDamage({ victim = u, attacker = p, ability = a, damage = dps * 0.5, damage_type = DAMAGE_TYPE_MAGICAL })
                        end
                    end
                end,
            }
        elseif name == "modifier_silencer_curse_of_the_silent" then
            return {
                IsDebuff = function() return true end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function() return -15 end,
                OnCreated = function(s) s:StartIntervalThink(1.0) end,
                OnIntervalThink = function(s)
                    local p = s:GetParent()
                    local c = s:GetCaster()
                    local a = s:GetAbility()
                    if not p or p:IsNull() or not p:IsAlive() then s:Destroy(); return end
                    local dmg = (a and a:GetSpecialValueFor("damage")) or 28
                    if dmg > 0 and c and not c:IsNull() then
                        ApplyDamage({ victim = p, attacker = c, ability = a, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    end
                end,
            }
        elseif name == "modifier_silencer_global_silence" then
            return {
                IsDebuff = function() return true end,
                CheckState = function() return { [MODIFIER_STATE_SILENCED] = true } end,
            }
        -- Active item & stance proxy modifiers (Simulation Lab P2-B)
        elseif name == "modifier_black_king_bar_immune" then
            return {
                IsDebuff = function() return false end,
                CheckState = function()
                    return {
                        [MODIFIER_STATE_DEBUFF_IMMUNE] = true,
                        [MODIFIER_STATE_MAGIC_IMMUNE] = true,
                    }
                end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS } end,
                GetModifierMagicalResistanceBonus = function() return 60 end,
            }
        elseif name == "modifier_shivas_guard_blast" then
            return {
                IsDebuff = function() return true end,
                DeclareFunctions = function()
                    return {
                        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
                        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
                    }
                end,
                GetModifierMoveSpeedBonus_Percentage = function() return -40 end,
                GetModifierAttackSpeedBonus_Constant = function() return -45 end,
            }
        elseif name == "modifier_orchid_malevolence_debuff" then
            return {
                IsDebuff = function() return true end,
                CheckState = function() return { [MODIFIER_STATE_SILENCED] = true } end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE } end,
                GetModifierIncomingDamage_Percentage = function() return 20 end,
            }
        elseif name == "modifier_rod_of_atos_debuff" then
            return {
                IsDebuff = function() return true end,
                CheckState = function() return { [MODIFIER_STATE_ROOTED] = true } end,
            }
        elseif name == "modifier_item_glimmer_cape_fade" then
            return {
                IsDebuff = function() return false end,
                OnCreated = function(s, kv) s._barrier = tonumber(kv and kv.barrier) or 300 end,
                OnRefresh = function(s, kv) s._barrier = tonumber(kv and kv.barrier) or 300 end,
                CheckState = function() return { [MODIFIER_STATE_INVISIBLE] = true } end,
                DeclareFunctions = function()
                    return {
                        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
                        MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK,
                    }
                end,
                GetModifierMagicalResistanceBonus = function() return 40 end,
                GetModifierTotal_ConstantBlock = function(s, ev)
                    if not ev or ev.damage_type ~= DAMAGE_TYPE_MAGICAL or (s._barrier or 0) <= 0 then return 0 end
                    local blk = math.min(s._barrier, ev.damage or 0)
                    s._barrier = s._barrier - blk
                    return blk
                end,
            }
        elseif name == "modifier_item_mekansm_aura_armor" then
            return {
                IsDebuff = function() return false end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS } end,
                GetModifierPhysicalArmorBonus = function() return 2 end,
            }
        elseif name == "modifier_ghost_state" then
            return {
                IsDebuff = function() return false end,
                CheckState = function() return { [MODIFIER_STATE_ATTACK_IMMUNE] = true } end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE } end,
                GetModifierIncomingDamage_Percentage = function(_, ev)
                    if ev and ev.damage_type == DAMAGE_TYPE_MAGICAL then return 40 end
                    return 0
                end,
            }
        elseif name == "modifier_item_phase_boots_active" then
            return {
                IsDebuff = function() return false end,
                CheckState = function() return { [MODIFIER_STATE_NO_UNIT_COLLISION] = true } end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE } end,
                GetModifierMoveSpeedBonus_Percentage = function() return 20 end,
            }
        elseif name == "modifier_flask_healing" then
            return {
                IsDebuff = function() return false end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT } end,
                GetModifierConstantHealthRegen = function() return 30 end,
            }
        elseif name == "modifier_clarity_potion" then
            return {
                IsDebuff = function() return false end,
                DeclareFunctions = function() return { MODIFIER_PROPERTY_MANA_REGEN_CONSTANT } end,
                GetModifierConstantManaRegen = function() return 6 end,
            }
        elseif name == "modifier_brewmaster_brawler_stance" then
            return {
                IsDebuff = function() return false end,
                OnCreated = function(s, kv) s._stance = tonumber(kv and kv.stance) or 1 end,
                OnRefresh = function(s, kv) s._stance = tonumber(kv and kv.stance) or s._stance or 1 end,
                DeclareFunctions = function()
                    return {
                        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
                        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
                        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
                        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
                    }
                end,
                GetModifierPhysicalArmorBonus = function(s) return (s._stance == 1) and 6 or 0 end,
                GetModifierMagicalResistanceBonus = function(s) return (s._stance == 1) and 15 or 0 end,
                GetModifierMoveSpeedBonus_Percentage = function(s) return (s._stance == 2) and 12 or 0 end,
                GetModifierAttackSpeedBonus_Constant = function(s) return (s._stance == 3) and 35 or 0 end,
            }
        elseif name == "modifier_kill" then
            return {
                IsHidden = function() return true end,
                OnDestroy = function(s)
                    local p = s:GetParent()
                    if p and not p:IsNull() and p:IsAlive() then p:ForceKill(false) end
                end,
            }
        end
        return {}
    end

    local function hasDeclared(mod, enumVal)
        if not enumVal or type(mod.DeclareFunctions) ~= "function" then return false end
        local ok, funcs = pcall(mod.DeclareFunctions, mod)
        if not ok or type(funcs) ~= "table" then return false end
        for i = 1, #funcs do
            if funcs[i] == enumVal then return true end
        end
        return false
    end

    getUnitModifiersSorted = function(u)
        local list = {}
        if not u or u._null then return list end
        for i = 1, #u._modOrder do
            local m = u._modOrder[i]
            if m and not m._null then list[#list + 1] = m end
        end
        return list
    end

    local function unitHasState(u, stateEnum)
        if not u or u._null or not stateEnum then return false end
        for i = 1, #u._modOrder do
            local m = u._modOrder[i]
            if m and not m._null and type(m.CheckState) == "function" then
                local ok, st = pcall(m.CheckState, m)
                if ok and type(st) == "table" and st[stateEnum] == true then
                    return true
                end
            end
        end
        return false
    end

    local function sumModifierProp(u, enumVal, methodName, arg)
        local sum = 0
        if not u or u._null or not enumVal then return sum end
        for i = 1, #u._modOrder do
            local m = u._modOrder[i]
            if m and not m._null and hasDeclared(m, enumVal) and type(m[methodName]) == "function" then
                local ok, v = pcall(m[methodName], m, arg)
                if ok and type(v) == "number" and v == v then
                    sum = sum + v
                end
            end
        end
        return sum
    end

    local function maxModifierProp(u, enumVal, methodName, arg)
        local best = 0
        if not u or u._null or not enumVal then return best end
        for i = 1, #u._modOrder do
            local m = u._modOrder[i]
            if m and not m._null and hasDeclared(m, enumVal) and type(m[methodName]) == "function" then
                local ok, v = pcall(m[methodName], m, arg)
                if ok and type(v) == "number" and v == v and v > best then
                    best = v
                end
            end
        end
        return best
    end

    local function dispatchModifierEvent(u, enumVal, methodName, ev)
        if not u or u._null or not enumVal then return end
        local snap = getUnitModifiersSorted(u)
        for i = 1, #snap do
            local m = snap[i]
            if not m._null and hasDeclared(m, enumVal) and type(m[methodName]) == "function" then
                local ok, err = pcall(m[methodName], m, ev)
                if not ok then
                    print("[WC][S2Adapter] Modifier event " .. methodName .. " error (" .. tostring(m._name) .. "): " .. tostring(err))
                end
            end
        end
    end

    local function dispatchEventAllUnits(enumVal, methodName, ev)
        local unitsSnap = {}
        for i = 1, #unitList do
            local u = unitList[i]
            if u and not u._null then unitsSnap[#unitsSnap + 1] = u end
        end
        for i = 1, #unitsSnap do
            dispatchModifierEvent(unitsSnap[i], enumVal, methodName, ev)
        end
    end

    local function destroyParticleInternal(id)
        local p = activeParticles[id]
        if not p or p.destroyed then return end
        p.destroyed = true
        p.released = true
        stats.particlesDestroyed = stats.particlesDestroyed + 1
    end

    fireGameEvent = function(eventName, payload)
        pushEventLog(eventName, payload)
        local list = gameEventListeners[eventName]
        if not list then return end
        local snap = {}
        for i = 1, #list do
            if list[i] then snap[#snap + 1] = list[i] end
        end
        for i = 1, #snap do
            local ok, err = pcall(snap[i].fn, payload)
            if not ok then
                print("[WC][S2Adapter] GameEvent " .. tostring(eventName) .. " error: " .. tostring(err))
            end
        end
    end

    -- ========================================================================
    -- Channeling Helper & Minimal Native Ability Proxies
    -- ========================================================================

    endChannelInternal = function(u, bInterrupted)
        if not u or u._null or not u._channel then return false end
        local ch = u._channel
        u._channel = nil
        if u._activeAbility == ch.ab then u._activeAbility = nil end
        local ab = ch.ab
        if ab and not ab._null and type(ab.OnChannelFinish) == "function" then
            local ok, err = pcall(ab.OnChannelFinish, ab, bInterrupted == true)
            if not ok then
                stats.runtimeErrors = (stats.runtimeErrors or 0) + 1
                print("[WC][S2Adapter] OnChannelFinish error (" .. tostring(ab._name) .. "): " .. tostring(err))
            end
        end
        return true
    end

    local function isChenTameable(cand)
        if not cand or cand._null or not cand._alive then return false end
        local bi = package.loaded["winter.boss_immunity"]
        if not bi then
            local okB, modB = pcall(require, "winter.boss_immunity")
            if okB then bi = modB end
        end
        if bi and type(bi.isTameableByChen) == "function" then
            local okT, resT = pcall(bi.isTameableByChen, cand)
            if okT then return resT == true end
        end
        -- Fail-closed fallback matching BossImmunity §5.1 (never tame bosses, captains, heroes, mirror copies, or unknowns)
        if cand.boss or cand.isBoss or cand.wcBoss then return false end
        if cand.wcCategory == "boss" or cand.wcCategory == "captain" then return false end
        if cand.captain or cand.isCaptain then return false end
        if cand.wc == "mirror_copy" or cand.wcMirror or cand.mirrorCopy then return false end
        if cand:IsHero() or cand:IsConsideredHero() or (cand.IsRealHero and cand:IsRealHero()) then return false end
        if cand.winterFoe ~= true then return false end
        local uname = tostring(cand._name or ""):lower()
        if uname:find("boss", 1, true) or uname:find("captain", 1, true) or uname:find("mirror", 1, true)
            or uname:find("ogre_brute", 1, true) or uname:find("ogre_frostmage", 1, true)
            or uname:find("elder_titan", 1, true) or uname:find("aa_snowman", 1, true)
            or uname:find("generator", 1, true) or uname:find("enchanted_tree", 1, true) then
            return false
        end
        return true
    end

    local function cleanupNativePuckOrb(h)
        local orb = h and h._nativePuckOrb
        if not orb then return end
        orb.cancelled = true
        if orb.projId and ProjectileManager and ProjectileManager.DestroyLinearProjectile then
            ProjectileManager:DestroyLinearProjectile(orb.projId)
            orb.projId = nil
        end
        if h._nativePuckOrb == orb then h._nativePuckOrb = nil end
        local jAb = h and not h._null and h:FindAbilityByName("puck_ethereal_jaunt")
        if jAb then jAb:SetActivated(false) end
    end

    local ITEM_PROXIES = {
        item_black_king_bar = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                h:Purge(false, true, false, false, false)
                h:AddNewModifier(h, s, "modifier_black_king_bar_immune", { duration = 6.0 })
            end,
        },
        item_phase_boots = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                h:AddNewModifier(h, s, "modifier_item_phase_boots_active", { duration = 3.0 })
            end,
        },
        item_ghost = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                h:AddNewModifier(h, s, "modifier_ghost_state", { duration = 4.0 })
            end,
        },
        item_shivas_guard = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, 900, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    local u = foes[i]
                    if u and not u._null and u._alive then
                        ApplyDamage({ victim = u, attacker = h, ability = s, damage = 200, damage_type = DAMAGE_TYPE_MAGICAL })
                        u:AddNewModifier(h, s, "modifier_shivas_guard_blast", { duration = 4.0 })
                    end
                end
            end,
        },
        item_mekansm = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                local allies = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, 1200, DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, FIND_ANY_ORDER, false)
                for i = 1, #allies do
                    local a = allies[i]
                    if a and not a._null and a._alive then
                        a:Heal(275, s)
                        a:AddNewModifier(h, s, "modifier_item_mekansm_aura_armor", { duration = 25.0 })
                    end
                end
            end,
        },
        item_force_staff = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget() or h
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                local fwd = tgt:GetForwardVector()
                local dx, dy = fwd.x or 1, fwd.y or 0
                local len = math.sqrt(dx * dx + dy * dy)
                if len < 1e-4 then dx, dy = 1, 0 else dx, dy = dx / len, dy / len end
                local startP = tgt:GetAbsOrigin()
                local destX = clamp(startP.x + dx * 600, -1820, 1820)
                local destY = clamp(startP.y + dy * 600, -1820, 1820)
                if mapNav and mapNav.clampWalkable then
                    local cx, cy = mapNav:clampWalkable(destX, destY, 32)
                    destX, destY = cx, cy
                end
                FindClearSpaceForUnit(tgt, newVector(destX, destY, groundZ(destX, destY)), true)
            end,
        },
        item_blink = {
            CastFilterResultLocation = function(s, pos)
                local h = s:GetCaster()
                if h and now < (h._lastBlinkLockAt or 0) then return UF_FAIL_CUSTOM end
                return UF_SUCCESS
            end,
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                if now < (h._lastBlinkLockAt or 0) then
                    s:EndCooldown()
                    return
                end
                local start = h:GetAbsOrigin()
                local rawPt = s:GetCursorPosition() or start
                local dx, dy = (rawPt.x or start.x) - start.x, (rawPt.y or start.y) - start.y
                local dist = math.sqrt(dx * dx + dy * dy)
                local maxRange = 1200
                local tx, ty = rawPt.x or start.x, rawPt.y or start.y
                if dist > maxRange and dist > 1e-4 then
                    tx = start.x + (dx / dist) * (maxRange * 0.8)
                    ty = start.y + (dy / dist) * (maxRange * 0.8)
                end
                tx = clamp(tx, -1820, 1820)
                ty = clamp(ty, -1820, 1820)
                if mapNav and mapNav.clampWalkable then
                    local cx, cy = mapNav:clampWalkable(tx, ty, 32)
                    tx, ty = cx, cy
                end
                ProjectileManager:ProjectileDodge(h)
                FindClearSpaceForUnit(h, newVector(tx, ty, groundZ(tx, ty)), true)
            end,
        },
        item_orchid = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                tgt:AddNewModifier(h, s, "modifier_orchid_malevolence_debuff", { duration = 5.0 })
            end,
        },
        item_rod_of_atos = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                tgt:AddNewModifier(h, s, "modifier_rod_of_atos_debuff", { duration = 2.0 })
            end,
        },
        item_glimmer_cape = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget() or h
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                tgt:AddNewModifier(h, s, "modifier_item_glimmer_cape_fade", { duration = 5.0, barrier = 300 })
            end,
        },
        item_magic_wand = {
            CastFilterResult = function(s)
                if (s._charges or 0) <= 0 then return UF_FAIL_CUSTOM end
                return UF_SUCCESS
            end,
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local ch = s._charges or 0
                if not h or h._null or not h._alive or ch <= 0 then
                    s:EndCooldown()
                    return
                end
                s._charges = 0
                h:Heal(ch * 15, s)
                h:GiveMana(ch * 15)
            end,
        },
        item_flask = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget() or h
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                s._charges = math.max(0, (s._charges or 1) - 1)
                tgt:AddNewModifier(h, s, "modifier_flask_healing", { duration = 13.0 })
            end,
        },
        item_clarity = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget() or h
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                s._charges = math.max(0, (s._charges or 1) - 1)
                tgt:AddNewModifier(h, s, "modifier_clarity_potion", { duration = 25.0 })
            end,
        },
        item_dark_carnival_health_potion = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                s._charges = math.max(0, (s._charges or 1) - 1)
                local pct = 0.45
                local ccfg = package.loaded["winter.complex_cfg"]
                if ccfg and ccfg.drink and tonumber(ccfg.drink.restore) then pct = tonumber(ccfg.drink.restore) end
                if not (h.HasModifier and h:HasModifier("modifier_wc_blue")) then
                    h:Heal(h:GetMaxHealth() * pct, s)
                end
            end,
        },
        item_dark_carnival_mana_potion = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                s._charges = math.max(0, (s._charges or 1) - 1)
                local pct = 0.45
                local ccfg = package.loaded["winter.complex_cfg"]
                if ccfg and ccfg.drink and tonumber(ccfg.drink.restore) then pct = tonumber(ccfg.drink.restore) end
                h:GiveMana(h:GetMaxMana() * pct)
            end,
        },
    }

    local NATIVE_ABILITY_PROXIES = {
        puck_illusory_orb = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                cleanupNativePuckOrb(h)
                local startPos = h:GetAbsOrigin()
                local rawPt = s:GetCursorPosition() or startPos
                local dx, dy = (rawPt.x or startPos.x) - startPos.x, (rawPt.y or startPos.y) - startPos.y
                local len = math.sqrt(dx * dx + dy * dy)
                if len < 1e-3 then
                    local fwd = h:GetForwardVector()
                    dx, dy = fwd.x or 1, fwd.y or 0
                else
                    dx, dy = dx / len, dy / len
                end
                local speed = s:GetSpecialValueFor("orb_speed"); if speed <= 0 then speed = 650 end
                local maxDist = s:GetSpecialValueFor("max_distance"); if maxDist <= 0 then maxDist = 1950 end
                local radius = s:GetSpecialValueFor("radius"); if radius <= 0 then radius = 225 end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 150 end
                local life = maxDist / speed
                local orb = {
                    pos = newVector(startPos.x, startPos.y, startPos.z),
                    dir = newVector(dx, dy, 0),
                    speed = speed,
                    radius = radius,
                    dmg = dmg,
                    finish = now + life,
                    last = now,
                    seen = {},
                    cancelled = false,
                }
                orb.projId = ProjectileManager:CreateLinearProjectile({
                    Ability = s,
                    Source = h,
                    vSpawnOrigin = orb.pos + newVector(0, 0, 90),
                    vVelocity = orb.dir * speed,
                    fDistance = maxDist,
                    fStartRadius = radius,
                    fEndRadius = radius,
                    bDeleteOnHit = false,
                })
                h._nativePuckOrb = orb
                local jAb = h:FindAbilityByName("puck_ethereal_jaunt")
                if jAb then jAb:SetActivated(true) end
                local gm = GameRules and GameRules.GetGameModeEntity and GameRules:GetGameModeEntity()
                if gm and gm.SetContextThink then
                    gm:SetContextThink(DoUniqueString("s2_puck_orb_"), function()
                        if orb.cancelled or h._nativePuckOrb ~= orb or h._null or not h._alive or now >= orb.finish then
                            if h._nativePuckOrb == orb then cleanupNativePuckOrb(h) end
                            return nil
                        end
                        local dtStep = math.max(0, now - orb.last)
                        orb.last = now
                        orb.pos = orb.pos + orb.dir * (orb.speed * dtStep)
                        local foes = FindUnitsInRadius(h:GetTeamNumber(), orb.pos, nil, orb.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                        for i = 1, #foes do
                            local u = foes[i]
                            if u and not u._null and u._alive and not orb.seen[u] then
                                orb.seen[u] = true
                                ApplyDamage({ victim = u, attacker = h, ability = s, damage = orb.dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                            end
                        end
                        return 0.03
                    end, 0.03)
                end
            end,
        },
        puck_ethereal_jaunt = {
            CastFilterResult = function(s)
                local h = s:GetCaster()
                local orb = h and h._nativePuckOrb
                if not orb or orb.cancelled or now >= (orb.finish or 0) then return UF_FAIL_CUSTOM end
                return UF_SUCCESS
            end,
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local orb = h and h._nativePuckOrb
                if not h or h._null or not h._alive or not orb or orb.cancelled or now >= (orb.finish or 0) then return end
                local tx = clamp(orb.pos.x, -1820, 1820)
                local ty = clamp(orb.pos.y, -1820, 1820)
                if mapNav and mapNav.clampWalkable then
                    local cx, cy = mapNav:clampWalkable(tx, ty, 32)
                    tx, ty = cx, cy
                end
                local dest = newVector(tx, ty, groundZ(tx, ty))
                cleanupNativePuckOrb(h)
                ProjectileManager:ProjectileDodge(h)
                FindClearSpaceForUnit(h, dest, true)
            end,
        },
        drow_ranger_frost_arrows = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive or tgt._team == h._team then return end
                local bonusDmg = s:GetSpecialValueFor("damage")
                if bonusDmg > 0 then
                    ApplyDamage({ victim = tgt, attacker = h, ability = s, damage = bonusDmg, damage_type = DAMAGE_TYPE_PHYSICAL })
                end
                local dur = s:GetSpecialValueFor("duration")
                tgt:AddNewModifier(h, s, "modifier_drow_ranger_frost_arrows_slow", { duration = (dur > 0) and dur or 1.5 })
            end,
        },
        drow_ranger_wave_of_silence = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local startPos = h:GetAbsOrigin()
                local cursor = s:GetCursorPosition() or (startPos + h:GetForwardVector() * 400)
                local dir = cursor - startPos
                dir.z = 0
                if dir:Length2D() < 1 then dir = h:GetForwardVector() else dir = dir:Normalized() end
                local len = s:GetSpecialValueFor("wave_length")
                if len <= 0 then len = 900 end
                local width = s:GetSpecialValueFor("wave_width")
                if width <= 0 then width = 250 end
                local silDur = s:GetSpecialValueFor("silence_duration")
                if silDur <= 0 then silDur = 4.0 end
                local kbMax = s:GetSpecialValueFor("knockback_distance_max")
                if kbMax <= 0 then kbMax = 300 end
                local foes = FindUnitsInLine(h:GetTeamNumber(), startPos, startPos + dir * len, nil, width, DOTA_UNIT_TARGET_TEAM_ENEMY)
                for i = 1, #foes do
                    local u = foes[i]
                    if u and not u._null and u._alive then
                        u:AddNewModifier(h, s, "modifier_silence", { duration = silDur })
                        if not u.boss then
                            local d = (u:GetAbsOrigin() - startPos):Length2D()
                            local push = math.max(80, kbMax * (1 - clamp(d / len, 0, 0.75)))
                            FindClearSpaceForUnit(u, u:GetAbsOrigin() + dir * push)
                        end
                    end
                end
            end,
        },
        wisp_tether = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or tgt == h or tgt._team ~= h._team then return end
                h:AddNewModifier(h, s, "modifier_wisp_tether", { duration = 12, target = tgt })
                tgt:AddNewModifier(h, s, "modifier_wisp_tether_haste", { duration = 12 })
                h:EmitSound("Hero_Wisp.Tether.Target")
            end,
        },
        wisp_overcharge = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local dur = s:GetSpecialValueFor("duration")
                if dur <= 0 then dur = 8.0 end
                h:AddNewModifier(h, s, "modifier_wisp_overcharge", { duration = dur })
                local tm = h:FindModifierByName("modifier_wisp_tether")
                if tm and tm._target and not tm._target._null and tm._target._alive then
                    tm._target:AddNewModifier(h, s, "modifier_wisp_overcharge", { duration = dur })
                end
                local mg = h:FindModifierByName("modifier_winter_gifts")
                if mg and mg.links then
                    local linked = {}
                    for ally in pairs(mg.links) do
                        if ally and not ally._null and ally._alive then
                            linked[#linked + 1] = ally
                        end
                    end
                    table.sort(linked, function(a, b) return a:entindex() < b:entindex() end)
                    for i = 1, #linked do
                        linked[i]:AddNewModifier(h, s, "modifier_wisp_overcharge", { duration = dur })
                    end
                end
            end,
        },
        pudge_meat_hook = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local startPos = h:GetAbsOrigin()
                local cursor = h._cursorPos or s:GetCursorPosition() or (startPos + h:GetForwardVector() * 500)
                h._cursorPos = nil
                local dir = cursor - startPos
                dir.z = 0
                if dir:Length2D() < 1 then dir = h:GetForwardVector() else dir = dir:Normalized() end
                local speed = s:GetSpecialValueFor("hook_speed")
                if speed <= 0 then speed = 1450 end
                local width = s:GetSpecialValueFor("hook_width")
                if width <= 0 then width = 100 end
                local dist = s:GetSpecialValueFor("hook_distance")
                if dist <= 0 then dist = 1300 end
                local dmg = s:GetSpecialValueFor("damage")
                if dmg <= 0 then dmg = 220 end
                h:EmitSound("Hero_Pudge.AttackHookExtend")
                ProjectileManager:CreateLinearProjectile({
                    Ability = s,
                    Source = h,
                    vSpawnOrigin = startPos,
                    vVelocity = dir * speed,
                    fDistance = dist,
                    fStartRadius = width,
                    fEndRadius = width,
                    bDeleteOnHit = true,
                    ExtraData = { hookDmg = dmg },
                })
            end,
            OnProjectileHit_ExtraData = function(s, tgt, pos, extra)
                if not tgt or tgt._null or not tgt._alive then return true end
                local h = s:GetCaster()
                if not h or h._null then return true end
                local dmg = tonumber(extra and extra.hookDmg) or s:GetSpecialValueFor("damage")
                if tgt._team ~= h._team then
                    ApplyDamage({ victim = tgt, attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_PURE })
                end
                if not tgt.boss and tgt._alive then
                    local dir = (tgt:GetAbsOrigin() - h:GetAbsOrigin())
                    dir.z = 0
                    local nDir = (dir:Length2D() > 1) and dir:Normalized() or h:GetForwardVector()
                    FindClearSpaceForUnit(tgt, h:GetAbsOrigin() + nDir * 110)
                end
                h:EmitSound("Hero_Pudge.Hook.Landed")
                return true
            end,
        },
        pudge_rot = {
            OnToggle = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                if s:GetToggleState() then
                    h:AddNewModifier(h, s, "modifier_pudge_rot", {})
                else
                    h:RemoveModifierByName("modifier_pudge_rot")
                end
            end,
        },
        pudge_flesh_heap = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local dur = s:GetSpecialValueFor("duration")
                if dur <= 0 then dur = 6.0 end
                h:AddNewModifier(h, s, "modifier_pudge_flesh_heap", { duration = dur })
            end,
        },
        pudge_dismember = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then
                    s:EndChannel(true)
                    return
                end
                s._dismemberTarget = tgt
                s._dismemberAcc = 0
                if not tgt.boss then
                    local dur = s:GetChannelTime()
                    tgt:AddNewModifier(h, s, "modifier_stunned", { duration = (dur > 0) and dur or 2.75 })
                end
            end,
            OnChannelThink = function(s, dt)
                local h = s:GetCaster()
                local tgt = s._dismemberTarget
                if not h or h._null or not h._alive or not tgt or tgt._null or not tgt._alive then
                    s:EndChannel(true)
                    return
                end
                s._dismemberAcc = (s._dismemberAcc or 0) + (tonumber(dt) or 0)
                if s._dismemberAcc >= 0.5 - 1e-6 then
                    s._dismemberAcc = s._dismemberAcc - 0.5
                    local base = s:GetSpecialValueFor("dismember_damage")
                    if base <= 0 then base = 80 end
                    local strMult = s:GetSpecialValueFor("strength_damage")
                    local tickDmg = (base + (h:GetStrength() or 0) * strMult) * 0.5
                    local dealt = ApplyDamage({ victim = tgt, attacker = h, ability = s, damage = tickDmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    if dealt > 0 then h:Heal(dealt, s) end
                end
            end,
            OnChannelFinish = function(s)
                local tgt = s._dismemberTarget
                s._dismemberTarget = nil
                s._dismemberAcc = 0
                if tgt and not tgt._null and not tgt.boss then
                    tgt:RemoveModifierByName("modifier_stunned")
                end
            end,
        },
        -- Lich native proxies
        lich_frost_nova = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 200 end
                local aoeDmg = s:GetSpecialValueFor("aoe_damage"); if aoeDmg <= 0 then aoeDmg = 140 end
                local tgtDmg = s:GetSpecialValueFor("damage"); if tgtDmg <= 0 then tgtDmg = 80 end
                ApplyDamage({ victim = tgt, attacker = h, ability = s, damage = tgtDmg, damage_type = DAMAGE_TYPE_MAGICAL })
                local foes = FindUnitsInRadius(h:GetTeamNumber(), tgt:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = aoeDmg, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        lich_frost_shield = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget() or h
                if not h or h._null or not tgt or tgt._null then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 6.0 end
                tgt:AddNewModifier(h, s, "modifier_lich_frost_shield", { duration = dur })
            end,
        },
        lich_sinister_gaze = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                if not tgt.boss then
                    tgt:AddNewModifier(h, s, "modifier_stunned", { duration = s:GetSpecialValueFor("duration") > 0 and s:GetSpecialValueFor("duration") or 1.6 })
                end
            end,
        },
        lich_chain_frost = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 350 end
                local r = s:GetSpecialValueFor("jump_range"); if r <= 0 then r = 600 end
                local slowDur = s:GetSpecialValueFor("slow_duration"); if slowDur <= 0 then slowDur = 1.5 end
                local maxHits = 5
                local curTarget = tgt
                local hitsDone = 0
                local gm = GameRules and GameRules.GetGameModeEntity and GameRules:GetGameModeEntity()
                local thinkKey = DoUniqueString("s2_chain_frost_")
                local function hitAndQueueNext()
                    if not curTarget or curTarget._null or not curTarget._alive then
                        return nil
                    end
                    hitsDone = hitsDone + 1
                    local hitPos = curTarget:GetAbsOrigin()
                    if h and not h._null then
                        h._lastChainFrostTarget = newVector(hitPos.x, hitPos.y, hitPos.z)
                        h._lastChainFrostUntil = now + 0.6
                    end
                    ApplyDamage({ victim = curTarget, attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    if not curTarget._null and curTarget._alive then
                        curTarget:AddNewModifier(h, s, "modifier_wc_proxy_slow", { duration = slowDur, slow = -30 })
                    end
                    if hitsDone >= maxHits or not h or h._null then
                        return nil
                    end
                    local foes = FindUnitsInRadius(h:GetTeamNumber(), hitPos, nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_CLOSEST, false)
                    local nextTarget = nil
                    for i = 1, #foes do
                        local cand = foes[i]
                        if cand and cand ~= curTarget and not cand._null and cand._alive then
                            nextTarget = cand
                            break
                        end
                    end
                    if not nextTarget then
                        return nil
                    end
                    curTarget = nextTarget
                    return 0.30
                end
                local nxt = hitAndQueueNext()
                if nxt and gm and gm.SetContextThink then
                    gm:SetContextThink(thinkKey, hitAndQueueNext, nxt)
                end
            end,
        },
        -- Lycan native proxies
        lycan_summon_wolves = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local life = s:GetSpecialValueFor("wolf_duration"); if life <= 0 then life = 40 end
                local pos = h:GetAbsOrigin()
                h._lycanWolves = h._lycanWolves or {}
                for i = #h._lycanWolves, 1, -1 do
                    local oldW = h._lycanWolves[i]
                    if not oldW or oldW._null or not oldW._alive then table.remove(h._lycanWolves, i) end
                end
                for i = 1, 2 do
                    local w = CreateUnitByName("npc_dota_lycan_wolf4", pos + newVector((i == 1 and -90 or 90), 40, 0), true, h, h, h:GetTeamNumber())
                    if w then
                        w:SetOwner(h)
                        w._playerId = h._playerId or 0
                        w:AddNewModifier(h, s, "modifier_kill", { duration = life })
                        h._lycanWolves[#h._lycanWolves + 1] = w
                    end
                end
            end,
        },
        lycan_howl = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 2000 end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 8.0 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    foes[i]:AddNewModifier(h, s, "modifier_lycan_howl", { duration = dur })
                end
            end,
        },
        lycan_shapeshift = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 20 end
                h:AddNewModifier(h, s, "modifier_lycan_shapeshift", { duration = dur })
            end,
        },
        -- Techies native proxies
        techies_sticky_bomb = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local pt = s:GetCursorPosition() or h:GetAbsOrigin()
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 250 end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 200 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        techies_reactive_tazer = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local r = s:GetSpecialValueFor("stun_radius"); if r <= 0 then r = 400 end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 140 end
                local dur = s:GetSpecialValueFor("disarm_duration"); if dur <= 0 then dur = 2.4 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    if not foes[i].boss then foes[i]:AddNewModifier(h, s, "modifier_disarmed", { duration = dur }) end
                end
            end,
        },
        techies_suicide = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local range = s:GetCastRange()
                if range <= 0 then range = 1000 end
                local start = h:GetAbsOrigin()
                local rawPt = s:GetCursorPosition() or start
                local dx, dy = (rawPt.x or start.x) - start.x, (rawPt.y or start.y) - start.y
                local dist = math.sqrt(dx * dx + dy * dy)
                local tx, ty = rawPt.x or start.x, rawPt.y or start.y
                if dist > range and dist > 1e-4 then
                    tx = start.x + (dx / dist) * range
                    ty = start.y + (dy / dist) * range
                end
                tx = clamp(tx, -1820, 1820)
                ty = clamp(ty, -1820, 1820)
                local pt = newVector(tx, ty, groundZ(tx, ty))
                FindClearSpaceForUnit(h, pt)
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 400 end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 320 end
                local sil = s:GetSpecialValueFor("silence_duration"); if sil <= 0 then sil = 4.0 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    if not foes[i].boss then foes[i]:AddNewModifier(h, s, "modifier_silence", { duration = sil }) end
                end
                if h:GetHealth() > 1 then
                    ApplyDamage({ victim = h, attacker = h, ability = s, damage = math.min(h:GetHealth() - 1, h:GetMaxHealth() * 0.25), damage_type = DAMAGE_TYPE_PURE, damage_flags = DOTA_DAMAGE_FLAG_NON_LETHAL })
                end
            end,
        },
        techies_land_mines = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local rawPt = s:GetCursorPosition() or h:GetAbsOrigin()
                local tx = clamp(rawPt.x or h._pos.x, -1820, 1820)
                local ty = clamp(rawPt.y or h._pos.y, -1820, 1820)
                local pt = newVector(tx, ty, groundZ(tx, ty))
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 500 end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 450 end
                h._activeMines = h._activeMines or {}
                for i = #h._activeMines, 1, -1 do
                    if h._activeMines[i].expired then table.remove(h._activeMines, i) end
                end
                while #h._activeMines >= 4 do
                    local oldest = table.remove(h._activeMines, 1)
                    oldest.expired = true
                    if oldest.ent and not oldest.ent._null then oldest.ent:RemoveSelf() end
                end
                local ent = CreateModifierThinker(h, s, "modifier_wc_proxy_slow", { duration = 12.5 }, pt, h:GetTeamNumber())
                local entry = {
                    ent = ent,
                    pos = pt,
                    radius = r,
                    armedAt = now + 0.6,
                    expiresAt = now + 12.0,
                    expired = false,
                    kind = "techies_land_mines",
                }
                h._activeMines[#h._activeMines + 1] = entry
                local gm = GameRules and GameRules.GetGameModeEntity and GameRules:GetGameModeEntity()
                if gm and gm.SetContextThink then
                    gm:SetContextThink(DoUniqueString("s2_mine_"), function()
                        if entry.expired or now >= entry.expiresAt or not h or h._null then
                            entry.expired = true
                            if entry.ent and not entry.ent._null then entry.ent:RemoveSelf() end
                            for i = #h._activeMines, 1, -1 do
                                if h._activeMines[i] == entry then table.remove(h._activeMines, i) end
                            end
                            return nil
                        end
                        if now >= entry.armedAt then
                            local trig = FindUnitsInRadius(h:GetTeamNumber(), entry.pos, nil, 320, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                            if #trig > 0 then
                                local blast = FindUnitsInRadius(h:GetTeamNumber(), entry.pos, nil, entry.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                                for i = 1, #blast do
                                    ApplyDamage({ victim = blast[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                                    if not blast[i]._null and blast[i]._alive then
                                        blast[i]:AddNewModifier(h, s, "modifier_wc_proxy_slow", { duration = 1.5, slow = -25 })
                                    end
                                end
                                entry.expired = true
                                if entry.ent and not entry.ent._null then entry.ent:RemoveSelf() end
                                for i = #h._activeMines, 1, -1 do
                                    if h._activeMines[i] == entry then table.remove(h._activeMines, i) end
                                end
                                return nil
                            end
                        end
                        return 0.2
                    end, 0.2)
                end
            end,
        },
        -- Brewmaster native proxies
        brewmaster_thunder_clap = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 400 end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 200 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        brewmaster_cinder_brew = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local pt = s:GetCursorPosition() or h:GetAbsOrigin()
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 400 end
                local dmg = s:GetSpecialValueFor("total_damage"); if dmg <= 0 then dmg = 160 end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 5.0 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    foes[i]:AddNewModifier(h, s, "modifier_brewmaster_cinder_brew", { duration = dur })
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        brewmaster_primal_split = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 16 end
                h:Heal(h:GetMaxHealth() * 0.25, s)
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, 400, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = 200, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        -- Chen native proxies
        chen_penitence = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 6.0 end
                tgt:AddNewModifier(h, s, "modifier_chen_penitence", { duration = dur })
                ApplyDamage({ victim = tgt, attacker = h, ability = s, damage = 90, damage_type = DAMAGE_TYPE_MAGICAL })
            end,
        },
        chen_holy_persuasion = {
            CastFilterResultTarget = function(s, tgt)
                if not isChenTameable(tgt) then return UF_FAIL_CUSTOM end
                return UF_SUCCESS
            end,
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local explicitTgt = s:GetCursorTarget()
                if explicitTgt ~= nil and not isChenTameable(explicitTgt) then
                    -- Fail-closed on bosses, captains, heroes, mirror copies, or unknown units
                    s:EndCooldown()
                    s:RefundManaCost()
                    return
                end
                h._chenSummons = h._chenSummons or {}
                for i = #h._chenSummons, 1, -1 do
                    local su = h._chenSummons[i]
                    if not su or su._null or not su._alive then
                        table.remove(h._chenSummons, i)
                    end
                end
                local victim = nil
                if explicitTgt ~= nil and isChenTameable(explicitTgt) then
                    victim = explicitTgt
                else
                    local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, 700, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC, 0, FIND_CLOSEST, false)
                    for i = 1, #foes do
                        local cand = foes[i]
                        if isChenTameable(cand) then
                            victim = cand
                            break
                        end
                    end
                end
                if not victim then
                    s:EndCooldown()
                    s:RefundManaCost()
                    return
                end
                while #h._chenSummons >= 2 do
                    local oldest = table.remove(h._chenSummons, 1)
                    if oldest and not oldest._null and oldest._alive then
                        oldest:ForceKill(false)
                    end
                end
                victim:SetTeam(h:GetTeamNumber())
                victim:SetOwner(h)
                victim._playerId = h._playerId or -1
                victim.winterFoe = false
                victim.wcTamed = h
                victim:Stop()
                local arenaMod = package.loaded["winter.arena"]
                if arenaMod and type(arenaMod.foes) == "table" then
                    for i = #arenaMod.foes, 1, -1 do
                        if arenaMod.foes[i] == victim then table.remove(arenaMod.foes, i) end
                    end
                end
                victim:AddNewModifier(h, s, "modifier_kill", { duration = 40 })
                local nextFoe = FindUnitsInRadius(h:GetTeamNumber(), victim:GetAbsOrigin(), nil, 1200, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_CLOSEST, false)[1]
                if nextFoe then victim:MoveToTargetToAttack(nextFoe) end
                h._chenSummons[#h._chenSummons + 1] = victim
            end,
        },
        chen_divine_favor = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                local tgt = s:GetCursorTarget() or h
                if not h or h._null or not tgt or tgt._null then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 8.0 end
                tgt:AddNewModifier(h, s, "modifier_chen_divine_favor_armor", { duration = dur })
                tgt:Heal(160, s)
            end,
        },
        chen_hand_of_god = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local heal = s:GetSpecialValueFor("heal_amount"); if heal <= 0 then heal = 350 end
                local allies = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, FIND_UNITS_EVERYWHERE, DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_HERO, 0, FIND_ANY_ORDER, false)
                for i = 1, #allies do
                    if allies[i] and not allies[i]._null and allies[i]._alive then
                        allies[i]:Heal(heal, s)
                    end
                end
            end,
        },
        -- Earth Spirit native proxies
        earth_spirit_boulder_smash = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local tgt = s:GetCursorTarget()
                local pt = (tgt and tgt:GetAbsOrigin()) or s:GetCursorPosition() or h:GetAbsOrigin()
                local dmg = s:GetSpecialValueFor("rock_damage"); if dmg <= 0 then dmg = 200 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, 250, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        earth_spirit_rolling_boulder = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local start = h:GetAbsOrigin()
                local rawPt = s:GetCursorPosition() or (start + h:GetForwardVector() * 400)
                local dx, dy = (rawPt.x or start.x) - start.x, (rawPt.y or start.y) - start.y
                local dist = math.sqrt(dx * dx + dy * dy)
                local dirX, dirY
                if dist > 1e-4 then
                    dirX, dirY = dx / dist, dy / dist
                else
                    local fwd = h:GetForwardVector()
                    dirX, dirY = fwd.x or 1, fwd.y or 0
                end
                local maxRoll = 750.0
                local endX = clamp(start.x + dirX * maxRoll, -1820, 1820)
                local endY = clamp(start.y + dirY * maxRoll, -1820, 1820)
                local endPt = newVector(endX, endY, groundZ(endX, endY))
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 110 end
                local stun = s:GetSpecialValueFor("stun_duration"); if stun <= 0 then stun = 1.0 end
                local lineFoes = FindUnitsInLine(h:GetTeamNumber(), start, endPt, nil, 160, DOTA_UNIT_TARGET_TEAM_ENEMY)
                local firstDist = math.huge
                local firstUnit = nil
                local segX, segY = endX - start.x, endY - start.y
                local segLen = math.sqrt(segX * segX + segY * segY)
                if segLen > 1e-4 then
                    local ux, uy = segX / segLen, segY / segLen
                    for i = 1, #lineFoes do
                        local f = lineFoes[i]
                        if f and not f._null and f._alive then
                            local proj = clamp((f._pos.x - start.x) * ux + (f._pos.y - start.y) * uy, 0, segLen)
                            if proj < firstDist then
                                firstDist = proj
                                firstUnit = f
                            end
                        end
                    end
                end
                local stopPos = endPt
                if firstUnit and segLen > 1e-4 then
                    local ux, uy = segX / segLen, segY / segLen
                    local stopD = math.max(0, firstDist - 40)
                    local sx = clamp(start.x + ux * stopD, -1820, 1820)
                    local sy = clamp(start.y + uy * stopD, -1820, 1820)
                    stopPos = newVector(sx, sy, groundZ(sx, sy))
                end
                FindClearSpaceForUnit(h, stopPos)
                h._lastRollZone = { pos = newVector(stopPos.x, stopPos.y, stopPos.z), radius = 180, expiresAt = now + 0.8 }
                local hitFoes = FindUnitsInLine(h:GetTeamNumber(), start, stopPos, nil, 160, DOTA_UNIT_TARGET_TEAM_ENEMY)
                local hitSet = {}
                for i = 1, #hitFoes do
                    local f = hitFoes[i]
                    if f and not hitSet[f] then
                        hitSet[f] = true
                        ApplyDamage({ victim = f, attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                        if not f.boss and not f._null and f._alive then
                            f:AddNewModifier(h, s, "modifier_stunned", { duration = stun })
                        end
                    end
                end
                if firstUnit and not hitSet[firstUnit] and not firstUnit._null and firstUnit._alive then
                    ApplyDamage({ victim = firstUnit, attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    if not firstUnit.boss and not firstUnit._null and firstUnit._alive then
                        firstUnit:AddNewModifier(h, s, "modifier_stunned", { duration = stun })
                    end
                end
            end,
        },
        earth_spirit_geomagnetic_grip = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local tgt = s:GetCursorTarget()
                local pt = (tgt and tgt:GetAbsOrigin()) or s:GetCursorPosition() or h:GetAbsOrigin()
                local dmg = s:GetSpecialValueFor("rock_damage"); if dmg <= 0 then dmg = 120 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, 220, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    if not foes[i].boss then foes[i]:AddNewModifier(h, s, "modifier_silence", { duration = 2.0 }) end
                end
            end,
        },
    earth_spirit_magnetize = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local r = s:GetSpecialValueFor("cast_radius"); if r <= 0 then r = 350 end
                local dps = s:GetSpecialValueFor("damage_per_second"); if dps <= 0 then dps = 80 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dps * 2.0, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        -- Templar Assassin native proxies
        templar_assassin_refraction = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 12.0 end
                h:AddNewModifier(h, s, "modifier_templar_assassin_refraction_damage", { duration = dur })
            end,
        },
        templar_assassin_meld = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local bonus = s:GetSpecialValueFor("bonus_damage"); if bonus <= 0 then bonus = 140 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, math.max(300, h:Script_GetAttackRange() + 60), DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_CLOSEST, false)
                if foes[1] then
                    ApplyDamage({ victim = foes[1], attacker = h, ability = s, damage = bonus, damage_type = DAMAGE_TYPE_PHYSICAL })
                end
            end,
        },
        templar_assassin_psionic_trap = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local rawPt = s:GetCursorPosition() or h:GetAbsOrigin()
                local tx = clamp(rawPt.x or h._pos.x, -1820, 1820)
                local ty = clamp(rawPt.y or h._pos.y, -1820, 1820)
                local pt = newVector(tx, ty, groundZ(tx, ty))
                local r = s:GetSpecialValueFor("trap_radius"); if r <= 0 then r = 400 end
                local dmg = s:GetSpecialValueFor("trap_bonus_damage"); if dmg <= 0 then dmg = 280 end
                h._activePsiTraps = h._activePsiTraps or {}
                for i = #h._activePsiTraps, 1, -1 do
                    if h._activePsiTraps[i].expired then table.remove(h._activePsiTraps, i) end
                end
                while #h._activePsiTraps >= 4 do
                    local oldest = table.remove(h._activePsiTraps, 1)
                    oldest.expired = true
                    if oldest.ent and not oldest.ent._null then oldest.ent:RemoveSelf() end
                end
                local ent = CreateModifierThinker(h, s, "modifier_wc_proxy_slow", { duration = 12.5 }, pt, h:GetTeamNumber())
                local entry = {
                    ent = ent,
                    pos = pt,
                    radius = r,
                    armedAt = now + 0.6,
                    expiresAt = now + 12.0,
                    expired = false,
                    kind = "templar_assassin_psionic_trap",
                }
                h._activePsiTraps[#h._activePsiTraps + 1] = entry
                local gm = GameRules and GameRules.GetGameModeEntity and GameRules:GetGameModeEntity()
                if gm and gm.SetContextThink then
                    gm:SetContextThink(DoUniqueString("s2_psitrap_"), function()
                        if entry.expired or now >= entry.expiresAt or not h or h._null then
                            entry.expired = true
                            if entry.ent and not entry.ent._null then entry.ent:RemoveSelf() end
                            for i = #h._activePsiTraps, 1, -1 do
                                if h._activePsiTraps[i] == entry then table.remove(h._activePsiTraps, i) end
                            end
                            return nil
                        end
                        if now >= entry.armedAt then
                            local trig = FindUnitsInRadius(h:GetTeamNumber(), entry.pos, nil, 320, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                            if #trig > 0 then
                                local blast = FindUnitsInRadius(h:GetTeamNumber(), entry.pos, nil, entry.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                                for i = 1, #blast do
                                    ApplyDamage({ victim = blast[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                                    if not blast[i]._null and blast[i]._alive then
                                        blast[i]:AddNewModifier(h, s, "modifier_wc_proxy_slow", { duration = 3.0, slow = -35 })
                                    end
                                end
                                entry.expired = true
                                if entry.ent and not entry.ent._null then entry.ent:RemoveSelf() end
                                for i = #h._activePsiTraps, 1, -1 do
                                    if h._activePsiTraps[i] == entry then table.remove(h._activePsiTraps, i) end
                                end
                                return nil
                            end
                        end
                        return 0.2
                    end, 0.2)
                end
            end,
        },
        -- Faceless Void native proxies
        faceless_void_time_walk = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local pt = s:GetCursorPosition() or h:GetAbsOrigin()
                local diff = pt - h:GetAbsOrigin(); diff.z = 0
                local r = s:GetSpecialValueFor("range"); if r <= 0 then r = 650 end
                if diff:Length2D() > r then pt = h:GetAbsOrigin() + diff:Normalized() * r end
                FindClearSpaceForUnit(h, pt)
                h:Heal(h:GetMaxHealth() * 0.12, s)
            end,
        },
        faceless_void_time_dilation = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 775 end
                local dps = s:GetSpecialValueFor("dps"); if dps <= 0 then dps = 30 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dps * 3.0, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        faceless_void_chronosphere = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local rawPt = s:GetCursorPosition() or h:GetAbsOrigin()
                local range = s:GetCastRange(); if range <= 0 then range = 600 end
                local start = h:GetAbsOrigin()
                local dx, dy = (rawPt.x or start.x) - start.x, (rawPt.y or start.y) - start.y
                local dist = math.sqrt(dx * dx + dy * dy)
                local tx, ty = rawPt.x or start.x, rawPt.y or start.y
                if dist > range and dist > 1e-4 then
                    tx = start.x + (dx / dist) * range
                    ty = start.y + (dy / dist) * range
                end
                tx = clamp(tx, -1820, 1820)
                ty = clamp(ty, -1820, 1820)
                local pt = newVector(tx, ty, groundZ(tx, ty))
                local r = 450
                local dur = 3.5
                local endAt = now + dur
                local zone = { pos = pt, radius = r, expiresAt = endAt }
                h._activeChronoZone = zone
                local initFoes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #initFoes do
                    ApplyDamage({ victim = initFoes[i], attacker = h, ability = s, damage = 140, damage_type = DAMAGE_TYPE_MAGICAL })
                end
                local gm = GameRules and GameRules.GetGameModeEntity and GameRules:GetGameModeEntity()
                local function tickChrono()
                    if not h or h._null or h._activeChronoZone ~= zone or now >= endAt then
                        if h and not h._null and h._activeChronoZone == zone then
                            h._activeChronoZone = nil
                            h:RemoveModifierByName("modifier_wc_chrono_haste")
                        end
                        return nil
                    end
                    local units = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, r, DOTA_UNIT_TARGET_TEAM_BOTH, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                    for i = 1, #units do
                        local u = units[i]
                        if u and not u._null and u._alive then
                            if u == h then
                                u:AddNewModifier(h, s, "modifier_wc_chrono_haste", { duration = 0.35 })
                            elseif not u.boss then
                                u:AddNewModifier(h, s, "modifier_stunned", { duration = 0.30 })
                            end
                        end
                    end
                    return 0.2
                end
                local nxt = tickChrono()
                if nxt and gm and gm.SetContextThink then
                    gm:SetContextThink(DoUniqueString("s2_chrono_"), tickChrono, nxt)
                end
            end,
        },
        -- Primal Beast native proxies
        primal_beast_onslaught = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local start = h:GetAbsOrigin()
                local rawPt = s:GetCursorPosition() or (start + h:GetForwardVector() * 450)
                local range = s:GetCastRange()
                if range <= 0 then range = 900 end
                local dx, dy = (rawPt.x or start.x) - start.x, (rawPt.y or start.y) - start.y
                local dist = math.sqrt(dx * dx + dy * dy)
                local tx, ty = rawPt.x or start.x, rawPt.y or start.y
                if dist > range and dist > 1e-4 then
                    tx = start.x + (dx / dist) * range
                    ty = start.y + (dy / dist) * range
                end
                tx = clamp(tx, -1820, 1820)
                ty = clamp(ty, -1820, 1820)
                local pt = newVector(tx, ty, groundZ(tx, ty))
                local dmg = s:GetSpecialValueFor("knockback_damage"); if dmg <= 0 then dmg = 220 end
                local stun = s:GetSpecialValueFor("stun_duration"); if stun <= 0 then stun = 1.2 end
                local foes = FindUnitsInLine(h:GetTeamNumber(), start, pt, nil, 190, DOTA_UNIT_TARGET_TEAM_ENEMY)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    if not foes[i].boss then foes[i]:AddNewModifier(h, s, "modifier_stunned", { duration = stun }) end
                end
                FindClearSpaceForUnit(h, pt)
            end,
        },
        primal_beast_trample = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local r = s:GetSpecialValueFor("effect_radius"); if r <= 0 then r = 250 end
                local dmg = (s:GetSpecialValueFor("base_damage") > 0 and s:GetSpecialValueFor("base_damage") or 45) * 3
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_PHYSICAL })
                end
            end,
        },
        primal_beast_uproar = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local dur = s:GetSpecialValueFor("roar_duration"); if dur <= 0 then dur = 7.0 end
                local stacks = math.max(0, math.min(5, math.floor(tonumber(h._uproarStacks) or 0)))
                h._uproarStacks = 0
                local mod = h:AddNewModifier(h, s, "modifier_primal_beast_uproar", { duration = dur })
                if mod and mod.SetStackCount then
                    mod:SetStackCount(math.max(1, stacks))
                end
                if stacks > 0 then
                    local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 375 end
                    local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                    local bonusDmg = stacks * 45
                    local slowPct = -math.min(50, stacks * 10)
                    for i = 1, #foes do
                        ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = bonusDmg, damage_type = DAMAGE_TYPE_MAGICAL })
                        if not foes[i]._null and foes[i]._alive then
                            foes[i]:AddNewModifier(h, s, "modifier_wc_proxy_slow", { duration = 2.5, slow = slowPct })
                        end
                    end
                end
            end,
        },
        primal_beast_rock_throw = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local pt = s:GetCursorPosition() or h:GetAbsOrigin()
                local r = s:GetSpecialValueFor("impact_radius"); if r <= 0 then r = 250 end
                local dmg = s:GetSpecialValueFor("base_damage"); if dmg <= 0 then dmg = 275 end
                local stun = s:GetSpecialValueFor("stun_duration"); if stun <= 0 then stun = 1.5 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    if not foes[i].boss then foes[i]:AddNewModifier(h, s, "modifier_stunned", { duration = stun }) end
                end
            end,
        },
        primal_beast_pulverize = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then s:EndChannel(true); return end
                s._pulvTarget = tgt
                s._pulvAcc = 0
                if not tgt.boss then tgt:AddNewModifier(h, s, "modifier_stunned", { duration = 2.0 }) end
            end,
            OnChannelThink = function(s, dt)
                local h, tgt = s:GetCaster(), s._pulvTarget
                if not h or h._null or not h._alive or not tgt or tgt._null or not tgt._alive then s:EndChannel(true); return end
                s._pulvAcc = (s._pulvAcc or 0) + (tonumber(dt) or 0)
                if s._pulvAcc >= 0.7 - 1e-6 then
                    s._pulvAcc = s._pulvAcc - 0.7
                    local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 200 end
                    local r = s:GetSpecialValueFor("splash_radius"); if r <= 0 then r = 600 end
                    local foes = FindUnitsInRadius(h:GetTeamNumber(), tgt:GetAbsOrigin(), nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                    for i = 1, #foes do
                        ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                    end
                end
            end,
            OnChannelFinish = function(s)
                local tgt = s._pulvTarget; s._pulvTarget = nil; s._pulvAcc = 0
                if tgt and not tgt._null and not tgt.boss then tgt:RemoveModifierByName("modifier_stunned") end
            end,
        },
        -- Batrider native proxies
        batrider_sticky_napalm = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local pt = s:GetCursorPosition() or h:GetAbsOrigin()
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 375 end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 18 end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 6.0 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    foes[i]:AddNewModifier(h, s, "modifier_batrider_sticky_napalm", { duration = dur })
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        batrider_flamebreak = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local pt = s:GetCursorPosition() or h:GetAbsOrigin()
                local r = s:GetSpecialValueFor("explosion_radius"); if r <= 0 then r = 400 end
                local dmg = s:GetSpecialValueFor("damage_impact"); if dmg <= 0 then dmg = 100 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        batrider_firefly = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 15.0 end
                h:AddNewModifier(h, s, "modifier_batrider_firefly", { duration = dur })
            end,
        },
        batrider_flaming_lasso = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 2.5 end
                if not tgt.boss then tgt:AddNewModifier(h, s, "modifier_stunned", { duration = dur }) end
                ApplyDamage({ victim = tgt, attacker = h, ability = s, damage = 120, damage_type = DAMAGE_TYPE_MAGICAL })
            end,
        },
        -- Silencer native proxies
        silencer_curse_of_the_silent = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local pt = s:GetCursorPosition() or h:GetAbsOrigin()
                local r = s:GetSpecialValueFor("radius"); if r <= 0 then r = 425 end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 6.0 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), pt, nil, r, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    foes[i]:AddNewModifier(h, s, "modifier_silencer_curse_of_the_silent", { duration = dur })
                end
            end,
        },
        silencer_glaives_of_wisdom = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                local pct = s:GetSpecialValueFor("intellect_damage_pct"); if pct <= 0 then pct = 45 end
                local dmg = (h:GetIntellect(false) or 60) * pct / 100
                ApplyDamage({ victim = tgt, attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_PURE })
            end,
        },
        silencer_last_word = {
            OnSpellStart = function(s)
                local h, tgt = s:GetCaster(), s:GetCursorTarget()
                if not h or h._null or not tgt or tgt._null or not tgt._alive then return end
                local dmg = s:GetSpecialValueFor("damage"); if dmg <= 0 then dmg = 180 end
                ApplyDamage({ victim = tgt, attacker = h, ability = s, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
                if not tgt.boss then tgt:AddNewModifier(h, s, "modifier_silence", { duration = 2.0 }) end
            end,
        },
        wisp_spirits = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                h._nativeSpiritsActiveUntil = now + 19.0
                h._nativeSpiritsRadius = 700
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, 700, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    ApplyDamage({ victim = foes[i], attacker = h, ability = s, damage = 90, damage_type = DAMAGE_TYPE_MAGICAL })
                end
            end,
        },
        wisp_spirits_in = {
            OnToggle = function(s)
                local h = s:GetCaster()
                if h and not h._null then h._nativeSpiritsRadius = 250 end
            end,
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if h and not h._null then h._nativeSpiritsRadius = 250 end
            end,
        },
        wisp_spirits_out = {
            OnToggle = function(s)
                local h = s:GetCaster()
                if h and not h._null then h._nativeSpiritsRadius = 700 end
            end,
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if h and not h._null then h._nativeSpiritsRadius = 700 end
            end,
        },
        brewmaster_drunken_brawler = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                h._brewStance = ((h._brewStance or 0) % 3) + 1
                h:AddNewModifier(h, s, "modifier_brewmaster_brawler_stance", { duration = -1, stance = h._brewStance })
            end,
        },
        earth_spirit_stone_caller = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null or not h._alive then return end
                local rawPt = s:GetCursorPosition() or h:GetAbsOrigin()
                local tx = clamp(rawPt.x or h._pos.x, -1820, 1820)
                local ty = clamp(rawPt.y or h._pos.y, -1820, 1820)
                local pt = newVector(tx, ty, groundZ(tx, ty))
                local stone = CreateUnitByName("npc_dota_earth_spirit_stone", pt, false, h, h, h:GetTeamNumber())
                if stone then
                    stone:AddNewModifier(h, s, "modifier_kill", { duration = 60 })
                    h._placedStones = h._placedStones or {}
                    h._placedStones[#h._placedStones + 1] = stone
                end
            end,
        },
        silencer_global_silence = {
            OnSpellStart = function(s)
                local h = s:GetCaster()
                if not h or h._null then return end
                local dur = s:GetSpecialValueFor("duration"); if dur <= 0 then dur = 4.5 end
                local foes = FindUnitsInRadius(h:GetTeamNumber(), h:GetAbsOrigin(), nil, FIND_UNITS_EVERYWHERE, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, 0, FIND_ANY_ORDER, false)
                for i = 1, #foes do
                    if not foes[i].boss then foes[i]:AddNewModifier(h, s, "modifier_silencer_global_silence", { duration = dur }) end
                end
            end,
        },
    }

    -- ========================================================================
    -- Ability Factory
    -- ========================================================================

    makeAbility = function(owner, name, optsAb)
        optsAb = optsAb or {}
        ensureKVLoaded()
        local customKV = abilityKV[name]
        local baseKV = BASE_ABILITY_KV[name]
        local kv = customKV or baseKV or {}
        local cls = rawget(_G, name)
        if not cls and customKV and type(customKV.ScriptFile) == "string" then
            local sf = customKV.ScriptFile:gsub("\\", "/"):gsub("/", "."):gsub("%.lua$", "")
            pcall(require, sf)
            cls = rawget(_G, name)
        end
        if not cls and NATIVE_ABILITY_PROXIES[name] then
            cls = NATIVE_ABILITY_PROXIES[name]
        end

        local behaviorRaw = optsAb.behaviorInt or kv.AbilityBehavior or kv.behavior or 0
        local behaviorInt = parseBehaviorString(behaviorRaw)
        if behaviorInt == 0 and not kv.AbilityBehavior and not kv.behavior then
            behaviorInt = DOTA_ABILITY_BEHAVIOR_NO_TARGET
        end

        local ab = {
            _name = name,
            _owner = owner,
            _level = optsAb.level or 0,
            _maxLevel = tonumber(kv.MaxLevel or kv.maxLevel) or 4,
            _cdEnd = 0,
            _hidden = isBehaviorFlag(behaviorInt, DOTA_ABILITY_BEHAVIOR_HIDDEN),
            _activated = true,
            _toggleState = false,
            _autoCast = false,
            _behaviorInt = behaviorInt,
            _cursorPos = newVector(0, 0, 0),
            _cursorTarget = nil,
            _kv = kv,
            _customKV = customKV,
            _baseKV = baseKV,
            _null = false,
            BaseClass = {},
        }
        -- Inherit real Lua ability script methods if defined on _G[name]
        local mt = {}
        if type(cls) == "table" then
            mt.__index = function(t, k)
                local v = cls[k]
                if v ~= nil then return v end
                return rawget(t, k)
            end
        end

        local baseMethods = {
            GetAbilityName = function(s) return s._name end,
            GetName = function(s) return s._name end,
            GetCaster = function(s) return s._owner end,
            GetOwner = function(s) return s._owner end,
            GetLevel = function(s) return s._level end,
            SetLevel = function(s, l) s._level = math.max(0, math.floor(tonumber(l) or 0)) end,
            GetMaxLevel = function(s) return s._maxLevel end,
            IsNull = function(s) return s._null end,
            IsItem = function() return false end,
            IsActivated = function(s) return s._activated end,
            SetActivated = function(s, b) s._activated = (b == true) end,
            IsHidden = function(s) return s._hidden end,
            SetHidden = function(s, b) s._hidden = (b == true) end,
            IsPassive = function(s) return isBehaviorFlag(s._behaviorInt, DOTA_ABILITY_BEHAVIOR_PASSIVE) end,
            IsToggle = function(s) return isBehaviorFlag(s._behaviorInt, DOTA_ABILITY_BEHAVIOR_TOGGLE) end,
            GetToggleState = function(s) return s._toggleState end,
            ToggleAbility = function(s)
                s._toggleState = not s._toggleState
                if type(s.OnToggle) == "function" then
                    local okT, errT = pcall(s.OnToggle, s)
                    if not okT then
                        stats.runtimeErrors = (stats.runtimeErrors or 0) + 1
                        print("[WC][S2Adapter] OnToggle error (" .. tostring(s._name) .. "): " .. tostring(errT))
                    end
                end
            end,
            GetAutoCastState = function(s) return s._autoCast end,
            SetAutoCastState = function(s, b) s._autoCast = (b == true) end,
            ToggleAutoCast = function(s) s._autoCast = not s._autoCast end,
            ShouldAltCast = function(s) return s._altCast == true end,
            SetAltCastState = function(s, b) s._altCast = (b == true) end,
            GetAbilityKeyValues = function(s) return s._kv or {} end,
            GetAbilityType = function(s)
                local raw = s._kv and (s._kv.AbilityType or s._kv.abilityType)
                if type(raw) == "string" then
                    return rawget(_G, raw) or 0
                end
                return tonumber(raw) or 0
            end,
            GetChannelTime = function(s)
                local lvl = math.max(1, s._level)
                if s._kv.AbilityChannelTime ~= nil then
                    return parseLevelValue(s._kv.AbilityChannelTime, lvl, 0)
                end
                return parseTableLevelValue(s._kv.channelTime, lvl, 0)
            end,
            EndChannel = function(s, bInterrupted)
                local o = s._owner
                if o and not o._null and o._channel and o._channel.ab == s then
                    return endChannelInternal(o, bInterrupted == true)
                end
                return false
            end,
            IsCooldownReady = function(s) return now >= s._cdEnd - 1e-6 end,
            GetCooldownTimeRemaining = function(s) return math.max(0, s._cdEnd - now) end,
            StartCooldown = function(s, d)
                local dur = tonumber(d) or s:GetCooldown(math.max(0, s._level - 1)) or 0
                s._cdEnd = now + math.max(0, dur)
            end,
            EndCooldown = function(s) s._cdEnd = 0 end,
            RefreshCharges = function() end,
            RefundManaCost = function(s)
                if s._owner and not s._owner._null then
                    s._owner:GiveMana(s._lastManaPaid or s:GetManaCost(math.max(0, s._level - 1)) or 0)
                end
            end,
            GetBehaviorInt = function(s) return s._behaviorInt end,
            GetBehavior = function(s) return s._behaviorInt end,
            GetCursorTarget = function(s) return s._cursorTarget end,
            GetCursorPosition = function(s)
                if s._cursorPos then return newVector(s._cursorPos.x, s._cursorPos.y, s._cursorPos.z) end
                return s._owner and s._owner:GetAbsOrigin() or newVector(0, 0, 0)
            end,
            SetCursorPosition = function(s, p)
                if p then s._cursorPos = newVector(p.x, p.y, p.z) end
            end,
            SetCursorTarget = function(s, t)
                s._cursorTarget = t
            end,
            GetDuration = function(s)
                local v = s:GetSpecialValueFor("duration")
                return (v and v > 0) and v or 0
            end,
            GetAbilityDamage = function(s)
                local lvl = math.max(1, s._level)
                local raw = s._kv.AbilityDamage or s._kv.damage
                if raw ~= nil then return parseTableLevelValue(raw, lvl, 0) end
                return s:GetSpecialValueFor("damage") or 0
            end,
            GetCooldown = function(s, lvlIdx)
                local lvl = (type(lvlIdx) == "number" and lvlIdx >= 0) and (lvlIdx + 1) or math.max(1, s._level)
                if s._kv.AbilityCooldown ~= nil then
                    return parseLevelValue(s._kv.AbilityCooldown, lvl, 0)
                end
                return parseTableLevelValue(s._kv.cooldown, lvl, 0)
            end,
            GetManaCost = function(s, lvlIdx)
                local lvl = (type(lvlIdx) == "number" and lvlIdx >= 0) and (lvlIdx + 1) or math.max(1, s._level)
                if s._kv.AbilityManaCost ~= nil then
                    return parseLevelValue(s._kv.AbilityManaCost, lvl, 0)
                end
                return parseTableLevelValue(s._kv.manaCost, lvl, 0)
            end,
            GetCastRange = function(s)
                local lvl = math.max(1, s._level)
                if s._kv.AbilityCastRange ~= nil then
                    return parseLevelValue(s._kv.AbilityCastRange, lvl, 0)
                end
                return parseTableLevelValue(s._kv.castRange, lvl, 0)
            end,
            GetEffectiveCastRange = function(s, pos, target)
                local base = s:GetCastRange(pos, target) or 0
                local bonus = (s._owner and s._owner.GetCastRangeBonus and s._owner:GetCastRangeBonus()) or 0
                return base + bonus
            end,
            GetCastPoint = function(s)
                if s._kv.AbilityCastPoint ~= nil then
                    return parseLevelValue(s._kv.AbilityCastPoint, math.max(1, s._level), 0.1)
                end
                return tonumber(s._kv.castPoint) or 0.1
            end,
            GetSpecialValueFor = function(s, key)
                local lvl = math.max(1, s._level)
                if optsAb.specials and optsAb.specials[key] ~= nil then
                    return parseTableLevelValue(optsAb.specials[key], lvl, 0)
                end
                if s._kv.specials and s._kv.specials[key] ~= nil then
                    return parseTableLevelValue(s._kv.specials[key], lvl, 0)
                end
                if type(s._kv.AbilityValues) == "table" and s._kv.AbilityValues[key] ~= nil then
                    local av = s._kv.AbilityValues[key]
                    if type(av) == "table" and av.value ~= nil then
                        return parseLevelValue(av.value, lvl, 0)
                    end
                    return parseLevelValue(av, lvl, 0)
                end
                return 0
            end,
            GetLevelSpecialValueFor = function(s, key, lvlIdx)
                local old = s._level
                s._level = math.max(1, (tonumber(lvlIdx) or 0) + 1)
                local v = s:GetSpecialValueFor(key)
                s._level = old
                return v
            end,
            IsFullyCastable = function(s)
                if s._null or s._level <= 0 or not s._activated or s:IsPassive() then return false end
                if not s:IsCooldownReady() then return false end
                local mc = s:GetManaCost(math.max(0, s._level - 1)) or 0
                if s._owner and s._owner._mana < mc then return false end
                return true
            end,
            entindex = function(s)
                if not s._entIdx then
                    nextEntIdx = nextEntIdx + 1
                    s._entIdx = nextEntIdx
                end
                return s._entIdx
            end,
        }

        for k, fn in pairs(baseMethods) do
            ab.BaseClass[k] = fn
            if not (type(cls) == "table" and type(cls[k]) == "function") then
                ab[k] = fn
            end
        end
        if type(cls) == "table" then
            setmetatable(ab, { __index = cls })
            -- Ensure methods defined directly on cls (like OnSpellStart, GetCooldown, OnProjectileHit_ExtraData) are callable
            -- and missing base methods remain on ab.
        else
            -- Engine-native C++ abilities (e.g., TA Gift 1 borrowed shields) expose OnSpellStart directly.
            ab.OnSpellStart = function() end
        end
        return ab
    end

    -- ========================================================================
    -- Combat & Damage
    -- ========================================================================

    local function applyDamageImpl(spec)
        if type(spec) ~= "table" then return 0 end
        local victim = spec.victim
        local attacker = spec.attacker
        local ability = spec.ability
        local rawDmg = tonumber(spec.damage) or 0
        local dmgType = spec.damage_type or DAMAGE_TYPE_PURE
        local dmgFlags = spec.damage_flags or DOTA_DAMAGE_FLAG_NONE
        if not victim or victim._null or not victim._alive or victim._isNonNpc then return 0 end
        if victim:IsInvulnerable() or victim:IsOutOfGame() then return 0 end
        if type(rawDmg) ~= "number" or rawDmg ~= rawDmg or math.abs(rawDmg) == math.huge or rawDmg <= 0 then return 0 end

        -- Run registered DamageFilter
        if damageFilterFn then
            local ft = {
                entindex_victim_const = victim:entindex(),
                entindex_attacker_const = (attacker and not attacker._null) and attacker:entindex() or -1,
                entindex_inflictor_const = (ability and not ability._null and ability.entindex) and ability:entindex() or -1,
                damage = rawDmg,
                damagetype_const = dmgType,
                damage_flags = dmgFlags,
                damage_flags_const = dmgFlags,
            }
            local okF, keep = pcall(damageFilterFn, damageFilterCtx, ft)
            if okF then
                if keep == false then return 0 end
                if type(ft.damage) == "number" then rawDmg = ft.damage end
                if type(ft.damagetype_const) == "number" then dmgType = ft.damagetype_const end
            else
                stats.runtimeErrors = (stats.runtimeErrors or 0) + 1
            end
        end
        if type(rawDmg) ~= "number" or rawDmg ~= rawDmg or math.abs(rawDmg) == math.huge or rawDmg <= 0 then return 0 end

        -- Absolute immunity checks
        if dmgType == DAMAGE_TYPE_PHYSICAL and maxModifierProp(victim, MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL, "GetAbsoluteNoDamagePhysical", spec) >= 1 then
            return 0
        end
        if dmgType == DAMAGE_TYPE_MAGICAL and maxModifierProp(victim, MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL, "GetAbsoluteNoDamageMagical", spec) >= 1 then
            return 0
        end
        if dmgType == DAMAGE_TYPE_PURE and maxModifierProp(victim, MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE, "GetAbsoluteNoDamagePure", spec) >= 1 then
            return 0
        end

        local dmg = rawDmg
        local isAttackCat = (spec.damage_category == DOTA_DAMAGE_CATEGORY_ATTACK)

        -- Outgoing damage % modifiers on attacker
        if attacker and not attacker._null then
            local evOut = {
                attacker = attacker,
                target = victim,
                damage_type = dmgType,
                damage_category = spec.damage_category or (ability and 0 or DOTA_DAMAGE_CATEGORY_ATTACK),
                inflictor = ability,
                record = spec.record,
            }
            local outPct = sumModifierProp(attacker, MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE, "GetModifierTotalDamageOutgoing_Percentage", evOut)
            if isAttackCat then
                outPct = outPct + sumModifierProp(attacker, MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE, "GetModifierBaseDamageOutgoing_Percentage", evOut)
            end
            dmg = dmg * math.max(0, 1 + outPct / 100)
        end

        -- Mitigation formula (real Dota 2 armor & MR formulas)
        if dmgType == DAMAGE_TYPE_PHYSICAL then
            local armor = victim:GetPhysicalArmorValue(false)
            local mult = 1 - (0.06 * armor) / (1 + 0.06 * math.abs(armor))
            dmg = dmg * math.max(0, mult)
        elseif dmgType == DAMAGE_TYPE_MAGICAL then
            local mr = victim:GetMagicalArmorValue()
            dmg = dmg * math.max(0, 1 - mr)
        end

        -- Incoming damage % modifiers on victim
        local inPct = sumModifierProp(victim, MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE, "GetModifierIncomingDamage_Percentage", {
            attacker = attacker,
            target = victim,
            damage = dmg,
            damage_type = dmgType,
            damage_flags = dmgFlags,
            damage_flags_const = dmgFlags,
            inflictor = ability,
        })
        dmg = math.max(0, dmg * math.max(0, 1 + inPct / 100))

        -- Constant damage block (e.g., pudge_flesh_heap)
        if not isBehaviorFlag(dmgFlags, DOTA_DAMAGE_FLAG_BYPASSES_BLOCK) then
            local block = maxModifierProp(victim, MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK, "GetModifierTotal_ConstantBlock", {
                attacker = attacker,
                target = victim,
                damage = dmg,
                damage_type = dmgType,
                inflictor = ability,
            })
            if block > 0 then
                dmg = math.max(0, dmg - block)
            end
        end

        local minHp = maxModifierProp(victim, MODIFIER_PROPERTY_MIN_HEALTH, "GetMinHealth", spec)
        if isBehaviorFlag(dmgFlags, DOTA_DAMAGE_FLAG_NON_LETHAL) and minHp < 1 then
            minHp = 1
        end

        local oldHp = victim._hp
        local newHp = math.max(minHp, oldHp - dmg)
        local actual = math.max(0, oldHp - newHp)
        victim._hp = newHp

        if actual > 0 and victim._name == "npc_dota_hero_primal_beast" and attacker ~= victim then
            victim._uproarStacks = math.min(5, (victim._uproarStacks or 0) + 1)
        end
        if actual > 0 and victim._isHero and attacker and attacker ~= victim and not attacker._null then
            if attacker._isHero or attacker.boss or attacker.wcBoss or attacker.wc == "mirror_copy" then
                victim._lastBlinkLockAt = now + 3.0
                if victim.RemoveModifierByName then
                    victim:RemoveModifierByName("modifier_flask_healing")
                    victim:RemoveModifierByName("modifier_clarity_potion")
                end
            end
        end

        -- Update adapter stats
        stats.damageDealt = stats.damageDealt + actual
        stats.damageTaken = stats.damageTaken + actual
        if victim._isHero then
            stats.heroDamageTaken = stats.heroDamageTaken + actual
        else
            stats.enemyDamageTaken = stats.enemyDamageTaken + actual
        end

        local hurtEv = {
            entindex_killed = victim:entindex(),
            entindex_attacker = (attacker and not attacker._null) and attacker:entindex() or -1,
            entindex_inflictor = (ability and not ability._null and ability.entindex) and ability:entindex() or -1,
            damagebits = dmgFlags,
            damage = actual,
            damage_type = dmgType,
        }
        fireGameEvent("entity_hurt", hurtEv)

        if damageDepth < 6 then
            damageDepth = damageDepth + 1
            local modEv = {
                unit = victim,
                attacker = attacker,
                damage = actual,
                original_damage = rawDmg,
                damage_type = dmgType,
                damage_flags = dmgFlags,
                damage_flags_const = dmgFlags,
                inflictor = ability,
                record = spec.record,
            }
            dispatchModifierEvent(victim, MODIFIER_EVENT_ON_TAKEDAMAGE, "OnTakeDamage", modEv)
            if attacker and attacker ~= victim and not attacker._null then
                dispatchModifierEvent(attacker, MODIFIER_EVENT_ON_TAKEDAMAGE, "OnTakeDamage", modEv)
            end
            damageDepth = damageDepth - 1
        end

        if victim._hp <= 0 and victim._alive then
            victim._alive = false
            victim._hp = 0
            victim._order = nil
            victim._atkState = "idle"
            victim._isMoving = false
            endChannelInternal(victim, true)
            stats.kills = stats.kills + 1
            if victim._isHero then
                stats.heroDeaths = stats.heroDeaths + 1
            else
                stats.enemyKills = stats.enemyKills + 1
            end
            local killEv = {
                entindex_killed = victim:entindex(),
                entindex_attacker = (attacker and not attacker._null) and attacker:entindex() or -1,
                entindex_inflictor = (ability and not ability._null and ability.entindex) and ability:entindex() or -1,
            }
            dispatchEventAllUnits(MODIFIER_EVENT_ON_DEATH, "OnDeath", { unit = victim, attacker = attacker })
            fireGameEvent("entity_killed", killEv)
            -- Remove non-persistent modifiers on death
            local snap = getUnitModifiersSorted(victim)
            for i = 1, #snap do
                local m = snap[i]
                if not m._null then
                    local keepOnDeath = (type(m.RemoveOnDeath) == "function" and m:RemoveOnDeath() == false)
                    if not keepOnDeath then
                        m:Destroy()
                    end
                end
            end
        end

        return actual
    end

    -- ========================================================================
    -- Projectile Manager
    -- ========================================================================

    local function spawnAttackProjectile(attacker, target, dmg, record, optsAtk)
        nextProjId = nextProjId + 1
        local id = nextProjId
        local startPos = attacker:GetAbsOrigin() + newVector(0, 0, 70)
        local speed = math.max(100, attacker._projSpeed or 900)
        activeTrackProjs[id] = {
            id = id,
            isAttack = true,
            source = attacker,
            target = target,
            pos = startPos,
            speed = speed,
            dmg = dmg,
            record = record,
            processProcs = optsAtk and optsAtk.processProcs ~= false,
        }
        stats.projectilesFired = stats.projectilesFired + 1
        return id
    end

    local function performAttackImpl(u, target, useCastAttackOrb, processProcs, skipCooldown, ignoreInvis, useProjectile, fakeAttack, neverMiss)
        if not u or u._null or not u._alive then return false end
        if not target or target._null or not target._alive then return false end
        if target:IsInvulnerable() or target:IsOutOfGame() or target:IsAttackImmune() then return false end
        if u:IsDisarmed() and not skipCooldown then return false end

        nextAttackRecord = nextAttackRecord + 1
        local record = nextAttackRecord
        local dmg = u:GetAverageTrueAttackDamage(target)
        local atkEv = {
            attacker = u,
            target = target,
            record = record,
            original_damage = dmg,
            damage = dmg,
            damage_category = DOTA_DAMAGE_CATEGORY_ATTACK,
        }
        dispatchModifierEvent(u, MODIFIER_EVENT_ON_ATTACK, "OnAttack", atkEv)

        if not skipCooldown then
            u._atkReadyAt = now + u:GetSecondsPerAttack(false)
        end

        if useProjectile and u._isRanged and u._projSpeed and u._projSpeed > 0 then
            spawnAttackProjectile(u, target, dmg, record, { processProcs = processProcs })
            return true
        end

        local dealt = applyDamageImpl({
            victim = target,
            attacker = u,
            damage = dmg,
            damage_type = DAMAGE_TYPE_PHYSICAL,
            damage_category = DOTA_DAMAGE_CATEGORY_ATTACK,
            record = record,
        })
        atkEv.damage = dealt
        stats.attacksLanded = stats.attacksLanded + 1
        if processProcs ~= false then
            dispatchModifierEvent(u, MODIFIER_EVENT_ON_ATTACK_LANDED, "OnAttackLanded", atkEv)
            dispatchModifierEvent(target, MODIFIER_EVENT_ON_ATTACK_LANDED, "OnAttackLanded", atkEv)
        end
        return true
    end

    -- ========================================================================
    -- Ability Casting
    -- ========================================================================

    local function executeAbilityCast(u, ab, target, pos, pid)
        if not u or u._null or not u._alive then return false end
        if not ab or ab._null or ab._level <= 0 or not ab._activated then return false end
        if u:IsStunned() or u:IsHexed() or u:IsSilenced() then return false end
        if not ab:IsCooldownReady() then return false end

        local lvlIdx = math.max(0, ab._level - 1)
        local mc = ab:GetManaCost(lvlIdx) or 0
        if u._mana < mc then return false end

        -- Optional custom cast filter checks
        if target and type(ab.CastFilterResultTarget) == "function" then
            local okT, codeT = pcall(ab.CastFilterResultTarget, ab, target)
            if okT and codeT ~= UF_SUCCESS then return false end
        end
        if pos and type(ab.CastFilterResultLocation) == "function" then
            local okF, code = pcall(ab.CastFilterResultLocation, ab, pos)
            if okF and code ~= UF_SUCCESS then return false end
        end
        if not target and type(ab.CastFilterResult) == "function" then
            local okC, codeC = pcall(ab.CastFilterResult, ab)
            if okC and codeC ~= UF_SUCCESS then return false end
        end

        ab._cursorTarget = target
        ab._cursorPos = pos and newVector(pos.x, pos.y, pos.z) or (target and target:GetAbsOrigin() or u:GetAbsOrigin())

        -- Turn toward cast location
        if not target or target ~= u then
            local dest = target and target:GetAbsOrigin() or ab._cursorPos
            if dest and (dest - u._pos):Length2D() > 1 then
                u:FaceTowards(dest)
            end
        end

        if type(ab.OnAbilityPhaseStart) == "function" then
            local okP, proceed = pcall(ab.OnAbilityPhaseStart, ab)
            if okP and proceed == false then return false end
        end

        -- Interrupt any previous active channel before committing new cast
        if u._channel then
            endChannelInternal(u, true)
        end

        -- Deduct mana & start cooldown
        ab._lastManaPaid = mc
        if mc > 0 then
            u._mana = math.max(0, u._mana - mc)
            dispatchModifierEvent(u, MODIFIER_EVENT_ON_SPENT_MANA, "OnSpentMana", { unit = u, ability = ab, cost = mc })
        end
        local cd = ab:GetCooldown(lvlIdx) or 0
        if cd > 0 then
            ab:StartCooldown(cd)
        end
        stats.abilitiesCast = stats.abilitiesCast + 1

        -- Start real channel state BEFORE OnSpellStart so EndChannel(true) inside OnSpellStart cancels cleanly
        local chanDur = 0
        if type(ab.GetChannelTime) == "function" then
            local okCh, chVal = pcall(ab.GetChannelTime, ab)
            if okCh and type(chVal) == "number" and chVal > 0 then
                chanDur = chVal
            end
        end
        if chanDur > 0 then
            u._channel = { ab = ab, endTime = now + chanDur, elapsed = 0 }
            u._activeAbility = ab
        end

        dispatchEventAllUnits(MODIFIER_EVENT_ON_ABILITY_EXECUTED, "OnAbilityExecuted", {
            unit = u, ability = ab, target = target,
        })

        if type(ab.OnSpellStart) == "function" then
            local okS, errS = pcall(ab.OnSpellStart, ab)
            if not okS then
                if u._channel and u._channel.ab == ab then
                    endChannelInternal(u, true)
                end
                stats.runtimeErrors = (stats.runtimeErrors or 0) + 1
                print("[WC][S2Adapter] OnSpellStart error (" .. tostring(ab._name) .. "): " .. tostring(errS))
                return false
            end
        end
        -- Remove depleted consumable items after successful execution
        if ab:IsItem() and ab._consumable and (ab._charges or 0) <= 0 then
            u:RemoveItem(ab)
        end
        -- Magic Wand charge gain on visible enemy non-item casts within 1200u
        if not ab:IsItem() and not u._null then
            for i = 1, #unitList do
                local other = unitList[i]
                if other and not other._null and other._alive and other._isHero and other._team ~= u._team then
                    local dx = other._pos.x - u._pos.x
                    local dy = other._pos.y - u._pos.y
                    if (dx * dx + dy * dy) <= (1200 * 1200) then
                        local wand = other:FindItemInInventory("item_magic_wand")
                        if wand and not wand._null and (wand._charges or 0) < (wand._maxCharges or 20) then
                            wand._charges = (wand._charges or 0) + 1
                        end
                    end
                end
            end
        end
        -- [SIM_SHIM_FOR_WINTER_BUG] winter/mages.lua:204-242,536 only sets wc_jaunt:SetActivated(m.orb~=nil)
        -- inside P.sync(), never on wc_orb cast or orb end. Mirror orb state onto wc_jaunt activation cleanly.
        if ab._name == "wc_orb" and u._name == "npc_dota_hero_puck" then
            local mg = u:FindModifierByName("modifier_winter_gifts")
            local jAb = u:FindAbilityByName("wc_jaunt")
            if jAb then
                local hasOrb = (mg and mg.orb and not mg.orb.cancelled and now < (mg.orb.finish or 0)) == true
                jAb:SetActivated(hasOrb)
            end
        end
        return true
    end

    -- ========================================================================
    -- Unit Factory
    -- ========================================================================

    makeUnit = function(unitName, pos, teamNum, isHero, playerId, extraOpts)
        ensureKVLoaded()
        extraOpts = extraOpts or {}
        nextEntIdx = nextEntIdx + 1
        local idx = nextEntIdx

        local uKV = unitKV[unitName] or {}
        local hKV = isHero and HERO_BASE_STATS[unitName] or nil
        local initX = pos and pos.x or 0
        local initY = pos and pos.y or 0
        local initZ = (pos and pos.z) or groundZ(initX, initY)

        local atkCap = uKV.AttackCapabilities or ""
        local isRanged = (hKV and hKV.ranged) or (atkCap == "DOTA_UNIT_CAP_RANGED_ATTACK")
        local hull = (hKV and hKV.hull) or HULL_BY_NAME[uKV.BoundsHullName or ""] or 24
        local maxHp = tonumber(uKV.StatusHealth) or (hKV and hKV.hp) or (isHero and 1600 or 500)
        local maxMana = tonumber(uKV.StatusMana) or (hKV and hKV.mana) or (isHero and 800 or 0)
        local dmgMin = tonumber(uKV.AttackDamageMin) or (hKV and hKV.dmgMin) or 35
        local dmgMax = tonumber(uKV.AttackDamageMax) or (hKV and hKV.dmgMax) or math.max(dmgMin, 45)
        local atkRate = tonumber(uKV.AttackRate) or (hKV and hKV.attackRate) or 1.5
        local atkPoint = tonumber(uKV.AttackAnimationPoint) or (hKV and hKV.attackPoint) or 0.33
        local atkRange = tonumber(uKV.AttackRange) or (hKV and hKV.attackRange) or (isRanged and 480 or 145)
        local projSpeed = tonumber(uKV.ProjectileSpeed) or (hKV and hKV.projSpeed) or (isRanged and 900 or 0)
        local projModel = uKV.ProjectileModel or (hKV and hKV.projModel) or ""
        local moveSpeed = tonumber(uKV.MovementSpeed) or (hKV and hKV.moveSpeed) or 310
        if uKV.MovementCapabilities == "DOTA_UNIT_CAP_MOVE_NONE" then moveSpeed = 0 end
        local armor = tonumber(uKV.ArmorPhysical) or (hKV and hKV.armor) or 0
        local mr = (tonumber(uKV.MagicalResistance) or (hKV and hKV.mr) or 0) / 100.0
        local hpRegen = tonumber(uKV.StatusHealthRegen) or (hKV and hKV.hpRegen) or 0
        local manaRegen = tonumber(uKV.StatusManaRegen) or (hKV and hKV.manaRegen) or 0
        local modelScale = tonumber(uKV.ModelScale) or 1.0
        local level = tonumber(uKV.Level) or (isHero and 18 or 3)
        local turnRate = tonumber(uKV.MovementTurnRate) or (hKV and hKV.turnRate) or 0.7

        local u = {
            _idx = idx,
            _name = unitName or "npc_test_unit",
            _classname = extraOpts.classname or (isHero and "npc_dota_hero" or "npc_dota_creature"),
            _pos = newVector(initX, initY, initZ),
            _fwd = newVector(1, 0, 0),
            _angles = newVector(0, 0, 0),
            _team = teamNum or DOTA_TEAM_BADGUYS,
            _isHero = not not isHero,
            _isConsideredHero = (tonumber(uKV.ConsideredHero) == 1) or not not isHero,
            _playerId = playerId or -1,
            _owner = nil,
            _alive = true,
            _null = false,
            _hp = maxHp,
            _maxHp = maxHp,
            _hpRegen = hpRegen,
            _mana = maxMana,
            _maxMana = maxMana,
            _manaRegen = manaRegen,
            _armor = armor,
            _mr = mr,
            _dmgMin = dmgMin,
            _dmgMax = dmgMax,
            _atkRate = atkRate,
            _atkPoint = atkPoint,
            _atkRange = atkRange,
            _isRanged = isRanged,
            _projSpeed = projSpeed,
            _projModel = projModel,
            _moveSpeed = moveSpeed,
            _hull = hull,
            _turnRate = turnRate, -- rad per 0.03s Dota convention
            _modelScale = modelScale,
            _model = uKV.Model or "models/test/mock_unit.vmdl",
            _level = level,
            _gold = isHero and 600 or 0,
            _str = hKV and hKV.str or 0,
            _agi = hKV and hKV.agi or 0,
            _int = hKV and hKV.int or 0,
            _noDraw = false,
            _scepter = false,
            _shard = false,
            _activeAbility = nil,
            _channel = nil,
            _cursorPos = nil,
            _modifiers = {},    -- [name] = mod (latest if multiple)
            _modOrder = {},     -- deterministic list of active modifier instances
            _hMotionMods = {},  -- active horizontal motion controller modifiers
            _vMotionMods = {},  -- active vertical motion controller modifiers
            _abilities = {},
            _items = {},
            _itemBonuses = { dmg = 0, armor = 0, mr = 0, as = 0, ms = 0, hp = 0, mana = 0, hpRegen = 0, manaRegen = 0, str = 0, agi = 0, int = 0, lifesteal = 0 },
            _thinks = {},
            _order = nil,       -- nil | "move" | "attack_move" | "attack_target" | "hold"
            _moveGoal = nil,
            _attackTarget = nil,
            _isMoving = false,
            _desiredFwd = nil,
            _atkState = "idle", -- "idle" | "windup"
            _atkReadyAt = 0,
            _atkLandAt = 0,
            _atkSwingTarget = nil,
            _bountyGoldMin = tonumber(uKV.BountyGoldMin) or 0,
            _bountyGoldMax = tonumber(uKV.BountyGoldMax) or 0,
        }

        function u:entindex() return self._idx end
        function u:GetEntityIndex() return self._idx end
        function u:GetUnitName() return self._name end
        function u:GetName() return self._name end
        function u:GetClassname() return self._classname end
        function u:GetAbsOrigin() return newVector(self._pos.x, self._pos.y, self._pos.z) end
        function u:SetAbsOrigin(p)
            if p then self._pos = newVector(p.x, p.y, p.z) end
        end
        function u:SetOrigin(p) self:SetAbsOrigin(p) end
        function u:GetForwardVector() return newVector(self._fwd.x, self._fwd.y, self._fwd.z) end
        function u:SetForwardVector(v)
            if not v then return end
            local nv = newVector(v.x, v.y, 0)
            if nv:Length2D() > 1e-4 then
                self._fwd = nv:Normalized()
                self._desiredFwd = nil
                self._angles.y = math.deg(math.atan2(self._fwd.y, self._fwd.x))
            end
        end
        function u:FaceTowards(p)
            if not p then return end
            if maxModifierProp(self, MODIFIER_PROPERTY_DISABLE_TURNING, "GetModifierDisableTurning") >= 1 then return end
            local d = newVector(p.x - self._pos.x, p.y - self._pos.y, 0)
            if d:Length2D() > 1 then
                self._desiredFwd = d:Normalized()
            end
        end
        function u:SetAngles(p, y, r) self._angles = newVector(p or 0, y or 0, r or 0) end
        function u:SetAbsAngles(p, y, r) self._angles = newVector(p or 0, y or 0, r or 0) end
        function u:GetAbsAngles() return self._angles.x, self._angles.y, self._angles.z end
        function u:GetAngles() return newQAngle(self._angles.x, self._angles.y, self._angles.z) end
        function u:GetTeamNumber() return self._team end
        function u:GetTeam() return self._team end
        function u:SetTeam(t) self._team = t end
        function u:IsRealHero() return self._isHero and self._playerId ~= nil and self._playerId >= 0 end
        function u:IsHero() return self._isHero end
        function u:IsConsideredHero() return self._isConsideredHero or self._isHero end
        function u:IsIllusion() return false end
        function u:IsCreep() return not self._isHero end
        function u:IsCreature() return not self._isHero end
        function u:IsBuilding() return false end
        function u:IsTower() return false end
        function u:IsAncient() return false end
        function u:IsMechanical() return false end
        function u:IsOther() return false end
        function u:IsAlive() return self._alive and not self._null end
        function u:IsNull() return self._null end
        function u:IsReincarnating() return false end
        function u:IsStunned() return unitHasState(self, MODIFIER_STATE_STUNNED) end
        function u:IsHexed() return unitHasState(self, MODIFIER_STATE_HEXED) end
        function u:IsSilenced() return unitHasState(self, MODIFIER_STATE_SILENCED) end
        function u:IsDisarmed() return unitHasState(self, MODIFIER_STATE_DISARMED) end
        function u:IsRooted() return unitHasState(self, MODIFIER_STATE_ROOTED) end
        function u:IsInvulnerable() return unitHasState(self, MODIFIER_STATE_INVULNERABLE) end
        function u:IsMagicImmune() return unitHasState(self, MODIFIER_STATE_MAGIC_IMMUNE) end
        function u:IsDebuffImmune() return unitHasState(self, MODIFIER_STATE_DEBUFF_IMMUNE) or self:IsMagicImmune() end
        function u:IsAttackImmune() return unitHasState(self, MODIFIER_STATE_ATTACK_IMMUNE) end
        function u:IsOutOfGame() return unitHasState(self, MODIFIER_STATE_OUT_OF_GAME) end
        function u:IsInvisible() return unitHasState(self, MODIFIER_STATE_INVISIBLE) end
        function u:IsCommandRestricted() return unitHasState(self, MODIFIER_STATE_COMMAND_RESTRICTED) end
        function u:PassivesDisabled() return unitHasState(self, MODIFIER_STATE_PASSIVES_DISABLED) end
        function u:IsChanneling() return (self._channel ~= nil) or self:HasModifier("modifier_wc_ogre_channel") end
        function u:FirstMoveChild() return nil end
        function u:NextMovePeer() return nil end
        function u:ScriptLookupAttachment() return 1 end
        function u:GetAttachmentOrigin() return self:GetAbsOrigin() + newVector(0, 0, 80) end
        function u:SetCursorPosition(p) self._cursorPos = p and newVector(p.x, p.y, p.z) or nil end
        function u:SetCursorCastTarget(t) self._cursorTarget = t end
        function u:GetBaseAttackTime() return self._atkRate or 1.5 end
        function u:SetBaseAttackTime(v) self._atkRate = math.max(0.2, tonumber(v) or self._atkRate or 1.5) end
        function u:GetAttackAnimationPoint() return self._atkPoint or 0.33 end
        function u:IsRangedAttacker() return self._isRanged == true end
        function u:GetAttackCapability() return self._isRanged and DOTA_UNIT_CAP_RANGED_ATTACK or DOTA_UNIT_CAP_MELEE_ATTACK end
        function u:SetAttackCapability(cap)
            if cap == DOTA_UNIT_CAP_RANGED_ATTACK then
                self._isRanged = true
                if (self._projSpeed or 0) <= 0 then self._projSpeed = 900 end
            elseif cap == DOTA_UNIT_CAP_MELEE_ATTACK then
                self._isRanged = false
            end
        end
        function u:SetOriginalModel(m) self._originalModel = m end
        function u:SetModel(m) self._model = m end
        function u:TriggerSpellAbsorb() return false end
        function u:IsCurrentlyHorizontalMotionControlled() return #self._hMotionMods > 0 end
        function u:IsCurrentlyVerticalMotionControlled() return #self._vMotionMods > 0 end
        function u:RemoveHorizontalMotionController(mod)
            for i = #self._hMotionMods, 1, -1 do
                if self._hMotionMods[i] == mod then table.remove(self._hMotionMods, i) end
            end
        end
        function u:RemoveVerticalMotionController(mod)
            for i = #self._vMotionMods, 1, -1 do
                if self._vMotionMods[i] == mod then table.remove(self._vMotionMods, i) end
            end
        end
        function u:InterruptMotionControllers()
            local hCopy = {}
            for i = 1, #self._hMotionMods do hCopy[i] = self._hMotionMods[i] end
            for i = 1, #hCopy do
                if hCopy[i] and not hCopy[i]._null and type(hCopy[i].OnHorizontalMotionInterrupted) == "function" then
                    pcall(hCopy[i].OnHorizontalMotionInterrupted, hCopy[i])
                end
            end
            self._hMotionMods = {}
            local vCopy = {}
            for i = 1, #self._vMotionMods do vCopy[i] = self._vMotionMods[i] end
            for i = 1, #vCopy do
                if vCopy[i] and not vCopy[i]._null and type(vCopy[i].OnVerticalMotionInterrupted) == "function" then
                    pcall(vCopy[i].OnVerticalMotionInterrupted, vCopy[i])
                end
            end
            self._vMotionMods = {}
        end
        function u:AddNoDraw() self._noDraw = true end
        function u:RemoveNoDraw() self._noDraw = false end
        function u:GetHealth() return self._hp end
        function u:GetMaxHealth()
            local ib = self._itemBonuses
            local bonusHp = (ib and ((ib.hp or 0) + (ib.str or 0) * 22)) or 0
            local modHp = sumModifierProp(self, MODIFIER_PROPERTY_HEALTH_BONUS, "GetModifierHealthBonus")
                + sumModifierProp(self, MODIFIER_PROPERTY_EXTRA_HEALTH_BONUS, "GetModifierExtraHealthBonus")
            return math.max(1, self._maxHp + bonusHp + modHp)
        end
        function u:GetHealthPercent()
            local mx = self:GetMaxHealth()
            return (mx > 0) and (self._hp / mx * 100) or 0
        end
        function u:SetHealth(v) self._hp = clamp(tonumber(v) or 0, 0, self:GetMaxHealth()) end
        function u:SetBaseMaxHealth(v)
            local nv = math.max(1, tonumber(v) or 1)
            self._maxHp = nv
            self._hp = math.min(self._hp, self:GetMaxHealth())
        end
        function u:SetMaxHealth(v)
            local nv = math.max(1, tonumber(v) or 1)
            self._maxHp = nv
            self._hp = math.min(self._hp, self:GetMaxHealth())
        end
        function u:SetBaseHealthRegen(v) self._hpRegen = tonumber(v) or self._hpRegen end
        function u:Heal(v)
            if not self._alive or self._null then return end
            local amt = math.max(0, tonumber(v) or 0)
            local oldHp = self._hp
            self._hp = math.min(self:GetMaxHealth(), self._hp + amt)
            local gain = self._hp - oldHp
            if gain > 0 then
                dispatchModifierEvent(self, MODIFIER_EVENT_ON_HEALTH_GAINED, "OnHealthGained", { unit = self, gain = gain })
            end
        end
        function u:GetMana() return self._mana end
        function u:GetMaxMana()
            local ib = self._itemBonuses
            local bonusMp = (ib and ((ib.mana or 0) + (ib.int or 0) * 12)) or 0
            local modMp = sumModifierProp(self, MODIFIER_PROPERTY_MANA_BONUS, "GetModifierManaBonus")
            return math.max(0, self._maxMana + bonusMp + modMp)
        end
        function u:GetManaRegen()
            local ib = self._itemBonuses
            local iReg = (ib and ((ib.manaRegen or 0) + (ib.int or 0) * 0.05)) or 0
            return self._manaRegen + iReg + sumModifierProp(self, MODIFIER_PROPERTY_MANA_REGEN_CONSTANT, "GetModifierConstantManaRegen")
        end
        function u:SetMana(v) self._mana = clamp(tonumber(v) or 0, 0, self:GetMaxMana()) end
        function u:GiveMana(v)
            if not self._alive or self._null then return end
            local amt = math.max(0, tonumber(v) or 0)
            local oldMp = self._mana
            self._mana = clamp(self._mana + amt, 0, self:GetMaxMana())
            local gain = self._mana - oldMp
            if gain > 0 then
                dispatchModifierEvent(self, MODIFIER_EVENT_ON_MANA_GAINED, "OnManaGained", { unit = self, gain = gain })
            end
        end
        function u:ReduceMana(v) self._mana = clamp(self._mana - math.max(0, tonumber(v) or 0), 0, self:GetMaxMana()) end
        function u:SpendMana(v, ab)
            local cost = math.max(0, tonumber(v) or 0)
            self._mana = math.max(0, self._mana - cost)
            dispatchModifierEvent(self, MODIFIER_EVENT_ON_SPENT_MANA, "OnSpentMana", { unit = self, ability = ab, cost = cost })
        end
        function u:GetLevel() return self._level end
        function u:HeroLevelUp()
            self._level = (self._level or 1) + 1
            self._str = (self._str or 20) + 2
            self._agi = (self._agi or 15) + 1.5
            self._int = (self._int or 15) + 1.5
            self._maxHp = (self._maxHp or 500) + 45
            self._hp = math.min(self:GetMaxHealth(), (self._hp or 0) + 45)
            self._maxMana = (self._maxMana or 0) + 24
            self._mana = math.min(self:GetMaxMana(), (self._mana or 0) + 24)
            self._dmgMin = (self._dmgMin or 30) + 2
            self._dmgMax = (self._dmgMax or 35) + 2
        end
        function u:CalculateStatBonus()
            recomputeItemBonuses(self)
            self._hp = clamp(self._hp, 0, self:GetMaxHealth())
            self._mana = clamp(self._mana, 0, self:GetMaxMana())
        end
        function u:GetBaseStrength() return self._str or 20 end
        function u:SetBaseStrength(v) self._str = math.max(1, tonumber(v) or self._str or 20) end
        function u:GetBaseAgility() return self._agi or 15 end
        function u:SetBaseAgility(v) self._agi = math.max(1, tonumber(v) or self._agi or 15) end
        function u:GetBaseIntellect() return self._int or 15 end
        function u:SetBaseIntellect(v) self._int = math.max(1, tonumber(v) or self._int or 15) end
        function u:GetStrength()
            local ib = self._itemBonuses
            return (self._str or 0) + (ib and ib.str or 0) + sumModifierProp(self, MODIFIER_PROPERTY_STATS_STRENGTH_BONUS, "GetModifierBonusStats_Strength")
        end
        function u:GetAgility()
            local ib = self._itemBonuses
            return (self._agi or 0) + (ib and ib.agi or 0) + sumModifierProp(self, MODIFIER_PROPERTY_STATS_AGILITY_BONUS, "GetModifierBonusStats_Agility")
        end
        function u:GetIntellect(bExcludeBonus)
            if bExcludeBonus then return self._int or 0 end
            local ib = self._itemBonuses
            return (self._int or 0) + (ib and ib.int or 0) + sumModifierProp(self, MODIFIER_PROPERTY_STATS_INTELLECT_BONUS, "GetModifierBonusStats_Intellect")
        end
        function u:GetPlayerOwnerID() return self._playerId end
        function u:GetPlayerID() return self._playerId end
        function u:GetOwner() return self._owner end
        function u:GetOwnerEntity() return self._owner end
        function u:SetOwner(o) self._owner = o end
        function u:GetGold() return self._gold end
        function u:SetGold(g) self._gold = math.max(0, tonumber(g) or 0) end
        function u:SpendGold(amount, reason)
            local amt = math.max(0, tonumber(amount) or 0)
            if amt <= 0 then return 0 end
            return self:ModifyGold(-amt, true, reason or DOTA_ModifyGold_PurchaseItem or 1)
        end
        function u:ModifyGold(d, reliable, reason)
            local delta = tonumber(d) or 0
            if modifyGoldFilterFn then
                local ft = { player_id_const = self._playerId, gold = delta, reliable_const = reliable and 1 or 0, reason_const = reason or 0 }
                local okF, keep = pcall(modifyGoldFilterFn, modifyGoldFilterCtx, ft)
                if okF and keep == false then return 0 end
                if okF and type(ft.gold) == "number" then delta = ft.gold end
            end
            self._gold = math.max(0, self._gold + delta)
            return delta
        end
        function u:HasScepter() return self._scepter or self:HasModifier("modifier_item_ultimate_scepter") or self:HasModifier("modifier_item_ultimate_scepter_consumed") end
        function u:HasShard() return self._shard or self:HasModifier("modifier_item_aghanims_shard") end
        function u:GetCastRangeBonus() return sumModifierProp(self, MODIFIER_PROPERTY_CAST_RANGE_BONUS_STACKING, "GetModifierCastRangeBonusStacking") end
        function u:Script_GetAttackRange()
            return self._atkRange + sumModifierProp(self, MODIFIER_PROPERTY_ATTACK_RANGE_BONUS, "GetModifierAttackRangeBonus")
        end
        function u:GetBaseAttackRange() return self._atkRange end
        function u:GetBaseDamageMin() return self._dmgMin end
        function u:GetBaseDamageMax() return self._dmgMax end
        function u:SetBaseDamageMin(v) self._dmgMin = tonumber(v) or self._dmgMin end
        function u:SetBaseDamageMax(v) self._dmgMax = tonumber(v) or self._dmgMax end
        function u:GetAverageTrueAttackDamage(target)
            local avg = (self._dmgMin + self._dmgMax) * 0.5
            local ib = self._itemBonuses
            local iDmg = (ib and ((ib.dmg or 0) + ((ib.str or 0) + (ib.agi or 0) + (ib.int or 0)) * 0.45)) or 0
            local bonus = iDmg
                + sumModifierProp(self, MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE, "GetModifierPreAttack_BonusDamage", target)
                + sumModifierProp(self, MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE, "GetModifierBaseAttack_BonusDamage", target)
            return math.max(1, avg + bonus)
        end
        function u:GetPhysicalArmorBaseValue() return self._armor or 2 end
        function u:GetPhysicalArmorValue()
            local ib = self._itemBonuses
            local iArm = (ib and ((ib.armor or 0) + (ib.agi or 0) * 0.167)) or 0
            return self._armor + iArm + sumModifierProp(self, MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS, "GetModifierPhysicalArmorBonus")
        end
        function u:SetPhysicalArmorBaseValue(v) self._armor = tonumber(v) or self._armor end
        function u:GetMagicalArmorValue()
            local ib = self._itemBonuses
            local iMr = (ib and (ib.mr or 0) / 100.0) or 0.0
            local bonus = sumModifierProp(self, MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS, "GetModifierMagicalResistanceBonus") / 100.0
            return clamp(self._mr + iMr + bonus, -1.0, 0.99)
        end
        function u:GetBaseMagicalResistanceValue() return self._mr * 100 end
        function u:SetBaseMagicalResistanceValue(v) self._mr = (tonumber(v) or 0) / 100.0 end
        function u:GetSecondsPerAttack()
            local ib = self._itemBonuses
            local iAs = (ib and ((ib.as or 0) + (ib.agi or 0))) or 0
            local bonusAS = iAs + sumModifierProp(self, MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT, "GetModifierAttackSpeedBonus_Constant")
            local asMult = math.max(0.2, (100 + bonusAS) / 100)
            return math.max(0.2, self._atkRate / asMult)
        end
        function u:GetAttackSpeed()
            local ib = self._itemBonuses
            local iAs = (ib and ((ib.as or 0) + (ib.agi or 0))) or 0
            return math.max(0.2, 1.0 + (iAs + sumModifierProp(self, MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT, "GetModifierAttackSpeedBonus_Constant")) / 100)
        end
        function u:GetDisplayAttackSpeed() return self:GetAttackSpeed() * 100 end
        function u:GetRangedProjectileName() return self._projModel end
        function u:GetProjectileSpeed() return self._projSpeed end
        function u:SetBaseMoveSpeed(s) self._moveSpeed = math.max(0, tonumber(s) or self._moveSpeed) end
        function u:GetBaseMoveSpeed() return self._moveSpeed end
        function u:GetIdealSpeed()
            local absMs = maxModifierProp(self, MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE, "GetModifierMoveSpeed_Absolute")
            if absMs > 0 then return absMs * physics.moveSpeedScale end
            local ib = self._itemBonuses
            local iMs = (ib and ib.ms) or 0
            local add = iMs + sumModifierProp(self, MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT, "GetModifierMoveSpeedBonus_Constant")
            local pct = sumModifierProp(self, MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE, "GetModifierMoveSpeedBonus_Percentage")
            return clamp((self._moveSpeed + add) * math.max(0.15, 1 + pct / 100) * physics.moveSpeedScale, 0, 550 * math.max(1.0, physics.moveSpeedScale))
        end
        function u:GetMoveSpeedModifier(base) return self:GetIdealSpeed() end
        function u:GetModelName() return self._model end
        function u:GetModelScale() return self._modelScale end
        function u:SetModelScale(s) self._modelScale = tonumber(s) or self._modelScale end
        function u:SetRenderColor() end
        function u:GetHullRadius() return self._hull end
        function u:SetHullRadius(r) self._hull = math.max(8, tonumber(r) or self._hull) end
        function u:IsMoving() return self._isMoving end
        function u:GetAttackTarget() return self._attackTarget end
        function u:SetForceAttackTarget(t) self._attackTarget = t; if t then self._order = "attack_target" end end
        function u:SetMinimumGoldBounty(v) self._bountyGoldMin = v end
        function u:SetMaximumGoldBounty(v) self._bountyGoldMax = v end
        function u:GetGoldBounty() return math.floor(((self._bountyGoldMin or 0) + (self._bountyGoldMax or 0)) * 0.5) end
        function u:SetMoveCapability(c) self._moveCap = c end
        function u:SetSequence(s) self._seq = s end
        function u:ResetSequence() self._seq = nil end
        function u:Purge(rmPos, rmDebuff)
            local snap = getUnitModifiersSorted(self)
            for i = 1, #snap do
                local m = snap[i]
                if m and not m._null then
                    local isDebuff = (type(m.IsDebuff) == "function") and (m:IsDebuff() == true)
                    local isPurgable = (type(m.IsPurgable) ~= "function") or (m:IsPurgable() ~= false)
                    if isPurgable and ((rmDebuff and isDebuff) or (rmPos and not isDebuff)) then
                        m:Destroy()
                    end
                end
            end
        end
        function u:GetModifierStackCount(name)
            local m = self:FindModifierByName(name)
            return m and m:GetStackCount() or 0
        end
        function u:SetDeathXP() end
        function u:SetControllableByPlayer() end
        function u:SetParent(parent) self._parent = parent end
        function u:GetMoveParent() return self._parent end
        function u:SetLocalOrigin(pos) self._localOrigin = pos and newVector(pos.x, pos.y, pos.z) or nil end
        function u:SetIdleAcquire() end
        function u:SetAcquisitionRange() end
        function u:StartGesture() end
        function u:StartGestureWithPlaybackRate() end
        function u:FadeGesture() end
        function u:GetCurrentActiveAbility() return self._activeAbility end
        function u:Stop()
            self._order = "hold"
            self._moveGoal = nil
            self._isMoving = false
            self._atkState = "idle"
            self._atkSwingTarget = nil
            if self._channel then
                endChannelInternal(self, true)
            end
        end
        function u:Interrupt() self:Stop() end
        function u:MoveToPosition(p)
            if not self._alive or self._null or not p then return end
            self._order = "move"
            self._moveGoal = newVector(p.x, p.y, p.z or groundZ(p.x, p.y))
            self._attackTarget = nil
            self._atkState = "idle"
        end
        function u:MoveToPositionAggressive(p)
            if not self._alive or self._null or not p then return end
            self._order = "attack_move"
            self._moveGoal = newVector(p.x, p.y, p.z or groundZ(p.x, p.y))
        end
        function u:MoveToTargetToAttack(t)
            if not self._alive or self._null or not t or t._null then return end
            self._order = "attack_target"
            self._attackTarget = t
            self._moveGoal = nil
        end
        function u:PerformAttack(target, a, b, c, d, e, f, g)
            return performAttackImpl(self, target, a, b, c, d, e, f, g)
        end
        function u:CastAbilityOnTarget(target, ab, pid)
            return executeAbilityCast(self, ab, target, target and target:GetAbsOrigin() or nil, pid)
        end
        function u:CastAbilityOnPosition(pos, ab, pid)
            return executeAbilityCast(self, ab, nil, pos, pid)
        end
        function u:CastAbilityNoTarget(ab, pid)
            return executeAbilityCast(self, ab, nil, self:GetAbsOrigin(), pid)
        end
        function u:CastAbilityImmediately(ab, pid)
            return executeAbilityCast(self, ab, nil, self:GetAbsOrigin(), pid)
        end
        function u:EmitSound(s) soundLog[#soundLog + 1] = { t = now, op = "start", sound = s, unit = self._name } end
        function u:StopSound(s) soundLog[#soundLog + 1] = { t = now, op = "stop", sound = s, unit = self._name } end

        function u:AddNewModifier(caster, ab, name, kv)
            if self._null then return nil end
            kv = kv or {}
            local dur = tonumber(kv.duration)
            if modGainedFilterFn then
                local ft = {
                    entindex_parent_const = self:entindex(),
                    entindex_caster_const = (caster and not caster._null) and caster:entindex() or -1,
                    entindex_ability_const = (ab and not ab._null and ab.entindex) and ab:entindex() or -1,
                    name_const = name,
                    duration = dur or -1,
                }
                local okF, keep = pcall(modGainedFilterFn, modGainedFilterCtx, ft)
                if okF and keep == false then return nil end
                if okF and type(ft.duration) == "number" and ft.duration >= 0 then
                    dur = ft.duration
                end
            end

            local cls = resolveModifierClass(name)
            local isMultiple = (type(cls.GetAttributes) == "function" and cls:GetAttributes() == MODIFIER_ATTRIBUTE_MULTIPLE)
                or (type(cls.IsMultiple) == "function" and cls:IsMultiple() == true)
            local existing = self._modifiers[name]
            if existing and not existing._null and not isMultiple then
                if dur and dur >= 0 then
                    existing._endTime = now + dur
                else
                    existing._endTime = nil
                end
                existing._caster = caster
                existing._ability = ab
                if type(existing.OnRefresh) == "function" then
                    local okR, errR = pcall(existing.OnRefresh, existing, kv)
                    if not okR then print("[WC][S2Adapter] OnRefresh error (" .. name .. "): " .. tostring(errR)) end
                end
                return existing
            end

            local link = linkedModifiers[name]
            local mod = setmetatable({
                _name = name,
                _parent = self,
                _caster = caster,
                _ability = ab,
                _motion = link and link.motion or LUA_MODIFIER_MOTION_NONE,
                _createdAt = now,
                _endTime = (dur and dur >= 0) and (now + dur) or nil,
                _stacks = 0,
                _interval = -1,
                _nextThink = nil,
                _particles = {},
                _null = false,
            }, { __index = cls })

            function mod:IsNull() return self._null end
            function mod:GetName() return self._name end
            function mod:GetParent() return self._parent end
            function mod:GetCaster() return self._caster end
            function mod:GetAbility() return self._ability end
            if type(cls.IsDebuff) ~= "function" then
                function mod:IsDebuff() return false end
            end
            if type(cls.IsHidden) ~= "function" then
                function mod:IsHidden() return false end
            end
            if type(cls.IsPurgable) ~= "function" then
                function mod:IsPurgable() return true end
            end
            if type(cls.RemoveOnDeath) ~= "function" then
                function mod:RemoveOnDeath() return true end
            end
            function mod:GetElapsedTime() return math.max(0, now - self._createdAt) end
            function mod:GetRemainingTime() return self._endTime and math.max(0, self._endTime - now) or -1 end
            function mod:GetDuration() return self._endTime and math.max(0, self._endTime - self._createdAt) or -1 end
            function mod:SetDuration(d)
                if d and d >= 0 then self._endTime = now + d else self._endTime = nil end
            end
            function mod:ForceRefresh()
                if type(self.OnRefresh) == "function" then pcall(self.OnRefresh, self, kv) end
            end
            function mod:SetStackCount(c) self._stacks = math.floor(tonumber(c) or 0) end
            function mod:IncrementStackCount() self._stacks = self._stacks + 1 end
            function mod:DecrementStackCount() self._stacks = math.max(0, self._stacks - 1) end
            function mod:GetStackCount() return self._stacks end
            function mod:SetHasCustomTransmitterData() end
            function mod:SendBuffRefreshToClients() end
            function mod:AddParticle(fxId)
                if fxId then self._particles[#self._particles + 1] = fxId end
            end
            function mod:StartIntervalThink(dt)
                local iv = tonumber(dt) or -1
                self._interval = iv
                if iv > 0 then
                    self._nextThink = now + iv
                else
                    self._nextThink = nil
                end
            end
            function mod:ApplyHorizontalMotionController()
                if self._null or not self._parent or self._parent._null then return false end
                local found = false
                for i = 1, #self._parent._hMotionMods do
                    if self._parent._hMotionMods[i] == self then found = true break end
                end
                if not found then self._parent._hMotionMods[#self._parent._hMotionMods + 1] = self end
                return true
            end
            function mod:ApplyVerticalMotionController()
                if self._null or not self._parent or self._parent._null then return false end
                local found = false
                for i = 1, #self._parent._vMotionMods do
                    if self._parent._vMotionMods[i] == self then found = true break end
                end
                if not found then self._parent._vMotionMods[#self._parent._vMotionMods + 1] = self end
                return true
            end
            function mod:Destroy()
                if self._null then return end
                self._null = true
                local p = self._parent
                if p then
                    p:RemoveHorizontalMotionController(self)
                    p:RemoveVerticalMotionController(self)
                    if p._modifiers[self._name] == self then
                        p._modifiers[self._name] = nil
                    end
                    for i = #p._modOrder, 1, -1 do
                        if p._modOrder[i] == self then table.remove(p._modOrder, i) end
                    end
                end
                if type(self.OnDestroy) == "function" then
                    local okD, errD = pcall(self.OnDestroy, self)
                    if not okD then print("[WC][S2Adapter] OnDestroy error (" .. tostring(self._name) .. "): " .. tostring(errD)) end
                end
                for i = 1, #self._particles do
                    destroyParticleInternal(self._particles[i])
                end
                self._particles = {}
            end

            self._modifiers[name] = mod
            self._modOrder[#self._modOrder + 1] = mod

            if type(mod.OnCreated) == "function" then
                local okC, errC = pcall(mod.OnCreated, mod, kv)
                if not okC then
                    print("[WC][S2Adapter] OnCreated error (" .. name .. "): " .. tostring(errC))
                end
            end
            return mod
        end

        function u:HasModifier(name)
            local m = self._modifiers[name]
            return m ~= nil and not m._null
        end
        function u:FindModifierByName(name)
            local m = self._modifiers[name]
            if m and not m._null then return m end
            return nil
        end
        function u:FindAllModifiers() return getUnitModifiersSorted(self) end
        function u:RemoveModifierByName(name)
            local m = self._modifiers[name]
            if m and not m._null then m:Destroy() end
        end

        function u:GetAbilityCount() return #self._abilities end
        function u:GetAbilityByIndex(i) return self._abilities[i + 1] end
        function u:FindAbilityByName(n)
            for i = 1, #self._abilities do
                if self._abilities[i]._name == n then return self._abilities[i] end
            end
            return nil
        end
        function u:HasAbility(n) return self:FindAbilityByName(n) ~= nil end
        function u:RemoveAbility(n)
            for i = #self._abilities, 1, -1 do
                if self._abilities[i]._name == n then
                    self._abilities[i]._null = true
                    table.remove(self._abilities, i)
                    return true
                end
            end
            return false
        end
        function u:AddAbility(n, optsAb)
            local existing = self:FindAbilityByName(n)
            if existing then return existing end
            local a = makeAbility(self, n, optsAb)
            self._abilities[#self._abilities + 1] = a
            return a
        end
        function u:SwapAbilities(aName, bName, showA, showB)
            local a = self:FindAbilityByName(aName)
            local b = self:FindAbilityByName(bName)
            if a then a:SetHidden(not showA) end
            if b then b:SetHidden(not showB) end
        end
        function u:GetItemInSlot(i)
            local slot = math.floor(tonumber(i) or 0)
            local it = self._items[slot]
            if it and not it._null then return it end
            return nil
        end
        function u:FindItemInInventory(itemName)
            for s = 0, 16 do
                local it = self._items[s]
                if it and not it._null and it._name == itemName then return it end
            end
            return nil
        end
        function u:SwapItems(slotA, slotB)
            local a = math.floor(tonumber(slotA) or 0)
            local b = math.floor(tonumber(slotB) or 0)
            self._items[a], self._items[b] = self._items[b], self._items[a]
            recomputeItemBonuses(self)
        end
        function u:RemoveItem(itemHandle)
            if not itemHandle then return false end
            for s = 0, 16 do
                if self._items[s] == itemHandle then
                    self._items[s] = nil
                    itemHandle._null = true
                    recomputeItemBonuses(self)
                    return true
                end
            end
            return false
        end
        function u:AddItemByName(itemName)
            if type(itemName) ~= "string" or itemName == "" then return nil end
            if itemName == "item_aghanims_shard" then
                self._shard = true
                self:AddNewModifier(self, nil, "modifier_item_aghanims_shard", {})
                return makeItem(self, itemName)
            end
            if itemName == "item_ultimate_scepter_2" then
                self._scepterConsumed = true
                self._scepter = true
                self:AddNewModifier(self, nil, "modifier_item_ultimate_scepter_consumed", {})
                return makeItem(self, itemName)
            end
            local freeSlot = nil
            for s = 0, 14 do
                local cur = self._items[s]
                if not cur or cur._null then freeSlot = s; break end
            end
            if freeSlot == nil then return nil end
            local it = makeItem(self, itemName)
            self._items[freeSlot] = it
            -- Auto-combine standard Winter Coop recipes across slots 0..14
            local combined = true
            while combined do
                combined = false
                for _, rec in ipairs(ITEM_RECIPES) do
                    local matchedSlots = {}
                    local used = {}
                    local allFound = true
                    for _, partName in ipairs(rec.parts) do
                        local foundSlot = nil
                        for s = 0, 14 do
                            local cur = self._items[s]
                            if not used[s] and cur and not cur._null and cur._name == partName then
                                foundSlot = s
                                used[s] = true
                                break
                            end
                        end
                        if foundSlot == nil then
                            allFound = false
                            break
                        end
                        matchedSlots[#matchedSlots + 1] = foundSlot
                    end
                    if allFound and #matchedSlots == #rec.parts then
                        local keepSlot = matchedSlots[1]
                        for k = 1, #matchedSlots do
                            local sl = matchedSlots[k]
                            if sl < keepSlot then keepSlot = sl end
                            if self._items[sl] then self._items[sl]._null = true end
                            self._items[sl] = nil
                        end
                        -- Place combined item in lowest free active slot if keepSlot was in backpack/stash
                        for s = 0, 5 do
                            if not self._items[s] or self._items[s]._null then
                                if s < keepSlot then keepSlot = s end
                                break
                            end
                        end
                        local newItem = makeItem(self, rec.result)
                        self._items[keepSlot] = newItem
                        it = newItem
                        combined = true
                        fireGameEvent("dota_item_combined", { PlayerID = self._playerId, itemname = rec.result })
                        break
                    end
                end
            end
            recomputeItemBonuses(self)
            return it
        end

        local function killDirect(self, killer)
            if not self._alive or self._null then return end
            self._alive = false
            self._hp = 0
            self._order = nil
            self._atkState = "idle"
            self._isMoving = false
            endChannelInternal(self, true)
            stats.kills = stats.kills + 1
            if self._isHero then
                stats.heroDeaths = stats.heroDeaths + 1
            else
                stats.enemyKills = stats.enemyKills + 1
            end
            local atk = (killer and not killer._null) and killer or self
            local killEv = {
                entindex_killed = self:entindex(),
                entindex_attacker = atk:entindex(),
                entindex_inflictor = -1,
            }
            dispatchEventAllUnits(MODIFIER_EVENT_ON_DEATH, "OnDeath", { unit = self, attacker = atk })
            fireGameEvent("entity_killed", killEv)
            local snap = getUnitModifiersSorted(self)
            for i = 1, #snap do
                local m = snap[i]
                if not m._null then
                    local keepOnDeath = (type(m.RemoveOnDeath) == "function" and m:RemoveOnDeath() == false)
                    if not keepOnDeath then m:Destroy() end
                end
            end
        end
        function u:ForceKill() killDirect(self, self) end
        function u:Kill(ab, killer) killDirect(self, killer or self) end
        function u:RespawnHero()
            self._alive = true
            self._hp = self:GetMaxHealth()
            self._mana = self:GetMaxMana()
            self._order = nil
            self._isMoving = false
        end
        function u:RemoveSelf()
            if self._null then return end
            self._null = true
            self._alive = false
            self._thinks = {}
            -- Remove dynamic obstacle if this entity was a point_simple_obstruction
            if self._obstacleId and mapNav then
                mapNav:removeObstacle(self._obstacleId)
                self._obstacleId = nil
            end
            -- Destroy active modifiers cleanly
            local snap = getUnitModifiersSorted(self)
            for i = 1, #snap do
                if not snap[i]._null then snap[i]:Destroy() end
            end
        end
        function u:SetContextThink(key, fn, delay)
            if fn == nil then
                self._thinks[key] = nil
            else
                nextThinkSeq = nextThinkSeq + 1
                self._thinks[key] = { key = key, seq = nextThinkSeq, fn = fn, nextAt = now + math.max(0, tonumber(delay) or 0) }
            end
        end

        -- Auto-populate KV abilities (Ability1..Ability16) for real custom units
        for slot = 1, 16 do
            local abName = uKV["Ability" .. slot]
            if type(abName) == "string" and abName ~= "" then
                u:AddAbility(abName, { level = 1 })
            end
        end

        if name == "npc_dota_thinker" then
            u._isNonNpc = true
        end
        entitiesByIdx[idx] = u
        if not u._isNonNpc then
            unitList[#unitList + 1] = u
        end
        if isHero and playerId ~= nil and playerId >= 0 then
            playerHeroes[playerId] = u
        end
        return u
    end

    makeItem = function(owner, itemName)
        nextEntIdx = nextEntIdx + 1
        local idx = nextEntIdx
        local info = ITEM_DATA[itemName] or {}
        local proxy = ITEM_PROXIES[itemName]
        local behaviorInt = info.active and parseBehaviorString(info.behavior or "DOTA_ABILITY_BEHAVIOR_NO_TARGET") or (DOTA_ABILITY_BEHAVIOR_PASSIVE or 2)
        local it = {
            _idx = idx,
            _name = itemName,
            _owner = owner,
            _cost = tonumber(info.cost) or 500,
            _cdEnd = 0,
            _level = 1,
            _activated = true,
            _hidden = false,
            _behaviorInt = behaviorInt,
            _manaCost = tonumber(info.manaCost) or 0,
            _cooldown = tonumber(info.cooldown) or 0,
            _castRange = tonumber(info.castRange) or 0,
            _charges = tonumber(info.charges) or 0,
            _maxCharges = tonumber(info.maxCharges) or 0,
            _chargeBased = info.chargeBased == true,
            _consumable = info.consumable == true,
            _cursorPos = newVector(0, 0, 0),
            _cursorTarget = nil,
            _lastManaPaid = 0,
            _null = false,
        }
        function it:entindex() return self._idx end
        function it:GetEntityIndex() return self._idx end
        function it:GetAbilityName() return self._name end
        function it:GetName() return self._name end
        function it:GetCaster() return self._owner end
        function it:GetOwner() return self._owner end
        function it:GetLevel() return self._level end
        function it:SetLevel(l) self._level = math.max(0, math.floor(tonumber(l) or 0)) end
        function it:GetCost() return self._cost end
        function it:IsItem() return true end
        function it:IsHidden() return self._hidden end
        function it:IsActivated() return self._activated end
        function it:SetActivated(b) self._activated = (b == true) end
        function it:IsPassive() return isBehaviorFlag(self._behaviorInt, DOTA_ABILITY_BEHAVIOR_PASSIVE) end
        function it:IsToggle() return isBehaviorFlag(self._behaviorInt, DOTA_ABILITY_BEHAVIOR_TOGGLE) end
        function it:IsStackable() return self._consumable or self._chargeBased end
        function it:GetCurrentCharges() return self._charges or 0 end
        function it:SetCurrentCharges(n) self._charges = math.max(0, math.floor(tonumber(n) or 0)) end
        function it:SpendCharge()
            self._charges = math.max(0, (self._charges or 0) - 1)
            if self._consumable and self._charges <= 0 and self._owner and not self._owner._null then
                self._owner:RemoveItem(self)
            end
        end
        function it:IsNull() return self._null end
        function it:EndCooldown() self._cdEnd = 0 end
        function it:StartCooldown(d) self._cdEnd = now + math.max(0, tonumber(d) or self._cooldown or 0) end
        function it:GetCooldown() return self._cooldown or 0 end
        function it:GetManaCost() return self._manaCost or 0 end
        function it:GetCooldownTimeRemaining() return math.max(0, self._cdEnd - now) end
        function it:IsCooldownReady() return now >= self._cdEnd - 1e-6 end
        function it:IsFullyCastable()
            if self._null or not self._activated or self:IsPassive() then return false end
            if not self:IsCooldownReady() then return false end
            if (self._consumable or self._chargeBased) and (self._charges or 0) <= 0 then return false end
            if self._owner and (self._owner._mana or 0) < (self._manaCost or 0) then return false end
            return true
        end
        function it:GetBehavior() return self._behaviorInt end
        function it:GetBehaviorInt() return self._behaviorInt end
        function it:GetCastRange() return self._castRange or 0 end
        function it:GetCursorPosition() return self._cursorPos end
        function it:SetCursorPosition(p) if p then self._cursorPos = newVector(p.x, p.y, p.z) end end
        function it:GetCursorTarget() return self._cursorTarget end
        function it:SetCursorTarget(t) self._cursorTarget = t end
        function it:RefundManaCost()
            if self._owner and not self._owner._null then
                self._owner:GiveMana(self._lastManaPaid or self._manaCost or 0)
            end
        end
        function it:GetAbilityTargetTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY or 2 end
        function it:GetSpecialValueFor() return 0 end
        function it:CastFilterResult()
            if proxy and type(proxy.CastFilterResult) == "function" then return proxy.CastFilterResult(self) end
            return UF_SUCCESS or 0
        end
        function it:CastFilterResultTarget(t)
            if proxy and type(proxy.CastFilterResultTarget) == "function" then return proxy.CastFilterResultTarget(self, t) end
            return UF_SUCCESS or 0
        end
        function it:CastFilterResultLocation(p)
            if proxy and type(proxy.CastFilterResultLocation) == "function" then return proxy.CastFilterResultLocation(self, p) end
            return UF_SUCCESS or 0
        end
        if proxy and type(proxy.OnSpellStart) == "function" then
            it.OnSpellStart = proxy.OnSpellStart
        end
        function it:RemoveSelf() self._null = true end
        entitiesByIdx[idx] = it
        return it
    end

    recomputeItemBonuses = function(u)
        if not u or u._null then return end
        local oldMaxHp = u:GetMaxHealth()
        local oldMaxMp = u:GetMaxMana()
        local b = { dmg = 0, armor = 0, mr = 0, as = 0, ms = 0, hp = 0, mana = 0, hpRegen = 0, manaRegen = 0, str = 0, agi = 0, int = 0, lifesteal = 0 }
        -- Active slots: 0..5 + up to 3 extra backpack slots if CommonGifts roomy_backpack is owned
        local extraSlots = 0
        local cg = package.loaded["winter.common_gifts"]
        if cg and type(cg.getExtraBackpackSlots) == "function" and u._playerId ~= nil and u._playerId >= 0 then
            local okE, ex = pcall(cg.getExtraBackpackSlots, u._playerId)
            if okE and type(ex) == "number" then extraSlots = math.max(0, math.min(3, math.floor(ex))) end
        end
        local maxActive = 5 + extraSlots
        local hasBootsMs = 0
        local hasScepterItem = false
        for s = 0, maxActive do
            local it = u._items[s]
            if it and not it._null then
                local d = ITEM_DATA[it._name]
                if it._name == "item_ultimate_scepter" then hasScepterItem = true end
                if d then
                    b.dmg = b.dmg + (d.dmg or 0)
                    b.armor = b.armor + (d.armor or 0)
                    b.mr = b.mr + (d.mr or 0)
                    b.as = b.as + (d.as or 0)
                    if (d.ms or 0) > hasBootsMs then hasBootsMs = d.ms end
                    b.hp = b.hp + (d.hp or 0)
                    b.mana = b.mana + (d.mana or 0)
                    b.hpRegen = b.hpRegen + (d.hpRegen or 0)
                    b.manaRegen = b.manaRegen + (d.manaRegen or 0)
                    b.str = b.str + (d.str or 0)
                    b.agi = b.agi + (d.agi or 0)
                    b.int = b.int + (d.int or 0)
                    if (d.lifesteal or 0) > b.lifesteal then b.lifesteal = d.lifesteal end
                end
            end
        end
        b.ms = hasBootsMs
        u._itemBonuses = b
        u._scepter = (u._scepterConsumed == true) or hasScepterItem
        local newMaxHp = u:GetMaxHealth()
        local newMaxMp = u:GetMaxMana()
        if u._alive and newMaxHp > oldMaxHp then
            u._hp = math.min(newMaxHp, u._hp + (newMaxHp - oldMaxHp))
        else
            u._hp = math.min(newMaxHp, u._hp)
        end
        if u._alive and newMaxMp > oldMaxMp then
            u._mana = math.min(newMaxMp, u._mana + (newMaxMp - oldMaxMp))
        else
            u._mana = math.min(newMaxMp, u._mana)
        end
    end

    initFloorBrushes = function()
        namedEntities = {}
        brushList = {}
        -- 64 Hammer func_brush tiles (et_tile_0_0..7_7) for inner_3840 Elder Titan floor (titan_floor.lua)
        -- Use dedicated high entindex range (50000+) so combat unit entindices stay deterministic & unchanged.
        for gx = 0, 7 do
            for gy = 0, 7 do
                local idx = 50000 + gx * 8 + gy
                local name = string.format("et_tile_%d_%d", gx, gy)
                local pos = newVector((gx - 3.5) * 480, (gy - 3.5) * 480, -168)
                local b = {
                    _idx = idx,
                    _name = name,
                    _classname = "func_brush",
                    _pos = pos,
                    _angles = newVector(0, 0, 0),
                    _enabled = true,
                    _null = false,
                }
                function b:entindex() return self._idx end
                function b:GetEntityIndex() return self._idx end
                function b:GetName() return self._name end
                function b:GetClassname() return self._classname end
                function b:IsNull() return self._null end
                function b:GetAbsOrigin() return newVector(self._pos.x, self._pos.y, self._pos.z) end
                function b:SetAbsOrigin(p) if p then self._pos = newVector(p.x, p.y, p.z) end end
                function b:SetAbsAngles(p, y, r) self._angles = newVector(p or 0, y or 0, r or 0) end
                function b:GetAbsAngles() return self._angles.x, self._angles.y, self._angles.z end
                function b:SetRenderColor() end
                function b:SetEnabled(en) self._enabled = (en == true) end
                function b:IsEnabled() return self._enabled end
                entitiesByIdx[idx] = b
                namedEntities[name] = b
                brushList[#brushList + 1] = b
            end
        end
    end

    -- ========================================================================
    -- Sub-tick Simulation Step
    -- ========================================================================

    local function runSortedThinks(thinkMap, label)
        local list = {}
        for _, th in pairs(thinkMap) do
            if th and now >= th.nextAt - 1e-6 then
                list[#list + 1] = th
            end
        end
        table.sort(list, function(a, b) return a.seq < b.seq end)
        for i = 1, #list do
            local th = list[i]
            if thinkMap[th.key] == th and now >= th.nextAt - 1e-6 then
                local ok, nxt = pcall(th.fn)
                if not ok then
                    thinkMap[th.key] = nil
                    stats.runtimeErrors = (stats.runtimeErrors or 0) + 1
                    print("[WC][S2Adapter] " .. label .. " think error (" .. tostring(th.key) .. "): " .. tostring(nxt))
                elseif type(nxt) == "number" then
                    if thinkMap[th.key] == th then
                        th.nextAt = now + math.max(0, nxt)
                    end
                else
                    if thinkMap[th.key] == th then
                        thinkMap[th.key] = nil
                    end
                end
            end
        end
    end

    local function stepTurn(u, dt)
        if not u._desiredFwd then return end
        local curAng = math.atan2(u._fwd.y, u._fwd.x)
        local dstAng = math.atan2(u._desiredFwd.y, u._desiredFwd.x)
        local diff = angleDiff(dstAng, curAng)
        -- Dota turn rate is radians per 0.03s tick
        local maxTurn = (u._turnRate / 0.03) * physics.turnRateScale * dt
        if math.abs(diff) <= maxTurn then
            u._fwd = newVector(u._desiredFwd.x, u._desiredFwd.y, 0):Normalized()
            u._desiredFwd = nil
        else
            local newAng = curAng + (diff > 0 and maxTurn or -maxTurn)
            u._fwd = newVector(math.cos(newAng), math.sin(newAng), 0)
        end
        u._angles.y = math.deg(math.atan2(u._fwd.y, u._fwd.x))
    end

    local function findNearestEnemyForUnit(u, maxRange)
        local best, bestD = nil, maxRange
        for i = 1, #unitList do
            local e = unitList[i]
            if e and not e._null and e._alive and e._team ~= u._team and not e:IsInvulnerable() and not e:IsOutOfGame() then
                local d = (e._pos - u._pos):Length2D()
                if d < bestD then
                    best = e
                    bestD = d
                end
            end
        end
        return best, bestD
    end

    local function stepUnitMovementAndAttack(u, dt)
        if not u._alive or u._null then return end

        -- Regen (includes item & modifier HP/mana regen up to true GetMaxHealth/GetMaxMana)
        local ib = u._itemBonuses
        local iHpReg = (ib and ((ib.hpRegen or 0) + (ib.str or 0) * 0.1)) or 0
        local iMpReg = (ib and ((ib.manaRegen or 0) + (ib.int or 0) * 0.05)) or 0
        local hpReg = u._hpRegen + iHpReg + sumModifierProp(u, MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT, "GetModifierConstantHealthRegen")
        local mpReg = u._manaRegen + iMpReg + sumModifierProp(u, MODIFIER_PROPERTY_MANA_REGEN_CONSTANT, "GetModifierConstantManaRegen")
        if hpReg > 0 then u._hp = math.min(u:GetMaxHealth(), u._hp + hpReg * dt) end
        if mpReg > 0 then u._mana = math.min(u:GetMaxMana(), u._mana + mpReg * dt) end

        stepTurn(u, dt)

        -- Blocked by hard CC (Horizontal Motion Controllers override movement only, NOT auto-attacks like Greevil self-rescue!)
        if u:IsStunned() or u:IsHexed() or u:IsOutOfGame() or u:IsChanneling() then
            u._isMoving = false
            u._atkState = "idle"
            return
        end

        -- Finish active auto-attack windup
        if u._atkState == "windup" then
            local tgt = u._atkSwingTarget
            if not tgt or tgt._null or not tgt._alive or u:IsDisarmed() then
                u._atkState = "idle"
                u._atkSwingTarget = nil
            elseif now >= u._atkLandAt - 1e-6 then
                u._atkState = "idle"
                u._atkSwingTarget = nil
                performAttackImpl(u, tgt, true, true, true, false, u._isRanged, false, false)
            else
                u._isMoving = false
                return
            end
        end

        -- Determine active attack target or move goal
        local target = u._attackTarget
        local moveGoal = u._moveGoal

        if u._order == "attack_move" then
            if not target or target._null or not target._alive then
                target = findNearestEnemyForUnit(u, math.max(u._atkRange + 250, 600))
                u._attackTarget = target
            end
        end

        if (u._order == "attack_target" or u._order == "attack_move") and target and not target._null and target._alive then
            local rel = target._pos - u._pos
            local dist = rel:Length2D()
            local reach = u:Script_GetAttackRange() + (target._hull or 24) + (u._hull or 24)
            if dist <= reach then
                u._isMoving = false
                u:FaceTowards(target._pos)
                if not u:IsDisarmed() and now >= u._atkReadyAt - 1e-6 then
                    local windup = math.max(0.05, u._atkPoint * physics.windupScale)
                    u._atkState = "windup"
                    u._atkSwingTarget = target
                    u._atkLandAt = now + windup
                    u._atkReadyAt = now + u:GetSecondsPerAttack(false)
                    nextAttackRecord = nextAttackRecord + 1
                    dispatchModifierEvent(u, MODIFIER_EVENT_ON_ATTACK_START, "OnAttackStart", {
                        attacker = u, target = target, record = nextAttackRecord,
                    })
                end
                return
            elseif not u:IsRooted() then
                moveGoal = target._pos
            else
                u._isMoving = false
                return
            end
        end

        -- Execute movement toward goal (disabled while rooted or horizontally motion-controlled)
        if moveGoal and not u:IsRooted() and not u:IsCurrentlyHorizontalMotionControlled() then
            local dx = moveGoal.x - u._pos.x
            local dy = moveGoal.y - u._pos.y
            local dist = math.sqrt(dx * dx + dy * dy)
            local speed = u:GetIdealSpeed()
            if dist > 8 and speed > 1 then
                local step = math.min(dist, speed * dt)
                local dirX, dirY = dx / dist, dy / dist
                u:FaceTowards(moveGoal)
                -- Slow down slightly when facing sharply away (realistic turn rate inertia)
                local dot = u._fwd.x * dirX + u._fwd.y * dirY
                if dot < 0.25 and physics.turnRateScale > 0 then
                    step = step * 0.45
                end
                local nx = u._pos.x + dirX * step
                local ny = u._pos.y + dirY * step
                if mapNav then
                    local rx, ry, _, rz = mapNav:resolveMovement(u._pos.x, u._pos.y, nx, ny, u._hull)
                    u._pos.x, u._pos.y, u._pos.z = rx, ry, rz
                else
                    u._pos.x, u._pos.y, u._pos.z = nx, ny, groundZ(nx, ny)
                end
                u._isMoving = true
                if u._order == "move" and (moveGoal - u._pos):Length2D() <= 16 then
                    u._moveGoal = nil
                    u._order = nil
                    u._isMoving = false
                end
            else
                u._isMoving = false
                if u._order == "move" then
                    u._moveGoal = nil
                    u._order = nil
                end
            end
        else
            u._isMoving = false
        end
    end

    local function stepHullSeparation()
        if not physics.hullSeparation then return end
        local mobile = {}
        for i = 1, #unitList do
            local u = unitList[i]
            if u and not u._null and u._alive
                and not unitHasState(u, MODIFIER_STATE_NO_UNIT_COLLISION)
                and not u:IsCurrentlyHorizontalMotionControlled()
                and not u:IsOutOfGame() then
                mobile[#mobile + 1] = u
            end
        end
        for i = 1, #mobile do
            local a = mobile[i]
            for j = i + 1, #mobile do
                local b = mobile[j]
                local dx = b._pos.x - a._pos.x
                local dy = b._pos.y - a._pos.y
                local minDist = (a._hull or 24) + (b._hull or 24)
                local dSq = dx * dx + dy * dy
                if dSq < (minDist * minDist) then
                    local d = math.sqrt(dSq)
                    local nx, ny
                    if d < 1e-3 then
                        local ang = (i * 1.618 + j * 2.399) % (math.pi * 2)
                        nx, ny = math.cos(ang), math.sin(ang)
                        d = 0
                    else
                        nx, ny = dx / d, dy / d
                    end
                    local push = (minDist - d) * 0.35
                    local ax, ay = a._pos.x - nx * push, a._pos.y - ny * push
                    local bx, by = b._pos.x + nx * push, b._pos.y + ny * push
                    if mapNav then
                        local rax, ray, _, raz = mapNav:resolveMovement(a._pos.x, a._pos.y, ax, ay, a._hull)
                        local rbx, rby, _, rbz = mapNav:resolveMovement(b._pos.x, b._pos.y, bx, by, b._hull)
                        a._pos.x, a._pos.y, a._pos.z = rax, ray, raz
                        b._pos.x, b._pos.y, b._pos.z = rbx, rby, rbz
                    else
                        a._pos.x, a._pos.y = ax, ay
                        b._pos.x, b._pos.y = bx, by
                    end
                end
            end
        end
    end

    local function stepModifiers(dt)
        local unitsSnap = {}
        for i = 1, #unitList do
            local u = unitList[i]
            if u and not u._null then unitsSnap[#unitsSnap + 1] = u end
        end
        for i = 1, #unitsSnap do
            local u = unitsSnap[i]
            if not u._null then
                local mods = getUnitModifiersSorted(u)
                for j = 1, #mods do
                    local m = mods[j]
                    if not m._null then
                        -- Motion controllers
                        local isH = false
                        local isV = false
                        for k = 1, #u._hMotionMods do if u._hMotionMods[k] == m then isH = true break end end
                        for k = 1, #u._vMotionMods do if u._vMotionMods[k] == m then isV = true break end end
                        if isH and type(m.UpdateHorizontalMotion) == "function" then
                            local okH, errH = pcall(m.UpdateHorizontalMotion, m, u, dt)
                            if not okH then print("[WC][S2Adapter] UpdateHorizontalMotion error: " .. tostring(errH)) end
                        end
                        if not m._null and isV and type(m.UpdateVerticalMotion) == "function" then
                            local okV, errV = pcall(m.UpdateVerticalMotion, m, u, dt)
                            if not okV then print("[WC][S2Adapter] UpdateVerticalMotion error: " .. tostring(errV)) end
                        end
                        -- Interval think
                        if not m._null and m._nextThink and now >= m._nextThink - 1e-6 then
                            if m._interval and m._interval > 0 then
                                m._nextThink = now + m._interval
                            else
                                m._nextThink = nil
                            end
                            if type(m.OnIntervalThink) == "function" then
                                local okI, errI = pcall(m.OnIntervalThink, m)
                                if not okI then print("[WC][S2Adapter] OnIntervalThink error (" .. tostring(m._name) .. "): " .. tostring(errI)) end
                            end
                        end
                        -- Expiration
                        if not m._null and m._endTime and now >= m._endTime - 1e-6 then
                            m:Destroy()
                        end
                    end
                end
            end
        end
    end

    local function stepProjectiles(dt)
        -- Tracking projectiles (sorted by id for determinism)
        local trackIds = {}
        for id in pairs(activeTrackProjs) do trackIds[#trackIds + 1] = id end
        table.sort(trackIds)
        for i = 1, #trackIds do
            local id = trackIds[i]
            local pr = activeTrackProjs[id]
            if pr then
                local tgt = pr.target
                if not tgt or tgt._null or not tgt._alive then
                    activeTrackProjs[id] = nil
                    if not pr.isAttack and pr.ability and not pr.ability._null then
                        if type(pr.ability.OnProjectileHitHandle) == "function" then
                            pcall(pr.ability.OnProjectileHitHandle, pr.ability, tgt, pr.pos, id)
                        elseif type(pr.ability.OnProjectileHit_ExtraData) == "function" then
                            pcall(pr.ability.OnProjectileHit_ExtraData, pr.ability, tgt, pr.pos, pr.extraData or {})
                        end
                    end
                else
                    local dst = tgt:GetAbsOrigin() + newVector(0, 0, 60)
                    local d = dst - pr.pos
                    local dist = d:Length()
                    local step = pr.speed * dt
                    if dist <= step + 32 then
                        pr.pos = dst
                        activeTrackProjs[id] = nil
                        if pr.isAttack then
                            local dealt = applyDamageImpl({
                                victim = tgt,
                                attacker = pr.source,
                                damage = pr.dmg,
                                damage_type = DAMAGE_TYPE_PHYSICAL,
                                damage_category = DOTA_DAMAGE_CATEGORY_ATTACK,
                                record = pr.record,
                            })
                            stats.attacksLanded = stats.attacksLanded + 1
                            if pr.processProcs ~= false then
                                local ev = { attacker = pr.source, target = tgt, record = pr.record, original_damage = pr.dmg, damage = dealt, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK }
                                if pr.source and not pr.source._null then dispatchModifierEvent(pr.source, MODIFIER_EVENT_ON_ATTACK_LANDED, "OnAttackLanded", ev) end
                                dispatchModifierEvent(tgt, MODIFIER_EVENT_ON_ATTACK_LANDED, "OnAttackLanded", ev)
                            end
                        elseif pr.ability and not pr.ability._null then
                            if type(pr.ability.OnProjectileHitHandle) == "function" then
                                local okH, errH = pcall(pr.ability.OnProjectileHitHandle, pr.ability, tgt, dst, id)
                                if not okH then print("[WC][S2Adapter] OnProjectileHitHandle error: " .. tostring(errH)) end
                            end
                            if type(pr.ability.OnProjectileHit_ExtraData) == "function" then
                                local okE, errE = pcall(pr.ability.OnProjectileHit_ExtraData, pr.ability, tgt, dst, pr.extraData or {})
                                if not okE then print("[WC][S2Adapter] OnProjectileHit_ExtraData error: " .. tostring(errE)) end
                            end
                        end
                    else
                        pr.pos = pr.pos + d:Normalized() * step
                        if not pr.isAttack and pr.ability and not pr.ability._null and type(pr.ability.OnProjectileThink_ExtraData) == "function" then
                            local okT, errT = pcall(pr.ability.OnProjectileThink_ExtraData, pr.ability, pr.pos, pr.extraData or {})
                            if not okT then print("[WC][S2Adapter] OnProjectileThink_ExtraData error: " .. tostring(errT)) end
                        end
                    end
                end
            end
        end

        -- Linear projectiles
        local linIds = {}
        for id in pairs(activeLinProjs) do linIds[#linIds + 1] = id end
        table.sort(linIds)
        for i = 1, #linIds do
            local id = linIds[i]
            local pr = activeLinProjs[id]
            if pr then
                local moveVec = pr.vel * dt
                local stepLen = moveVec:Length2D()
                pr.pos = pr.pos + moveVec
                pr.traveled = pr.traveled + stepLen
                local frac = (pr.distance > 0) and clamp(pr.traveled / pr.distance, 0, 1) or 0
                local rad = pr.startRadius + (pr.endRadius - pr.startRadius) * frac
                if pr.ability and not pr.ability._null and type(pr.ability.OnProjectileThink_ExtraData) == "function" then
                    pcall(pr.ability.OnProjectileThink_ExtraData, pr.ability, pr.pos, pr.extraData or {})
                end
                local hitRemoved = false
                if rad > 2 and pr.ability and not pr.ability._null then
                    for j = 1, #unitList do
                        local u = unitList[j]
                        if u and not u._null and u._alive and not pr.hitSet[u] and u._team ~= pr.team then
                            if (u._pos - pr.pos):Length2D() <= rad + (u._hull or 24) then
                                pr.hitSet[u] = true
                                if type(pr.ability.OnProjectileHitHandle) == "function" then
                                    local okH, ret = pcall(pr.ability.OnProjectileHitHandle, pr.ability, u, pr.pos, id)
                                    if okH and ret == true and pr.deleteOnHit then
                                        activeLinProjs[id] = nil
                                        hitRemoved = true
                                        break
                                    end
                                elseif type(pr.ability.OnProjectileHit_ExtraData) == "function" then
                                    local okH, ret = pcall(pr.ability.OnProjectileHit_ExtraData, pr.ability, u, pr.pos, pr.extraData or {})
                                    if okH and ret == true and pr.deleteOnHit then
                                        activeLinProjs[id] = nil
                                        hitRemoved = true
                                        break
                                    end
                                end
                            end
                        end
                    end
                end
                if not hitRemoved and pr.traveled >= pr.distance then
                    activeLinProjs[id] = nil
                    if pr.ability and not pr.ability._null and type(pr.ability.OnProjectileHit_ExtraData) == "function" then
                        pcall(pr.ability.OnProjectileHit_ExtraData, pr.ability, nil, pr.pos, pr.extraData or {})
                    end
                end
            end
        end
    end

    local function stepChannels(dt)
        local unitsSnap = {}
        for i = 1, #unitList do
            local u = unitList[i]
            if u and not u._null and u._channel then unitsSnap[#unitsSnap + 1] = u end
        end
        for i = 1, #unitsSnap do
            local u = unitsSnap[i]
            local ch = u._channel
            if ch then
                if not u._alive or u._null or u:IsStunned() or u:IsHexed() or u:IsSilenced() then
                    endChannelInternal(u, true)
                else
                    ch.elapsed = ch.elapsed + dt
                    local ab = ch.ab
                    if ab and not ab._null and type(ab.OnChannelThink) == "function" then
                        local ok, err = pcall(ab.OnChannelThink, ab, dt)
                        if not ok then
                            stats.runtimeErrors = (stats.runtimeErrors or 0) + 1
                            print("[WC][S2Adapter] OnChannelThink error (" .. tostring(ab._name) .. "): " .. tostring(err))
                            endChannelInternal(u, true)
                        end
                    end
                    if u._channel == ch and now >= ch.endTime - 1e-6 then
                        endChannelInternal(u, false)
                    end
                end
            end
        end
    end

    local function stepSingleSubTick(dt)
        now = now + dt
        runSortedThinks(contextThinks, "mode")
        local unitsSnap = {}
        for i = 1, #unitList do
            local u = unitList[i]
            if u and not u._null then unitsSnap[#unitsSnap + 1] = u end
        end
        for i = 1, #unitsSnap do
            local u = unitsSnap[i]
            if not u._null then
                runSortedThinks(u._thinks, u._name)
            end
        end
        stepModifiers(dt)
        stepChannels(dt)
        stepProjectiles(dt)
        for i = 1, #unitsSnap do
            local u = unitsSnap[i]
            if not u._null and u._alive then
                stepUnitMovementAndAttack(u, dt)
            end
        end
        stepHullSeparation()
        -- [SIM_SHIM_FOR_WINTER_BUG] Keep Puck's wc_jaunt & native puck_ethereal_jaunt activation synced with live orb flight.
        for i = 1, #unitsSnap do
            local u = unitsSnap[i]
            if u and not u._null and u._isHero and u._name == "npc_dota_hero_puck" then
                local jWc = u:FindAbilityByName("wc_jaunt")
                if jWc then
                    local mg = u:FindModifierByName("modifier_winter_gifts")
                    local liveWcOrb = (u._alive and mg and mg.orb and not mg.orb.cancelled and now < (mg.orb.finish or 0)) == true
                    jWc:SetActivated(liveWcOrb)
                end
                local jNat = u:FindAbilityByName("puck_ethereal_jaunt")
                if jNat then
                    local liveNatOrb = (u._alive and u._nativePuckOrb and not u._nativePuckOrb.cancelled and now < (u._nativePuckOrb.finish or 0)) == true
                    jNat:SetActivated(liveNatOrb)
                end
            end
        end
    end

    local function step(dt)
        local remaining = math.max(0, tonumber(dt) or subStep)
        if remaining == 0 then
            stepSingleSubTick(0)
            return now
        end
        while remaining > 1e-6 do
            local chunk = math.min(subStep, remaining)
            stepSingleSubTick(chunk)
            remaining = remaining - chunk
        end
        return now
    end

    -- ========================================================================
    -- Install Globals
    -- ========================================================================

    local function install()
        rawset(_G, "class", function(base) return base or {} end)
        rawset(_G, "bit", bit)
        rawset(_G, "Vector", newVector)
        rawset(_G, "QAngle", newQAngle)
        rawset(_G, "VectorToAngles", function(v)
            if not v then return newQAngle(0, 0, 0) end
            return newQAngle(0, math.deg(math.atan2(v.y or 0, v.x or 0)), 0)
        end)
        rawset(_G, "RotatePosition", function(origin, qangle, point)
            local ox, oy, oz = origin.x or 0, origin.y or 0, origin.z or 0
            local yaw = math.rad((qangle and (qangle.y or qangle[2])) or 0)
            local dx, dy = (point.x or 0) - ox, (point.y or 0) - oy
            local c, s = math.cos(yaw), math.sin(yaw)
            return newVector(ox + dx * c - dy * s, oy + dx * s + dy * c, point.z or oz)
        end)

        -- Core constants
        DOTA_TEAM_GOODGUYS = 2
        DOTA_TEAM_BADGUYS = 3
        DOTA_TEAM_NEUTRALS = 4
        DOTA_TEAM_CUSTOM_1 = 6
        DOTA_TEAM_CUSTOM_2 = 7
        DOTA_GAMERULES_STATE_PRE_GAME = 6
        DOTA_GAMERULES_STATE_GAME_IN_PROGRESS = 7
        DOTA_GAMERULES_STATE_POST_GAME = 8
        DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
        DOTA_UNIT_TARGET_TEAM_ENEMY = 2
        DOTA_UNIT_TARGET_TEAM_BOTH = 3
        DOTA_UNIT_TARGET_HERO = 1
        DOTA_UNIT_TARGET_CREEP = 2
        DOTA_UNIT_TARGET_BUILDING = 4
        DOTA_UNIT_TARGET_BASIC = 18
        DOTA_UNIT_TARGET_ALL = 55
        DOTA_UNIT_TARGET_FLAG_NONE = 0
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
        DOTA_UNIT_CAP_NO_ATTACK = 0
        DOTA_UNIT_CAP_MELEE_ATTACK = 1
        DOTA_UNIT_CAP_RANGED_ATTACK = 2
        DOTA_UNIT_CAP_MOVE_NONE = 0
        DOTA_UNIT_CAP_MOVE_GROUND = 1
        DOTA_UNIT_CAP_MOVE_FLY = 2
        DOTA_UNIT_TARGET_FLAG_NOT_MAGIC_IMMUNE_ALLIES = 32
        DOTA_UNIT_TARGET_FLAG_INVULNERABLE = 64
        DOTA_UNIT_ORDER_MOVE_TO_POSITION = 1
        DOTA_UNIT_ORDER_MOVE_TO_TARGET = 2
        DOTA_UNIT_ORDER_ATTACK_MOVE = 3
        DOTA_UNIT_ORDER_ATTACK_TARGET = 4
        DOTA_UNIT_ORDER_CAST_POSITION = 5
        DOTA_UNIT_ORDER_CAST_TARGET = 6
        DOTA_UNIT_ORDER_CAST_NO_TARGET = 8
        DOTA_UNIT_ORDER_CAST_TOGGLE = 9
        DOTA_UNIT_ORDER_HOLD_POSITION = 10
        DOTA_UNIT_ORDER_STOP = 21
        DOTA_ABILITY_BEHAVIOR_HIDDEN = 1
        DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
        DOTA_ABILITY_BEHAVIOR_NO_TARGET = 4
        DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8
        DOTA_ABILITY_BEHAVIOR_POINT = 16
        DOTA_ABILITY_BEHAVIOR_AOE = 32
        DOTA_ABILITY_BEHAVIOR_CHANNELLED = 128
        DOTA_ABILITY_BEHAVIOR_TOGGLE = 512
        DOTA_ABILITY_BEHAVIOR_DIRECTIONAL = 1024
        DOTA_ABILITY_BEHAVIOR_IMMEDIATE = 2048
        DOTA_ABILITY_BEHAVIOR_AUTOCAST = 4096
        DOTA_ABILITY_BEHAVIOR_INNATE_UI = 8192
        DOTA_ABILITY_BEHAVIOR_AURA = 65536
        DOTA_ABILITY_BEHAVIOR_ATTACK = 131072
        DOTA_ABILITY_BEHAVIOR_DONT_RESUME_ATTACK = 262144
        DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE = 524288
        DOTA_ABILITY_BEHAVIOR_ROOT_DISABLES = 1048576
        DOTA_ABILITY_BEHAVIOR_UNRESTRICTED = 2097152
        DOTA_ABILITY_BEHAVIOR_IGNORE_BACKSWING = 4194304
        DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING = 8388608
        DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE = 16777216
        DAMAGE_TYPE_PHYSICAL = 1
        DAMAGE_TYPE_MAGICAL = 2
        DAMAGE_TYPE_PURE = 4
        DOTA_DAMAGE_FLAG_NONE = 0
        DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16
        DOTA_DAMAGE_FLAG_NON_LETHAL = 128
        DOTA_ModifyGold_Unspecified = 0
        DOTA_ModifyGold_PurchaseItem = 1
        DOTA_ModifyGold_CreepKill = 13
        DOTA_ModifyGold_AbilityGold = 18
        DOTA_ITEM_NEUTRAL_SLOT = 16
        DOTA_ITEM_STASH_MIN = 9
        DOTA_ITEM_STASH_MAX = 14
        PATTACH_ABSORIGIN = 0
        PATTACH_ABSORIGIN_FOLLOW = 1
        PATTACH_CUSTOMORIGIN = 2
        PATTACH_POINT = 4
        PATTACH_POINT_FOLLOW = 5
        PATTACH_WORLDORIGIN = 8
        FIND_ANY_ORDER = 0
        FIND_CLOSEST = 1
        FIND_UNITS_EVERYWHERE = -1
        ACT_INVALID = -1
        ACT_DOTA_ATTACK = 1503
        ACT_DOTA_CAST_ABILITY_1 = 1510
        ACT_DOTA_CAST_ABILITY_2 = 1511
        ACT_DOTA_CAST_ABILITY_3 = 1512
        ACT_DOTA_CAST_ABILITY_4 = 1513
        ACT_DOTA_CAST_ABILITY_5 = 1514
        ACT_DOTA_CAST_ABILITY_6 = 1515
        ACT_DOTA_TELEPORT = 1525
        ACT_DOTA_CHANNEL_ABILITY_1 = 1530
        LUA_MODIFIER_MOTION_NONE = 0
        LUA_MODIFIER_MOTION_HORIZONTAL = 1
        LUA_MODIFIER_MOTION_VERTICAL = 2
        LUA_MODIFIER_MOTION_BOTH = 3
        MODIFIER_ATTRIBUTE_NONE = 0
        MODIFIER_ATTRIBUTE_PERMANENT = 1
        MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE = 2
        MODIFIER_ATTRIBUTE_MULTIPLE = 4
        DOTA_MOTION_CONTROLLER_PRIORITY_LOW = 1
        DOTA_MOTION_CONTROLLER_PRIORITY_MEDIUM = 2
        DOTA_MOTION_CONTROLLER_PRIORITY_HIGH = 3
        DOTA_MOTION_CONTROLLER_PRIORITY_ULTRA = 4
        UF_SUCCESS = 0
        UF_FAIL_CUSTOM = 1
        UF_FAIL_FRIENDLY = 2

        local dotaEnums = {
            "MODIFIER_STATE_ROOTED","MODIFIER_STATE_DISARMED","MODIFIER_STATE_ATTACK_IMMUNE",
            "MODIFIER_STATE_SILENCED","MODIFIER_STATE_MUTED","MODIFIER_STATE_STUNNED",
            "MODIFIER_STATE_HEXED","MODIFIER_STATE_INVISIBLE","MODIFIER_STATE_INVULNERABLE",
            "MODIFIER_STATE_MAGIC_IMMUNE","MODIFIER_STATE_PROVIDES_VISION","MODIFIER_STATE_NIGHTMARED",
            "MODIFIER_STATE_BLOCK_DISABLED","MODIFIER_STATE_EVADE_DISABLED","MODIFIER_STATE_UNSELECTABLE",
            "MODIFIER_STATE_CANNOT_MISS","MODIFIER_STATE_SPECIALLY_DENIABLE","MODIFIER_STATE_FROZEN",
            "MODIFIER_STATE_COMMAND_RESTRICTED","MODIFIER_STATE_NOT_ON_MINIMAP","MODIFIER_STATE_LOW_ATTACK_PRIORITY",
            "MODIFIER_STATE_NO_HEALTH_BAR","MODIFIER_STATE_FLYING","MODIFIER_STATE_NO_UNIT_COLLISION",
            "MODIFIER_STATE_NO_TEAM_MOVE_TO","MODIFIER_STATE_NO_TEAM_SELECT","MODIFIER_STATE_PASSIVES_DISABLED",
            "MODIFIER_STATE_DOMINATED","MODIFIER_STATE_BLIND","MODIFIER_STATE_OUT_OF_GAME",
            "MODIFIER_STATE_FAKE_ALLY","MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY",
            "MODIFIER_STATE_TRUESIGHT_IMMUNE","MODIFIER_STATE_UNTARGETABLE","MODIFIER_STATE_DEBUFF_IMMUNE",
            "MODIFIER_STATE_TETHERED","MODIFIER_STATE_NO_HEALTH_BAR_FOR_ENEMIES","MODIFIER_STATE_FEARED",
            "MODIFIER_STATE_TAUNTED","MODIFIER_STATE_CANNOT_BE_MOTION_CONTROLLED","MODIFIER_STATE_ALLOW_PATHING_THROUGH_TREES",
            "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE","MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT",
            "MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE","MODIFIER_PROPERTY_MOVESPEED_LIMIT","MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE",
            "MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT","MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT",
            "MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE","MODIFIER_PROPERTY_DISABLE_TURNING",
            "MODIFIER_PROPERTY_EVASION_CONSTANT","MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT",
            "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_DIRECT_MODIFICATION","MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING",
            "MODIFIER_PROPERTY_MISS_PERCENTAGE","MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL",
            "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE","MODIFIER_PROPERTY_PROJECTILE_NAME",
            "MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK","MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT",
            "MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE","MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE",
            "MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE","MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE",
            "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS","MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS",
            "MODIFIER_PROPERTY_HEALTH_BONUS","MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT",
            "MODIFIER_PROPERTY_HEALTH_REGEN_PERCENTAGE","MODIFIER_PROPERTY_MANA_REGEN_CONSTANT",
            "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS","MODIFIER_PROPERTY_STATS_AGILITY_BONUS",
            "MODIFIER_PROPERTY_STATS_INTELLECT_BONUS","MODIFIER_PROPERTY_MODEL_CHANGE",
            "MODIFIER_PROPERTY_MODEL_SCALE","MODIFIER_PROPERTY_MIN_HEALTH","MODIFIER_PROPERTY_DISABLE_HEALING",
            "MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING","MODIFIER_PROPERTY_ATTACK_RANGE_BONUS",
            "MODIFIER_PROPERTY_CAST_RANGE_BONUS_STACKING","MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE",
            "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE","MODIFIER_PROPERTY_IGNORE_CAST_ANGLE",
            "MODIFIER_PROPERTY_OVERRIDE_ANIMATION","MODIFIER_PROPERTY_OVERRIDE_ANIMATION_RATE",
            "MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS","MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL",
            "MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL","MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE",
            "MODIFIER_PROPERTY_AVOID_DAMAGE","MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE",
            "MODIFIER_PROPERTY_MANA_BONUS","MODIFIER_PROPERTY_BONUS_DAY_VISION","MODIFIER_PROPERTY_BONUS_NIGHT_VISION",
            "MODIFIER_PROPERTY_EXTRA_HEALTH_BONUS","MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE",
            "MODIFIER_PROPERTY_PROCATTACK_BONUS_DAMAGE_PHYSICAL","MODIFIER_PROPERTY_PROCATTACK_BONUS_DAMAGE_MAGICAL",
            "MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE","MODIFIER_PROPERTY_BASE_ATTACK_TIME_CONSTANT",
            "MODIFIER_PROPERTY_TURN_RATE_PERCENTAGE","MODIFIER_PROPERTY_INVISIBILITY_LEVEL",
            "MODIFIER_PROPERTY_VISUAL_Z_DELTA","MODIFIER_PROPERTY_PERSISTENT_INVISIBILITY",
            "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE","MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BASE_REDUCTION",
            "MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET","MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE",
            "ABILITY_TYPE_ULTIMATE",
            "MODIFIER_EVENT_ON_ATTACK_LANDED","MODIFIER_EVENT_ON_ATTACK_START","MODIFIER_EVENT_ON_ATTACK",
            "MODIFIER_EVENT_ON_TAKEDAMAGE","MODIFIER_EVENT_ON_DEATH","MODIFIER_EVENT_ON_ABILITY_EXECUTED",
            "MODIFIER_EVENT_ON_ABILITY_FULLY_CAST","MODIFIER_EVENT_ON_UNIT_MOVED","MODIFIER_EVENT_ON_ORDER",
            "MODIFIER_EVENT_ON_HEAL_RECEIVED","MODIFIER_EVENT_ON_SPENT_MANA","MODIFIER_EVENT_ON_RESPAWN",
            "MODIFIER_EVENT_ON_ATTACK_FAIL","MODIFIER_EVENT_ON_MODEL_CHANGED","MODIFIER_EVENT_ON_STATE_CHANGED",
            "MODIFIER_EVENT_ON_HEALTH_GAINED","MODIFIER_EVENT_ON_MANA_GAINED","MODIFIER_EVENT_ON_MODIFIER_ADDED",
            "DOTA_UNIT_TARGET_FLAG_DEAD","DOTA_UNIT_TARGET_FLAG_NOT_ILLUSIONS","DOTA_UNIT_TARGET_FLAG_NO_INVIS",
            "DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE","DOTA_UNIT_TARGET_FLAG_OUT_OF_WORLD",
            "DOTA_UNIT_TARGET_BUILDING","DOTA_UNIT_TARGET_CREEP","DOTA_UNIT_TARGET_MECHANICAL",
            "DOTA_UNIT_TARGET_TREE","DOTA_UNIT_TARGET_OTHER","DOTA_UNIT_TARGET_CUSTOM",
            "DOTA_ABILITY_BEHAVIOR_DIRECTIONAL","DOTA_ABILITY_BEHAVIOR_IMMEDIATE","DOTA_ABILITY_BEHAVIOR_IGNORE_BACKSWING",
            "DOTA_ABILITY_BEHAVIOR_DONT_RESUME_ATTACK","DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE",
            "DOTA_ABILITY_BEHAVIOR_ROOT_DISABLES","DOTA_ABILITY_BEHAVIOR_UNRESTRICTED",
            "DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING","DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE",
            "DOTA_ABILITY_BEHAVIOR_AURA","DOTA_ABILITY_BEHAVIOR_ATTACK",
            "DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO","DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL",
            "DOTA_PROJECTILE_ATTACHMENT_ATTACK_1","DOTA_PROJECTILE_ATTACHMENT_ATTACK_2","DOTA_PROJECTILE_ATTACHMENT_NONE",
            "DOTA_PROJECTILE_ATTACHMENT_HITLOCATION","DOTA_DAMAGE_FLAG_HPLOSS","DOTA_DAMAGE_FLAG_REFLECTION",
            "DOTA_DAMAGE_FLAG_IGNORES_BASE_PHYSICAL_ARMOR","DOTA_DAMAGE_FLAG_BYPASSES_INVULNERABILITY",
            "DOTA_DAMAGE_FLAG_BYPASSES_BLOCK","DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS",
            "DOTA_DAMAGE_CATEGORY_ATTACK","DOTA_UNIT_ORDER_CAST_TARGET_TREE","DOTA_UNIT_ORDER_PICKUP_ITEM",
            "DOTA_UNIT_ORDER_GIVE_ITEM","DOTA_UNIT_ORDER_PURCHASE_ITEM","DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION",
            "ACT_DOTA_RUN","ACT_DOTA_IDLE","ACT_DOTA_DIE","ACT_DOTA_FLAIL","ACT_DOTA_SPAWN","ACT_DOTA_DISABLED",
            "ACT_DOTA_VICTORY","ACT_DOTA_DEFEAT","ACT_DOTA_TELEPORT_END","ACT_DOTA_OVERRIDE_ABILITY_1",
            "ACT_DOTA_OVERRIDE_ABILITY_2","ACT_DOTA_OVERRIDE_ABILITY_3","ACT_DOTA_OVERRIDE_ABILITY_4",
            "ACT_DOTA_CHANNEL_ABILITY_2","ACT_DOTA_CHANNEL_ABILITY_3","ACT_DOTA_CHANNEL_ABILITY_4",
            "ACT_DOTA_CHANNEL_ABILITY_5","ACT_DOTA_CHANNEL_ABILITY_6","ACT_DOTA_ATTACK2","ACT_DOTA_ATTACK_EVENT",
            "ACT_DOTA_CAST_ABILITY_7","ACT_DOTA_CAST_GHOST_WALK",
            "DOTA_ATTRIBUTE_STRENGTH","DOTA_ATTRIBUTE_AGILITY","DOTA_ATTRIBUTE_INTELLECT","DOTA_ATTRIBUTE_ALL",
            "DOTA_RUNE_DOUBLEDAMAGE","DOTA_RUNE_HASTE","DOTA_RUNE_ILLUSION","DOTA_RUNE_INVISIBILITY",
            "DOTA_RUNE_REGENERATION","DOTA_RUNE_ARCANE","DOTA_RUNE_SHIELD",
            "PATTACH_OVERHEAD_FOLLOW","PATTACH_EYES_FOLLOW","PATTACH_ROOTBONE_FOLLOW","PATTACH_RENDERORIGIN_FOLLOW",
        }
        for idx, ename in ipairs(dotaEnums) do
            if rawget(_G, ename) == nil then
                rawset(_G, ename, 1000 + idx)
            end
        end

        -- Deterministic RNG globals
        RandomInt = function(a, b)
            local lo = math.floor(tonumber(a) or 0)
            local hi = math.floor(tonumber(b) or lo)
            if hi <= lo then return lo end
            return lo + (rngNextInt() % (hi - lo + 1))
        end
        RandomFloat = function(a, b)
            local lo = tonumber(a) or 0
            local hi = tonumber(b) or lo
            if hi <= lo then return lo end
            return lo + rngFloat() * (hi - lo)
        end
        RandomVector = function(len)
            local ang = rngFloat() * math.pi * 2
            local l = tonumber(len) or 1
            return newVector(math.cos(ang) * l, math.sin(ang) * l, 0)
        end
        RollPercentage = function(pct)
            return (rngFloat() * 100) < (tonumber(pct) or 0)
        end

        -- Ground & Navigation globals (wired directly to real map_nav)
        GetGroundHeight = function(v)
            if not v then return -128 end
            return groundZ(v.x or 0, v.y or 0)
        end
        GetGroundPosition = function(v)
            local x = v and v.x or 0
            local y = v and v.y or 0
            return newVector(x, y, groundZ(x, y))
        end
        FindClearSpaceForUnit = function(u, pos)
            if not u or u._null or not pos then return end
            local x, y, z = pos.x or 0, pos.y or 0, nil
            if mapNav then
                x, y, z = mapNav:clampWalkable(x, y, u._hull or 24)
            else
                z = groundZ(x, y)
            end
            u._pos = newVector(x, y, z)
        end
        local function createTempTreeImpl(pos, duration)
            nextEntIdx = nextEntIdx + 1
            local idx = nextEntIdx
            local px = pos and pos.x or 0
            local py = pos and pos.y or 0
            local pz = pos and pos.z or groundZ(px, py)
            local tree = {
                _idx = idx,
                _pos = newVector(px, py, pz),
                _standing = true,
                _expiresAt = (tonumber(duration) and tonumber(duration) > 0) and (now + tonumber(duration)) or nil,
                _null = false,
            }
            function tree:entindex() return self._idx end
            function tree:GetEntityIndex() return self._idx end
            function tree:IsNull() return self._null end
            function tree:GetAbsOrigin() return newVector(self._pos.x, self._pos.y, self._pos.z) end
            function tree:IsStanding()
                if self._null or not self._standing then return false end
                if self._expiresAt and now >= self._expiresAt then self._standing = false; return false end
                return true
            end
            function tree:CutDown()
                if not self._standing then return end
                self._standing = false
                fireGameEvent("tree_cut", { tree_x = self._pos.x, tree_y = self._pos.y })
            end
            function tree:RemoveSelf()
                self._standing = false
                self._null = true
            end
            entitiesByIdx[idx] = tree
            tempTrees[#tempTrees + 1] = tree
            return tree
        end
        CreateTempTree = function(pos, duration) return createTempTreeImpl(pos, duration) end
        CreateTempTreeWithModel = function(pos, duration) return createTempTreeImpl(pos, duration) end

        GridNav = {
            IsTraversable = function(_, p)
                if not mapNav or not p then return true end
                return mapNav:isTraversable(p.x or 0, p.y or 0, 0)
            end,
            IsBlocked = function(_, p)
                if not mapNav or not p then return false end
                return mapNav:isBlocked(p.x or 0, p.y or 0, 0)
            end,
            CanFindPath = function(_, a, b)
                if not mapNav or not a or not b then return true end
                return mapNav:canFindPath(a.x or 0, a.y or 0, b.x or 0, b.y or 0, 0)
            end,
            GetAllTreesAroundPoint = function(_, pos, radius)
                local out = {}
                local px, py = pos and pos.x or 0, pos and pos.y or 0
                local rSq = (tonumber(radius) or 0) ^ 2
                for i = 1, #tempTrees do
                    local tr = tempTrees[i]
                    if tr and tr:IsStanding() then
                        local dx, dy = tr._pos.x - px, tr._pos.y - py
                        if (dx * dx + dy * dy) <= rSq then out[#out + 1] = tr end
                    end
                end
                return out
            end,
            DestroyTreesAroundPoint = function(_, pos, radius)
                local px, py = pos and pos.x or 0, pos and pos.y or 0
                local rSq = (tonumber(radius) or 0) ^ 2
                for i = 1, #tempTrees do
                    local tr = tempTrees[i]
                    if tr and tr:IsStanding() then
                        local dx, dy = tr._pos.x - px, tr._pos.y - py
                        if (dx * dx + dy * dy) <= rSq then tr:CutDown() end
                    end
                end
            end,
            RegrowAllTrees = function()
                for i = 1, #tempTrees do
                    if tempTrees[i] and not tempTrees[i]._null then tempTrees[i]._standing = true end
                end
            end,
        }

        -- Entity & Unit globals
        CreateUnitByName = function(name, pos, findClear, owner, _, teamNum)
            local isHeroUnit = (type(name) == "string" and name:find("^npc_dota_hero_") ~= nil)
            local u = makeUnit(name, pos, teamNum, isHeroUnit, -1)
            if isHeroUnit and HERO_DEFAULT_ABILITIES[name] then
                for _, pair in ipairs(HERO_DEFAULT_ABILITIES[name]) do
                    local ab = u:AddAbility(pair[1], { level = pair[2] or 0 })
                    if ab and (pair[2] or 0) > 0 then ab:SetLevel(pair[2]) end
                end
            end
            if owner then u._owner = owner end
            if findClear then FindClearSpaceForUnit(u, u._pos) end
            fireGameEvent("npc_spawned", { entindex = u:entindex() })
            return u
        end
        CreateUnitByNameAsync = function(name, pos, findClear, owner, _, teamNum, cb)
            local u = CreateUnitByName(name, pos, findClear, owner, _, teamNum)
            if cb then cb(u) end
        end
        CreateIllusions = function(owner, original, kv, numIllusions, padding, _, findClear)
            local out = {}
            if not original or original._null then return out end
            kv = kv or {}
            local count = math.max(1, math.floor(tonumber(numIllusions) or 1))
            local dur = tonumber(kv.duration) or 0
            local basePos = original:GetAbsOrigin()
            local teamNum = (owner and not owner._null and owner:GetTeamNumber()) or original:GetTeamNumber()
            local pad = tonumber(padding) or 0
            for i = 1, count do
                local pos = basePos + newVector((i - 1) * pad, 0, 0)
                local illu = makeUnit(original:GetUnitName(), pos, teamNum, true, -1)
                illu._isIllusion = true
                illu._owner = owner
                illu.IsIllusion = function() return true end
                illu.IsRealHero = function() return false end
                if findClear then FindClearSpaceForUnit(illu, illu._pos) end
                if dur > 0 then
                    illu:AddNewModifier(owner or original, nil, "modifier_kill", { duration = dur })
                end
                out[#out + 1] = illu
            end
            return out
        end
        CreateModifierThinker = function(caster, ab, modName, kv, pos, teamNum)
            local u = makeUnit("npc_dota_thinker", pos, teamNum or (caster and caster:GetTeamNumber() or DOTA_TEAM_GOODGUYS), false, -1)
            u._owner = caster
            u:AddNewModifier(caster, ab, modName, kv)
            return u
        end
        SpawnEntityFromTableSynchronous = function(cls, kv)
            kv = kv or {}
            local origin = kv.origin or newVector(0, 0, groundZ(0, 0))
            local e = makeUnit(cls, origin, DOTA_TEAM_NEUTRALS, false, -1, { classname = cls })
            e._isNonNpc = true
            e._alive = false
            e._maxHp = 100
            e._hp = 100
            e._hull = 16
            e._isObstruction = (cls == "point_simple_obstruction")
            -- Remove non-NPC helper entity from combat unitList if previously inserted
            for i = #unitList, 1, -1 do
                if unitList[i] == e then table.remove(unitList, i) break end
            end
            function e:SetEnabled(en)
                if self._isObstruction and mapNav then
                    if en then
                        self._obstacleId = self._obstacleId or ("obs_" .. self._idx)
                        mapNav:addCircleObstacle(self._obstacleId, self._pos.x, self._pos.y, 48)
                    elseif self._obstacleId then
                        mapNav:removeObstacle(self._obstacleId)
                        self._obstacleId = nil
                    end
                end
            end
            function e:FireOutput() end
            function e:FollowEntity() end
            if e._isObstruction and (kv.enabled == 1 or kv.enabled == true) and mapNav then
                e._obstacleId = "obs_" .. e._idx
                mapNav:addCircleObstacle(e._obstacleId, e._pos.x, e._pos.y, 48)
            end
            return e
        end
        DoEntFireByInstanceHandle = function(ent, input)
            if not ent or ent._null then return end
            if input == "Enable" and ent.SetEnabled then ent:SetEnabled(true)
            elseif input == "Disable" and ent.SetEnabled then ent:SetEnabled(false) end
        end
        EntIndexToHScript = function(idx) return entitiesByIdx[idx] end
        UTIL_Remove = function(u) if u and u.RemoveSelf then u:RemoveSelf() end end
        UTIL_RemoveImmediate = UTIL_Remove
        IsValidEntity = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end
        IsServer = function() return true end
        IsClient = function() return false end
        DoUniqueString = function(prefix)
            nextEntIdx = nextEntIdx + 1
            return (prefix or "u") .. tostring(nextEntIdx)
        end

        local function matchesUnitTargetFilters(u, teamNum, targetTeam, targetType, targetFlags)
            if not u or u._null or not u._alive then return false end
            local okTeam = (targetTeam == DOTA_UNIT_TARGET_TEAM_BOTH)
                or (targetTeam == DOTA_UNIT_TARGET_TEAM_ENEMY and u._team ~= teamNum)
                or (targetTeam == DOTA_UNIT_TARGET_TEAM_FRIENDLY and u._team == teamNum)
            if not okTeam then return false end
            local flags = tonumber(targetFlags) or 0
            local allowInvuln = isBehaviorFlag(flags, DOTA_UNIT_TARGET_FLAG_INVULNERABLE)
            if not allowInvuln and u:IsInvulnerable() then return false end
            local isEnemy = (u._team ~= teamNum)
            local allowMagicImmune = isBehaviorFlag(flags, DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES)
            if isEnemy and not allowMagicImmune and u:IsMagicImmune() then return false end
            local ttype = tonumber(targetType) or 0
            if ttype == 0 then
                ttype = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
            end
            local isHero = u:IsHero() or false
            local isBuilding = u:IsBuilding() or false
            local isBasic = (not isHero) and (not isBuilding)
            local wantHero = bit.band(ttype, DOTA_UNIT_TARGET_HERO) ~= 0
            local wantBasic = (bit.band(ttype, DOTA_UNIT_TARGET_BASIC) ~= 0) or (bit.band(ttype, DOTA_UNIT_TARGET_CREEP) ~= 0)
            local wantBuilding = bit.band(ttype, DOTA_UNIT_TARGET_BUILDING) ~= 0
            return (wantHero and isHero) or (wantBasic and isBasic) or (wantBuilding and isBuilding)
        end

        FindUnitsInRadius = function(teamNum, pos, _, radius, targetTeam, targetType, targetFlags, order)
            local out = {}
            local r = tonumber(radius) or 0
            local everywhere = (r == FIND_UNITS_EVERYWHERE or r < 0)
            local px, py = pos and pos.x or 0, pos and pos.y or 0
            for i = 1, #unitList do
                local u = unitList[i]
                if matchesUnitTargetFilters(u, teamNum, targetTeam, targetType, targetFlags) then
                    local dx, dy = u._pos.x - px, u._pos.y - py
                    local dSq = dx * dx + dy * dy
                    if everywhere or dSq <= (r * r) then
                        out[#out + 1] = u
                    end
                end
            end
            if order == FIND_CLOSEST then
                table.sort(out, function(a, b)
                    local da = (a._pos.x - px) ^ 2 + (a._pos.y - py) ^ 2
                    local db = (b._pos.x - px) ^ 2 + (b._pos.y - py) ^ 2
                    if da ~= db then return da < db end
                    return a._idx < b._idx
                end)
            end
            return out
        end

        FindUnitsInLine = function(teamNum, startPos, endPos, _, width, targetTeam, targetType, targetFlags)
            local out = {}
            local sx, sy = startPos.x or 0, startPos.y or 0
            local segX, segY = (endPos.x or 0) - sx, (endPos.y or 0) - sy
            local segLenSq = segX * segX + segY * segY
            local halfW = tonumber(width) or 0
            for i = 1, #unitList do
                local u = unitList[i]
                if matchesUnitTargetFilters(u, teamNum, targetTeam, targetType, targetFlags) then
                    local t = 0
                    if segLenSq > 1e-6 then
                        t = clamp(((u._pos.x - sx) * segX + (u._pos.y - sy) * segY) / segLenSq, 0, 1)
                    end
                    local dx = u._pos.x - (sx + segX * t)
                    local dy = u._pos.y - (sy + segY * t)
                    if (dx * dx + dy * dy) <= (halfW * halfW) then
                        out[#out + 1] = u
                    end
                end
            end
            return out
        end

        ApplyDamage = applyDamageImpl
        LinkLuaModifier = function(name, path, motion)
            linkedModifiers[name] = { path = path, motion = motion or LUA_MODIFIER_MOTION_NONE }
        end
        ListenToGameEvent = function(ev, fn)
            nextListenerToken = nextListenerToken + 1
            local tok = nextListenerToken
            gameEventListeners[ev] = gameEventListeners[ev] or {}
            table.insert(gameEventListeners[ev], { token = tok, fn = fn })
            return tok
        end
        StopListeningToGameEvent = function(tok)
            for _, list in pairs(gameEventListeners) do
                for i = #list, 1, -1 do
                    if list[i].token == tok then table.remove(list, i) end
                end
            end
        end
        LoadKeyValues = function(relPath)
            if not relPath or addonRoot == "" then return {} end
            return parseKVFile(addonRoot .. "/" .. tostring(relPath))
        end

        ExecuteOrderFromTable = function(order)
            if type(order) ~= "table" then return false end
            if orderFilterFn then
                local okF, keep = pcall(orderFilterFn, orderFilterCtx, order)
                if okF and keep == false then return false end
            end
            local unit = nil
            if order.Units and order.Units["0"] then
                unit = EntIndexToHScript(order.Units["0"])
            elseif order.Units and order.Units[1] then
                unit = EntIndexToHScript(order.Units[1])
            elseif order.entindex_unit then
                unit = EntIndexToHScript(order.entindex_unit)
            end
            if not unit or unit._null or not unit._alive then return false end
            local ot = order.OrderType
            if ot == DOTA_UNIT_ORDER_MOVE_TO_POSITION and order.Position then
                unit:MoveToPosition(order.Position)
                return true
            elseif ot == DOTA_UNIT_ORDER_ATTACK_MOVE and order.Position then
                unit:MoveToPositionAggressive(order.Position)
                return true
            elseif ot == DOTA_UNIT_ORDER_ATTACK_TARGET or ot == DOTA_UNIT_ORDER_MOVE_TO_TARGET then
                local tgt = EntIndexToHScript(order.TargetIndex)
                if tgt then unit:MoveToTargetToAttack(tgt); return true end
            elseif ot == DOTA_UNIT_ORDER_STOP or ot == DOTA_UNIT_ORDER_HOLD_POSITION then
                unit:Stop()
                return true
            elseif ot == DOTA_UNIT_ORDER_CAST_POSITION then
                local ab = EntIndexToHScript(order.AbilityIndex) or unit:FindAbilityByName(order.AbilityName or "")
                if ab then return unit:CastAbilityOnPosition(order.Position, ab, order.Issuer or unit._playerId) end
            elseif ot == DOTA_UNIT_ORDER_CAST_TARGET then
                local ab = EntIndexToHScript(order.AbilityIndex) or unit:FindAbilityByName(order.AbilityName or "")
                local tgt = EntIndexToHScript(order.TargetIndex)
                if ab and tgt then return unit:CastAbilityOnTarget(tgt, ab, order.Issuer or unit._playerId) end
            elseif ot == DOTA_UNIT_ORDER_CAST_NO_TARGET then
                local ab = EntIndexToHScript(order.AbilityIndex) or unit:FindAbilityByName(order.AbilityName or "")
                if ab then return unit:CastAbilityNoTarget(ab, order.Issuer or unit._playerId) end
            elseif ot == DOTA_UNIT_ORDER_CAST_TOGGLE then
                local ab = EntIndexToHScript(order.AbilityIndex) or unit:FindAbilityByName(order.AbilityName or "")
                if ab and ab.ToggleAbility then ab:ToggleAbility(); return true end
            end
            return false
        end

        ParticleManager = {
            CreateParticle = function(_, path, attach, owner)
                local id = nextParticleId
                nextParticleId = nextParticleId + 1
                stats.particlesCreated = stats.particlesCreated + 1
                activeParticles[id] = { id = id, path = path, attach = attach, owner = owner, destroyed = false, released = false, cps = {} }
                return id
            end,
            CreateParticleForPlayer = function(self, path, attach, owner)
                return self:CreateParticle(path, attach, owner)
            end,
            SetParticleControl = function(_, id, cp, val)
                local p = activeParticles[id]
                if p and not p.destroyed then p.cps[cp] = val end
            end,
            SetParticleControlEnt = function(_, id, cp, ent)
                local p = activeParticles[id]
                if p and not p.destroyed then p.cps[cp] = ent and ent:GetAbsOrigin() or nil end
            end,
            SetParticleControlForward = function() end,
            DestroyParticle = function(_, id) destroyParticleInternal(id) end,
            ReleaseParticleIndex = function(_, id)
                local p = activeParticles[id]
                if p then p.released = true end
            end,
        }

        ProjectileManager = {
            CreateTrackingProjectile = function(_, projOpts)
                if type(projOpts) ~= "table" or not projOpts.Target then return nil end
                nextProjId = nextProjId + 1
                local id = nextProjId
                local src = projOpts.Source
                local startPos = projOpts.vSourceLoc and newVector(projOpts.vSourceLoc.x, projOpts.vSourceLoc.y, projOpts.vSourceLoc.z)
                    or (src and not src._null and (src:GetAbsOrigin() + newVector(0, 0, 70)))
                    or newVector(0, 0, 0)
                activeTrackProjs[id] = {
                    id = id,
                    isAttack = false,
                    source = src,
                    target = projOpts.Target,
                    ability = projOpts.Ability,
                    pos = startPos,
                    speed = math.max(50, tonumber(projOpts.iMoveSpeed) or 900),
                    dodgeable = projOpts.bDodgeable ~= false,
                    extraData = projOpts.ExtraData,
                }
                stats.projectilesFired = stats.projectilesFired + 1
                return id
            end,
            CreateLinearProjectile = function(_, projOpts)
                if type(projOpts) ~= "table" then return nil end
                nextProjId = nextProjId + 1
                local id = nextProjId
                local spawn = projOpts.vSpawnOrigin or newVector(0, 0, 0)
                local vel = projOpts.vVelocity or newVector(600, 0, 0)
                activeLinProjs[id] = {
                    id = id,
                    source = projOpts.Source,
                    team = (projOpts.Source and projOpts.Source.GetTeamNumber and projOpts.Source:GetTeamNumber()) or DOTA_TEAM_GOODGUYS,
                    ability = projOpts.Ability,
                    pos = newVector(spawn.x, spawn.y, spawn.z),
                    vel = newVector(vel.x, vel.y, vel.z),
                    distance = tonumber(projOpts.fDistance) or 1000,
                    traveled = 0,
                    startRadius = tonumber(projOpts.fStartRadius) or 100,
                    endRadius = tonumber(projOpts.fEndRadius) or tonumber(projOpts.fStartRadius) or 100,
                    deleteOnHit = projOpts.bDeleteOnHit == true,
                    hitSet = {},
                    extraData = projOpts.ExtraData,
                }
                stats.projectilesFired = stats.projectilesFired + 1
                return id
            end,
            DestroyLinearProjectile = function(_, id) activeLinProjs[id] = nil end,
            DestroyTrackingProjectile = function(_, id) activeTrackProjs[id] = nil end,
            ProjectileDodge = function(_, unit)
                for id, pr in pairs(activeTrackProjs) do
                    if pr.target == unit and pr.dodgeable ~= false then
                        activeTrackProjs[id] = nil
                    end
                end
            end,
        }

        EmitSoundOn = function(s, u) soundLog[#soundLog + 1] = { t = now, op = "start", sound = s, unit = u and u._name or nil } end
        EmitSoundOnLocationWithCaster = function(_, s) soundLog[#soundLog + 1] = { t = now, op = "loc", sound = s } end
        StopSoundOn = function(s, u) soundLog[#soundLog + 1] = { t = now, op = "stop", sound = s, unit = u and u._name or nil } end
        StopSoundEvent = function(s, u) soundLog[#soundLog + 1] = { t = now, op = "stop", sound = s, unit = u and u._name or nil } end
        EmitSoundOnClient = function() end
        ScreenShake = function() end
        DebugDrawCircle = function() end
        DebugDrawLine = function() end
        DebugDrawBox = function() end
        PrecacheResource = function() end
        PrecacheUnitByNameSync = function() end
        PrecacheItemByNameSync = function() end
        PrecacheModel = function() end
        AddFOWViewer = function() end
        SendToServerConsole = function() end
        Say = function() end

        CustomGameEventManager = {
            RegisterListener = function(_, name, fn) customEventListeners[name] = fn; return 1 end,
            Send_ServerToAllClients = function() end,
            Send_ServerToPlayer = function() end,
        }
        CustomNetTables = {
            SetTableValue = function(_, tbl, key, val)
                netTables[tbl] = netTables[tbl] or {}
                netTables[tbl][key] = val
            end,
            GetTableValue = function(_, tbl, key)
                return netTables[tbl] and netTables[tbl][key] or nil
            end,
        }
        initFloorBrushes()
        Entities = {
            FindByName = function(_, prev, name)
                if prev ~= nil then return nil end
                return namedEntities[name]
            end,
            FindByClassname = function(_, prev, cls)
                if cls == "func_brush" then
                    if prev == nil then return brushList[1] end
                    for i = 1, #brushList do
                        if brushList[i] == prev then return brushList[i + 1] end
                    end
                end
                return nil
            end,
            FindAllByClassname = function(_, cls)
                if cls == "func_brush" then
                    local out = {}
                    for i = 1, #brushList do out[i] = brushList[i] end
                    return out
                end
                return {}
            end,
            FindAllInSphere = function(_, pos, radius)
                local out = {}
                local px, py = pos and pos.x or 0, pos and pos.y or 0
                local rSq = (tonumber(radius) or 0) ^ 2
                for i = 1, #unitList do
                    local u = unitList[i]
                    if u and not u._null then
                        local dx, dy = u._pos.x - px, u._pos.y - py
                        if (dx * dx + dy * dy) <= rSq then out[#out + 1] = u end
                    end
                end
                return out
            end,
            FindAllByName = function(_, name)
                local e = namedEntities[name]
                return e and { e } or {}
            end,
        }
        PlayerResource = {
            IsValidPlayerID = function(_, id) return type(id) == "number" and id >= 0 and id < 4 end,
            GetTeam = function() return DOTA_TEAM_GOODGUYS end,
            GetSelectedHeroEntity = function(_, id) return playerHeroes[id] end,
            SetCameraTarget = function(_, id, ent) cameraTargets[id] = ent end,
            SetCustomTeamAssignment = function() end,
            GetPlayer = function(_, id)
                if type(id) ~= "number" or id < 0 or id >= 4 then return nil end
                return {
                    GetPlayerID = function() return id end,
                    GetAssignedHero = function() return playerHeroes[id] end,
                    MakeRandomHeroSelection = function() end,
                }
            end,
            GetPlayerCountForTeam = function()
                local c = 0
                for _, h in pairs(playerHeroes) do if h and not h._null then c = c + 1 end end
                return c
            end,
            ReplaceHeroWith = function(_, id, name)
                return makeUnit(name, newVector(0, 0, groundZ(0, 0)), DOTA_TEAM_GOODGUYS, true, id)
            end,
        }

        local modeEntity = {
            _thinks = contextThinks,
            SetContextThink = function(_, key, fn, delay)
                if fn == nil then
                    contextThinks[key] = nil
                else
                    nextThinkSeq = nextThinkSeq + 1
                    contextThinks[key] = { key = key, seq = nextThinkSeq, fn = fn, nextAt = now + math.max(0, tonumber(delay) or 0) }
                end
            end,
            SetThink = function(self, fn, key, delay)
                self:SetContextThink(key or "think", fn, delay)
            end,
            SetExecuteOrderFilter = function(_, fn, ctx) orderFilterFn, orderFilterCtx = fn, ctx end,
            SetDamageFilter = function(_, fn, ctx) damageFilterFn, damageFilterCtx = fn, ctx end,
            SetModifierGainedFilter = function(_, fn, ctx) modGainedFilterFn, modGainedFilterCtx = fn, ctx end,
            SetModifyGoldFilter = function(_, fn, ctx) modifyGoldFilterFn, modifyGoldFilterCtx = fn, ctx end,
            SetBuybackEnabled = function() end,
            SetDaynightCycleDisabled = function() end,
            SetFogOfWarDisabled = function() end,
            SetUnseenFogOfWarEnabled = function() end,
            SetCustomGameForceHero = function() end,
            SetFixedRespawnTime = function() end,
            SetCameraDistanceOverride = function() end,
        }

        GameRules = {
            GetGameTime = function() return now end,
            GetDOTATime = function() return now end,
            State_Get = function() return DOTA_GAMERULES_STATE_GAME_IN_PROGRESS end,
            IsGamePaused = function() return false end,
            GetGameModeEntity = function() return modeEntity end,
            SetCustomGameTeamMaxPlayers = function() end,
            SetHeroRespawnEnabled = function() end,
            SetCustomGameSetupTimeout = function() end,
            SetHeroSelectionTime = function() end,
            SetStrategyTime = function() end,
            SetPreGameTime = function() end,
            SetShowcaseTime = function() end,
            SetGoldPerTick = function() end,
            SetUseUniversalShopMode = function() end,
            SetGameWinner = function() end,
            SetTimeOfDay = function() end,
            SendCustomMessage = function() end,
        }
    end

    local function resetState(newSeed, newPhysics)
        -- Cleanly destroy all existing entities and obstacles
        for i = 1, #unitList do
            local u = unitList[i]
            if u and not u._null then u:RemoveSelf() end
        end
        now = 10.0
        nextEntIdx = 100
        nextThinkSeq = 0
        nextProjId = 1
        nextParticleId = 1
        nextAttackRecord = 1
        damageDepth = 0
        unitList = {}
        entitiesByIdx = {}
        tempTrees = {}
        initFloorBrushes()
        contextThinks = {}
        activeParticles = {}
        activeTrackProjs = {}
        activeLinProjs = {}
        playerHeroes = {}
        cameraTargets = {}
        soundLog = {}
        eventLog = {}
        stats = {
            damageDealt = 0,
            damageTaken = 0,
            heroDamageTaken = 0,
            enemyDamageTaken = 0,
            kills = 0,
            heroDeaths = 0,
            enemyKills = 0,
            runtimeErrors = 0,
            abilitiesCast = 0,
            attacksLanded = 0,
            projectilesFired = 0,
            particlesCreated = 0,
            particlesDestroyed = 0,
        }
        if mapNav then mapNav:clearObstacles() end
        if newPhysics then
            for k, v in pairs(newPhysics) do physics[k] = v end
        end
        if newSeed ~= nil then setSeed(newSeed) end
        -- Re-bind modeEntity._thinks to new contextThinks table
        if GameRules and GameRules.GetGameModeEntity then
            GameRules:GetGameModeEntity()._thinks = contextThinks
        end
    end

    local adapter = {
        install = install,
        step = step,
        setSeed = setSeed,
        reset = resetState,
        getTime = function() return now end,
        getPhysics = function() return physics end,
        setPhysics = function(p)
            if p then for k, v in pairs(p) do physics[k] = v end end
        end,
        getMapNav = function() return mapNav end,
        createHero = function(name, pos, teamNum, playerId)
            return makeUnit(name, pos, teamNum or DOTA_TEAM_GOODGUYS, true, playerId or 0)
        end,
        getUnits = function() return unitList end,
        getActiveProjectiles = function()
            return { tracking = activeTrackProjs, linear = activeLinProjs }
        end,
        getActiveParticleCount = function()
            local c = 0
            for _, p in pairs(activeParticles) do if not p.destroyed then c = c + 1 end end
            return c
        end,
        getEventLog = function() return eventLog end,
        getSoundLog = function() return soundLog end,
        getStats = function() return stats end,
        getUnitKV = function(name) ensureKVLoaded(); return unitKV[name] end,
        getAbilityKV = function(name) ensureKVLoaded(); return abilityKV[name] or BASE_ABILITY_KV[name] end,
        clearGameEventListeners = function() gameEventListeners = {} end,
        fireGameEvent = function(ev, payload) fireGameEvent(ev, payload) end,
    }

    return adapter
end

return S2Adapter
