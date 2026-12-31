-- Winter Coop Headless Simulation Runtime
-- Boots REAL Winter Coop Lua modules (WITHOUT editing them) on top of
-- s2_adapter.lua + map_nav.lua (inner_3840) for deterministic RL/MARL training & QA.

local Runtime = {}
Runtime.__index = Runtime

local function detectWorktreeRoot()
    local info = debug.getinfo(1, "S")
    local src = (info and info.source or ""):gsub("^@", ""):gsub("\\", "/")
    -- Expects <root>/simulation/lua/wc_runtime.lua
    local root = src:match("^(.*)/simulation/lua/wc_runtime%.lua$")
    if root and #root > 0 then
        return root
    end
    return "."
end

local function prependPackagePath(root)
    local addonRoot = root .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop"
    local vscripts = addonRoot .. "/scripts/vscripts"
    local simLua = root .. "/simulation/lua"
    local entries = {
        simLua .. "/?.lua",
        vscripts .. "/?.lua",
        vscripts .. "/?/init.lua",
    }
    local prefix = table.concat(entries, ";") .. ";"
    if not package.path:find(vscripts .. "/?.lua", 1, true) then
        package.path = prefix .. package.path
    end
    return addonRoot, vscripts
end

local HERO_DEFS = {
    juggernaut = {
        name = "npc_dota_hero_juggernaut",
        kind = "juggernaut",
        abilities = {
            { "juggernaut_blade_fury", 4 },
            { "juggernaut_blade_dance", 4 },
            { "juggernaut_healing_ward", 4 },
            { "juggernaut_omni_slash", 3 },
        },
        wcAbilities = { "wc_dash", "wc_dance", "wc_steps" },
    },
    puck = {
        name = "npc_dota_hero_puck",
        kind = "puck",
        abilities = {
            { "puck_illusory_orb", 4 },
            { "puck_waning_rift", 4 },
            { "puck_phase_shift", 4 },
            { "puck_ethereal_jaunt", 1 },
            { "puck_dream_coil", 3 },
        },
        wcAbilities = { "wc_orb", "wc_jaunt", "wc_phase", "wc_anchor" },
    },
    bounty_hunter = {
        name = "npc_dota_hero_bounty_hunter",
        kind = "bounty_hunter",
        abilities = {
            { "bounty_hunter_shuriken_toss", 4 },
            { "bounty_hunter_jinada", 4 },
            { "bounty_hunter_wind_walk", 4 },
            { "bounty_hunter_track", 3 },
        },
        wcAbilities = { "wc_toss", "wc_track", "wc_client" },
    },
    sven = {
        name = "npc_dota_hero_sven",
        kind = "sven",
        abilities = {
            { "sven_storm_bolt", 4 },
            { "sven_great_cleave", 4 },
            { "sven_warcry", 4 },
            { "sven_gods_strength", 3 },
        },
        wcAbilities = { "wc_sven_storm_bolt" },
    },
    drow_ranger = {
        name = "npc_dota_hero_drow_ranger",
        kind = "drow_ranger",
        abilities = {
            { "drow_ranger_frost_arrows", 4 },
            { "drow_ranger_wave_of_silence", 4 },
            { "drow_ranger_multishot", 4 },
            { "drow_ranger_marksmanship", 3 },
        },
        wcAbilities = { "wc_drow_slide_multishot" },
    },
    wisp = {
        name = "npc_dota_hero_wisp",
        kind = "wisp",
        abilities = {
            { "wisp_tether", 4 },
            { "wisp_tether_break", 1 },
            { "wisp_spirits", 4 },
            { "wisp_spirits_in", 1 },
            { "wisp_spirits_out", 1 },
            { "wisp_overcharge", 4 },
            { "wisp_relocate", 3 },
        },
        wcAbilities = { "wc_link", "wc_rotate", "wc_inward", "wc_outward", "wc_move" },
    },
    pudge = {
        name = "npc_dota_hero_pudge",
        kind = "pudge",
        abilities = {
            { "pudge_meat_hook", 4 },
            { "pudge_rot", 4 },
            { "pudge_flesh_heap", 4 },
            { "pudge_dismember", 3 },
        },
        wcAbilities = { "wc_reverse_hook" },
    },
    lich = {
        name = "npc_dota_hero_lich",
        kind = "lich",
        abilities = {
            { "lich_frost_nova", 4 },
            { "lich_frost_shield", 4 },
            { "lich_sinister_gaze", 4 },
            { "lich_chain_frost", 3 },
        },
        wcAbilities = { "wc_snow", "wc_orbit" },
    },
    lycan = {
        name = "npc_dota_hero_lycan",
        kind = "lycan",
        abilities = {
            { "lycan_summon_wolves", 4 },
            { "lycan_howl", 4 },
            { "lycan_feral_impulse", 4 },
            { "lycan_shapeshift", 3 },
        },
        wcAbilities = { "wc_lycan_pounce" },
    },
    techies = {
        name = "npc_dota_hero_techies",
        kind = "techies",
        abilities = {
            { "techies_sticky_bomb", 4 },
            { "techies_reactive_tazer", 4 },
            { "techies_suicide", 4 },
            { "techies_land_mines", 3 },
        },
        wcAbilities = { "wc_techies_sticky_bomb", "wc_techies_reactive_tazer", "wc_techies_suicide" },
    },
    brewmaster = {
        name = "npc_dota_hero_brewmaster",
        kind = "brewmaster",
        abilities = {
            { "brewmaster_thunder_clap", 4 },
            { "brewmaster_cinder_brew", 4 },
            { "brewmaster_drunken_brawler", 4 },
            { "brewmaster_primal_split", 3 },
        },
        -- R7 §17.3.16 keeps native brewmaster_primal_split (never swaps legacy wc_element active).
        wcAbilities = { "wc_clap" },
    },
    chen = {
        name = "npc_dota_hero_chen",
        kind = "chen",
        abilities = {
            { "chen_penitence", 4 },
            { "chen_holy_persuasion", 4 },
            { "chen_divine_favor", 4 },
            { "chen_hand_of_god", 3 },
        },
        wcAbilities = { "wc_pen", "wc_tame", "wc_favor" },
    },
    earth_spirit = {
        name = "npc_dota_hero_earth_spirit",
        kind = "earth_spirit",
        abilities = {
            { "earth_spirit_boulder_smash", 4 },
            { "earth_spirit_rolling_boulder", 4 },
            { "earth_spirit_geomagnetic_grip", 4 },
            { "earth_spirit_stone_caller", 1 },
            { "earth_spirit_magnetize", 3 },
        },
        wcAbilities = { "wc_rolling", "wc_gripstone" },
    },
    templar_assassin = {
        name = "npc_dota_hero_templar_assassin",
        kind = "templar_assassin",
        abilities = {
            { "templar_assassin_refraction", 4 },
            { "templar_assassin_meld", 4 },
            { "templar_assassin_psi_blades", 4 },
            { "templar_assassin_psionic_trap", 3 },
        },
        wcAbilities = {},
    },
    faceless_void = {
        name = "npc_dota_hero_faceless_void",
        kind = "faceless_void",
        abilities = {
            { "faceless_void_time_walk", 4 },
            { "faceless_void_time_dilation", 4 },
            { "faceless_void_time_lock", 4 },
            { "faceless_void_chronosphere", 3 },
        },
        wcAbilities = { "wc_dilate", "wc_zone" },
    },
    primal_beast = {
        name = "npc_dota_hero_primal_beast",
        kind = "primal_beast",
        abilities = {
            { "primal_beast_onslaught", 4 },
            { "primal_beast_trample", 4 },
            { "primal_beast_uproar", 4 },
            { "primal_beast_rock_throw", 1 },
            { "primal_beast_pulverize", 3 },
        },
        wcAbilities = { "wc_momentum", "wc_primal_beast_trample", "wc_primal_beast_rock_throw", "wc_primal_beast_pulverize" },
    },
    batrider = {
        name = "npc_dota_hero_batrider",
        kind = "batrider",
        abilities = {
            { "batrider_sticky_napalm", 4 },
            { "batrider_flamebreak", 4 },
            { "batrider_firefly", 4 },
            { "batrider_flaming_lasso", 3 },
        },
        wcAbilities = { "wc_airraid", "wc_fire" },
    },
    silencer = {
        name = "npc_dota_hero_silencer",
        kind = "silencer",
        abilities = {
            { "silencer_curse_of_the_silent", 4 },
            { "silencer_glaives_of_wisdom", 4 },
            { "silencer_last_word", 4 },
            { "silencer_global_silence", 3 },
        },
        wcAbilities = { "wc_vow" },
    },
}

local TEAM_PRESETS = {
    v1_classic = { "juggernaut", "puck", "bounty_hunter", "sven" },
    v2_core = { "sven", "drow_ranger", "wisp", "pudge" },
    v3_magic_summon = { "lich", "lycan", "techies", "brewmaster" },
    v4_control_burst = { "chen", "earth_spirit", "templar_assassin", "faceless_void" },
    v5_skirmish = { "primal_beast", "batrider", "silencer", "sven" },
}

local SPAWN_OFFSETS = {
    [0] = { x = -180, y = -180 },
    [1] = { x = 180, y = -260 },
    [2] = { x = -220, y = 140 },
    [3] = { x = 200, y = 160 },
}

local function resolveHeroLoadouts(opts)
    local rawList = nil
    if opts and type(opts.heroes) == "table" and #opts.heroes > 0 then
        rawList = opts.heroes
    else
        local presetName = (opts and opts.teamPreset) or "v1_classic"
        rawList = TEAM_PRESETS[presetName]
        assert(rawList ~= nil, "Unknown teamPreset: " .. tostring(presetName))
    end
    local out = {}
    for i = 1, #rawList do
        local raw = tostring(rawList[i]):gsub("^npc_dota_hero_", "")
        local def = HERO_DEFS[raw]
        assert(def ~= nil, "Unsupported hero in Simulation Lab Stage 4: " .. tostring(rawList[i]))
        local pid = i - 1
        out[#out + 1] = {
            pid = pid,
            name = def.name,
            kind = def.kind,
            abilities = def.abilities,
            wcAbilities = def.wcAbilities,
            offset = SPAWN_OFFSETS[pid] or { x = (pid - 1.5) * 140, y = 0 },
        }
    end
    return out
end

local function resolveGiftMode(opts)
    if opts and opts.giftMode ~= nil then
        local m = tostring(opts.giftMode)
        assert(m == "all4" or m == "draft", "Invalid giftMode: " .. m)
        return m
    end
    if opts and opts.releaseRules == true then
        return "draft"
    end
    return "all4"
end

local ENCOUNTER_ALIASES = {
    -- Normal encounters (all 9)
    trolls = "trolls",
    forest = "forest",
    bears = "bears",
    mechanical = "mechanical",
    mech = "mechanical",
    wolf = "wolf",
    ghost = "ghost",
    stone = "stone",
    winged = "winged",
    meepo = "meepo",
    -- Regular bosses (all 7)
    boss_ogre_duo = "ogre_duo",
    ogre = "ogre_duo",
    ogre_duo = "ogre_duo",
    treant = "treant",
    boss_treant = "treant",
    boss_enigma = "boss_enigma",
    enigma = "boss_enigma",
    boss_razor = "boss_razor",
    razor = "boss_razor",
    boss_jakiro = "boss_jakiro",
    jakiro = "boss_jakiro",
    boss_ancient_apparition = "boss_ancient_apparition",
    ancient_apparition = "boss_ancient_apparition",
    aa = "boss_ancient_apparition",
    boss_elder_titan = "boss_elder_titan",
    elder_titan = "boss_elder_titan",
    et = "boss_elder_titan",
    -- Final boss (Act III)
    boss_mirror_copies = "boss_mirror_copies",
    mirror_copies = "boss_mirror_copies",
    mirror = "boss_mirror_copies",
}

local function sampleDomainRandPhysics(rngStream)
    local function u(lo, hi)
        if rngStream and rngStream.floatRange then
            return rngStream:floatRange(lo, hi)
        end
        return lo + math.random() * (hi - lo)
    end
    return {
        turnRateScale = u(0.80, 1.20),
        moveSpeedScale = u(0.92, 1.08),
        windupScale = u(0.85, 1.15),
        hullSeparation = true,
    }
end

