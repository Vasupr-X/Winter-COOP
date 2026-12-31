-- Regression suite for Owner Mandate §§3, 3.1, 4, 5, 5.1 (Package 9 Boss CC + Chen Fail-Closed Tame Allowlist).
-- Run standalone:
--   C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe simulation\lua\check_boss_cc_and_chen_tame.lua

local function detectRoot()
    local info = debug.getinfo(1, "S")
    local src = (info and info.source or ""):gsub("^@", ""):gsub("\\", "/")
    local root = src:match("^(.*)/simulation/lua/check_boss_cc_and_chen_tame%.lua$")
    return (root and #root > 0) and root or "."
end

local ROOT = detectRoot()
local ADDON_ROOT = ROOT .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop"
local VSCRIPTS = ADDON_ROOT .. "/scripts/vscripts"
package.path = VSCRIPTS .. "/?.lua;" .. VSCRIPTS .. "/?/init.lua;" .. package.path

local passed, failed = 0, 0
local function check(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
        print("[PASS] " .. name)
    else
        failed = failed + 1
        print("[FAIL] " .. name .. " -> " .. tostring(err))
    end
end

-- Minimal deterministic Source 2 globals
_G.DOTA_TEAM_GOODGUYS = 2
_G.DOTA_TEAM_BADGUYS = 3
_G.UF_SUCCESS = 0
_G.UF_FAIL_CUSTOM = 1
_G.FIND_CLOSEST = 0
_G.FIND_UNITS_EVERYWHERE = -1
_G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
_G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
_G.DOTA_UNIT_TARGET_BASIC = 18
_G.DOTA_UNIT_TARGET_HERO = 1
_G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 256
_G.PATTACH_WORLDORIGIN = 0
_G.PATTACH_ABSORIGIN_FOLLOW = 1
_G.PATTACH_POINT_FOLLOW = 2
_G.LUA_MODIFIER_MOTION_NONE = 0
_G.MODIFIER_PROPERTY_ATTACK_RANGE_BONUS = 1
_G.MODIFIER_PROPERTY_HEALTH_BONUS = 2
_G.MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE = 3
_G.MODIFIER_PROPERTY_MODEL_SCALE = 4
_G.MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT = 5
_G.MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS = 6
_G.MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE = 7
_G.MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE = 8
_G.DAMAGE_TYPE_MAGICAL = 2
_G.DAMAGE_TYPE_PHYSICAL = 1

_G.IsServer = function() return true end
_G.IsClient = function() return false end
_G.class = function(base)
    local c = {}
    c.__index = c
    if base then setmetatable(c, { __index = base }) end
    return c
end
_G.LinkLuaModifier = function() end
_G.Vector = function(x, y, z)
    return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, {
        __add = function(a, b) return Vector(a.x + b.x, a.y + b.y, a.z + b.z) end,
        __sub = function(a, b) return Vector(a.x - b.x, a.y - b.y, a.z - b.z) end,
        __mul = function(a, s) return Vector(a.x * s, a.y * s, a.z * s) end,
    })
end
local nextEntIdx = 1
local entities = {}
_G.EntIndexToHScript = function(idx) return entities[idx] end
local nextFxId = 1
_G.ParticleManager = {
    CreateParticle = function() local id = nextFxId; nextFxId = nextFxId + 1; return id end,
    SetParticleControl = function() end,
    SetParticleControlEnt = function() end,
    DestroyParticle = function() end,
    ReleaseParticleIndex = function() end,
}
_G.GameRules = {
    GetGameTime = function() return 100.0 end,
    IsGamePaused = function() return false end,
    GetGameModeEntity = function() return { SetContextThink = function() end } end,
}
_G.ApplyDamage = function(tbl)
    if tbl.victim and tbl.victim._hp then
        tbl.victim._hp = math.max(0, tbl.victim._hp - (tbl.damage or 0))
        if tbl.victim._hp == 0 then tbl.victim._alive = false end
    end
    return tbl.damage or 0
end
_G.FindUnitsInRadius = function() return {} end

local function makeUnit(unitName, team, opts)
    opts = opts or {}
    local idx = nextEntIdx
    nextEntIdx = nextEntIdx + 1
    local u = {
        _idx = idx,
        _name = unitName,
        _team = team,
        _alive = opts.alive ~= false,
        _null = opts.isNull == true,
        _hp = opts.hp or 1000,
        _maxHp = opts.maxHp or 1000,
        _mana = opts.mana or 500,
        _owner = nil,
        _mods = {},
        _pos = opts.pos or Vector(0, 0, 128),
        winterFoe = opts.winterFoe,
        boss = opts.boss,
        winterBoss = opts.winterBoss,
        captain = opts.captain,
        elite = opts.elite,
        wc = opts.wc,
        wcCategory = opts.wcCategory,
        wcRole = opts.wcRole,
        wcTamed = opts.wcTamed,
        wcSparringBot = opts.wcSparringBot,
        wcDuelist = opts.wcDuelist,
        wcPractice = opts.wcPractice,
        wcDummy = opts.wcDummy,
        wcGuardianGolem = opts.wcGuardianGolem,
    }
    function u:entindex() return self._idx end
    function u:GetUnitName() return self._name end
    function u:GetTeamNumber() return self._team end
    function u:SetTeam(t) self._team = t end
    function u:SetOwner(o) self._owner = o end
    function u:GetOwner() return self._owner end
    function u:IsNull() return self._null end
    function u:IsAlive() return self._alive and not self._null end
    function u:IsRealHero() return opts.isRealHero == true end
    function u:IsHero() return opts.isHero == true or opts.isRealHero == true end
    function u:IsAncient() return opts.isAncient == true end
    function u:IsBuilding() return opts.isBuilding == true end
    function u:IsIllusion() return opts.isIllusion == true end
    function u:IsSummoned() return opts.isSummoned == true end
    function u:IsConsideredHero() return opts.isConsideredHero == true end
    function u:IsBoss() return opts.isBossMethod == true end
    function u:IsMagicImmune() return opts.magicImmune == true end
    function u:GetHealth() return self._hp end
    function u:GetMaxHealth() return self._maxHp end
    function u:SetHealth(v) self._hp = v; if v <= 0 then self._alive = false end end
    function u:GetAbsOrigin() return self._pos end
    function u:GiveMana(n) self._mana = self._mana + (n or 0) end
    function u:Stop() end
    function u:SetIdleAcquire() end
    function u:EmitSound() end
    function u:FindAbilityByName() return nil end
    function u:HasModifier(name)
        for _, m in ipairs(self._mods) do
            if m._name == name and not m._null then return true end
        end
        return false
    end
    function u:FindModifierByName(name)
        for _, m in ipairs(self._mods) do
            if m._name == name and not m._null then return m end
        end
        return nil
    end
    function u:FindAllModifiers()
        local out = {}
        for _, m in ipairs(self._mods) do
            if not m._null then out[#out + 1] = m end
        end
        return out
    end
    function u:AddRawModifier(caster, modName)
        local mod = {
            _name = modName,
            _caster = caster,
            _null = false,
            _stacks = 0,
            GetName = function(s) return s._name end,
            GetCaster = function(s) return s._caster end,
            IsNull = function(s) return s._null end,
            SetStackCount = function(s, n) s._stacks = n end,
            GetStackCount = function(s) return s._stacks end,
            Destroy = function(s) s._null = true end,
        }
        self._mods[#self._mods + 1] = mod
        return mod
    end
    entities[idx] = u
    return u
end

local BossImmunity = require("winter.boss_immunity")
local X = require("winter.pack_common")

local MAIN_BOSSES = {
    "npc_winter_ogre_brute",
    "npc_winter_ogre_frostmage",
    "npc_winter_treant_boss",
    "npc_winter_elder_titan_boss",
    "npc_winter_aa_boss",
    "npc_winter_jakiro_boss",
    "npc_winter_enigma_boss",
    "npc_winter_razor_boss",
}

local ALL_SLOWS_MOVED = {
    "modifier_wc_poison_slow",
    "modifier_wc_slow3",
    "modifier_pudge_rot_slow",
    "modifier_wc_rot_slow_bonus",
    "modifier_wc_rockslow",
    "modifier_drow_ranger_frost_arrows_slow",
    "modifier_wc_frost_arrow_slow_bonus",
    "modifier_wc_drow_hypothermia_slow",
    "modifier_item_skadi_slow",
    "modifier_shivas_guard_blast",
    "modifier_chen_penitence",
    "modifier_wc_proxy_slow",
}

local ALL_CC_SAMPLES = {
    -- Stun / bash / sleep / fear / taunt
    "modifier_stunned",
    "modifier_bashed",
    "modifier_sven_storm_bolt",
    "modifier_abyssal_blade_debuff",
    "modifier_bane_nightmare",
    "modifier_dark_willow_debuff_fear",
    "modifier_axe_berserkers_call",
    -- Movement & attack slows
    "modifier_wc_poison_slow",
    "modifier_wc_slow3",
    "modifier_pudge_rot_slow",
    "modifier_wc_rot_slow_bonus",
    "modifier_wc_rockslow",
    "modifier_drow_ranger_frost_arrows_slow",
    "modifier_wc_frost_arrow_slow_bonus",
    "modifier_wc_drow_hypothermia_slow",
    "modifier_item_skadi_slow",
    "modifier_shivas_guard_blast",
    "modifier_chen_penitence",
    "modifier_wc_proxy_slow",
    "modifier_wc_gas",
    "modifier_item_diffusal_blade_slow",
    "modifier_enchantress_untouchable_slow",
    "modifier_custom_boss_attack_slow",
    -- Root / leash / silence / disarm / mute
    "modifier_rooted",
    "modifier_rod_of_atos_debuff",
    "modifier_crystal_maiden_frostbite",
    "modifier_slark_pounce_leash",
    "modifier_mars_arena_of_blood_leash",
    "modifier_wc_leashP",
    "modifier_silence",
    "modifier_silencer_global_silence",
    "modifier_orchid_malevolence_debuff",
    "modifier_disarmed",
    "modifier_heavens_halberd_debuff",
    "modifier_item_nullifier_mute",
    -- Hex / cyclone / forced movement / knockback / pull
    "modifier_sheepstick_debuff",
    "modifier_lion_voodoo",
    "modifier_eul_cyclone",
    "modifier_wind_waker_cyclone",
    "modifier_knockback",
    "modifier_enigma_black_hole_pull",
    "modifier_pudge_meat_hook",
    "modifier_dark_seer_vacuum",
    "modifier_force_staff_active",
    "modifier_rubick_telekinesis",
    "modifier_wc_tiny_knockback",
    "modifier_wc_ogre_push",
}

local NON_CC_ALLOWED = {
    "modifier_desolator_buff",
    "modifier_slardar_amplify_damage",
    "modifier_bounty_hunter_track",
    "modifier_wc_poison_dot",
    "modifier_wc_poison_vuln",
    "modifier_wc_bat_burn",
    "modifier_item_spirit_vessel_damage",
    "modifier_silencer_int_steal",
    "modifier_silencer_brain_drain",
    "modifier_silencer_glaives_of_wisdom_debuff",
    "modifier_rubick_fade_bolt_debuff",
    "modifier_wc_et_order_body",
    "modifier_wc_et_order_spirit",
    "modifier_drow_ranger_marksmanship_aura_bonus",
    "modifier_wc_drow_hypothermia",
}

local ALLOWED_SMALL = {
    "npc_winter_walrus_small",
    "npc_winter_wolf",
    "npc_winter_vhoul",
    "npc_winter_ghost",
    "npc_winter_troll_melee",
    "npc_winter_golem_stone",
    "npc_winter_wildwing_small",
    "npc_winter_bear_small",
    "npc_winter_meepo",
    "npc_winter_gaoler",
    "npc_winter_pinecone",
    "npc_winter_mushroom",
}

local ALLOWED_MEDIUM = {
    "npc_winter_alpha",
    "npc_winter_wraith",
    "npc_winter_troll_healer",
}

local R8_FORBIDDEN = {
    "npc_winter_troll_net",
    "npc_winter_golem_granite",
    "npc_winter_wildwing_ripper",
    "npc_winter_bear_large",
    "npc_winter_clockwerk",
    "npc_winter_walrus_large",
}

local FORBIDDEN_CAPTAINS = {
    "npc_winter_blood",
    "npc_winter_prophet",
    "npc_winter_troll_thief",
    "npc_winter_tiny",
    "npc_winter_hawk_main",
    "npc_winter_ursa",
    "npc_winter_megameepo",
    "npc_winter_tinker",
    "npc_winter_hoodwink",
}

local FORBIDDEN_SUMMONS = {
    "npc_winter_treant_ent",
    "npc_winter_enchanted_tree",
    "npc_winter_et_spirit",
    "npc_winter_aa_snowman",
    "npc_winter_enigma_eidolon",
    "npc_winter_enigma_greater_eidolon",
    "npc_winter_razor_generator",
    "npc_winter_hawk_minion",
    "npc_winter_meepo_hole",
    "npc_winter_cog_proj",
    "npc_winter_missile_proj",
}

local FORBIDDEN_SPECIAL = {
    "npc_winter_greevil",
    "npc_winter_old_year",
    "npc_winter_merchant_west",
    "npc_winter_merchant_east",
    "npc_winter_merchant_bottom",
    "npc_winter_npc_master",
    "npc_winter_npc_oracle",
    "npc_winter_npc_mephisto",
    "npc_winter_npc_yaykin",
    "npc_winter_npc_timber",
    "npc_winter_npc_ogre_magi",
    "npc_winter_npc_phoenix",
    "npc_winter_phoenix_egg",
    "npc_winter_snow",
    "npc_winter_ice",
    "npc_wc_target",
    "npc_wc_gust_ice",
    "npc_wc_sticky_visual",
    "npc_wc_practice",
    "npc_wc_ball",
}

local function checkFilter(modName, parent, caster)
    return BossImmunity.filterModifierGained({
        name_const = modName,
        entindex_parent_const = parent and parent._idx or -1,
        entindex_caster_const = caster and caster._idx or -1,
    })
end

-- 1. Exhaustive npc_units_custom.txt audit (all 69 defs covered)
check("all_69_npc_units_custom_categorized", function()
    local f = assert(io.open(ADDON_ROOT .. "/scripts/npc/npc_units_custom.txt", "r"))
    local seen = 0
    for line in f:lines() do
        local name = line:match('^%s*"(npc_[^"]+)"%s*$')
        if name then
            seen = seen + 1
            local cat = BossImmunity.UNIT_TAME_CATEGORY[name]
            assert(cat ~= nil, "Missing UNIT_TAME_CATEGORY entry for " .. name)
        end
    end
    f:close()
    assert(seen == 69, "Expected 69 unit defs in npc_units_custom.txt, got " .. tostring(seen))
end)

-- 2. Slows migrated out of ALLOWED_NON_CC_MODIFIERS + no false-positive on BLOCKED_TOKENS
check("slow_audit_and_token_safety", function()
    for _, m in ipairs(ALL_SLOWS_MOVED) do
        assert(not BossImmunity.ALLOWED_NON_CC_MODIFIERS[m], "Slow still in ALLOWED_NON_CC_MODIFIERS: " .. m)
        assert(BossImmunity.BLOCKED_MODIFIERS[m] == true, "Slow missing from BLOCKED_MODIFIERS: " .. m)
    end
    assert(BossImmunity.isBlockedByPattern("modifier_unlisted_move_slow") == true, "BLOCKED_TOKENS must match 'slow'")
    assert(BossImmunity.isBlockedByPattern("modifier_unlisted_attack_slow") == true, "BLOCKED_TOKENS must match 'attack_slow'")
    assert(BossImmunity.isBlockedByPattern("modifier_unlisted_leash_trap") == true, "BLOCKED_TOKENS must match 'leash'")
    for name in pairs(BossImmunity.ALLOWED_NON_CC_MODIFIERS) do
        local lower = string.lower(name)
        assert(not lower:find("slow", 1, true) and not lower:find("leash", 1, true),
            "ALLOWED_NON_CC_MODIFIERS contains slow/leash token: " .. name)
        assert(not BossImmunity.isBlockedByPattern(name), "ALLOWED_NON_CC_MODIFIERS false-positived by BLOCKED_TOKENS: " .. name)
    end
    local dummyBoss = makeUnit("npc_winter_razor_boss", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true })
    for name in pairs(BossImmunity.BOSS_SELF_STATE_MODIFIERS) do
        local lower = string.lower(name)
        assert(not lower:find("slow", 1, true) and not lower:find("leash", 1, true),
            "BOSS_SELF_STATE_MODIFIERS contains slow/leash token: " .. name)
        assert(BossImmunity.isBlockedModifier(name, dummyBoss, nil) == false,
            "BOSS_SELF_STATE_MODIFIERS blocked with nil caster: " .. name)
    end
end)

-- 3. §3 All 7 main bosses (8 unit defs) block ALL CC incl. movement & attack slows while taking non-CC & damage
check("all_7_bosses_block_all_cc_keep_non_cc_and_damage", function()
    local hero = makeUnit("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, { isRealHero = true })
    local summon = makeUnit("npc_dota_lycan_wolf4", DOTA_TEAM_GOODGUYS, { isSummoned = true })
    local casters = { { ent = hero, label = "hero" }, { ent = summon, label = "summon" }, { ent = nil, label = "nil" } }
    for _, bossName in ipairs(MAIN_BOSSES) do
        local boss = makeUnit(bossName, DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true, hp = 10000, maxHp = 10000 })
        assert(BossImmunity.isBoss(boss), bossName .. " must be boss")
        for _, c in ipairs(casters) do
            for _, modName in ipairs(ALL_CC_SAMPLES) do
                assert(checkFilter(modName, boss, c.ent) == false,
                    bossName .. " failed L1 block " .. modName .. " from " .. c.label)
                boss:AddRawModifier(c.ent, modName)
                local swept = BossImmunity.sweepHostileCC(boss)
                assert(swept == 1 and not boss:HasModifier(modName),
                    bossName .. " failed L2 sweep " .. modName .. " from " .. c.label)
            end
        end
        for _, okMod in ipairs(NON_CC_ALLOWED) do
            assert(checkFilter(okMod, boss, hero) == true,
                bossName .. " wrongly blocked allowed non-CC " .. okMod)
            boss:AddRawModifier(hero, okMod)
        end
        assert(BossImmunity.sweepHostileCC(boss) == 0, bossName .. " sweep stripped allowed non-CC modifier")
        local hpBefore = boss:GetHealth()
        ApplyDamage({ victim = boss, attacker = hero, damage = 450, damage_type = DAMAGE_TYPE_MAGICAL })
        assert(boss:GetHealth() == hpBefore - 450, bossName .. " failed to take normal damage")
    end
end)

-- 4. §3.1 Source-verified boss mechanic exceptions ONLY
check("source_verified_boss_exceptions_only", function()
    local brute = makeUnit("npc_winter_ogre_brute", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true })
    local mage = makeUnit("npc_winter_ogre_frostmage", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true })
    local razor = makeUnit("npc_winter_razor_boss", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true })
    local gen = makeUnit("npc_winter_razor_generator", DOTA_TEAM_BADGUYS, { winterFoe = true })
    local enigma = makeUnit("npc_winter_enigma_boss", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true })
    local hero = makeUnit("npc_dota_hero_chen", DOTA_TEAM_GOODGUYS, { isRealHero = true })

    -- Ogre duo stun: ONLY brute -> frostmage
    assert(checkFilter("modifier_wc_ogre_duo_stun", mage, brute) == true)
    mage:AddRawModifier(brute, "modifier_wc_ogre_duo_stun")
    assert(BossImmunity.sweepHostileCC(mage) == 0 and mage:HasModifier("modifier_wc_ogre_duo_stun"))
    mage._mods = {}
    for _, bad in ipairs({
        { p = mage, c = hero, label = "hero->mage" },
        { p = mage, c = nil, label = "nil->mage" },
        { p = mage, c = mage, label = "mage->mage" },
        { p = mage, c = razor, label = "razor->mage" },
        { p = brute, c = brute, label = "brute->brute" },
        { p = razor, c = brute, label = "brute->razor" },
    }) do
        assert(checkFilter("modifier_wc_ogre_duo_stun", bad.p, bad.c) == false, "L1 allowed spoofed duo stun: " .. bad.label)
        bad.p:AddRawModifier(bad.c, "modifier_wc_ogre_duo_stun")
        assert(BossImmunity.sweepHostileCC(bad.p) == 1, "L2 missed spoofed duo stun: " .. bad.label)
    end

    -- Razor overload stun: ONLY razor or razor_generator -> razor_boss
    assert(checkFilter("modifier_wc_razor_overload_stun", razor, razor) == true)
    assert(checkFilter("modifier_wc_razor_overload_stun", razor, gen) == true)
    razor:AddRawModifier(razor, "modifier_wc_razor_overload_stun")
    razor:AddRawModifier(gen, "modifier_wc_razor_overload_stun")
    assert(BossImmunity.sweepHostileCC(razor) == 0)
    razor._mods = {}
    for _, bad in ipairs({
        { p = razor, c = hero, label = "hero->razor" },
        { p = razor, c = nil, label = "nil->razor" },
        { p = razor, c = brute, label = "brute->razor" },
        { p = enigma, c = gen, label = "gen->enigma" },
        { p = enigma, c = enigma, label = "enigma->enigma" },
    }) do
        assert(checkFilter("modifier_wc_razor_overload_stun", bad.p, bad.c) == false, "L1 allowed spoofed overload stun: " .. bad.label)
        bad.p:AddRawModifier(bad.c, "modifier_wc_razor_overload_stun")
        assert(BossImmunity.sweepHostileCC(bad.p) == 1, "L2 missed spoofed overload stun: " .. bad.label)
    end

    -- Verify exact real callsites in ogre_duo.lua and razor.lua remain intact
    local ogreSrc = assert(io.open(VSCRIPTS .. "/winter/bosses/ogre_duo.lua", "r")):read("*a")
    assert(ogreSrc:find('mage:AddNewModifier%(brute,nil,"modifier_wc_ogre_duo_stun"'), "ogre_duo.lua callsite changed!")
    local razorSrc = assert(io.open(VSCRIPTS .. "/winter/bosses/razor.lua", "r")):read("*a")
    assert(razorSrc:find('st%.boss:AddNewModifier%(st%.boss, nil, "modifier_wc_razor_overload_stun"'), "razor.lua callsite changed!")
