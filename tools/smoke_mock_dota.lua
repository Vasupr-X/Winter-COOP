-- Winter Coop L2 Mock-Dota Lua 5.1 / LuaJIT Smoke & Contract Test Suite
-- Executes real game modules against a faithful Mock Dota 2 VScript API.
-- Usage: <lua5.1|luajit> tools/smoke_mock_dota.lua [repo_root]
-- Fail Fast: exits non-zero if any FAIL check triggers.

local repoRoot = (arg and arg[1]) or "."
repoRoot = repoRoot:gsub("\\", "/"):gsub("/+$", "")
local addonRoot = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop"
local vscripts = addonRoot .. "/scripts/vscripts"

package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. repoRoot .. "/?.lua;" .. package.path

-- Minimal Valve KeyValues parser for LoadKeyValues()
local function parseKVFile(fullPath)
    local fh = io.open(fullPath, "rb")
    if not fh then return {} end
    local text = fh:read("*a")
    fh:close()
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
            if tok == "}" then idx = idx + 1; return t end
            if type(tok) ~= "table" then idx = idx + 1
            else
                local key = tok.str
                idx = idx + 1
                local val = tokens[idx]
                if val == "{" then
                    idx = idx + 1
                    t[key] = parseBlock()
                elseif type(val) == "table" then
                    idx = idx + 1
                    t[key] = tonumber(val.str) or val.str
                end
            end
        end
        return t
    end
    local root = parseBlock()
    -- Valve LoadKeyValues returns the inner table of the single top-level root block
    local firstKey, firstVal = next(root)
    if firstKey and next(root, firstKey) == nil and type(firstVal) == "table" then
        return firstVal
    end
    return root
end

local results = {}
local failCount, warnCount, passCount = 0, 0, 0