local function loadWinterModules(reusedList)
    local function req(modName)
        local mod = require(modName)
        reusedList[#reusedList + 1] = modName
        return mod
    end

    local M = {}
    M.RNG = req("winter.rng")
    M.ArenaCfg = req("winter.arena_cfg")
    M.Spatial = req("winter.spatial")
    M.Run = req("winter.run")
    M.Economy = req("winter.economy")
    M.SnowflakesData = req("winter.snowflakes_data")
    M.Snowflakes = req("winter.snowflakes")
    M.ModifierSnowflakes = req("winter.modifier_wc_snowflakes")
    M.NPCModifiers = req("winter.npc_modifiers")
    M.NPCs = req("winter.npcs")
    M.Progression = req("winter.progression")
    M.BossImmunity = req("winter.boss_immunity")
    M.Trace = req("winter.trace")
    M.Wardrobe = req("winter.wardrobe")
    M.CommonGifts = req("winter.common_gifts")
    M.Combat = req("winter.combat")

    -- Encounter infrastructure
    M.DensityCfg = req("winter.encounters.density_cfg")
    M.Events = req("winter.encounters.events")
    M.Objects = req("winter.encounters.objects")
    M.WorldState = req("winter.encounters.world_state")
    M.Registry = req("winter.encounters.registry")
    M.BossPhase = req("winter.encounters.boss_phase")
    M.EncCommon = req("winter.encounters.common")
    M.Manager = req("winter.encounters.manager")

    -- AI infrastructure
    M.Observer = req("winter.ai.observer")
    M.AIDirector = req("winter.ai.director")
    M.HordeAI = req("winter.ai.horde_ai")
    M.BossAI = req("winter.ai.boss_ai")
    M.PlayerProfiler = req("winter.ai.player_profiler")

    -- Arena & Boss cast driver
    M.Arena = req("winter.arena")
    M.CastDriver = req("winter.bosses.cast_driver")

    -- Real encounters / bosses + motion modifiers (Stage 5B: all 9 normal + 7 regular bosses + final mirror copies)
    M.Trolls = req("winter.encounters.trolls")
    M.Forest = req("winter.encounters.forest")
    M.Bears = req("winter.encounters.bears")
    M.Mechanical = req("winter.encounters.mechanical")
    M.Stone = req("winter.encounters.stone")
    M.Winged = req("winter.encounters.winged")
    M.Walrus = req("winter.encounters.walrus")
    M.Meepo = req("winter.encounters.meepo")
    M.OgreMotion = req("winter.bosses.modifier_wc_ogre_motion")
    M.OgreDuo = req("winter.bosses.ogre_duo")
    M.Treant = req("winter.bosses.treant")
    M.EnigmaMotion = req("winter.bosses.modifier_wc_enigma_motion")
    M.Enigma = req("winter.bosses.enigma")
    M.Razor = req("winter.bosses.razor")
    M.Jakiro = req("winter.bosses.jakiro")
    M.AncientApparition = req("winter.bosses.ancient_apparition")
    M.ElderTitan = req("winter.bosses.elder_titan")
    -- Special phases: Evacuation/Greevils/Old Year, Act II Duels, Act III Mirror Copies
    M.GreevilAI = req("winter.ai.greevil_ai")
    M.OldYear = req("winter.old_year")
    M.Evacuation = req("winter.evacuation")
    M.Duels = req("winter.duels")
    M.MirrorCopies = req("winter.ai.mirror_copies")

    -- Real hero kits (all 7 Stage-4 heroes loaded through real Winter Coop orchestration)
    M.PackCommon = req("winter.pack_common")
    M.Roster = req("winter.roster")
    reusedList[#reusedList + 1] = "winter.mages"      -- loaded by winter.roster
    reusedList[#reusedList + 1] = "winter.support"    -- loaded by winter.roster
    reusedList[#reusedList + 1] = "winter.companions" -- loaded by winter.roster
    reusedList[#reusedList + 1] = "winter.momentum"   -- loaded by winter.roster
    M.IoR7 = req("winter.io_r7")
    M.PudgeJuniorAI = req("winter.ai.pudge_junior_ai")
    M.Second = req("winter.second")
    M.SecondDrow = req("winter.second_drow")
    M.DrowSlideMod = req("winter.modifier_wc_drow_slide")
    M.DrowHypoMod = req("winter.modifier_wc_drow_hypothermia")
    M.SecondPudge = req("winter.second_pudge")
    M.Third = req("winter.third")
    reusedList[#reusedList + 1] = "winter.swordsman"  -- loaded by winter.third
    reusedList[#reusedList + 1] = "winter.hunter"     -- loaded by winter.third
    M.BHPoisons = req("winter.modifier_wc_bh_poisons")
    M.Pack = req("winter.pack")
    reusedList[#reusedList + 1] = "winter.pack_sven"  -- loaded by winter.pack
    M.Gifts = req("winter.gifts")

    return M
end

local function makeUniqueList(list)
    local seen = {}
    local out = {}
    for i = 1, #list do
        local name = list[i]
        if not seen[name] then
            seen[name] = true
            out[#out + 1] = name
        end
    end
    table.sort(out)
    return out
end

function Runtime.create(opts)
    opts = opts or {}
    local root = (opts.repoRoot or detectWorktreeRoot()):gsub("\\", "/"):gsub("/+$", "")
    local addonRoot = prependPackagePath(root)

    local MapNav = require("map_nav")
    local S2Adapter = require("s2_adapter")

    local seed = tonumber(opts.seed) or 42
    local nav = MapNav.new({
        profile = opts.profile or "inner_3840",
        obstacles = opts.obstacles,
    })

    local basePhysics = {
        turnRateScale = 1.0,
        moveSpeedScale = 1.0,
        windupScale = 1.0,
        hullSeparation = true,
    }
    if opts.physics then
        for k, v in pairs(opts.physics) do basePhysics[k] = v end
    end

    local adapter = S2Adapter.new({
        addonRoot = addonRoot,
        mapNav = nav,
        seed = seed,
        subStep = opts.subStep or 0.05,
        physics = basePhysics,
    })
    adapter.install()

    local reusedList = {}
    local M = loadWinterModules(reusedList)
    M.RNG.setSeed(seed)
    M.ArenaCfg.ACTIVE_PROFILE = opts.profile or "inner_3840"

    -- Optional domain randomization applied after RNG is seeded
    local activePhysics = {}
    for k, v in pairs(basePhysics) do activePhysics[k] = v end
    if opts.domainRand then
        local randP = sampleDomainRandPhysics(M.RNG.stream("sim_domain"))
        for k, v in pairs(randP) do activePhysics[k] = v end
        if opts.physics then
            for k, v in pairs(opts.physics) do activePhysics[k] = v end
        end
        adapter.setPhysics(activePhysics)
    end

    -- Initialize real Winter Coop subsystems once (all 9 normal encounters, 7 regular bosses, evacuation, duels, mirror copies)
    M.Combat.init()
    M.Registry.registerDefaults(M.Run)
    M.Trolls.init()
    M.Forest.init()
    M.Bears.init()
    M.Mechanical.init()
    M.Stone.init()
    M.Winged.init()
    M.Walrus.init()
    M.Meepo.init()
    M.OgreDuo.init()
    M.Treant.init()
    M.Enigma.init()
    M.Razor.init()
    M.Jakiro.init()
    M.AncientApparition.init()
    M.ElderTitan.init()
    M.MirrorCopies.init()
    M.Evacuation.init()
    M.OldYear.init()
    M.Evacuation.setHooks({
        onEvacStart = M.OldYear.onEvacuationStart,
        onEvacCleanup = M.OldYear.onEvacuationEnd,
    })
    M.Arena.init()

    local heroLoadouts = resolveHeroLoadouts(opts)
    local giftMode = resolveGiftMode(opts)
    local densityMode = (opts.densityMode == "legacy") and "legacy" or "pkg9"
    local initialAct = M.DensityCfg.getActProfile(opts.act or 1).act

    local self = setmetatable({
        root = root,
        addonRoot = addonRoot,
        nav = nav,
        adapter = adapter,
        modules = M,
        reusedModules = makeUniqueList(reusedList),
        seed = seed,
        densityMode = densityMode,
        act = initialAct,
        peakLiveEnemies = 0,
        evacLiveEnemies = false,
        evacStats = nil,
        domainRand = opts.domainRand == true,
        basePhysics = basePhysics,
        orderCadence = tonumber(opts.orderCadence) or 0.2,
        nextOrderAt = 0,
        teamPreset = opts.teamPreset or "v1_classic",
        heroLoadouts = heroLoadouts,
        giftMode = giftMode,
        releaseRules = (opts.releaseRules == true) or (giftMode == "draft"),
        team = {},
        heroGifts = {},
        runState = nil,
        manager = nil,
        aiDirector = nil,
        bossAI = nil,
        profiler = M.PlayerProfiler.shared,
        encounterId = nil,
        encounterStartedAt = nil,
        heroDeaths = 0,
        enemyKills = 0,
        _listenersWired = false,
        _initedGifts = false,
        _heroHazards = {},
        _lastCastCd = {},
        _timedHazards = {},
    }, Runtime)

    self:_initWorld()
    self:_wireGameListeners()
    self:_spawnHeroes()
    self:_initGiftHooks()

    if opts.scenario then
        self:startEncounter(opts.scenario)
    end

    return self
end

function Runtime:_initWorld()
    local M = self.modules
    self.runState = M.Run.new()
    self.runState.phase = "fight"
    M.Third.B.state = self.runState
    M.Roster.game = self.runState

    self.team = {}
    self.heroGifts = {}

    local manager = M.Manager.new({
        arena = M.Arena,
        combat = M.Combat,
        run = M.Run,
        runState = self.runState,
        team = self.team,
        traceEnabled = false,
    })
    self.manager = manager
    GameRules.WinterEncounters = manager

    -- Activate real AI Director + BossAI
    local aiDir = manager:useAIDirector(true)
    local bossAI = M.BossAI.new()
    aiDir:setBossAI(bossAI)
    self.aiDirector = aiDir
    self.bossAI = bossAI

    manager:bind({
        arena = M.Arena,
        combat = M.Combat,
        run = M.Run,
        runState = self.runState,
        team = self.team,
    })
    if manager.world and manager.world.setDoorPositions then
        manager.world:setDoorPositions(self.nav:getDoorPositions())
    end
    -- Deterministically sort hazards at BOTH objects:getHazards() (consumed by PudgeJuniorAI & bosses)
    -- and world:getSnapshot() (consumed by HordeAI & HeroPolicyBridge) without modifying winter/.
    if manager.objects and type(manager.objects.getHazards) == "function" and not manager.objects._wcSimSortedWrap then
        local origGetHz = manager.objects.getHazards
        manager.objects.getHazards = function(objSelf, ...)
            local hz = origGetHz(objSelf, ...)
            if type(hz) == "table" and #hz > 1 then
                table.sort(hz, function(a, b)
                    return tostring(a and a.id or "") < tostring(b and b.id or "")
                end)
            end
            return hz
        end
        manager.objects._wcSimSortedWrap = true
    end
    if manager.world and type(manager.world.getSnapshot) == "function" and not manager.world._wcSimSortedWrap then
        local origGetSnap = manager.world.getSnapshot
        manager.world.getSnapshot = function(wsSelf, ctx, force)
            local snap = origGetSnap(wsSelf, ctx, force)
            if snap and type(snap.hazards) == "table" and #snap.hazards > 1 then
                table.sort(snap.hazards, function(a, b)
                    return tostring(a and a.id or "") < tostring(b and b.id or "")
                end)
            end
            if snap and type(snap.objects) == "table" and #snap.objects > 1 then
                table.sort(snap.objects, function(a, b)
                    return tostring(a and a.id or "") < tostring(b and b.id or "")
                end)
            end
            return snap
        end
        manager.world._wcSimSortedWrap = true
    end

    -- Ensure encounter & boss registry retains all Stage-4 modules after bind()
    M.Registry.registerDefaults(M.Run)
    M.Registry.register(M.Trolls.buildDefinition())
    M.Registry.register(M.Forest.buildDefinition())
    M.Registry.register(M.Bears.buildDefinition())
    M.Registry.register(M.Mechanical.buildDefinition())
    M.Registry.register(M.Stone.buildDefinition())
    M.Registry.register(M.Winged.buildDefinition())
    M.Registry.register(M.Meepo.buildDefinition())
    M.Registry.register(M.OgreDuo.buildDefinition())
    M.Registry.register(M.Treant.buildDefinition())
    M.Enigma.init()
    M.Razor.init()
    M.Jakiro.init()
    M.AncientApparition.init()
    M.ElderTitan.init()
    M.MirrorCopies.init()

    M.Gifts.mods = self.heroGifts
    M.Progression.buildCampaign(M.RNG.stream("director"))
    M.Economy.reset()
end

function Runtime:_initGiftHooks()
    if self._initedGifts then return end
    self._initedGifts = true
    local M = self.modules
    local mode = GameRules:GetGameModeEntity()
    pcall(M.Roster.init, self.runState)
    -- Deterministically sort Chen's entity-keyed m.flock pairs() iteration inside chen.tick
    -- without editing winter/chen.lua (prevents LuaJIT heap-address formation-slot flips across resets).
    if M.Roster and M.Roster.modules and M.Roster.modules.chen and type(M.Roster.modules.chen.tick) == "function" and not M.Roster._wcSimChenSorted then
        local origChenTick = M.Roster.modules.chen.tick
        local baseEnv = getfenv(origChenTick)
        local origPairs = baseEnv.pairs or pairs
        local activeFlock = nil
        local function sortedEntityPairs(tbl)
            if tbl == activeFlock and tbl ~= nil then
                local keys = {}
                for k in origPairs(tbl) do
                    keys[#keys + 1] = k
                end
                table.sort(keys, function(a, b)
                    local ia = (a and a.entindex) and a:entindex() or 0
                    local ib = (b and b.entindex) and b:entindex() or 0
                    if ia ~= ib then return ia < ib end
                    return tostring(a) < tostring(b)
                end)
                local idx = 0
                return function()
                    idx = idx + 1
                    local k = keys[idx]
                    if k ~= nil then return k, tbl[k] end
                end
            end
            return origPairs(tbl)
        end
        local wrapEnv = setmetatable({ pairs = sortedEntityPairs }, { __index = baseEnv, __newindex = baseEnv })
        setfenv(origChenTick, wrapEnv)
        M.Roster.modules.chen.tick = function(m, e, h, on)
            local prev = activeFlock
            activeFlock = (m and m.flock) or nil
            local ok, r1, r2 = pcall(origChenTick, m, e, h, on)
            activeFlock = prev
            if not ok then error(r1, 0) end
            return r1, r2
        end
        M.Roster._wcSimChenSorted = true
    end
    pcall(M.Third.init, mode, self.runState, self.heroGifts)
    pcall(M.Pack.init, self.team)
    M.Gifts.mods = self.heroGifts
end

function Runtime:_wireGameListeners()
    if self._listenersWired then return end
    self._listenersWired = true
    local M = self.modules
    local mode = GameRules:GetGameModeEntity()

    -- Layer 1 real Boss CC immunity filter + Io Empathy modifier duration split filter
    mode:SetModifierGainedFilter(function(_, ft)
        local allow = M.BossImmunity.filterModifierGained(ft)
        if allow == false then return false end
        for pid = 0, 3 do
            local m = self.heroGifts[pid]
            local modTbl = m and M.Roster.modules and M.Roster.modules[m.kind]
            if modTbl and type(modTbl.filterModifierGained) == "function" then
                local ok, res = pcall(M.Roster.call, m, "filterModifierGained", ft)
                if not ok then
                    local st = self.adapter.getStats()
                    st.runtimeErrors = (st.runtimeErrors or 0) + 1
                elseif res == false then
                    return false
                end
            end
        end
        return true
    end, self)

    -- Real pre-damage Empathy / Roster damage filter (prevents fallback double-split via IoR7.damageFilterInstalled)
    if M.IoR7 then M.IoR7.damageFilterInstalled = true end
    mode:SetDamageFilter(function(_, ft)
        if not ft then return true end
        for pid = 0, 3 do
            local m = self.heroGifts[pid]
            local modTbl = m and M.Roster.modules and M.Roster.modules[m.kind]
            if modTbl and type(modTbl.filterDamage) == "function" then
                local ok, res = pcall(M.Roster.call, m, "filterDamage", ft)
                if not ok then
                    local st = self.adapter.getStats()
                    st.runtimeErrors = (st.runtimeErrors or 0) + 1
                elseif type(res) == "table" and res.allow == false then
                    return false
                end
            end
        end
        return true
    end, self)

    -- Route hero orders to real PlayerProfiler
    mode:SetExecuteOrderFilter(function(_, order)
        if not order then return true end
        local unit = nil
        if order.Units and order.Units["0"] then
            unit = EntIndexToHScript(order.Units["0"])
        elseif order.Units and order.Units[1] then
            unit = EntIndexToHScript(order.Units[1])
        end
        if unit and not unit:IsNull() and unit:IsRealHero() then
            local pid = unit:GetPlayerOwnerID()
            local now = GameRules:GetGameTime()
            local ot = order.OrderType
            local actionKind = "hold_attack"
            local castName = nil
            if ot == DOTA_UNIT_ORDER_CAST_POSITION or ot == DOTA_UNIT_ORDER_CAST_TARGET or ot == DOTA_UNIT_ORDER_CAST_NO_TARGET then
                local ab = EntIndexToHScript(order.AbilityIndex)
                castName = (ab and ab.GetAbilityName and ab:GetAbilityName()) or order.AbilityName
                if castName == "wc_phase" or castName == "puck_phase_shift" or castName == "sven_warcry" or castName == "bounty_hunter_wind_walk" then
                    actionKind = "cast_defensive"
                elseif castName == "wc_anchor" or castName == "wc_sven_storm_bolt" or castName == "sven_storm_bolt" then
                    actionKind = "cast_control"
                else
                    actionKind = "cast_damage"
                end
            elseif ot == DOTA_UNIT_ORDER_MOVE_TO_POSITION then
                actionKind = (unit:GetHealthPercent() < 35) and "retreat_low_hp" or "kite_range"
            elseif ot == DOTA_UNIT_ORDER_ATTACK_TARGET then
                actionKind = unit._isRanged and "kite_range" or "engage_melee"
            end
            self.profiler:recordMatchAction(pid, actionKind, castName, now, {
                heroName = unit:GetUnitName(),
                hpPct = unit:GetHealthPercent(),
                bucket = (self.manager and self.manager:isBossFight()) and "pve_boss" or "pve_normal",
            })
        end
        return true
    end, self)

    -- Feed real combat damage events into WorldState & Observer
    ListenToGameEvent("entity_hurt", function(ev)
        if not ev or not self.manager or not self.manager.world then return end
        local victim = EntIndexToHScript(ev.entindex_killed)
        if not victim or victim:IsNull() then return end
        local attacker = EntIndexToHScript(ev.entindex_attacker)
        local inflictor = EntIndexToHScript(ev.entindex_inflictor)
        local abName = (inflictor and not inflictor:IsNull() and inflictor.GetAbilityName) and inflictor:GetAbilityName() or nil
        local dmg = tonumber(ev.damage) or 0
        if dmg <= 0 then return end
        if victim:IsRealHero() then
            self.manager.world:recordHeroDamage(victim:entindex(), dmg, attacker, abName, victim:GetMaxHealth())
        else
            self.manager.world:recordUnitDamage(victim, dmg, attacker, abName)
        end
    end, nil)

    -- Feed real deaths into Run, WorldState, BossPhase & Encounter lifecycle
    ListenToGameEvent("entity_killed", function(ev)
        if not ev or not self.manager or not self.manager.world then return end
        local victim = EntIndexToHScript(ev.entindex_killed)
        if not victim or victim:IsNull() then return end
        local attacker = EntIndexToHScript(ev.entindex_attacker)
        local now = GameRules:GetGameTime()
        if victim:IsRealHero() then
            local pid = victim:GetPlayerOwnerID()
            if pid ~= nil and pid >= 0 and self.team and self.team[pid] == victim then
                self.heroDeaths = self.heroDeaths + 1
                M.Run.down(self.runState, pid, now)
                if M.CommonGifts and type(M.CommonGifts.onDeath) == "function" then
                    pcall(M.CommonGifts.onDeath, pid, victim)
                end
                if M.NPCs and type(M.NPCs.yaykinOnHeroDeath) == "function" then
                    pcall(M.NPCs.yaykinOnHeroDeath, pid, victim)
                end
                self.manager.world:recordHeroDown(pid, victim, M.Run.hearts(self.runState, pid))
            end
        else
            if victim.winterFoe then
                self.enemyKills = self.enemyKills + 1
            end
            self.manager.world:recordUnitDeath(victim, attacker)
            if victim.boss and self.manager.bosses then
                for _, b in ipairs(self.manager.bosses:getBosses()) do
                    if b.entity == victim and b.alive then
                        b.alive = false
                        if self.manager.events then
                            self.manager.events:emit("boss_died", { bossId = b.id, kind = b.kind, unit = victim, source = attacker })
                        end
                    end
                end
            end
        end
    end, nil)
end

function Runtime:_spawnHeroes()
    local M = self.modules
    local center = M.Arena.center or Vector(0, 0, -128)
    M.Gifts.mods = self.heroGifts
    for _, spec in ipairs(self.heroLoadouts) do
        local pos = GetGroundPosition(Vector(center.x + spec.offset.x, center.y + spec.offset.y, center.z), nil)
        local h = self.adapter.createHero(spec.name, pos, DOTA_TEAM_GOODGUYS, spec.pid)
        h._wcArenaCenter = center
        h:SetGold(M.Economy.CFG.startingGold or 600)

        -- Add base Dota 2 abilities first so real Winter Coop gift swap scripts find them
        for _, pair in ipairs(spec.abilities) do
            local ab = h:AddAbility(pair[1], { level = pair[2] })
            if ab then ab:SetLevel(pair[2]) end
        end

        -- Attach REAL modifier_winter_gifts (all4 legacy vs release-rules draft 0..2)
        local m = h:AddNewModifier(h, nil, "modifier_winter_gifts", {})
        if m then
            m.h = h
            m.kind = spec.kind
            m.limit = 4
            m.on = (self.giftMode == "draft") and { 0, 0, 0, 0 } or { 1, 1, 1, 1 }
            m.arena = M.Arena
            m.state = self.runState
            m.stance = 1
            m.marks = {}
            m.cheeses = nil
            m.clients = 0
            self.heroGifts[spec.pid] = m
            M.Gifts.mods[spec.pid] = m
            M.Gifts.state = self.runState
        end

        if self.giftMode == "all4" then
            -- Legacy Stage 1-3 compatibility: sync all 4 gifts & ensure wc_* abilities exist
            if spec.kind == "juggernaut" or spec.kind == "bounty_hunter" then
                M.Third.sync(m)
            elseif spec.kind == "puck" or spec.kind == "wisp" then
                M.Roster.call(m, "sync", nil)
            elseif spec.kind == "sven" then
                M.Pack.sync(m)
            elseif spec.kind == "drow_ranger" or spec.kind == "pudge" then
                M.Second.sync(m)
            elseif spec.kind == "lich" or spec.kind == "lycan" then
                M.Second.sync(m)
                M.Roster.call(m, "sync", nil)
            elseif spec.kind == "techies" or spec.kind == "primal_beast" then
                M.Pack.sync(m)
                M.Roster.call(m, "sync", nil)
            else
                M.Roster.call(m, "sync", nil)
            end
            for _, wcName in ipairs(spec.wcAbilities or {}) do
                local wa = h:FindAbilityByName(wcName)
                if not wa then wa = h:AddAbility(wcName, { level = 1 }) end
                if wa and wa:GetLevel() <= 0 then wa:SetLevel(1) end
            end
        else
            -- Release-rules draft mode: ZERO unconditional wc_* grants; sync cleanly in {0,0,0,0} base state.
            if m then
                M.Gifts.sync(spec.pid, m)
            end
        end

        self.team[spec.pid] = h
    end
end

function Runtime:reset(opts)
    opts = opts or {}
    local M = self.modules

    if opts.seed ~= nil then
        self.seed = tonumber(opts.seed) or self.seed
    end
    if opts.domainRand ~= nil then
        self.domainRand = opts.domainRand == true
    end
    if opts.orderCadence ~= nil then
        self.orderCadence = tonumber(opts.orderCadence) or self.orderCadence
    end
    if opts.teamPreset ~= nil or opts.heroes ~= nil then
        self.teamPreset = opts.teamPreset or self.teamPreset
        self.heroLoadouts = resolveHeroLoadouts(opts)
    end
    if opts.densityMode ~= nil then
        self.densityMode = (opts.densityMode == "legacy") and "legacy" or "pkg9"
    end
    if opts.act ~= nil then
        self.act = M.DensityCfg.getActProfile(opts.act).act
    end
    if opts.giftMode ~= nil or opts.releaseRules ~= nil then
        self.giftMode = resolveGiftMode({
            giftMode = opts.giftMode ~= nil and opts.giftMode or nil,
            releaseRules = opts.releaseRules ~= nil and opts.releaseRules or self.releaseRules,
        })
        self.releaseRules = (opts.releaseRules == true) or (self.giftMode == "draft")
    end

    -- Cleanly abort active encounter & clear all encounter/boss modules
    if self.manager then
        pcall(self.manager.abort, self.manager, "sim_reset")
    end
    if M.Trolls and M.Trolls.clearAll then pcall(M.Trolls.clearAll) end
    if M.Forest and M.Forest.clearAll then pcall(M.Forest.clearAll) end
    if M.Bears and M.Bears.clearAll then pcall(M.Bears.clearAll) end
    if M.Mechanical and M.Mechanical.clearAll then pcall(M.Mechanical.clearAll, "sim_reset") end
    if M.Stone and M.Stone.clearAll then pcall(M.Stone.clearAll) end
    if M.Winged and M.Winged.clearAll then pcall(M.Winged.clearAll) end
    if M.Meepo and M.Meepo.clearAll then pcall(M.Meepo.clearAll) end
    if M.Meepo and M.Meepo.runtime then M.Meepo.runtime.holeSeq = 0 end
    if M.Trolls and M.Trolls.runtime then M.Trolls.runtime.netSeq = 0 end
    if M.Mechanical and M.Mechanical.runtime then M.Mechanical.runtime.seq = 0 end
    if M.OgreDuo and M.OgreDuo.clearAll then pcall(M.OgreDuo.clearAll) end
    if M.Treant and M.Treant.clearAll then pcall(M.Treant.clearAll) end
    if M.Enigma and M.Enigma.clearAll then pcall(M.Enigma.clearAll) end
    if M.Razor and M.Razor.clearAll then pcall(M.Razor.clearAll) end
    if M.Jakiro and M.Jakiro.clearAll then pcall(M.Jakiro.clearAll) end
    if M.AncientApparition and M.AncientApparition.clearAll then pcall(M.AncientApparition.clearAll) end
    if M.ElderTitan and M.ElderTitan.clearAll then pcall(M.ElderTitan.clearAll) end
    if M.MirrorCopies and M.MirrorCopies.clearAll then pcall(M.MirrorCopies.clearAll) end
    if M.Evacuation and M.Evacuation.cleanup then pcall(M.Evacuation.cleanup, "sim_reset") end
    if M.OldYear and M.OldYear.cleanup then pcall(M.OldYear.cleanup) end
    if M.Duels and M.Duels.stop then pcall(M.Duels.stop, "sim_reset") end
    if M.Combat and M.Combat.clear then pcall(M.Combat.clear) end
    if M.Arena then
        if M.Arena.clear then pcall(M.Arena.clear) end
        M.Arena.combatAllies = {}
    end

    -- Clear Pack/Third/Roster/Io/CommonGifts/Trace/EncCommon stale state & cancel old hero timers
    if M.Roster and M.Roster.call then
        for pid = 0, 3 do
            local m = self.heroGifts[pid]
            if m then
                local modTbl = M.Roster.modules and M.Roster.modules[m.kind]
                if modTbl and type(modTbl.cleanup) == "function" then
                    pcall(M.Roster.call, m, "cleanup")
                end
            end
        end
    end
    if M.EncCommon then
        M.EncCommon._liveParticles = {}
        M.EncCommon._cutUnregistered = {}
        M.EncCommon._sessions = {}
        M.EncCommon._busySeq = 0
    end
    if M.Trace then
        M.Trace.seq = 0
        M.Trace.entities = {}
        M.Trace.particles = {}
        M.Trace.history = {}
        M.Trace.last = nil
    end
    if M.PackCommon then M.PackCommon.epoch = (M.PackCommon.epoch or 0) + 1 end
    if M.Gifts and M.Third and M.Third.J then M.Third.J.wards = {} end
    if M.IoR7 then
        if M.IoR7.clearPortals then M.IoR7.clearPortals() end
        M.IoR7.empathyGuard = false
        M.IoR7.empathyDepth = 0
        M.IoR7.empathyModGuard = false
        M.IoR7.damageFilterInstalled = true
    end
    if M.CommonGifts and M.CommonGifts.reset then pcall(M.CommonGifts.reset) end
    self.evacLiveEnemies = false
    self.evacStats = nil

    -- Reset adapter first (clock -> 10.0, clears units/thinks/projectiles/particles/obstacles/stats, seeds RNG + winter.rng exactly once)
    local nextPhysics = {}
    for k, v in pairs(self.basePhysics) do nextPhysics[k] = v end
    self.adapter.reset(self.seed, nextPhysics)
    -- Compute fresh domain-randomized physics in the exact same RNG order as Runtime.create
    if self.domainRand then
        local randP = sampleDomainRandPhysics(M.RNG.stream("sim_domain"))
        for k, v in pairs(randP) do nextPhysics[k] = v end
    end
    if opts.physics then
        for k, v in pairs(opts.physics) do nextPhysics[k] = v end
    end
    self.adapter.setPhysics(nextPhysics)

    -- Reset Winter Coop AI / Run / Economy / Progression modules
    if self.manager and self.manager.events and self.manager.events.seq ~= nil then
        self.manager.events.seq = 0
    end
    if self.manager and self.manager.objects then
        if self.manager.objects.clear then pcall(self.manager.objects.clear, self.manager.objects) end
        if self.manager.objects.nextId ~= nil then self.manager.objects.nextId = 0 end
        if self.manager.objects.seq ~= nil then self.manager.objects.seq = 0 end
    end
    if M.WorldState and self.manager and self.manager.world then self.manager.world:reset() end
    if self.aiDirector then self.aiDirector:reset() end
    if self.bossAI then self.bossAI:reset() end
    if self.manager and self.manager.hordeAI then self.manager.hordeAI:reset() end
    if self.profiler then self.profiler:reset() end
    if M.Economy then M.Economy.reset() end
    if M.Snowflakes and M.Snowflakes.reset then pcall(M.Snowflakes.reset) end
    if M.NPCs and M.NPCs.reset then pcall(M.NPCs.reset) end

    self.runState = M.Run.new()
    self.runState.phase = "fight"
    self.runState.act = self.act or 1
    M.Third.B.state = self.runState
    M.Roster.game = self.runState
    M.Progression.buildCampaign(M.RNG.stream("director"))

    for k in pairs(self.team) do self.team[k] = nil end
    for k in pairs(self.heroGifts) do self.heroGifts[k] = nil end
    M.Gifts.mods = self.heroGifts
    self._heroHazards = {}
    self._lastCastCd = {}
    self._timedHazards = {}
    self.encounterId = nil
    self.encounterStartedAt = nil
    self.heroDeaths = 0
    self.enemyKills = 0
    self.peakLiveEnemies = 0
    self.nextOrderAt = 0

    M.Arena.init()
    self.manager:bind({
        arena = M.Arena,
        combat = M.Combat,
        run = M.Run,
        runState = self.runState,
        team = self.team,
    })
    M.Registry.registerDefaults(M.Run)
    M.Registry.register(M.Trolls.buildDefinition())
    M.Registry.register(M.Forest.buildDefinition())
    M.Registry.register(M.Bears.buildDefinition())
    M.Registry.register(M.Mechanical.buildDefinition())
    M.Registry.register(M.Stone.buildDefinition())
    M.Registry.register(M.Winged.buildDefinition())
    M.Registry.register(M.Meepo.buildDefinition())
    M.Registry.register(M.OgreDuo.buildDefinition())
    M.Registry.register(M.Treant.buildDefinition())
    M.Enigma.init()
    M.Razor.init()
    M.Jakiro.init()
    M.AncientApparition.init()
    M.ElderTitan.init()
    M.MirrorCopies.init()
    if self.manager.world and self.manager.world.setDoorPositions then
        self.manager.world:setDoorPositions(self.nav:getDoorPositions())
    end
    self:_spawnHeroes()

    if opts.scenario then
        self:startEncounter(opts.scenario)
    end
    return self
end

function Runtime:startEncounter(encId, startOpts)
    startOpts = startOpts or {}
    local canonical = ENCOUNTER_ALIASES[tostring(encId or "trolls")] or tostring(encId)
    local participants = 0
    for _, h in pairs(self.team) do
        if h and not h:IsNull() then participants = participants + 1 end
    end
    participants = math.max(1, participants)
    local now = GameRules:GetGameTime()
    local M = self.modules
    local reqAct = startOpts.act or (self.runState and self.runState.act) or self.act or 1
    local actProf = M.DensityCfg.getActProfile(reqAct)
    self.act = actProf.act
    if startOpts.densityMode ~= nil then
        self.densityMode = (startOpts.densityMode == "legacy") and "legacy" or "pkg9"
    end
    if self.runState then
        self.runState.act = actProf.act
    end
    if M and M.CommonGifts and type(M.CommonGifts.onFightStart) == "function" then
        pcall(M.CommonGifts.onFightStart, self.team)
    end
    local def = M.Registry and M.Registry.get and M.Registry.get(canonical) or nil
    local savedUseAct = nil
    if def and self.densityMode == "legacy" then
        savedUseAct = def.useActDensity
        def.useActDensity = false
    end
    local okStart, state, err = pcall(self.manager.start, self.manager, canonical, participants, now)
    if def and savedUseAct ~= nil then
        def.useActDensity = savedUseAct
    end
    if not okStart then
        error(state, 0)
    end
    assert(state ~= nil, "Failed to start encounter '" .. tostring(canonical) .. "': " .. tostring(err))
    if self.densityMode == "legacy" then
        -- Legacy pre-Package-9 density profile (cap=64, pending=32, overlappingWaves=false) for paired-seed A/B experiments.
        local legacyCap = 64
        state.liveCap = legacyCap
        state.useActDensity = false
        if state.reinforcementPolicy then
            state.reinforcementPolicy.useActDensity = false
            state.reinforcementPolicy.cap = legacyCap
        end
        if self.manager.director and self.manager.director.setLimits then
            self.manager.director:setLimits({ maxTotalEnemies = legacyCap, maxPendingSpawns = 32 })
        end
        if self.manager.world and self.manager.world.setAct then
            self.manager.world:setAct(actProf.act, legacyCap)
        end
        if self.aiDirector and self.aiDirector.cfg then
            self.aiDirector.cfg.overlappingWaves = false
        end
    else
        local pkg9Cap = state.liveCap or actProf.liveCap
        if self.manager.world and self.manager.world.setAct then
            self.manager.world:setAct(actProf.act, pkg9Cap)
        end
        if self.aiDirector and self.aiDirector.cfg then
            self.aiDirector.cfg.overlappingWaves = M.DensityCfg.flags.overlappingWavesEnabled
        end
    end
    self.peakLiveEnemies = 0
    self.encounterId = canonical
    self.encounterStartedAt = now
    self.nextOrderAt = now
    return state
end

-- Register/update hostile hero AoE hazards into real EM.objects with numeric team = DOTA_TEAM_GOODGUYS (2).
-- HordeAI / HordePolicyBridge treat team=2 as hostile (2 ~= 3); HeroBots / HeroPolicyBridge treat them as friendly.
function Runtime:_syncHeroHazards(now)
    local mgr = self.manager
    local objects = mgr and mgr.objects
    if not objects or not objects.registerHazard then return end

    local activeIds = {}
    local changed = false
    local heroTeam = DOTA_TEAM_GOODGUYS or 2

    local function upsertHazard(id, kind, pos, radius, expiresAt, owner, telegraph, severity)
        if not pos or not radius or radius <= 0 then return end
        activeIds[id] = true
        local existing = objects.hazards and objects.hazards[id]
        if existing then
            objects:updateHazard(id, {
                pos = pos,
                radius = radius,
                expiresAt = expiresAt,
                team = heroTeam,
                telegraph = telegraph == true,
                severity = severity or 2,
            })
        else
            objects:registerHazard({
                id = id,
                kind = kind,
                shape = "circle",
                pos = pos,
                radius = radius,
                owner = owner,
                team = heroTeam,
                createdAt = now,
                expiresAt = expiresAt,
                severity = severity or 2,
                telegraph = telegraph == true,
            })
        end
        self._heroHazards[id] = true
        changed = true
    end

    for pid = 0, 3 do
        local h = self.team[pid]
        local m = self.heroGifts[pid]
        if h and (not h.IsNull or not h:IsNull()) and h:IsAlive() then
            local hp = h:GetAbsOrigin()
            local kind = m and m.kind or ""

            -- Detect fresh casts via cooldown transition (covers both ExecuteOrderFromTable and direct CastAbility* calls).
            local castHazardDefs = {
                { name = "wc_sven_storm_bolt", idPrefix = "hero_hz_bolt_", mode = "bolt", radius = 255, dur = 1.2, telegraph = true, severity = 3 },
                { name = "sven_storm_bolt", idPrefix = "hero_hz_bolt_", mode = "bolt", radius = 255, dur = 1.2, telegraph = true, severity = 3 },
                { name = "drow_ranger_wave_of_silence", idPrefix = "hero_hz_gust_", mode = "gust", radius = 240, dur = 1.5, telegraph = true, severity = 2 },
                -- Stage 6B 9 AoE hero hazard definitions (team=2 hostile to HordeAI)
                { name = "wc_snow", idPrefix = "hero_hz_lich_nova_", mode = "cpos", radius = 250, dur = 1.2, telegraph = true, severity = 3 },
                { name = "lich_frost_nova", idPrefix = "hero_hz_lich_nova_", mode = "cpos", radius = 250, dur = 1.2, telegraph = true, severity = 3 },
                { name = "wc_orbit", idPrefix = "hero_hz_lich_cf_", mode = "cpos", radius = 300, dur = 1.8, telegraph = false, severity = 4 },
                { name = "lich_chain_frost", idPrefix = "hero_hz_lich_cf_", mode = "cpos", radius = 300, dur = 1.8, telegraph = false, severity = 4 },
                { name = "wc_techies_suicide", idPrefix = "hero_hz_tech_blast_", mode = "cpos", radius = 400, dur = 1.0, telegraph = true, severity = 4 },
                { name = "techies_suicide", idPrefix = "hero_hz_tech_blast_", mode = "cpos", radius = 400, dur = 1.0, telegraph = true, severity = 4 },
                { name = "wc_techies_sticky_bomb", idPrefix = "hero_hz_tech_bomb_", mode = "cpos", radius = 250, dur = 1.2, telegraph = true, severity = 3 },
                { name = "techies_sticky_bomb", idPrefix = "hero_hz_tech_bomb_", mode = "cpos", radius = 250, dur = 1.2, telegraph = true, severity = 3 },
                { name = "wc_zone", idPrefix = "hero_hz_chrono_", mode = "cpos", radius = 450, dur = 3.5, telegraph = false, severity = 4 },
                { name = "faceless_void_chronosphere", idPrefix = "hero_hz_chrono_", mode = "cpos", radius = 450, dur = 3.5, telegraph = false, severity = 4 },
                { name = "wc_clap", idPrefix = "hero_hz_brew_clap_", mode = "self", radius = 400, dur = 0.9, telegraph = true, severity = 3 },
                { name = "brewmaster_thunder_clap", idPrefix = "hero_hz_brew_clap_", mode = "self", radius = 400, dur = 0.9, telegraph = true, severity = 3 },
                { name = "brewmaster_cinder_brew", idPrefix = "hero_hz_brew_cinder_", mode = "cpos", radius = 400, dur = 2.0, telegraph = true, severity = 2 },
                { name = "wc_airraid", idPrefix = "hero_hz_bat_fb_", mode = "cpos", radius = 400, dur = 1.2, telegraph = true, severity = 3 },
                { name = "batrider_flamebreak", idPrefix = "hero_hz_bat_fb_", mode = "cpos", radius = 400, dur = 1.2, telegraph = true, severity = 3 },
                { name = "batrider_sticky_napalm", idPrefix = "hero_hz_bat_napalm_", mode = "cpos", radius = 375, dur = 1.5, telegraph = true, severity = 2 },
                { name = "silencer_curse_of_the_silent", idPrefix = "hero_hz_sil_curse_", mode = "cpos", radius = 425, dur = 2.5, telegraph = true, severity = 3 },
                { name = "wc_vow", idPrefix = "hero_hz_sil_global_", mode = "self", radius = 700, dur = 1.5, telegraph = true, severity = 4 },
                { name = "silencer_global_silence", idPrefix = "hero_hz_sil_global_", mode = "self", radius = 700, dur = 1.5, telegraph = true, severity = 4 },
                { name = "earth_spirit_boulder_smash", idPrefix = "hero_hz_es_smash_", mode = "cpos", radius = 250, dur = 0.9, telegraph = true, severity = 3 },
                { name = "earth_spirit_rolling_boulder", idPrefix = "hero_hz_es_roll_", mode = "cpos", radius = 180, dur = 0.9, telegraph = true, severity = 3 },
                { name = "wc_rolling", idPrefix = "hero_hz_es_roll_", mode = "cpos", radius = 180, dur = 0.9, telegraph = true, severity = 3 },
                { name = "primal_beast_trample", idPrefix = "hero_hz_trample_", mode = "self", radius = 260, dur = 1.5, telegraph = false, severity = 3 },
                { name = "wc_primal_beast_trample", idPrefix = "hero_hz_trample_", mode = "self", radius = 260, dur = 1.5, telegraph = false, severity = 3 },
                { name = "primal_beast_onslaught", idPrefix = "hero_hz_pb_rush_", mode = "cpos", radius = 220, dur = 1.2, telegraph = true, severity = 4 },
                { name = "wc_momentum", idPrefix = "hero_hz_pb_rush_", mode = "cpos", radius = 220, dur = 1.2, telegraph = true, severity = 4 },
            }
            for ci = 1, #castHazardDefs do
                local def = castHazardDefs[ci]
                local abName = def.name
                local ab = h.FindAbilityByName and h:FindAbilityByName(abName)
                if ab and ab.GetCooldownTimeRemaining then
                    local cdRem = ab:GetCooldownTimeRemaining() or 0
                    local key = tostring(pid) .. ":" .. abName
                    local prevCd = self._lastCastCd[key] or 0
                    self._lastCastCd[key] = cdRem
                    if cdRem > prevCd + 0.5 then
                        local tgt = ab.GetCursorTarget and ab:GetCursorTarget() or nil
                        local cpos = (tgt and not tgt:IsNull() and tgt:GetAbsOrigin()) or (ab.GetCursorPosition and ab:GetCursorPosition()) or hp
                        local hid = def.idPrefix .. tostring(pid)
                        if def.mode == "bolt" then
                            local dx = (cpos.x or hp.x) - hp.x
                            local dy = (cpos.y or hp.y) - hp.y
                            local dist = math.sqrt(dx * dx + dy * dy)
                            local flightDur = math.max(0.25, math.min(1.2, dist / 1000.0))
                            self._timedHazards[hid] = {
                                kind = "wc_sven_storm_bolt",
                                pos = Vector(cpos.x, cpos.y, cpos.z or hp.z),
                                radius = def.radius,
                                expiresAt = now + flightDur,
                                owner = h,
                                telegraph = def.telegraph,
                                severity = def.severity,
                            }
                        elseif def.mode == "gust" then
                            local dx = (cpos.x or hp.x) - hp.x
                            local dy = (cpos.y or hp.y) - hp.y
                            local len = math.sqrt(dx * dx + dy * dy)
                            local nx, ny
                            if len > 1 then
                                nx, ny = dx / len, dy / len
                            else
                                local fwd = h:GetForwardVector()
                                nx, ny = fwd.x or 1, fwd.y or 0
                            end
                            self._timedHazards[hid] = {
                                kind = "drow_ranger_wave_of_silence",
                                pos = Vector(hp.x + nx * 450, hp.y + ny * 450, hp.z),
                                radius = def.radius,
                                expiresAt = now + def.dur,
                                owner = h,
                                telegraph = def.telegraph,
                                severity = def.severity,
                            }
                        elseif def.mode == "self" then
                            self._timedHazards[hid] = {
                                kind = abName,
                                pos = Vector(hp.x, hp.y, hp.z),
                                radius = def.radius,
                                expiresAt = now + def.dur,
                                owner = h,
                                telegraph = def.telegraph,
                                severity = def.severity,
                            }
                        else
                            self._timedHazards[hid] = {
                                kind = abName,
                                pos = Vector(cpos.x or hp.x, cpos.y or hp.y, cpos.z or hp.z),
                                radius = def.radius,
                                expiresAt = now + def.dur,
                                owner = h,
                                telegraph = def.telegraph,
                                severity = def.severity,
                            }
                        end
                    end
                end
            end

            -- 1. Juggernaut Blade Fury / Dash ring (r=260u)
            if kind == "juggernaut" and (h:HasModifier("modifier_wc_dash") or h:HasModifier("modifier_juggernaut_blade_fury")) then
                upsertHazard("hero_hz_dash_" .. tostring(pid), "wc_dash", hp, 260, now + 0.5, h, false, 3)
            end

            -- 2. Puck Illusory Orb (r=225u)
            if kind == "puck" and m and m.orb and not m.orb.cancelled and m.orb.p then
                upsertHazard("hero_hz_orb_" .. tostring(pid), "wc_orb", m.orb.p, 225, m.orb.finish or (now + 0.5), h, false, 2)
            end

            -- 3. Puck Dream Coil (r=375u)
            if kind == "puck" and m and m.coil and not m.coil.cancelled and m.coil.p and (not m.coil.t or now < m.coil.t) then
                upsertHazard("hero_hz_anchor_" .. tostring(pid), "wc_anchor", m.coil.p, 375, m.coil.t or (now + 1.0), h, false, 4)
            end

            -- 4. Drow Backwards Sliding Multishot aim zone (r=260u ahead of Drow while channeling)
            if kind == "drow_ranger" and ((h.wcDrowSlideSession and h.wcDrowSlideSession.active and not h.wcDrowSlideSession.cleaned) or (h:IsChanneling() and h:GetCurrentActiveAbility() and h:GetCurrentActiveAbility():GetAbilityName() == "wc_drow_slide_multishot")) then
                local aim = (h.wcDrowSlideSession and h.wcDrowSlideSession.aimDir) or h:GetForwardVector()
                local zonePos = Vector(hp.x + (aim.x or 1) * 300, hp.y + (aim.y or 0) * 300, hp.z)
                upsertHazard("hero_hz_multishot_" .. tostring(pid), "wc_drow_slide_multishot", zonePos, 260, now + 0.5, h, true, 3)
            end

            -- 5. Drow Gust Ice Wall (r=240u while active; deterministically sorted before ID assignment)
            if kind == "drow_ranger" and m and m.walls then
                local sortedWalls = {}
                for w in pairs(m.walls) do
                    if w and w.active and not w.cleaned and w.cells and #w.cells > 0 then
                        local mid = w.cells[math.max(1, math.floor(#w.cells * 0.5))]
                        if mid then
                            sortedWalls[#sortedWalls + 1] = {
                                mid = mid,
                                x = tonumber(mid.x) or 0,
                                y = tonumber(mid.y) or 0,
                            }
                        end
                    end
                end
                table.sort(sortedWalls, function(a, b)
                    if a.x ~= b.x then return a.x < b.x end
                    return a.y < b.y
                end)
                for wIdx = 1, #sortedWalls do
                    upsertHazard("hero_hz_wall_" .. tostring(pid) .. "_" .. tostring(wIdx), "drow_ranger_wave_of_silence", sortedWalls[wIdx].mid, 240, now + 0.5, h, false, 2)
                end
            end

            -- 6. Pudge Rot aura (r=250u) + stationary gas clouds (r>=380u, 6s)
            if kind == "pudge" then
                if h:HasModifier("modifier_wc_rot_self") or h:HasModifier("modifier_pudge_rot") then
                    upsertHazard("hero_hz_rot_aura_" .. tostring(pid), "pudge_rot", hp, 250, now + 0.5, h, false, 2)
                end
                if m and m.gas then
                    for i = 1, #m.gas do
                        local c = m.gas[i]
                        if c and c.p and (not c.at or now < c.at) then
                            upsertHazard("hero_hz_rot_gas_" .. tostring(pid) .. "_" .. tostring(i), "pudge_rot", c.p, math.max(380, c.r or 380), c.at or (now + 0.5), h, false, 2)
                        end
                    end
                end
            end

            -- 7. Io Big Orbital Spirit (r=150u)
            if kind == "wisp" and h:HasModifier("modifier_wc_bigspirit") then
                upsertHazard("hero_hz_spirit_" .. tostring(pid), "wc_rotate", hp, 150, now + 0.5, h, false, 3)
            end

            -- 8. Lich live Chain Frost bounce zone (r=300u)
            if kind == "lich" and h._lastChainFrostTarget and h._lastChainFrostUntil and now < h._lastChainFrostUntil then
                upsertHazard("hero_hz_lich_cf_live_" .. tostring(pid), "lich_chain_frost", h._lastChainFrostTarget, 300, h._lastChainFrostUntil, h, false, 4)
            end

            -- 9. Techies active proximity mines (up to 4)
            if kind == "techies" and h._activeMines then
                for i = 1, #h._activeMines do
                    local mine = h._activeMines[i]
                    if mine and not mine.expired and mine.pos and now < (mine.expiresAt or 0) then
                        upsertHazard("hero_hz_mine_" .. tostring(pid) .. "_" .. tostring(i), "techies_land_mines", mine.pos, mine.radius or 500, mine.expiresAt, h, now < (mine.armedAt or 0), 3)
                    end
                end
            end

            -- 10. Faceless Void active Chronosphere zone (r=450u)
            if kind == "faceless_void" and h._activeChronoZone and h._activeChronoZone.pos and now < (h._activeChronoZone.expiresAt or 0) then
                upsertHazard("hero_hz_chrono_live_" .. tostring(pid), "faceless_void_chronosphere", h._activeChronoZone.pos, h._activeChronoZone.radius or 450, h._activeChronoZone.expiresAt, h, false, 4)
            end

            -- 11. Batrider active Firefly trail aura (r=200u)
            if kind == "batrider" and (h:HasModifier("modifier_batrider_firefly") or h:HasModifier("modifier_wc_fire")) then
                upsertHazard("hero_hz_firefly_" .. tostring(pid), "batrider_firefly", hp, 200, now + 0.5, h, false, 3)
            end

            -- 12. Earth Spirit active Rolling Boulder impact zone (r=180u)
            if kind == "earth_spirit" and h._lastRollZone and h._lastRollZone.pos and now < (h._lastRollZone.expiresAt or 0) then
                upsertHazard("hero_hz_es_roll_live_" .. tostring(pid), "earth_spirit_rolling_boulder", h._lastRollZone.pos, h._lastRollZone.radius or 180, h._lastRollZone.expiresAt, h, false, 3)
            end

            -- 13. Primal Beast active Trample modifier aura (r=250u)
            if kind == "primal_beast" and h:HasModifier("modifier_primal_beast_trample") then
                upsertHazard("hero_hz_trample_live_" .. tostring(pid), "primal_beast_trample", hp, 250, now + 0.5, h, false, 3)
            end

            -- 14. Templar Assassin active Psionic Traps (up to 4)
            if kind == "templar_assassin" and h._activePsiTraps then
                for i = 1, #h._activePsiTraps do
                    local trap = h._activePsiTraps[i]
                    if trap and not trap.expired and trap.pos and now < (trap.expiresAt or 0) then
                        upsertHazard("hero_hz_psitrap_" .. tostring(pid) .. "_" .. tostring(i), "templar_assassin_psionic_trap", trap.pos, trap.radius or 400, trap.expiresAt, h, now < (trap.armedAt or 0), 3)
                    end
                end
            end
        end
    end

    -- Emit active timed cast hazards in deterministic sorted key order
    local timedIds = {}
    for hid in pairs(self._timedHazards) do timedIds[#timedIds + 1] = hid end
    table.sort(timedIds)
    for i = 1, #timedIds do
        local hid = timedIds[i]
        local spec = self._timedHazards[hid]
        if not spec or now >= spec.expiresAt or not spec.owner or spec.owner:IsNull() then
            self._timedHazards[hid] = nil
        else
            upsertHazard(hid, spec.kind, spec.pos, spec.radius, spec.expiresAt, spec.owner, spec.telegraph, spec.severity)
        end
    end

    -- Remove stale hero hazards cleanly in deterministic sorted key order
    local staleIds = {}
    for hid in pairs(self._heroHazards) do
        if not activeIds[hid] then staleIds[#staleIds + 1] = hid end
    end
    table.sort(staleIds)
    for i = 1, #staleIds do
        local hid = staleIds[i]
        self._heroHazards[hid] = nil
        objects:removeHazard(hid, "hero_hazard_ended")
        changed = true
    end

    if changed and mgr.world and mgr.world.invalidate then
        mgr.world:invalidate()
    end
end

function Runtime:tick(dt)
    local stepDt = tonumber(dt) or 0.1
    local now = self.adapter.step(stepDt)
    local M = self.modules

    if M.Combat and M.Combat.tick then
        pcall(M.Combat.tick, self.team, now)
    end

    if self.manager and self.manager:getState() and self.manager:getState().active then
        self.manager:update(now)
        self:_syncHeroHazards(now)
        local shouldOrder = now >= (self.nextOrderAt - 1e-6)
        if shouldOrder then
            self.nextOrderAt = now + self.orderCadence
        end
        self.manager:stepEnemies(self.team, shouldOrder)
    else
        self:_syncHeroHazards(now)
    end

    local foes = self.modules.Arena and self.modules.Arena.foes or {}
    local curLive = 0
    for i = 1, #foes do
        local u = foes[i]
        if u and not u:IsNull() and u:IsAlive() then
            curLive = curLive + 1
        end
    end
    if curLive > (self.peakLiveEnemies or 0) then
        self.peakLiveEnemies = curLive
    end

    return now
end

function Runtime:startEvacuation(opts)
    local M = self.modules
    if not M.Evacuation then return nil end
    local cfg = type(opts) == "table" and opts or {}
    local now = GameRules:GetGameTime()
    local center = M.Arena.center or Vector(0, 0, -128)
    local liveMode = (cfg.liveEnemies == true)
    local w = self.manager and self.manager.world or nil
    local baseSpawned = ((w and w.primarySpawned) or 0) + ((w and w.summonedSpawned) or 0)
    local baseDmg = (self.adapter.getStats and (self.adapter.getStats().damageDealt or 0)) or 0
    if not liveMode and self.manager and self.manager.cancelReinforcements then
        pcall(self.manager.cancelReinforcements, self.manager)
    end
    self.runState.returning = true
    local ok, res = pcall(M.Evacuation.start, {
        center = center,
        now = now,
        director = self.manager and self.manager.getController and self.manager:getController() or self.aiDirector,
        world = self.manager and self.manager.getWorldSnapshot and self.manager:getWorldSnapshot(false) or nil,
        team = self.team,
        runState = self.runState,
        runModule = M.Run,
    })
    if not ok then
        self.evacLiveEnemies = false
        self.evacStats = nil
        self.runState.returning = false
        print("[WC][Runtime] Evacuation.start error: " .. tostring(res))
        return nil
    end
    self.evacLiveEnemies = liveMode
    for pid = 0, 3 do
        local h = self.team and self.team[pid]
        if h and not h:IsNull() then h._wcLastEvacCastAt = nil end
    end
    self.evacStats = {
        mode = liveMode and "r8_live" or "legacy",
        startedAt = now,
        baseSpawned = baseSpawned,
        baseDamageDealt = baseDmg,
        spawnsDuringEvac = 0,
        damageDealtDuringEvac = 0,
        combatSteps = 0,
        liveEnemyTicks = 0,
        peakLiveEnemies = 0,
        latchTicks = 0,
        allyRescueOrders = 0,
        selfRescueOrders = 0,
        evacAbilityCasts = 0,
        evacItemCasts = 0,
        oldYearDeliveries = 0,
        allSafeDetached = false,
        abortedReason = nil,
    }
    return res
end

local EVAC_MOBILITY_POS_ABILITIES = {
    "wc_orb", "puck_illusory_orb", "wc_dash", "wc_lycan_pounce",
    "wc_rolling", "earth_spirit_rolling_boulder", "faceless_void_time_walk", "wc_momentum",
}
local EVAC_DEFENSIVE_NOTARGET_ABILITIES = {
    "sven_warcry", "juggernaut_blade_fury", "bounty_hunter_wind_walk", "templar_assassin_refraction",
}
local EVAC_ALLY_SAVE_ABILITIES = {
    "lich_frost_shield", "wisp_tether",
}

local function clampPosNav(nav, x, y, z)
    if nav and nav.clampWalkable then
        local cx, cy = nav:clampWalkable(x, y)
        return Vector(cx or x, cy or y, z or 0)
    end
    return Vector(x, y, z or 0)
end

local function execGuardedCast(h, ab, castKind, targetOrPos)
    local prevCd = (ab.GetCooldownTimeRemaining and ab:GetCooldownTimeRemaining()) or 0
    local ok
    if castKind == "notarget" then
        ok = pcall(h.CastAbilityNoTarget, h, ab, -1)
    elseif castKind == "target" then
        ok = pcall(h.CastAbilityOnTarget, h, targetOrPos, ab, -1)
    elseif castKind == "pos" then
        ok = pcall(h.CastAbilityOnPosition, h, targetOrPos, ab, -1)
    end
    if not ok then return false end
    local postCd = (ab.GetCooldownTimeRemaining and ab:GetCooldownTimeRemaining()) or 0
    local stillCastable = (ab.IsFullyCastable and ab:IsFullyCastable()) == true
    return (postCd > prevCd + 0.05) or (not stillCastable)
end

local function tryEvacAbilityOrItem(h, nav, roomPos, distToRoom, isDragged, nearbyHostiles, team, now, evacStats)
    if (h._wcLastEvacCastAt or -99) > (now - 1.0) then return false end
    if (h.IsStunned and h:IsStunned()) or (h.IsChanneling and h:IsChanneling()) then return false end
    local hp = h:GetAbsOrigin()
    local hpPct = (h.GetHealthPercent and h:GetHealthPercent()) or 100
    local dx, dy = roomPos.x - hp.x, roomPos.y - hp.y
    local dlen = math.sqrt(dx * dx + dy * dy)
    local dirX, dirY = (dlen > 1) and (dx / dlen) or 0, (dlen > 1) and (dy / dlen) or 0

    -- 1. Active items (meaningful use only, respecting mute)
    local isMuted = (h.IsMuted and h:IsMuted()) == true
    if not isMuted and h.GetItemInSlot then
        for s = 0, 5 do
            local it = h:GetItemInSlot(s)
            if it and not it:IsNull() and it.IsFullyCastable and it:IsFullyCastable()
                and (not it.IsHidden or not it:IsHidden())
                and (it.IsActivated == nil or it:IsActivated() == true) then
                local nm = it.GetAbilityName and it:GetAbilityName() or ""
                if nm == "item_phase_boots" and distToRoom > 350 and not isDragged then
                    if execGuardedCast(h, it, "notarget") then
                        h._wcLastEvacCastAt = now
                        if evacStats then evacStats.evacItemCasts = evacStats.evacItemCasts + 1 end
                        return true
                    end
                elseif nm == "item_glimmer_cape" and (nearbyHostiles >= 2 or hpPct < 65) then
                    if execGuardedCast(h, it, "target", h) then
                        h._wcLastEvacCastAt = now
                        if evacStats then evacStats.evacItemCasts = evacStats.evacItemCasts + 1 end
                        return true
                    end
                elseif (nm == "item_blade_mail" or nm == "item_black_king_bar") and (nearbyHostiles >= 2 or hpPct < 65) then
                    if execGuardedCast(h, it, "notarget") then
                        h._wcLastEvacCastAt = now
                        if evacStats then evacStats.evacItemCasts = evacStats.evacItemCasts + 1 end
                        return true
                    end
                elseif nm == "item_shivas_guard" and nearbyHostiles >= 3 then
                    if execGuardedCast(h, it, "notarget") then
                        h._wcLastEvacCastAt = now
                        if evacStats then evacStats.evacItemCasts = evacStats.evacItemCasts + 1 end
                        return true
                    end
                elseif (nm == "item_blink" or nm == "item_swift_blink" or nm == "item_overwhelming_blink" or nm == "item_arcane_blink") and distToRoom > 550 and not isDragged and dlen > 1 then
                    local step = math.min(1100, dlen)
                    local dst = clampPosNav(nav, hp.x + dirX * step, hp.y + dirY * step, hp.z or 0)
                    if execGuardedCast(h, it, "pos", dst) then
                        h._wcLastEvacCastAt = now
                        if evacStats then evacStats.evacItemCasts = evacStats.evacItemCasts + 1 end
                        return true
                    end
                elseif (nm == "item_force_staff" or nm == "item_hurricane_pike") and distToRoom > 450 and not isDragged and dlen > 1 then
                    local fwd = h.GetForwardVector and h:GetForwardVector() or nil
                    local flen = fwd and math.sqrt((fwd.x or 0) ^ 2 + (fwd.y or 0) ^ 2) or 0
                    local aligned = flen > 1e-4 and (((fwd.x / flen) * dirX + (fwd.y / flen) * dirY) > 0.7)
                    if aligned and execGuardedCast(h, it, "target", h) then
                        h._wcLastEvacCastAt = now
                        if evacStats then evacStats.evacItemCasts = evacStats.evacItemCasts + 1 end
                        return true
                    end
                end
            end
        end
    end

    -- 2. Abilities (respecting silence, hidden, activated)
    local isSilenced = (h.IsSilenced and h:IsSilenced()) == true
    if not isSilenced and h.FindAbilityByName and team then
        for _, aname in ipairs(EVAC_ALLY_SAVE_ABILITIES) do
            local ab = h:FindAbilityByName(aname)
            if ab and not ab:IsNull() and ab.IsFullyCastable and ab:IsFullyCastable()
                and (not ab.IsHidden or not ab:IsHidden())
                and (ab.IsActivated == nil or ab:IsActivated() == true) then
                for pid = 0, 3 do
                    local ally = team[pid]
                    if ally and ally ~= h and not ally:IsNull() and ally:IsAlive() then
                        local ap = ally:GetAbsOrigin()
                        local ad = math.sqrt((ap.x - hp.x) ^ 2 + (ap.y - hp.y) ^ 2)
                        local allyDragged = ally:HasModifier("modifier_wc_greevil_drag")
                        -- Avoid pulling Io north into Old Year onto a dragged ally; Frost Shield is always safe
                        local safeForCast = (aname ~= "wisp_tether") or (not allyDragged)
                        local allyNeed = allyDragged or ((ally.GetHealthPercent and ally:GetHealthPercent() or 100) < 70)
                        if safeForCast and allyNeed and ad <= 900 then
                            if execGuardedCast(h, ab, "target", ally) then
                                h._wcLastEvacCastAt = now
                                if evacStats then evacStats.evacAbilityCasts = evacStats.evacAbilityCasts + 1 end
                                return true
                            end
                        end
                    end
                end
            end
        end

        -- 2b. Pudge Hook ally rescue (pull lagging or dragged ally toward safe room when Pudge is closer to safety)
        for _, hname in ipairs({ "wc_reverse_hook", "pudge_meat_hook" }) do
            local hab = h:FindAbilityByName(hname)
            if hab and not hab:IsNull() and hab.IsFullyCastable and hab:IsFullyCastable()
                and (not hab.IsHidden or not hab:IsHidden())
                and (hab.IsActivated == nil or hab:IsActivated() == true) then
                for pid = 0, 3 do
                    local ally = team[pid]
                    if ally and ally ~= h and not ally:IsNull() and ally:IsAlive() then
                        local ap = ally:GetAbsOrigin()
                        local allyDistRoom = math.sqrt((roomPos.x - ap.x) ^ 2 + (roomPos.y - ap.y) ^ 2)
                        local ad = math.sqrt((ap.x - hp.x) ^ 2 + (ap.y - hp.y) ^ 2)
                        if allyDistRoom > distToRoom + 260 and ad >= 260 and ad <= 1150 then
                            if execGuardedCast(h, hab, "pos", Vector(ap.x, ap.y, ap.z or 0)) then
                                h._wcLastEvacCastAt = now
                                if evacStats then evacStats.evacAbilityCasts = evacStats.evacAbilityCasts + 1 end
                                return true
                            end
                        end
                    end
                end
            end
        end

        -- 3. Defensive self-buffs under pressure (Sven Warcry, Jugg Blade Fury, BH Wind Walk, TA Refraction)
        if nearbyHostiles >= 1 or hpPct < 75 or isDragged then
            for _, aname in ipairs(EVAC_DEFENSIVE_NOTARGET_ABILITIES) do
                local ab = h:FindAbilityByName(aname)
                if ab and not ab:IsNull() and ab.IsFullyCastable and ab:IsFullyCastable()
                    and (not ab.IsHidden or not ab:IsHidden())
                    and (ab.IsActivated == nil or ab:IsActivated() == true) then
                    if execGuardedCast(h, ab, "notarget") then
                        h._wcLastEvacCastAt = now
                        if evacStats then evacStats.evacAbilityCasts = evacStats.evacAbilityCasts + 1 end
                        return true
                    end
                end
            end
        end

        -- 4. Positional mobility toward safe room when sprinting
        if distToRoom > 550 and not isDragged and dlen > 1 then
            for _, aname in ipairs(EVAC_MOBILITY_POS_ABILITIES) do
                local ab = h:FindAbilityByName(aname)
                if ab and not ab:IsNull() and ab.IsFullyCastable and ab:IsFullyCastable()
                    and (not ab.IsHidden or not ab:IsHidden())
                    and (ab.IsActivated == nil or ab:IsActivated() == true) then
                    local step = math.min(800, dlen)
                    local dst = clampPosNav(nav, hp.x + dirX * step, hp.y + dirY * step, hp.z or 0)
                    if execGuardedCast(h, ab, "pos", dst) then
                        h._wcLastEvacCastAt = now
                        if evacStats then evacStats.evacAbilityCasts = evacStats.evacAbilityCasts + 1 end
                        return true
                    end
                end
            end
        end
    end
    return false
end

function Runtime:getEvacuationStats()
    return self.evacStats
end

function Runtime:tickEvacuation(dt)
    local stepDt = tonumber(dt) or 0.1
    local M = self.modules
    local now = self.adapter.step(stepDt)
    local evac = M.Evacuation
    if not evac then return true, now end

    -- R8-T1 (ACT1-SIM-01): in live-enemy evacuation mode, keep regular combat & spawns active
    if self.evacLiveEnemies then
        if M.Combat and M.Combat.tick then
            pcall(M.Combat.tick, self.team, now)
        end
        if self.manager and self.manager:getState() and self.manager:getState().active then
            self.manager:update(now)
            self:_syncHeroHazards(now)
            local shouldOrder = now >= (self.nextOrderAt - 1e-6)
            if shouldOrder then
                self.nextOrderAt = now + self.orderCadence
            end
            self.manager:stepEnemies(self.team, shouldOrder)
        else
            self:_syncHeroHazards(now)
        end
        local foes = M.Arena and M.Arena.foes or {}
        local curLive = 0
        for i = 1, #foes do
            local u = foes[i]
            if u and not u:IsNull() and u:IsAlive() then curLive = curLive + 1 end
        end
        if curLive > (self.peakLiveEnemies or 0) then
            self.peakLiveEnemies = curLive
        end
        if self.evacStats then
            self.evacStats.combatSteps = self.evacStats.combatSteps + 1
            if curLive > 0 then
                self.evacStats.liveEnemyTicks = self.evacStats.liveEnemyTicks + 1
            end
            if curLive > (self.evacStats.peakLiveEnemies or 0) then
                self.evacStats.peakLiveEnemies = curLive
            end
            local w = self.manager and self.manager.world or nil
            local curSpawned = ((w and w.primarySpawned) or 0) + ((w and w.summonedSpawned) or 0)
            self.evacStats.spawnsDuringEvac = math.max(0, curSpawned - (self.evacStats.baseSpawned or 0))
            local curDmg = (self.adapter.getStats and (self.adapter.getStats().damageDealt or 0)) or 0
            self.evacStats.damageDealtDuringEvac = math.max(0, curDmg - (self.evacStats.baseDamageDealt or 0))
        end
    end

    -- Guide alive heroes: self-rescue or peel latched Greevils in 1 hit (wc_evacuation.lua leaves hero attack free!),
    -- otherwise sprint to the active safe room (with density-capped clamped avoidance in R8 live mode).
    local safeRoom = evac.state and evac.state.safeRoom or nil
    local rawRoomPos = (safeRoom and safeRoom.pos) or { x = 0, y = -4430, z = 0 }
    local roomRadius = (safeRoom and safeRoom.radius) or 540
    local roomPos = Vector(rawRoomPos.x or 0, rawRoomPos.y or 0, rawRoomPos.z or 0)
    local greevils = (evac.state and evac.state.greevils) or {}
    local foes = self.evacLiveEnemies and (M.Arena and M.Arena.foes or {}) or nil
    for pid = 0, 3 do
        local h = self.team and self.team[pid]
        if h and not h:IsNull() and h:IsAlive() then
            local hp = h:GetAbsOrigin()
            local distToRoom = math.sqrt((roomPos.x - hp.x) ^ 2 + (roomPos.y - hp.y) ^ 2)
            local isDragged = h:HasModifier("modifier_wc_greevil_drag")
            if isDragged and self.evacStats then
                self.evacStats.latchTicks = self.evacStats.latchTicks + 1
            end
            local latchedTarget = nil
            local rescuingAlly = false
            local canPeel = isDragged or distToRoom > 460 or (self.evacLiveEnemies and h._isRanged)
            if canPeel then
                local atkRange = (h.Script_GetAttackRange and h:Script_GetAttackRange()) or (h._isRanged and 450 or 150)
                local peelRange
                if isDragged then
                    peelRange = 240
                elseif h._isRanged then
                    peelRange = math.max(380, atkRange)
                else
                    peelRange = self.evacLiveEnemies and (atkRange + 80) or 220
                end
                local bestD = peelRange
                for _, rec in ipairs(greevils) do
                    if rec and rec.state == "latched" and rec.unit and not rec.unit:IsNull() and rec.unit:IsAlive() then
                        local gp = rec.unit:GetAbsOrigin()
                        local d = math.sqrt((gp.x - hp.x) ^ 2 + (gp.y - hp.y) ^ 2)
                        if d < bestD then
                            bestD = d
                            latchedTarget = rec.unit
                            rescuingAlly = (rec.latchedHero ~= h)
                        end
                    end
                end
            end
            if latchedTarget then
                if self.evacStats then
                    if rescuingAlly then
                        self.evacStats.allyRescueOrders = self.evacStats.allyRescueOrders + 1
                    else
                        self.evacStats.selfRescueOrders = self.evacStats.selfRescueOrders + 1
                    end
                end
                h:MoveToTargetToAttack(latchedTarget)
            elseif distToRoom > 140 then
                local moveTarget = roomPos
                local nearbyHostiles = 0
                if self.evacLiveEnemies and foes and #foes > 0 then
                    -- Density-scaled (un-normalized, capped) repulsion from hostile enemies, clamped to walkable nav
                    local dx, dy = roomPos.x - hp.x, roomPos.y - hp.y
                    local dlen = math.sqrt(dx * dx + dy * dy)
                    if dlen > 1 then
                        dx, dy = dx / dlen, dy / dlen
                        local rx, ry = 0, 0
                        for i = 1, #foes do
                            local u = foes[i]
                            if u and not u:IsNull() and u:IsAlive()
                                and (not u.GetTeamNumber or u:GetTeamNumber() == DOTA_TEAM_BADGUYS)
                                and not u.wcTamed then
                                local up = u:GetAbsOrigin()
                                local ex, ey = hp.x - up.x, hp.y - up.y
                                local ed = math.sqrt(ex * ex + ey * ey)
                                if ed < 420 then nearbyHostiles = nearbyHostiles + 1 end
                                if ed > 1 and ed < 300 then
                                    local w = ((300 - ed) / 300) * 0.12
                                    rx = rx + (ex / ed) * w
                                    ry = ry + (ey / ed) * w
                                end
                            end
                        end
                        local rlen = math.sqrt(rx * rx + ry * ry)
                        if rlen > 0.05 then
                            local cap = math.min(0.45, rlen)
                            local nx = dx + (rx / rlen) * cap
                            local ny = dy + (ry / rlen) * cap
                            local nlen = math.sqrt(nx * nx + ny * ny)
                            if nlen > 1e-4 then
                                local stepDist = math.min(550, distToRoom)
                                local cand = Vector(hp.x + (nx / nlen) * stepDist, hp.y + (ny / nlen) * stepDist, hp.z or 0)
                                if self.nav and self.nav.clampWalkable then
                                    local cx, cy = self.nav:clampWalkable(cand.x, cand.y)
                                    cand = Vector(cx or cand.x, cy or cand.y, cand.z)
                                end
                                moveTarget = cand
                            end
                        end
                    end
                end
                local didCast = false
                if self.evacLiveEnemies then
                    didCast = tryEvacAbilityOrItem(h, self.nav, roomPos, distToRoom, isDragged, nearbyHostiles, self.team, now, self.evacStats)
                end
                if not didCast then
                    h:MoveToPosition(moveTarget)
                end
            else
                h:Stop()
            end
        end
    end

    if M.OldYear and M.OldYear.tick then
        pcall(M.OldYear.tick, now)
    end
    -- Process 4s revives during evacuation: Old Year deliveries revive at h.deathPlace (safe room),
    -- while regular-enemy deaths revive on-spot; clear h.deathPlace on respawn to avoid stale teleports.
    if self.runState and self.runState.waiting then
        for pid = 0, 3 do
            local waitAt = self.runState.waiting[pid]
            if waitAt and now >= waitAt then
                local h = self.team and self.team[pid]
                if h and not h:IsNull() and not h:IsAlive() then
                    local dst = h.deathPlace or (self.evacLiveEnemies and h:GetAbsOrigin() or roomPos)
                    h.deathPlace = nil
                    h:RespawnHero(false, false)
                    FindClearSpaceForUnit(h, dst, true)
                    M.Run.up(self.runState, pid)
                else
                    if h and not h:IsNull() then h.deathPlace = nil end
                    M.Run.up(self.runState, pid)
                end
            end
        end
    end
    local okT, allSafe = pcall(evac.tick, self.team, self.runState, M.Run, now)
    if not okT then
        if self.evacStats then
            self.evacStats.abortedReason = "evac_tick_error"
            self.evacStats.finishedAt = now
        end
        self.evacLiveEnemies = false
        self.runState.returning = false
        pcall(evac.cleanup, "error")
        if self.manager and self.manager:getState() and self.manager:getState().active then
            pcall(self.manager.finish, self.manager, "evac_error")
        end
        print("[WC][Runtime] Evacuation.tick error: " .. tostring(allSafe))
        return true, now
    end
    if allSafe then
        if self.evacStats then
            local allDetachedAndInside = true
            for pid = 0, 3 do
                local h = self.team and self.team[pid]
                if h and not h:IsNull() and h:IsAlive() then
                    local hk = (h.entindex and h:entindex()) or h.id or tostring(h)
                    local aiLatched = (evac.state and evac.state.ai and evac.state.ai.getLatchedCount and evac.state.ai:getLatchedCount(hk)) or 0
                    local recLatched = false
                    for _, rec in ipairs(greevils) do
                        if rec and rec.state == "latched" and rec.latchedHero == h then
                            recLatched = true
                            break
                        end
                    end
                    local hp = h:GetAbsOrigin()
                    local distR = math.sqrt((roomPos.x - hp.x) ^ 2 + (roomPos.y - hp.y) ^ 2)
                    if h:HasModifier("modifier_wc_greevil_drag") or aiLatched > 0 or recLatched or distR > (roomRadius + 16) then
                        allDetachedAndInside = false
                        break
                    end
                end
            end
            self.evacStats.allSafeDetached = allDetachedAndInside
            self.evacStats.oldYearDeliveries = (evac.state and evac.state.deliveries) or 0
            self.evacStats.finishedAt = now
        end
        self.evacLiveEnemies = false
        self.runState.returning = false
        pcall(evac.cleanup, "cleared")
        if self.manager and self.manager:getState() and self.manager:getState().active then
            pcall(self.manager.finish, self.manager, "evac_cleared")
        end
        return true, now
    end
    return false, now
end

function Runtime:startDuels()
    local M = self.modules
    if not M.Duels then return false end
    local now = GameRules:GetGameTime()
    local center = M.Arena.center or Vector(0, 0, -128)
    local ok, res = pcall(M.Duels.start, self.team, now, center)
    if not ok then
        print("[WC][Runtime] Duels.start error: " .. tostring(res))
        return false
    end
    self.runState.tournament = true
    return res ~= false
end

function Runtime:tickDuels(dt)
    local stepDt = tonumber(dt) or 0.1
    local M = self.modules
    local now = self.adapter.step(stepDt)
    local Duels = M.Duels
    if not Duels or not Duels.state or not Duels.state.active then
        self.runState.tournament = false
        return true, now
    end
    -- Active duelists attack their current round opponent cleanly (using real Duels.state.activePairs / rounds[round]!)
    local pairsList = nil
    if type(Duels.state.activePairs) == "table" and #Duels.state.activePairs > 0 then
        pairsList = Duels.state.activePairs
    elseif type(Duels.state.rounds) == "table" and Duels.state.round then
        pairsList = Duels.state.rounds[Duels.state.round]
    end
    if pairsList then
        for _, pair in ipairs(pairsList) do
            local idA = pair.a or pair[1]
            local idB = pair.b or pair[2]
            local hA = (idA ~= nil) and self.team and self.team[idA] or nil
            local hB = (idB ~= nil) and self.team and self.team[idB] or nil
            if hA and hB and not hA:IsNull() and not hB:IsNull() and hA:IsAlive() and hB:IsAlive() then
                hA:MoveToTargetToAttack(hB)
                hB:MoveToTargetToAttack(hA)
            end
        end
    end
    local okT, done = pcall(Duels.tick, self.team, now)
    if not okT then
        print("[WC][Runtime] Duels.tick error: " .. tostring(done))
        self.runState.tournament = false
        return true, now
    end
    if done then
        self.runState.tournament = false
        return true, now
    end
    return false, now
end

function Runtime:getWorldSnapshot(force)
    if not self.manager then return nil end
    return self.manager:getWorldSnapshot(force == true)
end

function Runtime:getReusedModules()
    local out = {}
    for i = 1, #self.reusedModules do
        out[i] = self.reusedModules[i]
    end
    return out
end

function Runtime:getDensityTelemetry()
    local M = self.modules
    local w = self.manager and self.manager.world or nil
    local st = self.manager and self.manager:getState() or nil
    local act = (w and w.act) or (st and st.act) or self.act or 1
    local prof = M.DensityCfg.getActProfile(act)
    local foes = M.Arena and M.Arena.foes or {}
    local live = 0
    for i = 1, #foes do
        local u = foes[i]
        if u and not u:IsNull() and u:IsAlive() then live = live + 1 end
    end
    if live > (self.peakLiveEnemies or 0) then self.peakLiveEnemies = live end
    local rejCopy = {}
    if w and type(w.spawnRejections) == "table" then
        for k, v in pairs(w.spawnRejections) do rejCopy[tostring(k)] = v end
    end
    local limits = self.manager and self.manager.director and self.manager.director.limits or {}
    return {
        densityMode = self.densityMode or "pkg9",
        act = act,
        actProfile = {
            totalPrimaryMin = prof.totalPrimaryMin,
            totalPrimaryMax = prof.totalPrimaryMax,
            totalPrimaryTarget = prof.totalPrimaryTarget,
            waveSizeMin = prof.waveSizeMin,
            waveSizeMax = prof.waveSizeMax,
            waveSizeTarget = prof.waveSizeTarget,
            liveCap = prof.liveCap,
            maxPendingSpawns = prof.maxPendingSpawns,
        },
        liveEnemies = live,
        peakLiveEnemies = self.peakLiveEnemies or live,
        pendingSpawns = #(M.Arena and M.Arena.pending or {}),
        primarySpawned = (w and w.primarySpawned) or 0,
        summonedSpawned = (w and w.summonedSpawned) or 0,
        liveCap = (w and w.liveCap) or (st and st.liveCap) or limits.maxTotalEnemies or prof.liveCap,
        maxPendingSpawns = limits.maxPendingSpawns or prof.maxPendingSpawns or M.DensityCfg.maxPendingSpawns,
        spawnRejections = rejCopy,
        overlappingWaves = self.aiDirector and self.aiDirector.cfg and (self.aiDirector.cfg.overlappingWaves == true) or false,
    }
end

function Runtime:getHeroTelemetry(pid)
    local h = self.team and self.team[pid]
    if not h or h:IsNull() then return nil end
    local M = self.modules
    local p = h:GetAbsOrigin()
    local items = {}
    if h.GetItemInSlot then
        for s = 0, 16 do
            local it = h:GetItemInSlot(s)
            if it and not it:IsNull() then
                items[#items + 1] = {
                    slot = s,
                    name = it.GetAbilityName and it:GetAbilityName() or tostring(it._name or ""),
                    charges = it.GetCurrentCharges and it:GetCurrentCharges() or 0,
                    cd = it.GetCooldownTimeRemaining and it:GetCooldownTimeRemaining() or 0,
                }
            end
        end
    end
    local abilities = {}
    if h.GetAbilityCount and h.GetAbilityByIndex then
        local cnt = h:GetAbilityCount()
        for i = 0, cnt - 1 do
            local ab = h:GetAbilityByIndex(i)
            if ab and not ab:IsNull() then
                local hidden = ab.IsHidden and ab:IsHidden() == true
                if not hidden then
                    abilities[#abilities + 1] = {
                        name = ab.GetAbilityName and ab:GetAbilityName() or "",
                        level = ab.GetLevel and ab:GetLevel() or 0,
                        cd = ab.GetCooldownTimeRemaining and ab:GetCooldownTimeRemaining() or 0,
                        activated = (ab.IsActivated == nil) or (ab:IsActivated() == true),
                        ready = (ab.IsFullyCastable and ab:IsFullyCastable() == true) or false,
                    }
                end
            end
        end
    end
    local mg = self.heroGifts and self.heroGifts[pid]
    local personalGifts = {}
    if mg and type(mg.on) == "table" then
        for i = 1, 4 do
            if mg.on[i] == 1 then personalGifts[#personalGifts + 1] = i end
        end
    end
    local commonGifts = {}
    if M.CommonGifts and type(M.CommonGifts.getActive) == "function" then
        local okC, listC = pcall(M.CommonGifts.getActive, pid)
        if okC and type(listC) == "table" then commonGifts = listC end
    end
    local snowflakes = {}
    if M.Snowflakes and type(M.Snowflakes.getPlayerSummary) == "function" then
        local okS, sf = pcall(M.Snowflakes.getPlayerSummary, pid)
        if okS and type(sf) == "table" then snowflakes = sf end
    elseif M.Snowflakes and type(M.Snowflakes.state) == "table" and M.Snowflakes.state.players then
        local ps = M.Snowflakes.state.players[pid]
        if type(ps) == "table" then
            snowflakes = { count = ps.count or 0, levels = ps.levels or {} }
        end
    end
    local tgt = h.wcBotTarget
    local tgtName = (tgt and not tgt:IsNull() and tgt.GetUnitName) and tgt:GetUnitName() or nil
    return {
        pid = pid,
        name = h:GetUnitName(),
        kind = (mg and mg.kind) or h:GetUnitName():gsub("^npc_dota_hero_", ""),
        alive = h:IsAlive(),
        hp = h:GetHealth(),
        maxHp = h:GetMaxHealth(),
        hpPct = h:GetHealthPercent(),
        mana = h:GetMana(),
        maxMana = h:GetMaxMana(),
        gold = h.GetGold and h:GetGold() or 0,
        pos = { x = p.x or 0, y = p.y or 0, z = p.z or 0 },
        items = items,
        abilities = abilities,
        gifts = { personal = personalGifts, common = commonGifts },
        snowflakes = snowflakes,
        lastAction = h.wcBotAction or "IDLE",
        lastDecisionReason = h.wcBotReason or h.wcBotAction or "IDLE",
        lastTargetName = tgtName,
    }
end

function Runtime:getEnemyTelemetry()
    local M = self.modules
    local out = {}
    local foes = M.Arena and M.Arena.foes or {}
    local HordeAI = M.HordeAI
    local DensityCfg = M.DensityCfg
    for i = 1, #foes do
        local u = foes[i]
        if u and not u:IsNull() and u:IsAlive() then
            local p = u:GetAbsOrigin()
            local tgt = (u.GetAttackTarget and u:GetAttackTarget()) or u.wcAiTarget
            local role = (u.boss or u.wcCategory == "boss") and "boss" or (HordeAI and HordeAI.inferRole and HordeAI.inferRole(u) or "melee")
            local isSummon = DensityCfg.isSummonCategory(u.wcCategory, role, u.tags)
            out[#out + 1] = {
                entindex = u:entindex(),
                name = u:GetUnitName(),
                role = role,
                isBoss = (u.boss == true or u.wcCategory == "boss"),
                category = u.wcCategory,
                isSummon = isSummon,
                hp = u:GetHealth(),
                maxHp = u:GetMaxHealth(),
                pos = { x = p.x or 0, y = p.y or 0, z = p.z or 0 },
                targetName = (tgt and not tgt:IsNull() and tgt.GetUnitName) and tgt:GetUnitName() or nil,
                tactic = u.wcAiTactic or u.wcTactic or u.wcState or (u._order or "idle"),
            }
        end
    end
    return out
end

function Runtime:getDirectorTelemetry()
    local d = self.aiDirector
    local st = self.manager and self.manager:getState() or nil
    local lastDec = nil
    local decCount = 0
    if d and type(d.log) == "table" then
        decCount = #d.log
        lastDec = d.log[decCount]
    elseif d and type(d.decisions) == "table" then
        decCount = #d.decisions
        lastDec = d.decisions[decCount]
    end
    return {
        state = d and d.pacingState or nil,
        motif = d and d.motif or nil,
        intensity = d and d.lastIntensity or (self.manager and self.manager.world and self.manager.world.cached and self.manager.world.cached.telemetry and self.manager.world.cached.telemetry.intensity) or 0,
        wave = st and st.wave or 0,
        reason = (type(lastDec) == "table" and (lastDec.reason or lastDec.kind)) or (d and d.lastReason) or nil,
        decisionsCount = decCount,
        lastDecision = lastDec,
    }
end

function Runtime:getProjectileTelemetry()
    local raw = self.adapter.getActiveProjectiles and self.adapter.getActiveProjectiles() or { tracking = {}, linear = {} }
    local track, lin = {}, {}
    local tIds, lIds = {}, {}
    for id in pairs(raw.tracking or {}) do tIds[#tIds + 1] = id end
    for id in pairs(raw.linear or {}) do lIds[#lIds + 1] = id end
    table.sort(tIds)
    table.sort(lIds)
    for i = 1, #tIds do
        local p = raw.tracking[tIds[i]]
        if p and p.pos then
            track[#track + 1] = {
                id = p.id,
                x = p.pos.x or 0,
                y = p.pos.y or 0,
                speed = p.speed or 0,
                source = (p.source and not p.source:IsNull() and p.source.GetUnitName) and p.source:GetUnitName() or nil,
                target = (p.target and not p.target:IsNull() and p.target.GetUnitName) and p.target:GetUnitName() or nil,
                ability = (p.ability and not p.ability:IsNull() and p.ability.GetAbilityName) and p.ability:GetAbilityName() or nil,
            }
        end
    end
    for i = 1, #lIds do
        local p = raw.linear[lIds[i]]
        if p and p.pos then
            lin[#lin + 1] = {
                id = p.id,
                x = p.pos.x or 0,
                y = p.pos.y or 0,
                vx = p.vel and p.vel.x or 0,
                vy = p.vel and p.vel.y or 0,
                radius = p.startRadius or 0,
                source = (p.source and not p.source:IsNull() and p.source.GetUnitName) and p.source:GetUnitName() or nil,
                ability = (p.ability and not p.ability:IsNull() and p.ability.GetAbilityName) and p.ability:GetAbilityName() or nil,
            }
        end
    end
    return { tracking = track, linear = lin }
end

function Runtime:getViewerFrameTelemetry()
    local heroes = {}
    for pid = 0, 3 do
        local ht = self:getHeroTelemetry(pid)
        if ht then heroes[#heroes + 1] = ht end
    end
    local snap = self:getWorldSnapshot(false)
    return {
        time = self.adapter.getTime(),
        encounterId = self.encounterId,
        density = self:getDensityTelemetry(),
        heroes = heroes,
        enemies = self:getEnemyTelemetry(),
        director = self:getDirectorTelemetry(),
        projectiles = self:getProjectileTelemetry(),
        hazards = (snap and snap.hazards) or {},
    }
end

function Runtime:getMetrics()
    local aliveHeroes, aliveEnemies = 0, 0
    local heroHpSum, heroHpMaxSum = 0, 0
    for _, h in pairs(self.team) do
        if h and not h:IsNull() then
            heroHpMaxSum = heroHpMaxSum + h:GetMaxHealth()
            if h:IsAlive() then
                aliveHeroes = aliveHeroes + 1
                heroHpSum = heroHpSum + h:GetHealth()
            end
        end
    end
    local foes = self.modules.Arena.foes or {}
    for i = 1, #foes do
        local u = foes[i]
        if u and not u:IsNull() and u:IsAlive() then
            aliveEnemies = aliveEnemies + 1
        end
    end
    local dens = self:getDensityTelemetry()
    return {
        time = self.adapter.getTime(),
        encounterId = self.encounterId,
        act = dens.act,
        densityMode = dens.densityMode,
        aliveHeroes = aliveHeroes,
        avgHeroHpPct = (heroHpMaxSum > 0) and (heroHpSum / heroHpMaxSum * 100) or 0,
        aliveEnemies = aliveEnemies,
        peakLiveEnemies = dens.peakLiveEnemies,
        pendingSpawns = dens.pendingSpawns,
        primarySpawned = dens.primarySpawned,
        summonedSpawned = dens.summonedSpawned,
        liveCap = dens.liveCap,
        spawnRejections = dens.spawnRejections,
        heroDeaths = self.heroDeaths,
        enemyKills = self.enemyKills,
        adapterStats = self.adapter.getStats(),
        directorState = self.aiDirector and self.aiDirector.pacingState or nil,
        directorMotif = self.aiDirector and self.aiDirector.motif or nil,
        hordeSummary = self.manager and self.manager.hordeAI and self.manager.hordeAI:getSummary() or nil,
        bossDecisions = self.bossAI and #(self.bossAI.decisions or {}) or 0,
    }
end

return Runtime