end)

-- 5. §4 Mirror Copies take normal hero CC
check("mirror_copies_receive_normal_hero_cc", function()
    assert(BossImmunity.INCLUDE_MIRROR_COPIES == false, "INCLUDE_MIRROR_COPIES must remain false")
    local hero = makeUnit("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, { isRealHero = true })
    local mirror = makeUnit("npc_dota_hero_earth_spirit", DOTA_TEAM_BADGUYS, {
        winterFoe = true, boss = true, wc = "mirror_copy", wcCategory = "boss", isHero = true, isRealHero = false,
    })
    assert(BossImmunity.classifyUnit(mirror) == "mirror_copy")
    assert(BossImmunity.isBoss(mirror) == false)
    for _, cc in ipairs({
        "modifier_stunned",
        "modifier_drow_ranger_frost_arrows_slow",
        "modifier_item_skadi_slow",
        "modifier_rooted",
        "modifier_silencer_global_silence",
        "modifier_disarmed",
        "modifier_sheepstick_debuff",
        "modifier_eul_cyclone",
        "modifier_knockback",
        "modifier_slark_pounce_leash",
    }) do
        assert(checkFilter(cc, mirror, hero) == true, "Mirror copy wrongly blocked CC: " .. cc)
        mirror:AddRawModifier(hero, cc)
    end
    assert(BossImmunity.sweepHostileCC(mirror) == 0, "sweepHostileCC must not strip CC on Mirror Copies")
end)

-- Helper to boot real winter/chen.lua module cleanly with controllable Gift 2 flag
local function loadChenHarness()
    local chenHero = makeUnit("npc_dota_hero_chen", DOTA_TEAM_GOODGUYS, { isRealHero = true })
    local tameFn = nil
    local tameAb = {
        _target = nil,
        _cdEnded = 0,
        GetCaster = function() return chenHero end,
        GetCursorTarget = function(s) return s._target end,
        GetLevel = function() return 4 end,
        GetManaCost = function() return 100 end,
        EndCooldown = function(s) s._cdEnded = s._cdEnded + 1 end,
    }
    local fakeRoster = {
        X = X,
        config = { chen = { base = 2, max = 4, hp = 100, damage = 10, size = 5, area = 300, power = 40, barrier = 0.25, convert = 0.5, reach = 700, link = 0.1, threshold = 3, aura = 900, creep = 20, hero = 40, favor = 2 } },
        modules = {},
        mod = function() return {} end,
        buff = function(caster, parent, shortName)
            return parent:AddRawModifier(caster, "modifier_wc_" .. shortName)
        end,
        skill = function(key, baseName, handler)
            if key == "tame" then
                tameFn = handler
                return tameAb
            end
            return {}
        end,
        val = function(_, _, d) return d end,
        swap = function() end,
        allies = function() end,
        foes = function() end,
    }
    package.loaded["winter.chen"] = nil
    local initChen = require("winter.chen")
    initChen(fakeRoster)
    local arena = { foes = {}, units = {} }
    local state = { h = chenHero, on = { 0, 0, 0, 0 }, flock = {}, arena = arena }
    local function tryTame(target, gift2On)
        state.on[2] = gift2On and 1 or 0
        tameAb._target = target
        tameAb._cdEnded = 0
        local filterRes = tameAb:CastFilterResultTarget(target)
        tameFn(state, tameAb, nil, chenHero, target)
        return filterRes, tameAb._cdEnded > 0
    end
    return { hero = chenHero, state = state, arena = arena, tryTame = tryTame, mod = fakeRoster.modules.chen }
end

-- 6. §5 & §5.1 Real winter/chen.lua wc_tame rejects ALL forbidden units (Gift 2 OFF and ON), succeeds on small & medium
check("chen_wc_tame_fail_closed_all_9_encounters_and_bosses", function()
    for _, gift2On in ipairs({ false, true }) do
        local label = gift2On and "gift2=ON" or "gift2=OFF"
        local h = loadChenHarness()

        local forbidden = {}
        for _, name in ipairs(R8_FORBIDDEN) do forbidden[#forbidden + 1] = makeUnit(name, DOTA_TEAM_BADGUYS, { winterFoe = true }) end
        for _, n in ipairs(MAIN_BOSSES) do forbidden[#forbidden + 1] = makeUnit(n, DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true }) end
        for _, n in ipairs(FORBIDDEN_CAPTAINS) do forbidden[#forbidden + 1] = makeUnit(n, DOTA_TEAM_BADGUYS, { winterFoe = true, captain = true, wcCategory = "captain" }) end
        for _, n in ipairs(FORBIDDEN_SUMMONS) do forbidden[#forbidden + 1] = makeUnit(n, DOTA_TEAM_BADGUYS, { winterFoe = true }) end
        for _, n in ipairs(FORBIDDEN_SPECIAL) do forbidden[#forbidden + 1] = makeUnit(n, DOTA_TEAM_BADGUYS, { winterFoe = true }) end
        -- Mirror copy variants (including missing flags / IsRealHero()==false / duelist / sparring bot)
        forbidden[#forbidden + 1] = makeUnit("npc_dota_hero_earth_spirit", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true, wc = "mirror_copy", wcCategory = "boss", isHero = true, isRealHero = false })
        forbidden[#forbidden + 1] = makeUnit("npc_dota_hero_sven", DOTA_TEAM_BADGUYS, { winterFoe = true, isHero = false, isRealHero = false })
        forbidden[#forbidden + 1] = makeUnit("npc_dota_hero_chen", DOTA_TEAM_BADGUYS, { winterFoe = true, wc = "mirror_copy", isRealHero = false })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, wc = "mirror_copy" })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, wcSparringBot = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, wcDuelist = true })
        -- Spoofed captain/elite/boss flags on small creep name
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, captain = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, elite = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, wcCategory = "captain" })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, wcCategory = "elite" })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, wcRole = "captain" })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, isAncient = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, isBuilding = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, isIllusion = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, isSummoned = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, isConsideredHero = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_GOODGUYS, { winterFoe = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, alive = false })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_wolf", DOTA_TEAM_BADGUYS, { winterFoe = true, wcTamed = h.hero })
        -- Unknown / undefined unit names (fail-closed!)
        forbidden[#forbidden + 1] = makeUnit("npc_winter_future_miniboss", DOTA_TEAM_BADGUYS, { winterFoe = true })
        forbidden[#forbidden + 1] = makeUnit("npc_wc_creep_tame", DOTA_TEAM_BADGUYS, { winterFoe = true })
        forbidden[#forbidden + 1] = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, { winterFoe = true })
        forbidden[#forbidden + 1] = makeUnit("", DOTA_TEAM_BADGUYS, { winterFoe = true })

        for i, u in ipairs(forbidden) do
            h.arena.foes = { u }
            h.arena.units = { u }
            local origTeam = u:GetTeamNumber()
            local origTamed = u.wcTamed
            assert(BossImmunity.isTameableByChen(u, h.hero) == false, label .. " isTameableByChen leaked #" .. i .. " " .. u:GetUnitName())
            assert(X.canTame(u, h.hero) == false, label .. " X.canTame leaked #" .. i .. " " .. u:GetUnitName())
            local fres, refunded = h.tryTame(u, gift2On)
            assert(fres == UF_FAIL_CUSTOM, label .. " CastFilterResultTarget allowed #" .. i .. " " .. u:GetUnitName())
            assert(refunded == true, label .. " OnSpellStart did not abort/refund #" .. i .. " " .. u:GetUnitName())
            assert(u:GetTeamNumber() == origTeam, label .. " changed team on #" .. i .. " " .. u:GetUnitName())
            assert(u.wcTamed == origTamed, label .. " flipped wcTamed on #" .. i .. " " .. u:GetUnitName())
            assert(h.state.flock[u] == nil, label .. " added forbidden unit to flock: " .. u:GetUnitName())
        end
        assert(BossImmunity.isTameableByChen(nil, h.hero) == false, label .. " nil unit must fail closed")

        -- Also confirm EVERY allowed small & medium unit succeeds!
        local allAllowed = {}
        for _, n in ipairs(ALLOWED_SMALL) do allAllowed[#allAllowed + 1] = { name = n, cat = "small" } end
        for _, n in ipairs(ALLOWED_MEDIUM) do allAllowed[#allAllowed + 1] = { name = n, cat = "medium" } end
        for _, spec in ipairs(allAllowed) do
            local ch = loadChenHarness()
            local u = makeUnit(spec.name, DOTA_TEAM_BADGUYS, { winterFoe = true, hp = 300, maxHp = 500 })
            ch.arena.foes = { u }
            ch.arena.units = { u }
            assert(BossImmunity.getUnitTameCategory(u) == spec.cat, spec.name .. " wrong category")
            assert(BossImmunity.isTameableByChen(u, ch.hero) == true, label .. " rejected allowed " .. spec.name)
            assert(X.canTame(u, ch.hero) == true, label .. " X.canTame rejected allowed " .. spec.name)
            assert(X.ordinary(u) == true, label .. " X.ordinary rejected allowed " .. spec.name)
            local fres, refunded = ch.tryTame(u, gift2On)
            assert(fres == UF_SUCCESS and not refunded, label .. " wc_tame rejected allowed " .. spec.name)
            assert(u:GetTeamNumber() == DOTA_TEAM_GOODGUYS and u.wcTamed == ch.hero and u.winterFoe == nil,
                label .. " wc_tame failed to convert " .. spec.name)
            assert(#ch.arena.foes == 0 and ch.state.flock[u] == 0)
        end
    end
end)

-- 7. Final boss (mirror_copies) remains completable after Chen attempts wc_tame on all 4 Mirror Copies
check("final_boss_mirror_copies_completable_after_chen_tame_attempts", function()
    local h = loadChenHarness()
    local mirrors = {
        makeUnit("npc_dota_hero_chen", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true, wc = "mirror_copy", wcCategory = "boss", isHero = true, isRealHero = false, hp = 2000, maxHp = 2000 }),
        makeUnit("npc_dota_hero_earth_spirit", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true, wc = "mirror_copy", wcCategory = "boss", isHero = true, isRealHero = false, hp = 2500, maxHp = 2500 }),
        makeUnit("npc_dota_hero_templar_assassin", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true, wc = "mirror_copy", wcCategory = "boss", isHero = true, isRealHero = false, hp = 1800, maxHp = 1800 }),
        makeUnit("npc_dota_hero_faceless_void", DOTA_TEAM_BADGUYS, { winterFoe = true, boss = true, wc = "mirror_copy", wcCategory = "boss", isHero = true, isRealHero = false, hp = 2200, maxHp = 2200 }),
    }
    h.arena.foes = { mirrors[1], mirrors[2], mirrors[3], mirrors[4] }
    h.arena.units = { mirrors[1], mirrors[2], mirrors[3], mirrors[4] }
    for _, gift2On in ipairs({ false, true }) do
        for _, m in ipairs(mirrors) do
            local fres, refunded = h.tryTame(m, gift2On)
            assert(fres == UF_FAIL_CUSTOM and refunded == true)
            assert(m:GetTeamNumber() == DOTA_TEAM_BADGUYS and m.winterFoe == true and m.wcTamed == nil)
        end
    end
    assert(#h.arena.foes == 4, "Mirror copies were removed from arena.foes!")
    for _, m in ipairs(mirrors) do
        ApplyDamage({ victim = m, attacker = h.hero, damage = 9999, damage_type = DAMAGE_TYPE_PHYSICAL })
    end
    local aliveLeft = 0
    for _, m in ipairs(h.arena.foes) do
        if m:IsAlive() then aliveLeft = aliveLeft + 1 end
    end
    assert(aliveLeft == 0, "Final boss mirror_copies did not complete cleanly!")
end)

print(string.format("[SUMMARY] passed=%d failed=%d", passed, failed))
if failed > 0 then os.exit(1) end
