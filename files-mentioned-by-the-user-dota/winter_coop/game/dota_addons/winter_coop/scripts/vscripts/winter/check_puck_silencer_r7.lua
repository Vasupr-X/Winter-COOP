-- Isolated Lua 5.1 / LuaJIT self-test for Puck & Silencer R7 fixes.
-- Exposes { run = function() ... end } and auto-runs when invoked directly via CLI.

local function makeMockEnv(isClient)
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
        local vscriptsDir = selfPath:match("^(.*)/winter/check_puck_silencer_r7%.lua$")
        if vscriptsDir then
            package.path = vscriptsDir .. "/?.lua;" .. vscriptsDir .. "/?/init.lua;" .. package.path
        end
    end

    local now = 10.0
    local nextEntIdx = 100
    local nextParticleId = 1
    local nextLinearProjId = 1
    local uniqueSeq = 0
    local entities = {}
    local unitList = {}
    local thinks = {}
    local activeParticles = {}
    local destroyedParticles = {}
    local releasedParticles = {}
    local particleLog = {}
    local doubleDestroyed = {}
    local activeLinearProjs = {}
    local destroyedLinearProjs = {}
    local trackingProjectiles = {}
    local performAttacks = {}
    local damageEvents = {}
    local healEvents = {}
    local sounds = {}
    local linkedModifiers = {}
    local gameEventListeners = {}
    local dodgedUnits = {}
    local fowViewers = {}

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
    saveAndSet("IsServer", function() return not isClient end)
    saveAndSet("IsClient", function() return not not isClient end)
    saveAndSet("DoUniqueString", function(p) uniqueSeq = uniqueSeq + 1; return (p or "u") .. tostring(uniqueSeq) end)
    saveAndSet("GetGroundPosition", function(v) return Vec(v.x, v.y, v.z or 128) end)
    saveAndSet("GetGroundHeight", function() return 128 end)
    saveAndSet("FindClearSpaceForUnit", function(u, pos) if u and u.SetAbsOrigin then u:SetAbsOrigin(pos) end end)
    saveAndSet("UTIL_Remove", function(u) if u and u.RemoveSelf then u:RemoveSelf() end end)
    saveAndSet("EntIndexToHScript", function(idx) return entities[idx] end)
    saveAndSet("LinkLuaModifier", function(name, file, motion) linkedModifiers[name] = { file = file, motion = motion } end)
    saveAndSet("ListenToGameEvent", function(ev, fn)
        gameEventListeners[ev] = gameEventListeners[ev] or {}
        table.insert(gameEventListeners[ev], fn)
        return #gameEventListeners[ev]
    end)
    saveAndSet("EmitSoundOnLocationWithCaster", function(_, s) sounds[#sounds + 1] = s end)
    saveAndSet("PrecacheUnitByNameSync", function() end)
    saveAndSet("PrecacheResource", function() end)
    saveAndSet("RandomInt", function(a, b) return a end)
    saveAndSet("RandomVector", function(len) return Vec(len or 1, 0, 0) end)
    saveAndSet("RollPercentage", function() return false end)
    saveAndSet("AddFOWViewer", function(team, pos, r, dur) fowViewers[#fowViewers + 1] = { team = team, pos = pos, r = r, dur = dur } end)
    saveAndSet("bit", rawget(_G, "bit") or { band = function() return 0 end })

    local enums = {
        DOTA_TEAM_GOODGUYS = 2, DOTA_TEAM_BADGUYS = 3, DOTA_TEAM_NEUTRALS = 4,
        DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1, DOTA_UNIT_TARGET_TEAM_ENEMY = 2, DOTA_UNIT_TARGET_TEAM_BOTH = 3,
        DOTA_UNIT_TARGET_HERO = 1, DOTA_UNIT_TARGET_BASIC = 18,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16, DOTA_UNIT_TARGET_FLAG_NONE = 0,
        DAMAGE_TYPE_PHYSICAL = 1, DAMAGE_TYPE_MAGICAL = 2, DAMAGE_TYPE_PURE = 4,
        DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8, DOTA_ABILITY_BEHAVIOR_POINT = 16,
        DOTA_ABILITY_BEHAVIOR_TOGGLE = 512, DOTA_ABILITY_BEHAVIOR_IMMEDIATE = 2048,
        DOTA_PROJECTILE_ATTACHMENT_ATTACK_1 = 1, DOTA_PROJECTILE_ATTACHMENT_HITLOCATION = 3,
        PATTACH_WORLDORIGIN = 8, PATTACH_ABSORIGIN_FOLLOW = 1, PATTACH_POINT_FOLLOW = 4,
        FIND_CLOSEST = 1, FIND_UNITS_EVERYWHERE = -1,
        LUA_MODIFIER_MOTION_NONE = 0,
        ACT_DOTA_FLAIL = 1500,
        MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE = 2011,
        MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS = 2022,
        MODIFIER_PROPERTY_VISUAL_Z_DELTA = 2023,
        MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 2024,
        MODIFIER_EVENT_ON_SPENT_MANA = 3008,
        MODIFIER_STATE_INVULNERABLE = 4001,
        MODIFIER_STATE_OUT_OF_GAME = 4002,
        MODIFIER_STATE_STUNNED = 4003,
        MODIFIER_STATE_UNSELECTABLE = 4004,
        MODIFIER_STATE_TETHERED = 4005,
        MODIFIER_STATE_DISARMED = 4006,
        MODIFIER_STATE_SILENCED = 4007,
        MODIFIER_STATE_ROOTED = 4008,
    }
    for k, v in pairs(enums) do saveAndSet(k, v) end

    saveAndSet("GridNav", {
        IsTraversable = function() return true end,
        IsBlocked = function() return false end,
    })

    local gameMode = {}
    function gameMode:SetContextThink(name, fn, delay)
        thinks[name] = { fn = fn, at = now + (delay or 0) }
    end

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
            activeParticles[id] = rec
            particleLog[#particleLog + 1] = rec
            return id
        end,
        SetParticleControl = function(_, id, cp, v)
            local rec = activeParticles[id] or destroyedParticles[id]
            if rec then rec.cps[cp] = v end
        end,
        SetParticleControlEnt = function(_, id, cp, ent, attach, name, vec)
            local rec = activeParticles[id] or destroyedParticles[id]
            if rec then rec.cps[cp] = { ent = ent, attach = attach, name = name, vec = vec } end
        end,
        DestroyParticle = function(_, id)
            local rec = activeParticles[id]
            if not rec then
                doubleDestroyed[#doubleDestroyed + 1] = { op = "destroy", id = id }
                return
            end
            rec.destroyed = true
            destroyedParticles[id] = rec
            activeParticles[id] = nil
        end,
        ReleaseParticleIndex = function(_, id)
            local rec = activeParticles[id] or destroyedParticles[id]
            if not rec or rec.released then
                doubleDestroyed[#doubleDestroyed + 1] = { op = "release", id = id }
                return
            end
            rec.released = true
            releasedParticles[id] = rec
            activeParticles[id] = nil
        end,
    })

    saveAndSet("ProjectileManager", {
        ProjectileDodge = function(_, u) dodgedUnits[#dodgedUnits + 1] = u end,
        CreateLinearProjectile = function(_, spec)
            local id = nextLinearProjId
            nextLinearProjId = nextLinearProjId + 1
            activeLinearProjs[id] = spec
            return id
        end,
        DestroyLinearProjectile = function(_, id)
            if not activeLinearProjs[id] then
                doubleDestroyed[#doubleDestroyed + 1] = { op = "linear_proj", id = id }
                return
            end
            destroyedLinearProjs[id] = activeLinearProjs[id]
            activeLinearProjs[id] = nil
        end,
        CreateTrackingProjectile = function(_, spec)
            trackingProjectiles[#trackingProjectiles + 1] = spec
            return #trackingProjectiles
        end,
    })

    saveAndSet("ApplyDamage", function(spec)
        damageEvents[#damageEvents + 1] = spec
        if spec.victim and spec.victim.hp then
            spec.victim.hp = math.max(0, spec.victim.hp - (spec.damage or 0))
            if spec.victim.hp <= 0 then spec.victim.alive = false end
        end
        return spec.damage or 0
    end)

    saveAndSet("FindUnitsInRadius", function(team, origin, _, radius, targetTeam)
        local out = {}
        for _, u in ipairs(unitList) do
            if not u.removed and u.alive then
                local teamOk = false
                if targetTeam == DOTA_UNIT_TARGET_TEAM_BOTH then teamOk = true
                elseif targetTeam == DOTA_UNIT_TARGET_TEAM_ENEMY then teamOk = (u.team ~= team)
                elseif targetTeam == DOTA_UNIT_TARGET_TEAM_FRIENDLY then teamOk = (u.team == team) end
                if teamOk then
                    local d = (u.pos - origin):Length2D()
                    if radius == FIND_UNITS_EVERYWHERE or d <= radius then
                        out[#out + 1] = { u = u, d = d }
                    end
                end
            end
        end
        table.sort(out, function(a, b) return a.d < b.d end)
        local res = {}
        for i = 1, #out do res[i] = out[i].u end
        return res
    end)

    local function makeAbility(owner, name, opts)
        opts = opts or {}
        local a = {
            name = name,
            owner = owner,
            level = opts.level or 1,
            hidden = opts.hidden or false,
            activated = opts.activated ~= false,
            toggle = opts.toggle or false,
            cd = 0,
            specials = opts.specials or {},
            manaCost = opts.manaCost or 0,
            cooldown = opts.cooldown or 0,
            removed = false,
        }
        function a:IsNull() return self.removed end
        function a:GetAbilityName() return self.name end
        function a:GetCaster() return self.owner end
        function a:GetLevel() return self.level end
        function a:SetLevel(l) self.level = l end
        function a:IsHidden() return self.hidden end
        function a:SetHidden(h) self.hidden = h end
        function a:IsActivated() return self.activated end
        function a:SetActivated(x) self.activated = x end
        function a:IsPassive() return opts.passive or false end
        function a:IsItem() return false end
        function a:GetToggleState() return self.toggle end
        function a:ToggleAbility() self.toggle = not self.toggle end
        function a:StartCooldown(cd) self.cd = cd end
        function a:EndCooldown() self.cd = 0 end
        function a:GetCooldownTimeRemaining() return self.cd end
        function a:GetCooldown() return self.cooldown end
        function a:GetManaCost(lvl)
            if type(self.manaCost) == "function" then return self.manaCost(self, lvl) end
            return self.manaCost
        end
        function a:GetSpecialValueFor(k) return self.specials[k] or 0 end
        function a:GetCursorTarget() return self.cursorTarget end
        function a:GetCursorPosition() return self.cursorPos or Vec(0, 0, 128) end
        function a:GetBehaviorInt() return opts.behavior or 0 end
        return a
    end

    local function makeUnit(name, opts)
        opts = opts or {}
        local idx = nextEntIdx
        nextEntIdx = nextEntIdx + 1
        local u = {
            idx = idx,
            name = name,
            team = opts.team or DOTA_TEAM_BADGUYS,
            pos = opts.pos or Vec(0, 0, 128),
            fwd = opts.fwd or Vec(1, 0, 0),
            hp = opts.hp or 1000,
            maxHp = opts.maxHp or 1000,
            alive = opts.alive ~= false,
            removed = false,
            winterFoe = opts.winterFoe or false,
            boss = opts.boss or false,
            attackRange = opts.attackRange or 550,
            projName = opts.projName,
            projSpeed = opts.projSpeed or 900,
            secPerAttack = opts.secPerAttack or 1.0,
            scepter = opts.scepter or false,
            shard = opts.shard or false,
            noDraw = false,
            stoppedCount = 0,
            abilities = {},
            abilityOrder = {},
            mods = {},
            unitSounds = {},
        }
        function u:GetEntityIndex() return self.idx end
        function u:entindex() return self.idx end
        function u:IsNull() return self.removed end
        function u:IsAlive() return not self.removed and self.alive end
        function u:RemoveSelf() self.removed = true; self.alive = false end
        function u:GetTeamNumber() return self.team end
        function u:GetUnitName() return self.name end
        function u:GetAbsOrigin() return self.pos end
        function u:SetAbsOrigin(p) self.pos = p end
        function u:GetForwardVector() return self.fwd end
        function u:GetHealth() return self.hp end
        function u:GetMaxHealth() return self.maxHp end
        function u:Heal(amount, ab)
            healEvents[#healEvents + 1] = { unit = self, amount = amount, ability = ab, time = now }
            self.hp = math.min(self.maxHp, self.hp + amount)
        end
        function u:EmitSound(s)
            self.unitSounds[#self.unitSounds + 1] = s
            sounds[#sounds + 1] = s
        end
        function u:StopSound() end
        function u:Stop() self.stoppedCount = self.stoppedCount + 1 end
        function u:IsStunned() return false end
        function u:IsMoving() return false end
        function u:IsRealHero() return opts.isHero or false end
        function u:IsIllusion() return false end
        function u:IsAttackImmune() return opts.attackImmune or false end
        function u:AddNoDraw() self.noDraw = true end
        function u:RemoveNoDraw() self.noDraw = false end
        function u:HasScepter() return self.scepter end
        function u:HasShard() return self.shard end
        function u:Script_GetAttackRange() return self.attackRange end
        function u:GetRangedProjectileName() return self.projName or "" end
        function u:GetProjectileSpeed() return self.projSpeed end
        function u:GetSecondsPerAttack() return self.secPerAttack end
        function u:FindAbilityByName(k) return self.abilities[k] end
        function u:GetAbilityByIndex(i) return self.abilityOrder[i + 1] end
        function u:AddAbility(k, aOpts)
            local ab = makeAbility(self, k, aOpts)
            self.abilities[k] = ab
            self.abilityOrder[#self.abilityOrder + 1] = ab
            return ab
        end
        function u:SwapAbilities(aName, bName, aVis, bVis)
            local a = self.abilities[aName]
            local b = self.abilities[bName]
            if a then a:SetHidden(not aVis) end
            if b then b:SetHidden(not bVis) end
        end
        function u:AddNewModifier(caster, ability, modName, params)
            local mod = {
                name = modName,
                caster = caster,
                parent = self,
                ability = ability,
                params = params or {},
                stacks = 0,
                destroyed = false,
                createdAt = now,
            }
            function mod:IsNull() return self.destroyed end
            function mod:GetName() return self.name end
            function mod:GetCaster() return self.caster end
            function mod:GetParent() return self.parent end
            function mod:GetAbility() return self.ability end
            function mod:IsDebuff() return true end
            function mod:SetStackCount(n) self.stacks = n end
            function mod:GetStackCount() return self.stacks end
            function mod:IncrementStackCount() self.stacks = self.stacks + 1 end
            function mod:Destroy()
                if self.destroyed then return end
                self.destroyed = true
                if self.parent.mods[self.name] == self then self.parent.mods[self.name] = nil end
                local cls = rawget(_G, self.name)
                if cls and cls.OnDestroy then cls.OnDestroy(self) end
            end
            self.mods[modName] = mod
            local cls = rawget(_G, modName)
            if cls and cls.OnCreated then cls.OnCreated(mod) end
            return mod
        end
        function u:FindModifierByName(modName)
            local mod = self.mods[modName]
            if mod and not mod.destroyed then return mod end
            return nil
        end
        function u:HasModifier(modName) return self:FindModifierByName(modName) ~= nil end
        function u:FindAllModifiers()
            local out = {}
            for _, mod in pairs(self.mods) do
                if mod and not mod.destroyed then out[#out + 1] = mod end
            end
            return out
        end
        function u:RemoveModifierByName(modName)
            local mod = self:FindModifierByName(modName)
            if mod then mod:Destroy() end
        end
        function u:PerformAttack(target, useOrb, procs, skipCd, ignoreInvis, useProj, fake, neverMiss)
            performAttacks[#performAttacks + 1] = {
                attacker = self, target = target, useOrb = useOrb, procs = procs,
                skipCd = skipCd, ignoreInvis = ignoreInvis, useProj = useProj, fake = fake, neverMiss = neverMiss,
                time = now,
            }
        end
        entities[idx] = u
        unitList[#unitList + 1] = u
        return u
    end

    local function advance(dt, step)
        step = step or 0.01
        local targetTime = now + dt
        while now < targetTime - 1e-9 do
            local nextAt = targetTime
            for _, th in pairs(thinks) do
                if th.at <= nextAt then nextAt = math.max(now, th.at) end
            end
            now = math.min(targetTime, nextAt)
            local due = {}
            for name, th in pairs(thinks) do
                if th.at <= now + 1e-9 then due[#due + 1] = name end
            end
            table.sort(due)
            for _, name in ipairs(due) do
                local th = thinks[name]
                if th then
                    thinks[name] = nil
                    local nxt = th.fn()
                    if nxt then thinks[name] = { fn = th.fn, at = now + nxt } end
                end
            end
            if #due == 0 and now < targetTime then now = math.min(targetTime, now + step) end
        end
        now = targetTime
    end

    local function loadRosterShim()
        local X = require("winter.pack_common")
        X.fx.orbBall = X.fx.orbBall or "particles/units/heroes/hero_puck/puck_illusory_orb_sphere.vpcf"
        X.fx.orbLinear = X.fx.orbLinear or "particles/units/heroes/hero_puck/puck_illusory_orb_linear_projectile.vpcf"
        X.fx.rift = X.fx.rift or "particles/units/heroes/hero_puck/puck_waning_rift.vpcf"
        X.fx.dome = X.fx.dome or "particles/units/heroes/hero_arc_warden/arc_warden_magnetic.vpcf"
        X.fx.coil = X.fx.coil or "particles/units/heroes/hero_puck/puck_dreamcoil.vpcf"
        X.fx.rope = X.fx.rope or "particles/units/heroes/hero_puck/puck_dreamcoil_tether.vpcf"
        X.fx.wordfx = X.fx.wordfx or "particles/units/heroes/hero_silencer/silencer_last_word.vpcf"
        X.fx.wordhit = X.fx.wordhit or "particles/units/heroes/hero_silencer/silencer_last_word_dmg.vpcf"
        X.fx.healJ = X.fx.healJ or "particles/units/heroes/hero_necrolyte/necrolyte_pulse_friend_explosion.vpcf"
        local C = require("winter.roster_cfg")
        local R = { X = X, C = C, domes = {}, modules = { batrider = {} }, spells = {}, mods = {}, skills = {} }
        function R.mod(name, props, state)
            local k = "modifier_wc_" .. name
            local b = class({})
            rawset(_G, k, b)
            R.mods[#R.mods + 1] = k
            function b:IsPurgable() return false end
            function b:DeclareFunctions() return props or {} end
            function b:CheckState() return state or {} end
            return b
        end
        function R.buff(h, u, key, d, a)
            return u:AddNewModifier(h, a, "modifier_wc_" .. key, { duration = d })
        end
        function R.val(a, k, f)
            local n = a and a:GetSpecialValueFor(k) or 0
            return n > 0 and n or f
        end
        function R.foes(h, p, r, fn)
            for _, u in ipairs(X.all(h, p, r)) do
                if u.winterFoe and not u.wcInside then fn(u) end
            end
        end
        function R.line(key, p, q)
            local id = X.particle(key, p)
            ParticleManager:SetParticleControl(id, 1, q)
            return id
        end
        function R.flash(h, key, p, q)
            local id = R.line(key, p, q)
            X.timer(h, 0.35, function() end, function() X.cut(id) end)
        end
        function R.skill(key, base, cast, custom)
            local cl = class({})
            rawset(_G, "wc_" .. key, cl)
            R.spells[key] = base
            R.skills[key] = cl
            local function orig(a) return a:GetCaster():FindAbilityByName(base) end
            local function fire(a)
                local h = a:GetCaster()
                local m = h:FindModifierByName("modifier_winter_gifts")
                if not m then return end
                cast(m, a, orig(a), h, a:GetCursorTarget(), a:GetCursorPosition())
            end
            if custom == "toggle" then cl.OnToggle = fire else cl.OnSpellStart = fire end
            return cl
        end
        function R.swap(m, key, on)
            local h = m.h
            local base = key == "shiftcoil" and "wc_anchor" or R.spells[key]
            local o = h:FindAbilityByName(base)
            if not o then return end
            local a = h:FindAbilityByName("wc_" .. key)
            if not a then a = h:AddAbility("wc_" .. key) end
            return a
        end
        return R
    end

    local function countActiveParticles()
        local n = 0
        for _ in pairs(activeParticles) do n = n + 1 end
        return n
    end

    local function countActiveLinearProjs()
        local n = 0
        for _ in pairs(activeLinearProjs) do n = n + 1 end
        return n
    end

    return {
        Vec = Vec,
        restore = restore,
        loadRosterShim = loadRosterShim,
        makeUnit = makeUnit,
        advance = advance,
        getNow = function() return now end,
        setNow = function(t) now = t end,
        trackingProjectiles = trackingProjectiles,
        performAttacks = performAttacks,
        damageEvents = damageEvents,
        healEvents = healEvents,
        sounds = sounds,
        particleLog = particleLog,
        doubleDestroyed = doubleDestroyed,
        countActiveParticles = countActiveParticles,
        countActiveLinearProjs = countActiveLinearProjs,
        clearLogs = function()
            for i = #trackingProjectiles, 1, -1 do trackingProjectiles[i] = nil end
            for i = #performAttacks, 1, -1 do performAttacks[i] = nil end
            for i = #damageEvents, 1, -1 do damageEvents[i] = nil end
            for i = #healEvents, 1, -1 do healEvents[i] = nil end
            for i = #sounds, 1, -1 do sounds[i] = nil end
            for i = #particleLog, 1, -1 do particleLog[i] = nil end
        end,
    }
end

local function testPuckPhaseShiftAndCleanup(env)
    local R = env.loadRosterShim()
    require("winter.mages")(R)
    local P = R.modules.puck

    local puck = env.makeUnit("npc_dota_hero_puck", {
        team = DOTA_TEAM_GOODGUYS, pos = env.Vec(0, 0, 128), isHero = true,
        attackRange = 550, projName = "particles/units/heroes/hero_puck/custom_orb_attack.vpcf",
        projSpeed = 900, shard = true,
    })
    puck:AddNewModifier(puck, nil, "modifier_item_aghanims_shard", {})
    puck:AddAbility("puck_phase_shift", { level = 4, specials = { duration = 1.0 } })
    local wcPhase = puck:AddAbility("wc_phase", { level = 4 })
    puck:AddAbility("puck_illusory_orb", { level = 4, specials = { orb_speed = 650, max_distance = 1300, radius = 225, damage = 200 } })
    local wcOrb = puck:AddAbility("wc_orb", { level = 4 })
    local wcJaunt = puck:AddAbility("wc_jaunt", { level = 4 })
    puck:AddAbility("puck_waning_rift", { level = 4, specials = { radius = 400 } })
    puck:AddAbility("puck_dream_coil", { level = 3, specials = { coil_duration = 4.0, coil_radius = 400, coil_initial_damage = 100, coil_break_radius = 2000, coil_break_damage = 200, coil_stun_duration = 1.5 } })
    local wcAnchor = puck:AddAbility("wc_anchor", { level = 3 })

    local m = puck:AddNewModifier(puck, nil, "modifier_winter_gifts", {})
    m.h = puck; m.kind = "puck"; m.on = { 1, 1, 1, 1 }

    -- Enemy v1 is inside Phase Shift range (400u from Puck).
    -- Enemies farA/farB are within 550u of v1 (at 850u/900u from Puck), OUTSIDE Puck's attack range!
    -- This proves Shard target acquisition is centered around v1:GetAbsOrigin(), not Puck!
    local v1 = env.makeUnit("npc_dota_creep_badguys_melee", { pos = env.Vec(400, 0, 128), winterFoe = true })
    local farA = env.makeUnit("npc_dota_creep_badguys_melee", { pos = env.Vec(850, 0, 128), winterFoe = true })
    local farB = env.makeUnit("npc_dota_creep_badguys_melee", { pos = env.Vec(900, 0, 128), winterFoe = true })
    local boss = env.makeUnit("npc_wc_boss", { pos = env.Vec(-250, 0, 128), winterFoe = true, boss = true })

    env.clearLogs()
    _G.wc_phase.OnSpellStart(wcPhase)

    -- 1. Immediate banish verification: SFX played, non-boss exiled+NoDraw, boss untouched
    assert(#env.sounds == 1 and env.sounds[1] == "Hero_Puck.Phase_Shift", "Expected Hero_Puck.Phase_Shift SFX on cast")
    assert(v1:HasModifier("modifier_wc_exile") and v1.noDraw, "Returning enemy v1 must be exiled and hidden")
    assert(not boss:HasModifier("modifier_wc_exile") and not boss.noDraw, "Boss must NOT be exiled by Phase Shift")
    assert(#env.particleLog == 1 and env.particleLog[1].path == R.X.fx.rift, "Expected banish rift VFX on v1")

    -- 2. Return after 1.0s duration: Shard attacks originate FROM v1, hit up to 2 enemies near v1
    env.clearLogs()
    env.advance(1.05)
    assert(not v1:HasModifier("modifier_wc_exile") and not v1.noDraw, "v1 must be restored on return")
    assert(#env.particleLog >= 1 and env.particleLog[1].path == R.X.fx.rift, "Expected return rift VFX on v1")
    assert(#env.trackingProjectiles == 2, "Expected 2 Shard tracking projectiles from v1, got " .. tostring(#env.trackingProjectiles))
    local hitTargets = {}
    for _, spec in ipairs(env.trackingProjectiles) do
        assert(spec.Source == v1, "Shard projectile Source MUST be returningEnemy v1, NEVER Puck!")
        assert(spec.Source ~= puck, "Shard projectile Source must NEVER be Puck!")
        assert(spec.Target == farA or spec.Target == farB, "Shard target must be near v1 (farA/farB)")
        assert(not hitTargets[spec.Target], "Shard targets must be distinct when 2+ others exist")
        assert(spec.EffectName == "particles/units/heroes/hero_puck/custom_orb_attack.vpcf", "Expected Puck ranged projectile name")
        hitTargets[spec.Target] = true
        -- Simulate engine projectile hit callback
        _G.wc_phase.OnProjectileHit_ExtraData(wcPhase, spec.Target, spec.Target:GetAbsOrigin(), spec.ExtraData)
        -- Duplicate callback must be ignored
        _G.wc_phase.OnProjectileHit_ExtraData(wcPhase, spec.Target, spec.Target:GetAbsOrigin(), spec.ExtraData)
    end
    assert(#env.performAttacks == 2, "Expected exactly 2 PerformAttack calls on impact, got " .. tostring(#env.performAttacks))
    for _, atk in ipairs(env.performAttacks) do
        assert(atk.attacker == puck, "Shard attack must attribute attacker to Puck")
        assert(atk.useProj == false and atk.procs == true and atk.skipCd == true, "PerformAttack on projectile arrival must use bUseProjectile=false, procs=true, skipCd=true")
    end

    -- 3. Solo returning enemy fallback (with empty GetRangedProjectileName -> puck_base_attack.vpcf fallback)
    farA:RemoveSelf(); farB:RemoveSelf(); boss:RemoveSelf()
    puck.projName = ""
    v1.pos = env.Vec(200, 0, 128)
    env.clearLogs()
    _G.wc_phase.OnSpellStart(wcPhase)
    env.advance(1.05)
    assert(#env.trackingProjectiles == 1, "Solo returning enemy must fire 1 Shard projectile from Puck")
    assert(env.trackingProjectiles[1].Source == puck and env.trackingProjectiles[1].Target == v1, "Solo fallback must originate from Puck and target v1 (never Source==Target self-shot)")
    assert(env.trackingProjectiles[1].Source ~= env.trackingProjectiles[1].Target, "Shard projectile must NEVER self-shoot (Source==Target)")
    assert(env.trackingProjectiles[1].EffectName == "particles/units/heroes/hero_puck/puck_base_attack.vpcf", "Empty projectile name must fall back to puck_base_attack.vpcf")
    _G.wc_phase.OnProjectileHit_ExtraData(wcPhase, v1, v1:GetAbsOrigin(), env.trackingProjectiles[1].ExtraData)
    assert(#env.performAttacks == 1 and env.performAttacks[1].target == v1, "Solo fallback hit must call PerformAttack on v1")

    -- 4. No Shard -> 0 Shard projectiles and 0 PerformAttack calls
    puck:RemoveModifierByName("modifier_item_aghanims_shard")
    puck.shard = false
    env.clearLogs()
    _G.wc_phase.OnSpellStart(wcPhase)
    env.advance(1.05)
    assert(#env.sounds == 1 and env.sounds[1] == "Hero_Puck.Phase_Shift", "No-shard cast should still play Phase_Shift SFX")
    assert(not v1:HasModifier("modifier_wc_exile") and not v1.noDraw, "No-shard enemy must still restore cleanly")
    assert(#env.trackingProjectiles == 0 and #env.performAttacks == 0, "No-shard Puck must fire 0 Shard attacks")

    -- 5. Preserved invariant: First-swap-only Orb duration refresh
    wcOrb.cursorPos = env.Vec(1000, 0, 128)
    _G.wc_orb.OnSpellStart(wcOrb)
    local orb = m.orb
    assert(orb ~= nil, "Orb state must exist")
    local origFinish = orb.finish
    env.advance(0.5)
    local t1 = env.getNow()
    _G.wc_jaunt.OnSpellStart(wcJaunt)
    assert(math.abs(orb.finish - (t1 + orb.life)) < 1e-6, "First jaunt swap must refresh full Orb duration")
    local afterFirst = orb.finish
    env.advance(0.6)
    local dirBefore = orb.dir
    _G.wc_jaunt.OnSpellStart(wcJaunt)
    assert(math.abs(orb.finish - afterFirst) < 1e-6 and orb.finish > origFinish, "Second jaunt swap must NOT refresh Orb duration")
    assert(orb.dir.x == -dirBefore.x, "Second jaunt swap must reverse Orb direction")

    -- 6. Preserved invariant: Dream Coil final pulse pulls tethered enemies back to original cast point
    v1.pos = env.Vec(100, 0, 128)
    local coilOrigin = env.Vec(100, 0, 128)
    wcAnchor.cursorPos = coilOrigin
    _G.wc_anchor.OnSpellStart(wcAnchor)
    assert(m.coil ~= nil and m.coil.links[v1] ~= nil, "Coil must tether v1")
    env.advance(3.9)
    assert((v1.pos - coilOrigin):Length2D() < 1e-3, "Final Coil pulse must pull tethered v1 back to original cast point, got " .. tostring(v1.pos.x))
    env.advance(0.2)
    assert(m.coil == nil, "Coil must clean up after duration")

    -- 7. P.cleanup(m) tears down active phase (both exiled & in-flight shots), orb, coil, and dome with 0 leaks / 0 double-destroys
    puck:AddNewModifier(puck, nil, "modifier_item_aghanims_shard", {})
    puck.shard = true
    env.clearLogs()
    v1.pos = env.Vec(100, 0, 128)
    -- Start Orb, Rift Dome, Coil, and Phase Shift simultaneously
    wcOrb.cursorPos = env.Vec(800, 0, 128)
    _G.wc_orb.OnSpellStart(wcOrb)
    P.cast(m, { unit = puck, ability = puck:FindAbilityByName("puck_waning_rift") }, puck, m.on)
    env.advance(0.05) -- let dome spawn
    wcAnchor.cursorPos = env.Vec(100, 0, 128)
    _G.wc_anchor.OnSpellStart(wcAnchor)
    _G.wc_phase.OnSpellStart(wcPhase)
    assert(v1:HasModifier("modifier_wc_exile") and v1.noDraw, "v1 must be exiled before cleanup")
    assert(env.countActiveParticles() > 0 and env.countActiveLinearProjs() == 1, "Expected active FX and orb projectile before cleanup")
    P.cleanup(m)
    P.cleanup(m) -- idempotent second call
    assert(not v1:HasModifier("modifier_wc_exile") and not v1.noDraw, "P.cleanup must restore exiled units immediately")
    assert(m.orb == nil and m.coil == nil and m.phase == nil and m.phases == nil and m.domes == nil, "P.cleanup must clear all Puck state")
    assert(#R.domes == 0, "P.cleanup must remove Puck domes from R.domes")
    assert(not wcJaunt.activated, "P.cleanup must deactivate wc_jaunt")
    assert(env.countActiveParticles() == 0, "P.cleanup must leave 0 active particles, got " .. tostring(env.countActiveParticles()))
    assert(env.countActiveLinearProjs() == 0, "P.cleanup must destroy linear orb projectile")
    -- Advance past all original timer expirations: 0 ghost Shard shots, 0 double-destroys
    env.clearLogs()
    env.advance(6.5)
    assert(#env.trackingProjectiles == 0 and #env.performAttacks == 0, "Cancelled phase timer must NOT launch Shard shots")
    assert(#env.doubleDestroyed == 0, "Expected 0 double-destroys after P.cleanup + timer expiry, got " .. tostring(#env.doubleDestroyed))

    -- 8. P.cleanup(m) while Shard projectile is ALREADY in flight cancels late impact
    v1.pos = env.Vec(100, 0, 128)
    env.clearLogs()
    _G.wc_phase.OnSpellStart(wcPhase)
    env.advance(1.05)
    assert(#env.trackingProjectiles == 1, "Expected 1 in-flight Shard shot")
    local inflight = env.trackingProjectiles[1]
    P.cleanup(m)
    _G.wc_phase.OnProjectileHit_ExtraData(wcPhase, inflight.Target, inflight.Target:GetAbsOrigin(), inflight.ExtraData)
    assert(#env.performAttacks == 0, "Late projectile impact after P.cleanup MUST NOT PerformAttack")
    env.advance(6.5)
    assert(#env.doubleDestroyed == 0, "Expected 0 double-destroys after in-flight cleanup")
end

local function testSilencerR7(env)
    local R = env.loadRosterShim()
    require("winter.mages")(R)
    require("winter.modes")(R)
    local S = R.modules.silencer

    local sil = env.makeUnit("npc_dota_hero_silencer", { team = DOTA_TEAM_GOODGUYS, pos = env.Vec(0, 0, 128), isHero = true })
    local ally = env.makeUnit("npc_dota_hero_sven", { team = DOTA_TEAM_GOODGUYS, pos = env.Vec(150, 0, 128), isHero = true, hp = 500, maxHp = 1000 })
    local foe1 = env.makeUnit("npc_dota_creep_badguys_melee", { pos = env.Vec(300, 0, 128), winterFoe = true })
    local foe2 = env.makeUnit("npc_dota_creep_badguys_melee", { pos = env.Vec(350, 0, 128), winterFoe = true })

    local glaives = sil:AddAbility("silencer_glaives_of_wisdom", { level = 3, manaCost = 20 })
    local curse = sil:AddAbility("silencer_curse_of_the_silent", { level = 3, specials = { damage = 60 } })
    local wcVow = sil:AddAbility("wc_vow", { level = 3 })

    -- 1. wc_vow:GetManaCost delegates to base silencer_glaives_of_wisdom (> 0) and falls back to 15
    assert(_G.wc_vow.GetManaCost(wcVow, 3) == 20, "wc_vow:GetManaCost must delegate to base glaives (20)")
    glaives.manaCost = 0
    assert(_G.wc_vow.GetManaCost(wcVow, 3) == 15, "wc_vow:GetManaCost must fall back to 15 when base returns 0")
    glaives.removed = true
    assert(_G.wc_vow.GetManaCost(wcVow, 3) == 15, "wc_vow:GetManaCost must fall back to 15 when base is missing")
    glaives.removed = false
    sil.abilities["silencer_glaives_of_wisdom"] = glaives
    glaives.manaCost = 25
    assert(_G.wc_vow.GetManaCost(wcVow, -1) == 25, "wc_vow:GetManaCost(-1) must delegate dynamically")

    local m = sil:AddNewModifier(sil, nil, "modifier_winter_gifts", {})
    m.h = sil; m.kind = "silencer"; m.on = { 1, 1, 1, 1 }; m.buff = {}; m.words = {}; m.army = {}; m.vow = true
    sil:AddNewModifier(sil, wcVow, "modifier_wc_vow", {})

    -- 2. S.healCurseAlly reads KV damage, heals proportionally to dt, plays SFX once on start, throttles VFX to 1.0s
    env.clearLogs()
    local amt0 = S.healCurseAlly(sil, ally, curse, 0.2)
    assert(math.abs(amt0 - 12) < 1e-6, "Expected 60 * 0.2 = 12 heal from Curse KV, got " .. tostring(amt0))
    assert(#env.healEvents == 1 and math.abs(env.healEvents[1].amount - 12) < 1e-6, "Ally must receive 12 heal")
    assert(#env.particleLog == 1 and env.particleLog[1].path == R.X.fx.healJ, "Initial heal tick must emit healJ burst FX")
    assert(#env.sounds == 1 and env.sounds[1] == "Hero_Silencer.Curse.Cast", "Initial heal tick must play Hero_Silencer.Curse.Cast SFX")

    -- Ticks at +0.2, +0.4, +0.6, +0.8: heals every tick, NO extra FX/SFX
    for _ = 1, 4 do
        env.advance(0.2)
        S.healCurseAlly(sil, ally, curse, 0.2)
    end
    assert(#env.healEvents == 5, "Expected 5 heal calls across 0.0..0.8s")
    assert(#env.particleLog == 1, "healJ FX must be throttled to once per 1.0s, got " .. tostring(#env.particleLog))
    assert(#env.sounds == 1, "Curse.Cast SFX must play only on initial application, got " .. tostring(#env.sounds))

    -- Tick at +1.0: emits 2nd healJ burst FX, still 1 SFX
    env.advance(0.2)
    S.healCurseAlly(sil, ally, curse, 0.2)
    assert(#env.particleLog == 2, "healJ FX must fire again at 1.0s throttle mark, got " .. tostring(#env.particleLog))
    assert(#env.sounds == 1, "Continuous ticks must not replay initial Curse.Cast SFX")

    -- Fallback to 45 * dt when ability is nil or damage == 0
    local zeroCurse = sil:AddAbility("silencer_curse_zero", { specials = { damage = 0 } })
    local amtFallback = S.healCurseAlly(sil, ally, zeroCurse, 0.5)
    assert(math.abs(amtFallback - 22.5) < 1e-6, "Fallback heal must be 45 * 0.5 = 22.5, got " .. tostring(amtFallback))

    -- Guard: dt <= 0 or dead ally returns 0
    assert(S.healCurseAlly(sil, ally, curse, 0) == 0, "dt=0 must return 0")
    ally.alive = false
    assert(S.healCurseAlly(sil, ally, curse, 0.2) == 0, "Dead ally must return 0")
    ally.alive = true

    -- Re-application after > 1.0s gap replays SFX + FX
    env.clearLogs()
    env.advance(2.0)
    S.healCurseAlly(sil, ally, curse, 0.2)
    assert(#env.particleLog == 1 and #env.sounds == 1, "Fresh Curse re-application after gap must replay FX and SFX")

    -- 3. S.cleanup(m) releases every m.words[u].fx cleanly with 0 leaks / 0 double-destroys
    local fx1 = R.X.particle("wordfx", nil, nil, foe1)
    local fx2 = R.X.particle("wordfx", nil, nil, foe2)
    m.buff[ally] = env.getNow() + 6
    m.words[foe1] = { fx = fx1, at = env.getNow() + 2, a = curse, seen = {} }
    m.words[foe2] = { fx = fx2, at = env.getNow() + 2, a = curse, seen = {} }
    m.army[foe1] = true
    assert(env.countActiveParticles() == 2, "Expected 2 active wordfx particles before S.cleanup")
    S.cleanup(m)
    S.cleanup(m) -- idempotent second call
    assert(next(m.buff) == nil, "S.cleanup must clear m.buff")
    assert(next(m.words) == nil, "S.cleanup must clear m.words")
    assert(next(m.army) == nil, "S.cleanup must clear m.army")
    assert(foe1.stoppedCount == 1, "S.cleanup must stop active Silent Army unit")
    assert(m.vow == false, "S.cleanup must reset m.vow")
    assert(not sil:HasModifier("modifier_wc_vow"), "S.cleanup must remove modifier_wc_vow")
    assert(env.countActiveParticles() == 0, "S.cleanup must release all m.words particles")
    assert(#env.doubleDestroyed == 0, "S.cleanup must cause 0 double-destroys, got " .. tostring(#env.doubleDestroyed))

    -- After S.cleanup(m), immediate next S.healCurseAlly counts as fresh application
    env.clearLogs()
    S.healCurseAlly(sil, ally, curse, 0.2)
    assert(#env.sounds == 1 and #env.particleLog == 1, "After S.cleanup(m), Curse heal must treat next call as fresh")
end

local function testClientVmSafety(env)
    local R = env.loadRosterShim()
    require("winter.mages")(R)
    require("winter.modes")(R)
    assert(R.modules.puck and R.modules.silencer, "Client VM must register puck and silencer modules cleanly")
    assert(_G.wc_vow and _G.wc_vow.GetManaCost, "Client VM must expose wc_vow:GetManaCost")
    assert(_G.wc_phase and _G.wc_phase.OnProjectileHit_ExtraData, "Client VM must load wc_phase cleanly")
end

local function run()
    local cases = {
        { name = "Puck Phase Shift Shard & cleanup", fn = testPuckPhaseShiftAndCleanup, client = false },
        { name = "Silencer vow mana, Curse heal & cleanup", fn = testSilencerR7, client = false },
        { name = "Client VM load safety", fn = testClientVmSafety, client = true },
    }
    for _, case in ipairs(cases) do
        local env = makeMockEnv(case.client)
        local ok, err = pcall(case.fn, env)
        env.restore()
        if not ok then error(case.name .. ": " .. tostring(err), 0) end
    end
    print("[WC] check_puck_silencer_r7 passed (Puck Shard source=v, solo fallback, no-shard, Orb/Coil invariants, cleanup; Silencer vow cost, KV heal throttle, cleanup; Client VM safety)")
end

local isMain = (arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_puck_silencer_r7%.lua$")) and (... == nil)
if isMain then run() end

return { run = run }