local function record(severity, id, msg)
    results[#results + 1] = { severity = severity, id = id, msg = msg }
    if severity == "FAIL" then failCount = failCount + 1
    elseif severity == "WARN" then warnCount = warnCount + 1
    else passCount = passCount + 1 end
    print(string.format("[%s] %s: %s", severity, id, msg))
end

-- ============================================================================
-- Faithful Mock Dota 2 VScript Environment Factory
-- ============================================================================
local function installMockDota()
    -- Reset loaded winter/addon modules so each major check can start clean
    for k in pairs(package.loaded) do
        if k == "addon_game_mode" or k:match("^winter%.") or k:match("^wc_") or k:match("^modifier_") then
            package.loaded[k] = nil
        end
    end

    local now = 10.0
    local nextEntIdx = 100
    local nextParticleId = 1
    local entitiesByIdx = {}
    local activeParticles = {}
    local doubleDestroyedParticles = {}
    local totalParticlesCreated = 0
    local soundsStarted = {}
    local soundsStopped = {}
    local damageEvents = {}
    local contextThinks = {}
    local gameEventListeners = {}
    local customEventListeners = {}
    local linkedModifiers = {}
    local unitList = {}

    -- Globals & Constants
    class = function(base) return base or {} end
    DOTA_TEAM_GOODGUYS = 2
    DOTA_TEAM_BADGUYS  = 3
    DOTA_TEAM_NEUTRALS = 4
    DOTA_TEAM_CUSTOM_1 = 6
    DOTA_TEAM_CUSTOM_2 = 7
    DOTA_GAMERULES_STATE_PRE_GAME = 6
    DOTA_GAMERULES_STATE_GAME_IN_PROGRESS = 7
    DOTA_GAMERULES_STATE_POST_GAME = 8
    DOTA_UNIT_TARGET_TEAM_ENEMY = 2
    DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
    DOTA_UNIT_TARGET_TEAM_BOTH = 3
    DOTA_UNIT_TARGET_HERO = 1
    DOTA_UNIT_TARGET_BASIC = 18
    DOTA_UNIT_TARGET_ALL = 55
    DOTA_UNIT_TARGET_FLAG_NONE = 0
    DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
    DOTA_UNIT_TARGET_FLAG_INVULNERABLE = 64
    DOTA_UNIT_TARGET_FLAG_NOT_MAGIC_IMMUNE_ALLIES = 32
    DOTA_UNIT_ORDER_MOVE_TO_POSITION = 1
    DOTA_UNIT_ORDER_ATTACK_TARGET = 4
    DOTA_UNIT_ORDER_CAST_POSITION = 5
    DOTA_UNIT_ORDER_CAST_TARGET = 6
    DOTA_UNIT_ORDER_CAST_NO_TARGET = 8
    DOTA_ABILITY_BEHAVIOR_HIDDEN = 1
    DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
    DOTA_ABILITY_BEHAVIOR_NO_TARGET = 4
    DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8
    DOTA_ABILITY_BEHAVIOR_POINT = 16
    DOTA_ABILITY_BEHAVIOR_AOE = 32
    DOTA_ABILITY_BEHAVIOR_CHANNELLED = 128
    DOTA_ABILITY_BEHAVIOR_TOGGLE = 512
    DOTA_ABILITY_BEHAVIOR_AUTOCAST = 4096
    DAMAGE_TYPE_PHYSICAL = 1
    DAMAGE_TYPE_MAGICAL = 2
    DAMAGE_TYPE_PURE = 4
    DOTA_DAMAGE_FLAG_NONE = 0
    DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16
    DOTA_DAMAGE_FLAG_NON_LETHAL = 128
    DOTA_ModifyGold_Unspecified = 0
    PATTACH_ABSORIGIN = 0
    PATTACH_ABSORIGIN_FOLLOW = 1
    PATTACH_CUSTOMORIGIN = 2
    PATTACH_POINT = 4
    PATTACH_POINT_FOLLOW = 5
    PATTACH_WORLDORIGIN = 8
    FIND_ANY_ORDER = 0
    FIND_CLOSEST = 1
    ACT_DOTA_CAST_ABILITY_1 = 1510
    ACT_DOTA_CAST_ABILITY_2 = 1511
    ACT_DOTA_CAST_ABILITY_3 = 1512
    ACT_DOTA_CAST_ABILITY_4 = 1513
    ACT_DOTA_CAST_ABILITY_5 = 1514
    ACT_DOTA_CAST_ABILITY_6 = 1515
    ACT_DOTA_ATTACK = 1503
    ACT_DOTA_TELEPORT = 1525
    ACT_DOTA_CHANNEL_ABILITY_1 = 1530
    LUA_MODIFIER_MOTION_NONE = 0
    LUA_MODIFIER_MOTION_HORIZONTAL = 1
    LUA_MODIFIER_MOTION_VERTICAL = 2
    LUA_MODIFIER_MOTION_BOTH = 3

    -- Standard Dota 2 MODIFIER_STATE_* / MODIFIER_PROPERTY_* / MODIFIER_EVENT_* enum constants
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
        "MODIFIER_STATE_TAUNTED","MODIFIER_STATE_CANNOT_BE_MOTION_CONTROLLED",
        "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE","MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT",
        "MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE","MODIFIER_PROPERTY_MOVESPEED_LIMIT",
        "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT","MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE",
        "MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE","MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE",
        "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE","MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS",
        "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS","MODIFIER_PROPERTY_HEALTH_BONUS",
        "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT","MODIFIER_PROPERTY_HEALTH_REGEN_PERCENTAGE",
        "MODIFIER_PROPERTY_MANA_REGEN_CONSTANT","MODIFIER_PROPERTY_STATS_STRENGTH_BONUS",
        "MODIFIER_PROPERTY_STATS_AGILITY_BONUS","MODIFIER_PROPERTY_STATS_INTELLECT_BONUS",
        "MODIFIER_PROPERTY_MODEL_CHANGE","MODIFIER_PROPERTY_MODEL_SCALE",
        "MODIFIER_PROPERTY_MIN_HEALTH","MODIFIER_PROPERTY_DISABLE_HEALING",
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
        "MODIFIER_EVENT_ON_ATTACK_LANDED","MODIFIER_EVENT_ON_ATTACK_START","MODIFIER_EVENT_ON_ATTACK",
        "MODIFIER_EVENT_ON_TAKEDAMAGE","MODIFIER_EVENT_ON_DEATH","MODIFIER_EVENT_ON_ABILITY_EXECUTED",
        "MODIFIER_EVENT_ON_ABILITY_FULLY_CAST","MODIFIER_EVENT_ON_UNIT_MOVED","MODIFIER_EVENT_ON_ORDER",
        "MODIFIER_EVENT_ON_HEAL_RECEIVED","MODIFIER_EVENT_ON_SPENT_MANA","MODIFIER_EVENT_ON_RESPAWN",
        "MODIFIER_EVENT_ON_ATTACK_FAIL","MODIFIER_EVENT_ON_MODEL_CHANGED","MODIFIER_EVENT_ON_STATE_CHANGED",
        "DOTA_UNIT_TARGET_FLAG_DEAD","DOTA_UNIT_TARGET_FLAG_NOT_ILLUSIONS","DOTA_UNIT_TARGET_FLAG_NO_INVIS",
        "DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE","DOTA_UNIT_TARGET_FLAG_OUT_OF_WORLD",
        "DOTA_UNIT_TARGET_BUILDING","DOTA_UNIT_TARGET_CREEP","DOTA_UNIT_TARGET_MECHANICAL",
        "DOTA_UNIT_TARGET_TREE","DOTA_UNIT_TARGET_OTHER","DOTA_UNIT_TARGET_CUSTOM",
        "DOTA_ABILITY_BEHAVIOR_DIRECTIONAL","DOTA_ABILITY_BEHAVIOR_IMMEDIATE","DOTA_ABILITY_BEHAVIOR_IGNORE_BACKSWING",
        "DOTA_ABILITY_BEHAVIOR_DONT_RESUME_ATTACK","DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE",
        "DOTA_ABILITY_BEHAVIOR_ROOT_DISABLES","DOTA_ABILITY_BEHAVIOR_UNRESTRICTED",
        "DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING","DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE",
        "DOTA_PROJECTILE_ATTACHMENT_ATTACK_1","DOTA_PROJECTILE_ATTACHMENT_ATTACK_2",
        "DOTA_PROJECTILE_ATTACHMENT_HITLOCATION","DOTA_DAMAGE_FLAG_HPLOSS","DOTA_DAMAGE_FLAG_REFLECTION",
        "DOTA_DAMAGE_FLAG_IGNORES_BASE_PHYSICAL_ARMOR","DOTA_DAMAGE_FLAG_BYPASSES_INVULNERABILITY",
        "DOTA_DAMAGE_FLAG_BYPASSES_BLOCK","DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS",
        "DOTA_UNIT_ORDER_HOLD_POSITION","DOTA_UNIT_ORDER_STOP","DOTA_UNIT_ORDER_CAST_TOGGLE",
        "DOTA_UNIT_ORDER_CAST_TARGET_TREE","DOTA_UNIT_ORDER_ATTACK_MOVE","DOTA_UNIT_ORDER_MOVE_TO_TARGET",
        "DOTA_UNIT_ORDER_PICKUP_ITEM","DOTA_UNIT_ORDER_GIVE_ITEM","DOTA_UNIT_ORDER_PURCHASE_ITEM",
        "ACT_DOTA_RUN","ACT_DOTA_IDLE","ACT_DOTA_DIE","ACT_DOTA_FLAIL","ACT_DOTA_SPAWN",
        "ACT_DOTA_VICTORY","ACT_DOTA_DEFEAT","ACT_DOTA_TELEPORT_END","ACT_DOTA_OVERRIDE_ABILITY_1",
        "ACT_DOTA_OVERRIDE_ABILITY_2","ACT_DOTA_OVERRIDE_ABILITY_3","ACT_DOTA_OVERRIDE_ABILITY_4",
        "ACT_DOTA_CHANNEL_ABILITY_2","ACT_DOTA_CHANNEL_ABILITY_3","ACT_DOTA_CHANNEL_ABILITY_4",
        "ACT_DOTA_CHANNEL_ABILITY_5","ACT_DOTA_CHANNEL_ABILITY_6","ACT_DOTA_ATTACK2","ACT_DOTA_ATTACK_EVENT",
        "ACT_DOTA_CAST_ABILITY_7","ACT_DOTA_CAST_GHOST_WALK","ACT_DOTA_RATTLETRAP_HOOKSHOT_START",
        "ACT_DOTA_RATTLETRAP_POWERCOGS","ACT_DOTA_TINKER_REARM1","ACT_DOTA_MK_STRIKE",
        "ACT_DOTA_ANCESTRAL_SPIRIT","ACT_DOTA_ECHO_STOMP","ACT_DOTA_EARTH_SPLITTER",
        "DOTA_ATTRIBUTE_STRENGTH","DOTA_ATTRIBUTE_AGILITY","DOTA_ATTRIBUTE_INTELLECT","DOTA_ATTRIBUTE_ALL",
        "DOTA_RUNE_DOUBLEDAMAGE","DOTA_RUNE_HASTE","DOTA_RUNE_ILLUSION","DOTA_RUNE_INVISIBILITY",
        "DOTA_RUNE_REGENERATION","DOTA_RUNE_ARCANE","DOTA_RUNE_SHIELD",
        "PATTACH_OVERHEAD_FOLLOW","PATTACH_EYES_FOLLOW","PATTACH_ROOTBONE_FOLLOW","PATTACH_RENDERORIGIN_FOLLOW",
    }
    for idx, ename in ipairs(dotaEnums) do
        if _G[ename] == nil then _G[ename] = 1000 + idx end
    end

    -- Vector implementation
    local VecMT = {}
    VecMT.__index = VecMT
    function Vector(x, y, z)
        return setmetatable({ x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }, VecMT)
    end
    function VecMT:__add(b) return Vector(self.x + b.x, self.y + b.y, self.z + b.z) end
    function VecMT:__sub(b) return Vector(self.x - b.x, self.y - b.y, self.z - b.z) end
    function VecMT:__mul(s)
        if type(self) == "number" then return Vector(self * s.x, self * s.y, self * s.z) end
        return Vector(self.x * s, self.y * s, self.z * s)
    end
    function VecMT:__div(s) return Vector(self.x / s, self.y / s, self.z / s) end
    function VecMT:__unm() return Vector(-self.x, -self.y, -self.z) end
    function VecMT:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
    function VecMT:Length() return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z) end
    function VecMT:Normalized()
        local l = self:Length()
        if l < 1e-6 then return Vector(1, 0, 0) end
        return Vector(self.x / l, self.y / l, self.z / l)
    end
    function VecMT:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end

    function RandomInt(a, b) return math.random(a, b) end
    function RandomFloat(a, b) return a + math.random() * (b - a) end
    function RandomVector(len) local ang = math.random() * 6.28318; return Vector(math.cos(ang)*(len or 1), math.sin(ang)*(len or 1), 0) end
    function GetGroundPosition(v, _) return Vector(v.x, v.y, v.z or 128) end
    function GetGroundHeight(v, _) return 128 end
    function FindClearSpaceForUnit(u, pos, _) if u and u._pos then u._pos = Vector(pos.x, pos.y, pos.z) end end
    function GridNav_IsTraversable() return true end
    GridNav = {
        IsTraversable = function() return true end,
        IsBlocked = function() return false end,
        CanFindPath = function() return true end,
        DestroyTreesAroundPoint = function() end,
        RegrowAllTrees = function() end,
    }

    local function makeAbility(name, opts)
        opts = opts or {}
        local behaviorInt = opts.behaviorInt or DOTA_ABILITY_BEHAVIOR_NO_TARGET
        local ab = {
            _name = name,
            _level = opts.level or 1,
            _cdEnd = 0,
            _manaCost = opts.manaCost or 50,
            _castRange = opts.castRange or 700,
            _behaviorInt = behaviorInt,
        }
        function ab:GetAbilityName() return self._name end
        function ab:GetName() return self._name end
        function ab:GetLevel() return self._level end
        function ab:SetLevel(l) self._level = l end
        function ab:IsNull() return false end
        function ab:IsActivated() return true end
        function ab:IsHidden() return false end
        function ab:IsPassive() return bit and bit.band(self._behaviorInt, DOTA_ABILITY_BEHAVIOR_PASSIVE) ~= 0 or false end
        function ab:IsCooldownReady() return now >= self._cdEnd end
        function ab:GetCooldownTimeRemaining() return math.max(0, self._cdEnd - now) end
        function ab:StartCooldown(d) self._cdEnd = now + (d or 5) end
        function ab:EndCooldown() self._cdEnd = 0 end
        function ab:GetManaCost() return self._manaCost end
        function ab:GetEffectiveCastRange() return self._castRange end
        function ab:GetCastRange() return self._castRange end
        function ab:GetBehaviorInt() return self._behaviorInt end
        -- Simulate Source 2 uint64 userdata trap when GetBehavior() is passed directly to bit.band()!
        function ab:GetBehavior()
            if opts.simulateUint64Userdata then
                return { _uint64_userdata_sim = self._behaviorInt }
            end
            return self._behaviorInt
        end
        function ab:GetSpecialValueFor(k) return (opts.specials and opts.specials[k]) or 100 end
        function ab:IsFullyCastable() return self._level > 0 and self:IsCooldownReady() end
        return ab
    end

    local function makeUnit(unitName, pos, teamNum, isHero, playerId)
        nextEntIdx = nextEntIdx + 1
        local idx = nextEntIdx
        local u = {
            _idx = idx,
            _name = unitName or "npc_test_unit",
            _pos = pos and Vector(pos.x, pos.y, pos.z) or Vector(0, 0, 128),
            _fwd = Vector(1, 0, 0),
            _team = teamNum or DOTA_TEAM_BADGUYS,
            _isHero = not not isHero,
            _playerId = playerId or -1,
            _alive = true,
            _null = false,
            _hp = 2000,
            _maxHp = 2000,
            _mana = 1000,
            _maxMana = 1000,
            _gold = 1000,
            _level = 10,
            _attackRange = 150,
            _moveSpeed = 320,
            _modifiers = {},
            _abilities = {},
            _items = {},
            _thinks = {},
        }
        function u:entindex() return self._idx end
        function u:GetEntityIndex() return self._idx end
        function u:GetUnitName() return self._name end
        function u:GetName() return self._name end
        function u:GetClassname() return self._isHero and "npc_dota_hero" or "npc_dota_creature" end
        function u:GetAbsOrigin() return Vector(self._pos.x, self._pos.y, self._pos.z) end
        function u:SetAbsOrigin(p) self._pos = Vector(p.x, p.y, p.z) end
        function u:SetOrigin(p) self:SetAbsOrigin(p) end
        function u:GetForwardVector() return Vector(self._fwd.x, self._fwd.y, self._fwd.z) end
        function u:SetForwardVector(v) self._fwd = v:Normalized() end
        function u:FaceTowards(p) local d = p - self._pos; if d:Length2D() > 1 then self._fwd = d:Normalized() end end
        function u:GetTeamNumber() return self._team end
        function u:GetTeam() return self._team end
        function u:SetTeam(t) self._team = t end
        function u:IsRealHero() return self._isHero end
        function u:IsHero() return self._isHero end
        function u:IsIllusion() return false end
        function u:IsAlive() return self._alive and not self._null end
        function u:IsNull() return self._null end
        function u:IsReincarnating() return false end
        function u:IsStunned() return false end
        function u:IsHexed() return false end
        function u:IsSilenced() return false end
        function u:IsChanneling() return false end
        function u:IsInvulnerable() return false end
        function u:IsMagicImmune() return false end
        function u:IsAttackImmune() return false end
        function u:IsOutOfGame() return false end
        function u:IsRooted() return false end
        function u:GetHealth() return self._hp end
        function u:GetMaxHealth() return self._maxHp end
        function u:GetHealthPercent() return (self._maxHp > 0) and (self._hp / self._maxHp * 100) or 0 end
        function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
        function u:SetBaseMaxHealth(v) self._maxHp = v; self._hp = math.min(self._hp, v) end
        function u:SetMaxHealth(v) self._maxHp = v end
        function u:Heal(v) self:SetHealth(self._hp + (v or 0)) end
        function u:GetMana() return self._mana end
        function u:GetMaxMana() return self._maxMana end
        function u:SetMana(v) self._mana = math.max(0, math.min(self._maxMana, v)) end
        function u:GetLevel() return self._level end
        function u:GetPlayerOwnerID() return self._playerId end
        function u:GetPlayerID() return self._playerId end
        function u:GetGold() return self._gold end
        function u:SetGold(g) self._gold = g end
        function u:ModifyGold(d) self._gold = math.max(0, self._gold + (d or 0)) end
        function u:Script_GetAttackRange() return self._attackRange end
        function u:GetBaseAttackRange() return self._attackRange end
        function u:GetBaseDamageMin() return 60 end
        function u:GetBaseDamageMax() return 80 end
        function u:SetBaseDamageMin() end
        function u:SetBaseDamageMax() end
        function u:SetPhysicalArmorBaseValue() end
        function u:SetBaseMagicalResistanceValue() end
        function u:SetBaseMoveSpeed(s) self._moveSpeed = s end
        function u:GetIdealSpeed() return self._moveSpeed end
        function u:SetModelScale() end
        function u:SetRenderColor() end
        function u:SetHullRadius() end
        function u:SetMinimumGoldBounty() end
        function u:SetMaximumGoldBounty() end
        function u:SetDeathXP() end
        function u:SetForceAttackTarget() end
        function u:StartGesture() end
        function u:StartGestureWithPlaybackRate() end
        function u:FadeGesture() end
        function u:Stop() end
        function u:Interrupt() end
        function u:MoveToPosition() end
        function u:MoveToPositionAggressive() end
        function u:MoveToTargetToAttack() end
        function u:PerformAttack() end
        function u:EmitSound(s) soundsStarted[#soundsStarted + 1] = s end
        function u:StopSound(s) soundsStopped[#soundsStopped + 1] = s end
        function u:AddNewModifier(caster, ab, name, kv)
            local mod = { _name = name, _stacks = 0, _end = (kv and kv.duration) and (now + kv.duration) or nil }
            function mod:IsNull() return false end
            function mod:Destroy() u._modifiers[name] = nil end
            function mod:SetStackCount(c) self._stacks = c end
            function mod:GetStackCount() return self._stacks end
            function mod:ForceRefresh() end
            function mod:SetDuration(d) self._end = d and (now + d) or nil end
            function mod:GetRemainingTime() return self._end and math.max(0, self._end - now) or -1 end
            self._modifiers[name] = mod
            return mod
        end
        function u:HasModifier(name) return self._modifiers[name] ~= nil end
        function u:FindModifierByName(name) return self._modifiers[name] end
        function u:RemoveModifierByName(name) self._modifiers[name] = nil end
        function u:GetAbilityCount() return #self._abilities end
        function u:GetAbilityByIndex(i) return self._abilities[i + 1] end
        function u:FindAbilityByName(n)
            for _, a in ipairs(self._abilities) do if a._name == n then return a end end
            return nil
        end
        function u:AddAbility(n, opts)
            local a = makeAbility(n, opts)
            self._abilities[#self._abilities + 1] = a
            return a
        end
        function u:GetItemInSlot(i) return self._items[i + 1] end
        function u:ForceKill() self._alive = false; self._hp = 0 end
        function u:Kill() self:ForceKill() end
        function u:RespawnHero() self._alive = true; self._hp = self._maxHp end
        function u:RemoveSelf() self._null = true; self._alive = false end
        function u:SetContextThink(key, fn, delay)
            if fn == nil then
                self._thinks[key] = nil
            else
                self._thinks[key] = { fn = fn, nextAt = now + (delay or 0) }
            end
        end
        function u:SetControllableByPlayer() end
        function u:SetOwner() end
        entitiesByIdx[idx] = u
        unitList[#unitList + 1] = u
        return u
    end

    CreateUnitByName = function(name, pos, _, _, _, teamNum)
        return makeUnit(name, pos, teamNum, false, -1)
    end
    CreateUnitByNameAsync = function(name, pos, _, _, _, teamNum, cb)
        local u = makeUnit(name, pos, teamNum, false, -1)
        if cb then cb(u) end
    end
    SpawnEntityFromTableSynchronous = function(cls, kv)
        local e = makeUnit(cls, kv and kv.origin or Vector(0,0,128), DOTA_TEAM_NEUTRALS, false, -1)
        function e:SetEnabled() end
        function e:FireOutput() end
        return e
    end
    EntIndexToHScript = function(idx) return entitiesByIdx[idx] end
    UTIL_Remove = function(u) if u and u.RemoveSelf then u:RemoveSelf() end end
    UTIL_RemoveImmediate = UTIL_Remove
    IsValidEntity = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end
    IsServer = function() return true end
    IsClient = function() return false end

    FindUnitsInRadius = function(teamNum, pos, _, radius, targetTeam, _, _, _, _)
        local out = {}
        for _, u in ipairs(unitList) do
            if not u._null and u._alive then
                local okTeam = (targetTeam == DOTA_UNIT_TARGET_TEAM_BOTH)
                    or (targetTeam == DOTA_UNIT_TARGET_TEAM_ENEMY and u._team ~= teamNum)
                    or (targetTeam == DOTA_UNIT_TARGET_TEAM_FRIENDLY and u._team == teamNum)
                if okTeam and (u._pos - pos):Length2D() <= (radius or 0) then
                    out[#out + 1] = u
                end
            end
        end
        return out
    end

    ApplyDamage = function(spec)
        local dmg = tonumber(spec and spec.damage) or 0
        damageEvents[#damageEvents + 1] = { victim = spec and spec.victim, attacker = spec and spec.attacker, damage = dmg }
        if spec and spec.victim and not spec.victim:IsNull() then
            spec.victim:SetHealth(math.max(1, spec.victim:GetHealth() - dmg))
        end
        return dmg
    end

    EmitSoundOn = function(s, _) soundsStarted[#soundsStarted + 1] = s end
    EmitSoundOnLocationWithCaster = function(_, s, _) soundsStarted[#soundsStarted + 1] = s end
    StopSoundOn = function(s, _) soundsStopped[#soundsStopped + 1] = s end
    ExecuteOrderFromTable = function() end
    DebugDrawCircle = function() end
    DebugDrawLine = function() end
    DebugDrawBox = function() end
    PrecacheResource = function() end
    PrecacheUnitByNameSync = function() end
    PrecacheItemByNameSync = function() end
    LinkLuaModifier = function(name, file, motion) linkedModifiers[name] = { file = file, motion = motion } end
    ListenToGameEvent = function(ev, fn) gameEventListeners[ev] = gameEventListeners[ev] or {}; table.insert(gameEventListeners[ev], fn); return #gameEventListeners[ev] end
    StopListeningToGameEvent = function() end
    LoadKeyValues = function(relPath)
        if not relPath then return {} end
        return parseKVFile(addonRoot .. "/" .. tostring(relPath))
    end
    AddFOWViewer = function() end
    SendToServerConsole = function() end
    Say = function() end
    DoUniqueString = function(p) nextEntIdx = nextEntIdx + 1; return (p or "u") .. tostring(nextEntIdx) end

    ParticleManager = {
        CreateParticle = function(_, path, _, _)
            local id = nextParticleId
            nextParticleId = nextParticleId + 1
            totalParticlesCreated = totalParticlesCreated + 1
            activeParticles[id] = { path = path, destroyed = false, released = false }
            return id
        end,
        CreateParticleForPlayer = function(self, path, a, b, _)
            return self:CreateParticle(path, a, b)
        end,
        SetParticleControl = function() end,
        SetParticleControlEnt = function() end,
        SetParticleControlForward = function() end,
        DestroyParticle = function(_, id, _)
            local p = activeParticles[id]
            if not p then return end
            if p.destroyed then
                doubleDestroyedParticles[#doubleDestroyedParticles + 1] = { id = id, path = p.path, op = "DestroyParticle" }
            end
            p.destroyed = true
        end,
        ReleaseParticleIndex = function(_, id)
            local p = activeParticles[id]
            if not p then return end
            if p.released then
                doubleDestroyedParticles[#doubleDestroyedParticles + 1] = { id = id, path = p.path, op = "ReleaseParticleIndex" }
            end
            p.released = true
        end,
    }

    ProjectileManager = {
        CreateTrackingProjectile = function() return 1 end,
        CreateLinearProjectile = function() return 1 end,
    }

    CustomGameEventManager = {
        RegisterListener = function(_, name, fn) customEventListeners[name] = fn; return 1 end,
        Send_ServerToAllClients = function() end,
        Send_ServerToPlayer = function() end,
    }
    CustomNetTables = {
        SetTableValue = function() end,
        GetTableValue = function() return nil end,
    }
    -- Map-owned entities outlive an encounter. Bind only names present in Hammer.
    local brushes={}
    DoEntFireByInstanceHandle=function(u,input)
        assert(input=="Enable" or input=="Disable")
        u.hidden=input=="Disable"
    end
    Entities = {
        FindByName = function(_,_,name)
            local x,y=name:match("^et_tile_([%d%-]+)_([%d%-]+)$")
            if not x then return nil end
            if not brushes[name] then
                local fh=assert(io.open(repoRoot.."/files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/maps/winter_coliseum.vmap","rb"))
                local source=fh:read("*a")
                fh:close()
                for gx,gy in source:gmatch('"targetname" "string" "et_tile_([%d%-]+)_([%d%-]+)"') do
                    local id="et_tile_"..gx.."_"..gy
                    assert(not brushes[id],"duplicate "..id)
                    local u=makeUnit(id,Vector(480*tonumber(gx),480*tonumber(gy),-168),DOTA_TEAM_NEUTRALS,false,-1)
                    function u:SetRenderColor(r,g,b) self.tint={r,g,b} end
                    brushes[id]=u
                end
            end
            return brushes[name]
        end,
        FindByClassname = function() return nil end,
        FindAllByClassname = function() return {} end,
        FindAllInSphere = function() return {} end,
        FindAllByName = function() return {} end,
    }
    PlayerResource = {
        IsValidPlayerID = function(_, id) return id >= 0 and id < 4 end,
        GetTeam = function() return DOTA_TEAM_GOODGUYS end,
        GetSelectedHeroEntity = function() return nil end,
        GetPlayer = function() return nil end,
        GetPlayerCountForTeam = function() return 1 end,
        ReplaceHeroWith = function(_, id, name) return makeUnit(name, Vector(0,0,128), DOTA_TEAM_GOODGUYS, true, id) end,
    }

    local modeEntity = {
        _thinks = contextThinks,
        SetContextThink = function(_, key, fn, delay)
            if fn == nil then contextThinks[key] = nil
            else contextThinks[key] = { fn = fn, nextAt = now + (delay or 0) } end
        end,
        SetBuybackEnabled = function() end,
        SetDaynightCycleDisabled = function() end,
        SetFogOfWarDisabled = function() end,
        SetUnseenFogOfWarEnabled = function() end,
        SetCustomGameForceHero = function() end,
        SetExecuteOrderFilter = function() end,
        SetDamageFilter = function() end,
        SetModifyGoldFilter = function() end,
        SetModifierGainedFilter = function() end,
        SetThink = function(self, fn, key, delay) self:SetContextThink(key or "think", fn, delay) end,
        SetFixedRespawnTime = function() end,
        SetCameraDistanceOverride = function() end,
    }

    GameRules = {
        GetGameTime = function() return now end,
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
        GetDOTATime = function() return now end,
    }

    local env = {
        getTime = function() return now end,
        advanceTime = function(dt)
            now = now + dt
            for _, u in ipairs(unitList) do
                if not u._null then
                    for k, th in pairs(u._thinks) do
                        if th and now >= th.nextAt then
                            local ok, nxt = pcall(th.fn)
                            if not ok then
                                u._thinks[k] = nil
                                error("Unit think error (" .. tostring(k) .. "): " .. tostring(nxt))
                            elseif type(nxt) == "number" then
                                th.nextAt = now + nxt
                            else
                                u._thinks[k] = nil
                            end
                        end
                    end
                end
            end
        end,
        makeUnit = makeUnit,
        makeAbility = makeAbility,
        contextThinks = contextThinks,
        doubleDestroyedParticles = doubleDestroyedParticles,
        getParticlesCreated = function() return totalParticlesCreated end,
        assertTitanCleanup = function()
            for id,fx in pairs(activeParticles) do
                assert(fx.released,"live FX "..id.." "..tostring(fx.path))
            end
            for _,u in ipairs(unitList) do
                local n=u:GetUnitName()
                if n=="npc_winter_et_spirit" or n=="prop_dynamic" or n=="npc_winter_elder_titan_boss" then
                    assert(u:IsNull(),"retained "..n)
                end
            end
        end,
        resetParticleStats = function()
            totalParticlesCreated = 0
            for i = #doubleDestroyedParticles, 1, -1 do doubleDestroyedParticles[i] = nil end
        end,
        damageEvents = damageEvents,
        linkedModifiers = linkedModifiers,
    }
    return env
end

-- ============================================================================
-- SMOKE 1: Activate() Full Boot & TestTools Manifest Contract
-- ============================================================================
do
    local env = installMockDota()
    local loadOk, loadErr = pcall(function()
        require("addon_game_mode")
        assert(type(Activate) == "function", "Activate() global not defined")
        Activate()
    end)
    if not loadOk then
        record("FAIL", "L2_ACTIVATE_BOOT", "Activate() crashed on boot: " .. tostring(loadErr))
    else
        if not env.contextThinks["winter_director"] then
            record("FAIL", "L2_ACTIVATE_BOOT", "Activate() returned without registering SetContextThink('winter_director', tick)")
        else
            record("PASS", "L2_ACTIVATE_BOOT", "Activate() completed cleanly and registered winter_director tick")
        end

        -- SMOKE 2: Validate WinterTestTools manifest & every action contract
        local tt = GameRules.WinterTestTools
        local manifestFn = tt and (tt.buildManifest or tt.getManifest)
        if not tt or not manifestFn then
            record("FAIL", "L2_TEST_TOOLS_CONTRACT", "GameRules.WinterTestTools not initialized")
        else
            local manifest = manifestFn(tt)
            local validCats = {}
            for _, c in ipairs(manifest.categories or {}) do validCats[c.id] = true end
            local badActions = {}
            local actionCount = 0
            for _, act in pairs(tt.actions or {}) do
                actionCount = actionCount + 1
                if type(act.run) ~= "function" then
                    badActions[#badActions + 1] = tostring(act.id) .. "(missing run fn)"
                end
                if act.category and not validCats[act.category] then
                    badActions[#badActions + 1] = tostring(act.id) .. "(unknown category " .. tostring(act.category) .. ")"
                end
            end
            if #badActions > 0 then
                record("FAIL", "L2_TEST_TOOLS_CONTRACT", string.format("%d/%d actions violate TestTools contract: %s", #badActions, actionCount, table.concat(badActions, ", ")))
            else
                record("PASS", "L2_TEST_TOOLS_CONTRACT", string.format("All %d registered TestTools actions across %d categories satisfy contract", actionCount, #(manifest.categories or {})))
            end
        end

        -- SMOKE 2B: Runtime LinkLuaModifier Integrity Check (catches typos like Lich's 'modifier_wc_embrace')
        do
            local missingMods = {}
            local seenMissing = {}
            local probeFiles = {
                "winter/companions.lua",
                "winter/support.lua",
                "winter/swordsman.lua",
                "winter/mages.lua",
                "winter/second.lua",
                "winter/second_lycan.lua",
                "winter/second_brew.lua",
                "winter/pack_sven.lua",
                "winter/pack_pb.lua",
                "winter/pack_chen.lua",
                "winter/bosses/elder_titan.lua",
                "winter/bosses/titan_spirit.lua",
                "winter/bosses/titan_floor.lua",
                "winter/bosses/titan_splitter.lua",
                "winter/pack_techies.lua",
            }
            for _, rel in ipairs(probeFiles) do
                local fh = io.open(vscripts .. "/" .. rel, "rb")
                if fh then
                    local txt = fh:read("*a")
                    fh:close()
                    for mname in txt:gmatch('HasModifier%s*%(%s*"(modifier_wc_[%w_]+)"') do
                        if not env.linkedModifiers[mname] and not seenMissing[mname] then
                            seenMissing[mname] = true
                            missingMods[#missingMods + 1] = mname .. " (" .. rel .. ")"
                        end
                    end
                    for mname in txt:gmatch('FindModifierByName%s*%(%s*"(modifier_wc_[%w_]+)"') do
                        if not env.linkedModifiers[mname] and not seenMissing[mname] then
                            seenMissing[mname] = true
                            missingMods[#missingMods + 1] = mname .. " (" .. rel .. ")"
                        end
                    end
                    for mname in txt:gmatch('AddNewModifier%s*%([^,]+,[^,]+,%s*"(modifier_wc_[%w_]+)"') do
                        if not env.linkedModifiers[mname] and not seenMissing[mname] then
                            seenMissing[mname] = true
                            missingMods[#missingMods + 1] = mname .. " (" .. rel .. ")"
                        end
                    end
                end
            end
            if #missingMods > 0 then
                record("FAIL", "L2_MODIFIER_LINK_INTEGRITY", "References unregistered custom modifiers (not registered via LinkLuaModifier during Activate): " .. table.concat(missingMods, ", "))
            else
                record("PASS", "L2_MODIFIER_LINK_INTEGRITY", "All probed custom modifier_wc_* references match runtime LinkLuaModifier registrations")
            end
        end

        -- SMOKE 3: Progression <-> Registry Pool Integrity (always run independently so Activate crash doesn't hide pool bugs)
    end

    do
        local env3 = installMockDota()
        local progOk, progErr = pcall(function()
            local Registry = require("winter.encounters.registry")
            local Manager = require("winter.encounters.manager")
            local Arena = require("winter.arena")
            local Combat = require("winter.combat")
            local Run = require("winter.run")
            local m = Manager.new()
            m:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = {} })
            pcall(function() require("winter.encounters.pack_all").init(nil) end)
            pcall(function() require("winter.bosses.ogre_duo").init() end)
            pcall(function() require("winter.bosses.treant").init() end)
            pcall(function() require("winter.bosses.pack_extra").init() end)
            pcall(function() require("winter.ai.mirror_copies").init() end)
            local Progression = require("winter.progression")
            local missing = {}
            local seen = {}
            local function checkId(id, where)
                if not Registry.get(id) and not seen[id] then
                    seen[id] = true
                    missing[#missing + 1] = tostring(id) .. " (" .. where .. ")"
                end
            end
            if Progression.NORMAL_POOL then
                for _, id in ipairs(Progression.NORMAL_POOL) do checkId(id, "NORMAL_POOL") end
            end
            if Progression.BOSS_POOL then
                for _, id in ipairs(Progression.BOSS_POOL) do checkId(id, "BOSS_POOL") end
            end
            if Progression.ACTS then
                for ai, act in ipairs(Progression.ACTS) do
                    for _, id in ipairs(act.normalPool or {}) do checkId(id, "ACT" .. ai .. ".normalPool") end
                    for _, id in ipairs(act.bossPool or {}) do checkId(id, "ACT" .. ai .. ".bossPool") end
                end
            end
            if Progression.buildCampaign then
                Progression.buildCampaign()
                for idx, st in ipairs((Progression.state and Progression.state.stages) or {}) do
                    if st.encounterId and st.kind ~= "minigame" and st.kind ~= "duels" then
                        checkId(st.encounterId, "stage#" .. idx)
                    end
                end
            end
            if #missing > 0 then
                record("FAIL", "L2_PROGRESSION_REGISTRY", "Unregistered encounter/boss IDs in progression.lua: " .. table.concat(missing, ", "))
            else
                record("PASS", "L2_PROGRESSION_REGISTRY", "All Progression pool and campaign stage encounterIds resolve in Registry")
            end
        end)
        if not progOk then
            record("FAIL", "L2_PROGRESSION_REGISTRY", "Error checking Progression vs Registry: " .. tostring(progErr))
        end
    end
end

-- ============================================================================
-- SMOKE 4: 5 New Bosses Real Dispatch, VFX Creation & Particle Double-Release
-- ============================================================================
do
    local bossIds = { "elder_titan", "ancient_apparition", "jakiro", "enigma", "razor" }
    for _, bid in ipairs(bossIds) do
        local env = installMockDota()
        local ok, err = pcall(function()
            local Manager = require("winter.encounters.manager")
            local Registry = require("winter.encounters.registry")
            local BossAI = require("winter.ai.boss_ai").new()
            local Arena = require("winter.arena")
            local Combat = require("winter.combat")
            local Run = require("winter.run")
            Arena.center = Vector(0, 0, 128)
            Arena.foes = {}
            Arena.pending = {}
            Arena.clear = function() Arena.foes = {}; Arena.pending = {} end

            local hero = env.makeUnit("npc_dota_hero_sven", Vector(220, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
            local team = { [0] = hero }
            local mgr = Manager.new()
            mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = team })
            local dir = mgr:useAIDirector(true)
            dir:setBossAI(BossAI)

            local mod = require("winter.bosses." .. bid)
            mod.init()
            local regId = Registry.get("boss_" .. bid) and ("boss_" .. bid) or bid
            assert(Registry.get(regId), "Boss not registered: " .. regId)

            env.resetParticleStats()
            mgr:start(regId, 1, env.getTime())

            local deadlockTicks = 0
            local lastActiveId = nil
            local totalBossTicks = 120
            for step = 1, totalBossTicks do
                env.advanceTime(0.1)
                mgr:update(env.getTime())
                local b = mgr.bosses:getBoss(bid)
                if b and b.activeAttack then
                    if b.activeAttack.busyUntil == 0 then
                        deadlockTicks = deadlockTicks + 1
                    end
                    lastActiveId = b.activeAttack.id
                end
            end

            if bid=="elder_titan" then
                local st=assert(mgr.active.etState)
                local diag=mgr.bosses:getBoss(bid).diag
                assert(not st.error and not mgr.active.tickError and diag.casts>0 and diag.errors==0,st.error or mgr.active.tickError or diag.lastError or "ET dispatch")
            end
            local createdFx = env.getParticlesCreated()
            mgr:abort("smoke_cleanup")

            -- Second clean restart in same match
            mgr:start(regId, 1, env.getTime())
            for step = 1, 20 do
                env.advanceTime(0.1)
                mgr:update(env.getTime())
            end
            mgr:abort("smoke_cleanup_2")

            if deadlockTicks > 5 then
                error(string.format("BossPhase activeAttack deadlock (%d ticks with busyUntil==0, last=%s)", deadlockTicks, tostring(lastActiveId)))
            end
            if createdFx == 0 then
                error("0 particles created across 12s simulated boss fight (invisible abilities!)")
            end
            if #env.doubleDestroyedParticles > 0 then
                local sample = env.doubleDestroyedParticles[1]
                error(string.format("%d particle double-release events during fight+abort (first: %s on id=%d %s)", #env.doubleDestroyedParticles, sample.op, sample.id, tostring(sample.path)))
            end
        end)
        if not ok then
            record("FAIL", "L2_BOSS_RUNTIME_" .. bid:upper(), tostring(err))
        else
            record("PASS", "L2_BOSS_RUNTIME_" .. bid:upper(), "12s real dispatch + VFX + clean restart passed with 0 deadlocks and 0 double-releases")
        end
    end
end

-- ============================================================================
-- SMOKE 5: HordeAI Role Classification (Ghost melee range bug)
-- ============================================================================
do
    local env = installMockDota()
    local ok, err = pcall(function()
        local HordeAI = require("winter.ai.horde_ai")
        local ghost = env.makeUnit("npc_winter_ghost", Vector(100, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
        ghost._attackRange = 145
        ghost.wc = "ghost"
        local role = HordeAI.inferRole and HordeAI.inferRole(ghost) or nil
        if role ~= "melee" then
            error("Melee ghost (attackRange=145, wc='ghost') misclassified by HordeAI.inferRole as 'ranged' (causes infinite kiting away from heroes)")
        end
        record("PASS", "L2_HORDE_GHOST_ROLE", "HordeAI.inferRole classified melee ghost as '" .. tostring(role) .. "'")
    end)
    if not ok then
        record("FAIL", "L2_HORDE_GHOST_ROLE", tostring(err))
    end
end

-- ============================================================================
-- Exercise the isolated floor and one projection without a director decision.
do
    local env=installMockDota()
    local ok,err=pcall(function()
        local ET=require("winter.bosses.elder_titan")
        local F=require("winter.bosses.titan_floor")
        local S=require("winter.bosses.titan_spirit")
        local Run=require("winter.run")
        local m=require("winter.encounters.manager").new()
        local p=Vector(0,0,-128)
        local b=env.makeUnit(ET.CFG.unitName,p,DOTA_TEAM_BADGUYS,false,-1)
        local h=env.makeUnit("npc_dota_hero_sven",Vector(480,0,-128),DOTA_TEAM_GOODGUYS,true,0)
        local team={[0]=h}
        local run=Run.new()
        m:bind({arena={center=p,foes={}},run=Run,runState=run,team=team})
        local st={manager=m,team=team,boss=b,center=p,effects=ET,cfg=ET.CFG,fx=ET.ASSETS,inside=ET.isInsideTile,
            falls={},tiles=ET.buildTileGrid(p),spirits={},sources={},floor=F,damage=ApplyDamage}
        local tile=st.tiles.et_tile_1_0
        st.tiles={[tile.id]=tile}
        assert(F.mount(tile,st.cfg))
        assert(F.warn(tile,"a") and F.warn(tile,"b"))
        F.cancel(tile,"a")
        assert(tile.crack and tile.brush.tint[2]==136)
        F.cancel(tile,"b")
        assert(not tile.crack and tile.brush.tint[2]==255)
        local sp=S.send(st,h:GetAbsOrigin())
        assert(sp.unit:GetAbsOrigin().x==0)
        env.advanceTime(.25)
        assert(not S.move(st,sp,sp.dest) and sp.unit:GetAbsOrigin().x==225)
        env.advanceTime(.4)
        assert(S.move(st,sp,sp.dest) and sp.touched[h])
        S.windup(st,sp.unit,sp)
        assert(tile.state=="warning" and F.support(st,sp.dest))
        env.advanceTime(st.cfg.echoStompWindup)
        S.finish(st,st.sources[1],true)
        assert(tile.collapsed and not F.support(st,sp.dest))
        assert(F.support(st,Vector(480,0,400)))
        F.tick(m,st)
        assert(h:HasModifier("modifier_wc_et_fall"))
        require("winter.bosses.titan_modifiers")
        local released=false
        local fall=setmetatable({
            GetParent=function() return h end,
            ApplyVerticalMotionController=function() return true end,
        },{__index=modifier_wc_et_fall})
        function h:RemoveVerticalMotionController(controller) released=controller==fall end
        fall:OnCreated()
        fall:UpdateVerticalMotion(h,ET.CFG.dropTime/2)
        assert(math.abs(h:GetAbsOrigin().z+208)<.01)
        fall:OnDestroy()
        assert(released)
        env.advanceTime(.5)
        F.tick(m,st)
        assert(not h:IsAlive() and h.deathPlace and F.support(st,h.deathPlace))
        local count=Run.hearts(run,0)
        Run.down(run,0,1)
        Run.down(run,0,2)
        assert(Run.hearts(run,0)==count-1)
        env.advanceTime(60)
        F.tick(m,st)
        assert(not F.support(st,sp.dest) and tile.brush.hidden and tile.brush:GetAbsOrigin().z<-832)
        assert(F.restoreAll(m,st)==1 and F.restoreAll(m,st)==0)
        assert(F.support(st,sp.dest) and not tile.brush.hidden and tile.brush:GetAbsOrigin().z==-168)
        local slab,unit=tile.brush,sp.unit
        S.dispose(sp)
        F.clear(m,st)
        assert(not slab:IsNull() and unit:IsNull() and #env.doubleDestroyedParticles==0)
    end)
    record(ok and "PASS" or "FAIL","L2_ET_SINGLE",ok and "flight, stomp, fall, down guard, restore, disposal" or tostring(err))
end

-- Exercise the registered encounter, including transitions which the generic
-- 12 second boss smoke cannot distinguish by counting particles.
do
    local env=installMockDota()
    local ok,err=pcall(function()
        local ET=require("winter.bosses.elder_titan")
        local Run=require("winter.run")
        local m=require("winter.encounters.manager").new()
        local team={}
        local center=Vector(0,0,-128)
        local arena={center=center,foes={},pending={},clear=function() end}
        for i,p in ipairs({Vector(960,0,-128),Vector(0,-960,-128),Vector(-960,0,-128),Vector(0,960,-128)}) do
            team[i]=env.makeUnit("npc_dota_hero_sven",p,DOTA_TEAM_GOODGUYS,true,i)
        end
        m:bind({arena=arena,team=team,run=Run,runState=Run.new()})
        ET.init()
        local function start()
            m:start("boss_elder_titan",4,env.getTime())
            local st=assert(m.active.etState)
            assert(st.tiles.et_tile_0_0.brush and m.bosses:getBoss("elder_titan"))
            return st
        end
        local st=start()
        local tt=require("winter.test_tools").new({team=team,run=Run,runState=m.runState,arena=arena,encounters=m})
        require("winter.ai_r6_test_tools").init(tt)
        local function step(n)
            for i=1,n do
                env.advanceTime(.05)
                assert(not st.error,st.error)
            end
        end
        assert(tt:execute(0,"boss.extra.et_spirits",{}))
        assert(#st.spirits==6 and not ET.castEarthSplitter(m,st,"cross_split"))
        local first=st.spirits[1].unit
        step(4)
        assert(st.stage=="out" and (first:GetAbsOrigin()-st.boss:GetAbsOrigin()):Length2D()>0)
        step(36)
        assert(st.stage=="stomp" and #st.sources==7)
        assert(team[4]:HasModifier("modifier_wc_et_order_body"))
        assert(team[1]:HasModifier("modifier_wc_et_order_spirit"))
        local hits=0
        for _,sp in ipairs(st.spirits) do if next(sp.touched) then hits=hits+1 end end
        assert(hits>=4)
        step(30)
        assert(st.stage=="back" and st.tiles.et_tile_2_0.collapsed)
        assert(not st.tiles.et_tile_0_1.collapsed and team[1]:HasModifier("modifier_wc_et_sleep"))
        step(44)
        assert(first:IsNull() and #st.spirits==0 and not st.boss.wcBusy)
        assert(st.success>=hits and st.success<=6)
        require("winter.bosses.titan_modifiers")
        assert(modifier_wc_et_order_body:GetModifierPhysicalArmorBase()==-100)
        assert(modifier_wc_et_order_spirit:GetModifierMagicalResistanceBaseReduction()==100)
        local bonus=setmetatable({GetStackCount=function() return st.success end},{__index=modifier_wc_et_return})
        assert(bonus:GetModifierPhysicalArmorBonus()==9*st.success)
        assert(bonus:GetModifierPreAttack_BonusDamage()==80*st.success)
        assert(not team[4]:HasModifier("modifier_wc_et_order_spirit"))
        assert(st.boss:FindModifierByName("modifier_wc_et_return"):GetStackCount()==st.success)
        step(190)
        local stats=st.floor.stats(st)
        assert(stats.open>0 and stats.total==25 and stats.fraction==stats.open/25)
        assert(st.floor.restoreAll(m,st)==stats.open)
        assert(not next(m.world.unavailableZones))
        for _,t in pairs(st.tiles) do assert(t.state=="solid") end
        for _,h in pairs(team) do h:RespawnHero() end
        for _,pattern in ipairs({"cross_split","single_line","radial_fissure"}) do
            local before=#env.damageEvents
            assert(tt:execute(0,"boss.extra.et_splitter",{pattern=pattern}))
            local l=st.split.lines
            if pattern=="cross_split" then
                team[1]:SetAbsOrigin(st.boss:GetAbsOrigin()+Vector(500,139,0))
                team[2]:SetAbsOrigin(st.boss:GetAbsOrigin()+Vector(500,141,0))
            elseif pattern=="single_line" then
                assert(l[1].dir.y==-1 and l[1].a.y==ET.CFG.north)
                team[1]:SetAbsOrigin(Vector(480,0,-128))
            else
                assert(l[5].delay<l[4].delay)
                team[1]:SetAbsOrigin(Vector(420,0,-128))
            end
            step(40)
            assert(#env.damageEvents==before,"early splitter")
            step(190)
            assert(not st.split and not st.boss.wcBusy)
            local amount,miss=0,0
            for i=before+1,#env.damageEvents do
                local e=env.damageEvents[i]
                if e.victim==team[1] then amount=amount+e.damage end
                if e.victim==team[2] then miss=miss+e.damage end
            end
            assert(amount==ET.CFG.splitterDamage,pattern.." amount="..amount)
            if pattern=="cross_split" then assert(miss==0) end
            for _,t in pairs(st.tiles) do assert(not t.collapsed) end
        end
        m:abort("restart")
        for _,when in ipairs({1,42,72}) do
            for _,h in pairs(team) do h:RespawnHero() end
            st=start()
            assert(ET.castAstralSpirits(m,st))
            local u=st.spirits[1].unit
            step(when)
            m:abort("interrupt")
            assert(st.closed and u:IsNull() and not next(m.world.unavailableZones))
            for _,h in pairs(team) do assert(not h:HasModifier("modifier_wc_et_order_spirit")) end
        end
        st=start()
        assert(ET.castEarthSplitter(m,st,"radial_fissure"))
        step(24)
        m:abort("interrupt_split")
        assert(not ET.castAstralSpirits(m,st))
        for _,h in pairs(team) do h:RespawnHero() end
        st=start()
        assert(ET.castAstralSpirits(m,st))
        step(10)
        st.boss:ForceKill(false)
        m:update(env.getTime())
        assert(st.closed)
        m:abort("death")
        env.assertTitanCleanup()
        assert(#env.doubleDestroyedParticles==0)
    end)
    record(ok and "PASS" or "FAIL","L2_ET_FULL",ok and "six projections, auras, returns, three split patterns, abort" or tostring(err))
end
-- SMOKE 6: Duels Team Hostility & Mirror Copies Source 2 uint64 GetBehavior()
-- ============================================================================
do
    local env = installMockDota()
    local dOk, dErr = pcall(function()
        local Duels = require("winter.duels")
        local h1 = env.makeUnit("npc_dota_hero_sven", Vector(-200, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        local h2 = env.makeUnit("npc_dota_hero_lycan", Vector(200, 0, 128), DOTA_TEAM_GOODGUYS, true, 1)
        local team = { [0] = h1, [1] = h2 }
        Duels.start(team, env.getTime(), Vector(0, 0, 128))
        Duels.tick(team, env.getTime() + 0.5)
        if h1:GetTeamNumber() == h2:GetTeamNumber() then
            error("Both duelists remain on the same team (" .. tostring(h1:GetTeamNumber()) .. ") and cannot damage each other")
        end
        local function restored()
            assert(h1:GetTeamNumber()==DOTA_TEAM_GOODGUYS and h2:GetTeamNumber()==DOTA_TEAM_GOODGUYS, "duel team leaked")
        end
        Duels.stop()
        restored()
        Duels.start(team, 0)
        Duels.start(team, 0)
        for round=1,3 do
            assert(Duels.state.round == round and h1:GetTeamNumber() ~= h2:GetTeamNumber())
            Duels.tick(team, Duels.state.roundEndsAt + 1)
        end
        assert(not Duels.state.active)
        restored()
        Duels.start(team, 0)
        team[1] = nil
        Duels.tick(team, 1)
        restored()
        record("PASS", "L2_DUELS_HOSTILITY", "Duelists assigned to opposing teams cleanly")
    end)
    if not dOk then
        record("FAIL", "L2_DUELS_HOSTILITY", tostring(dErr))
    end

    local mOk, mErr = pcall(function()
        local MC = require("winter.ai.mirror_copies")
        if MC.executeAction then
            local copy = env.makeUnit("npc_dota_hero_sven", Vector(0, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
            local target = env.makeUnit("npc_dota_hero_lycan", Vector(300, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
            copy:AddAbility("sven_storm_bolt", { behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, simulateUint64Userdata = true })
            MC.executeAction(copy, "cast_offense", target, env.getTime())
        end
        record("PASS", "L2_MIRROR_UINT64_BEHAVIOR", "MirrorCopies executeAction safe against Source 2 uint64 GetBehavior() userdata")
    end)
    if not mOk then
        record("FAIL", "L2_MIRROR_UINT64_BEHAVIOR", "MirrorCopies crashed on Source 2 uint64 GetBehavior(): " .. tostring(mErr))
    end
end

-- ============================================================================
-- SMOKE 7: Existing Pure-Lua Regression Suites
-- ============================================================================
local suites = {
    "winter.encounters.check_encounters",
    "winter.check_ai_systems",
    "winter.check_r6_systems",
    "winter.check_r7_reworks",
    "winter.check_test_tools",
}
for _, modName in ipairs(suites) do
    installMockDota()
    local ok, err = pcall(function()
        local fn = require(modName)
        if type(fn) == "function" then fn() end
    end)
    if not ok then
        record("FAIL", "L2_SUITE_" .. modName:gsub("%.", "_"):upper(), tostring(err))
    else
        record("PASS", "L2_SUITE_" .. modName:gsub("%.", "_"):upper(), "Passed in isolated Lua 5.1 / LuaJIT Mock runtime")
    end
end

print(string.format("--- L2_MOCK_LUA Summary: %d FAIL, %d WARN, %d PASS ---", failCount, warnCount, passCount))
if failCount > 0 then os.exit(1) end
os.exit(0)
