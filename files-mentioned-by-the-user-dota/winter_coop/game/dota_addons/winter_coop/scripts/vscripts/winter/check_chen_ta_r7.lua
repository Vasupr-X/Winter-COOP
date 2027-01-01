-- Isolated Lua 5.1 / LuaJIT self-test for Chen & Templar Assassin R7 fixes.
-- Exposes { run = function() ... end } and auto-runs when invoked directly via CLI.

local function makeMockEnv()
    local savedPackageLoaded = {}
    for k, v in pairs(package.loaded) do
        savedPackageLoaded[k] = v
    end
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
            if savedPackageLoaded[k] == nil then
                package.loaded[k] = nil
            end
        end
        for k, v in pairs(savedPackageLoaded) do
            package.loaded[k] = v
        end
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
        if k:match("^winter%.") or k:match("^wc_") then
            package.loaded[k] = nil
        end
    end

    -- Ensure scripts/vscripts is resolvable when run directly
    if arg and arg[0] then
        local selfPath = arg[0]:gsub("\\", "/")
        local winterDir = selfPath:match("^(.*)/winter/check_chen_ta_r7%.lua$")
        if winterDir then
            package.path = winterDir .. "/?.lua;" .. winterDir .. "/?/init.lua;" .. package.path
        end
    end

    local now = 10.0
    local nextEntIdx = 100
    local nextParticleId = 1
    local entities = {}
    local unitList = {}
    local thinks = {}
    local particles = {}
    local particleLog = {}
    local doubleDestroyed = {}
    local damageEvents = {}
    local healEvents = {}
    local sounds = {}
    local linkedModifiers = {}
    local gameEventListeners = {}
    local uniqueSeq = 0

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
        if l < 1e-6 then return Vec(0, 0, 0) end
        return Vec(self.x / l, self.y / l, self.z / l)
    end
    function VecMT:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end

    saveAndSet("Vector", Vec)
    saveAndSet("class", function(base) return base or {} end)
    saveAndSet("IsServer", function() return true end)
    saveAndSet("IsClient", function() return false end)
    saveAndSet("DoUniqueString", function(p) uniqueSeq = uniqueSeq + 1; return (p or "u") .. tostring(uniqueSeq) end)
    saveAndSet("GetGroundPosition", function(v) return Vec(v.x, v.y, v.z or 128) end)
    saveAndSet("GetGroundHeight", function() return 128 end)
    saveAndSet("FindClearSpaceForUnit", function(u, pos) if u and u.SetAbsOrigin then u:SetAbsOrigin(pos) end end)
    saveAndSet("UTIL_Remove", function(u) if u and u.RemoveSelf then u:RemoveSelf() end end)
    saveAndSet("EntIndexToHScript", function(idx) return entities[idx] end)
    saveAndSet("LinkLuaModifier", function(name, file, motion) linkedModifiers[name] = { file = file, motion = motion } end)
    saveAndSet("ListenToGameEvent", function(ev, fn) gameEventListeners[ev] = gameEventListeners[ev] or {}; table.insert(gameEventListeners[ev], fn); return #gameEventListeners[ev] end)
    saveAndSet("EmitSoundOnLocationWithCaster", function(_, s) sounds[#sounds + 1] = s end)
    saveAndSet("PrecacheUnitByNameSync", function() end)
    saveAndSet("PrecacheResource", function() end)
    saveAndSet("RandomInt", function(a, b) return a end)
    saveAndSet("RollPercentage", function() return false end)
    saveAndSet("CreateIllusions", function() return {} end)
    saveAndSet("CreateUnitByName", function() return nil end)

    local enums = {
        DOTA_TEAM_GOODGUYS = 2, DOTA_TEAM_BADGUYS = 3, DOTA_TEAM_NEUTRALS = 4,
        DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1, DOTA_UNIT_TARGET_TEAM_ENEMY = 2, DOTA_UNIT_TARGET_TEAM_BOTH = 3,
        DOTA_UNIT_TARGET_HERO = 1, DOTA_UNIT_TARGET_BASIC = 18,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16,
        DAMAGE_TYPE_PHYSICAL = 1, DAMAGE_TYPE_MAGICAL = 2, DAMAGE_TYPE_PURE = 4,
        DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16,
        PATTACH_WORLDORIGIN = 8, PATTACH_ABSORIGIN_FOLLOW = 1,
        FIND_CLOSEST = 1, FIND_UNITS_EVERYWHERE = -1,
        LUA_MODIFIER_MOTION_NONE = 0,
        UF_SUCCESS = 0, UF_FAIL_CUSTOM = 1,
        ACT_DOTA_ATTACK = 1503,
        MODIFIER_PROPERTY_ATTACK_RANGE_BONUS = 2001,
        MODIFIER_PROPERTY_HEALTH_BONUS = 2002,
        MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE = 2003,
        MODIFIER_PROPERTY_MODEL_SCALE = 2004,
        MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT = 2005,
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS = 2006,
        MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE = 2007,
        MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE = 2008,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 2009,
        MODIFIER_PROPERTY_PROJECTILE_NAME = 2010,
        MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE = 2011,
        MODIFIER_PROPERTY_STATS_STRENGTH_BONUS = 2012,
        MODIFIER_PROPERTY_STATS_AGILITY_BONUS = 2013,
        MODIFIER_PROPERTY_STATS_INTELLECT_BONUS = 2014,
        MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 2015,
        MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING = 2016,
        MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE = 2017,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 2018,
        MODIFIER_PROPERTY_MISS_PERCENTAGE = 2019,
        MODIFIER_PROPERTY_AVOID_DAMAGE = 2020,
        MODIFIER_PROPERTY_MIN_HEALTH = 2021,
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS = 2022,
        MODIFIER_PROPERTY_VISUAL_Z_DELTA = 2023,
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 2024,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT = 2025,
        MODIFIER_PROPERTY_MOVESPEED_LIMIT = 2026,
        MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE = 2027,
        MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS = 2028,
        MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT = 2029,
        MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL = 2030,
        MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE = 2031,
        MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING = 2032,
        MODIFIER_PROPERTY_DISABLE_HEALING = 2033,
        MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = 2034,
        MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE = 2035,
        MODIFIER_PROPERTY_INVISIBILITY_LEVEL = 2036,
        MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL = 2037,
        MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT = 2038,
        MODIFIER_PROPERTY_EVASION_CONSTANT = 2039,
        MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT = 2040,
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_DIRECT_MODIFICATION = 2041,
        MODIFIER_PROPERTY_MANA_BONUS = 2042,
        MODIFIER_PROPERTY_MANA_REGEN_CONSTANT = 2043,
        MODIFIER_PROPERTY_MODEL_CHANGE = 2044,
        MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE = 2045,
        MODIFIER_EVENT_ON_ATTACK = 3001,
        MODIFIER_EVENT_ON_ATTACK_START = 3002,
        MODIFIER_EVENT_ON_ATTACK_LANDED = 3003,
        MODIFIER_EVENT_ON_TAKEDAMAGE = 3004,
        MODIFIER_EVENT_ON_DEATH = 3005,
        MODIFIER_EVENT_ON_HEALTH_GAINED = 3006,
        MODIFIER_EVENT_ON_MANA_GAINED = 3007,
        MODIFIER_EVENT_ON_SPENT_MANA = 3008,
        MODIFIER_EVENT_ON_ABILITY_EXECUTED = 3009,
        MODIFIER_EVENT_ON_ABILITY_FULLY_CAST = 3010,
        MODIFIER_EVENT_ON_ATTACK_FAIL = 3011,
        MODIFIER_EVENT_ON_MODIFIER_ADDED = 3012,
        MODIFIER_STATE_ROOTED = 4001,
        MODIFIER_STATE_COMMAND_RESTRICTED = 4002,
        MODIFIER_STATE_NO_UNIT_COLLISION = 4003,
        MODIFIER_STATE_INVISIBLE = 4004,
        MODIFIER_STATE_DISARMED = 4005,
        MODIFIER_STATE_UNSELECTABLE = 4006,
        MODIFIER_STATE_INVULNERABLE = 4007,
        MODIFIER_STATE_SILENCED = 4008,
        MODIFIER_STATE_OUT_OF_GAME = 4009,
        MODIFIER_STATE_STUNNED = 4010,
        MODIFIER_STATE_TETHERED = 4011,
        MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 4012,
        MODIFIER_STATE_NO_HEALTH_BAR = 4013,
        MODIFIER_STATE_NOT_ON_MINIMAP = 4014,
        MODIFIER_STATE_ATTACK_IMMUNE = 4015,
        MODIFIER_STATE_NIGHTMARED = 4016,
        MODIFIER_STATE_MUTED = 4017,
        MODIFIER_STATE_PASSIVES_DISABLED = 4018,
        MODIFIER_STATE_MAGIC_IMMUNE = 4019,
        MODIFIER_STATE_TAUNTED = 4020,
        MODIFIER_STATE_UNTARGETABLE = 4021,
    }
    for k, v in pairs(enums) do saveAndSet(k, v) end

    local gameMode = {
        SetContextThink = function(_, key, fn, delay)
            if fn == nil then
                thinks[key] = nil
            else
                thinks[key] = { fn = fn, nextAt = now + (delay or 0) }
            end
        end,
    }
    saveAndSet("GameRules", {
        GetGameTime = function() return now end,
        IsGamePaused = function() return false end,
        GetGameModeEntity = function() return gameMode end,
    })

    saveAndSet("ParticleManager", {
        CreateParticle = function(_, path, attach, owner)
            local id = nextParticleId
            nextParticleId = nextParticleId + 1
            local rec = { id = id, path = path, attach = attach, owner = owner, cps = {}, destroyed = false, released = false }
            particles[id] = rec
            particleLog[#particleLog + 1] = rec
            return id
        end,
        SetParticleControl = function(_, id, cp, vec)
            local p = particles[id]
            if p then p.cps[cp] = vec end
        end,
        SetParticleControlEnt = function() end,
        DestroyParticle = function(_, id)
            local p = particles[id]
            if not p then return end
            if p.destroyed then
                doubleDestroyed[#doubleDestroyed + 1] = { id = id, op = "destroy" }
            end
            p.destroyed = true
        end,
        ReleaseParticleIndex = function(_, id)
            local p = particles[id]
            if not p then return end
            if p.released then
                doubleDestroyed[#doubleDestroyed + 1] = { id = id, op = "release" }
            end
            p.released = true
        end,
    })

    saveAndSet("FindUnitsInRadius", function(teamNum, pos, _, radius, targetTeam)
        local out = {}
        for _, u in ipairs(unitList) do
            if not u._null and u._alive then
                local okTeam = (targetTeam == enums.DOTA_UNIT_TARGET_TEAM_BOTH)
                    or (targetTeam == enums.DOTA_UNIT_TARGET_TEAM_ENEMY and u._team ~= teamNum)
                    or (targetTeam == enums.DOTA_UNIT_TARGET_TEAM_FRIENDLY and u._team == teamNum)
                if okTeam and (radius == enums.FIND_UNITS_EVERYWHERE or (u._pos - pos):Length2D() <= (radius or 0)) then
                    out[#out + 1] = u
                end
            end
        end
        return out
    end)

    saveAndSet("FindUnitsInLine", function(teamNum, startPos, endPos, _, width, targetTeam)
        local out = {}
        local seg = endPos - startPos
        local segLenSq = seg.x * seg.x + seg.y * seg.y
        local halfW = tonumber(width) or 0
        for _, u in ipairs(unitList) do
            if not u._null and u._alive then
                local okTeam = (targetTeam == enums.DOTA_UNIT_TARGET_TEAM_BOTH)
                    or (targetTeam == enums.DOTA_UNIT_TARGET_TEAM_ENEMY and u._team ~= teamNum)
                    or (targetTeam == enums.DOTA_UNIT_TARGET_TEAM_FRIENDLY and u._team == teamNum)
                if okTeam then
                    local rel = u._pos - startPos
                    local t = 0
                    if segLenSq > 1e-6 then
                        t = (rel.x * seg.x + rel.y * seg.y) / segLenSq
                        if t < 0 then t = 0 elseif t > 1 then t = 1 end
                    end
                    local cx = startPos.x + seg.x * t
                    local cy = startPos.y + seg.y * t
                    local dx = u._pos.x - cx
                    local dy = u._pos.y - cy
                    if (dx * dx + dy * dy) <= (halfW * halfW) then
                        out[#out + 1] = u
                    end
                end
            end
        end
        return out
    end)

    saveAndSet("ApplyDamage", function(spec)
        damageEvents[#damageEvents + 1] = {
            attacker = spec.attacker,
            victim = spec.victim,
            ability = spec.ability,
            damage = spec.damage,
            damage_type = spec.damage_type,
            damage_flags = spec.damage_flags,
        }
        if spec.victim and not spec.victim:IsNull() then
            spec.victim:SetHealth(math.max(1, spec.victim:GetHealth() - (spec.damage or 0)))
        end
        return spec.damage or 0
    end)

    local function makeAbility(name, opts)
        opts = opts or {}
        local ab = {
            _name = name,
            _level = opts.level or 0,
            _specials = opts.specials or {},
            _cd = 0,
            _hidden = false,
            _activated = true,
            _caster = opts.caster,
            _cursorTarget = nil,
            _cursorPos = Vec(0, 0, 0),
        }
        function ab:GetAbilityName() return self._name end
        function ab:GetLevel() return self._level end
        function ab:SetLevel(l) self._level = l end
        function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
        function ab:IsActivated() return self._activated end
        function ab:SetActivated(v) self._activated = v end
        function ab:SetHidden(v) self._hidden = v end
        function ab:GetCooldownTimeRemaining() return self._cd end
        function ab:EndCooldown() self._cd = 0 end
        function ab:StartCooldown(d) self._cd = d or 0 end
        function ab:GetManaCost() return 50 end
        function ab:GetCaster() return self._caster end
        function ab:GetCursorTarget() return self._cursorTarget end
        function ab:GetCursorPosition() return self._cursorPos end
        return ab
    end

    local function makeUnit(name, pos, team, opts)
        opts = opts or {}
        nextEntIdx = nextEntIdx + 1
        local idx = nextEntIdx
        local u = {
            _idx = idx,
            _name = name,
            _pos = Vec(pos.x, pos.y, pos.z or 128),
            _team = team,
            _isHero = not not opts.isHero,
            _owner = opts.owner,
            _playerId = opts.playerId or 0,
            _alive = true,
            _null = false,
            _hp = opts.hp or 1000,
            _maxHp = opts.maxHp or 1000,
            _mana = 500,
            _maxMana = 500,
            _abilities = {},
            _modifiers = {},
            winterFoe = opts.winterFoe,
        }
        function u:entindex() return self._idx end
        function u:GetUnitName() return self._name end
        function u:GetClassname() return self._isHero and "npc_dota_hero" or "npc_dota_creature" end
        function u:GetAbsOrigin() return Vec(self._pos.x, self._pos.y, self._pos.z) end
        function u:SetAbsOrigin(p) self._pos = Vec(p.x, p.y, p.z) end
        function u:GetTeamNumber() return self._team end
        function u:GetOwnerEntity() return self._owner end
        function u:GetPlayerOwnerID() return self._playerId end
        function u:IsRealHero() return self._isHero end
        function u:IsIllusion() return false end
        function u:IsAlive() return self._alive and not self._null end
        function u:IsNull() return self._null end
        function u:PassivesDisabled() return false end
        function u:GetHealth() return self._hp end
        function u:GetMaxHealth() return self._maxHp end
        function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
        function u:Heal(v)
            healEvents[#healEvents + 1] = { unit = self, amount = v }
            self:SetHealth(self._hp + (v or 0))
        end
        function u:GiveMana(v) self._mana = math.min(self._maxMana, self._mana + (v or 0)) end
        function u:EmitSound(s) sounds[#sounds + 1] = s end
        function u:RemoveSelf() self._null = true; self._alive = false end
        function u:ForceKill() self._alive = false; self._hp = 0 end
        function u:FindAbilityByName(n) return self._abilities[n] end
        function u:AddAbility(n, abOpts)
            local o = {}
            for k, v in pairs(abOpts or {}) do o[k] = v end
            o.caster = self
            local a = makeAbility(n, o)
            self._abilities[n] = a
            return a
        end
        function u:SwapAbilities() end
        function u:AddNewModifier(caster, ab, mname, kv)
            local m = { _name = mname, _stacks = 0, _caster = caster, _ab = ab, _end = (kv and kv.duration and kv.duration >= 0) and (now + kv.duration) or nil }
            function m:IsNull() return false end
            function m:GetName() return self._name end
            function m:SetStackCount(c) self._stacks = c end
            function m:GetStackCount() return self._stacks end
            function m:Destroy() u._modifiers[mname] = nil end
            self._modifiers[mname] = m
            return m
        end
        function u:FindModifierByName(mname) return self._modifiers[mname] end
        function u:HasModifier(mname) return self._modifiers[mname] ~= nil end
        function u:RemoveModifierByName(mname) self._modifiers[mname] = nil end
        function u:GetModifierStackCount(mname)
            local m = self._modifiers[mname]
            return m and m:GetStackCount() or 0
        end
        entities[idx] = u
        unitList[#unitList + 1] = u
        return u
    end

    saveAndSet("SpawnEntityFromTableSynchronous", function(cls, kv)
        local origin = (kv and kv.origin) or Vec(0, 0, 128)
        return makeUnit(cls, origin, enums.DOTA_TEAM_NEUTRALS, { hp = 1, maxHp = 1 })
    end)

    local function advance(dt)
        local target = now + dt
        for _ = 1, 200 do
            local bestKey, bestAt = nil, target + 1e-9
            for k, t in pairs(thinks) do
                if t.nextAt < bestAt then
                    bestKey, bestAt = k, t.nextAt
                end
            end
            if not bestKey then break end
            now = math.max(now, bestAt)
            local t = thinks[bestKey]
            thinks[bestKey] = nil
            local nextDelay = t.fn()
            if nextDelay then
                thinks[bestKey] = { fn = t.fn, nextAt = now + nextDelay }
            end
        end
        now = target
    end

    return {
        restore = restore,
        makeUnit = makeUnit,
        advance = advance,
        getNow = function() return now end,
        setNow = function(t) now = t end,
        particles = particles,
        particleLog = particleLog,
        doubleDestroyed = doubleDestroyed,
        damageEvents = damageEvents,
        healEvents = healEvents,
        clearLogs = function()
            for i = #damageEvents, 1, -1 do damageEvents[i] = nil end
            for i = #healEvents, 1, -1 do healEvents[i] = nil end
            for i = #particleLog, 1, -1 do particleLog[i] = nil end
            for i = #sounds, 1, -1 do sounds[i] = nil end
        end,
        linkedModifiers = linkedModifiers,
        enums = enums,
        thinks = thinks,
    }
end

local function approx(a, b, eps)
    return math.abs((a or 0) - (b or 0)) <= (eps or 1e-3)
end

local function testChen(env)
    local R = require("winter.roster")
    R.init({})
    local chenMod = R.modules.chen
    assert(chenMod, "Chen module must be registered")
    assert(env.linkedModifiers["modifier_wc_favor"], "modifier_wc_favor must be linked")
    assert(env.linkedModifiers["modifier_wc_excess"], "modifier_wc_excess must be linked")
    assert(env.linkedModifiers["modifier_wc_favor_link"], "modifier_wc_favor_link must be linked")

    local chen = env.makeUnit("npc_dota_hero_chen", Vector(0, 0, 128), env.enums.DOTA_TEAM_GOODGUYS, { isHero = true, playerId = 0, hp = 800, maxHp = 1000 })
    local ally = env.makeUnit("npc_dota_hero_sven", Vector(300, 0, 128), env.enums.DOTA_TEAM_GOODGUYS, { isHero = true, playerId = 1, hp = 500, maxHp = 1000 })
    local farAlly = env.makeUnit("npc_dota_hero_lich", Vector(1100, 0, 128), env.enums.DOTA_TEAM_GOODGUYS, { isHero = true, playerId = 2, hp = 600, maxHp = 1000 })
    local foe = env.makeUnit("npc_wc_test_foe", Vector(400, 0, 128), env.enums.DOTA_TEAM_BADGUYS, { winterFoe = true, hp = 1000, maxHp = 1000 })

    chen:AddAbility("chen_penitence", { level = 1, specials = { speed = 1200, duration = 6 } })
    chen:AddAbility("chen_holy_persuasion", { level = 1 })
    local favorAb = chen:AddAbility("chen_divine_favor", { level = 0, specials = { armor = 9, heal_rate = 17, aura_radius = 1200, duration = 8 } })
    local m = { h = chen, kind = "chen", on = { 0, 0, 0, 0 }, arena = { foes = { foe }, units = { foe } } }
    chenMod.sync(m, {}, chen, m.on)

    -- (a1) Level-0 Divine Favor must grant 0 modifier_wc_favor stacks, 0 heal, and remove stale buffs
    ally:AddNewModifier(chen, favorAb, "modifier_wc_favor", { duration = 5 }):SetStackCount(9)
    farAlly:AddNewModifier(chen, favorAb, "modifier_wc_favor", { duration = 5 }):SetStackCount(9)
    env.clearLogs()
    chenMod.tick(m, {}, chen, m.on)
    assert(not chen:HasModifier("modifier_wc_favor"), "Level-0 Divine Favor must NOT buff Chen")
    assert(not ally:HasModifier("modifier_wc_favor"), "Level-0 Divine Favor must remove stale modifier_wc_favor on nearby ally")
    assert(not farAlly:HasModifier("modifier_wc_favor"), "Level-0 Divine Favor must remove stale modifier_wc_favor within aura radius")
    assert(#env.healEvents == 0, "Level-0 Divine Favor must NOT heal anyone, got " .. tostring(#env.healEvents))

    -- (a2) Missing ability (nil) must also fail safely without applying aura or healing
    chen._abilities["chen_divine_favor"] = nil
    chenMod.tick(m, {}, chen, m.on)
    assert(not ally:HasModifier("modifier_wc_favor"), "Missing chen_divine_favor must NOT apply modifier_wc_favor")
    assert(#env.healEvents == 0, "Missing chen_divine_favor must NOT heal")
    chen._abilities["chen_divine_favor"] = favorAb

    -- (a3) Level-1+ applies exact KV values (armor=9, heal_rate=17) and removes buffs when dropped back to Level 0
    favorAb:SetLevel(2)
    m.pulse = -1
    env.clearLogs()
    chenMod.tick(m, {}, chen, m.on)
    assert(chen:GetModifierStackCount("modifier_wc_favor") == 9, "Level-2 Divine Favor must apply exact KV armor=9 to Chen")
    assert(ally:GetModifierStackCount("modifier_wc_favor") == 9, "Level-2 Divine Favor must apply exact KV armor=9 to ally")
    assert(farAlly:GetModifierStackCount("modifier_wc_favor") == 9, "Level-2 Divine Favor must apply exact KV armor=9 within aura_radius=1200")
    local allyHealed = 0
    for _, ev in ipairs(env.healEvents) do
        if ev.unit == ally then allyHealed = allyHealed + ev.amount end
    end
    assert(approx(allyHealed, 17), "Level-2 Divine Favor pulse must heal exact KV heal_rate=17, got " .. tostring(allyHealed))

    -- Drop back to Level 0: stale tracked buffs must be cleared immediately
    favorAb:SetLevel(0)
    m.pulse = -1
    env.clearLogs()
    chenMod.tick(m, {}, chen, m.on)
    assert(not chen:HasModifier("modifier_wc_favor") and not ally:HasModifier("modifier_wc_favor") and not farAlly:HasModifier("modifier_wc_favor"),
        "Dropping Divine Favor to Level 0 must remove all stale modifier_wc_favor buffs")
    assert(#env.healEvents == 0, "Dropping Divine Favor to Level 0 must stop healing immediately")

    -- (b1) G3 cast creates m.bless + modifier_wc_favor_link + 30s CD + link heal in M.hurt
    favorAb:SetLevel(1)
    m.on[3] = 1
    local wcFavor = chen:FindAbilityByName("wc_favor")
    assert(wcFavor and _G.wc_favor and _G.wc_favor.OnSpellStart, "wc_favor ability must exist")
    wcFavor._cursorTarget = ally
    chen._modifiers["modifier_winter_gifts"] = m
    env.clearLogs()
    _G.wc_favor.OnSpellStart(wcFavor)
    assert(m.bless == ally, "G3 Divine Favor cast must set m.bless to target ally")
    assert(ally:HasModifier("modifier_wc_favor_link"), "G3 Divine Favor cast must apply modifier_wc_favor_link")
    assert(wcFavor:GetCooldownTimeRemaining() == 30, "G3 Divine Favor cast must set 30s cooldown")
    local fxId = m.blessFx
    assert(fxId ~= nil and env.particles[fxId] and env.particles[fxId].path:find("wisp_tether%.vpcf"),
        "G3 Divine Favor cast must create m.blessFx link particle (wisp_tether.vpcf)")
    chenMod.hurt(m, { unit = foe, attacker = chen, damage = 200 }, chen, m.on)
    assert(#env.healEvents == 1 and env.healEvents[1].unit == ally and approx(env.healEvents[1].amount, 50),
        "G3 Divine Favor link must heal ally for 25% of damage (50)")

    -- (b2) Toggling G3 off (on[3]=0) clears m.bless, modifier_wc_favor_link, and cuts m.blessFx cleanly
    m.on[3] = 0
    env.clearLogs()
    chenMod.tick(m, {}, chen, m.on)
    assert(m.bless == nil, "Toggling G3 off must clear m.bless")
    assert(not ally:HasModifier("modifier_wc_favor_link"), "Toggling G3 off must remove modifier_wc_favor_link from ally")
    assert(m.blessFx == nil and env.particles[fxId].destroyed and env.particles[fxId].released,
        "Toggling G3 off must destroy and release m.blessFx")
    chenMod.hurt(m, { unit = foe, attacker = chen, damage = 200 }, chen, m.on)
    assert(#env.healEvents == 0, "With G3 off, M.hurt must NOT link-heal ally")

    -- (b3) Re-enable G3, cast on ally, then kill ally -> clears m.bless even with m.flock==nil
    m.on[3] = 1
    m.flock = nil
    _G.wc_favor.OnSpellStart(wcFavor)
    assert(m.bless == ally and ally:HasModifier("modifier_wc_favor_link"))
    ally:ForceKill()
    chenMod.death(m, { unit = ally }, chen, m.on)
    assert(m.bless == nil and not ally:HasModifier("modifier_wc_favor_link"),
        "Linked ally death must clear m.bless and modifier_wc_favor_link even when m.flock is nil")

    -- (b4) Injected stale m.bless with on[3]=0 cleared by M.sync
    ally._alive = true
    m.on[3] = 0
    m.bless = ally
    ally:AddNewModifier(chen, favorAb, "modifier_wc_favor_link", {})
    chenMod.sync(m, {}, chen, m.on)
    assert(m.bless == nil and not ally:HasModifier("modifier_wc_favor_link"),
        "M.sync with G3 off must clear stale m.bless and modifier_wc_favor_link")

    -- (b5) Standard non-G3 Divine Favor still gets 3x multiplier while active and cleans up after favorEnd
    m.on[3] = 0
    wcFavor._cursorTarget = ally
    _G.wc_favor.OnSpellStart(wcFavor)
    assert(m.bless == ally and not ally:HasModifier("modifier_wc_favor_link"), "Non-G3 cast must NOT attach G3 link modifier")
    chenMod.sync(m, {}, chen, m.on)
    assert(m.bless == ally, "M.sync must NOT wipe active non-G3 Divine Favor 3x buff before favorEnd")
    chenMod.tick(m, {}, chen, m.on)
    assert(ally:GetModifierStackCount("modifier_wc_favor") == 27, "Non-G3 Divine Favor target must receive 3x armor (27) even after M.sync")
    env.advance(9.0)
    chenMod.tick(m, {}, chen, m.on)
    assert(m.bless == nil, "Expired non-G3 Divine Favor must clear m.bless")

    -- (b6) HUD texture checks
    assert(type(_G.modifier_wc_excess.GetTexture) == "function", "modifier_wc_excess must implement GetTexture()")
    local exTex = _G.modifier_wc_excess:GetTexture()
    assert(type(exTex) == "string" and #exTex > 0, "modifier_wc_excess:GetTexture() must return non-empty string")
    local linkTex = _G.modifier_wc_favor_link:GetTexture()
    assert(type(linkTex) == "string" and #linkTex > 0, "modifier_wc_favor_link:GetTexture() must return non-empty string")
    local favTex = _G.modifier_wc_favor:GetTexture()
    assert(type(favTex) == "string" and #favTex > 0, "modifier_wc_favor:GetTexture() must return non-empty string")

    -- (b7) G4 Hand of God post-heal overheal math + modifier_wc_excess barrier FX lifecycle
    m.on[4] = 1
    local hogAb = chen:AddAbility("chen_hand_of_god", { level = 1, specials = { heal_amount = 200 } })
    ally:SetHealth(800) -- 800/1000
    chenMod.tick(m, {}, chen, m.on) -- tracks ally pre-heal HP = 800
    ally:Heal(200, hogAb) -- Hand of God brings ally exactly to 1000/1000 (0 overheal!)
    chenMod.cast(m, { unit = chen, ability = hogAb }, chen, m.on)
    assert(not ally:HasModifier("modifier_wc_excess"), "800/1000 + 200 post-heal must grant 0 excess barrier (no double-count)")
    -- 900/1000 + 300 -> 200 overheal (NOT 300!)
    hogAb._specials.heal_amount = 300
    ally:SetHealth(900)
    chenMod.tick(m, {}, chen, m.on)
    ally:Heal(300, hogAb)
    chenMod.cast(m, { unit = chen, ability = hogAb }, chen, m.on)
    assert(ally:GetModifierStackCount("modifier_wc_excess") == 200, "900/1000 + 300 post-heal must grant exactly 200 barrier, got " .. tostring(ally:GetModifierStackCount("modifier_wc_excess")))
    -- 1000/1000 + 400 -> capped at maxHp * 0.25 = 250
    hogAb._specials.heal_amount = 400
    ally:SetHealth(1000)
    chenMod.tick(m, {}, chen, m.on)
    chenMod.cast(m, { unit = chen, ability = hogAb }, chen, m.on)
    assert(ally:GetModifierStackCount("modifier_wc_excess") == 250, "Barrier must cap at 25% maxHP (250), got " .. tostring(ally:GetModifierStackCount("modifier_wc_excess")))
    -- Verify modifier_wc_excess creates & cleans up verified medallion shield FX
    local exModInst = setmetatable({ GetParent = function() return ally end }, { __index = _G.modifier_wc_excess })
    _G.modifier_wc_excess.OnCreated(exModInst)
    local exFx = exModInst.fx
    assert(exFx ~= nil and env.particles[exFx] and env.particles[exFx].path:find("medallion_of_courage_friend_shield%.vpcf"),
        "modifier_wc_excess:OnCreated must spawn medallion shield barrier FX")
    _G.modifier_wc_excess.OnDestroy(exModInst)
    assert(exModInst.fx == nil and env.particles[exFx].destroyed and env.particles[exFx].released,
        "modifier_wc_excess:OnDestroy must destroy & release barrier FX")

    -- (b8) wc_tame calls SetOwner(chen)
    local tameTarget = env.makeUnit("npc_wc_creep_tame", Vector(200, 0, 128), env.enums.DOTA_TEAM_BADGUYS, { winterFoe = true, hp = 500, maxHp = 500 })
    local tameOwnerSet = nil
    tameTarget.SetOwner = function(_, o) tameOwnerSet = o end
    tameTarget.Stop = function() end
    tameTarget.SetTeam = function(s, t) s._team = t end
    tameTarget.SetIdleAcquire = function() end
    tameTarget.IsAncient = function() return false end
    local wcTame = chen:FindAbilityByName("wc_tame")
    wcTame._cursorTarget = tameTarget
    m.arena = { foes = { tameTarget }, units = { tameTarget } }
    _G.wc_tame.OnSpellStart(wcTame)
    assert(tameOwnerSet == chen and tameTarget.wcTamed == chen, "wc_tame must call u:SetOwner(chen) while preserving autonomous wcTamed state")
    chenMod.cleanup(m)
end

local function testTemplarAssassin(env)
    local R = require("winter.roster")
    R.init({})
    local taMod = R.modules.templar_assassin
    assert(taMod, "Templar Assassin module must be registered")
    local psiPath = R.X.fx.psi
    assert(type(psiPath) == "string" and #psiPath > 0, "Psi particle path must exist")

    local ta = env.makeUnit("npc_dota_hero_templar_assassin", Vector(-200, 0, 128), env.enums.DOTA_TEAM_GOODGUYS, { isHero = true, playerId = 0 })
    ta:AddAbility("templar_assassin_psi_blades", {
        level = 4,
        specials = { attack_spill_range = 600, attack_spill_width = 75, attack_spill_pct = 100 },
    })

    local function makeTrap(x, y, opts)
        opts = opts or {}
        local t = env.makeUnit("npc_dota_templar_assassin_psionic_trap", Vector(x, y, 128), env.enums.DOTA_TEAM_GOODGUYS, {
            owner = opts.owner or ta,
            playerId = opts.playerId or 0,
        })
        R.traps[t] = true
        return t
    end

    local function psiBeams()
        local out = {}
        for _, p in ipairs(env.particleLog) do
            if p.path == psiPath and p.cps[1] ~= nil then
                out[#out + 1] = p
            end
        end
        return out
    end

    -- (c1) Negative: G4 enabled on single target with NO spill hit -> NO materialized wall spawned
    R.traps = {}
    local v0 = env.makeUnit("npc_wc_target0", Vector(0, 0, 128), env.enums.DOTA_TEAM_BADGUYS, { winterFoe = true })
    local m = { h = ta, kind = "templar_assassin", on = { 0, 0, 1, 1 } }
    env.clearLogs()
    taMod.land(m, { attacker = ta, target = v0, damage = 200 }, ta, m.on)
    assert(m.rays == nil, "G4 must NOT spawn materialized wall without a secondary spill hit")

    -- (c1b) Only a trap behind the primary target (along < 0) must NOT trigger any prism bounce
    R.traps = {}
    local onlyBehind = makeTrap(-100, 0)
    env.clearLogs()
    taMod.land(m, { attacker = ta, target = v0, damage = 200 }, ta, m.on)
    assert(#psiBeams() == 0, "Backward-only trap (along < 0) must NOT trigger prism bounce")
    onlyBehind:RemoveSelf()
    v0:RemoveSelf()

    -- (c2) Core fix: G3+G4 BOTH active along Z-shaped 3-prism chain (t1 -> t2 -> t3 -> exit)
    -- Also place trapBehind at (-100, 0) to verify backward trap is ignored!
    R.traps = {}
    local v = env.makeUnit("npc_wc_target", Vector(0, 0, 128), env.enums.DOTA_TEAM_BADGUYS, { winterFoe = true })
    local trapBehind = makeTrap(-100, 0)
    local t1 = makeTrap(200, 0)
    local t2 = makeTrap(200, 300)
    local t3 = makeTrap(450, 300)
    local e1 = env.makeUnit("npc_wc_foe1", Vector(200, 150, 128), env.enums.DOTA_TEAM_BADGUYS, { winterFoe = true, hp = 1000, maxHp = 1000 })
    local e2 = env.makeUnit("npc_wc_foe2", Vector(320, 300, 128), env.enums.DOTA_TEAM_BADGUYS, { winterFoe = true, hp = 1000, maxHp = 1000 })
    local e3 = env.makeUnit("npc_wc_foe3", Vector(700, 300, 128), env.enums.DOTA_TEAM_BADGUYS, { winterFoe = true, hp = 1000, maxHp = 1000 })

    env.clearLogs()
    m.rays = nil
    m.nextPsiWallAt = 0
    taMod.land(m, { attacker = ta, target = v, damage = 200 }, ta, m.on)

    -- Advance timers so delayed pulses also spawn and clean up cleanly
    env.advance(0.01)
    local beamsNow = psiBeams()
    assert(#beamsNow >= 3, "G3+G4 active must NOT suppress prism 'psi' beams; expected >=3 beams, got " .. tostring(#beamsNow))

    -- Verify exact chain segment endpoints: t1(200,0)->t2(200,300), t2(200,300)->t3(450,300), t3(450,300)->(1050,300)
    local saw12, saw23, saw3Exit, sawBehind = false, false, false, false
    for _, b in ipairs(beamsNow) do
        local p0, p1 = b.cps[0], b.cps[1]
        if p0 and p1 then
            if approx(p0.x, -100, 1) and approx(p0.y, 0, 1) then sawBehind = true end
            if approx(p0.x, 200, 1) and approx(p0.y, 0, 1) and approx(p1.x, 200, 1) and approx(p1.y, 300, 1) then saw12 = true end
            if approx(p0.x, 200, 1) and approx(p0.y, 300, 1) and approx(p1.x, 450, 1) and approx(p1.y, 300, 1) then saw23 = true end
            if approx(p0.x, 450, 1) and approx(p0.y, 300, 1) and approx(p1.x, 1050, 1) and approx(p1.y, 300, 1) then saw3Exit = true end
        end
    end
    assert(not sawBehind, "Trap behind target (along < 0) must NOT trigger prism bounce")
    assert(saw12, "Expected prism beam t1(200,0)->t2(200,300) while G3+G4 are both active")
    assert(saw23, "Expected prism beam t2(200,300)->t3(450,300) while G3+G4 are both active")
    assert(saw3Exit, "Expected exit prism beam t3(450,300)->(1050,300) along updated dir")

    -- Verify G4 materialized wall was ALSO created (NOT suppressed by prism beams!)
    assert(m.rays and #m.rays == 1, "G4 materialized wall must spawn on valid spill segment alongside prism beams")

    -- Verify pure damage dealt to all 3 enemies along chain without double hits
    local hitCounts = {}
    for _, ev in ipairs(env.damageEvents) do
        assert(ev.damage_type == env.enums.DAMAGE_TYPE_PURE, "Prism chain damage must be PURE")
        assert(ev.damage_flags == env.enums.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION, "Prism chain must disable spell amp")
        assert(approx(ev.damage, 200), "Prism chain must deal exact spill damage=200")
        hitCounts[ev.victim] = (hitCounts[ev.victim] or 0) + 1
    end
    assert(hitCounts[e1] == 1 and hitCounts[e2] == 1 and hitCounts[e3] == 1,
        "Each enemy along Z-chain must take exactly 1 pure spill hit")
    assert(not hitCounts[v], "Primary target v must NOT receive duplicate Lua spill damage")

    -- Advance past all pulse lifetimes and confirm zero double-destroy & clean particle teardown
    env.advance(1.5)
    for _, b in ipairs(psiBeams()) do
        assert(b.destroyed and b.released, "Every prism 'psi' beam must be destroyed and released cleanly")
    end
    assert(#env.doubleDestroyed == 0, "Zero double-destroy/release allowed on TA particles")

    -- Toggling G4 off in A.tick clears m.rays cleanly
    m.on[4] = 0
    taMod.tick(m, {}, ta, m.on)
    assert(m.rays == nil, "Disabling G4 must clear m.rays cleanly")

    do
        assert(ta:HasModifier("modifier_wc_ta_prism_limit"))
        local limit=modifier_wc_ta_prism_limit
        local e={ability=ta:AddAbility("templar_assassin_psionic_trap"),ability_special_value="max_traps"}
        assert(limit:GetModifierOverrideAbilitySpecialValue(e)==5)
        e.ability_special_value="trap_bonus_damage"
        assert(limit:GetModifierOverrideAbilitySpecial(e)==0)
        m.on[3]=0
        taMod.tick(m,{},ta,m.on)
        assert(not ta:HasModifier("modifier_wc_ta_prism_limit"))
        m.on[3]=1
    end
    -- (c3) Edge cases: dead trap pruning + coincident traps (no NaN / zero-len crash) + 40-trap cap (no infinite loop)
    for _, old in ipairs({ trapBehind, t1, t2, t3, e1, e2, e3 }) do old:RemoveSelf() end
    R.traps = {}
    local deadTrap = makeTrap(100, 0)
    deadTrap:ForceKill()
    makeTrap(200, 0)
    makeTrap(200, 0) -- coincident!
    env.clearLogs()
    m.on[3], m.on[4] = 1, 1
    m.nextPsiWallAt = 0
    taMod.land(m, { attacker = ta, target = v, damage = 150 }, ta, m.on)
    assert(R.traps[deadTrap] == nil, "Dead trap must be pruned from R.traps")
    for _, b in ipairs(psiBeams()) do
        local p0, p1 = b.cps[0], b.cps[1]
        assert(p0.x == p0.x and p1.x == p1.x and p0.y == p0.y and p1.y == p1.y, "Beam coordinates must never be NaN")
        local segL = math.sqrt((p1.x - p0.x)^2 + (p1.y - p0.y)^2)
        if approx(p0.x, 200, 1) and approx(p0.y, 0, 1) then
            assert(approx(segL, 600, 2), "Exit segment after coincident traps must be full range (600)")
        end
    end
    -- Coincident trap hop is skipped; only the exit segment from t2->(800,0) (600u) emits 4 pulse beams!
    env.advance(1.5)
    assert(#psiBeams() == 1 * 4, "Coincident trap pair must skip zero-length hop (expected 4 beams, got " .. tostring(#psiBeams()) .. ")")
    assert(#env.doubleDestroyed == 0, "Zero double-destroy/release after coincident traps")

    -- (c4) Single-trap (nextT == nil) with primary spill enemy eMid materializes v->t1 (200u) + transition beam AND emits full 600u exit beam
    R.traps = {}
    makeTrap(200, 0)
    local eMid = env.makeUnit("npc_wc_emid", Vector(100, 0, 128), env.enums.DOTA_TEAM_BADGUYS, { winterFoe = true, hp = 1000, maxHp = 1000 })
    env.clearLogs()
    m.rays = nil
    m.on[3], m.on[4] = 1, 1
    m.nextPsiWallAt = 0
    taMod.land(m, { attacker = ta, target = v, damage = 180 }, ta, m.on)
    env.advance(0.05)
    assert(m.rays and #m.rays == 1 and approx(m.rays[1].len, 200, 2), "Primary spill with trap at 200u must materialize 200u wall stopping at trap")
    local sawSinglePrimary, sawSingleExit = false, false
    for _, b in ipairs(psiBeams()) do
        if b.cps[0] and b.cps[1] and approx(b.cps[0].x, 0, 1) and approx(b.cps[1].x, 200, 1) then
            sawSinglePrimary = true
        end
        if b.cps[0] and b.cps[1] and approx(b.cps[0].x, 200, 1) and approx(b.cps[1].x, 800, 1) then
            sawSingleExit = true
        end
    end
    assert(sawSinglePrimary, "Materialized primary spill with trap at 200u must emit v(0,0)->t1(200,0) transition beam")
    assert(sawSingleExit, "Single-trap nextT==nil must emit full range (600u) exit ray t1(200,0)->(800,0)")
    eMid:RemoveSelf()
    env.advance(1.5)

    -- 40-trap chain must terminate at <= 32 bounces (32 * 4 = 128 max beams)
    R.traps = {}
    for i = 1, 40 do
        makeTrap(150 + i * 20, 0)
    end
    env.clearLogs()
    m.nextPsiWallAt = env.getNow() + 999
    taMod.land(m, { attacker = ta, target = v, damage = 100 }, ta, m.on)
    env.advance(1.5)
    local cappedBeams = psiBeams()
    assert(#cappedBeams == 32 * 4, "40-trap chain must cap cleanly at 32 bounces (128 pulse beams), got " .. tostring(#cappedBeams))
    assert(#env.doubleDestroyed == 0, "Zero double-destroy/release after 40-trap chain")

    -- (c5) Refraction shield() must never roll an empty no-op outcome even when RandomInt returns 1
    local refAb = ta:AddAbility("templar_assassin_refraction", { level = 1 })
    ta.SetCursorPosition = function() end
    ta.SetCursorCastTarget = function() end
    local oldAdd = ta.AddAbility
    local shieldsGranted = {}
    ta.AddAbility = function(self, name, opts)
        local ab = oldAdd(self, name, opts)
        ab.GetMaxLevel = function() return 4 end
        ab.OnSpellStart = function() shieldsGranted[#shieldsGranted + 1] = name end
        return ab
    end
    m.on[1] = 1
    taMod.cast(m, { unit = ta, ability = refAb }, ta, m.on)
    env.advance(0.1)
    assert(#shieldsGranted == 1, "Refraction G1 must ALWAYS grant a shield (zero empty no-op roll)")
    ta.AddAbility = oldAdd

    taMod.cleanup(m)
    v:RemoveSelf()
end

local function run()
    for _, fn in ipairs({ testChen, testTemplarAssassin }) do
        local env = makeMockEnv()
        local ok, err = pcall(fn, env)
        env.restore()
        if not ok then
            error(err, 0)
        end
    end
    print("[WC] check_chen_ta_r7 passed (Chen Level-0 aura gate, G3/G4 feedback, TA G3+G4 prism beams & chain safety)")
end

local isMain = (arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_chen_ta_r7%.lua$")) and (... == nil)
if isMain then
    run()
end

return { run = run }
