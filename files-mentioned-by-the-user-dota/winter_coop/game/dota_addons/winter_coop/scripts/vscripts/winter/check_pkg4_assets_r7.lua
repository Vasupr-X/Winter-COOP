-- Isolated Lua 5.1 / LuaJIT behavioral regression test for Track 1 (pkg4-assets):
--   (a) titan_floor.lua: snowKickupFx removed, precache clean, tile rise settle emits
--       dust_impact.vpcf (never winter_effects_snow_kickup.vpcf), and F.clear leaves 0 leaked handles.
--   (b) second_pudge.lua: Rot toggle re-emit calls StopSound("Hero_Pudge.Rot") immediately before
--       EmitSound("Hero_Pudge.Rot") so repeated toggles never stack looping sound instances.
-- Exposes { run = function() ... end } and auto-runs when invoked directly via CLI.
-- Restores all _G, package.loaded, package.path, and metatables on exit.

local function makeMockEnv()
    local savedPackageLoaded = {}
    for k, v in pairs(package.loaded) do savedPackageLoaded[k] = v end
    local savedPath = package.path
    local savedMT = getmetatable(_G)
    local savedGlobals = {}

    local function saveAndSet(k, v)
        if savedGlobals[k] == nil then
            local raw = rawget(_G, k)
            savedGlobals[k] = (raw == nil) and savedGlobals or raw
        end
        rawset(_G, k, v)
    end

    local trackedPrefixes = { "^modifier_wc_", "^modifier_winter_", "^wc_" }
    local preExistingCustom = {}
    for k in pairs(_G) do
        if type(k) == "string" then
            for _, pat in ipairs(trackedPrefixes) do
                if k:match(pat) then preExistingCustom[k] = true break end
            end
        end
    end

    local function restore()
        for k in pairs(package.loaded) do
            if savedPackageLoaded[k] == nil then package.loaded[k] = nil end
        end
        for k, v in pairs(savedPackageLoaded) do package.loaded[k] = v end
        package.path = savedPath
        setmetatable(_G, nil)
        for k in pairs(_G) do
            if type(k) == "string" and not preExistingCustom[k] then
                for _, pat in ipairs(trackedPrefixes) do
                    if k:match(pat) then rawset(_G, k, nil) break end
                end
            end
        end
        for k, v in pairs(savedGlobals) do
            if v == savedGlobals then rawset(_G, k, nil) else rawset(_G, k, v) end
        end
        setmetatable(_G, savedMT)
    end

    setmetatable(_G, nil)
    for k in pairs(package.loaded) do
        if k:match("^winter%.") or k:match("^wc_") then package.loaded[k] = nil end
    end

    if arg and arg[0] then
        local selfPath = arg[0]:gsub("\\", "/")
        local vscriptsDir = selfPath:match("^(.*)/winter/check_pkg4_assets_r7%.lua$")
        if vscriptsDir then
            package.path = vscriptsDir .. "/?.lua;" .. vscriptsDir .. "/?/init.lua;" .. package.path
        end
    end

    local now = 10.0
    local nextParticleId = 1
    local particles = {}
    local particleLog = {}
    local trackedParticles = {}
    local precached = {}
    local soundLog = {}
    local hazards = {}
    local unavailZones = {}
    local entFires = {}
    local brushes = {}

    local VecMT = {}
    VecMT.__index = VecMT
    local function Vec(x, y, z)
        return setmetatable({ x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }, VecMT)
    end
    function VecMT:__add(b) return Vec(self.x + b.x, self.y + b.y, self.z + b.z) end
    function VecMT:__sub(b) return Vec(self.x - b.x, self.y - b.y, self.z - b.z) end
    function VecMT:__mul(s)
        if type(self) == "number" then return Vec(self * s.x, self * s.y, self * s.z) end
        return Vec(self.x * s, self.y * s, self.z * s)
    end
    function VecMT:__div(s) return Vec(self.x / s, self.y / s, self.z / s) end
    function VecMT:__unm() return Vec(-self.x, -self.y, -self.z) end
    function VecMT:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
    function VecMT:Length() return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z) end
    function VecMT:Normalized()
        local l = self:Length()
        if l < 1e-6 then return Vec(1, 0, 0) end
        return Vec(self.x / l, self.y / l, self.z / l)
    end
    function VecMT:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end

    saveAndSet("Vector", Vec)
    saveAndSet("class", function(base)
        local c = {}
        c.__index = c
        if base then setmetatable(c, { __index = base }) end
        return c
    end)
    saveAndSet("IsServer", function() return true end)
    saveAndSet("IsClient", function() return false end)
    saveAndSet("GetGroundPosition", function(v, _) return Vec(v.x, v.y, -128) end)
    saveAndSet("FindClearSpaceForUnit", function(u, pos, _)
        if u then u._pos = Vec(pos.x, pos.y, pos.z) end
    end)
    saveAndSet("LinkLuaModifier", function() end)
    saveAndSet("LUA_MODIFIER_MOTION_NONE", 0)
    saveAndSet("PATTACH_WORLDORIGIN", 2)
    saveAndSet("PATTACH_ABSORIGIN_FOLLOW", 1)
    saveAndSet("MODIFIER_PROPERTY_STATS_STRENGTH_BONUS", 101)
    saveAndSet("MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET", 102)
    saveAndSet("MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE", 103)
    saveAndSet("PrecacheResource", function(kind, path, _)
        precached[#precached + 1] = { kind = kind, path = path }
    end)
    saveAndSet("ScreenShake", function() end)
    saveAndSet("EmitSoundOnLocationWithCaster", function() end)
    saveAndSet("DoEntFireByInstanceHandle", function(ent, cmd, _)
        entFires[#entFires + 1] = { ent = ent, cmd = cmd }
    end)
    saveAndSet("GridNav", {
        IsTraversable = function() return true end,
        IsBlocked = function() return false end,
    })
    saveAndSet("GameRules", {
        GetGameTime = function() return now end,
        IsGamePaused = function() return false end,
    })
    saveAndSet("Entities", {
        FindByName = function(_, name)
            for _, b in ipairs(brushes) do
                if b:GetName() == name then return b end
            end
            return nil
        end,
        FindAllByClassname = function(_, cls)
            if cls == "func_brush" then return brushes end
            return {}
        end,
    })
    saveAndSet("ParticleManager", {
        CreateParticle = function(_, path, _, _)
            local id = nextParticleId
            nextParticleId = nextParticleId + 1
            local rec = {
                id = id,
                path = path,
                alive = true,
                released = false,
                destroyed = false,
                createdAt = now,
                cps = {},
            }
            particles[id] = rec
            particleLog[#particleLog + 1] = rec
            return id
        end,
        SetParticleControl = function(_, id, cp, v)
            if particles[id] then particles[id].cps[cp] = v end
        end,
        DestroyParticle = function(_, id, _)
            local rec = particles[id]
            if rec then
                rec.destroyed = true
                rec.alive = false
            end
        end,
        ReleaseParticleIndex = function(_, id)
            local rec = particles[id]
            if rec then
                rec.released = true
                rec.alive = false
            end
        end,
    })

    local function makeBrush(name, pos)
        local b = { _name = name, _pos = pos, _null = false, _tint = nil, _angles = nil }
        function b:IsNull() return self._null end
        function b:GetName() return self._name end
        function b:GetAbsOrigin() return self._pos end
        function b:SetAbsOrigin(p) self._pos = Vec(p.x, p.y, p.z) end
        function b:SetAbsAngles(p, y, r) self._angles = { p, y, r } end
        function b:SetRenderColor(r, g, bl) self._tint = { r, g, bl } end
        return b
    end

    local function makeMgr()
        local mgr = {}
        function mgr:trackParticle(id)
            trackedParticles[id] = true
        end
        function mgr:releaseParticle(id)
            if trackedParticles[id] then
                trackedParticles[id] = nil
                ParticleManager:DestroyParticle(id, true)
                ParticleManager:ReleaseParticleIndex(id)
            end
        end
        return mgr
    end

    local function countActiveParticles()
        local n = 0
        for _, rec in pairs(particles) do
            if rec.alive then n = n + 1 end
        end
        return n
    end

    local function countTrackedParticles()
        local n = 0
        for _ in pairs(trackedParticles) do n = n + 1 end
        return n
    end

    local function makeUnit(opts)
        opts = opts or {}
        local u = {
            _null = false,
            _alive = true,
            _pos = opts.pos or Vec(0, 0, -128),
            _fwd = opts.fwd or Vec(1, 0, 0),
            _team = opts.team or 2,
            _abilities = opts.abilities or {},
            _mods = {},
            _baseStr = opts.baseStr or 25,
            _str = opts.str or 25,
            _channeling = false,
        }
        function u:IsNull() return self._null end
        function u:IsAlive() return not self._null and self._alive end
        function u:GetAbsOrigin() return self._pos end
        function u:SetAbsOrigin(p) self._pos = Vec(p.x, p.y, p.z) end
        function u:GetForwardVector() return self._fwd end
        function u:GetTeamNumber() return self._team end
        function u:IsChanneling() return self._channeling end
        function u:GetBaseStrength() return self._baseStr end
        function u:GetStrength() return self._str end
        function u:CalculateStatBonus() end
        function u:FindAbilityByName(name) return self._abilities[name] end
        function u:HasModifier(name) return self._mods[name] ~= nil end
        function u:FindModifierByName(name) return self._mods[name] end
        function u:AddNewModifier(_, _, name, _)
            local mod = {
                _name = name,
                _stacks = 0,
                GetStackCount = function(m) return m._stacks end,
                SetStackCount = function(m, v) m._stacks = v end,
                Destroy = function() self._mods[name] = nil end,
            }
            self._mods[name] = mod
            return mod
        end
        function u:RemoveModifierByName(name) self._mods[name] = nil end
        function u:EmitSound(snd)
            soundLog[#soundLog + 1] = { action = "emit", unit = self, sound = snd, t = now }
        end
        function u:StopSound(snd)
            soundLog[#soundLog + 1] = { action = "stop", unit = self, sound = snd, t = now }
        end
        return u
    end

    local function makeToggleAbility(level, values)
        local a = { _level = level or 1, _toggle = false, _cd = 0, _values = values or {} }
        function a:GetLevel() return self._level end
        function a:GetToggleState() return self._toggle end
        function a:ToggleAbility() self._toggle = not self._toggle end
        function a:StartCooldown(cd) self._cd = cd end
        function a:GetSpecialValueFor(k) return self._values[k] end
        return a
    end

    return {
        Vec = Vec,
        restore = restore,
        setNow = function(t) now = t end,
        getNow = function() return now end,
        brushes = brushes,
        makeBrush = makeBrush,
        makeMgr = makeMgr,
        makeUnit = makeUnit,
        makeToggleAbility = makeToggleAbility,
        precached = precached,
        particleLog = particleLog,
        countActiveParticles = countActiveParticles,
        countTrackedParticles = countTrackedParticles,
        soundLog = soundLog,
        hazards = hazards,
        unavailZones = unavailZones,
        entFires = entFires,
    }
end

local function testTitanFloor(env)
    local F = require("winter.bosses.titan_floor")

    -- 1. Asset table contract: snowKickupFx removed, dustFx intact.
    assert(F.ASSETS.snowKickupFx == nil, "F.ASSETS.snowKickupFx must be nil")
    assert(type(F.ASSETS.dustFx) == "string" and F.ASSETS.dustFx:match("dust_impact%.vpcf$"),
        "F.ASSETS.dustFx must point to dust_impact.vpcf, got: " .. tostring(F.ASSETS.dustFx))

    -- 2. Precache must include dustFx and never include snow_kickup or nil.
    F.precache({})
    local sawDustPrecache = false
    for _, p in ipairs(env.precached) do
        assert(type(p.path) == "string" and p.path ~= "", "PrecacheResource received nil/empty path")
        assert(not p.path:find("snow_kickup", 1, true),
            "PrecacheResource must not precache snow_kickup: " .. p.path)
        if p.path == F.ASSETS.dustFx then
            sawDustPrecache = true
        end
    end
    assert(sawDustPrecache, "F.precache must precache F.ASSETS.dustFx")

    -- 3. Mount a tile, drop it, run animated restore through settle (u >= 1).
    local brush = env.makeBrush("wc_et_tile_0_0", env.Vec(0, 0, -168))
    env.brushes[#env.brushes + 1] = brush
    local mgr = env.makeMgr()
    local cfg = {
        tileSize = 480,
        footRadius = 24,
        gridHalf = 2,
        dropTime = 0.5,
        dropOffset = 820,
        riseDuration = 0.80,
        riseWaveSpeed = 2400,
        riseMaxDelay = 0.55,
        riseStartOffset = 768,
        riseOvershoot = 24,
        risePeakU = 0.76,
        spawnAbyssMist = true,
        allowBrushTilt = true,
    }
    local boss = env.makeUnit({ pos = env.Vec(1200, 1200, -128), team = 3 })
    local tile = { id = "wc_et_tile_0_0", gx = 0, gy = 0, halfSize = 240, destructible = true }
    assert(F.mount(tile, cfg, mgr) == true, "F.mount must succeed for matching Hammer brush")

    local m = {
        team = {},
        world = {
            setUnavailableZone = function(_, id, z) env.unavailZones[id] = z end,
        },
        objects = {
            registerHazard = function(_, h) env.hazards[h.id] = h end,
            removeHazard = function(_, id) env.hazards[id] = nil end,
        },
    }
    local st = {
        cfg = cfg,
        boss = boss,
        center = env.Vec(0, 0, -128),
        tiles = { [tile.id] = tile },
        falls = {},
        closed = false,
        inside = function(p, t)
            return math.abs(p.x - t.center.x) <= t.halfSize and math.abs(p.y - t.center.y) <= t.halfSize
        end,
    }

    assert(F.drop(m, st, tile) == true, "F.drop must collapse destructible tile when boss is outside")
    assert(tile.chasmFx ~= nil, "F.drop with spawnAbyssMist must track abyss mist handle")
    assert(env.countTrackedParticles() == 1, "expected 1 tracked abyss mist particle after F.drop")

    env.setNow(env.getNow() + 0.6)
    F.tick(m, st)
    assert(tile.hidden == true, "tile must hide after dropTime completes")

    local restored = F.restoreAll(m, st, { animate = true, origin = env.Vec(0, 0, -128) })
    assert(restored == 1 and tile.state == "rising" and tile.rise ~= nil,
        "F.restoreAll(animate=true) must transition collapsed tile to rising")
    assert(env.countTrackedParticles() == 0, "F.restoreAll must release abyss mist handle")

    -- Start rise tick
    F.tick(m, st)
    assert(tile.rise and tile.rise.started == true, "tile rise must start immediately at origin")
    -- Mid-rise tick (u = 0.5)
    env.setNow(env.getNow() + 0.4)
    F.tick(m, st)
    assert(tile.state == "rising" and tile.rise ~= nil, "tile must still be rising at u=0.5")

    -- Capture particles spawned specifically on the settle tick (u >= 1)
    local logBeforeSettle = #env.particleLog
    env.setNow(env.getNow() + 0.45)
    F.tick(m, st)
    assert(tile.state == "solid" and tile.rise == nil, "tile must settle into solid at u>=1")
    assert(brush:GetAbsOrigin().z == tile.home.z, "settled tile z must equal home.z")

    local settleDustCount = 0
    for i = logBeforeSettle + 1, #env.particleLog do
        local rec = env.particleLog[i]
        assert(not rec.path:find("snow_kickup", 1, true),
            "tile rise settle must NEVER spawn snow_kickup: " .. tostring(rec.path))
        if rec.path == F.ASSETS.dustFx then
            settleDustCount = settleDustCount + 1
            assert(rec.released == true, "settle dust burst must be released immediately")
        end
    end
    assert(settleDustCount >= 1, "tile rise settle must spawn dust_impact.vpcf burst")

    -- Verify zero snow_kickup across the entire run
    for _, rec in ipairs(env.particleLog) do
        assert(not rec.path:find("snow_kickup", 1, true),
            "titan_floor spawned forbidden snow_kickup particle: " .. tostring(rec.path))
    end

    -- 4. Create persistent warning + abyss mist handles and verify F.clear leaks 0 handles.
    assert(F.warn(tile, "test_warn", mgr) == true, "F.warn must attach crack particle")
    assert(env.countTrackedParticles() == 1, "expected 1 tracked warning particle")
    assert(F.drop(m, st, tile) == true, "F.drop must replace warning with abyss mist")
    assert(env.countTrackedParticles() == 1, "expected 1 tracked abyss mist particle")

    F.clear(m, st)
    assert(tile.state == "solid" and not tile.collapsed and tile.rise == nil, "F.clear must restore tile to solid")
    assert(next(st.falls) == nil, "F.clear must empty st.falls")
    assert(env.countTrackedParticles() == 0, "F.clear must leave 0 tracked particles")
    assert(env.countActiveParticles() == 0, "F.clear must leave 0 active (unreleased/undestroyed) particles")
end

local function testSecondPudgeRotSound(env)
    -- Minimal pack_common stub sufficient to drive second_pudge.tick and second_pudge.cleanup.
    local activeFx = {}
    local fxSeq = 0
    package.loaded["winter.pack_common"] = {
        epoch = 1,
        now = function() return env.getNow() end,
        valid = function(u) return u ~= nil and not u:IsNull() end,
        live = function(u) return u ~= nil and not u:IsNull() and u:IsAlive() end,
        particle = function()
            fxSeq = fxSeq + 1
            activeFx[fxSeq] = true
            return fxSeq
        end,
        cut = function(id) activeFx[id] = nil end,
        timer = function() end,
        safe = function(_, _, dst) return dst end,
        arc = function() end,
        log = function() end,
        all = function() return {} end,
        hurt = function() end,
    }

    local P = require("winter.second_pudge")
    local rot = env.makeToggleAbility(1, { rot_radius = 250, rot_damage = 40 })
    local hero = env.makeUnit({
        pos = env.Vec(0, 0, -128),
        fwd = env.Vec(1, 0, 0),
        team = 2,
        abilities = { pudge_rot = rot },
    })
    local m = { h = hero, on = { [2] = 1 }, gas = {} }

    -- Tick 1: starts passive Rot (initial EmitSound sets m.rotSoundOn = true).
    P.tick(m)
    assert(m.rotSoundOn == true, "passive Rot tick must enable m.rotSoundOn")

    local function checkToggleSequence(label)
        local mark = #env.soundLog
        rot._toggle = true
        P.tick(m)
        assert(rot:GetToggleState() == false, label .. ": Rot toggle must be forced back off")

        local seq = {}
        for i = mark + 1, #env.soundLog do
            local ev = env.soundLog[i]
            if ev.unit == hero and ev.sound == "Hero_Pudge.Rot" then
                seq[#seq + 1] = ev.action
            end
        end
        assert(#seq == 2, label .. ": expected exactly 2 Hero_Pudge.Rot calls (stop, emit), got " .. #seq)
        assert(seq[1] == "stop" and seq[2] == "emit",
            label .. ": expected StopSound before EmitSound, got (" .. tostring(seq[1]) .. ", " .. tostring(seq[2]) .. ")")
    end

    -- First toggle (also triggers gas push).
    checkToggleSequence("toggle1")

    -- Second toggle while gas push is on cooldown (must still StopSound before EmitSound).
    env.setNow(env.getNow() + 1.0)
    checkToggleSequence("toggle2_cooldown")

    -- Compute net active looping Rot sound balance: must be exactly 1 (never stacked).
    local balance = 0
    for _, ev in ipairs(env.soundLog) do
        if ev.unit == hero and ev.sound == "Hero_Pudge.Rot" then
            if ev.action == "emit" then balance = balance + 1
            elseif ev.action == "stop" then balance = balance - 1 end
        end
    end
    assert(balance == 1, "active Hero_Pudge.Rot instance balance must stay 1, got " .. tostring(balance))

    -- Cleanup must stop the looping sound (balance back to 0) and release active FX.
    P.cleanup(m, "cleanup")
    local endBalance = 0
    for _, ev in ipairs(env.soundLog) do
        if ev.unit == hero and ev.sound == "Hero_Pudge.Rot" then
            if ev.action == "emit" then endBalance = endBalance + 1
            elseif ev.action == "stop" then endBalance = endBalance - 1 end
        end
    end
    assert(endBalance == 0, "P.cleanup must stop Hero_Pudge.Rot leaving balance 0, got " .. tostring(endBalance))
    assert(next(activeFx) == nil, "P.cleanup must release all Rot particle handles")
end

local function run()
    local env = makeMockEnv()
    local ok, err = pcall(function()
        testTitanFloor(env)
        testSecondPudgeRotSound(env)
        print("[WC] check_pkg4_assets_r7 passed (titan_floor dustFx settle + 0 leaked handles, second_pudge Rot StopSound-before-EmitSound)")
    end)
    env.restore()
    if not ok then error(err, 0) end
    return true
end

if arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_pkg4_assets_r7%.lua$") then
    run()
end

return { run = run }
