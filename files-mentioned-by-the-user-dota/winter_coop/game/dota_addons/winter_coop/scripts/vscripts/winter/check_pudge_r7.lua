-- Isolated Lua 5.1 / LuaJIT self-test for Pudge & Pudge Junior R7 fixes.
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
        local vscriptsDir = selfPath:match("^(.*)/winter/check_pudge_r7%.lua$")
        if vscriptsDir then
            package.path = vscriptsDir .. "/?.lua;" .. vscriptsDir .. "/?/init.lua;" .. package.path
        end
    end

    local now = 10.0
    local nextEntIdx = 100
    local nextParticleId = 1
    local uniqueSeq = 0
    local entities = {}
    local unitList = {}
    local thinks = {}
    local particles = {}
    local particleLog = {}
    local doubleDestroyed = {}
    local findRadiusCalls = {}
    local damageEvents = {}
    local sounds = {}
    local linkedModifiers = {}
    local unregisteredAllies = {}
    local registeredAllies = {}
    local removedEntities = {}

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
    saveAndSet("DoUniqueString", function(prefix) uniqueSeq = uniqueSeq + 1; return tostring(prefix) .. "_" .. uniqueSeq end)
    saveAndSet("GetGroundPosition", function(v, _) return Vec(v.x, v.y, v.z or 128) end)
    saveAndSet("GetGroundHeight", function(_, _) return 128 end)
    saveAndSet("RandomVector", function(len) return Vec(len or 1, 0, 0) end)
    saveAndSet("FindClearSpaceForUnit", function(u, pos, _) if u then u._pos = Vec(pos.x, pos.y, pos.z) end end)
    saveAndSet("UTIL_Remove", function(o)
        if o then
            o._null = true
            removedEntities[#removedEntities + 1] = o
        end
    end)
    saveAndSet("LinkLuaModifier", function(name, file, motion)
        linkedModifiers[name] = { file = file, motion = motion }
    end)
    saveAndSet("LUA_MODIFIER_MOTION_NONE", 0)
    saveAndSet("PATTACH_ABSORIGIN_FOLLOW", 1)
    saveAndSet("PATTACH_WORLDORIGIN", 2)
    saveAndSet("PATTACH_POINT_FOLLOW", 3)
    saveAndSet("DOTA_UNIT_TARGET_TEAM_ENEMY", 1)
    saveAndSet("DOTA_UNIT_TARGET_TEAM_FRIENDLY", 2)
    saveAndSet("DOTA_UNIT_TARGET_TEAM_BOTH", 3)
    saveAndSet("DOTA_UNIT_TARGET_HERO", 1)
    saveAndSet("DOTA_UNIT_TARGET_BASIC", 2)
    saveAndSet("DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES", 4)
    saveAndSet("FIND_CLOSEST", 1)
    saveAndSet("DAMAGE_TYPE_PHYSICAL", 1)
    saveAndSet("DAMAGE_TYPE_MAGICAL", 2)
    saveAndSet("DAMAGE_TYPE_PURE", 4)
    saveAndSet("MODIFIER_PROPERTY_STATS_STRENGTH_BONUS", 101)
    saveAndSet("MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET", 102)
    saveAndSet("MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 103)
    saveAndSet("MODIFIER_STATE_OUT_OF_GAME", 201)
    saveAndSet("MODIFIER_STATE_INVULNERABLE", 202)
    saveAndSet("MODIFIER_STATE_STUNNED", 203)
    saveAndSet("MODIFIER_STATE_NO_UNIT_COLLISION", 204)
    saveAndSet("MODIFIER_STATE_NO_HEALTH_BAR", 205)
    saveAndSet("GridNav", {
        IsTraversable = function() return true end,
        IsBlocked = function() return false end,
    })

    local gameMode = {
        SetContextThink = function(_, name, fn, delay)
            thinks[name] = { fn = fn, due = now + (delay or 0) }
        end,
    }
    saveAndSet("GameRules", {
        GetGameTime = function() return now end,
        IsGamePaused = function() return false end,
        GetGameModeEntity = function() return gameMode end,
        WinterEncounters = nil,
    })

    saveAndSet("ParticleManager", {
        CreateParticle = function(_, path, attach, owner)
            local id = nextParticleId
            nextParticleId = nextParticleId + 1
            local rec = { id = id, path = path, attach = attach, owner = owner, cps = {}, alive = true, released = false }
            particles[id] = rec
            particleLog[#particleLog + 1] = rec
            return id
        end,
        SetParticleControl = function(_, id, cp, val)
            if particles[id] then particles[id].cps[cp] = val end
        end,
        SetParticleControlEnt = function(_, id, cp, ent, attach, bone, pos)
            if particles[id] then particles[id].cps[cp] = { ent = ent, attach = attach, bone = bone, pos = pos } end
        end,
        DestroyParticle = function(_, id, immediate)
            local p = particles[id]
            if not p then
                doubleDestroyed[#doubleDestroyed + 1] = id
                return
            end
            if not p.alive then
                doubleDestroyed[#doubleDestroyed + 1] = id
            end
            p.alive = false
            p.immediate = immediate
        end,
        ReleaseParticleIndex = function(_, id)
            local p = particles[id]
            if p then
                p.released = true
                -- One-shot particles released immediately without DestroyParticle are fire-and-forget.
                if p.alive then p.alive = false end
            end
        end,
    })

    saveAndSet("FindUnitsInRadius", function(team, pos, _, radius, targetTeam)
        findRadiusCalls[#findRadiusCalls + 1] = { team = team, pos = pos, radius = radius, targetTeam = targetTeam }
        local out = {}
        for _, u in ipairs(unitList) do
            if not u._null and u:IsAlive() then
                local d = (u:GetAbsOrigin() - pos):Length2D()
                if d <= radius then
                    local okTeam = (targetTeam == DOTA_UNIT_TARGET_TEAM_BOTH)
                        or (targetTeam == DOTA_UNIT_TARGET_TEAM_ENEMY and u:GetTeamNumber() ~= team)
                        or (targetTeam == DOTA_UNIT_TARGET_TEAM_FRIENDLY and u:GetTeamNumber() == team)
                    if okTeam then out[#out + 1] = u end
                end
            end
        end
        return out
    end)

    saveAndSet("ApplyDamage", function(tbl)
        damageEvents[#damageEvents + 1] = tbl
        if tbl.victim and not tbl.victim._null then
            tbl.victim._hp = math.max(0, tbl.victim._hp - (tbl.damage or 0))
            if tbl.victim._hp <= 0 then tbl.victim._alive = false end
        end
        return tbl.damage or 0
    end)

    local function makeAbility(name, lvl, opts)
        opts = opts or {}
        local a = {
            _name = name,
            _lvl = lvl or 0,
            _hidden = opts.hidden == true,
            _activated = opts.activated ~= false,
            _toggle = opts.toggle == true,
            _cd = opts.cd or 0,
            _specials = opts.specials or {},
            GetAbilityName = function(self) return self._name end,
            GetLevel = function(self) return self._lvl end,
            SetLevel = function(self, l) self._lvl = l end,
            IsHidden = function(self) return self._hidden end,
            SetHidden = function(self, h) self._hidden = h end,
            IsActivated = function(self) return self._activated end,
            SetActivated = function(self, act) self._activated = act end,
            GetToggleState = function(self) return self._toggle end,
            ToggleAbility = function(self) self._toggle = not self._toggle end,
            GetCooldownTimeRemaining = function(self) return self._cd end,
            StartCooldown = function(self, cd) self._cd = cd end,
            EndCooldown = function(self) self._cd = 0 end,
            IsFullyCastable = function(self) return self._lvl > 0 and self._activated and self._cd <= 0.05 end,
            GetSpecialValueFor = function(self, k) return self._specials[k] or 0 end,
            ShouldAltCast = function() return opts.altCast == true end,
            GetCursorTarget = function() return opts.cursorTarget end,
        }
        return a
    end

    local function makeUnit(opts)
        nextEntIdx = nextEntIdx + 1
        local idx = nextEntIdx
        local u = {
            _idx = idx,
            _name = opts.name or "npc_test",
            _team = opts.team or 2,
            _pos = opts.pos or Vec(0, 0, 128),
            _fwd = opts.fwd or Vec(1, 0, 0),
            _hp = opts.hp or 1000,
            _maxHp = opts.maxHp or opts.hp or 1000,
            _alive = opts.alive ~= false,
            _null = false,
            _level = opts.level or 1,
            _baseStr = opts.baseStr or 25,
            _sourceBonusStr = opts.sourceBonusStr or 0,
            _mods = {},
            _abilities = {},
            _abilityOrder = {},
            _channeling = opts.channeling == true,
            _interruptedCount = 0,
            _noDraw = false,
            _scale = 1,
            _owner = opts.owner,
            _playerId = opts.playerId or 0,
            _casts = {},
            _swaps = {},
            winterFoe = opts.winterFoe == true,
            boss = opts.boss == true,
            captain = opts.captain == true,
            elite = opts.elite == true,
        }
        for _, ab in ipairs(opts.abilities or {}) do
            u._abilities[ab._name] = ab
            u._abilityOrder[#u._abilityOrder + 1] = ab._name
        end
        u.entindex = function(self) return self._idx end
        u.IsNull = function(self) return self._null end
        u.IsAlive = function(self) return not self._null and self._alive end
        u.GetUnitName = function(self) return self._name end
        u.GetTeamNumber = function(self) return self._team end
        u.GetPlayerOwnerID = function(self) return self._playerId end
        u.IsRealHero = function() return opts.isHero == true end
        u.IsAncient = function() return false end
        u.IsOutOfGame = function() return false end
        u.IsStunned = function() return false end
        u.IsHexed = function() return false end
        u.IsChanneling = function(self) return self._channeling end
        u.InterruptChannel = function(self) self._interruptedCount = self._interruptedCount + 1; self._channeling = false end
        u.IsCurrentlyHorizontalMotionControlled = function() return false end
        u.IsCurrentlyVerticalMotionControlled = function() return false end
        u.GetAbsOrigin = function(self) return self._pos end
        u.SetAbsOrigin = function(self, p) self._pos = Vec(p.x, p.y, p.z) end
        u.GetForwardVector = function(self) return self._fwd end
        u.SetForwardVector = function(self, f) self._fwd = f end
        u.GetHealth = function(self) return self._hp end
        u.GetMaxHealth = function(self) return self._maxHp end
        u.GetHealthPercent = function(self) return (self._hp / self._maxHp) * 100 end
        u.GetLevel = function(self) return self._level end
        u.HeroLevelUp = function(self, _) self._level = self._level + 1 end
        u.GetBaseStrength = function(self) return self._baseStr end
        u.GetStrength = function(self)
            local modStr = 0
            for _, m in pairs(self._mods) do
                if m.GetModifierBonusStats_Strength then modStr = modStr + (m:GetModifierBonusStats_Strength() or 0) end
            end
            return self._baseStr + self._sourceBonusStr + modStr
        end
        u.CalculateStatBonus = function(self, _) self._statCalcCount = (self._statCalcCount or 0) + 1 end
        u.AddNoDraw = function(self) self._noDraw = true end
        u.RemoveNoDraw = function(self) self._noDraw = false end
        u.SetOwner = function(self, o) self._owner = o end
        u.SetIdleAcquire = function() end
        u.SetOriginalModel = function() end
        u.SetModel = function() end
        u.SetModelScale = function(self, s) self._scale = s end
        u.Kill = function(self, _, _) self._alive = false; self._hp = 0 end
        u.EmitSound = function(self, name)
            sounds[#sounds + 1] = { action = "emit", name = name, unit = self, time = now }
        end
        u.StopSound = function(self, name)
            sounds[#sounds + 1] = { action = "stop", name = name, unit = self, time = now }
        end
        u.FindAbilityByName = function(self, name) return self._abilities[name] end
        u.AddAbility = function(self, name)
            local ab = makeAbility(name, 0, { hidden = true, activated = false })
            self._abilities[name] = ab
            self._abilityOrder[#self._abilityOrder + 1] = name
            return ab
        end
        u.SwapAbilities = function(self, a, b, showA, showB)
            self._swaps[#self._swaps + 1] = { a = a, b = b, showA = showA, showB = showB }
            if self._abilities[a] then self._abilities[a]:SetHidden(not showA) end
            if self._abilities[b] then self._abilities[b]:SetHidden(not showB) end
        end
        u.CastAbilityOnPosition = function(self, pos, ab, pid)
            self._casts[#self._casts + 1] = { pos = pos, ability = ab, name = ab and ab:GetAbilityName(), pid = pid, forceHook = self.wcForceHook }
            self.wcForceHook = nil
        end
        u.CastAbilityOnTarget = function(self, tgt, ab, pid)
            self._casts[#self._casts + 1] = { target = tgt, ability = ab, name = ab and ab:GetAbilityName(), pid = pid }
        end
        u.CastAbilityNoTarget = function(self, ab, pid)
            self._casts[#self._casts + 1] = { ability = ab, name = ab and ab:GetAbilityName(), pid = pid }
        end
        u.MoveToPosition = function(self, pos) self._lastMove = pos end
        u.MoveToTargetToAttack = function(self, tgt) self._lastAttack = tgt end
        u.FaceTowards = function() end
        u.HasModifier = function(self, name) return self._mods[name] ~= nil end
        u.FindModifierByName = function(self, name) return self._mods[name] end
        u.RemoveModifierByName = function(self, name) self._mods[name] = nil end
        u.AddNewModifier = function(self, caster, ability, name, kv)
            local cls = _G[name]
            local mod = {
                _name = name,
                _parent = self,
                _caster = caster,
                _ability = ability,
                _stacks = 0,
                GetStackCount = function(s) return s._stacks end,
                SetStackCount = function(s, n) s._stacks = n end,
                Destroy = function(s) if self._mods[name] == s then self._mods[name] = nil end end,
                IsNull = function() return false end,
            }
            if cls then setmetatable(mod, { __index = cls }) end
            if mod.OnCreated then mod:OnCreated(kv or {}) end
            self._mods[name] = mod
            return mod
        end
        entities[idx] = u
        unitList[#unitList + 1] = u
        return u
    end

    saveAndSet("SpawnEntityFromTableSynchronous", function(cls, kv)
        local e = { _cls = cls, _kv = kv, _null = false, IsNull = function(s) return s._null end, FollowEntity = function() end }
        return e
    end)

    local nextCreatedUnit = nil
    saveAndSet("CreateUnitByName", function(name, pos, _, _, owner, team)
        if nextCreatedUnit then
            local u = nextCreatedUnit
            nextCreatedUnit = nil
            u._pos = pos
            u._owner = owner
            u._team = team
            return u
        end
        return makeUnit({
            name = name, pos = pos, owner = owner, team = team, isHero = true,
            abilities = {
                makeAbility("pudge_meat_hook", 0),
                makeAbility("pudge_rot", 0),
                makeAbility("pudge_flesh_heap", 0),
                makeAbility("pudge_dismember", 0),
            },
        })
    end)

    package.loaded["winter.trace"] = {
        event = function() end,
        particleCreate = function() end,
        particlePop = function() end,
        particleDestroy = function() end,
        entityCreate = function() end,
        entityRemove = function() end,
    }
    package.loaded["winter.arena"] = {
        registerCombatAlly = function(s) registeredAllies[#registeredAllies + 1] = s end,
        unregisterCombatAlly = function(s) unregisteredAllies[#unregisteredAllies + 1] = s end,
    }

    local function stepTime(dt)
        now = now + dt
        local ran = true
        local guard = 0
        while ran and guard < 40 do
            ran = false
            guard = guard + 1
            for name, th in pairs(thinks) do
                if now >= th.due then
                    thinks[name] = nil
                    local ok, nextDelay = pcall(th.fn)
                    assert(ok, "think error (" .. tostring(name) .. "): " .. tostring(nextDelay))
                    if type(nextDelay) == "number" then
                        thinks[name] = { fn = th.fn, due = now + nextDelay }
                    end
                    ran = true
                end
            end
        end
    end

    local function activeParticleCount()
        local n = 0
        for _, p in pairs(particles) do
            if p.alive then n = n + 1 end
        end
        return n
    end

    local function soundBalance(unit, soundName)
        local emits, stops = 0, 0
        for _, s in ipairs(sounds) do
            if s.unit == unit and s.name == soundName then
                if s.action == "emit" then emits = emits + 1
                elseif s.action == "stop" then stops = stops + 1 end
            end
        end
        return emits, stops
    end

    return {
        Vec = Vec,
        makeUnit = makeUnit,
        makeAbility = makeAbility,
        stepTime = stepTime,
        activeParticleCount = activeParticleCount,
        soundBalance = soundBalance,
        setNextCreatedUnit = function(u) nextCreatedUnit = u end,
        setNow = function(t) now = t end,
        getNow = function() return now end,
        restore = restore,
        particles = particles,
        particleLog = particleLog,
        doubleDestroyed = doubleDestroyed,
        findRadiusCalls = findRadiusCalls,
        damageEvents = damageEvents,
        sounds = sounds,
        linkedModifiers = linkedModifiers,
        registeredAllies = registeredAllies,
        unregisteredAllies = unregisteredAllies,
        removedEntities = removedEntities,
    }
end

local function run()
    local env = makeMockEnv()
    local ok, err = pcall(function()
        local X = require("winter.pack_common")
        X.fx.rot = "particles/units/heroes/hero_pudge/pudge_rot.vpcf"
        X.fx.hookhit = "particles/units/heroes/hero_pudge/pudge_meathook_impact.vpcf"
        local C = require("winter.second_cfg").pudge
        local P = require("winter.second_pudge")
        require("winter.combat") -- loads modifier_wc_gas
        local PJ = require("winter.ai.pudge_junior_ai")

        -- ------------------------------------------------------------------
        -- 1. LinkLuaModifier & modifier metadata checks
        -- ------------------------------------------------------------------
        assert(env.linkedModifiers["modifier_wc_pudge_innate"] and env.linkedModifiers["modifier_wc_pudge_innate"].file == "wc_second",
            "modifier_wc_pudge_innate must be linked to wc_second")
        assert(env.linkedModifiers["modifier_wc_rot_self"] and env.linkedModifiers["modifier_wc_rot_self"].file == "wc_second",
            "modifier_wc_rot_self must be linked to wc_second")
        assert(env.linkedModifiers["modifier_wc_rot_slow_bonus"] and env.linkedModifiers["modifier_wc_rot_slow_bonus"].file == "wc_second",
            "modifier_wc_rot_slow_bonus must be linked to wc_second")
        assert(C.cloud == 6.0, "KB §17.3.3: Pudge Rot stationary cloud duration C.cloud must be 6.0s, got " .. tostring(C.cloud))
        assert(modifier_wc_gas:IsDebuff() == true, "modifier_wc_gas:IsDebuff() must return true")
        assert(modifier_wc_gas:GetTexture() == "pudge_rot", "modifier_wc_gas:GetTexture() must return 'pudge_rot'")
        assert(modifier_wc_rot_self:IsDebuff() == true, "modifier_wc_rot_self:IsDebuff() must return true")
        assert(modifier_wc_rot_self:GetTexture() == "pudge_rot", "modifier_wc_rot_self:GetTexture() must return 'pudge_rot'")
        assert(modifier_wc_rot_self:GetModifierHealAmplify_PercentageTarget() == P.CFG.rotHealReductionPct,
            "modifier_wc_rot_self must return configured rotHealReductionPct")
        assert(modifier_wc_rot_self:GetModifierHPRegenAmplify_Percentage() == P.CFG.rotRegenReductionPct,
            "modifier_wc_rot_self must return configured rotRegenReductionPct")

        -- ------------------------------------------------------------------
        -- 2. Innate +50% Strength from sources (no feedback loop!)
        -- ------------------------------------------------------------------
        assert(P.computeInnateBonusStr(25, 25, 0) == 0, "Base STR only must give 0 innate bonus")
        assert(P.computeInnateBonusStr(25, 50, 0) == 13, "25 source STR must give +13 innate bonus (50% rounded)")
        assert(P.computeInnateBonusStr(25, 63, 13) == 13, "Re-evaluating with applied=13 must stay 13 (no feedback loop)")
        assert(P.computeInnateBonusStr(25, 66, 13) == 14, "+3 extra source STR (28 total) must yield +14")
        assert(P.computeInnateBonusStr(25, 42, 14) == 2, "Dropping +25 item leaving +3 STR must drop bonus to +2")

        local pudge = env.makeUnit({
            name = "npc_dota_hero_pudge", team = 2, isHero = true,
            pos = env.Vec(0, 0, 128), fwd = env.Vec(1, 0, 0),
            hp = 2000, baseStr = 25, sourceBonusStr = 25, level = 6,
            abilities = {
                env.makeAbility("pudge_meat_hook", 2, { specials = { hook_speed = 1450, hook_width = 100, damage = 180 } }),
                env.makeAbility("pudge_rot", 2, { specials = { rot_radius = 250, rot_damage = 60 } }),
                env.makeAbility("pudge_flesh_heap", 1),
                env.makeAbility("pudge_dismember", 1),
            },
        })
        local m = {
            h = pudge, kind = "pudge", on = { 0, 0, 0, 0 },
            arena = { units = {}, foes = {} },
            _stacks = 0,
            GetStackCount = function(s) return s._stacks end,
            SetStackCount = function(s, n) s._stacks = n end,
        }
        for _ = 1, 10 do
            P.tick(m)
            env.stepTime(0.25)
        end
        local innateMod = pudge:FindModifierByName("modifier_wc_pudge_innate")
        assert(innateMod and innateMod:GetStackCount() == 13,
            "Innate STR bonus must stabilize at 13 over 10 ticks, got: " .. tostring(innateMod and innateMod:GetStackCount()))
        assert(pudge:GetStrength() == 63, "Total STR must be 25+25+13=63, got: " .. tostring(pudge:GetStrength()))
        -- Add +3 source STR -> stabilizes at +14
        pudge._sourceBonusStr = 28
        P.tick(m)
        P.tick(m)
        assert(innateMod:GetStackCount() == 14 and pudge:GetStrength() == 67,
            "Adding +3 source STR must stabilize bonus at 14 (total 67)")

        -- ------------------------------------------------------------------
        -- 3. G2 Rot passive VFX/SFX/debuff, cloud radius match & C.cloud dur
        -- ------------------------------------------------------------------
        local ally = env.makeUnit({
            name = "npc_dota_hero_sven", team = 2, isHero = true,
            pos = env.Vec(320, 0, 128), hp = 1500,
        })
        local foeInOuterCloud = env.makeUnit({
            name = "npc_winter_wolf", team = 3, winterFoe = true,
            pos = env.Vec(320, 0, 128), hp = 1000,
        })
        m.on[2] = 1
        local rotAb = pudge:FindAbilityByName("pudge_rot")
        rotAb:ToggleAbility() -- trigger active gas push on next tick
        local dmgBefore = #env.damageEvents
        local findBefore = #env.findRadiusCalls
        local pudgeHpBefore = pudge:GetHealth()
        env.stepTime(C.tick + 0.01)
        P.tick(m)

        assert(m.rotFx ~= nil and env.particles[m.rotFx].alive, "Passive Rot must attach live FX on Pudge")
        assert(env.particles[m.rotFx].path == "particles/units/heroes/hero_pudge/pudge_rot.vpcf",
            "Passive Rot must use hero_pudge/pudge_rot.vpcf")
        assert(env.particles[m.rotFx].attach == PATTACH_ABSORIGIN_FOLLOW,
            "Passive Rot FX must attach with PATTACH_ABSORIGIN_FOLLOW")
        assert(pudge:HasModifier("modifier_wc_rot_self"), "Passive Rot must apply modifier_wc_rot_self on Pudge")
        assert(pudge:GetHealth() == pudgeHpBefore, "Passive Rot must NOT deal self-damage to Pudge")

        local emitsOn, _ = env.soundBalance(pudge, "Hero_Pudge.Rot")
        assert(emitsOn == 0,
            "Package 5 §14: Passive Rot must emit 0 Hero_Pudge.Rot sounds, got emit=" .. emitsOn)

        assert(#m.gas == 1, "Active gas push must spawn exactly 1 stationary cloud")
        local cloud = m.gas[1]
        local expectedCloudR = math.max(P.CFG.rotCloudRadiusMin, C.radius * P.CFG.rotCloudRadiusMult)
        assert(cloud.r == expectedCloudR, "Cloud radius must match formula: " .. tostring(cloud.r))
        assert(env.particles[cloud.fx].cps[1].x == cloud.r,
            "Cloud visual CP1 radius must match cloud.r (" .. tostring(cloud.r) .. ")")
        assert(math.abs((cloud.at - env.getNow()) - C.cloud) < 0.001,
            "Cloud duration must use configured C.cloud (" .. tostring(C.cloud) .. "), got " .. tostring(cloud.at - env.getNow()))

        -- Verify gameplay query used c.r (380), NOT C.radius (210)
        local cloudQuery = nil
        for i = findBefore + 1, #env.findRadiusCalls do
            if env.findRadiusCalls[i].targetTeam == DOTA_UNIT_TARGET_TEAM_BOTH then
                cloudQuery = env.findRadiusCalls[i]
            end
        end
        assert(cloudQuery and cloudQuery.radius == cloud.r,
            "Cloud gameplay query radius must equal visual cloud.r (" .. tostring(cloud.r) .. "), got " .. tostring(cloudQuery and cloudQuery.radius))
        assert(foeInOuterCloud:HasModifier("modifier_wc_gas"),
            "Enemy at 320u (inside 380u cloud, outside old 210u) must receive modifier_wc_gas")
        assert(foeInOuterCloud:FindModifierByName("modifier_wc_gas"):GetModifierMoveSpeedBonus_Percentage() == -C.slow,
            "Enemy in cloud must get full -C.slow")
        assert(ally:HasModifier("modifier_wc_gas"),
            "Ally at 320u must receive modifier_wc_gas slow")
        assert(ally:FindModifierByName("modifier_wc_gas"):GetModifierMoveSpeedBonus_Percentage() == -C.slow / 2,
            "Ally in cloud must get half slow (-C.slow/2)")
        assert(ally:GetHealth() == 1500, "Ally in cloud must take ZERO damage")
        assert(#env.damageEvents > dmgBefore and foeInOuterCloud:GetHealth() < 1000,
            "Enemy in outer cloud band must take cloud damage")

        -- pudge_6 (+6 pp slow) must apply to BOTH passive Rot aura AND stationary cloud (not allies!)
        local savedSf = package.loaded["winter.snowflakes"]
        package.loaded["winter.snowflakes"] = { getStat = function(_, k) return k == "pudge_6" and 6 or 0 end }
        local foeNear = env.makeUnit({
            name = "npc_winter_wolf_near", team = 3, winterFoe = true,
            pos = env.Vec(100, 0, 128), hp = 1000,
        })
        env.stepTime(C.tick + 0.01)
        P.tick(m)
        local auraSlowMod = foeNear:FindModifierByName("modifier_wc_rot_slow_bonus")
        assert(auraSlowMod ~= nil and auraSlowMod:GetModifierMoveSpeedBonus_Percentage() == -6,
            "pudge_6 must attach modifier_wc_rot_slow_bonus (-6%) on passive Rot aura targets")
        local auraSlowClient = setmetatable({}, { __index = modifier_wc_rot_slow_bonus })
        auraSlowClient:HandleCustomTransmitterData(auraSlowMod:AddCustomTransmitterData())
        assert(auraSlowClient:GetModifierMoveSpeedBonus_Percentage() == -6, "modifier_wc_rot_slow_bonus transmitter round-trip must preserve -6%")
        local zeroSlowMod = setmetatable({}, { __index = modifier_wc_rot_slow_bonus })
        zeroSlowMod:OnCreated({ slow_pct = 0 })
        assert(zeroSlowMod:GetModifierMoveSpeedBonus_Percentage() == 0, "Zero slow_pct must return 0 (never -0)")
        assert(foeInOuterCloud:FindModifierByName("modifier_wc_gas"):GetModifierMoveSpeedBonus_Percentage() == -(C.slow + 6),
            "pudge_6 must add +6 slow to stationary cloud enemy slow")
        assert(ally:FindModifierByName("modifier_wc_gas"):GetModifierMoveSpeedBonus_Percentage() == -C.slow / 2,
            "pudge_6 must NOT increase ally half-slow in stationary cloud")
        package.loaded["winter.snowflakes"] = savedSf

        -- wc_reverse_hook non-alt cast must forward cursor position via h:SetCursorPosition before o:OnSpellStart()
        local fwdCursor, nativeHookCalls = nil, 0
        pudge.SetCursorPosition = function(_, pos) fwdCursor = pos end
        local nativeHook = pudge:FindAbilityByName("pudge_meat_hook")
        nativeHook.OnSpellStart = function() nativeHookCalls = nativeHookCalls + 1 end
        local revAb = setmetatable({
            GetCaster = function() return pudge end,
            ShouldAltCast = function() return false end,
            GetCursorPosition = function() return env.Vec(777, -123, 128) end,
        }, { __index = wc_reverse_hook })
        revAb:OnSpellStart()
        assert(nativeHookCalls == 1 and fwdCursor and fwdCursor.x == 777 and fwdCursor.y == -123,
            "Non-alt wc_reverse_hook must forward cursor position via SetCursorPosition before native o:OnSpellStart()")
        pudge.SetCursorPosition = nil

        -- Alt-cast reverse hook pull respects GridNav & motion-controller interrupt without escaping court bounds
        local ArenaCfg = require("winter.arena_cfg")
        local lim = ArenaCfg.courtLimit()
        local savedFindLine = rawget(_G, "FindUnitsInLine")
        local savedGridNav = rawget(_G, "GridNav")
        local savedFxHook = X.fx.hook
        local savedHmc = pudge.IsCurrentlyHorizontalMotionControlled
        X.fx.hook = "particles/units/heroes/hero_pudge/pudge_meathook.vpcf"
        local outTarget = env.makeUnit({ name = "npc_winter_wolf_edge", team = 3, winterFoe = true, pos = env.Vec(lim + 300, 0, 128), hp = 1000 })
        pudge:SetAbsOrigin(env.Vec(lim - 20, 0, 128))
        pudge:SetForwardVector(env.Vec(1, 0, 0))
        pudge.ScriptLookupAttachment = function() return 0 end
        pudge.GetCastRangeBonus = function() return 0 end
        rawset(_G, "FindUnitsInLine", function() return { outTarget } end)
        local altHook = setmetatable({
            GetCaster = function() return pudge end,
            ShouldAltCast = function() return true end,
            GetCursorPosition = function() return env.Vec(lim + 300, 0, 128) end,
            GetCastRange = function() return 1000 end,
        }, { __index = wc_reverse_hook })
        altHook:OnSpellStart()
        for _ = 1, 20 do env.stepTime(0.05) end
        assert(pudge:GetAbsOrigin().x <= lim + 0.01, "Alt-cast reverse hook pull must never clip Pudge past ArenaCfg.courtLimit(), got x=" .. tostring(pudge:GetAbsOrigin().x))
        -- Also abort pull immediately if Pudge becomes horizontally motion-controlled
        pudge:SetAbsOrigin(env.Vec(0, 0, 128))
        outTarget:SetAbsOrigin(env.Vec(400, 0, 128))
        pudge.IsCurrentlyHorizontalMotionControlled = function() return true end
        altHook:OnSpellStart()
        env.stepTime(0.10)
        assert(pudge:GetAbsOrigin().x == 0, "Alt-cast reverse hook pull must abort when IsCurrentlyHorizontalMotionControlled() is true")
        pudge.IsCurrentlyHorizontalMotionControlled = savedHmc
        rawset(_G, "FindUnitsInLine", savedFindLine)
        rawset(_G, "GridNav", savedGridNav)
        X.fx.hook = savedFxHook
        outTarget._alive = false
        outTarget._null = true
        pudge:SetAbsOrigin(env.Vec(0, 0, 128))
        pudge:SetForwardVector(env.Vec(1, 0, 0))

        -- Disable passive Rot -> VFX, modifier_wc_rot_self cleaned up cleanly (still 0 Hero_Pudge.Rot emits)
        m.on[2] = 0
        P.tick(m)
        assert(m.rotFx == nil and not pudge:HasModifier("modifier_wc_rot_self"),
            "Disabling Rot gift must stop passive FX and remove modifier_wc_rot_self")
        local emitsOff, _ = env.soundBalance(pudge, "Hero_Pudge.Rot")
        assert(emitsOff == 0, "Passive Rot must keep 0 Hero_Pudge.Rot emits after disabling")

        -- Re-enable then verify death stops passive Rot cleanly
        m.on[2] = 1
        env.stepTime(C.tick + 0.01)
        P.tick(m)
        assert(m.rotFx ~= nil and pudge:HasModifier("modifier_wc_rot_self"))
        pudge._alive = false
        P.tick(m)
        assert(m.rotFx == nil and not pudge:HasModifier("modifier_wc_rot_self"),
            "Pudge death must stop passive Rot FX and remove modifier_wc_rot_self")
        local emitsDead, _ = env.soundBalance(pudge, "Hero_Pudge.Rot")
        assert(emitsDead == 0, "Passive Rot must keep 0 Hero_Pudge.Rot emits after death")

        -- Cleanup tears down cloud FX and innate modifier with 0 active FX & 0 double-destroys
        pudge._alive = true
        P.cleanup(m, "switch")
        assert(env.activeParticleCount() == 0, "P.cleanup must destroy all active FX, left: " .. env.activeParticleCount())
        assert(#env.doubleDestroyed == 0, "Zero particles may be double-destroyed, got: " .. #env.doubleDestroyed)
        assert(not pudge:HasModifier("modifier_wc_pudge_innate") and m.innateBonusStr == 0,
            "P.cleanup('switch') must clear modifier_wc_pudge_innate and m.innateBonusStr")

        -- ------------------------------------------------------------------
        -- 4. G3 Devour must NOT call InterruptChannel on pudge_dismember
        -- ------------------------------------------------------------------
        pudge._channeling = true
        pudge._interruptedCount = 0
        local dismember = pudge:FindAbilityByName("pudge_dismember")
        local creep = env.makeUnit({
            name = "npc_winter_wolf", team = 3, winterFoe = true,
            pos = env.Vec(150, 0, 128), hp = 500,
        })
        m.arena = { units = { creep }, foes = { creep } }
        P.eat(m, creep, dismember, { noInterrupt = true })
        assert(creep.wcInside == true and creep._noDraw == true and #m.belly == 1,
            "P.eat must swallow ordinary unit into belly")
        env.stepTime(1.0)
        assert(pudge._interruptedCount == 0 and pudge:IsChanneling() == true,
            "P.eat must NOT call InterruptChannel() on active pudge_dismember channel")

        -- Also without opts table (backward-compat callers)
        local creep2 = env.makeUnit({ name = "npc_winter_wolf", team = 3, winterFoe = true, pos = env.Vec(150, 0, 128), hp = 500 })
        m.arena.units[#m.arena.units + 1] = creep2
        m.arena.foes[#m.arena.foes + 1] = creep2
        P.eat(m, creep2, dismember)
        env.stepTime(1.0)
        assert(pudge._interruptedCount == 0 and pudge:IsChanneling() == true,
            "P.eat (no opts) must still NEVER interrupt pudge_dismember")

        -- Rejects bosses
        local bossUnit = env.makeUnit({ name = "npc_winter_ogre_brute", team = 3, winterFoe = true, boss = true, hp = 5000 })
        P.eat(m, bossUnit, dismember)
        assert(not bossUnit.wcInside and #m.belly == 2, "P.eat must reject bosses")

        -- Digest grants +C.str permanent STR; death spits remaining unit alive
        m.belly[1].at = env.getNow()
        P.empty(m)
        assert(m:GetStackCount() == C.str and not creep:IsAlive(), "Digest must kill swallowed unit and grant +C.str STR")
        P.empty(m, "death")
        assert(creep2:IsAlive() and not creep2.wcInside and not creep2._noDraw,
            "Death spit-out must return undigested unit alive & visible")

        -- ------------------------------------------------------------------
        -- 5. Pudge Junior: hook swap/CD sync, parallel lane -> direct aim,
        --    boss Lua-attack threats, father imitation, and clean teardown
        -- ------------------------------------------------------------------
        local R = { modules = {}, X = X, mod = function() return {} end }
        require("winter.companions")(R)
        local Comp = R.modules.pudge

        local father = env.makeUnit({
            name = "npc_dota_hero_pudge", team = 2, isHero = true,
            pos = env.Vec(250, 10, 128), fwd = env.Vec(1, 0, 0),
            level = 6, hp = 2000,
            abilities = {
                env.makeAbility("pudge_meat_hook", 2, { hidden = true, activated = false }),
                env.makeAbility("wc_reverse_hook", 2, { hidden = false, activated = true, altCast = true }),
                env.makeAbility("pudge_rot", 2),
                env.makeAbility("pudge_flesh_heap", 1),
                env.makeAbility("pudge_dismember", 1),
            },
        })
        local son = env.makeUnit({
            name = "npc_dota_hero_pudge", team = 2, isHero = true,
            pos = env.Vec(0, 260, 128), fwd = env.Vec(1, 0, 0),
            level = 1, hp = 1500,
            abilities = {
                env.makeAbility("pudge_meat_hook", 0),
                env.makeAbility("pudge_rot", 0),
                env.makeAbility("pudge_flesh_heap", 0),
                env.makeAbility("pudge_dismember", 0),
            },
        })
        env.setNextCreatedUnit(son)
        local cm = { h = father, on = { 1, 0, 0, 1 } }
        Comp.tick(cm, nil, father, cm.on)
        assert(cm.son == son and cm.sonHookSwap == true, "Comp.tick must spawn Junior and swap wc_reverse_hook when G1 ON")
        local sonBase = son:FindAbilityByName("pudge_meat_hook")
        local sonAlt = son:FindAbilityByName("wc_reverse_hook")
        assert(sonBase:IsHidden() and not sonBase:IsActivated(), "Swapped pudge_meat_hook must be hidden/inactive")
        assert(not sonAlt:IsHidden() and sonAlt:IsActivated() and sonAlt:GetLevel() == 2,
            "Swapped wc_reverse_hook must be unhidden, active, and synced to level 2")

        -- Cooldown desync check: wc_reverse_hook on CD (5s), base off CD (0s) -> MUST report cooldown!
        sonBase:EndCooldown()
        sonAlt:StartCooldown(5.0)
        local okCd, whyCd = PJ.castHookOn({ son = son, father = father }, env.Vec(600, 0, 128), true)
        assert(not okCd and whyCd == "cooldown", "castHookOn must respect wc_reverse_hook CD (no desync)")
        -- Now wc_reverse_hook ready, base on CD -> MUST cast wc_reverse_hook!
        sonBase:StartCooldown(9.0)
        sonAlt:EndCooldown()
        son._casts = {}
        local okCast, _ = PJ.castHookOn({ son = son, father = father }, env.Vec(600, 0, 128), true)
        assert(okCast and #son._casts == 1 and son._casts[1].name == "wc_reverse_hook" and son._casts[1].forceHook == true,
            "castHookOn must cast swapped wc_reverse_hook with wcForceHook=true")

        -- Toggle G1 off -> transfers remaining CD from wc_reverse_hook back to pudge_meat_hook!
        sonAlt:StartCooldown(4.2)
        sonBase:EndCooldown()
        cm.on[1] = 0
        cm.nextSon = 0
        Comp.tick(cm, nil, father, cm.on)
        assert(cm.sonHookSwap == false and not sonBase:IsHidden() and sonBase:IsActivated(),
            "Disabling G1 must swap back to pudge_meat_hook")
        assert(math.abs(sonBase:GetCooldownTimeRemaining() - 4.2) < 0.01,
            "Swapping back must transfer wc_reverse_hook cooldown (4.2s) to pudge_meat_hook")
        assert(sonAlt:IsHidden() and not sonAlt:IsActivated(), "Disabled wc_reverse_hook must be hidden/inactive")

        -- Parallel flank lane -> direct hook aim at enemy (NEVER 145u beside stationary enemy!)
        local enemy = env.makeUnit({
            name = "npc_winter_wolf", team = 3, winterFoe = true,
            pos = env.Vec(600, 0, 128), hp = 900,
        })
        sonBase:EndCooldown()
        local clock = 20.0
        local ai = PJ.createAI({ timeFn = function() return clock end })
        son._pos = env.Vec(0, 260, 128)
        local assistCtx = {
            now = clock, son = son, father = father, fatherFwd = env.Vec(1, 0, 0),
            fatherHookAt = clock - 0.5, fatherHookTarget = enemy,
            enemies = { enemy }, allies = { father }, nearestEnemy = enemy,
            hazards = {}, hpPct = 100,
        }
        local bestAssist = PJ.selectBestHook(assistCtx, PJ.cfg)
        assert(bestAssist and bestAssist.eval.reason == "parallel_assist_hook", "selectBestHook must preserve parallel_assist_hook")
        assert(math.abs(bestAssist.eval.aimPos.y - enemy._pos.y) == PJ.cfg.hookParallelOffset,
            "selectBestHook must preserve hookParallelOffset aimPos for check_hero_polish.lua")
        assert(bestAssist.eval.directClear == false, "Direct line from (0,260)->(600,0) must be marked blocked by father at (250,10)")
        local actFlank = ai:step(assistCtx)
        assert(actFlank == "reposition_for_hook",
            "Junior must reposition onto parallel flanking lane instead of throwing hook 145u off target, got: " .. tostring(actFlank))
        assert(son._lastMove and math.abs(son._lastMove.y - 405) < 5,
            "Junior must move to parallel flank lane y=405, got: " .. tostring(son._lastMove and son._lastMove.y))

        -- Once on clear flanking lane (0, 405), cast_hook must aim DIRECTLY at enemy (600, 0)!
        ai:reset(nil)
        son._pos = env.Vec(0, 405, 128)
        son._casts = {}
        clock = clock + 1.0
        assistCtx.now = clock
        local actHook = ai:step(assistCtx)
        assert(actHook == "cast_hook" and #son._casts == 1,
            "Junior on clear parallel lane must cast_hook, got: " .. tostring(actHook))
        assert(math.abs(son._casts[1].pos.x - 600) < 1 and math.abs(son._casts[1].pos.y - 0) < 1,
            "Junior hook MUST aim directly at enemy (600,0), NOT offset by 145u! got: (" ..
            tostring(son._casts[1].pos.x) .. "," .. tostring(son._casts[1].pos.y) .. ")")

        -- Boss Lua-attack threat perception
        local bossFoe = env.makeUnit({
            name = "npc_winter_ogre_brute", team = 3, winterFoe = true, boss = true,
            pos = env.Vec(100, 100, 128), hp = 5000,
        })
        bossFoe.activeAttack = { id = "brute_leap", pos = env.Vec(50, 380, 128), radius = 260, severity = 3.5 }
        local th1 = PJ.findActiveThreat({ son = son, enemies = { bossFoe }, hazards = {} }, PJ.cfg)
        assert(th1 and th1.kind == "boss_lua_attack" and th1.id == "lua_atk_brute_leap",
            "findActiveThreat must detect boss activeAttack Lua threat")
        bossFoe.activeAttack = nil
        bossFoe.wcBusy = true
        bossFoe._pos = env.Vec(50, 350, 128)
        local th2 = PJ.findActiveThreat({ son = son, enemies = { bossFoe }, hazards = {} }, PJ.cfg)
        assert(th2 and th2.kind == "boss_busy_windup", "findActiveThreat must detect boss wcBusy windup threat")

        -- Father imitation via Comp.recordFatherCast
        Comp.recordFatherCast(cm, "pudge_rot", nil)
        assert(cm.lastFatherRotAt ~= nil, "recordFatherCast must record pudge_rot")
        Comp.recordFatherCast(cm, "pudge_dismember", enemy)
        assert(cm.lastFatherDismemberAt ~= nil and cm.lastFatherDismemberTarget == enemy,
            "recordFatherCast must record pudge_dismember and target")
        Comp.recordFatherCast(cm, "pudge_flesh_heap", nil)
        assert(cm.lastFatherFleshHeapAt ~= nil, "recordFatherCast must record pudge_flesh_heap")

        ai:reset(nil)
        local heapCtx = {
            now = env.getNow() + 0.3, son = son, father = father, fatherFwd = env.Vec(1, 0, 0),
            fatherFleshHeapAt = cm.lastFatherFleshHeapAt,
            enemies = {}, allies = { father }, hazards = {}, hpPct = 100,
        }
        local actHeap = ai:step(heapCtx)
        assert(actHeap == "cast_flesh_heap", "Junior must imitate father's recent Flesh Heap even out of combat, got: " .. tostring(actHeap))

        -- Clean teardown via Comp.cleanup(m)
        local sonRot = son:FindAbilityByName("pudge_rot")
        sonRot._toggle = true
        son:AddNewModifier(son, sonRot, "modifier_pudge_rot", {})
        local prevUnreg = #env.unregisteredAllies
        Comp.cleanup(cm)
        assert(cm.son == nil and cm.sonAI == nil and cm.sonHookSwap == nil, "Comp.cleanup must clear Junior state")
        assert(sonRot:GetToggleState() == false, "Comp.cleanup must toggle off Junior's Rot")
        assert(not son:HasModifier("modifier_pudge_rot"), "Comp.cleanup must remove modifier_pudge_rot from Junior")
        local _, sonRotStops = env.soundBalance(son, "Hero_Pudge.Rot")
        assert(sonRotStops >= 1, "Comp.cleanup must stop Hero_Pudge.Rot on Junior")
        assert(#env.unregisteredAllies == prevUnreg + 1, "Comp.cleanup must unregister Junior combat ally")
        assert(son:IsNull(), "Comp.cleanup must remove Junior entity")

        print("[WC] check_pudge_r7 passed (Innate +50% STR, G2 Rot FX/radius/debuff, G3 Devour no-interrupt, Junior Hook/Flank/Imitate/Cleanup)")
    end)
    env.restore()
    if not ok then error(err, 0) end
    return true
end

if arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_pudge_r7%.lua$") then
    run()
end

return { run = run }
