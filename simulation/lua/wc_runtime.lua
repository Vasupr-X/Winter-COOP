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

local HERO_LOADOUTS = {
    {
        pid = 0,
        name = "npc_dota_hero_juggernaut",
        kind = "juggernaut",
        abilities = {
            { "juggernaut_blade_fury", 4 },
            { "juggernaut_blade_dance", 4 },
            { "juggernaut_healing_ward", 4 },
            { "juggernaut_omni_slash", 3 },
        },
        wcAbilities = { "wc_dash", "wc_dance", "wc_steps" },
        offset = { x = -180, y = -180 },
    },
    {
        pid = 1,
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
        offset = { x = 180, y = -260 },
    },
    {
        pid = 2,
        name = "npc_dota_hero_bounty_hunter",
        kind = "bounty_hunter",
        abilities = {
            { "bounty_hunter_shuriken_toss", 4 },
            { "bounty_hunter_jinada", 4 },
            { "bounty_hunter_wind_walk", 4 },
            { "bounty_hunter_track", 3 },
        },
        wcAbilities = { "wc_toss", "wc_track", "wc_client" },
        offset = { x = -220, y = 140 },
    },
    {
        pid = 3,
        name = "npc_dota_hero_sven",
        kind = "sven",
        abilities = {
            { "sven_storm_bolt", 4 },
            { "sven_great_cleave", 4 },
            { "sven_warcry", 4 },
            { "sven_gods_strength", 3 },
        },
        wcAbilities = { "wc_sven_storm_bolt" },
        offset = { x = 200, y = 160 },
    },
}

local ENCOUNTER_ALIASES = {
    boss_ogre_duo = "ogre_duo",
    ogre = "ogre_duo",
    ogre_duo = "ogre_duo",
    trolls = "trolls",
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
    M.Progression = req("winter.progression")
    M.BossImmunity = req("winter.boss_immunity")
    M.Trace = req("winter.trace")
    M.Wardrobe = req("winter.wardrobe")
    M.CommonGifts = req("winter.common_gifts")
    M.Combat = req("winter.combat")

    -- Encounter infrastructure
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

    -- Real encounters / bosses + motion modifiers
    M.Trolls = req("winter.encounters.trolls")
    M.OgreMotion = req("winter.bosses.modifier_wc_ogre_motion")
    M.OgreDuo = req("winter.bosses.ogre_duo")

    -- Real hero kits (loaded through real Winter Coop gift orchestration)
    M.PackCommon = req("winter.pack_common")
    M.Roster = req("winter.roster")
    reusedList[#reusedList + 1] = "winter.mages" -- loaded by winter.roster
    M.Third = req("winter.third")
    reusedList[#reusedList + 1] = "winter.swordsman" -- loaded by winter.third
    reusedList[#reusedList + 1] = "winter.hunter" -- loaded by winter.third
    M.BHPoisons = req("winter.modifier_wc_bh_poisons")
    M.Pack = req("winter.pack")
    reusedList[#reusedList + 1] = "winter.pack_sven" -- loaded by winter.pack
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

    -- Initialize real Winter Coop subsystems once
    M.Combat.init()
    M.Trolls.init()
    M.OgreDuo.init()
    M.Arena.init()

    local self = setmetatable({
        root = root,
        addonRoot = addonRoot,
        nav = nav,
        adapter = adapter,
        modules = M,
        reusedModules = makeUniqueList(reusedList),
        seed = seed,
        domainRand = opts.domainRand == true,
        basePhysics = basePhysics,
        orderCadence = tonumber(opts.orderCadence) or 0.2,
        nextOrderAt = 0,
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

    -- Ensure encounter registry retains trolls and ogre_duo after bind()
    M.Registry.register(M.Trolls.buildDefinition())
    M.Registry.register(M.OgreDuo.buildDefinition())

    M.Progression.buildCampaign(M.RNG.stream("director"))
    M.Economy.reset()
end

function Runtime:_initGiftHooks()
    if self._initedGifts then return end
    self._initedGifts = true
    local M = self.modules
    local mode = GameRules:GetGameModeEntity()
    pcall(M.Roster.init, self.runState)
    pcall(M.Third.init, mode, self.runState, self.heroGifts)
    pcall(M.Pack.init, self.team)
end

function Runtime:_wireGameListeners()
    if self._listenersWired then return end
    self._listenersWired = true
    local M = self.modules
    local mode = GameRules:GetGameModeEntity()

    -- Layer 1 real Boss CC immunity filter
    mode:SetModifierGainedFilter(function(_, ft)
        return M.BossImmunity.filterModifierGained(ft)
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
            self.heroDeaths = self.heroDeaths + 1
            M.Run.down(self.runState, pid, now)
            self.manager.world:recordHeroDown(pid, victim, M.Run.hearts(self.runState, pid))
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
    for _, spec in ipairs(HERO_LOADOUTS) do
        local pos = GetGroundPosition(Vector(center.x + spec.offset.x, center.y + spec.offset.y, center.z), nil)
        local h = self.adapter.createHero(spec.name, pos, DOTA_TEAM_GOODGUYS, spec.pid)
        h._wcArenaCenter = center
        h:SetGold(M.Economy.CFG.startingGold or 600)

        -- Add base Dota 2 abilities first so real Winter Coop gift swap scripts find them
        for _, pair in ipairs(spec.abilities) do
            local ab = h:AddAbility(pair[1], { level = pair[2] })
            if ab then ab:SetLevel(pair[2]) end
        end

        -- Attach REAL modifier_winter_gifts with all 4 gifts enabled
        local m = h:AddNewModifier(h, nil, "modifier_winter_gifts", {})
        if m then
            m.h = h
            m.kind = spec.kind
            m.limit = 4
            m.on = { 1, 1, 1, 1 }
            m.arena = M.Arena
            m.stance = 1
            m.marks = {}
            m.cheeses = nil
            m.clients = 0
            self.heroGifts[spec.pid] = m
        end

        -- Sync REAL Winter Coop hero gift abilities onto hero
        if spec.kind == "juggernaut" or spec.kind == "bounty_hunter" then
            M.Third.sync(m)
        elseif spec.kind == "puck" then
            M.Roster.call(m, "sync", nil)
        elseif spec.kind == "sven" then
            M.Pack.sync(m)
        end

        -- Ensure every wc_* ability exists and is leveled cleanly
        for _, wcName in ipairs(spec.wcAbilities) do
            local wa = h:FindAbilityByName(wcName)
            if not wa then wa = h:AddAbility(wcName, { level = 1 }) end
            if wa and wa:GetLevel() <= 0 then wa:SetLevel(1) end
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

    -- Cleanly abort active encounter & clear encounter modules
    if self.manager then
        pcall(self.manager.abort, self.manager, "sim_reset")
    end
    if M.Trolls and M.Trolls.clearAll then pcall(M.Trolls.clearAll) end
    if M.Combat and M.Combat.clear then pcall(M.Combat.clear) end
    if M.Arena and M.Arena.clear then pcall(M.Arena.clear) end

    -- Clear Pack/Third/Roster epoch so stale hero timers cancel cleanly
    if M.PackCommon then M.PackCommon.epoch = (M.PackCommon.epoch or 0) + 1 end
    if M.Gifts and M.Third and M.Third.J then M.Third.J.wards = {} end

    -- Compute fresh physics (with optional deterministic domain randomization)
    M.RNG.setSeed(self.seed)
    local nextPhysics = {}
    for k, v in pairs(self.basePhysics) do nextPhysics[k] = v end
    if self.domainRand then
        local randP = sampleDomainRandPhysics(M.RNG.stream("sim_domain"))
        for k, v in pairs(randP) do nextPhysics[k] = v end
    end
    if opts.physics then
        for k, v in pairs(opts.physics) do nextPhysics[k] = v end
    end

    -- Reset adapter (clock -> 10.0, clears units/thinks/projectiles/particles/obstacles/stats)
    self.adapter.reset(self.seed, nextPhysics)

    -- Reset Winter Coop AI / Run / Economy / Progression modules
    if M.WorldState and self.manager and self.manager.world then self.manager.world:reset() end
    if self.aiDirector then self.aiDirector:reset() end
    if self.bossAI then self.bossAI:reset() end
    if self.manager and self.manager.hordeAI then self.manager.hordeAI:reset() end
    if self.profiler then self.profiler:reset() end
    if M.Economy then M.Economy.reset() end

    self.runState = M.Run.new()
    self.runState.phase = "fight"
    M.Third.B.state = self.runState
    M.Progression.buildCampaign(M.RNG.stream("director"))

    for k in pairs(self.team) do self.team[k] = nil end
    for k in pairs(self.heroGifts) do self.heroGifts[k] = nil end
    self.encounterId = nil
    self.encounterStartedAt = nil
    self.heroDeaths = 0
    self.enemyKills = 0
    self.nextOrderAt = 0

    M.Arena.init()
    self.manager:bind({
        arena = M.Arena,
        combat = M.Combat,
        run = M.Run,
        runState = self.runState,
        team = self.team,
    })
    M.Registry.register(M.Trolls.buildDefinition())
    M.Registry.register(M.OgreDuo.buildDefinition())
    if self.manager.world and self.manager.world.setDoorPositions then
        self.manager.world:setDoorPositions(self.nav:getDoorPositions())
    end
    -- Re-wire Third.init team/heroGifts references via fresh spawn
    self:_spawnHeroes()
    if M.Pack and M.Pack.init then
        -- Update Pack's listener team reference if needed (already uses table reference on first boot; safe)
    end

    if opts.scenario then
        self:startEncounter(opts.scenario)
    end
    return self
end

function Runtime:startEncounter(encId)
    local canonical = ENCOUNTER_ALIASES[tostring(encId or "trolls")] or tostring(encId)
    local participants = 0
    for _, h in pairs(self.team) do
        if h and not h:IsNull() then participants = participants + 1 end
    end
    participants = math.max(1, participants)
    local now = GameRules:GetGameTime()
    local state, err = self.manager:start(canonical, participants, now)
    assert(state ~= nil, "Failed to start encounter '" .. tostring(canonical) .. "': " .. tostring(err))
    self.encounterId = canonical
    self.encounterStartedAt = now
    self.nextOrderAt = now
    return state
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
        local shouldOrder = now >= (self.nextOrderAt - 1e-6)
        if shouldOrder then
            self.nextOrderAt = now + self.orderCadence
        end
        self.manager:stepEnemies(self.team, shouldOrder)
    end

    return now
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
    return {
        time = self.adapter.getTime(),
        encounterId = self.encounterId,
        aliveHeroes = aliveHeroes,
        avgHeroHpPct = (heroHpMaxSum > 0) and (heroHpSum / heroHpMaxSum * 100) or 0,
        aliveEnemies = aliveEnemies,
        pendingSpawns = #(self.modules.Arena.pending or {}),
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
