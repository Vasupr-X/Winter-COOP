-- Winter Coop L2 Mock-Dota Lua 5.1 / LuaJIT Smoke & Contract Test Suite
-- Executes real game modules against a faithful Mock Dota 2 VScript API.
-- Usage: <lua5.1|luajit> tools/smoke_mock_dota.lua [repo_root] [--json <path>] [--only-client-vm]
-- Fail Fast: exits non-zero if any FAIL check triggers.

local repoRoot = "."
local jsonOutPath = nil
local onlyClientVm = false
do
    local i = 1
    while arg and i <= #arg do
        local a = arg[i]
        if a == "--json" then
            i = i + 1
            jsonOutPath = arg[i]
        elseif a == "--only-client-vm" then
            onlyClientVm = true
        elseif not a:match("^%-%-") then
            repoRoot = a
        end
        i = i + 1
    end
end
repoRoot = repoRoot:gsub("\\", "/"):gsub("/+$", "")
local addonRoot = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop"
local vscripts = addonRoot .. "/scripts/vscripts"

package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. repoRoot .. "/?.lua;" .. package.path

local function listVscriptsLuaFiles(dir)
    local files = {}
    local isWin = package.config:sub(1, 1) == "\\"
    local cmd
    if isWin then
        local winDir = dir:gsub("/", "\\"):gsub("'", "''")
        cmd = 'powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-ChildItem -LiteralPath \'' .. winDir .. '\' -Recurse -Filter *.lua | Sort-Object FullName | ForEach-Object { $_.FullName }"'
    else
        cmd = 'find "' .. dir .. '" -type f -name "*.lua" 2>/dev/null | sort'
    end
    local p = io.popen(cmd, "r")
    if not p then error("Failed to enumerate lua files under " .. dir) end
    for line in p:lines() do
        local clean = line:gsub("\r$", ""):gsub("\\", "/")
        if #clean > 0 then files[#files + 1] = clean end
    end
    p:close()
    table.sort(files)
    if #files == 0 then
        error("No .lua files enumerated under " .. dir .. " (fail-closed guard)")
    end
    return files
end

local function stripLuaComments(src)
    local out = {}
    local i, n = 1, #src
    while i <= n do
        local ch = src:sub(i, i)
        if ch == '"' or ch == "'" then
            local q, start = ch, i
            i = i + 1
            while i <= n do
                local c = src:sub(i, i)
                if c == "\\" then i = i + 2
                elseif c == q then i = i + 1; break
                else i = i + 1 end
            end
            out[#out + 1] = src:sub(start, i - 1)
        elseif ch == "[" then
            local eqs = src:match("^%[(=*)%[", i)
            if eqs then
                local closePat = "]" .. eqs .. "]"
                local closeIdx = src:find(closePat, i + #eqs + 2, true)
                local stop = closeIdx and (closeIdx + #closePat - 1) or n
                out[#out + 1] = src:sub(i, stop)
                i = stop + 1
            else
                out[#out + 1] = ch
                i = i + 1
            end
        elseif ch == "-" and src:sub(i + 1, i + 1) == "-" then
            local eqs = src:match("^%-%-%[(=*)%[", i)
            if eqs then
                local closePat = "]" .. eqs .. "]"
                local closeIdx = src:find(closePat, i + #eqs + 4, true)
                local stop = closeIdx and (closeIdx + #closePat - 1) or n
                out[#out + 1] = src:sub(i, stop):gsub("[^\n]", " ")
                i = stop + 1
            else
                local nl = src:find("\n", i, true)
                local stop = nl and (nl - 1) or n
                out[#out + 1] = string.rep(" ", stop - i + 1)
                i = stop + 1
            end
        else
            out[#out + 1] = ch
            i = i + 1
        end
    end
    return table.concat(out)
end

local function jsonEscape(s)
    return (tostring(s or "")
        :gsub("\\", "\\\\")
        :gsub('"', '\\"')
        :gsub("\r", "\\r")
        :gsub("\n", "\\n")
        :gsub("\t", "\\t"))
end

local function writeJsonReport(path, resList, pCount, fCount, wCount)
    local out = {
        "{",
        string.format('  "l2_pass": %d,', pCount),
        string.format('  "l2_fail": %d,', fCount),
        string.format('  "l2_warn": %d,', wCount),
        '  "findings": [',
    }
    for i, r in ipairs(resList) do
        local comma = (i < #resList) and "," or ""
        out[#out + 1] = string.format(
            '    {"severity":"%s","ruleId":"%s","location":"%s","message":"%s"}%s',
            jsonEscape(r.severity),
            jsonEscape(r.id),
            jsonEscape("L2_MOCK_LUA"),
            jsonEscape(r.msg),
            comma
        )
    end
    out[#out + 1] = "  ]"
    out[#out + 1] = "}"
    local fh = assert(io.open(path, "wb"))
    fh:write(table.concat(out, "\n") .. "\n")
    fh:close()
end

local strictEnumGuardMT = {
    __index = function(_, k)
        if type(k) == "string" and (
            k:match("^MODIFIER_PROPERTY_")
            or k:match("^MODIFIER_EVENT_")
            or k:match("^MODIFIER_STATE_")
            or k:match("^ACT_DOTA_")
            or k:match("^DOTA_DAMAGE_")
            or k:match("^DOTA_ABILITY_BEHAVIOR_")
        ) then
            error("Undefined Dota enum global read: " .. k, 2)
        end
        return nil
    end,
}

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
    -- Remove strict _G metatable while resetting globals & package.loaded cleanly
    setmetatable(_G, nil)
    -- Reset loaded winter/addon modules so each major check can start clean
    for k in pairs(package.loaded) do
        if k == "addon_game_mode" or k:match("^winter%.") or k:match("^wc_") or k:match("^modifier_") then
            package.loaded[k] = nil
        end
    end
    -- Reset leaked custom modifier/ability globals between test blocks
    for k in pairs(_G) do
        if type(k) == "string" and (k:match("^modifier_wc_") or k:match("^modifier_winter_") or k:match("^wc_")) then
            rawset(_G, k, nil)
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
    local screenShakes = {}
    local damageEvents = {}
    local contextThinks = {}
    local gameEventListeners = {}
    local customEventListeners = {}
    local linkedModifiers = {}
    local unitList = {}
    local spawnedProps = {}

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
        "MODIFIER_STATE_TAUNTED","MODIFIER_STATE_CANNOT_BE_MOTION_CONTROLLED","MODIFIER_STATE_ALLOW_PATHING_THROUGH_TREES",
        "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE","MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT",
        "MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE","MODIFIER_PROPERTY_MOVESPEED_LIMIT","MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE",
        "MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT","MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT",
        "MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE","MODIFIER_PROPERTY_DISABLE_TURNING",
        "MODIFIER_PROPERTY_EVASION_CONSTANT","MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT",
        "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_DIRECT_MODIFICATION","MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING",
        "MODIFIER_PROPERTY_MISS_PERCENTAGE","MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL",
        "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE","MODIFIER_PROPERTY_PROJECTILE_NAME",
        "MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK",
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
        "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE","MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BASE_REDUCTION",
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
        "DOTA_PROJECTILE_ATTACHMENT_ATTACK_1","DOTA_PROJECTILE_ATTACHMENT_ATTACK_2","DOTA_PROJECTILE_ATTACHMENT_NONE",
        "DOTA_PROJECTILE_ATTACHMENT_HITLOCATION","DOTA_DAMAGE_FLAG_HPLOSS","DOTA_DAMAGE_FLAG_REFLECTION",
        "DOTA_DAMAGE_FLAG_IGNORES_BASE_PHYSICAL_ARMOR","DOTA_DAMAGE_FLAG_BYPASSES_INVULNERABILITY",
        "DOTA_DAMAGE_FLAG_BYPASSES_BLOCK","DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS",
        "DOTA_DAMAGE_CATEGORY_ATTACK","FIND_UNITS_EVERYWHERE",
        "UF_SUCCESS","UF_FAIL_CUSTOM","UF_FAIL_FRIENDLY",
        "DOTA_UNIT_ORDER_HOLD_POSITION","DOTA_UNIT_ORDER_STOP","DOTA_UNIT_ORDER_CAST_TOGGLE",
        "DOTA_UNIT_ORDER_CAST_TARGET_TREE","DOTA_UNIT_ORDER_ATTACK_MOVE","DOTA_UNIT_ORDER_MOVE_TO_TARGET",
        "DOTA_UNIT_ORDER_PICKUP_ITEM","DOTA_UNIT_ORDER_GIVE_ITEM","DOTA_UNIT_ORDER_PURCHASE_ITEM",
        "DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION",
        "ACT_DOTA_RUN","ACT_DOTA_IDLE","ACT_DOTA_DIE","ACT_DOTA_FLAIL","ACT_DOTA_SPAWN","ACT_DOTA_DISABLED",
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
        if rawget(_G, ename) == nil then rawset(_G, ename, 1000 + idx) end
    end
    setmetatable(_G, strictEnumGuardMT)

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
        function u:IsCurrentlyHorizontalMotionControlled() return false end
        function u:IsCurrentlyVerticalMotionControlled() return false end
        function u:InterruptMotionControllers(_) end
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
        function u:GetBaseMoveSpeed() return self._moveSpeed end
        function u:GetIdealSpeed() return self._moveSpeed end
        function u:GetModelName() return "models/test/mock_unit.vmdl" end
        function u:GetModelScale() return self._modelScale or 1.0 end
        function u:SetModelScale(s) self._modelScale = s end
        function u:SetRenderColor() end
        function u:GetHullRadius() return self._hull or 32 end
        function u:SetHullRadius(r) self._hull = r end
        function u:IsMoving() return false end
        function u:IsDisarmed() return false end
        function u:GetAverageTrueAttackDamage() return 70 end
        function u:GetSecondsPerAttack() return 1.5 end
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
        function u:SetIdleAcquire() end
        function u:SetAcquisitionRange() end
        function u:SetAngles() end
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
        if cls == "prop_dynamic" then
            e._model = kv and kv.model or nil
            spawnedProps[#spawnedProps + 1] = {
                ent = e,
                cls = cls,
                model = kv and kv.model or nil,
                targetname = kv and kv.targetname or nil,
            }
        end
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

    FindUnitsInLine = function(teamNum, startPos, endPos, _, width, targetTeam, _, _)
        local out = {}
        local seg = endPos - startPos
        local segLenSq = seg.x * seg.x + seg.y * seg.y
        local halfW = tonumber(width) or 0
        for _, u in ipairs(unitList) do
            if not u._null and u._alive then
                local okTeam = (targetTeam == DOTA_UNIT_TARGET_TEAM_BOTH)
                    or (targetTeam == DOTA_UNIT_TARGET_TEAM_ENEMY and u._team ~= teamNum)
                    or (targetTeam == DOTA_UNIT_TARGET_TEAM_FRIENDLY and u._team == teamNum)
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
    ScreenShake = function(center, amplitude, frequency, duration, radius, command, airShake)
        screenShakes[#screenShakes + 1] = {
            time = now,
            center = center,
            amplitude = amplitude,
            frequency = frequency,
            duration = duration,
            radius = radius,
            command = command,
            airShake = airShake,
        }
    end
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
        if input=="Enable" then
            u.hidden=false
            u.enableCount=(u.enableCount or 0)+1
        else
            u.hidden=true
            u.disableCount=(u.disableCount or 0)+1
        end
    end
    Entities = {
        FindByName = function(_,_,name)
            local x,y=name:match("^et_tile_([%d%-]+)_([%d%-]+)$")
            if not x then return nil end
            if not brushes[name] then
                local fh=assert(io.open(repoRoot.."/files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/maps/winter_coliseum.vmap","rb"))
                local source=fh:read("*a")
                fh:close()
                local hasTile7 = source:find('"targetname" "string" "et_tile_7_7"', 1, true) ~= nil
                local hasTile5 = source:find('"targetname" "string" "et_tile_-5_-5"', 1, true) ~= nil
                local hasTile3 = source:find('"targetname" "string" "et_tile_-3_-3"', 1, true) ~= nil
                local vmapTileSize = hasTile7 and 480 or (hasTile5 and 480 or (hasTile3 and 1216 or 480))
                local vmapCenterIdx = hasTile7 and 3.5 or 0
                for gx,gy in source:gmatch('"targetname" "string" "et_tile_([%d%-]+)_([%d%-]+)"') do
                    local id="et_tile_"..gx.."_"..gy
                    assert(not brushes[id],"duplicate "..id)
                    local u=makeUnit(id,Vector(vmapTileSize*(tonumber(gx)-vmapCenterIdx),vmapTileSize*(tonumber(gy)-vmapCenterIdx),-168),DOTA_TEAM_NEUTRALS,false,-1)
                    u.angles={0,0,0}
                    u.enableCount=0
                    u.disableCount=0
                    function u:SetRenderColor(r,g,b) self.tint={r,g,b} end
                    function u:SetAbsAngles(p,y,r) self.angles={p,y,r} end
                    function u:GetAbsAngles() return self.angles[1],self.angles[2],self.angles[3] end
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
        stepModeThinks = function()
            local keys = {}
            for k in pairs(contextThinks) do keys[#keys + 1] = k end
            for _, k in ipairs(keys) do
                local th = contextThinks[k]
                if th and now >= th.nextAt then
                    local ok, nxt = pcall(th.fn)
                    if not ok then
                        contextThinks[k] = nil
                        error("Mode think error (" .. tostring(k) .. "): " .. tostring(nxt))
                    elseif type(nxt) == "number" then
                        th.nextAt = now + nxt
                    else
                        contextThinks[k] = nil
                    end
                end
            end
        end,
        activeParticles = activeParticles,
        countLiveParticles = function()
            local c = 0
            for _, p in pairs(activeParticles) do
                if not p.destroyed and not p.released then c = c + 1 end
            end
            return c
        end,
        soundsStarted = soundsStarted,
        soundsStopped = soundsStopped,
        screenShakes = screenShakes,
        hasStoppedSound = function(name)
            for _, s in ipairs(soundsStopped) do if s == name then return true end end
            return false
        end,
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
        spawnedProps = spawnedProps,
    }
    return env
end

-- ============================================================================
-- Helper: L2_CLIENT_VM_ALL_LINKED (strict Client VM isolation for every linked file)
-- ============================================================================
local function runClientVmAllLinked(runtimeLinked)
    local okList, allLuaFiles = pcall(listVscriptsLuaFiles, vscripts)
    if not okList then
        record("FAIL", "L2_CLIENT_VM_ALL_LINKED", "Failed to enumerate scripts/vscripts: " .. tostring(allLuaFiles))
        return
    end
    local uniqueFiles = {}
    local seen = {}
    local function addLinked(rawPath)
        if type(rawPath) ~= "string" or rawPath == "" then return end
        local norm = rawPath:gsub("\\", "/"):gsub("^/+", ""):gsub("%.lua$", "")
        if not seen[norm] then
            seen[norm] = true
            uniqueFiles[#uniqueFiles + 1] = norm
        end
    end
    for _, info in pairs(runtimeLinked or {}) do
        addLinked(info and info.file)
    end
    for _, fullPath in ipairs(allLuaFiles) do
        local fh = io.open(fullPath, "rb")
        if fh then
            local clean = stripLuaComments(fh:read("*a"))
            fh:close()
            for modPath in clean:gmatch('LinkLuaModifier%s*%([^,]+,%s*"([^"]+)"') do
                addLinked(modPath)
            end
        end
    end
    table.sort(uniqueFiles)
    if #uniqueFiles == 0 then
        record("FAIL", "L2_CLIENT_VM_ALL_LINKED", "No LinkLuaModifier files discovered (fail-closed guard)")
        return
    end

    local coreServerModules = {
        "winter.bosses.elder_titan", "winter.bosses.titan_floor",
        "winter.bosses.titan_spirit", "winter.bosses.titan_splitter",
        "winter.encounters.manager", "winter.encounters.pack_all",
        "winter.bosses.ogre_duo", "winter.bosses.treant",
        "winter.bosses.ancient_apparition", "winter.bosses.jakiro",
        "winter.bosses.enigma", "winter.bosses.razor",
        "winter.test_tools", "winter.dev", "winter.evacuation",
        "winter.ai.boss_ai", "winter.ai.director",
        "winter.ai.horde_ai", "winter.ai.mirror_copies",
    }
    local restrictedTraceModules = {
        "winter.trace", "winter.ai.pudge_junior_ai", "winter.ai.utility_ai",
    }
    -- Known legacy shared hero-pack wrappers pending a separate Client-VM split slice.
    -- Kept strictly as explicit WARN (never silently hidden), while all other/new files hard-FAIL.
    local legacySharedWrappers = {
        modifier_winter_gifts = true,
        modifier_winter_mind = true,
        modifier_winter_mute = true,
        wc_pack = true,
        wc_roster = true,
        wc_second = true,
        wc_third = true,
    }
    local clientStrippedKeys = {
        "IsServer", "IsClient", "GameRules", "Entities", "ParticleManager", "CreateUnitByName",
        "CreateUnitByNameAsync", "SpawnEntityFromTableSynchronous", "UTIL_Remove", "UTIL_RemoveImmediate",
        "DoEntFireByInstanceHandle", "GridNav", "ApplyDamage", "FindUnitsInRadius", "FindUnitsInLine",
        "EmitSoundOn", "EmitSoundOnLocationWithCaster", "StopSoundOn", "ScreenShake", "ListenToGameEvent",
        "CustomGameEventManager", "CustomNetTables", "PlayerResource", "ProjectileManager",
        "EntIndexToHScript", "SendToServerConsole", "Say", "LinkLuaModifier",
        "PrecacheResource", "PrecacheUnitByNameSync", "PrecacheItemByNameSync",
    }

    local hardFails = {}
    local legacyWarns = {}

    for _, relNoExt in ipairs(uniqueFiles) do
        local fullPath = vscripts .. "/" .. relNoExt .. ".lua"
        local savedLoaded = {}
        for k, v in pairs(package.loaded) do savedLoaded[k] = v end
        local savedMT = getmetatable(_G)
        setmetatable(_G, nil)
        local savedGlobals = {}
        for _, k in ipairs(clientStrippedKeys) do savedGlobals[k] = rawget(_G, k) end
        local savedModGlobals = {}
        for k, v in pairs(_G) do
            if type(k) == "string" and (k:match("^modifier_") or k:match("^wc_")) then
                savedModGlobals[k] = v
                rawset(_G, k, nil)
            end
        end

        local loadOk, loadErr = pcall(function()
            for k in pairs(package.loaded) do
                if k == "addon_game_mode" or k:match("^winter%.") or k:match("^wc_") or k:match("^modifier_") then
                    package.loaded[k] = nil
                end
            end
            for _, k in ipairs(clientStrippedKeys) do rawset(_G, k, nil) end
            rawset(_G, "IsServer", function() return false end)
            rawset(_G, "IsClient", function() return true end)
            setmetatable(_G, strictEnumGuardMT)

            local chunk, cerr = loadfile(fullPath)
            if not chunk then error("loadfile failed: " .. tostring(cerr)) end
            chunk()

            for _, srv in ipairs(coreServerModules) do
                if package.loaded[srv] ~= nil then
                    error("pulled server module '" .. srv .. "' on Client VM")
                end
            end
            local tracePulled = {}
            for _, tr in ipairs(restrictedTraceModules) do
                if package.loaded[tr] ~= nil then
                    tracePulled[#tracePulled + 1] = tr
                end
            end
            if #tracePulled > 0 then
                if legacySharedWrappers[relNoExt] then
                    legacyWarns[#legacyWarns + 1] = relNoExt .. " -> [" .. table.concat(tracePulled, ", ") .. "]"
                else
                    error("pulled server/trace module(s) on Client VM: " .. table.concat(tracePulled, ", "))
                end
            end
        end)

        setmetatable(_G, nil)
        for k in pairs(package.loaded) do package.loaded[k] = nil end
        for k, v in pairs(savedLoaded) do package.loaded[k] = v end
        for k in pairs(_G) do
            if type(k) == "string" and (k:match("^modifier_") or k:match("^wc_")) then
                rawset(_G, k, nil)
            end
        end
        for k, v in pairs(savedModGlobals) do rawset(_G, k, v) end
        for _, k in ipairs(clientStrippedKeys) do rawset(_G, k, savedGlobals[k]) end
        setmetatable(_G, savedMT)

        if not loadOk then
            hardFails[#hardFails + 1] = relNoExt .. ": " .. tostring(loadErr)
        end
    end

    if #legacyWarns > 0 then
        record("WARN", "L2_CLIENT_VM_LEGACY_SERVER_PULL", string.format("%d legacy shared hero-pack wrapper(s) pull winter.trace/AI modules on Client VM (pending split): %s", #legacyWarns, table.concat(legacyWarns, "; ")))
    end
    if #hardFails > 0 then
        record("FAIL", "L2_CLIENT_VM_ALL_LINKED", string.format("%d/%d linked modifier file(s) failed strict Client VM isolation: %s", #hardFails, #uniqueFiles, table.concat(hardFails, " | ")))
    else
        record("PASS", "L2_CLIENT_VM_ALL_LINKED", string.format("All %d linked Lua modifier files loaded cleanly in strict Client VM with 0 core server module pulls (%d legacy shared trace/AI WARNs)", #uniqueFiles, #legacyWarns))
    end
end

if onlyClientVm then
    installMockDota()
    runClientVmAllLinked({})
    print(string.format("--- L2_MOCK_LUA Summary: %d FAIL, %d WARN, %d PASS ---", failCount, warnCount, passCount))
    if jsonOutPath then writeJsonReport(jsonOutPath, results, passCount, failCount, warnCount) end
    if failCount > 0 then os.exit(1) end
    os.exit(0)
end

-- ============================================================================
-- SMOKE 1: Activate() Full Boot & TestTools Manifest Contract
-- ============================================================================
do
    local env = installMockDota()
    local capturedLogs = {}
    local activateErrors = {}
    local origPrint = print
    print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        local line = table.concat(parts, "\t")
        capturedLogs[#capturedLogs + 1] = line
        if line:find("[WC] ERROR", 1, true) or line:find("[Winter] gift test failed", 1, true) then
            activateErrors[#activateErrors + 1] = line
        end
    end
    local loadOk, loadErr = pcall(function()
        require("addon_game_mode")
        assert(type(Activate) == "function", "Activate() global not defined")
        Activate()
    end)
    print = origPrint
    for _, ln in ipairs(capturedLogs) do origPrint(ln) end

    if not loadOk then
        record("FAIL", "L2_ACTIVATE_BOOT", "Activate() crashed on boot: " .. tostring(loadErr))
    elseif #activateErrors > 0 then
        record("FAIL", "L2_ACTIVATE_BOOT", string.format("Activate() logged %d swallowed error(s): %s", #activateErrors, table.concat(activateErrors, " | ")))
    else
        if not env.contextThinks["winter_director"] then
            record("FAIL", "L2_ACTIVATE_BOOT", "Activate() returned without registering SetContextThink('winter_director', tick)")
        else
            record("PASS", "L2_ACTIVATE_BOOT", "Activate() completed cleanly with 0 [WC] ERROR lines and registered winter_director tick")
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

        -- SMOKE 2B: Full-Codebase Runtime LinkLuaModifier Integrity Check
        do
            local missingMods = {}
            local seenMissing = {}
            local okFiles, allFiles = pcall(listVscriptsLuaFiles, vscripts)
            if not okFiles then
                record("FAIL", "L2_MODIFIER_LINK_INTEGRITY", "Failed to enumerate scripts/vscripts: " .. tostring(allFiles))
            else
                local scanned = 0
                for _, fullPath in ipairs(allFiles) do
                    local rel = fullPath
                    if fullPath:sub(1, #vscripts + 1):lower() == (vscripts .. "/"):lower() then
                        rel = fullPath:sub(#vscripts + 2)
                    end
                    if not rel:match("check_[^/]*%.lua$") then
                        scanned = scanned + 1
                        local fh = io.open(fullPath, "rb")
                        if fh then
                            local txt = stripLuaComments(fh:read("*a"))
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
                            for mname in txt:gmatch('RemoveModifierByName%s*%(%s*"(modifier_wc_[%w_]+)"') do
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
                end
                if #missingMods > 0 then
                    record("FAIL", "L2_MODIFIER_LINK_INTEGRITY", "References unregistered custom modifiers (not registered via LinkLuaModifier during Activate): " .. table.concat(missingMods, ", "))
                else
                    record("PASS", "L2_MODIFIER_LINK_INTEGRITY", string.format("Scanned %d runtime Lua files; all custom modifier_wc_* references match runtime LinkLuaModifier registrations", scanned))
                end
            end
        end

        -- SMOKE 2C: Strict Client-VM Isolation for ALL linked Lua modifier files
        runClientVmAllLinked(env.linkedModifiers)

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
            if bid=="elder_titan" then require("winter.arena_cfg").detectFromMap() end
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
-- SMOKE 5: HordeAI Role Classification (Dec 28 §2.2 Ghost/Wraith ranged_stand)
-- ============================================================================
do
    local env = installMockDota()
    local ok, err = pcall(function()
        local HordeAI = require("winter.ai.horde_ai")
        local ghost = env.makeUnit("npc_winter_ghost", Vector(100, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
        ghost._attackRange = 450
        ghost.wc = "ghost"
        local role = HordeAI.inferRole and HordeAI.inferRole(ghost) or nil
        if role ~= "ranged_stand" then
            error("Ranged ghost (Dec 28 §2.2) must classify as 'ranged_stand' (not Vhoul kiter 'ranged'), got '" .. tostring(role) .. "'")
        end
        local wraith = env.makeUnit("npc_winter_wraith", Vector(150, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
        wraith._attackRange = 520
        wraith.wc = "wraith"
        local wRole = HordeAI.inferRole and HordeAI.inferRole(wraith) or nil
        if wRole ~= "ranged_stand" then
            error("Ranged wraith (Dec 28 §2.2) must classify as 'ranged_stand', got '" .. tostring(wRole) .. "'")
        end
        record("PASS", "L2_HORDE_GHOST_ROLE", "HordeAI.inferRole classified ranged ghost/wraith as 'ranged_stand' (no Vhoul infinite kiting)")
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
        require("winter.arena_cfg").detectFromMap()
        local cfgEff=ET.effectiveCfg(ET.CFG)
        local ts=cfgEff.tileSize or 480
        local fullTiles=ET.buildTileGrid(p,cfgEff)
        local cIdx=cfgEff.centerIdx or 0
        local midIdx=(cIdx==0) and 0 or math.floor(((cfgEff.gridMin or 0)+(cfgEff.gridMax or 7))*0.5+0.5)
        local tile=assert(fullTiles["et_tile_"..tostring(midIdx+1).."_"..tostring(midIdx)])
        local b=env.makeUnit(cfgEff.unitName,Vector(tile.center.x-ts,tile.center.y,-128),DOTA_TEAM_BADGUYS,false,-1)
        local h=env.makeUnit("npc_dota_hero_sven",Vector(tile.center.x,tile.center.y,-128),DOTA_TEAM_GOODGUYS,true,0)
        local team={[0]=h}
        local run=Run.new()
        m:bind({arena={center=p,foes={}},run=Run,runState=run,team=team})
        local st={manager=m,team=team,boss=b,center=p,effects=ET,cfg=cfgEff,fx=ET.ASSETS,inside=ET.isInsideTile,
            gridMin=cfgEff.gridMin,gridMax=cfgEff.gridMax,gridCount=cfgEff.gridCount,centerIdx=cfgEff.centerIdx,gridHalf=cfgEff.gridHalf,tileSize=ts,
            falls={},tiles=fullTiles,spirits={},floor=F,damage=ApplyDamage,floorCycle=1}
        st.tiles={[tile.id]=tile}
        assert(F.mount(tile,st.cfg))
        assert(F.warn(tile,"a") and F.warn(tile,"b"))
        F.cancel(tile,"a")
        assert(tile.crack and tile.brush.tint[2]==st.cfg.warnStage1Color[2])
        F.cancel(tile,"b")
        assert(not tile.crack and tile.brush.tint[2]==255)
        local sp=S.send(st,h:GetAbsOrigin())
        assert(sp.unit:GetAbsOrigin().x==b:GetAbsOrigin().x)
        env.advanceTime(.25)
        assert(not S.move(st,sp,sp.dest) and math.abs((sp.unit:GetAbsOrigin().x-b:GetAbsOrigin().x)-0.25*st.cfg.speed)<1e-6)
        env.advanceTime(math.max(.4,ts/st.cfg.speed-.15))
        assert(S.move(st,sp,sp.dest) and sp.touched[h] and S.countStompHits(sp)==0)
        assert(S.startStomp(st,sp))
        assert(tile.state=="warning" and next(tile.warnings) and tile.crack and tile.brush.tint[2]==st.cfg.warnStage1Color[2] and F.support(st,sp.dest))
        env.advanceTime(st.cfg.echoStompWindup)
        S.finishStomp(st,sp,true)
        assert(tile.collapsed and not next(tile.warnings) and not tile.crack and not F.support(st,sp.dest))
        assert(S.countStompHits(sp)==1 and h:HasModifier("modifier_wc_et_sleep"))
        assert(F.support(st,Vector(tile.center.x,tile.center.y,400)))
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
        -- Tiles must remain collapsed indefinitely (no automatic timer restore).
        env.advanceTime(60)
        F.tick(m,st)
        assert(tile.collapsed and not F.support(st,sp.dest) and tile.brush.hidden and tile.brush:GetAbsOrigin().z<-832)
        assert(F.restoreAll(m,st)==1 and F.restoreAll(m,st)==0)
        assert(F.support(st,sp.dest) and not tile.collapsed and tile.state=="solid" and not tile.brush.hidden and tile.brush:GetAbsOrigin().z==-168)
        local slab,unit=tile.brush,sp.unit
        S.dispose(sp,st)
        F.clear(m,st)
        assert(not slab:IsNull() and unit:IsNull() and #env.doubleDestroyedParticles==0)
    end)
    record(ok and "PASS" or "FAIL","L2_ET_SINGLE",ok and "flight, stomp, fall, down guard, persistent collapse, explicit restore, disposal" or tostring(err))
end

-- Exercise the registered encounter, including transitions which the generic
-- 12 second boss smoke cannot distinguish by counting particles.
do
    local env=installMockDota()
    local ok,err=pcall(function()
        local ET=require("winter.bosses.elder_titan")
        local Floor=require("winter.bosses.titan_floor")
        local Run=require("winter.run")
        require("winter.arena_cfg").detectFromMap()
        local cfgEff=ET.effectiveCfg(ET.CFG)
        local ts=cfgEff.tileSize or 480
        local m=require("winter.encounters.manager").new()
        local team={}
        local center=Vector(0,0,-128)
        local arena={center=center,foes={},pending={},clear=function() end}
        local t4Pos=(ts>600) and Vector(0,580,-128) or Vector(0,2*ts,-128)
        for i,p in ipairs({Vector(2*ts,0,-128),Vector(0,-2*ts,-128),Vector(-2*ts,0,-128),t4Pos}) do
            team[i]=env.makeUnit("npc_dota_hero_sven",p,DOTA_TEAM_GOODGUYS,true,i)
        end
        m:bind({arena=arena,team=team,run=Run,runState=Run.new()})
        ET.init()
        local function tileOff(stObj, ox, oy)
            local c = (stObj.centerIdx == 0) and 0 or math.floor(((stObj.gridMin or 0) + (stObj.gridMax or 7)) * 0.5 + 0.5)
            return assert(stObj.tiles["et_tile_" .. tostring(c + ox) .. "_" .. tostring(c + oy)])
        end
        local function tileAtPos(stObj, pos)
            local best, bestD = nil, math.huge
            for _, t in pairs(stObj.tiles) do
                local dx, dy = pos.x - t.center.x, pos.y - t.center.y
                local d = dx * dx + dy * dy
                if d < bestD then best, bestD = t, d end
            end
            return assert(best)
        end
        local function start()
            m:start("boss_elder_titan",4,env.getTime())
            local st=assert(m.active.etState)
            assert(tileOff(st,0,0).brush and m.bosses:getBoss("elder_titan"))
            return st
        end
        local st=start()
        local bossTile=tileAtPos(st,st.boss:GetAbsOrigin())
        local t1Tile=tileOff(st,2,0)
        local t2Tile=tileOff(st,0,-2)
        local t3Tile=tileOff(st,-2,0)
        team[1]:SetAbsOrigin(Vector(t1Tile.center.x,t1Tile.center.y,-128))
        team[2]:SetAbsOrigin(Vector(t2Tile.center.x,t2Tile.center.y,-128))
        team[3]:SetAbsOrigin(Vector(t3Tile.center.x,t3Tile.center.y,-128))
        if ts<=600 then
            team[4]:SetAbsOrigin(Vector(bossTile.center.x,bossTile.center.y,-128))
        end
        local tt=require("winter.test_tools").new({team=team,run=Run,runState=m.runState,arena=arena,encounters=m})
        require("winter.ai_r6_test_tools").init(tt)
        local function step(n)
            for i=1,n do
                env.advanceTime(.05)
                assert(not st.error,st.error)
            end
        end
        assert(tt:execute(0,"boss.extra.et_spirits",{}))
        assert(#st.spirits==ET.CFG.spiritCount and not ET.castEarthSplitter(m,st,"cross_split"))
        local first=st.spirits[1].unit
        step(10)
        -- After 0.4s castPoint lock, Titan is free even while spirits act independently.
        assert((first:GetAbsOrigin()-st.boss:GetAbsOrigin()):Length2D()>0 and not st.boss.wcBusy)
        -- Observe independent stomps and Natural Order auras while spirits are near heroes.
        local sawBodyAura,sawSpiritAura,sawStomp=false,false,false
        for _=1,450 do
            step(1)
            if team[4]:HasModifier("modifier_wc_et_order_body") then sawBodyAura=true end
            for i=1,4 do
                if team[i]:HasModifier("modifier_wc_et_order_spirit") then sawSpiritAura=true end
            end
            for _,sp in ipairs(st.spirits) do
                if sp.state=="stomp" then sawStomp=true end
            end
            if #st.spirits==0 then break end
        end
        assert(sawBodyAura and sawSpiritAura and sawStomp,"expected body/spirit auras and independent spirit stomp")
        assert(first:IsNull() and #st.spirits==0 and not st.boss.wcBusy)
        assert(t1Tile.collapsed and not bossTile.collapsed)
        assert(st.bonusStacks>=1,"expected accumulated stomp-hit bonus stacks on spirit return")
        require("winter.bosses.titan_modifiers")
        assert(modifier_wc_et_order_body:GetModifierPhysicalArmorBase_Percentage()==0)
        assert(modifier_wc_et_order_spirit:GetModifierMagicalResistanceBaseReduction()==100)
        local bonus=setmetatable({GetStackCount=function() return st.bonusStacks end},{__index=modifier_wc_et_return})
        assert(bonus:GetModifierPhysicalArmorBonus()==ET.CFG.bonusArmorPerHero*st.bonusStacks)
        assert(bonus:GetModifierPreAttack_BonusDamage()==ET.CFG.bonusDamagePerHero*st.bonusStacks)
        assert(not team[4]:HasModifier("modifier_wc_et_order_spirit"))
        assert(st.boss:FindModifierByName("modifier_wc_et_return"):GetStackCount()==st.bonusStacks)
        -- Collapsed Hammer tiles persist without auto-restore until Restorative Echo Stomp.
        step(200)
        local expectedTotal = (2 * (st.cfg.gridHalf or 2) + 1) ^ 2
        local stats=st.floor.stats(st)
        local dStats=Floor.getDestructionStats(st)
        assert(stats.open>0 and stats.total==expectedTotal and stats.fraction==stats.open/expectedTotal)
        assert(dStats.destroyed==stats.open and dStats.total==expectedTotal and dStats.ratio==stats.fraction)
        local okStatus,statusMsg=tt:execute(0,"boss.extra.et_floor_status",{})
        assert(okStatus and type(statusMsg)=="string")
        local wasCollapsed={}
        for id,t in pairs(st.tiles) do if t.collapsed then wasCollapsed[id]=true end end
        assert(next(wasCollapsed),"expected at least one collapsed tile before restorative stomp")
        assert(tt:execute(0,"boss.extra.et_restorative_stomp",{}))
        assert(st.restorative~=nil)
        for _=1,90 do
            env.advanceTime(.03)
            assert(not st.error,st.error)
            if st.restorative==nil then break end
        end
        assert(st.restorative==nil and Floor.getDestructionStats(st).destroyed==0 and st.floor.stats(st).open==0)
        assert(not next(m.world.unavailableZones))
        for _,hz in pairs((m.objects and m.objects.hazards) or {}) do
            assert(hz.kind~="et_chasm","leaked et_chasm hazard immediately after restorative stomp")
        end
        for id,t in pairs(st.tiles) do
            assert(Floor.support(st,t.center)==true,"missing immediate support on "..id)
            assert(not t.collapsed,"tile remained collapsed after restorative stomp: "..id)
            if wasCollapsed[id] then
                assert(t.state=="rising","expected rising state on restored tile "..id..", got "..tostring(t.state))
            end
        end
        assert(st.bonusStacks==0 and not st.boss:HasModifier("modifier_wc_et_return"))
        local settleSteps=math.ceil((st.cfg.riseMaxDelay+st.cfg.riseDuration+0.1)/0.03)
        for _=1,settleSteps do
            env.advanceTime(.03)
            Floor.tick(m,st)
            assert(not st.error,st.error)
        end
        for _,t in pairs(st.tiles) do assert(t.state=="solid" and not t.brush.hidden and t.brush:GetAbsOrigin().z==-168) end
        for _,h in pairs(team) do h:RespawnHero() end
        for _,pattern in ipairs({"cross_split","single_line","radial_fissure"}) do
            local before=#env.damageEvents
            assert(tt:execute(0,"boss.extra.et_splitter",{pattern=pattern}))
            local l=st.split.lines
            if pattern=="cross_split" then
                team[1]:SetAbsOrigin(st.boss:GetAbsOrigin()+Vector(500,314,0))
                team[2]:SetAbsOrigin(st.boss:GetAbsOrigin()+Vector(500,316,0))
            elseif pattern=="single_line" then
                assert(l[1].dir.y==-1 and l[1].a.y==st.cfg.north)
                team[1]:SetAbsOrigin(Vector(st.cfg.laneSpacing*0.5,0,-128))
            else
                local layer2Idx=1+4*math.ceil(2*st.cfg.squareRadii[1]/st.cfg.splitterLength)
                assert(l[layer2Idx].delay<l[layer2Idx-1].delay)
                team[1]:SetAbsOrigin(Vector(st.cfg.squareRadii[2],0,-128))
            end
            step(40)
            assert(#env.damageEvents==before,"early splitter")
            local radialMax=(st.cfg.squareRadii and st.cfg.squareRadii[1] and (4*2*st.cfg.squareRadii[1]/st.cfg.splitSpeed+(st.cfg.layerGap or 0.55)+st.cfg.splitterWindup+(st.cfg.castPoint or 0.4))) or 0
            local lineMax=2*st.cfg.north/st.cfg.splitSpeed+st.cfg.splitterWindup+(st.cfg.castPoint or 0.4)
            step(math.max(190,math.ceil(math.max(radialMax,lineMax)/0.05)))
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
        for _,when in ipairs({1,30,65}) do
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
    record(ok and "PASS" or "FAIL","L2_ET_FULL",ok and "independent spirits, auras, restorative stomp, three split patterns, abort" or tostring(err))
end

-- ============================================================================
-- ET REWORK REGRESSION 1: Multi-Spirit Distribution (1-hero & 4-hero, no clustering)
-- ============================================================================
do
    local env=installMockDota()
    local ok,err=pcall(function()
        local ET=require("winter.bosses.elder_titan")
        local Run=require("winter.run")
        require("winter.arena_cfg").detectFromMap()
        local cfgEff=ET.effectiveCfg(ET.CFG)
        local ts=cfgEff.tileSize or 480
        local gh=cfgEff.gridHalf or 2
        local center=Vector(0,0,-128)
        local function verifySpawn(heroPositions,checkAllPairs)
            local m=require("winter.encounters.manager").new()
            local team={}
            for i,p in ipairs(heroPositions) do
                team[i]=env.makeUnit("npc_dota_hero_sven",p,DOTA_TEAM_GOODGUYS,true,i)
            end
            m:bind({arena={center=center,foes={},pending={},clear=function() end},team=team,run=Run,runState=Run.new()})
            ET.init()
            m:start("boss_elder_titan",#heroPositions,env.getTime())
            local st=assert(m.active.etState)
            local plans=ET.planSpirits(st)
            assert(#plans==ET.CFG.spiritCount,"expected "..ET.CFG.spiritCount.." spirits, got "..#plans)
            local pursueCount,interceptCount=0,0
            local coveredHero={}
            local tileSeen={}
            for _,pl in ipairs(plans) do
                if pl.role=="pursuer" or pl.mode=="pursue" then
                    pursueCount=pursueCount+1
                    assert(pl.targetHero,"pursuer must target a living hero")
                    coveredHero[pl.targetHero]=true
                elseif pl.role=="interceptor" or pl.mode=="intercept" or pl.mode=="anchor" then
                    interceptCount=interceptCount+1
                else
                    error("unexpected spirit role/mode: "..tostring(pl.role).."/"..tostring(pl.mode))
                end
                if pl.tile and pl.tile.id then
                    assert(not tileSeen[pl.tile.id],"duplicate tile planned across sibling spirits: "..tostring(pl.tile.id))
                    tileSeen[pl.tile.id]=true
                end
            end
            assert(pursueCount==4,"pursueCount="..pursueCount.." expected 4 (Package 6 §1)")
            assert(interceptCount==4,"interceptCount="..interceptCount.." expected 4 (Package 6 §1)")
            local uniqueCovered=0
            for _ in pairs(coveredHero) do uniqueCovered=uniqueCovered+1 end
            assert(uniqueCovered==math.min(4,#heroPositions),"all living heroes (up to 4) must be pursued")
            assert(ET.castAstralSpirits(m,st))
            assert(#st.spirits==ET.CFG.spiritCount)
            m:abort("dist_check")
        end
        -- 1-hero encounter: 4 pursuers (round-robin on living hero) + 4 interceptors
        verifySpawn({Vector(240,0,-128)},true)
        -- 4-hero spread encounter: 4 pursuers (1 per hero) + 4 distinct interceptors
        verifySpawn({Vector(2*ts,0,-128),Vector(0,-2*ts,-128),Vector(-2*ts,0,-128),Vector(0,2*ts,-128)},true)
        -- 4-hero stacked encounter: 4 pursuers + 4 interceptors targeting distinct intact tiles
        verifySpawn({Vector(100,100,-128),Vector(130,100,-128),Vector(100,130,-128),Vector(130,130,-128)},false)
        -- 0-living-hero graceful false + intact inner tile preference after outer ring collapses
        do
            local Floor=require("winter.bosses.titan_floor")
            local m=require("winter.encounters.manager").new()
            local h=env.makeUnit("npc_dota_hero_sven",Vector(0,0,-128),DOTA_TEAM_GOODGUYS,true,1)
            m:bind({arena={center=center,foes={},pending={},clear=function() end},team={[1]=h},run=Run,runState=Run.new()})
            ET.init()
            m:start("boss_elder_titan",1,env.getTime())
            local st=assert(m.active.etState)
            -- 0 living heroes -> graceful empty plan & false cast
            h:ForceKill(false)
            assert(#ET.planSpirits(st)==0 and ET.castAstralSpirits(m,st)==false,"0 living heroes must return false gracefully")
            -- Respawn hero and collapse all outer ring tiles (gx/gy at gridMin/gridMax): interceptors must prefer intact inner tiles
            local gMin = st.gridMin or -gh
            local gMax = st.gridMax or gh
            h:RespawnHero(); h:SetAbsOrigin(Vector(0,0,-128))
            for _,t in pairs(st.tiles) do
                if t.gx==gMin or t.gx==gMax or t.gy==gMin or t.gy==gMax then Floor.drop(m,st,t) end
            end
            local plans=ET.planSpirits(st)
            assert(#plans==ET.CFG.spiritCount)
            for _,pl in ipairs(plans) do
                if pl.role=="interceptor" or pl.mode=="intercept" or pl.mode=="anchor" then
                    local onIntact=false
                    for _,t in pairs(st.tiles) do
                        if not t.collapsed and ET.isInsideTile(pl.dest,t) then onIntact=true; break end
                    end
                    assert(onIntact,"interceptor must prefer intact inner tile over collapsed outer ring")
                end
            end
            m:abort("zero_and_inner_check")
        end
        env.assertTitanCleanup()
        assert(#env.doubleDestroyedParticles==0)
    end)
    record(ok and "PASS" or "FAIL","L2_ET_MULTI_SPIRIT_DISTRIBUTION",ok and "1-hero & 4-hero distribution verified with 8 spirits (4 pursuers + 4 interceptors)" or tostring(err))
end

-- ============================================================================
-- ET REWORK REGRESSION 2: Independent Staggered Stomps, Pass-Through=0, Strict Return Buff
-- ============================================================================
do
    local env=installMockDota()
    local ok,err=pcall(function()
        local ET=require("winter.bosses.elder_titan")
        local Spirit=require("winter.bosses.titan_spirit")
        local Run=require("winter.run")
        require("winter.arena_cfg").detectFromMap()
        local cfgEff=ET.effectiveCfg(ET.CFG)
        local ts=cfgEff.tileSize or 480
        local m=require("winter.encounters.manager").new()
        local center=Vector(0,0,-128)
        -- Place heroes so pass-through hero is along flight path, others in separate stomp zones
        local hPass=env.makeUnit("npc_dota_hero_sven",Vector(0,200,-128),DOTA_TEAM_GOODGUYS,true,1)
        local h1=env.makeUnit("npc_dota_hero_sven",Vector(ts,0,-128),DOTA_TEAM_GOODGUYS,true,2)
        local h2=env.makeUnit("npc_dota_hero_sven",Vector(ts+80,40,-128),DOTA_TEAM_GOODGUYS,true,3)
        local h3=env.makeUnit("npc_dota_hero_sven",Vector(-ts,-ts,-128),DOTA_TEAM_GOODGUYS,true,4)
        local team={[1]=hPass,[2]=h1,[3]=h2,[4]=h3}
        m:bind({arena={center=center,foes={},pending={},clear=function() end},team=team,run=Run,runState=Run.new()})
        ET.init()
        m:start("boss_elder_titan",4,env.getTime())
        local st=assert(m.active.etState)
        local function step(n)
            for _=1,n do env.advanceTime(0.05); assert(not st.error,st.error) end
        end

        -- Part A: Pass-through hero NEVER grants buff stacks (even if touched on way out/back)
        local function tileOff(stObj, ox, oy)
            local c = (stObj.centerIdx == 0) and 0 or math.floor(((stObj.gridMin or 0) + (stObj.gridMax or 7)) * 0.5 + 0.5)
            return assert(stObj.tiles["et_tile_" .. tostring(c + ox) .. "_" .. tostring(c + oy)])
        end
        local passTile = tileOff(st, 0, -2)
        h1:SetAbsOrigin(Vector(tileOff(st, 1, 0).center.x, tileOff(st, 1, 0).center.y, -128))
        h2:SetAbsOrigin(Vector(tileOff(st, 1, 0).center.x + 80, tileOff(st, 1, 0).center.y + 40, -128))
        h3:SetAbsOrigin(Vector(tileOff(st, -2, -1).center.x, tileOff(st, -2, -1).center.y, -128))
        local spPass=Spirit.send(st,{dest=Vector(passTile.center.x,passTile.center.y,-128),targetTile=passTile,mode="anchor",anchorDelay=0})
        for _=1,200 do
            step(1)
            if #st.spirits==0 then break end
        end
        assert(spPass.touched[hPass],"expected pass-through contact on hPass")
        assert(Spirit.countStompHits(spPass)==0,"pass-through must NOT count as stomp hit")
        assert(st.bonusStacks==0 and not st.boss:HasModifier("modifier_wc_et_return"),"pass-through must grant 0 Titan stacks")

        -- Part B: Independent staggered stomps:
        -- Spirit 1 hits 2 unique heroes (h1, h2); Spirit 2 starts later and hits 3 unique heroes (h1, h2, h3 moved together)
        hPass:SetAbsOrigin(Vector(2*ts,2*ts,-128)) -- keep out of stomp zones
        local sp1Tile=tileOff(st,1,0)
        local sp2Tile=tileOff(st,-1,-1)
        h1:SetAbsOrigin(Vector(sp1Tile.center.x+15,sp1Tile.center.y,-128))
        h2:SetAbsOrigin(Vector(sp1Tile.center.x-15,sp1Tile.center.y+15,-128))
        h3:SetAbsOrigin(Vector(sp2Tile.center.x,sp2Tile.center.y,-128))
        local sp1=Spirit.send(st,{dest=Vector(sp1Tile.center.x,sp1Tile.center.y,-128),targetTile=sp1Tile,mode="anchor",anchorDelay=0})
        local sp2=Spirit.send(st,{dest=Vector(sp2Tile.center.x,sp2Tile.center.y,-128),targetTile=sp2Tile,mode="anchor",anchorDelay=1.6})
        -- Advance until sp1 starts stomping while sp2 is still seeking/waiting
        local sawStagger=false
        for _=1,60 do
            step(1)
            if sp1.state=="stomp" and sp2.state=="seek" then sawStagger=true; break end
        end
        assert(sawStagger,"spirits must stomp independently/staggered")
        -- Wait for sp1 impact (stomp hits h1 & h2 -> 2 unique heroes, sleep applied, tile collapsed)
        for _=1,90 do
            step(1)
            if sp1.state=="return" then break end
        end
        assert(sp1.state=="return" and Spirit.countStompHits(sp1)==2)
        assert(sp1Tile.collapsed)
        assert(h1:HasModifier("modifier_wc_et_sleep") and h2:HasModifier("modifier_wc_et_sleep"))
        -- Immediately after stomp BEFORE return: 0 stacks on Titan!
        assert(st.bonusStacks==0 and not st.boss:HasModifier("modifier_wc_et_return"),"buff must apply strictly on return, not at stomp time")

        -- Wait for sp1 to physically return to Titan (meanwhile h1 & h2 finish falling cleanly)
        for _=1,90 do
            step(1)
            if sp1.disposed then break end
        end
        assert(sp1.disposed and st.bonusStacks==2,"expected 2 stacks after Spirit 1 returns, got "..tostring(st.bonusStacks))
        assert(st.boss:FindModifierByName("modifier_wc_et_return"):GetStackCount()==2)

        -- Respawn h1 & h2 and move them next to h3 on intact tile sp2Tile before sp2 impacts
        assert(sp2.state~="return","sp2 must still be seeking or stomping after sp1 returned")
        h1:RespawnHero(); h2:RespawnHero()
        h1:SetAbsOrigin(Vector(sp2Tile.center.x+20,sp2Tile.center.y,-128))
        h2:SetAbsOrigin(Vector(sp2Tile.center.x-20,sp2Tile.center.y+20,-128))

        -- Wait for sp2 to stomp 3 unique heroes and return
        for _=1,220 do
            step(1)
            if #st.spirits==0 then break end
        end
        assert(sp2.disposed and Spirit.countStompHits(sp2)==3,"expected 3 unique stomp hits on Spirit 2, got "..Spirit.countStompHits(sp2))
        assert(st.bonusStacks==5,"expected 2+3=5 accumulated stacks after Spirit 2 returns, got "..tostring(st.bonusStacks))
        local mod=st.boss:FindModifierByName("modifier_wc_et_return")
        assert(mod and mod:GetStackCount()==5)
        require("winter.bosses.titan_modifiers")
        local calc=setmetatable({GetStackCount=function() return mod:GetStackCount() end},{__index=modifier_wc_et_return})
        assert(calc:GetModifierPreAttack_BonusDamage()==5*ET.CFG.bonusDamagePerHero)

        -- Part C: Touch + stomp on SAME hero counts only ONCE
        h1:RespawnHero(); h2:RespawnHero(); h3:RespawnHero()
        local sp3Tile = tileOff(st, 0, 0)
        h1:SetAbsOrigin(Vector(sp3Tile.center.x,sp3Tile.center.y,-128))
        h2:SetAbsOrigin(Vector(2*ts,2*ts,-128))
        h3:SetAbsOrigin(Vector(-2*ts,2*ts,-128))
        local sp3=Spirit.send(st,{dest=Vector(sp3Tile.center.x,sp3Tile.center.y,-128),targetTile=sp3Tile,mode="anchor",anchorDelay=0})
        for _=1,200 do
            step(1)
            if #st.spirits==0 then break end
        end
        assert(sp3.touched[h1] and sp3.stompHits[h1] and Spirit.countStompHits(sp3)==1)
        assert(st.bonusStacks==6,"touch+stomp on same hero must add exactly +1 stack, got "..tostring(st.bonusStacks))

        m:abort("buff_test")
        env.assertTitanCleanup()
        assert(#env.doubleDestroyedParticles==0)
    end)
    record(ok and "PASS" or "FAIL","L2_ET_INDEPENDENT_STOMP_AND_BUFF",ok and "staggered stomps, pass-through=0, strict return accumulation (2->5->6), no double count" or tostring(err))
end

-- ============================================================================
-- ET REWORK REGRESSION 3: Persistent Floor Accumulation, Exact 50% vs >50%, Restorative Stomp
-- ============================================================================
do
    local env=installMockDota()
    local ok,err=pcall(function()
        local ET=require("winter.bosses.elder_titan")
        local Floor=require("winter.bosses.titan_floor")
        local Spirit=require("winter.bosses.titan_spirit")
        local Run=require("winter.run")
        require("winter.arena_cfg").detectFromMap()
        local cfgEff=ET.effectiveCfg(ET.CFG)
        local ts=cfgEff.tileSize or 480
        local m=require("winter.encounters.manager").new()
        local center=Vector(0,0,-128)
        local hNear=env.makeUnit("npc_dota_hero_sven",Vector(0,250,-128),DOTA_TEAM_GOODGUYS,true,1)
        local hFar=env.makeUnit("npc_dota_hero_sven",Vector(2*ts,-2*ts,-128),DOTA_TEAM_GOODGUYS,true,2)
        local team={[1]=hNear,[2]=hFar}
        m:bind({arena={center=center,foes={},pending={},clear=function() end},team=team,run=Run,runState=Run.new()})
        ET.init()
        m:start("boss_elder_titan",2,env.getTime())
        local st=assert(m.active.etState)
        -- Full Hammer court must report total == (2*gridHalf+1)^2 (64 on 8x8, 121 on 11x11, 25 on 5x5, 49 on 7x7) across both F.stats and F.getDestructionStats
        local expectedTotal = (2 * (st.cfg.gridHalf or 2) + 1) ^ 2
        local expectedDestr = expectedTotal - 1
        local belowHalf = math.ceil(expectedDestr * 0.5) - 1
        assert(Floor.stats(st).total==expectedTotal and Floor.getDestructionStats(st).total==expectedTotal)
        -- Pick boss tile dynamically and mark indestructible so threshold test checks below-50% vs >=50%
        local bossTile
        local bestBossD = math.huge
        local bPos = st.boss:GetAbsOrigin()
        for _,t in pairs(st.tiles) do
            local dx, dy = bPos.x - t.center.x, bPos.y - t.center.y
            local d = dx * dx + dy * dy
            if d < bestBossD then bossTile, bestBossD = t, d end
        end
        assert(bossTile ~= nil)
        st.boss:SetAbsOrigin(Vector(bossTile.center.x, bossTile.center.y, -128))
        st.lastSafePos = st.boss:GetAbsOrigin()
        bossTile.destructible=false
        local ordered={}
        for _,t in pairs(st.tiles) do
            if Floor.isDestructible(t) then ordered[#ordered+1]=t end
        end
        table.sort(ordered,function(a,b) return a.id<b.id end)
        assert(#ordered==expectedDestr)

        -- Drop 1st tile & verify idempotency on repeat collapse with Hammer func_brush
        assert(Floor.drop(m,st,ordered[1])==true)
        local brush1=ordered[1].brush
        assert(brush1~=nil and not brush1:IsNull())
        assert(Floor.drop(m,st,ordered[1])==false,"repeat drop on collapsed tile must be ignored")
        assert(Floor.getDestructionStats(st).destroyed==1 and Floor.stats(st).open==1)

        -- Verify NO auto-restore after 30s (brush drops below -832 and hides) AND NO restore on HP phase change
        env.advanceTime(30)
        Floor.tick(m,st)
        assert(ordered[1].collapsed and brush1.hidden and brush1:GetAbsOrigin().z<-832)
        assert(Floor.getDestructionStats(st).destroyed==1)
        st.nextActionAt=env.getTime()+999
        st.boss:SetHealth(st.boss:GetMaxHealth()*0.40)
        m:update(env.getTime())
        assert(m.bosses:getBoss("elder_titan").phase=="phase_2")
        assert(ordered[1].collapsed and brush1.hidden and Floor.getDestructionStats(st).destroyed==1,"phase change must NOT restore tiles")

        -- Collapse up to below 50% (31/63 on 8x8): must NOT trigger Restorative Echo Stomp
        for i=2,belowHalf do assert(Floor.drop(m,st,ordered[i])==true) end
        local s50=Floor.getDestructionStats(st)
        local cs50=Floor.stats(st)
        assert(s50.destroyed==belowHalf and s50.total==expectedDestr and cs50.open==belowHalf and cs50.total==expectedDestr and s50.ratio==cs50.fraction and not s50.exceedsThreshold,"below 50% must NOT trigger threshold")
        assert(ET.castRestorativeStomp(m,st,false)==false)
        m:update(env.getTime())
        assert(st.restorative==nil,"onTick must NOT trigger restorative stomp below 50%")

        -- Give Titan accumulated return stacks before crossing >=50%
        st.bonusStacks=3
        local bMod=st.boss:AddNewModifier(st.boss,nil,"modifier_wc_et_return",{})
        bMod:SetStackCount(3)

        -- Collapse (belowHalf+1)th tile (>=50%, e.g. 32/63 on 8x8): MUST automatically trigger Restorative Echo Stomp with priority!
        assert(Floor.drop(m,st,ordered[belowHalf+1])==true)
        local sOver=Floor.getDestructionStats(st)
        assert(sOver.destroyed==belowHalf+1 and sOver.total==expectedDestr and sOver.exceedsThreshold,">=50% MUST trigger threshold")
        -- Place hNear on intact boss tile inside restorativeStompRadius and hFar on intact outer tile farthest from boss
        local nearTile = bossTile
        local farTile = ordered[expectedDestr]
        local bestFarD = -1
        for i=belowHalf+2,expectedDestr do
            local cand = ordered[i]
            local d = (Vector(cand.center.x, cand.center.y, -128) - st.boss:GetAbsOrigin()):Length2D()
            if d > bestFarD then farTile, bestFarD = cand, d end
        end
        hNear:RespawnHero(); hNear:SetAbsOrigin(Vector(nearTile.center.x,nearTile.center.y,-128))
        hFar:RespawnHero();  hFar:SetAbsOrigin(Vector(farTile.center.x,farTile.center.y,-128))
        assert((hFar:GetAbsOrigin()-st.boss:GetAbsOrigin()):Length2D()>st.cfg.restorativeStompRadius)
        local dmgBefore=#env.damageEvents
        m:update(env.getTime())
        assert(st.restorative~=nil,"onTick must automatically trigger restorative stomp at >50%")
        -- Advance through windup (step 0.03s to observe immediate post-finishRestorative state)
        for _=1,90 do
            env.advanceTime(0.03); assert(not st.error,st.error)
            if st.restorative==nil then break end
        end
        assert(st.restorative==nil)
        -- Check large-radius physical damage + true stun (NOT sleep!) on hNear; 0 on hFar
        local nearDmg,farDmg=0,0
        for i=dmgBefore+1,#env.damageEvents do
            if env.damageEvents[i].victim==hNear then nearDmg=nearDmg+env.damageEvents[i].damage end
            if env.damageEvents[i].victim==hFar then farDmg=farDmg+env.damageEvents[i].damage end
        end
        assert(nearDmg==ET.CFG.restorativeStompDamage,"expected restorative damage "..ET.CFG.restorativeStompDamage..", got "..nearDmg)
        assert(farDmg==0,"hero outside restorativeStompRadius must take 0 damage")
        assert(hNear:HasModifier("modifier_wc_et_stun") and not hNear:HasModifier("modifier_wc_et_sleep"))
        assert(not hFar:HasModifier("modifier_wc_et_stun"))
        require("winter.bosses.titan_modifiers")
        assert(modifier_wc_et_stun:CheckState()[MODIFIER_STATE_STUNNED]==true)
        assert(modifier_wc_et_stun:GetOverrideAnimation()==ACT_DOTA_DISABLED)
        -- Immediately after finishRestorative: logical support & hazards cleared, collapsed tiles are rising
        local sAfter=Floor.getDestructionStats(st)
        assert(sAfter.destroyed==0 and Floor.stats(st).open==0 and st.floorCycle==2)
        assert(not next(m.world.unavailableZones),"leaked unavailableZones immediately after restorative stomp")
        for _,hz in pairs((m.objects and m.objects.hazards) or {}) do
            assert(hz.kind~="et_chasm","leaked et_chasm hazard immediately after restorative stomp")
        end
        for _,t in pairs(st.tiles) do
            assert(Floor.support(st,t.center)==true,"missing immediate support on "..t.id)
            assert(not t.collapsed,"tile remained collapsed after restorative stomp: "..t.id)
        end
        for i=1,belowHalf+1 do
            assert(ordered[i].state=="rising","expected rising state on collapsed tile "..ordered[i].id..", got "..tostring(ordered[i].state))
        end
        assert(st.bonusStacks==0 and not st.boss:HasModifier("modifier_wc_et_return"))
        -- Advance past full radial wave settle window: ALL Hammer brushes solid, enabled, at z==-168
        local settleSteps=math.ceil((st.cfg.riseMaxDelay+st.cfg.riseDuration+0.1)/0.03)
        for _=1,settleSteps do
            env.advanceTime(0.03); Floor.tick(m,st); assert(not st.error,st.error)
        end
        for _,t in pairs(st.tiles) do
            assert(t.state=="solid" and not t.brush.hidden and t.brush:GetAbsOrigin().z==-168,"tile did not settle: "..t.id)
        end

        -- Next cycle: new destruction & stack accumulation work cleanly in cycle 2
        assert(Floor.drop(m,st,ordered[1])==true and Floor.getDestructionStats(st).destroyed==1)
        hNear:SetAbsOrigin(Vector(ts,0,-128))
        local spCycle2=Spirit.send(st,{dest=Vector(ts,0,-128),mode="anchor",anchorDelay=0})
        for _=1,200 do
            env.advanceTime(0.05); assert(not st.error,st.error)
            if #st.spirits==0 then break end
        end
        assert(spCycle2.stompCycleId==2 and st.bonusStacks==1)
        assert(st.boss:FindModifierByName("modifier_wc_et_return"):GetStackCount()==1)

        m:abort("threshold_test")
        env.assertTitanCleanup()
        assert(#env.doubleDestroyedParticles==0)
    end)
    record(ok and "PASS" or "FAIL","L2_ET_FLOOR_ACCUMULATION_AND_THRESHOLD",ok and "persistent tiles, phase-safe, idempotent collapse, exact 50% false vs >50% true, restorative stomp + stun + cycle 2" or tostring(err))
end

-- ============================================================================
-- ET REWORK REGRESSION 4: Edge Cases (Interrupt, Stale Late Spirit, All Mid-State Cleanups)
-- ============================================================================
do
    local env=installMockDota()
    local ok,err=pcall(function()
        local ET=require("winter.bosses.elder_titan")
        local Floor=require("winter.bosses.titan_floor")
        local Spirit=require("winter.bosses.titan_spirit")
        local Run=require("winter.run")
        require("winter.arena_cfg").detectFromMap()
        local cfgEff=ET.effectiveCfg(ET.CFG)
        local ts=cfgEff.tileSize or 480
        local gh=cfgEff.gridHalf or 2
        local center=Vector(0,0,-128)
        local function makeEncounter()
            local m=require("winter.encounters.manager").new()
            local h1=env.makeUnit("npc_dota_hero_sven",Vector(ts,0,-128),DOTA_TEAM_GOODGUYS,true,1)
            local h2=env.makeUnit("npc_dota_hero_sven",Vector(-ts,0,-128),DOTA_TEAM_GOODGUYS,true,2)
            local team={[1]=h1,[2]=h2}
            m:bind({arena={center=center,foes={},pending={},clear=function() end},team=team,run=Run,runState=Run.new()})
            ET.init()
            m:start("boss_elder_titan",2,env.getTime())
            return m,m.active.etState,team
        end
        local function assertCleanHeroMods(team)
            for _,h in pairs(team) do
                for _,modName in ipairs({"modifier_wc_et_sleep","modifier_wc_et_stun","modifier_wc_et_slow","modifier_wc_et_order_body","modifier_wc_et_order_spirit","modifier_wc_et_fall"}) do
                    assert(not h:HasModifier(modName),"leaked hero modifier "..modName)
                end
            end
        end
        local function assertNoEtHazards(m)
            assert(not next(m.world.unavailableZones),"leaked unavailableZones")
            for _,hz in pairs((m.objects and m.objects.hazards) or {}) do
                assert(not tostring(hz.kind):match("^et_"),"leaked ET hazard "..tostring(hz.kind))
            end
        end

        -- Case 1: Interrupted restorative stomp (stunned mid-windup) does NOT restore floor or reset stacks, then retries cleanly
        do
            local m,st,team=makeEncounter()
            local need=math.ceil(((st.gridCount or (2*gh+1))^2)*0.5)
            local dropped=0
            for _,t in pairs(st.tiles) do
                if Floor.drop(m,st,t) then
                    dropped=dropped+1
                    if dropped>=need then break end
                end
            end
            st.bonusStacks=4
            local mod=st.boss:AddNewModifier(st.boss,nil,"modifier_wc_et_return",{})
            mod:SetStackCount(4)
            assert(ET.castRestorativeStomp(m,st,false)==true and st.restorative~=nil)
            env.advanceTime(0.5)
            -- Stun Titan mid-windup
            st.boss.IsStunned=function() return true end
            env.advanceTime(0.1)
            assert(st.restorative==nil,"restorative stomp must cancel on stun")
            assert(Floor.getDestructionStats(st).destroyed==need,"interrupted restorative stomp must NOT restore floor")
            assert(st.bonusStacks==4 and st.boss:FindModifierByName("modifier_wc_et_return"):GetStackCount()==4,"interrupted restorative stomp must NOT reset stacks")
            -- Recover from stun and verify clean retry after restorativeRetryDelay
            st.boss.IsStunned=function() return false end
            env.advanceTime(ET.CFG.restorativeRetryDelay+0.1)
            m:update(env.getTime())
            assert(st.restorative~=nil,"restorative stomp must retry cleanly after recovery")
            for _=1,50 do env.advanceTime(0.05) end
            assert(st.restorative==nil and Floor.getDestructionStats(st).destroyed==0 and st.bonusStacks==0)
            m:abort("case1")
            assertCleanHeroMods(team); assertNoEtHazards(m)
        end

        -- Case 2: Late-returning spirit from prior cycle discards stale stacks cleanly
        do
            local m,st,team=makeEncounter()
            team[1]:SetAbsOrigin(Vector(2*ts,-2*ts,-128))
            team[2]:SetAbsOrigin(Vector(2*ts-40,-2*ts,-128))
            local spLate=Spirit.send(st,{dest=Vector(2*ts,-2*ts,-128),mode="anchor",anchorDelay=0})
            for _=1,180 do
                env.advanceTime(0.05)
                if spLate.state=="return" then break end
            end
            assert(spLate.state=="return" and spLate.stompCycleId==1 and Spirit.countStompHits(spLate)==2)
            -- Force restorative stomp completion BEFORE spLate arrives back at boss
            assert(ET.castRestorativeStomp(m,st,true)==true)
            -- Keep spLate far away until restorative completes
            spLate.unit:SetAbsOrigin(Vector(2*ts,-2*ts,-128))
            for _=1,50 do
                env.advanceTime(0.05)
                if st.restorative==nil then break end
                spLate.unit:SetAbsOrigin(Vector(2*ts,-2*ts,-128))
            end
            assert(st.restorative==nil and st.floorCycle==2 and st.bonusStacks==0)
            -- Now let stale spirit finish returning to boss
            for _=1,180 do
                env.advanceTime(0.05)
                if #st.spirits==0 then break end
            end
            assert(spLate.disposed and #st.spirits==0)
            assert(st.bonusStacks==0 and not st.boss:HasModifier("modifier_wc_et_return"),"stale prior-cycle spirit must NOT grant stacks after arena restore")
            m:abort("case2")
            assertCleanHeroMods(team); assertNoEtHazards(m)
        end

        -- Case 2b: Spirit mid-stomp when Restorative Echo Stomp finishes is cleanly cancelled (Spirit.cancelStaleStomps)
        -- and transitions to return WITHOUT re-collapsing freshly restored Hammer brushes!
        do
            local m,st,team=makeEncounter()
            local cIdx = (st.centerIdx == 0) and 0 or math.floor(((st.gridMin or 0) + (st.gridMax or 7)) * 0.5 + 0.5)
            local tDrop = assert(st.tiles["et_tile_"..tostring(cIdx+2).."_"..tostring(cIdx+2)])
            local tMid  = assert(st.tiles["et_tile_"..tostring(cIdx+1).."_"..tostring(cIdx)])
            -- Collapse one tile first so restorative has work to restore
            assert(Floor.drop(m,st,tDrop)==true)
            assert(ET.castRestorativeStomp(m,st,true)==true and st.restorative~=nil)
            -- Advance 1.0s into restorative windup (1.2s remaining), then spawn & start a spirit stomp on tMid (1.6s windup -> would finish AFTER restorative!)
            for _=1,20 do env.advanceTime(0.05) end
            local spMid=Spirit.send(st,{dest=Vector(tMid.center.x,tMid.center.y,-128),targetTile=tMid,mode="anchor",anchorDelay=0})
            spMid.unit:SetAbsOrigin(Vector(tMid.center.x,tMid.center.y,-128))
            assert(Spirit.startStomp(st,spMid)==true)
            assert(spMid.state=="stomp" and tMid.state=="warning" and tMid.crack~=nil)
            -- Let restorative stomp finish (1.2s remaining < 1.6s spirit stomp windup)
            for _=1,50 do
                env.advanceTime(0.03)
                if st.restorative==nil then break end
            end
            assert(st.restorative==nil and st.floorCycle==2)
            -- Stale mid-stomp spirit must have been cancelled and transitioned to return immediately!
            assert(spMid.state=="return" and spMid.stompRecord==nil and Spirit.countStompHits(spMid)==0)
            assert(tMid.state=="solid" and not tMid.collapsed and not tMid.crack)
            -- Immediately after restorative stomp: logical open==0, support==true, no hazards, collapsed tile is rising
            assert(Floor.stats(st).open==0 and Floor.support(st,tDrop.center)==true)
            assert(not next(m.world.unavailableZones),"leaked unavailableZones in case2b")
            for _,hz in pairs((m.objects and m.objects.hazards) or {}) do
                assert(hz.kind~="et_chasm","leaked et_chasm hazard in case2b")
            end
            assert(not tDrop.collapsed and tDrop.state=="rising","case2b collapsed tile must be rising immediately, got "..tostring(tDrop.state))
            -- Advance past radial wave settle window: ALL brushes solid, enabled, z==-168
            local settleSteps=math.ceil((st.cfg.riseMaxDelay+st.cfg.riseDuration+0.1)/0.03)
            for _=1,settleSteps do
                env.advanceTime(0.03)
                Floor.tick(m,st)
            end
            for _,t in pairs(st.tiles) do
                assert(t.state=="solid" and not t.brush.hidden and t.brush:GetAbsOrigin().z==-168,"case2b tile did not settle: "..t.id)
            end
            -- Advance past the old spirit windup time & let spirit return: ZERO tiles re-collapsed, 0 stacks!
            for _=1,80 do
                env.advanceTime(0.05)
                if #st.spirits==0 then break end
            end
            assert(Floor.stats(st).open==0 and not tDrop.collapsed and not tMid.collapsed and st.bonusStacks==0)
            m:abort("case2b")
            assertCleanHeroMods(team); assertNoEtHazards(m)
        end

        -- Case 3: Abort & boss death cleanup across every mid-state (seek, stomp, return, restorative, splitter)
        for _,mode in ipairs({"abort_seek","abort_stomp","abort_return","abort_restorative","abort_splitter","death_stomp_restorative"}) do
            local m,st,team=makeEncounter()
            if mode=="abort_seek" then
                assert(ET.castAstralSpirits(m,st))
                env.advanceTime(0.2)
            elseif mode=="abort_stomp" then
                local sp=Spirit.send(st,{dest=Vector(ts,0,-128),mode="anchor",anchorDelay=0})
                for _=1,70 do env.advanceTime(0.05); if sp.state=="stomp" then break end end
                assert(sp.state=="stomp")
            elseif mode=="abort_return" then
                local sp=Spirit.send(st,{dest=Vector(ts,0,-128),mode="anchor",anchorDelay=0})
                for _=1,120 do env.advanceTime(0.05); if sp.state=="return" then break end end
                assert(sp.state=="return")
            elseif mode=="abort_restorative" then
                assert(ET.castRestorativeStomp(m,st,true))
                env.advanceTime(0.5)
                assert(st.restorative~=nil)
            elseif mode=="abort_splitter" then
                assert(ET.castEarthSplitter(m,st,"radial_fissure"))
                env.advanceTime(1.0)
                assert(st.split~=nil)
            elseif mode=="death_stomp_restorative" then
                local sp=Spirit.send(st,{dest=Vector(ts,0,-128),mode="anchor",anchorDelay=0})
                for _=1,70 do env.advanceTime(0.05); if sp.state=="stomp" then break end end
                assert(ET.castRestorativeStomp(m,st,true))
                env.advanceTime(0.3)
                st.boss:ForceKill(false)
                m:update(env.getTime())
                assert(st.closed)
            end
            m:abort(mode)
            assert(st.closed and #st.spirits==0 and st.restorative==nil and st.split==nil)
            assertCleanHeroMods(team)
            assertNoEtHazards(m)
        end

        env.assertTitanCleanup()
        assert(#env.doubleDestroyedParticles==0)
    end)
    record(ok and "PASS" or "FAIL","L2_ET_EDGE_CASES_AND_CLEANUP",ok and "interrupted restorative retry, stale late/mid-stomp spirit cancelled, zero leaks across all mid-states" or tostring(err))
end

-- ============================================================================
-- ET REWORK REGRESSION 5: Strict Client-VM Load Safety & Valve Natural Order Callback
-- ============================================================================
do
    local env=installMockDota()
    local savedLoaded={}
    for k,v in pairs(package.loaded) do savedLoaded[k]=v end
    local clientStrippedKeys={
        "IsServer","IsClient","GameRules","Entities","ParticleManager","CreateUnitByName",
        "SpawnEntityFromTableSynchronous","UTIL_Remove","DoEntFireByInstanceHandle",
        "GridNav","ApplyDamage","ScreenShake","modifier_wc_trace",
        "modifier_wc_et_projection","modifier_wc_et_return","modifier_wc_et_order_body",
        "modifier_wc_et_order_spirit","modifier_wc_et_slow","modifier_wc_et_fall",
        "modifier_wc_et_cast_lock","modifier_wc_et_stun",
    }
    local savedGlobals={}
    for _,k in ipairs(clientStrippedKeys) do savedGlobals[k]=_G[k] end

    local ok,err=pcall(function()
        -- Strip server modules and server-only globals to simulate Dota 2 Client VM
        for k in pairs(package.loaded) do
            if k:match("^winter%.") then package.loaded[k]=nil end
        end
        for _,k in ipairs(clientStrippedKeys) do _G[k]=nil end
        _G.IsServer=function() return false end
        _G.IsClient=function() return true end

        require("winter.bosses.titan_modifiers")

        assert(package.loaded["winter.bosses.elder_titan_cfg"]~=nil,"pure-data elder_titan_cfg must load")
        assert(package.loaded["winter.bosses.elder_titan"]==nil,"Client VM must NOT load server elder_titan.lua")
        assert(package.loaded["winter.trace"]==nil,"Client VM must NOT load winter.trace")
        assert(package.loaded["winter.bosses.titan_floor"]==nil,"Client VM must NOT load titan_floor.lua")
        assert(package.loaded["winter.bosses.titan_spirit"]==nil,"Client VM must NOT load titan_spirit.lua")
        assert(package.loaded["winter.bosses.titan_splitter"]==nil,"Client VM must NOT load titan_splitter.lua")
        assert(_G.modifier_wc_trace==nil,"Client VM must NOT pollute _G.modifier_wc_trace")

        local ret=setmetatable({GetStackCount=function() return 5 end},{__index=modifier_wc_et_return})
        assert(ret:GetModifierPreAttack_BonusDamage()==175,"expected 35*5=175 bonus damage, got "..tostring(ret:GetModifierPreAttack_BonusDamage()))

        assert(modifier_wc_et_order_body:DeclareFunctions()[1]==MODIFIER_PROPERTY_PHYSICAL_ARMOR_BASE_PERCENTAGE,"order_body must declare PHYSICAL_ARMOR_BASE_PERCENTAGE")
        assert(modifier_wc_et_order_body.GetModifierPhysicalArmorBase==nil,"obsolete GetModifierPhysicalArmorBase callback must be removed")
        assert(modifier_wc_et_order_body:GetModifierPhysicalArmorBase_Percentage()==0,"expected remaining base armor pct 0 (-100% reduction)")
        assert(modifier_wc_et_order_spirit:DeclareFunctions()[1]==MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BASE_REDUCTION,"order_spirit must declare MAGICAL_RESISTANCE_BASE_REDUCTION")
        assert(modifier_wc_et_order_spirit:GetModifierMagicalResistanceBaseReduction()==100,"expected magical base reduction 100")

        assert(modifier_wc_et_stun:GetEffectName()=="particles/generic_gameplay/generic_stunned.vpcf")
        assert(modifier_wc_et_stun:GetOverrideAnimation()==ACT_DOTA_DISABLED)
    end)

    -- Restore globals & package.loaded cleanly regardless of pass/fail
    for k in pairs(package.loaded) do package.loaded[k]=nil end
    for k,v in pairs(savedLoaded) do package.loaded[k]=v end
    for _,k in ipairs(clientStrippedKeys) do _G[k]=savedGlobals[k] end

    record(ok and "PASS" or "FAIL","L2_ET_CLIENT_VM_AND_NATURAL_ORDER",ok and "titan_modifiers loads cleanly in strict Client VM with 0 server modules and valid Natural Order callback" or tostring(err))
end

-- ============================================================================
-- ET VISUAL POLISH PART A: Black-Box Behavioral Suite (Tests A - F)
-- ============================================================================
do
    local env = installMockDota()
    local ok, err = pcall(function()
        local ET = require("winter.bosses.elder_titan")
        local F = require("winter.bosses.titan_floor")
        local Run = require("winter.run")
        local cfg = require("winter.bosses.elder_titan_cfg")
        require("winter.arena_cfg").detectFromMap()
        local ts = ET.effectiveCfg(ET.CFG).tileSize or 480
        local center = Vector(0, 0, -128)

        local function sameRgb(a, b)
            return a ~= nil and b ~= nil and a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
        end
        local function assertNotYellow(tint, label)
            assert(tint ~= nil, label .. ": missing brush tint")
            assert(not (tint[1] == 255 and tint[2] == 136 and tint[3] == 68),
                label .. ": legacy flat yellow (255,136,68) is forbidden")
        end
        local function assertAnglesZero(brush, label)
            local p, y, r = brush:GetAbsAngles()
            assert(p == 0 and y == 0 and r == 0 and brush.angles[1] == 0 and brush.angles[2] == 0 and brush.angles[3] == 0,
                string.format("%s: expected angles {0,0,0}, got {%s,%s,%s}", label, tostring(p), tostring(y), tostring(r)))
        end
        local function assertNoEtChasm(m, label)
            assert(not next(m.world.unavailableZones), label .. ": leaked unavailableZones")
            for _, hz in pairs((m.objects and m.objects.hazards) or {}) do
                assert(hz.kind ~= "et_chasm", label .. ": leaked et_chasm hazard " .. tostring(hz.id))
            end
        end
        local function assertAllTilesSolid(st, label)
            local count = 0
            for id, t in pairs(st.tiles) do
                count = count + 1
                assert(t.state == "solid", label .. ": " .. id .. " state=" .. tostring(t.state))
                assert(not t.collapsed, label .. ": " .. id .. " remained collapsed")
                assert(not t.brush.hidden, label .. ": " .. id .. " brush remained hidden")
                assert(t.brush:GetAbsOrigin().z == -168, label .. ": " .. id .. " z=" .. tostring(t.brush:GetAbsOrigin().z))
                assert(t.rise == nil, label .. ": " .. id .. " retained t.rise")
                assert(t.crack == nil, label .. ": " .. id .. " retained t.crack")
                assert(t.chasmFx == nil, label .. ": " .. id .. " retained t.chasmFx")
                assert(t.warnStartedAt == nil, label .. ": " .. id .. " retained t.warnStartedAt")
                assert(not next(t.warnings or {}), label .. ": " .. id .. " retained warnings")
                assert(sameRgb(t.brush.tint, { 255, 255, 255 }), label .. ": " .. id .. " tint not reset")
                assertAnglesZero(t.brush, label .. " " .. id)
            end
            local expectedCount = (2 * (st.cfg.gridHalf or 2) + 1) ^ 2
            assert(count == expectedCount, label .. ": expected " .. expectedCount .. " tiles, got " .. count)
        end
        local function makeEncounter(heroPositions)
            local m = require("winter.encounters.manager").new()
            local team = {}
            for i, pos in ipairs(heroPositions) do
                team[i] = env.makeUnit("npc_dota_hero_sven", pos, DOTA_TEAM_GOODGUYS, true, i)
            end
            m:bind({ arena = { center = center, foes = {}, pending = {}, clear = function() end }, team = team, run = Run, runState = Run.new() })
            ET.init()
            m:start("boss_elder_titan", #heroPositions, env.getTime())
            return m, assert(m.active.etState), team
        end
        local function stepTick(m, st, totalSec)
            local steps = math.max(1, math.floor(totalSec / 0.03 + 0.5))
            for _ = 1, steps do
                env.advanceTime(0.03)
                F.tick(m, st)
                assert(not st.error, st.error)
            end
        end
        local function waitHidden(m, st, t, maxSec)
            local steps = math.ceil((maxSec or (st.cfg.dropTime + 0.2)) / 0.03)
            for _ = 1, steps do
                env.advanceTime(0.03)
                F.tick(m, st)
                if t.brush.hidden then return true end
            end
            return t.brush.hidden == true
        end

        local function tileOff(stObj, ox, oy)
            local c = (stObj.centerIdx == 0) and 0 or math.floor(((stObj.gridMin or 0) + (stObj.gridMax or 7)) * 0.5 + 0.5)
            return assert(stObj.tiles["et_tile_" .. tostring(c + ox) .. "_" .. tostring(c + oy)])
        end
        -- Test A: 3-Stage Warning Progression (solo n=1)
        do
            local m, st = makeEncounter({ Vector(-2*ts, 0, -128) })
            local t = tileOff(st, 1, 0)
            local shakesBefore = #env.screenShakes
            assert(st.cfg.allowBrushTilt == false, "Test A: contract requires allowBrushTilt == false")
            assert(F.warn(t, "stage_a", m) == true)

            -- Stage 1 (~0.20s)
            stepTick(m, st, 0.20)
            assertNotYellow(t.brush.tint, "Test A stage 1")
            assert(sameRgb(t.brush.tint, cfg.warnStage1Color), "Test A stage 1 tint mismatch")
            assertAnglesZero(t.brush, "Test A stage 1")
            local z1 = t.brush:GetAbsOrigin().z
            assert(#env.screenShakes == shakesBefore, "Test A: ScreenShake must NOT fire during stage 1")

            -- Stage 2 (~0.80s total)
            local fxBeforeS2 = env.getParticlesCreated()
            stepTick(m, st, 0.60)
            assertNotYellow(t.brush.tint, "Test A stage 2")
            assert(sameRgb(t.brush.tint, cfg.warnStage2Color), "Test A stage 2 tint mismatch")
            assertAnglesZero(t.brush, "Test A stage 2")
            local z2 = t.brush:GetAbsOrigin().z
            assert(z2 < z1, string.format("Test A: expected z_stage2 < z_stage1 (got %.2f >= %.2f)", z2, z1))
            local s2FxDelta = env.getParticlesCreated() - fxBeforeS2
            assert(s2FxDelta <= cfg.warnMaxDustPulses * 4 + 1, "Test A: stage 2 dust exceeded pulse cap: " .. s2FxDelta)

            -- Stage 3 (~1.35s total)
            stepTick(m, st, 0.55)
            assertNotYellow(t.brush.tint, "Test A stage 3")
            assert(sameRgb(t.brush.tint, cfg.warnStage3Color), "Test A stage 3 tint mismatch")
            assertAnglesZero(t.brush, "Test A stage 3")
            local z3 = t.brush:GetAbsOrigin().z
            assert(z3 < z2, string.format("Test A: expected z_stage3 < z_stage2 (got %.2f >= %.2f)", z3, z2))
            assert(z3 <= -168 - 10, string.format("Test A: expected z_stage3 <= -178, got %.2f", z3))
            assert(#env.screenShakes > shakesBefore, "Test A: expected ScreenShake to fire during stage 3")
            local sh = env.screenShakes[#env.screenShakes]
            assert(sh.amplitude and sh.amplitude > 0 and sh.duration and sh.duration > 0 and sh.radius and sh.radius > 0,
                "Test A: invalid ScreenShake parameters in stage 3")
            assert((sh.center - t.center):Length2D() < 1, "Test A: ScreenShake center must be at warned tile")

            F.cancel(t, "stage_a", m)
            assertAllTilesSolid(st, "Test A cleanup")
            m:abort("test_a")
        end

        -- Test B: Ref-Counting Overlap & Clean Cancel (solo n=1)
        do
            local m, st = makeEncounter({ Vector(-2*ts, 0, -128) })
            local t = tileOff(st, 1, 0)
            local liveBefore = env.countLiveParticles()
            local fxBefore = env.getParticlesCreated()
            assert(F.warn(t, "k1", m) == true)
            local startedAt = t.warnStartedAt
            assert(startedAt ~= nil, "Test B: warnStartedAt must be recorded on first warn")
            assert(t.crack ~= nil and t.state == "warning")
            assert(env.getParticlesCreated() > fxBefore, "Test B: first warn must spawn crack FX")

            stepTick(m, st, 0.60)
            local fxBeforeK2 = env.getParticlesCreated()
            assert(F.warn(t, "k2", m) == true)
            assert(env.getParticlesCreated() == fxBeforeK2, "Test B: overlapping warn must NOT spawn duplicate crack FX")
            assert(t.warnStartedAt == startedAt, "Test B: overlapping warn must NOT reset warnStartedAt")

            F.cancel(t, "k1", m)
            stepTick(m, st, 0.03)
            assert(t.state == "warning" and t.crack ~= nil, "Test B: cancelling k1 must leave warning active for k2")
            assert(t.warnStartedAt == startedAt, "Test B: cancelling k1 must preserve warnStartedAt")
            assert(sameRgb(t.brush.tint, cfg.warnStage2Color), "Test B: tint must remain stage 2 while k2 holds warning")

            F.cancel(t, "k2", m)
            local pos = t.brush:GetAbsOrigin()
            assert(pos.x == t.home.x and pos.y == t.home.y and pos.z == -168, "Test B: final cancel must reset brush to t.home")
            assert(sameRgb(t.brush.tint, { 255, 255, 255 }), "Test B: final cancel must reset tint to (255,255,255)")
            assert(t.crack == nil and t.state == "solid" and t.warnStartedAt == nil, "Test B: final cancel must clear warning state")
            assert(env.countLiveParticles() == liveBefore, "Test B: leaked tracked warning particles after final cancel")
            -- Idempotent extra cancel must not double-release
            F.cancel(t, "k2", m)
            assert(#env.doubleDestroyedParticles == 0, "Test B: double-destroy on repeat cancel")
            m:abort("test_b")
        end

        -- Test C: Collapse + Chasm Mist + Drop From Current Z (solo n=1)
        do
            local m, st = makeEncounter({ Vector(-2*ts, 0, -128) })
            local t = tileOff(st, -1, 0)
            assert(cfg.spawnAbyssMist == true, "Test C: contract freezes spawnAbyssMist == true")
            assert(F.warn(t, "c1", m) == true)
            stepTick(m, st, 1.35)
            local zBeforeDrop = t.brush:GetAbsOrigin().z
            assert(zBeforeDrop < -168, "Test C: expected warned tile to sag below -168 before drop")
            local disableBefore = t.brush.disableCount

            assert(F.drop(m, st, t) == true)
            assert(t.collapsed == true and t.state == "collapsed")
            assert(t.crack == nil and not next(t.warnings or {}), "Test C: drop must clear warning state")
            assert(t.chasmFx ~= nil, "Test C: drop must create t.chasmFx when spawnAbyssMist == true")

            -- First tick must descend from current sagging height, never snapping back up
            stepTick(m, st, 0.03)
            local zFirstDropTick = t.brush:GetAbsOrigin().z
            assert(zFirstDropTick < zBeforeDrop,
                string.format("Test C: drop snapped up instead of falling from %.2f (got %.2f)", zBeforeDrop, zFirstDropTick))

            assert(waitHidden(m, st, t), "Test C: collapsed tile did not become hidden")
            assert(t.brush.disableCount > disableBefore, "Test C: Disable input was not fired on hidden tile")
            assert(t.brush:GetAbsOrigin().z < t.home.z - cfg.dropOffset + 1,
                string.format("Test C: expected z < %.2f, got %.2f", t.home.z - cfg.dropOffset + 1, t.brush:GetAbsOrigin().z))
            assert(F.drop(m, st, t) == false, "Test C: repeat drop on collapsed tile must return false")
            m:abort("test_c")
        end

        -- Test D: Animated Radial Wave Restore + Overshoot + Settle (party n=4)
        do
            local m, st, team = makeEncounter({
                Vector(-2*ts, 0, -128),
                Vector(0, -2*ts, -128),
                Vector(-ts, ts, -128),
                Vector(ts, -ts, -128),
            })
            local tNear = tileOff(st, 0, 0)
            local tFar = tileOff(st, 2, 2)
            assert(F.drop(m, st, tNear) == true and F.drop(m, st, tFar) == true)
            assert(waitHidden(m, st, tNear) and waitHidden(m, st, tFar))
            assert(tNear.chasmFx ~= nil and tFar.chasmFx ~= nil, "Test D: expected chasmFx on collapsed tiles")
            local enableNearBefore = tNear.brush.enableCount
            local enableFarBefore = tFar.brush.enableCount
            local startZ = tNear.home.z - cfg.riseStartOffset

            assert(F.restoreAll(m, st, { animate = true, origin = Vector(0, 0, -128) }) == 2)
            -- Immediate post-restore logical integrity
            assert(F.stats(st).open == 0 and F.getDestructionStats(st).destroyed == 0, "Test D: open must be 0 immediately")
            assert(F.support(st, tNear.center) == true and F.support(st, tFar.center) == true, "Test D: logical support must be instant")
            assert(tNear.chasmFx == nil and tFar.chasmFx == nil, "Test D: chasmFx must be released immediately on restore")
            assertNoEtChasm(m, "Test D immediate")
            assert(tNear.state == "rising" and tFar.state == "rising", "Test D: both tiles must enter rising state")
            assert(not tNear.collapsed and not tFar.collapsed, "Test D: collapsed must be cleared immediately")

            -- Place two heroes directly onto the rising tiles: they must NOT fall or take modifier_wc_et_fall
            team[1]:SetAbsOrigin(tNear.center)
            team[2]:SetAbsOrigin(tFar.center)

            local nearStartTime, farStartTime
            local sawFarHiddenWhileNearRising = false
            local nearMaxZ, farMaxZ = -9999, -9999
            local t0 = env.getTime()
            local totalSteps = math.ceil((cfg.riseMaxDelay + cfg.riseDuration + 0.3) / 0.03)
            local repeatChecked = false
            for _ = 1, totalSteps do
                env.advanceTime(0.03)
                F.tick(m, st)
                local elapsed = env.getTime() - t0
                local zN = tNear.brush:GetAbsOrigin().z
                local zF = tFar.brush:GetAbsOrigin().z
                if not nearStartTime and not tNear.brush.hidden and zN > startZ then
                    nearStartTime = elapsed
                    if not repeatChecked then
                        repeatChecked = true
                        assert(F.restoreAll(m, st, { animate = true, origin = Vector(0, 0, -128) }) == 0,
                            "Test D: repeat animated restoreAll must not reset already rising tiles")
                    end
                end
                if not farStartTime and not tFar.brush.hidden and zF > startZ then
                    farStartTime = elapsed
                end
                if nearStartTime and not farStartTime and tFar.brush.hidden then
                    sawFarHiddenWhileNearRising = true
                end
                if not tNear.brush.hidden and zN > nearMaxZ then nearMaxZ = zN end
                if not tFar.brush.hidden and zF > farMaxZ then farMaxZ = zF end
                for i = 1, 4 do
                    assert(team[i]:IsAlive(), "Test D: hero " .. i .. " died during animated restore")
                    assert(not team[i]:HasModifier("modifier_wc_et_fall"), "Test D: hero " .. i .. " fell during animated restore")
                end
            end

            assert(nearStartTime ~= nil and farStartTime ~= nil, "Test D: both tiles must start rising")
            assert(nearStartTime < farStartTime,
                string.format("Test D: near tile must rise strictly before far tile (near=%.2f far=%.2f)", nearStartTime, farStartTime))
            assert(sawFarHiddenWhileNearRising, "Test D: far tile must stay hidden while waiting for its radial delay")
            assert(tNear.brush.enableCount > enableNearBefore and tFar.brush.enableCount > enableFarBefore,
                "Test D: Enable input must fire when rising starts")
            assert(nearMaxZ > -168 + 5 and farMaxZ > -168 + 5,
                string.format("Test D: expected overshoot > -163 (nearMax=%.2f farMax=%.2f)", nearMaxZ, farMaxZ))
            assertAllTilesSolid(st, "Test D settled")
            assert(F.restoreAll(m, st, { animate = true, origin = Vector(0, 0, -128) }) == 0,
                "Test D: repeat restore on solid field must return 0")
            m:abort("test_d")
        end

        -- Test E: Edge Cases During Rising (solo n=1)
        do
            -- E1: Cycle-2 warn arriving mid-rising must NOT cancel rise and must become warning+crack once settled
            local m, st = makeEncounter({ Vector(-2*ts, 0, -128) })
            local t1 = tileOff(st, -1, 0)
            assert(F.drop(m, st, t1) == true)
            assert(waitHidden(m, st, t1))
            assert(F.restoreAll(m, st, { animate = true, origin = t1.center }) == 1)
            stepTick(m, st, 0.15)
            local zMid = t1.brush:GetAbsOrigin().z
            assert(t1.state == "rising" and t1.rise ~= nil and not t1.brush.hidden and zMid < -250,
                "Test E1: expected tile mid-rising below -250, got " .. tostring(zMid))

            assert(F.warn(t1, "cyc2", m) == true)
            assert(t1.rise ~= nil and t1.state == "rising", "Test E1: warn mid-rising must NOT cancel rise")
            stepTick(m, st, 0.03)
            assert(t1.brush:GetAbsOrigin().z > zMid, "Test E1: tile must continue rising after cycle-2 warn")

            local settleSteps = math.ceil((cfg.riseDuration + 0.3) / 0.03)
            for _ = 1, settleSteps do
                env.advanceTime(0.03)
                F.tick(m, st)
                if t1.rise == nil then break end
            end
            assert(t1.rise == nil, "Test E1: tile must finish rising")
            assert(t1.state == "warning" and t1.crack ~= nil, "Test E1: deferred cycle-2 warning must activate crack after rise")
            F.cancel(t1, "cyc2", m)
            assertAllTilesSolid(st, "Test E1 cleanup")

            -- E2: F.drop arriving mid-rising (~z=-400) cancels t.rise and drops from current Z (no snap to -168)
            local t2 = tileOff(st, 1, 0)
            assert(F.drop(m, st, t2) == true)
            assert(waitHidden(m, st, t2))
            assert(F.restoreAll(m, st, { animate = true, origin = t2.center }) == 1)
            local hitMid = false
            for _ = 1, 30 do
                env.advanceTime(0.03)
                F.tick(m, st)
                if not t2.brush.hidden and t2.brush:GetAbsOrigin().z >= -500 then
                    hitMid = true
                    break
                end
            end
            assert(hitMid, "Test E2: failed to capture tile mid-rising near z=-400")
            local zAtDrop = t2.brush:GetAbsOrigin().z
            assert(t2.state == "rising" and t2.rise ~= nil and zAtDrop <= -250 and zAtDrop >= -600,
                "Test E2: unexpected mid-rise height " .. tostring(zAtDrop))
            assert(F.drop(m, st, t2) == true)
            assert(t2.rise == nil and t2.collapsed == true and t2.state == "collapsed",
                "Test E2: drop mid-rising must cancel t.rise and collapse tile")
            stepTick(m, st, 0.03)
            local zNext = t2.brush:GetAbsOrigin().z
            assert(zNext < zAtDrop,
                string.format("Test E2: drop mid-rising snapped up from %.2f to %.2f", zAtDrop, zNext))
            assert(waitHidden(m, st, t2), "Test E2: re-dropped tile did not finish falling to hidden")
            assert(t2.brush:GetAbsOrigin().z < t2.home.z - cfg.dropOffset + 1)

            -- E3: F.restoreAll({animate=true}) on a mid-collapse tile (not hidden, z < -250) MUST rise from current Z (never teleport to -168!)
            local t3 = tileOff(st, 0, -1)
            assert(F.drop(m, st, t3) == true)
            stepTick(m, st, 0.24)
            local zMidDrop = t3.brush:GetAbsOrigin().z
            assert(t3.collapsed and not t3.brush.hidden and zMidDrop < -250,
                "Test E3: expected mid-collapse tile below -250, got " .. tostring(zMidDrop))
            assert(F.restoreAll(m, st, { animate = true, origin = Vector(0, 2*ts, -128) }) == 2)
            assert(t3.state == "rising" and t3.rise ~= nil, "Test E3: mid-collapse tile must enter rising")
            assert(math.abs(t3.rise.startZ - zMidDrop) < 1e-3 and t3.brush:GetAbsOrigin().z < -250,
                string.format("Test E3: mid-collapse tile teleported on restoreAll (pre=%.2f startZ=%.2f cur=%.2f)",
                    zMidDrop, t3.rise.startZ, t3.brush:GetAbsOrigin().z))
            m:abort("test_e")
        end

        -- Test F: Abort / Restart / Clear / Boss Death Mid-State Zero Leaks (party n=4)
        do
            local function setupMixedStates()
                local m, st = makeEncounter({
                    Vector(-2*ts, 0, -128),
                    Vector(0, -2*ts, -128),
                    Vector(-ts, ts, -128),
                    Vector(ts, -ts, -128),
                })
                local tRise = tileOff(st, 0, 0)
                local tHid = tileOff(st, 2, 2)
                local tDrop = tileOff(st, -1, 0)
                local tWarn = tileOff(st, 1, 0)
                assert(F.drop(m, st, tRise) == true and F.drop(m, st, tHid) == true)
                assert(waitHidden(m, st, tRise) and waitHidden(m, st, tHid))
                assert(F.restoreAll(m, st, { animate = true, origin = Vector(0, 0, -128) }) == 2)
                assert(F.warn(tWarn, "f_warn", m) == true)
                stepTick(m, st, 0.45)
                assert(F.drop(m, st, tDrop) == true)
                stepTick(m, st, 0.15)
                -- Verify all three active lifecycle states exist simultaneously
                assert(tWarn.state == "warning" and tWarn.crack ~= nil, "Test F setup: missing warning tile")
                assert(tDrop.collapsed and not tDrop.brush.hidden and tDrop.chasmFx ~= nil and tDrop.brush:GetAbsOrigin().z < -168, "Test F setup: missing dropping tile")
                assert(tRise.state == "rising" and tRise.rise ~= nil and not tRise.brush.hidden, "Test F setup: missing rising tile")
                return m, st
            end

            -- F1: F.clear(m, st)
            local m1, st1 = setupMixedStates()
            F.clear(m1, st1)
            assertAllTilesSolid(st1, "Test F1 clear")
            assertNoEtChasm(m1, "Test F1 clear")
            m1:abort("test_f1")
            assertNoEtChasm(m1, "Test F1 post-abort")

            -- F2: m:abort() + clean restart
            local m2, st2 = setupMixedStates()
            m2:abort("test_f2_abort")
            assertAllTilesSolid(st2, "Test F2 abort")
            assertNoEtChasm(m2, "Test F2 abort")
            m2:start("boss_elder_titan", 4, env.getTime())
            assertAllTilesSolid(assert(m2.active.etState), "Test F2 restart")
            m2:abort("test_f2_restart_done")

            -- F3: boss death mid-all-states
            local m3, st3 = setupMixedStates()
            st3.boss:ForceKill(false)
            m3:update(env.getTime())
            assert(st3.closed, "Test F3: encounter must close on boss death")
            assertAllTilesSolid(st3, "Test F3 death")
            assertNoEtChasm(m3, "Test F3 death")
            m3:abort("test_f3_death")
        end

        env.assertTitanCleanup()
        assert(#env.doubleDestroyedParticles == 0, "Double particle destroy detected in Part A suite")
    end)
    record(ok and "PASS" or "FAIL", "L2_ET_VISUAL_POLISH_PART_A",
        ok and "3-stage warning, ref-counting, chasm mist, drop-from-current-z, animated radial wave + overshoot, mid-rise edge cases, and zero-leak cleanup passed" or tostring(err))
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
-- SMOKE 7: All Pure-Lua Self-Test Suites (outside Activate() pcall!)
-- ============================================================================
local suites = {
    { mod = "winter.encounters.check_encounters" },
    { mod = "winter.bosses.check_treant" },
    { mod = "winter.bosses.check_ogre_duo" },
    { mod = "winter.check_hero_polish", pre = function() require("winter.bosses.ogre_duo_modifiers") end },
    { mod = "winter.encounters.check_mechanical" },
    { mod = "winter.encounters.check_all_encounters" },
    { mod = "winter.check_ai_systems" },
    { mod = "winter.check_r6_systems" },
    { mod = "winter.check_r7_reworks" },
    { mod = "winter.check_techies_pinball" },
    { mod = "winter.check_earth_spirit_r7" },
    { mod = "winter.check_drow_r7" },
    { mod = "winter.check_drow_vertical_r7" },
    { mod = "winter.check_hero_models_wardrobe" },
    { mod = "winter.check_chen_ta_r7" },
    { mod = "winter.check_sven_r7" },
    { mod = "winter.check_juggernaut_r7" },
    { mod = "winter.check_pudge_r7" },
    { mod = "winter.check_lycan_r7" },
    { mod = "winter.check_io_r7" },
    { mod = "winter.check_brewmaster_r7" },
    { mod = "winter.check_puck_silencer_r7" },
    { mod = "winter.check_primal_beast_r7" },
    { mod = "winter.check_void_lich_r7" },
    { mod = "winter.check_mirror_copies_r7" },
    { mod = "winter.check_bosses_r7" },
    { mod = "winter.check_evacuation_r7" },
    { mod = "winter.check_duels_r7" },
    { mod = "winter.check_economy_npcs_r7" },
    { mod = "winter.check_merchants_npcs_r7" },
    { mod = "winter.check_batrider_r7" },
    { mod = "winter.check_pkg4_assets_r7" },
    { mod = "winter.check_snowflakes_r7" },
    { mod = "winter.check_ui_shop_loan_r7" },
    { mod = "winter.check_pkg4_crosscutting_r7" },
    { mod = "winter.check_pkg5_drow_lich" },
    { mod = "winter.check_pkg5_pudge_lycan" },
    { mod = "winter.check_pkg5_io_brew_bat" },
    { mod = "winter.check_pkg5_sven_bh" },
    { mod = "winter.check_pkg5_et_arena" },
    { mod = "winter.check_pkg5_treant" },
    { mod = "winter.check_pkg5_aa" },
    { mod = "winter.check_pkg5_enigma_bosses" },
    { mod = "winter.check_pkg5_ghost_winged" },
    { mod = "winter.check_pkg5_encounters_lifecycle" },
    { mod = "winter.check_pkg5_greevils" },
    { mod = "winter.check_pkg5_oldyear" },
    { mod = "winter.check_pkg6_et_8spirits" },
    { mod = "winter.check_pkg6_treant_ents" },
    { mod = "winter.check_pkg6_aa_enigma_calling" },
    { mod = "winter.check_pkg6_io_empathy" },
    { mod = "winter.check_pkg6_brewmaster_r" },
    { mod = "winter.check_pkg6_batrider_lasso" },
    { mod = "winter.check_pkg6_bh_wheel" },
    { mod = "winter.check_pkg6_oldyear_kringle" },
    { mod = "winter.check_pkg61_boss_cc_immunity" },
    { mod = "winter.check_pkg9_bosses_b" },
    { mod = "winter.check_pkg9_heroes_hooks" },
    { mod = "winter.check_autotest_bridge" },
    { mod = "winter.check_test_tools" },
    { mod = "winter.check_gifts", pre = function() require("winter.gifts") end },
    { mod = "winter.check_pack" },
}
for _, s in ipairs(suites) do
    local modName = s.mod
    installMockDota()
    local ok, err = pcall(function()
        if s.pre then s.pre() end
        local fn = require(modName)
        if type(fn) == "function" then
            fn()
        elseif type(fn) == "table" and type(fn.run) == "function" then
            fn.run()
        else
            error("self-test module exported neither function nor .run(): " .. tostring(modName))
        end
    end)
    if not ok then
        record("FAIL", "L2_SUITE_" .. modName:gsub("%.", "_"):upper(), tostring(err))
    else
        record("PASS", "L2_SUITE_" .. modName:gsub("%.", "_"):upper(), "Passed in isolated Lua 5.1 / LuaJIT Mock runtime")
    end
end

-- ============================================================================
-- SMOKE 8: Boss Quality Package 1 Permanent Regression Checks
-- (Ogre Duo onStart + leapWindup/frostPush cleanup, Treant live run + vines,
--  AA 6-hit OnAttackLanded + Bone Chill DoT + boss-death vortex cleanup,
--  Enigma BH sound/hold/Malefice VFX, Razor zone Static Link + D/N overlap)
-- ============================================================================
do
    -- 8A: Ogre Duo full onStart + leapWindup death/abort + frost_push waveFx abort
    local env = installMockDota()
    local ok, err = pcall(function()
        local Manager = require("winter.encounters.manager")
        local Arena = require("winter.arena")
        local Combat = require("winter.combat")
        local Run = require("winter.run")
        Arena.center = Vector(0, 0, 128); Arena.foes = {}; Arena.pending = {}; Arena.units = {}
        Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end
        local hero = env.makeUnit("npc_dota_hero_sven", Vector(350, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        local mgr = Manager.new()
        mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hero } })
        require("winter.bosses.ogre_duo").init()
        mgr:start("ogre_duo", 1, env.getTime())
        local w = mgr:getWorldSnapshot(true)
        local b = mgr.bosses:getBoss("ogre_brute")
        local m = mgr.bosses:getBoss("ogre_frostmage")
        assert(b and b.entity and b.patterns and b.patterns["leap_rocks"], "Ogre Brute leap_rocks pattern missing")
        assert(m and m.entity and m.patterns and m.patterns["frost_push"], "Ogre Frostmage frost_push pattern missing")
        -- Verify OgreDuo.onStart completed cleanly (no swallowed error before applySingleShield!)
        assert(b.entity:HasModifier("modifier_wc_ogre_frost_shield"), "OgreDuo.onStart failed before applySingleShield")
        env.resetParticleStats()
        -- Test 1: leapWindup Brute death + abort -> 0 leaked particles
        mgr.bosses:executeAttack("ogre_brute", "leap_rocks", { pos = hero:GetAbsOrigin() }, w, env.getTime())
        assert(env.getParticlesCreated() > 0, "leap_rocks created no telegraph particle")
        b.entity:ForceKill(false)
        for _ = 1, 20 do env.advanceTime(0.1); env.stepModeThinks() end
        -- Test 2: frost_push waveFx mid-flight abort -> 0 leaked particles
        mgr.bosses:executeAttack("ogre_frostmage", "frost_push", { pos = hero:GetAbsOrigin(), target = hero }, w, env.getTime())
        for _ = 1, 14 do env.advanceTime(0.1); env.stepModeThinks() end
        mgr:abort("ogre_pkg1_cleanup_test")
        env.stepModeThinks()
        assert(#env.doubleDestroyedParticles == 0, "Double particle destroy in Ogre Duo cleanup")
        assert(env.countLiveParticles() == 0, "Leaked live particles after Ogre Duo leapWindup+frostPush abort: " .. env.countLiveParticles())
    end)
    record(ok and "PASS" or "FAIL", "L2_BOSS_PKG1_OGRE_LEAP_CLEANUP", ok and "Ogre Duo onStart + leapWindup death + frostPush abort left 0 leaked particles and 0 double-releases" or tostring(err))
end

do
    -- 8B: Treant live Enchanted Phase no-timeout (>35s) + vine telegraph & cleanup
    local env = installMockDota()
    local ok, err = pcall(function()
        local cfg = require("winter.bosses.treant_cfg")
        assert(cfg.enchanted.phaseMaxDuration == nil or cfg.enchanted.phaseMaxDuration <= 0,
            "Treant Enchanted Phase must not expire by timer while trees live (KB §2.4.2)")
        local Manager = require("winter.encounters.manager")
        local Arena = require("winter.arena")
        local Combat = require("winter.combat")
        local Run = require("winter.run")
        Arena.center = Vector(0, 0, 128); Arena.foes = {}; Arena.pending = {}; Arena.units = {}
        Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end
        local hero = env.makeUnit("npc_dota_hero_sven", Vector(300, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        local mgr = Manager.new()
        mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hero } })
        require("winter.bosses.treant").init()
        mgr:start("treant", 1, env.getTime())
        local w = mgr:getWorldSnapshot(true)
        local tb = mgr.bosses:getBoss(cfg.boss.id)
        assert(tb and tb.patterns and tb.patterns["enchant_trees"], "Treant enchant_trees pattern missing")
        env.resetParticleStats()
        mgr.bosses:executeAttack(cfg.boss.id, "enchant_trees", { pos = hero:GetAbsOrigin() }, w, env.getTime())
        -- Advance 32s (> old 26s timeout!) and ensure no runtime crash & cleanup is clean
        for _ = 1, 64 do
            env.advanceTime(0.5)
            env.stepModeThinks()
            mgr:update(env.getTime())
        end
        mgr:abort("treant_pkg1_cleanup_test")
        env.stepModeThinks()
        assert(#env.doubleDestroyedParticles == 0, "Double particle destroy in Treant cleanup")
        assert(env.countLiveParticles() == 0, "Leaked live particles after Treant abort: " .. env.countLiveParticles())
    end)
    record(ok and "PASS" or "FAIL", "L2_BOSS_PKG1_TREANT_SPEC", ok and "Treant live Enchanted Phase (>30s), Ambush/Vine cleanup left 0 leaked particles and 0 double-releases" or tostring(err))
end

do
    -- 8C: AA 6-hit Snowman OnAttackLanded (with negative cases) + Bone Chill non-self-stacking DoT + boss-death cleanup
    local env = installMockDota()
    local ok, err = pcall(function()
        require("wc_bosses_extra")
        local Manager = require("winter.encounters.manager")
        local Arena = require("winter.arena")
        local Combat = require("winter.combat")
        local Run = require("winter.run")
        Arena.center = Vector(0, 0, 128); Arena.foes = {}; Arena.pending = {}; Arena.units = {}
        Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end
        local hero = env.makeUnit("npc_dota_hero_sven", Vector(220, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        local allyMob = env.makeUnit("npc_winter_aa_boss", Vector(100, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
        local otherUnit = env.makeUnit("npc_dota_hero_lycan", Vector(500, 0, 128), DOTA_TEAM_GOODGUYS, true, 1)
        local mgr = Manager.new()
        mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hero } })
        local AA = require("winter.bosses.ancient_apparition")
        AA.init()
        mgr:start("boss_ancient_apparition", 1, env.getTime())
        local st = mgr.active.aaState
        env.resetParticleStats()
        AA.spawnSnowmanVortex(mgr, st, Vector(200, 100, 128))
        local rec = st.snowmen and st.snowmen[#st.snowmen]
        assert(rec and rec.unit, "Snowman did not spawn")
        local sm = rec.unit
        assert(sm:HasModifier("modifier_wc_aa_snowman_hits"), "Snowman missing modifier_wc_aa_snowman_hits")
        assert(modifier_wc_aa_snowman_hits.GetAbsoluteNoDamagePhysical() == 1, "Snowman must block normal physical damage")
        assert(modifier_wc_aa_snowman_hits.GetAbsoluteNoDamageMagical() == 1, "Snowman must block normal magical damage")
        assert(modifier_wc_aa_snowman_hits.GetAbsoluteNoDamagePure() == 1, "Snowman must block normal pure damage")
        -- Exercise real OnAttackLanded with negative cases first (wrong target, same-team attacker)
        local hitMod = setmetatable({ GetParent = function() return sm end }, { __index = modifier_wc_aa_snowman_hits })
        hitMod:OnAttackLanded({ target = otherUnit, attacker = hero })
        hitMod:OnAttackLanded({ target = sm, attacker = allyMob })
        assert(sm:GetHealth() == 6 and sm:IsAlive(), "Snowman took damage from wrong target or same-team attacker!")
        for hit = 1, 5 do
            hitMod:OnAttackLanded({ target = sm, attacker = hero })
            assert(sm:IsAlive(), "Snowman died prematurely on hit " .. hit .. "/6")
        end
        hitMod:OnAttackLanded({ target = sm, attacker = hero })
        assert(not sm:IsAlive(), "Snowman survived 6th segmented hit via OnAttackLanded")
        -- Exercise Bone Chill periodic DoT: deals damage, does NOT self-stack, safe when caster is dead/null
        local bcMod = setmetatable({
            _stacks = 5,
            dpsPerStack = 3,
            GetParent = function() return hero end,
            GetCaster = function() return st.boss end,
            GetStackCount = function(self) return self._stacks end,
            Destroy = function() end,
        }, { __index = modifier_wc_bone_chill })
        local dmgBefore = #env.damageEvents
        bcMod:OnIntervalThink()
        assert(#env.damageEvents == dmgBefore + 1, "Bone Chill OnIntervalThink did not deal periodic DoT")
        assert(bcMod:GetStackCount() == 5, "Bone Chill DoT self-stacked!")
        -- Spawn another snowman, then kill AA boss -> onTick must clean up snowman vortex particles
        AA.spawnSnowmanVortex(mgr, st, Vector(300, 100, 128))
        st.boss:ForceKill(false)
        env.advanceTime(0.2); mgr:update(env.getTime())
        -- Also test dead caster safety in Bone Chill OnIntervalThink
        bcMod:OnIntervalThink()
        mgr:abort("aa_6hit_test")
        assert(#env.doubleDestroyedParticles == 0, "Double particle destroy in AA test")
        assert(env.countLiveParticles() == 0, "Leaked AA particles after boss death + abort: " .. env.countLiveParticles())
    end)
    record(ok and "PASS" or "FAIL", "L2_BOSS_PKG1_AA_SNOWMAN_6HITS", ok and "AA 6-hit OnAttackLanded (with negative cases), Bone Chill DoT, and boss-death cleanup passed" or tostring(err))
end

do
    -- 8D: Enigma Black Hole looping sound stop + hold modifier + Malefice VFX + 0 leaked particles
    local env = installMockDota()
    local ok, err = pcall(function()
        local Manager = require("winter.encounters.manager")
        local Arena = require("winter.arena")
        local Combat = require("winter.combat")
        local Run = require("winter.run")
        Arena.center = Vector(0, 0, 128); Arena.foes = {}; Arena.pending = {}; Arena.units = {}
        Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end
        local hero = env.makeUnit("npc_dota_hero_sven", Vector(120, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        local mgr = Manager.new()
        mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hero } })
        local Enigma = require("winter.bosses.enigma")
        Enigma.init()
        mgr:start("boss_enigma", 1, env.getTime())
        local st = mgr.active.enigmaState
        env.resetParticleStats()
        Enigma.castMaleficeProjectile(mgr, st, hero)
        assert(env.getParticlesCreated() > 0, "Enigma Malefice projectile created 0 particles")
        Enigma.castMovingBlackHole(mgr, st, Vector(0, 0, 128), Vector(200, 0, 128))
        for _ = 1, 25 do env.advanceTime(0.1) end
        assert(hero:HasModifier("modifier_wc_enigma_blackhole_pull"), "Hero inside Moving Black Hole did not receive hold/disable modifier")
        mgr:abort("enigma_cleanup_test")
        assert(env.hasStoppedSound(Enigma.ASSETS.soundHole), "Enigma Black Hole looping sound was NOT stopped on cleanup")
        assert(#env.doubleDestroyedParticles == 0, "Double particle destroy in Enigma test")
        assert(env.countLiveParticles() == 0, "Leaked Enigma particles after abort: " .. env.countLiveParticles())
    end)
    record(ok and "PASS" or "FAIL", "L2_BOSS_PKG1_ENIGMA_BH_AND_MALEFICE", ok and "Enigma Malefice VFX, Black Hole hold modifier, sound stop, and 0 leaked particles passed" or tostring(err))
end

do
    -- 8E: Razor zone-gated Static Link (rejects center arena!) + ON_ATTACK_LANDED D/N chain + multi-zone overlap + cleanup
    local env = installMockDota()
    local ok, err = pcall(function()
        require("wc_bosses_extra")
        local Manager = require("winter.encounters.manager")
        local Arena = require("winter.arena")
        local Combat = require("winter.combat")
        local Run = require("winter.run")
        Arena.center = Vector(0, 0, 128); Arena.foes = {}; Arena.pending = {}; Arena.units = {}
        Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end
        local heroFar = env.makeUnit("npc_dota_hero_sven", Vector(0, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        local mgr = Manager.new()
        mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = heroFar } })
        local Razor = require("winter.bosses.razor")
        Razor.init()
        assert(Razor.computeChainDamage(200, 8) == 25, "D/N chain damage expected 25 for 200/8")
        assert(Razor.computeChainDamage(200, 0) == 0, "D/N chain damage expected 0 for N=0")
        mgr:start("boss_razor", 1, env.getTime())
        local st = mgr.active.razorState
        assert(#(st.generators or {}) == 8, "Expected 8 perimeter generators")
        -- Hero at center (outside all generator zones) -> Static Link MUST reject and chained attack deals 0
        local linkRejected = Razor.castStaticLink(mgr, st, heroFar)
        assert(not linkRejected, "Razor Static Link should reject target in center arena outside all generator zones")
        local dmgBefore = #env.damageEvents
        Razor.fireChainedAttack(mgr, st, heroFar)
        assert(#env.damageEvents == dmgBefore, "Razor chained attack fired on hero outside all generator zones!")
        -- Move hero to midpoint between generator 1 and generator 2 (overlapping zone test if adjacent zones overlap!)
        local g1, g2 = st.generators[1], st.generators[2]
        local mid = Vector((g1:GetAbsOrigin().x + g2:GetAbsOrigin().x) * 0.5, (g1:GetAbsOrigin().y + g2:GetAbsOrigin().y) * 0.5, 128)
        heroFar:SetAbsOrigin(mid)
        local inZones = 0
        for _, g in ipairs(st.generators) do
            if (g:GetAbsOrigin() - mid):Length2D() <= Razor.CFG.generatorZoneRadius then inZones = inZones + 1 end
        end
        assert(inZones >= 1, "Midpoint should be inside at least 1 generator zone")
        Razor.fireChainedAttack(mgr, st, heroFar)
        assert(#env.damageEvents - dmgBefore == inZones,
            string.format("Expected %d chained hits (one per covering zone), got %d", inZones, #env.damageEvents - dmgBefore))
        -- Now Static Link on hero inside generator zone MUST succeed & mark generator untargetable
        local linkOk = Razor.castStaticLink(mgr, st, heroFar)
        assert(linkOk, "Razor Static Link failed for hero inside generator zone")
        local anyChan = false
        for _, g in ipairs(st.generators) do
            if g:HasModifier("modifier_wc_razor_gen_channeling") then anyChan = true end
        end
        assert(anyChan, "No Razor generator received modifier_wc_razor_gen_channeling on Static Link")
        mgr:abort("razor_cleanup_test")
        assert(env.hasStoppedSound(Razor.ASSETS.soundLink), "Razor Static Link sound was NOT stopped on cleanup")
        for _, g in ipairs(st.generators) do
            assert(not g:HasModifier("modifier_wc_razor_gen_channeling"), "Generator channeling modifier leaked after cleanup")
        end
        assert(#env.doubleDestroyedParticles == 0, "Double particle destroy in Razor test")
        assert(env.countLiveParticles() == 0, "Leaked Razor particles after abort: " .. env.countLiveParticles())
    end)
    record(ok and "PASS" or "FAIL", "L2_BOSS_PKG1_RAZOR_NETWORK", ok and "Razor zone-gated Static Link, D/N overlap chain, and full sound/particle/modifier cleanup passed" or tostring(err))
end

-- ============================================================================
-- SMOKE 9: Playtest Package 2 Independent QA (ET Cosmetics Pilot & Cross-Hero Black-Box)
-- ============================================================================
do
    -- 9A: L2_PKG2_ET_COSMETICS_PILOT
    local env = installMockDota()
    local ok, err = pcall(function()
        local npcUnitsPath = addonRoot .. "/scripts/npc/npc_units_custom.txt"
        local fh = assert(io.open(npcUnitsPath, "rb"), "Missing npc_units_custom.txt at " .. npcUnitsPath)
        local rawUnits = fh:read("*a")
        fh:close()

        -- Helper: extract raw brace-balanced KV block for a unit name (ignores // line comments)
        local function extractRawBlock(text, blockKey)
            local needle = '"' .. blockKey .. '"'
            local searchFrom = 1
            while true do
                local s, e = text:find(needle, searchFrom, true)
                if not s then return nil end
                local lineStart = text:sub(1, s):match(".*\n()") or 1
                local prefix = text:sub(lineStart, s - 1)
                if not prefix:find("//", 1, true) then
                    local openBrace = text:find("{", e + 1, true)
                    if openBrace then
                        local between = text:sub(e + 1, openBrace - 1)
                        if between:match("^[%s]*$") then
                            local depth = 0
                            local i, n = openBrace, #text
                            while i <= n do
                                local ch = text:sub(i, i)
                                if ch == "/" and text:sub(i + 1, i + 1) == "/" then
                                    local nl = text:find("\n", i, true)
                                    i = nl and (nl + 1) or (n + 1)
                                elseif ch == '"' then
                                    i = i + 1
                                    while i <= n do
                                        local c = text:sub(i, i)
                                        if c == "\\" then i = i + 2
                                        elseif c == '"' then i = i + 1; break
                                        else i = i + 1 end
                                    end
                                elseif ch == "{" then
                                    depth = depth + 1
                                    i = i + 1
                                elseif ch == "}" then
                                    depth = depth - 1
                                    if depth == 0 then
                                        return text:sub(openBrace, i), text:find(needle, i + 1, true) ~= nil
                                    end
                                    i = i + 1
                                else
                                    i = i + 1
                                end
                            end
                        end
                    end
                end
                searchFrom = e + 1
            end
        end

        local nativeWearableRoster = {
            npc_winter_elder_titan_boss = {
                itemDefs = { 26892, 26893, 26894, 26896, 26897 },
                excluded = { [26895] = true, [26924] = true },
            },
            npc_winter_old_year = {
                itemDefs = { 24202, 24229, 24230, 24231, 24282, 24300 },
                excluded = { [24317] = true },
            },
            npc_winter_treant_boss = {
                itemDefs = { 12855, 12856, 12857, 12858 },
                excluded = { [21185] = true },
            },
            npc_winter_aa_boss = {
                itemDefs = { 30378, 30379, 30380, 30381 },
                excluded = { [21237] = true },
            },
            npc_winter_jakiro_boss = {
                itemDefs = { 25720, 25721, 25722, 25723 },
                excluded = { [25719] = true },
            },
            npc_winter_razor_boss = {
                itemDefs = { 12810, 12811, 12812, 12813, 12814 },
                excluded = {},
            },
            npc_winter_blood = {
                itemDefs = { 22806, 22807, 22808, 22809, 22810, 22811, 22812 },
                excluded = {},
            },
            npc_winter_prophet = {
                itemDefs = { 9657, 9658, 9685, 9686, 9687 },
                excluded = {},
            },
            npc_winter_clockwerk = {
                itemDefs = { 231, 446, 484, 485 },
                excluded = { [724] = true, [8635] = true },
            },
            npc_winter_tinker = {
                itemDefs = { 367, 463, 464, 465, 466, 467 },
                excluded = { [515] = true, [618] = true },
            },
            npc_winter_ursa = {
                itemDefs = { 85, 86, 87, 88 },
                excluded = { [584] = true },
            },
            npc_winter_hoodwink = {
                itemDefs = { 749, 750, 751, 752 },
                excluded = {},
            },
            npc_winter_meepo = {
                itemDefs = { 104, 296, 297, 298, 299, 300 },
                excluded = { [734] = true },
            },
            npc_winter_tiny = {
                itemDefs = { 497 },
                excluded = { [493] = true, [494] = true, [495] = true, [496] = true },
            },
            npc_winter_npc_master = {
                itemDefs = { 367, 463, 464, 465, 466, 467 },
                excluded = { [515] = true, [618] = true },
            },
            npc_winter_npc_oracle = {
                itemDefs = { 546, 547, 548, 549 },
                excluded = {},
            },
            npc_winter_npc_timber = {
                itemDefs = { 386, 388, 389, 390, 400, 401, 402 },
                excluded = {},
            },
            npc_winter_npc_ogre_magi = {
                itemDefs = { 105, 133, 134, 135, 136 },
                excluded = {},
            },
            npc_winter_npc_phoenix = {
                itemDefs = { 592, 626 },
                excluded = {},
            },
        }
        local globalOwnedIds = {}
        local globalExcludedIds = {}
        for ownerName, spec in pairs(nativeWearableRoster) do
            for _, id in ipairs(spec.itemDefs) do
                globalOwnedIds[id] = ownerName
            end
            for exId in pairs(spec.excluded) do
                globalExcludedIds[exId] = true
            end
        end

        -- Verify parsed KV structure for all 14 native-wearable bosses / Old Year / captains / modular enemies
        local units = parseKVFile(npcUnitsPath)
        for unitName, spec in pairs(nativeWearableRoster) do
            local def = assert(type(units[unitName]) == "table" and units[unitName],
                unitName .. " missing in npc_units_custom.txt")
            assert(def.DisableWearables == nil,
                unitName .. " must NOT set DisableWearables (found " .. tostring(def.DisableWearables) .. ")")
            assert(type(def.Creature) == "table" and type(def.Creature.AttachWearables) == "table",
                unitName .. " missing Creature.AttachWearables block")

            local foundIds = {}
            for k, entry in pairs(def.Creature.AttachWearables) do
                assert(type(entry) == "table", unitName .. " AttachWearables entry '" .. tostring(k) .. "' must be a table")
                local idNum = tonumber(entry.ItemDef)
                assert(idNum ~= nil, unitName .. " AttachWearables entry '" .. tostring(k) .. "' missing numeric ItemDef")
                assert(not spec.excluded[idNum], "Excluded bundle/invalid ItemDef present in " .. unitName .. " AttachWearables: " .. tostring(idNum))
                foundIds[#foundIds + 1] = idNum
            end
            table.sort(foundIds)
            assert(#foundIds == #spec.itemDefs,
                string.format("Expected exact %d ItemDefs in %s AttachWearables, got %d", #spec.itemDefs, unitName, #foundIds))
            for i, id in ipairs(spec.itemDefs) do
                assert(foundIds[i] == id,
                    string.format("%s AttachWearables ItemDef mismatch at index %d: expected %d, got %d", unitName, i, id, foundIds[i]))
            end

            local uRaw, uDup = extractRawBlock(rawUnits, unitName)
            assert(uRaw ~= nil, "Failed to extract raw KV block for " .. unitName)
            assert(not uDup, "Duplicate " .. unitName .. " key detected in raw KV")
            assert(not uRaw:find('"DisableWearables"', 1, true), "Raw " .. unitName .. " block must not contain DisableWearables")
            for exId in pairs(spec.excluded) do
                assert(not uRaw:find('"' .. tostring(exId) .. '"', 1, true),
                    "Excluded ID " .. tostring(exId) .. " found in raw " .. unitName .. " block")
            end
        end

        -- Scope guard: NO unit outside the 14 approved native-wearable bosses/Old Year/captains/modular enemies has AttachWearables or excluded bundle IDs
        local sawSpirit = false
        for unitName, def in pairs(units) do
            if type(def) == "table" and nativeWearableRoster[unitName] == nil then
                if unitName == "npc_winter_et_spirit" then sawSpirit = true end
                local hasAttach = (def.AttachWearables ~= nil)
                    or (type(def.Creature) == "table" and def.Creature.AttachWearables ~= nil)
                assert(not hasAttach, "Unexpected unit with AttachWearables outside approved 14-unit rollout: '" .. tostring(unitName) .. "'")
                local unitRaw = extractRawBlock(rawUnits, unitName)
                if unitRaw then
                    assert(not unitRaw:find('"AttachWearables"', 1, true),
                        "Unexpected AttachWearables in raw KV for '" .. tostring(unitName) .. "'")
                    for id, ownerName in pairs(globalOwnedIds) do
                        assert(not unitRaw:find('"ItemDef"%s+"' .. tostring(id) .. '"'),
                            "Unit '" .. tostring(unitName) .. "' references " .. ownerName .. " ItemDef " .. tostring(id))
                    end
                    for exId in pairs(globalExcludedIds) do
                        assert(not unitRaw:find('"ItemDef"%s+"' .. tostring(exId) .. '"'),
                            "Unit '" .. tostring(unitName) .. "' references excluded bundle ID " .. tostring(exId))
                    end
                end
            end
        end
        assert(sawSpirit, "npc_winter_et_spirit missing from npc_units_custom.txt")
        assert(units.npc_winter_et_spirit.Creature == nil, "npc_winter_et_spirit must not have Creature block")

        -- Iteration-1 portrait guard: scripts/npc/portraits.txt must NOT exist yet
        local portraitsPath = addonRoot .. "/scripts/npc/portraits.txt"
        local pfh = io.open(portraitsPath, "rb")
        if pfh then
            pfh:close()
            error("Iteration-1 portrait guard violated: portraits.txt must not exist yet at " .. portraitsPath)
        end

        -- Expected 5 Frostivus 2018 Forgemaster .vmdl paths
        local expectedGearModels = {}
        local expectedGearSet = {}
        for _, slot in ipairs({ "weapon", "back", "arm", "head", "shoulder" }) do
            local item = "frostivus_2018forgemaster_" .. slot
            local path = "models/items/elder_titan/" .. item .. "/" .. item .. ".vmdl"
            expectedGearModels[#expectedGearModels + 1] = path
            expectedGearSet[path] = true
        end

        -- Behavioral runtime check
        local ET = require("winter.bosses.elder_titan")
        require("winter.arena_cfg").detectFromMap()
        local Manager = require("winter.encounters.manager")
        local Run = require("winter.run")
        local center = Vector(0, 0, -128)
        local function makeEtMgr()
            local mgr = Manager.new()
            local hero = env.makeUnit("npc_dota_hero_sven", Vector(-960, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
            mgr:bind({ arena = { center = center, foes = {}, pending = {}, clear = function() end }, team = { [0] = hero }, run = Run, runState = Run.new() })
            return mgr
        end
        local function countTempTag(mgr, tag)
            local c = 0
            for _, rec in ipairs(mgr.tempEntities or {}) do
                if rec.tag == tag then c = c + 1 end
            end
            return c
        end

        -- Default mode: useNativeWearables == true -> 0 prop_dynamic et_equipment spawned
        assert(ET.CFG.useNativeWearables == true,
            "Expected default ET.CFG.useNativeWearables == true, got " .. tostring(ET.CFG.useNativeWearables))
        ET.init()
        local mgr1 = makeEtMgr()
        mgr1:start("boss_elder_titan", 1, env.getTime())
        assert(#env.spawnedProps == 0,
            "Expected 0 prop_dynamic spawned with useNativeWearables=true, got " .. tostring(#env.spawnedProps))
        assert(countTempTag(mgr1, "et_equipment") == 0,
            "Expected 0 tempEntities tagged 'et_equipment' with useNativeWearables=true")
        mgr1:abort("et_cosmetics_native_test")
        env.assertTitanCleanup()
        assert(env.countLiveParticles() == 0, "Leaked particles after native-wearables ET abort")

        -- Rollback mode: temporarily set ET.CFG.useNativeWearables = false (always restored!)
        local origUseNative = ET.CFG.useNativeWearables
        local rbOk, rbErr = pcall(function()
            ET.CFG.useNativeWearables = false
            local mgr2 = makeEtMgr()
            mgr2:start("boss_elder_titan", 1, env.getTime())
            assert(#env.spawnedProps == 5,
                "Expected 5 prop_dynamic spawned with useNativeWearables=false, got " .. tostring(#env.spawnedProps))
            assert(countTempTag(mgr2, "et_equipment") == 5,
                "Expected 5 tempEntities tagged 'et_equipment' with useNativeWearables=false")
            local seenModels = {}
            for _, rec in ipairs(env.spawnedProps) do
                assert(expectedGearSet[rec.model], "Unexpected ET prop_dynamic model: " .. tostring(rec.model))
                assert(not seenModels[rec.model], "Duplicate ET prop_dynamic model: " .. tostring(rec.model))
                seenModels[rec.model] = true
                assert(not rec.ent:IsNull(), "ET equipment prop_dynamic unexpectedly null before abort")
            end
            mgr2:abort("et_cosmetics_rollback_test")
            assert(#mgr2.tempEntities == 0, "tempEntities not cleared after ET rollback abort")
            for _, rec in ipairs(env.spawnedProps) do
                assert(rec.ent:IsNull(), "ET equipment prop_dynamic leaked after abort: " .. tostring(rec.model))
            end
            env.assertTitanCleanup()
            assert(env.countLiveParticles() == 0, "Leaked particles after rollback ET abort")
        end)
        ET.CFG.useNativeWearables = origUseNative
        if not rbOk then error("Rollback test failed: " .. tostring(rbErr), 0) end
        assert(ET.CFG.useNativeWearables == true, "ET.CFG.useNativeWearables was not restored to true")

        -- Verify ET.precache(ctx) precaches all 5 Forgemaster .vmdl model paths
        local origPrecache = PrecacheResource
        local precachedModels = {}
        local pcOk, pcErr = pcall(function()
            PrecacheResource = function(resType, path, _)
                if resType == "model" then precachedModels[path] = true end
            end
            ET.precache({})
        end)
        PrecacheResource = origPrecache
        if not pcOk then error("ET.precache failed: " .. tostring(pcErr), 0) end
        for _, path in ipairs(expectedGearModels) do
            assert(precachedModels[path], "ET.precache did not precache gear model: " .. path)
        end

        -- Verify old_year.lua defaults to native AttachWearables mode (zero duplicate prop_dynamic wearables)
        local OldYear = require("winter.old_year")
        assert(OldYear.CFG.cosmetics.useNativeWearables == true,
            "Expected default OldYear.CFG.cosmetics.useNativeWearables == true")
        assert(OldYear.CFG.cosmetics.attachMode == "native_attach_wearables",
            "Expected default OldYear.CFG.cosmetics.attachMode == 'native_attach_wearables'")
        OldYear.reset()
        local oyPropsBefore = #env.spawnedProps
        local oyUnit, oyThrone = OldYear.ensureSpawned({ x = 0, y = 0, z = 0 })
        assert(oyUnit ~= nil and oyThrone ~= nil, "OldYear.ensureSpawned failed in smoke test")
        assert(#OldYear.getWearables() == 0,
            "Expected 0 duplicate prop_dynamic wearables on OldYear in native mode, got " .. tostring(#OldYear.getWearables()))
        for i = oyPropsBefore + 1, #env.spawnedProps do
            local rec = env.spawnedProps[i]
            assert(rec.model ~= nil and not rec.model:find("frostivus_wraith_king", 1, true),
                "Duplicate King Kringle prop_dynamic spawned on OldYear in native mode: " .. tostring(rec.model))
        end
        OldYear.reset()
    end)
    record(ok and "PASS" or "FAIL", "L2_PKG2_ET_COSMETICS_PILOT",
        ok and "All 8 native-wearable bosses/Old Year/captains KV non-bundle ItemDefs verified, zero duplicate prop_dynamic on OldYear/ET, ET rollback(5 props + abort cleanup), and 5 precached gear .vmdls passed" or tostring(err))
end

do
    -- 9A2: L2_W2_WARDROBE_MODELS (dota_item_wearable portrait upgrade, strip ownership guard, prop_dynamic fallback, 6 hero-rig enemies, mirror/duel equip & clear)
    local ok, err = pcall(function()
        local savedSpawn = SpawnEntityFromTableSynchronous
        local savedPrecacheModel = PrecacheModel
        local savedEntities = Entities
        local savedRemove = UTIL_Remove
        local savedCreate = CreateUnitByName
        local savedTrace = package.loaded["winter.trace"]
        local savedWardrobe = package.loaded["winter.wardrobe"]
        local created = {}
        local precached = {}
        local rejectWearableClass = false

        local testOk, testErr = pcall(function()
            package.loaded["winter.trace"] = { event = function() end, log = function() end }
            package.loaded["winter.wardrobe"] = nil
            local nextIdx = 9000
            local function makeMockUnit(unitName)
                nextIdx = nextIdx + 1
                local u = {
                    _unitName = unitName,
                    _null = false,
                    _lvl = 1,
                    _pos = Vector(0, 0, 0),
                    _model = "models/items/" .. unitName .. ".vmdl",
                    _idx = nextIdx,
                    IsNull = function(s) return s._null end,
                    IsAlive = function(s) return not s._null end,
                    GetUnitName = function(s) return s._unitName end,
                    GetAbsOrigin = function(s) return s._pos end,
                    GetModelName = function(s) return s._model end,
                    SetOriginalModel = function(s, m) s._origModel = m end,
                    SetModel = function(s, m) s._model = m end,
                    FindAllModifiers = function() return {} end,
                    HasModifier = function() return false end,
                    GetModifierStackCount = function() return 0 end,
                    FirstMoveChild = function() return nil end,
                    SetControllableByPlayer = function() end,
                    GetLevel = function(s) return s._lvl end,
                    HeroLevelUp = function(s) s._lvl = s._lvl + 1 end,
                    FindAbilityByName = function() return nil end,
                    GetMaxHealth = function() return 1000 end,
                    SetHealth = function() end,
                    GetMaxMana = function() return 500 end,
                    SetMana = function() end,
                    entindex = function(s) return s._idx end,
                }
                return u
            end
            CreateUnitByName = function(unitName) return makeMockUnit(unitName) end
            local function makePiece(cls, kv)
                nextIdx = nextIdx + 1
                local p = {
                    _cls = cls,
                    _model = kv and kv.model or "",
                    _null = false,
                    _idx = nextIdx,
                    _owner = nil,
                    _followParent = nil,
                    _followBoneMerge = nil,
                    _effects = 0,
                    IsNull = function(s) return s._null end,
                    GetClassname = function(s) return s._cls end,
                    GetModelName = function(s) return s._model end,
                    entindex = function(s) return s._idx end,
                    GetMoveParent = function(s) return s._followParent end,
                    GetOwnerEntity = function(s) return s._owner end,
                    SetOwner = function(s, o) s._owner = o end,
                    FollowEntity = function(s, par, bm) s._followParent = par; s._followBoneMerge = bm end,
                    AddEffects = function(s, f) s._effects = f end,
                    RemoveEffects = function(s) s._effects = 0 end,
                    NextMovePeer = function(s) return s._peer end,
                }
                return p
            end

            local foreignRemoved = false
            UTIL_Remove = function(e)
                if e then
                    e._null = true
                    if e._foreign then foreignRemoved = true end
                end
            end
            SpawnEntityFromTableSynchronous = function(cls, kv)
                if rejectWearableClass and cls == "dota_item_wearable" then
                    error("mock rejects dota_item_wearable")
                end
                local p = makePiece(cls, kv)
                created[#created + 1] = p
                return p
            end
            PrecacheModel = function(m) precached[m] = true end
            local foreign = makePiece("dota_item_wearable", { model = "models/foreign.vmdl" })
            foreign._foreign = true
            local hero = makeMockUnit("npc_dota_hero_sven")
            foreign._owner = hero
            foreign._followParent = hero
            Entities = {
                FindAllByClassname = function(cls)
                    local list = {}
                    if cls == "dota_item_wearable" then
                        list[#list + 1] = foreign
                        for _, p in ipairs(created) do
                            if p._cls == cls and not p._null then list[#list + 1] = p end
                        end
                    end
                    return list
                end,
            }
            local heroOrigFirst = hero.FirstMoveChild
            hero.FirstMoveChild = function(s)
                local chain = { foreign }
                for _, p in ipairs(s.wcOutfit or {}) do
                    if not p._null then chain[#chain + 1] = p end
                end
                for i = 1, #chain - 1 do chain[i]._peer = chain[i + 1] end
                chain[#chain]._peer = nil
                return chain[1]
            end

            local W = require("winter.wardrobe")
            W.precache({})
            local expectedEnemyCounts = {
                npc_winter_clockwerk = 4,
                npc_winter_tinker = 6,
                npc_winter_ursa = 4,
                npc_winter_hoodwink = 4,
                npc_winter_meepo = 6,
                npc_winter_tiny = 1,
            }
            assert(precached["models/heroes/rattletrap/rattletrap_head.vmdl"], "Missing precache for clockwerk head")
            assert(precached["models/heroes/tinker/tinker_shoulders.vmdl"], "Missing precache for tinker shoulders")
            assert(precached["models/heroes/ursa/helmet.vmdl"], "Missing precache for ursa helmet")
            assert(precached["models/heroes/hoodwink/hoodwink_crossbow.vmdl"], "Missing precache for hoodwink crossbow")
            assert(precached["models/heroes/meepo/meepo_weapon.vmdl"], "Missing precache for meepo weapon")
            assert(precached["models/heroes/tiny/tiny_tree/tiny_tree.vmdl"], "Missing precache for tiny_tree")

            -- 1. Playable heroes MUST preserve native Valve wearables (0 strip/UTIL_Remove, 0 bare wcOutfit replacement)
            W.equip(hero, "sven")
            assert(not foreignRemoved, "W.equip must NEVER strip native Valve wearables from playable heroes")
            assert(hero.wcOutfit == nil, "W.equip must preserve native Valve wearables on playable heroes instead of spawning bare wcOutfit")
            -- Re-equip still leaves native wearables intact
            hero.wcScan = 0
            W.equip(hero, "sven")
            assert(not foreignRemoved and not foreign:IsNull(), "Re-equip must never delete native Valve wearables")
            W.clear(hero)
            assert(not foreign:IsNull(), "W.clear must never delete native Valve wearables")
            hero.FirstMoveChild = heroOrigFirst

            -- 2. Fallback to prop_dynamic if engine/mock rejects dota_item_wearable (tested on non-hero equipUnit)
            rejectWearableClass = true
            local mobFb = makeMockUnit("npc_winter_ursa")
            local nFb = W.equipUnit(mobFb)
            assert(nFb == 4 and mobFb.wcOutfit and #mobFb.wcOutfit == 4, "Fallback equipUnit must spawn 4 Ursa parts")
            for _, p in ipairs(mobFb.wcOutfit) do
                assert(p._cls == "prop_dynamic", "Expected prop_dynamic fallback, got " .. tostring(p._cls))
                assert(p._wcOwnedWearable == true)
            end
            W.clear(mobFb)
            rejectWearableClass = false

            -- 3. All 6 modular hero-rig normal enemies via W.equipUnit
            for unitName, expCount in pairs(expectedEnemyCounts) do
                local mob = makeMockUnit(unitName)
                local n = W.equipUnit(mob)
                assert(n == expCount, string.format("equipUnit(%s) expected %d parts, got %d", unitName, expCount, n))
                assert(mob.wcOutfit and #mob.wcOutfit == expCount)
                W.clear(mob)
                for _, p in ipairs(created) do
                    if p._followParent == mob then
                        assert(p:IsNull(), "Enemy wearable leaked after W.clear: " .. tostring(unitName))
                    end
                end
            end

            -- 4. Mirror copy spawns preserving native Valve wearables (no destructive Wardrobe.equip strip)
            local Mirror = require("winter.ai.mirror_copies")
            local copy = Mirror.spawnCopyEntity({ unitName = "npc_dota_hero_sven", level = 5, abilities = {}, items = {} }, Vector(0, 0, 0))
            assert(copy and copy.wcOutfit == nil, "Mirror.spawnCopyEntity must preserve native Valve wearables without bare wcOutfit")
            W.clear(copy)
        end)

        SpawnEntityFromTableSynchronous = savedSpawn
        PrecacheModel = savedPrecacheModel
        Entities = savedEntities
        UTIL_Remove = savedRemove
        CreateUnitByName = savedCreate
        package.loaded["winter.trace"] = savedTrace
        package.loaded["winter.wardrobe"] = savedWardrobe
        if not testOk then error(testErr, 0) end
    end)
    record(ok and "PASS" or "FAIL", "L2_W2_WARDROBE_MODELS",
        ok and "dota_item_wearable portrait upgrade, strip ownership guard, prop_dynamic fallback, 6 hero-rig enemies precache/equip/clear, and Mirror copy equip passed" or tostring(err))
end

do
    -- 9B: L2_PKG2_HERO_BLACKBOX_QA (independent black-box checks across Drow, Chen, ES, Techies, TA)
    local failures = {}
    local function subcheck(name, fn)
        local ok, err = pcall(fn)
        if not ok then
            failures[#failures + 1] = "[" .. name .. "] " .. tostring(err)
        end
    end

    local function captureNpcSpawned(fn)
        local listeners = {}
        local origListen = ListenToGameEvent
        ListenToGameEvent = function(ev, cb, ctx)
            if ev == "npc_spawned" then listeners[#listeners + 1] = cb end
            return origListen(ev, cb, ctx)
        end
        local ok, err = pcall(fn)
        ListenToGameEvent = origListen
        if not ok then error(err, 0) end
        return function(unit)
            for _, cb in ipairs(listeners) do cb({ entindex = unit:entindex() }) end
        end
    end

    -- 1. Drow status & #Gift5 cleanup in winter.js
    subcheck("Drow", function()
        installMockDota()
        local Second = require("winter.second")
        local mG3 = {
            kind = "drow_ranger",
            on = { 0, 0, 1, 0 },
            has = function(self, k, i) return k == "drow_ranger" and self.on[i] == 1 end,
        }
        local stG3 = Second.status(mG3)
        assert(not stG3:find("Пробивающая стрела", 1, true),
            "Drow G3 status still contains obsolete 'Пробивающая стрела': " .. tostring(stG3))
        assert(stG3:find("Скользящий обстрел", 1, true),
            "Drow G3 status missing 'Скользящий обстрел': " .. tostring(stG3))

        local mNone = {
            kind = "drow_ranger",
            on = { 0, 0, 0, 0 },
            has = function(self, k, i) return k == "drow_ranger" and self.on[i] == 1 end,
        }
        local stNone = Second.status(mNone)
        assert(not stNone:find("Пробивающая стрела", 1, true) and not stNone:find("Скользящий обстрел", 1, true),
            "Drow status with G3 off unexpected: " .. tostring(stNone))

        local mBoth = {
            kind = "drow_ranger",
            on = { 0, 0, 1, 1 },
            markCount = 2,
            has = function(self, k, i) return k == "drow_ranger" and self.on[i] == 1 end,
        }
        local stBoth = Second.status(mBoth)
        assert(stBoth:find("Скользящий обстрел", 1, true) and stBoth:find("Метки 2", 1, true),
            "Drow G3+G4 status missing expected text: " .. tostring(stBoth))
        assert(not stBoth:find("Пробивающая стрела", 1, true),
            "Drow G3+G4 status contains obsolete 'Пробивающая стрела': " .. tostring(stBoth))

        local jsPath = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js"
        local fh = assert(io.open(jsPath, "rb"), "Missing winter.js at " .. jsPath)
        local js = fh:read("*a")
        fh:close()
        local activeExpr = assert(js:match("const%s+active%s*=%s*([^;\r\n]+);"),
            "Could not find 'const active = ...;' expression in winter.js")
        assert(not activeExpr:find("drow_ranger", 1, true),
            "winter.js #Gift5 active expression still references drow_ranger: " .. activeExpr)
        assert(activeExpr:find("lycan", 1, true) and activeExpr:find("flag(1)", 1, true),
            "winter.js #Gift5 active expression missing expected lycan&&flag(1): " .. activeExpr)
        local desc5Line = assert(js:match('%$%("#Desc5"%)%.text%s*=%s*([^;\r\n]+);'),
            "Could not find #Desc5 text assignment in winter.js")
        assert(not desc5Line:find("drow_ranger", 1, true),
            "winter.js #Desc5 still references drow_ranger: " .. desc5Line)
    end)

    -- 2. Chen Level-0 Divine Favor negative check + Level-1 positive & boundary + de-level cleanup (n=4 party)
    subcheck("Chen", function()
        local env = installMockDota()
        local R = require("winter.roster")
        local M = assert(R.modules.chen, "winter.roster missing chen module")
        local chen = env.makeUnit("npc_dota_hero_chen", Vector(0, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        local ally1 = env.makeUnit("npc_dota_hero_sven", Vector(300, 0, 128), DOTA_TEAM_GOODGUYS, true, 1)
        local allyEdge = env.makeUnit("npc_dota_hero_lycan", Vector(1199, 0, 128), DOTA_TEAM_GOODGUYS, true, 2)
        local allyFar = env.makeUnit("npc_dota_hero_drow_ranger", Vector(1250, 0, 128), DOTA_TEAM_GOODGUYS, true, 3)
        ally1:SetHealth(1000)
        local favor = chen:AddAbility("chen_divine_favor", { level = 0, specials = { aura_radius = 1200, armor = 3, heal_rate = 6 } })
        local m = { h = chen, on = { 0, 0, 1, 1 } }

        -- Negative: Level 0 grants 0 modifier_wc_favor and 0 heal even when G3 & G4 are enabled
        M.tick(m, {}, chen, m.on)
        env.advanceTime(1.1)
        M.tick(m, {}, chen, m.on)
        for label, u in pairs({ chen = chen, ally1 = ally1, allyEdge = allyEdge, allyFar = allyFar }) do
            assert(not u:HasModifier("modifier_wc_favor"),
                "Chen L0 Divine Favor leaked modifier_wc_favor onto " .. label .. " with on[3]=1,on[4]=1")
        end
        assert(ally1:GetHealth() == 1000, "Chen L0 Divine Favor unexpectedly healed ally1 (hp=" .. tostring(ally1:GetHealth()) .. ")")

        -- Positive & radius boundary: Level 1 grants modifier_wc_favor within 1200u, NOT at 1250u
        favor:SetLevel(1)
        env.advanceTime(1.1)
        M.tick(m, {}, chen, m.on)
        assert(chen:HasModifier("modifier_wc_favor") and chen:FindModifierByName("modifier_wc_favor"):GetStackCount() == 3,
            "Chen L1 did not grant armor=3 modifier_wc_favor to self")
        assert(ally1:HasModifier("modifier_wc_favor") and ally1:FindModifierByName("modifier_wc_favor"):GetStackCount() == 3,
            "Chen L1 did not grant armor=3 modifier_wc_favor to ally1 at 300u")
        assert(allyEdge:HasModifier("modifier_wc_favor"),
            "Chen L1 did not grant modifier_wc_favor to ally at 1199u (inside 1200u)")
        assert(not allyFar:HasModifier("modifier_wc_favor"),
            "Chen L1 granted modifier_wc_favor to ally at 1250u (outside 1200u)")
        assert(ally1:GetHealth() > 1000, "Chen L1 Divine Favor pulse did not heal ally1")

        -- De-level back to 0: clears modifier_wc_favor cleanly
        favor:SetLevel(0)
        M.tick(m, {}, chen, m.on)
        assert(not chen:HasModifier("modifier_wc_favor") and not ally1:HasModifier("modifier_wc_favor") and not allyEdge:HasModifier("modifier_wc_favor"),
            "Chen de-level to L0 left lingering modifier_wc_favor on allies")
        M.cleanup(m)
    end)

    -- 3. Earth Spirit G1 vs manual Boulder Smash (behavioral damageEvents) + Voodoo Mask negative check
    subcheck("EarthSpirit", function()
        local env = installMockDota()
        local R = require("winter.roster")
        local M = assert(R.modules.earth_spirit, "winter.roster missing earth_spirit module")

        -- Formula sanity & boundary
        assert(M.computeG1StoneDamage(120, 200) > 120,
            "Expected computeG1StoneDamage(120, 200) > 120, got " .. tostring(M.computeG1StoneDamage(120, 200)))
        assert(M.computeG1StoneDamage(120, 0) == 120,
            "Expected computeG1StoneDamage(120, 0) == 120, got " .. tostring(M.computeG1StoneDamage(120, 0)))

        -- Lifesteal negative (item_voodoo_mask spell lifesteal must NOT count) vs positive
        local emptyHero = env.makeUnit("npc_dota_hero_earth_spirit", Vector(0, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        assert(M.computeLifestealPct(emptyHero) == 0, "Expected 0 lifesteal for empty hero")
        local voodooHero = env.makeUnit("npc_dota_hero_earth_spirit", Vector(0, 0, 128), DOTA_TEAM_GOODGUYS, true, 1)
        voodooHero._items[1] = { GetAbilityName = function() return "item_voodoo_mask" end, IsNull = function() return false end }
        assert(M.computeLifestealPct(voodooHero) == 0,
            "item_voodoo_mask (spell lifesteal) must return 0 in computeLifestealPct, got " .. tostring(M.computeLifestealPct(voodooHero)))
        local morbidHero = env.makeUnit("npc_dota_hero_earth_spirit", Vector(0, 0, 128), DOTA_TEAM_GOODGUYS, true, 2)
        morbidHero._items[1] = { GetAbilityName = function() return "item_lifesteal" end, IsNull = function() return false end }
        local morbidPct = M.computeLifestealPct(morbidHero)
        assert(morbidPct > 0, "Expected > 0 lifesteal for item_lifesteal")
        morbidHero._items[2] = { GetAbilityName = function() return "item_voodoo_mask" end, IsNull = function() return false end }
        assert(M.computeLifestealPct(morbidHero) == morbidPct,
            "Adding item_voodoo_mask changed physical computeLifestealPct")

        -- Behavioral test: G1 auto-attack stone vs manual Boulder Smash stone
        local fireSpawn = captureNpcSpawned(function() R.init({}) end)
        local origCreate = CreateUnitByName
        local hero = env.makeUnit("npc_dota_hero_earth_spirit", Vector(0, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        hero.GetAverageTrueAttackDamage = function() return 200 end
        hero.SetAttackCapability = function() end
        hero.SwapAbilities = function() end
        hero.HasScepter = function() return false end
        local smashAb = hero:AddAbility("earth_spirit_boulder_smash", {
            level = 1,
            specials = { rock_damage = 120, rock_distance = 2000, speed = 900, radius = 160, duration = 2 },
        })
        smashAb.GetCursorPosition = function() return Vector(400, 0, 128) end
        local mod = hero:AddNewModifier(hero, nil, "modifier_winter_gifts", {})
        mod.h = hero
        mod.kind = "earth_spirit"
        mod.on = { 1, 1, 0, 0 }
        local m = mod

        local createOk, createErr = pcall(function()
            CreateUnitByName = function(name, pos, a, b, c, team)
                local u = origCreate(name, pos, a, b, c, team)
                if name == "npc_dota_earth_spirit_stone" then
                    u.SetModel = function() end
                    u.GetOwnerEntity = function() return hero end
                    u.GetPlayerOwnerID = function() return 0 end
                end
                return u
            end

            local foe1 = env.makeUnit("npc_winter_wolf", Vector(300, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
            foe1.winterFoe = true
            M.sync(m, {}, hero, { 1, 1, 0, 0 })
            local dmgBeforeG1 = #env.damageEvents
            M.attack(m, { target = foe1 }, hero, { 1, 0, 0, 0 })
            for _ = 1, 15 do env.advanceTime(0.05); env.stepModeThinks() end
            local g1Hit = env.damageEvents[dmgBeforeG1 + 1]
            assert(g1Hit and g1Hit.victim == foe1, "G1 attack stone did not hit foe1")
            assert(g1Hit.damage > 120,
                "Expected G1 attack stone damage > 120 (atk=200), got " .. tostring(g1Hit.damage))

            -- Manual Boulder Smash on a fresh stationary stone (same hero atk=200, rock_damage=120)
            foe1:ForceKill(false)
            local foe2 = env.makeUnit("npc_winter_wolf", Vector(300, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
            foe2.winterFoe = true
            local stone = CreateUnitByName("npc_dota_earth_spirit_stone", Vector(80, 0, 128), false, hero, hero, DOTA_TEAM_GOODGUYS)
            fireSpawn(stone)
            local dmgBeforeManual = #env.damageEvents
            M.cast(m, { unit = hero, ability = smashAb, target = stone }, hero, { 0, 1, 0, 0 })
            for _ = 1, 15 do env.advanceTime(0.05); env.stepModeThinks() end
            local manualHit = env.damageEvents[dmgBeforeManual + 1]
            assert(manualHit and manualHit.victim == foe2, "Manual Boulder Smash stone did not hit foe2")
            assert(manualHit.damage == 120,
                "Manual Boulder Smash must stay at 120 (no attack damage added), got " .. tostring(manualHit.damage))
        end)
        CreateUnitByName = origCreate
        M.cleanup(m)
        m.on = nil
        env.advanceTime(0.05); env.stepModeThinks()
        if not createOk then error(createErr, 0) end
        assert(#env.doubleDestroyedParticles == 0, "Double particle destroy in EarthSpirit test")
        assert(env.countLiveParticles() == 0, "Leaked particles in EarthSpirit test")
    end)

    -- 4. Techies G4 real W.tick dead mine launch + 0 damage (on[4]==1 vs on[4]==0 + foreign mine)
    subcheck("Techies", function()
        local env = installMockDota()
        local W = require("winter.waves")

        local function makeMine(owner, ownerId, pos)
            local mine = env.makeUnit("npc_dota_techies_land_mine", pos, DOTA_TEAM_GOODGUYS, false, ownerId)
            mine.GetOwnerEntity = function() return owner end
            return mine
        end

        local techies = env.makeUnit("npc_dota_hero_techies", Vector(250, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        techies:AddAbility("techies_land_mines", { level = 1, specials = { radius = 500 } })
        local other = env.makeUnit("npc_dota_hero_techies", Vector(-500, 0, 128), DOTA_TEAM_GOODGUYS, true, 1)
        local startPos = techies:GetAbsOrigin()
        local dmgBefore = #env.damageEvents

        -- Negative: on[4] == 0 with dead owned mine launches nothing
        local mOff = { h = techies, on = { 0, 0, 0, 0 } }
        local deadMineOff = makeMine(techies, 0, Vector(100, 0, 128))
        W.observe(deadMineOff)
        deadMineOff:ForceKill(false)
        W.tick(mOff, {}, techies, mOff.on)
        assert(not techies:HasModifier("modifier_wc_flight"), "Techies launched with on[4]==0")
        for _ = 1, 16 do env.advanceTime(0.05); env.stepModeThinks() end
        assert((techies:GetAbsOrigin() - startPos):Length2D() < 1, "Techies moved with on[4]==0")
        assert(#env.damageEvents == dmgBefore, "Unexpected damage events with on[4]==0")

        -- Negative: foreign dead mine with on[4] == 1 launches nothing
        local mOn = { h = techies, on = { 0, 0, 0, 1 } }
        local foreignMine = makeMine(other, 1, Vector(150, 0, 128))
        W.observe(foreignMine)
        foreignMine:ForceKill(false)
        W.tick(mOn, {}, techies, mOn.on)
        assert(not techies:HasModifier("modifier_wc_flight"), "Techies launched by foreign hero's mine")

        -- Positive: on[4] == 1 with dead owned mine launches Techies and deals 0 damage
        local deadMineOn = makeMine(techies, 0, Vector(100, 0, 128))
        W.observe(deadMineOn)
        deadMineOn:ForceKill(false)
        W.tick(mOn, {}, techies, mOn.on)
        assert(techies:HasModifier("modifier_wc_flight"), "Techies did NOT launch on dead owned mine with on[4]==1")
        for _ = 1, 20 do env.advanceTime(0.05); env.stepModeThinks() end
        assert((techies:GetAbsOrigin() - startPos):Length2D() > 50,
            "Techies did not travel during G4 pinball launch")
        assert(not techies:HasModifier("modifier_wc_flight"), "Techies flight modifier leaked after landing")
        assert(#env.damageEvents == dmgBefore,
            "Techies G4 dead-mine launch must deal 0 damage, got " .. tostring(#env.damageEvents - dmgBefore))
        assert(#env.doubleDestroyedParticles == 0, "Double particle destroy in Techies test")
        assert(env.countLiveParticles() == 0, "Leaked particles in Techies test")
    end)

    -- 5. Templar Assassin G3+G4 Psi Blades trap bounce creates prism "psi" particles (not suppressed by G4)
    subcheck("TA", function()
        local psiPath = "particles/units/heroes/hero_templar_assassin/templar_assassin_psi_blade.vpcf"
        local rayPath = "particles/units/heroes/hero_puck/puck_dreamcoil_tether.vpcf"

        local function runTaCase(onFlags)
            local env = installMockDota()
            local R = require("winter.roster")
            local A = assert(R.modules.templar_assassin, "winter.roster missing templar_assassin module")
            local fireSpawn = captureNpcSpawned(function() R.init({}) end)

            local ta = env.makeUnit("npc_dota_hero_templar_assassin", Vector(0, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
            ta.PassivesDisabled = function() return false end
            ta:AddAbility("templar_assassin_psi_blades", {
                level = 1,
                specials = { attack_spill_range = 600, attack_spill_width = 100, attack_spill_pct = 100 },
            })
            local enemy1 = env.makeUnit("npc_winter_wolf", Vector(200, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
            enemy1.winterFoe = true
            local enemy2 = env.makeUnit("npc_winter_wolf", Vector(450, 200, 128), DOTA_TEAM_BADGUYS, false, -1)
            enemy2.winterFoe = true

            local function makeTrap(pos, owner, ownerId)
                local t = env.makeUnit("npc_dota_templar_assassin_psionic_trap", pos, DOTA_TEAM_GOODGUYS, false, ownerId)
                t.GetOwnerEntity = function() return owner end
                fireSpawn(t)
                return t
            end
            local otherHero = env.makeUnit("npc_dota_hero_templar_assassin", Vector(-500, 0, 128), DOTA_TEAM_GOODGUYS, true, 2)
            makeTrap(Vector(350, 0, 128), otherHero, 2) -- foreign trap must be ignored
            makeTrap(Vector(450, 0, 128), ta, 0)        -- bounce 1 (perpendicular to +Y)
            makeTrap(Vector(450, 300, 128), ta, 0)      -- bounce 2 (continues +Y)

            local m = { h = ta, on = onFlags }
            local dmgBefore = #env.damageEvents
            A.land(m, { attacker = ta, target = enemy1, damage = 200 }, ta, onFlags)
            local initDmg = #env.damageEvents - dmgBefore
            local initDmgHit = env.damageEvents[dmgBefore + 1]

            -- Advance 1.3s to execute all 3 delayed prism pulses (0.23, 0.46, 0.69) + fade timers (0.31s)
            for _ = 1, 26 do env.advanceTime(0.05); env.stepModeThinks() end

            local psiCount, rayCount = 0, 0
            for _, p in pairs(env.activeParticles) do
                if p.path == psiPath then psiCount = psiCount + 1
                elseif p.path == rayPath then rayCount = rayCount + 1 end
            end

            A.cleanup(m)
            for _ = 1, 10 do env.advanceTime(0.05); env.stepModeThinks() end
            local liveAfter = env.countLiveParticles()
            local doubleAfter = #env.doubleDestroyedParticles
            return psiCount, rayCount, initDmg, initDmgHit, liveAfter, doubleAfter, enemy2
        end

        -- Negative: G3 OFF + G4 ON -> no trap bounce, no prism psi, no wall ray, no bounce damage
        local psi0, ray0, dmg0, _, live0, dbl0 = runTaCase({ 0, 0, 0, 1 })
        assert(psi0 == 0 and ray0 == 0 and dmg0 == 0,
            string.format("G3=0,G4=1 unexpectedly bounced/spawned (psi=%d ray=%d dmg=%d)", psi0, ray0, dmg0))
        assert(live0 == 0 and dbl0 == 0, "Leaked/double-destroyed particles in TA G3=0,G4=1 case")

        -- Positive G3 only: 2 bounce segments * 4 pulses = 8 psi, 0 wall rays, enemy2 damaged
        local psi1, ray1, dmg1, hit1, live1, dbl1, e2_1 = runTaCase({ 0, 0, 1, 0 })
        assert(psi1 == 8 and ray1 == 0,
            string.format("G3=1,G4=0 expected psi=8 ray=0, got psi=%d ray=%d", psi1, ray1))
        assert(dmg1 == 1 and hit1.victim == e2_1 and hit1.damage == 200,
            "G3=1,G4=0 did not deal expected 200 bounce spill damage to enemy2")
        assert(live1 == 0 and dbl1 == 0, "Leaked/double-destroyed particles in TA G3=1,G4=0 case")

        -- Positive G3+G4: prism psi beams NOT suppressed (8 prism + 1 wall transition = 9), wall ray spawned (2 tether beams)
        local psi2, ray2, dmg2, hit2, live2, dbl2, e2_2 = runTaCase({ 0, 0, 1, 1 })
        assert(psi2 == 9,
            string.format("G3=1,G4=1 expected 9 'psi' particles (8 prism + 1 wall transition), got %d", psi2))
        assert(ray2 == 2,
            string.format("G3=1,G4=1 expected 2 'ray' tether particles for materialized Psi wall, got %d", ray2))
        assert(dmg2 == 1 and hit2.victim == e2_2 and hit2.damage == 200,
            "G3=1,G4=1 did not deal expected 200 bounce spill damage to enemy2")
        assert(live2 == 0 and dbl2 == 0,
            string.format("Leaked/double-destroyed particles in TA G3=1,G4=1 case (live=%d dbl=%d)", live2, dbl2))
    end)

    local ok = (#failures == 0)
    record(ok and "PASS" or "FAIL", "L2_PKG2_HERO_BLACKBOX_QA",
        ok and "Drow status/#Gift5, Chen L0/L1/boundary, EarthSpirit G1 vs manual + Voodoo Mask, Techies G4 0-dmg launch, and TA G3+G4 prism psi passed"
           or table.concat(failures, " | "))
end

do
    -- 9C: Cross-hero 2-pass SetDamageFilter regression (Io Empathy + tethered Brewmaster stagger & Spirit Shells)
    local env = installMockDota()
    local ok, err = pcall(function()
        local capturedDamageFilter = nil
        local mode = GameRules:GetGameModeEntity()
        mode.SetDamageFilter = function(_, fn) capturedDamageFilter = fn end
        dofile(vscripts .. "/addon_game_mode.lua")
        Activate()
        assert(type(capturedDamageFilter) == "function", "Activate() did not register SetDamageFilter")

        local G = require("winter.gifts")
        local Roster = require("winter.roster")
        local ioHero = env.makeUnit("npc_dota_hero_wisp", Vector(0, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
        local brewHero = env.makeUnit("npc_dota_hero_brewmaster", Vector(200, 0, 128), DOTA_TEAM_GOODGUYS, true, 1)
        local foe = env.makeUnit("npc_winter_ghost", Vector(350, 0, 128), DOTA_TEAM_BADGUYS, false, -1)
        ioHero._hp = 2000; ioHero._maxHp = 2000
        brewHero._hp = 2000; brewHero._maxHp = 2000
        local splitAb = brewHero:AddAbility("brewmaster_primal_split", { level = 1 })
        splitAb._cd = 0

        local ioMod = { kind = "wisp", h = ioHero, on = { 1, 0, 1, 0 }, links = { [brewHero] = true } }
        local brewMod = { kind = "brewmaster", h = brewHero, on = { 0, 0, 0, 1 } }
        G.mods = { [0] = ioMod, [1] = brewMod }

        -- Case 1: Non-lethal 1000 dmg on tethered Brewmaster -> Pass 1 Brewmaster defers 30% (300),
        -- Pass 2 Io splits remaining 700 (Io gets 15% = 105, Brew keeps 595).
        local dmgBefore = #env.damageEvents
        local ft1 = { entindex_victim_const = brewHero:entindex(), entindex_attacker_const = foe:entindex(), damage = 1000 }
        local allow1 = capturedDamageFilter(nil, ft1)
        assert(allow1 == true, "Non-lethal hit must be allowed")
        assert(math.abs(ft1.damage - 595) < 0.1, "Expected Brewmaster post-2-pass primary damage=595, got " .. tostring(ft1.damage))
        local ioDmg1 = 0
        for i = dmgBefore + 1, #env.damageEvents do
            if env.damageEvents[i].victim == ioHero then ioDmg1 = ioDmg1 + env.damageEvents[i].damage end
        end
        assert(math.abs(ioDmg1 - 105) < 0.1, "Expected Io redirected share=105, got " .. tostring(ioDmg1))

        -- Simulate stagger tick arriving back through SetDamageFilter -> Io MUST NOT double-split!
        local dmgBeforeStag = #env.damageEvents
        brewMod.staggerTick = true
        local ftStag = { entindex_victim_const = brewHero:entindex(), entindex_attacker_const = foe:entindex(), damage = 60 }
        local allowStag = capturedDamageFilter(nil, ftStag)
        brewMod.staggerTick = false
        assert(allowStag == true and math.abs(ftStag.damage - 60) < 0.01, "Brewmaster stagger tick must NOT be re-split by Io")
        for i = dmgBeforeStag + 1, #env.damageEvents do
            assert(env.damageEvents[i].victim ~= ioHero, "Io must NOT take redirected damage from Brewmaster stagger tick!")
        end

        -- Case 2: Lethal 600 dmg on tethered Brewmaster at 350 HP -> Pass 1 Brewmaster enters Spirit Shells (allow=false)
        -- and Pass 2 Io MUST NOT redirect any ghost damage!
        brewHero._hp = 350
        local dmgBeforeLethal = #env.damageEvents
        local ftLethal = { entindex_victim_const = brewHero:entindex(), entindex_attacker_const = foe:entindex(), damage = 600 }
        local allowLethal = capturedDamageFilter(nil, ftLethal)
        assert(allowLethal == false and ftLethal.damage == 0, "Lethal hit triggering Spirit Shells must return allow=false, damage=0")
        for i = dmgBeforeLethal + 1, #env.damageEvents do
            assert(env.damageEvents[i].victim ~= ioHero, "Io must take 0 ghost damage from a cancelled lethal Spirit Shell hit!")
        end
        if Roster.modules and Roster.modules.brewmaster and Roster.modules.brewmaster.cleanup then
            Roster.modules.brewmaster.cleanup(brewMod)
        end
    end)
    record(ok and "PASS" or "FAIL", "L2_WAVE2_IO_BREW_DAMAGE_FILTER",
        ok and "2-pass SetDamageFilter prevented Io double-split on Brewmaster stagger ticks and 0 ghost damage on Spirit Shell lethal save" or tostring(err))
end

-- SMOKE 11: Package 4 Opus Cross-Family Regression Checks (C1 final retry once, M5 Oracle tick on regular boss, Slice 3 M1/M2 Pudge/Junior)
do
    local ok, err = pcall(function()
        installMockDota()
        local Progression = require("winter.progression")
        local NPCs = require("winter.npcs")
        local PJ = require("winter.ai.pudge_junior_ai")
        local Pudge = require("winter.second_pudge")

        -- 1. Opus C1: Final boss allows ONLY 1 retry; 2nd wipe returns nil, "campaign_failed"
        Progression.buildCampaign()
        Progression.state.stageIndex = #Progression.state.stages -- final_boss
        assert(Progression.isFinalBossStage(Progression.currentStage()), "Last stage must be final_boss")
        local st1, info1 = Progression.advanceStage(0, 0, {}, true)
        assert(st1 ~= nil and type(info1) == "table" and info1.retry == true, "1st final boss wipe must allow retry")
        assert(Progression.state.finalRetryUsed == true, "finalRetryUsed must latch true after 1st wipe")
        local st2, info2 = Progression.advanceStage(0, 0, {}, true)
        assert(st2 == nil and info2 == "campaign_failed", "2nd final boss wipe must return campaign_failed, got " .. tostring(info2))

        -- 2. Opus M5: Oracle buffs tick down after a regular boss stage (even without fightIndex)
        Progression.buildCampaign()
        Progression.state.stages = {
            { act = 1, kind = "boss", encounterId = "boss_razor" },
            { act = 2, kind = "normal", encounterId = "wolf", fightIndex = 5 },
        }
        Progression.state.stageIndex = 1
        NPCs.reset()
        local ticks = 0
        local origTick = NPCs.oracleOnFightComplete
        NPCs.oracleOnFightComplete = function(...) ticks = ticks + 1; return origTick(...) end
        Progression.advanceStage(3, 1.0, {}, false)
        NPCs.oracleOnFightComplete = origTick
        assert(ticks == 1, "Oracle buffs must tick down after regular boss stage without fightIndex (got " .. tostring(ticks) .. ")")

        -- 3. Opus Slice 3 M1: Junior hook mirrors cooldown onto sibling hook
        local revCd, meatCd = 0, 0
        local meatAb = {
            GetLevel = function() return 4 end,
            IsCooldownReady = function() return meatCd <= 0 end,
            GetCooldownTimeRemaining = function() return meatCd end,
            GetCooldown = function() return 11 end,
            StartCooldown = function(_, d) meatCd = d end,
            GetManaCost = function() return 0 end,
        }
        local revAb = {
            GetLevel = function() return 4 end,
            IsCooldownReady = function() return revCd <= 0 end,
            GetCooldownTimeRemaining = function() return revCd end,
            GetCooldown = function() return 11 end,
            StartCooldown = function(_, d) revCd = d end,
            GetManaCost = function() return 0 end,
        }
        local son = {
            IsNull = function() return false end,
            IsAlive = function() return true end,
            GetAbsOrigin = function() return Vector(0, 0, 0) end,
            GetMana = function() return 500 end,
            FindAbilityByName = function(_, n) return n == "wc_reverse_hook" and revAb or (n == "pudge_meat_hook" and meatAb or nil) end,
            CastAbilityOnPosition = function(_, _, ab) ab:StartCooldown(11) end,
        }
        local castOk = PJ.castHookOn({ son = son, father = nil }, Vector(400, 0, 0), true)
        assert(castOk == true, "Junior reverse hook cast must succeed")
        assert(revCd == 11 and meatCd == 11, "Sibling hook cooldown must mirror cast hook (rev=" .. tostring(revCd) .. ", meat=" .. tostring(meatCd) .. ")")
        local castOk2 = PJ.castHookOn({ son = son, father = nil }, Vector(400, 0, 0), false)
        assert(castOk2 == false, "Flipping fatherAltHook immediately after cast must be blocked by mirrored cooldown")

        -- 4. Opus Slice 3 M2: Pudge Rot gas burst skips X.arc push while rooted (still drops cloud)
        local arcCalls = 0
        local X = require("winter.pack_common")
        local origArc = X.arc
        X.arc = function(...) arcCalls = arcCalls + 1 end
        local rotToggle = true
        local rotAb = {
            GetLevel = function() return 4 end,
            GetToggleState = function() return rotToggle end,
            ToggleAbility = function() rotToggle = not rotToggle end,
            StartCooldown = function() end,
            GetSpecialValueFor = function() return 250 end,
        }
        local pudgeH = {
            IsNull = function() return false end,
            IsAlive = function() return true end,
            IsRooted = function() return true end,
            IsChanneling = function() return false end,
            IsCurrentlyHorizontalMotionControlled = function() return false end,
            GetAbsOrigin = function() return Vector(0, 0, 0) end,
            GetForwardVector = function() return Vector(1, 0, 0) end,
            GetTeamNumber = function() return DOTA_TEAM_GOODGUYS end,
            GetStrength = function() return 50 end,
            GetBaseStrength = function() return 30 end,
            FindAbilityByName = function(_, n) return n == "pudge_rot" and rotAb or nil end,
            FindModifierByName = function() return nil end,
            HasModifier = function() return false end,
            AddNewModifier = function() return nil end,
            RemoveModifierByName = function() end,
            EmitSound = function() end,
            StopSound = function() end,
        }
        local pm = { h = pudgeH, on = { [2] = 1 }, gas = {}, rotPushReadyAt = 0, nextGas = 1e9 }
        Pudge.tick(pm)
        X.arc = origArc
        assert(#pm.gas == 1, "Rooted Pudge Rot toggle must still drop stationary gas cloud")
        assert(arcCalls == 0, "Rooted Pudge Rot toggle must NOT call X.arc push (got " .. tostring(arcCalls) .. ")")
        Pudge.cleanup(pm, "cleanup")
    end)
    record(ok and "PASS" or "FAIL", "L2_PKG4_OPUS_FIXES",
        ok and "Verified Opus C1 (final boss 1-retry cap), M5 (Oracle tick on regular boss), Slice 3 M1 (Junior sibling hook CD) & M2 (rooted Pudge Rot skips X.arc)" or tostring(err))
end

-- SMOKE 12: Package 4 Server<->Panorama Contract Parity & Red-Team Review Regression Checks
do
    local ok, err = pcall(function()
        installMockDota()
        local Economy = require("winter.economy")
        local Snowflakes = require("winter.snowflakes")
        local Commons = require("winter.common_gifts")
        local NPCs = require("winter.npcs")
        local UISync = require("winter.ui_sync")
        local Run = require("winter.run")
        local Mode = require("winter.mode_cfg")

        -- 1. Verify winter.js consumes real server field names (aggregate, cg.items, active/index/cancelled, scepter/shard, mergeRunStates)
        local jsPath = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js"
        local fh = assert(io.open(jsPath, "rb"), "Could not open winter.js")
        local js = fh:read("*a")
        fh:close()
        assert(js:find("sf%.aggregate", 1), "winter.js must read sf.aggregate from Snowflakes.serializePlayer")
        assert(js:find("cg%.items", 1), "winter.js must read cg.items from CommonGifts.serializePlayer")
        assert(js:find("rs%.active", 1) and js:find("rs%.index", 1) and js:find("rs%.cancelled", 1), "winter.js must normalize server personalGifts.slots fields (index/active/cancelled)")
        assert(js:find("hero%.scepter", 1) and js:find("hero%.shard", 1), "winter.js must read hero.scepter and hero.shard")
        assert(js:find("mergeRunStates", 1), "winter.js must merge boardState (winter_state) and runNetState (winter_run) without wiping either")

        -- 2. Verify Oracle wheel_of_fortune with deferToNextShop survives Fight 2+ Economy.generateShop overwrite!
        Economy.reset()
        NPCs.reset()
        local fakeHero = {
            IsNull = function() return false end,
            IsAlive = function() return true end,
            GetUnitName = function() return "npc_dota_hero_sven" end,
            GetPlayerOwnerID = function() return 7 end,
            GetGold = function() return 2000 end,
            HasModifier = function() return false end,
            HasScepter = function() return true end,
            GetLevel = function() return 10 end,
            GetHealth = function() return 1000 end,
            GetMaxHealth = function() return 1000 end,
            GetMana = function() return 400 end,
            GetMaxMana = function() return 400 end,
        }
        -- Simulate stale Rest 1 shop already existing in Economy.shops[7]
        Economy.generateShop(7, 1, { hero = "sven", ownsShard = false }, {}, nil, fakeHero, NPCs.state)
        assert(#Economy.shops[7].specials == 3, "Rest 1 shop starts with 3 specials")
        NPCs.applyOracleCard(7, fakeHero, { id = "wheel_of_fortune", freeRerolls = 2 }, nil, nil, { deferToNextShop = true })
        assert((NPCs.state.oracle[7].pendingFreeRerolls or 0) == 2 and (NPCs.state.oracle[7].pendingExtraSpecialSlots or 0) == 1,
            "deferToNextShop must queue pending Oracle bonuses even when stale Rest 1 shop exists")
        local shop2 = Economy.generateShop(7, 2, { hero = "sven", ownsShard = false }, {}, nil, fakeHero, NPCs.state)
        assert((shop2.freeRerollsLeft or 0) >= 2 and #shop2.specials == 4,
            "Rest 2 shop must receive Wheel of Fortune +2 free rerolls & 4th special slot (got rerolls=" .. tostring(shop2.freeRerollsLeft) .. ", specials=" .. tostring(#shop2.specials) .. ")")

        -- 3. Verify real UISync guards: (a) heritage_upgrade rejects free upgrade without boss charge; (b) snowflake_socket enforces heroCtx forbidsGift!
        Snowflakes.resetPlayer(7)
        Commons.reset()
        Commons.grant(7, "heritage", 0, "game")
        local sock = Snowflakes.createInstance("sf_sven_1", "common", nil)
        local itemRec = Snowflakes.registerItem(7, "item_broadsword", sock)
        local fakeGifts = {
            mods = { [7] = { kind = "brewmaster", on = { [3] = 1 } } },
            hudData = function()
                return {
                    hero = { kind = "brewmaster", unitName = "npc_dota_hero_brewmaster", scepter = 1, shard = 1, vitalMana = { active = 0 } },
                    personalGifts = { limit = 4, maxAllowed = 2, flags = "0010", canToggle = 1, slots = { { index = 3, title = "G3", active = 1, cancelled = 0 } } },
                    abilityState = { statusText = "", metrics = {} },
                    voidLoan = nil,
                }
            end,
        }
        local netTables = {}
        _G.CustomNetTables = {
            SetTableValue = function(_, tbl, k, val)
                netTables[tbl] = netTables[tbl] or {}
                netTables[tbl][k] = val
            end,
        }
        local rs = Run.new()
        rs.phase = "rest"; rs.act = 2; rs.round = 5
        UISync.init({
            runState = rs,
            Run = Run, Mode = Mode, Gifts = fakeGifts, Economy = Economy,
            Snowflakes = Snowflakes, CommonGifts = Commons, NPCs = NPCs,
            team = { [7] = fakeHero },
        })
        -- Free heritage_upgrade without boss kill MUST fail with no_heritage_charges!
        local hOk, hFb = UISync.handleCommonGiftAction(7, { action = "heritage_upgrade", targetItemUid = itemRec.uid })
        assert(hOk == false and hFb and hFb.reason == "no_heritage_charges",
            "C2S heritage_upgrade must fail without boss charge, got ok=" .. tostring(hOk) .. " reason=" .. tostring(hFb and hFb.reason))
        -- Grant 1 boss charge -> succeeds once, then 2nd call fails!
        Commons.grantHeritageCharge(7, 1)
        UISync.lastActionAt = {}
        local hOk2 = UISync.handleCommonGiftAction(7, { action = "heritage_upgrade", targetItemUid = itemRec.uid })
        assert(hOk2 == true, "C2S heritage_upgrade must succeed after 1 boss charge")
        UISync.lastActionAt = {}
        local hOk3, hFb3 = UISync.handleCommonGiftAction(7, { action = "heritage_upgrade", targetItemUid = itemRec.uid })
        assert(hOk3 == false and hFb3 and hFb3.reason == "no_heritage_charges", "2nd C2S heritage_upgrade must fail after spending charge")

        -- Stash socketing MUST enforce Brewmaster G3 forbidsGift via heroCtx!
        local brewHero = {
            IsNull = function() return false end,
            IsAlive = function() return true end,
            GetUnitName = function() return "npc_dota_hero_brewmaster" end,
            GetPlayerOwnerID = function() return 7 end,
            GetGold = function() return 2000 end,
            HasModifier = function() return false end,
            HasScepter = function() return false end,
            GetLevel = function() return 10 end,
            GetHealth = function() return 1000 end,
            GetMaxHealth = function() return 1000 end,
            GetMana = function() return 400 end,
            GetMaxMana = function() return 400 end,
        }
        UISync.deps.team[7] = brewHero
        local stEntry = Snowflakes.addToStash(7, { kind = "snowflake", flakeId = "sf_brewmaster_9", rarity = "common", label = "Stances" })
        UISync.lastActionAt = {}
        local sOk, sFb = UISync.handleSnowflakeSocket(7, { stashUid = stEntry.stashUid, targetItemUid = itemRec.uid })
        assert(sOk == false and sFb and sFb.reason == "forbidden_by_gift",
            "C2S snowflake_socket must reject sf_brewmaster_9 when Gift 3 is active (got ok=" .. tostring(sOk) .. " reason=" .. tostring(sFb and sFb.reason) .. ")")

        -- Verify pushed NetTable payloads match real schema expected by winter.js
        UISync.syncPlayerHud(7)
        UISync.syncPlayerShop(7)
        local hudP = netTables.winter_hud and netTables.winter_hud.p_7
        local shopP = netTables.winter_shop and netTables.winter_shop.p_7
        assert(hudP and hudP.snowflakes and hudP.snowflakes.aggregate and hudP.snowflakes.aggregate.snowflakeCount == 1,
            "winter_hud.snowflakes.aggregate.snowflakeCount must equal 1")
        assert(hudP.commonGifts and type(hudP.commonGifts.items) == "table" and #hudP.commonGifts.items == 1 and hudP.commonGifts.heritageCharges == 0,
            "winter_hud.commonGifts must expose items[] and heritageCharges")
        assert(shopP and shopP.open == 1 and shopP.columns[1] and shopP.columns[1].slotIndex == 1,
            "winter_shop must expose open=1 and columns[].slotIndex")
    end)
    record(ok and "PASS" or "FAIL", "L2_PKG4_UI_PARITY",
        ok and "Verified Server<->Panorama schema parity, Wheel of Fortune Fight 2+ defer, Heritage charge enforcement, and Stash heroCtx compatibility" or tostring(err))
end

-- SMOKE 13: Opus Slice 1b-BrewOnly & 1b-IoEmpathy CRITICAL/MAJOR Regression Checks
do
    local ok, err = pcall(function()
        installMockDota()
        local Roster = require("winter.roster")
        local Brew = Roster.modules.brewmaster
        local Io = Roster.modules.wisp

        -- 1. Opus Brew C1: failed enterSpiritShells blocks shell guard so hero is NOT immortal at 1 HP
        local origCreate = _G.CreateUnitByName
        _G.CreateUnitByName = function() return nil end
        local splitAb = {
            IsNull = function() return false end,
            GetLevel = function() return 1 end,
            IsCooldownReady = function() return true end,
            GetCooldownTimeRemaining = function() return 0 end,
            GetSpecialValueFor = function() return 16 end,
            GetCooldown = function() return 120 end,
        }
        local brewH = {
            IsNull = function() return false end,
            IsAlive = function() return true end,
            GetHealth = function() return 100 end,
            GetMaxHealth = function() return 1000 end,
            GetAbsOrigin = function() return Vector(0, 0, 0) end,
            GetTeamNumber = function() return DOTA_TEAM_GOODGUYS end,
            HasScepter = function() return false end,
            HasModifier = function() return false end,
            PassivesDisabled = function() return false end,
            FindAbilityByName = function(_, n) return n == "brewmaster_primal_split" and splitAb or nil end,
        }
        local bm = { h = brewH, on = { [4] = 1 } }
        assert(Brew.canTriggerShells(bm) == true, "Brew should initially be able to trigger shells")
        local bRes = Brew.filterDamage(bm, { victim = brewH, attacker = nil, damage = 500 })
        _G.CreateUnitByName = origCreate
        assert(bRes.allow == true and bRes.triggeredShells == false, "Failed shell spawn must allow lethal damage")
        assert(Brew.canTriggerShells(bm) == false, "Opus C1: failed shell entry must block shell guard so hero cannot get stuck immortal at 1 HP")

        -- 2. Opus Brew M2: hidden hero inside active shellState takes 0 damage (allow=false)
        bm.shellBlockedUntil = nil
        bm.shellState = { finished = false }
        local bInShell = Brew.filterDamage(bm, { victim = brewH, attacker = nil, damage = 300 })
        assert(bInShell.allow == false and bInShell.immediateDamage == 0, "Opus M2: hidden Brewmaster inside Spirit Shells must block damage")

        -- 3. Opus Io C1 + M1/M6 + M2: allied buff NOT split, self/friendly/nil-attacker damage NOT split, same-frame nil-ability AoE deduped
        local function mkUnit(team, hero)
            local u = { _team = team, _hero = hero, _hp = 1000, _mods = {}, _id = math.random(1000, 999999) }
            function u:IsNull() return false end
            function u:IsAlive() return self._hp > 0 end
            function u:GetHealth() return self._hp end
            function u:SetHealth(v) self._hp = v end
            function u:GetMaxHealth() return 1000 end
            function u:IsRealHero() return self._hero end
            function u:GetTeamNumber() return self._team end
            function u:entindex() return self._id end
            function u:IsInvulnerable() return false end
            function u:IsOutOfGame() return false end
            function u:HasModifier(n) return self._mods[n] ~= nil end
            function u:FindModifierByName(n) return self._mods[n] end
            function u:AddNewModifier(_, _, n, kv) self._mods[n] = kv; return kv end
            return u
        end
        local ioH = mkUnit(DOTA_TEAM_GOODGUYS, true)
        local ally1 = mkUnit(DOTA_TEAM_GOODGUYS, true)
        local ally2 = mkUnit(DOTA_TEAM_GOODGUYS, true)
        local enemy = mkUnit(DOTA_TEAM_BADGUYS, true)
        local im = { h = ioH, on = { [1] = 1, [3] = 1 }, links = { [ally1] = 1, [ally2] = 2 } }

        -- Package 6 §6 [У]: Positive effects (including Glimmer Cape, Solar Crest, Bloodlust, etc.)
        -- are NEVER split under any circumstances; only single-target negative debuffs split.
        local allyBuffFt = { parent = ally1, caster = ally2, name_const = "modifier_item_glimmer_cape_fade", duration = 6.0 }
        local aAllow, aPlan = Io.filterModifierGained(im, allyBuffFt)
        assert(aAllow == true and aPlan == nil and allyBuffFt.duration == 6.0,
            "Package 6 §6: positive Glimmer Cape buff must NEVER split")
        local selfBuffFt = { parent = ally1, caster = ally1, name_const = "modifier_item_glimmer_cape_fade", duration = 6.0 }
        local sAllow, sPlan = Io.filterModifierGained(im, selfBuffFt)
        assert(sAllow == true and sPlan == nil and selfBuffFt.duration == 6.0,
            "Self-cast buff (caster==parent) must NOT split")
        local passiveBuffFt = { parent = ally1, caster = ally2, name_const = "modifier_item_phase_boots", duration = 4.0 }
        local pAllow, pPlan = Io.filterModifierGained(im, passiveBuffFt)
        assert(pAllow == true and pPlan == nil and passiveBuffFt.duration == 4.0,
            "Non-whitelisted item buff must NOT split")

        -- Package 6 §6 [У]: Genuine self-damage & friendly damage DO split; self-HPLOSS HP-cost & nil-attacker stay blocked!
        local selfDmgFt = { victim = ally1, attacker = ally1, damage = 200 }
        local sRes = Io.filterDamage(im, selfDmgFt)
        assert(sRes.applied == true and math.abs(selfDmgFt.damage - 155) < 0.01, "Package 6 §6: genuine self-damage must split 77.5% on 2-ally link")
        local hpCostFt = { victim = ally1, attacker = ally1, damage = 200, damage_flags = DOTA_DAMAGE_FLAG_HPLOSS or 16 }
        local hRes = Io.filterDamage(im, hpCostFt)
        assert(hRes.applied == false and hpCostFt.damage == 200, "Package 6 §6: self HPLOSS HP-cost must NOT split")
        local nilAtkFt = { victim = ally1, attacker = nil, damage = 200 }
        local nRes = Io.filterDamage(im, nilAtkFt)
        assert(nRes.applied == false and nilAtkFt.damage == 200, "Opus Io M6: nil-attacker damage must NOT be redirected by Empathy")

        -- M2: Same-frame nil-ability boss AoE stun splits at most once (2nd linked hero NOT double-reduced!)
        local aoe1 = { parent = ally1, caster = enemy, name_const = "modifier_stunned", duration = 4.0 }
        local aoe2 = { parent = ally2, caster = enemy, name_const = "modifier_stunned", duration = 4.0 }
        local _, p1 = Io.filterModifierGained(im, aoe1)
        local _, p2 = Io.filterModifierGained(im, aoe2)
        assert(p1 and p1.applied == true, "1st enemy stun must split")
        assert(p2 == nil and aoe2.duration == 4.0, "Opus Io M2: same-frame nil-ability AoE stun on 2nd linked hero must NOT double-split")
    end)
    record(ok and "PASS" or "FAIL", "L2_PKG4_OPUS_SUPPORT_FIXES",
        ok and "Verified Opus Brew C1/M2 (no 1HP immortality, shell invuln) and Package 6 §6 Io Empathy (0 positive splits, self/friendly dmg split, HPLOSS/nil blocked, same-frame AoE dedup)" or tostring(err))
end

do
    -- 10: L2_ROSTER_FIXES_PARITY (Bloodseeker/DP approved sets & no double outfit, Ogre SoundSet, Tiny stone,
    -- Wardrobe.setColor propagation, Arena dead-enemy outfit cleanup, Duels ArenaCfg bounds, Drow wcPractice, BH jin max-stacks & CreateModifierThinker anchor)
    local ok, err = pcall(function()
        local savedG = {}
        local savedLoaded = {}
        local gKeys = {
            "SpawnEntityFromTableSynchronous", "PrecacheModel", "Entities",
            "UTIL_Remove", "CreateUnitByName", "CreateModifierThinker",
            "FindClearSpaceForUnit", "GameRules", "ProjectileManager", "ApplyDamage",
        }
        local mKeys = {
            "winter.wardrobe", "winter.trace", "winter.arena", "winter.combat",
            "winter.duels", "winter.arena_cfg", "winter.second_drow", "winter.hunter",
            "winter.pack_common", "winter.modifier_wc_bh_poisons", "winter.encounters.meepo",
        }
        for _, k in ipairs(gKeys) do savedG[k] = rawget(_G, k) end
        for _, k in ipairs(mKeys) do savedLoaded[k] = package.loaded[k] end

        local testOk, testErr = pcall(function()
            local env = installMockDota()
            local kvRoot = parseKVFile(addonRoot .. "/scripts/npc/npc_units_custom.txt")
            local units = kvRoot.DOTAUnits or kvRoot

            -- 1. KV parity: Bloodseeker Primeval Predator (22806..22812), DP Winter Revenant (9657,9658,9685,9686,9687), Ogre SoundSet, Tiny default stone
            local function collectDefs(unitTbl)
                local out = {}
                local aw = unitTbl and unitTbl.Creature and unitTbl.Creature.AttachWearables
                assert(type(aw) == "table", "Missing Creature.AttachWearables")
                for _, entry in pairs(aw) do
                    if type(entry) == "table" and entry.ItemDef then
                        out[tostring(entry.ItemDef)] = true
                    end
                end
                return out
            end
            local bloodDefs = collectDefs(units.npc_winter_blood)
            for _, def in ipairs({ "22806", "22807", "22808", "22809", "22810", "22811", "22812" }) do
                assert(bloodDefs[def], "npc_winter_blood missing Primeval Predator ItemDef " .. def)
            end
            local dpDefs = collectDefs(units.npc_winter_prophet)
            for _, def in ipairs({ "9657", "9658", "9685", "9686", "9687" }) do
                assert(dpDefs[def], "npc_winter_prophet missing Winter Revenant ItemDef " .. def)
            end
            assert(units.npc_winter_ogre_brute.SoundSet == "n_creep_Melee", "npc_winter_ogre_brute must use SoundSet n_creep_Melee")
            assert(units.npc_winter_ogre_frostmage.SoundSet == "n_creep_Melee", "npc_winter_ogre_frostmage must use SoundSet n_creep_Melee")
            assert(units.npc_winter_tiny.Model == "models/heroes/tiny/tiny_04/tiny_04.vmdl", "npc_winter_tiny must remain default stone tiny_04")

            -- 2. Wardrobe: precache approved sets, zero double runtime outfit on blood/prophet, setColor propagation
            package.loaded["winter.trace"] = { event = function() end, log = function() end, entityCreate = function() end, entityRemove = function() end, auditCleanup = function() end, particleCreate = function() end, particlePop = function() end, particleDestroy = function() end }
            package.loaded["winter.wardrobe"] = nil
            local spawnedPieces = {}
            local precached = {}
            local nextPieceId = 5000
            SpawnEntityFromTableSynchronous = function(cls, kvTbl)
                nextPieceId = nextPieceId + 1
                local p = {
                    _cls = cls, _model = kvTbl and kvTbl.model or "", _null = false, _idx = nextPieceId,
                    IsNull = function(s) return s._null end,
                    GetClassname = function(s) return s._cls end,
                    GetModelName = function(s) return s._model end,
                    entindex = function(s) return s._idx end,
                    SetOwner = function(s, o) s._owner = o end,
                    FollowEntity = function(s, par) s._parent = par end,
                    SetRenderColor = function(s, r, g, b) s._color = { r, g, b } end,
                    AddEffects = function() end,
                    RemoveEffects = function() end,
                    NextMovePeer = function() return nil end,
                    GetMoveParent = function(s) return s._parent end,
                    GetOwnerEntity = function(s) return s._owner end,
                }
                spawnedPieces[#spawnedPieces + 1] = p
                return p
            end
            UTIL_Remove = function(e) if e then e._null = true end end
            PrecacheModel = function(m) precached[m] = true end
            Entities = { FindAllByClassname = function() return {} end }

            local W = require("winter.wardrobe")
            W.precache({})
            for _, m in ipairs({
                "models/items/blood_seeker/bloodseeker_relentless_hunter_head/bloodseeker_relentless_hunter_head.vmdl",
                "models/items/blood_seeker/bloodseeker_relentless_hunter_arms/bloodseeker_relentless_hunter_arms.vmdl",
                "models/items/blood_seeker/bloodseeker_relentless_hunter_back/bloodseeker_relentless_hunter_back.vmdl",
                "models/items/blood_seeker/bloodseeker_relentless_hunter_belt/bloodseeker_relentless_hunter_belt.vmdl",
                "models/items/blood_seeker/bloodseeker_relentless_hunter_shoulder/bloodseeker_relentless_hunter_shoulder.vmdl",
                "models/items/blood_seeker/bloodseeker_relentless_hunter_off_hand/bloodseeker_relentless_hunter_off_hand.vmdl",
                "models/items/blood_seeker/bloodseeker_relentless_hunter_weapon/bloodseeker_relentless_hunter_weapon.vmdl",
                "models/items/death_prophet/woman_of_the_snow_belt/woman_of_the_snow_belt.vmdl",
                "models/items/death_prophet/woman_of_the_snow_legs/woman_of_the_snow_legs.vmdl",
                "models/items/death_prophet/woman_of_the_snow_misc/woman_of_the_snow_misc.vmdl",
                "models/items/death_prophet/woman_of_the_snow_head/woman_of_the_snow_head.vmdl",
                "models/items/death_prophet/woman_of_the_snow_armor/woman_of_the_snow_armor.vmdl",
            }) do
                assert(precached[m], "wardrobe.precache missing approved model: " .. m)
            end

            local function makeTestUnit(name, alive, isHero)
                return {
                    _name = name, _alive = alive ~= false, _null = false, _isHero = isHero == true,
                    IsNull = function(s) return s._null end,
                    IsAlive = function(s) return s._alive and not s._null end,
                    IsRealHero = function(s) return s._isHero end,
                    GetUnitName = function(s) return s._name end,
                    GetAbsOrigin = function() return Vector(0, 0, 0) end,
                    GetModelName = function() return "models/heroes/base.vmdl" end,
                    SetOriginalModel = function() end,
                    SetModel = function() end,
                    SetRenderColor = function(s, r, g, b) s._color = { r, g, b } end,
                    FindAllModifiers = function() return {} end,
                    HasModifier = function() return false end,
                    FirstMoveChild = function() return nil end,
                    GetModifierStackCount = function() return 0 end,
                    entindex = function() return 7001 end,
                }
            end

            local bsUnit = makeTestUnit("npc_winter_blood", true, false)
            local dpUnit = makeTestUnit("npc_winter_prophet", true, false)
            W.equip(bsUnit, "blood")
            W.equip(dpUnit, "prophet")
            assert(#spawnedPieces == 0 and bsUnit.wcOutfit == nil and dpUnit.wcOutfit == nil,
                "blood/prophet must NOT spawn duplicate runtime wearables on top of KV AttachWearables")

            local svenU = makeTestUnit("npc_dota_hero_sven", true, true)
            local nativeSvenPiece = {
                _cls = "dota_item_wearable", _null = false,
                IsNull = function(s) return s._null end,
                GetClassname = function(s) return s._cls end,
                SetRenderColor = function(s, r, g, b) s._color = { r, g, b } end,
                NextMovePeer = function() return nil end,
            }
            svenU.FirstMoveChild = function() return nativeSvenPiece end
            W.equip(svenU, "sven")
            assert(svenU.wcOutfit == nil and not nativeSvenPiece:IsNull(), "Hero W.equip must preserve native wearables")
            W.setColor(svenU, 120, 180, 255)
            assert(svenU._color and svenU._color[1] == 120 and svenU._color[2] == 180 and svenU._color[3] == 255)
            assert(nativeSvenPiece._color and nativeSvenPiece._color[1] == 120 and nativeSvenPiece._color[2] == 180 and nativeSvenPiece._color[3] == 255,
                "setColor must propagate to native hero wearable children")
            W.clear(svenU)
            assert(svenU.wcColor == nil and not nativeSvenPiece:IsNull(), "W.clear must reset wcColor without deleting native wearables")

            local tintBeforeEquip = makeTestUnit("npc_winter_ursa", true, false)
            W.setColor(tintBeforeEquip, 200, 90, 40)
            assert(W.equipUnit(tintBeforeEquip) == 4)
            for _, p in ipairs(tintBeforeEquip.wcOutfit) do
                assert(p._color and p._color[1] == 200 and p._color[2] == 90 and p._color[3] == 40, "Newly spawned pieces must inherit saved wcColor")
            end
            W.clear(tintBeforeEquip)
            local nulledU = makeTestUnit("npc_winter_ursa", false, false)
            W.equipUnit(nulledU)
            local nulledPieces = nulledU.wcOutfit
            nulledU._null = true
            nulledU.GetModifierStackCount = function() error("glow must not be called on null entity") end
            nulledU.HasModifier = function() error("glow must not be called on null entity") end
            W.clear(nulledU)
            assert(nulledU.wcOutfit == nil, "W.clear must clear wcOutfit on null entity without calling glow()")
            for _, p in ipairs(nulledPieces) do assert(p:IsNull(), "W.clear must still remove cached pieces on null entity") end

            -- 3. Arena mid-round dead non-hero enemy wearable cleanup (2.5s grace window)
            package.loaded["winter.combat"] = { order = function() return true end, setup = function() end, clear = function() end }
            package.loaded["winter.arena"] = nil
            local Arena = require("winter.arena")
            local deadMob = makeTestUnit("npc_winter_ursa", true, false)
            local liveMob = makeTestUnit("npc_winter_ursa", true, false)
            local deadHero = makeTestUnit("npc_dota_hero_sven", false, true)
            local deadHeroNative = { _cls = "dota_item_wearable", _null = false, IsNull = function(s) return s._null end, GetClassname = function(s) return s._cls end, NextMovePeer = function() return nil end }
            deadHero.FirstMoveChild = function() return deadHeroNative end
            W.equipUnit(deadMob)
            W.equipUnit(liveMob)
            W.equip(deadHero, "sven")
            local deadPieces = deadMob.wcOutfit
            deadMob._alive = false
            Arena.foes = { deadMob, liveMob, deadHero }
            Arena.combatAllies = {}
            Arena.step({}, false)
            assert(deadMob.wcOutfit ~= nil, "Arena.step must keep dead enemy wearables during 2.5s death grace window")
            for _, p in ipairs(deadPieces) do assert(not p:IsNull(), "Dead enemy wearable must NOT be removed immediately on death") end
            env.advanceTime(2.4)
            Arena.step({}, false)
            assert(deadMob.wcOutfit ~= nil, "Arena.step must still keep dead enemy wearables at +2.4s")
            env.advanceTime(0.2)
            Arena.step({}, false)
            assert(deadMob.wcOutfit == nil, "Arena.step must clear wcOutfit on dead non-hero enemy after 2.5s")
            for _, p in ipairs(deadPieces) do assert(p:IsNull(), "Dead enemy wearable piece must be removed after 2.5s") end
            assert(liveMob.wcOutfit ~= nil, "Arena.step must keep wearables on alive enemy")
            assert(not deadHeroNative:IsNull(), "Arena.step must NOT strip dead real hero native wearables")
            W.clear(liveMob); W.clear(deadHero)

            -- 4. Duels reads ArenaCfg.active().combat dynamically across profiles
            package.loaded["winter.arena_cfg"] = nil
            package.loaded["winter.duels"] = nil
            local ArenaCfg = require("winter.arena_cfg")
            local Duels = require("winter.duels")
            local savedProfile = ArenaCfg.ACTIVE_PROFILE
            local placed = {}
            FindClearSpaceForUnit = function(u, pos) placed[u] = { x = pos.x, y = pos.y, z = pos.z } end
            local p0 = env.makeUnit("npc_dota_hero_sven", Vector(0, 0, 0), DOTA_TEAM_GOODGUYS, true, 0)
            local p1 = env.makeUnit("npc_dota_hero_puck", Vector(0, 0, 0), DOTA_TEAM_GOODGUYS, true, 1)
            local dTeam = { [0] = p0, [1] = p1 }
            local profOk, profErr = pcall(function()
                for _, tc in ipairs({
                    { id = "inner_3840", offX = -1050, spawn = 450 },
                    { id = "inner_5280", offX = -1350, spawn = 500 },
                    { id = "current_6000", offX = -1400, spawn = 520 },
                    { id = "enlarged_9000", offX = -2100, spawn = 650 },
                }) do
                    ArenaCfg.ACTIVE_PROFILE = tc.id
                    placed = {}
                    Duels.start(dTeam, 10, { x = 0, y = 0, z = 0 })
                    assert(placed[p0] and placed[p0].x == tc.offX - tc.spawn,
                        string.format("Duels %s p0.x expected %d, got %s", tc.id, tc.offX - tc.spawn, tostring(placed[p0] and placed[p0].x)))
                    assert(placed[p1] and placed[p1].x == tc.offX + tc.spawn,
                        string.format("Duels %s p1.x expected %d, got %s", tc.id, tc.offX + tc.spawn, tostring(placed[p1] and placed[p1].x)))
                    Duels.stop()
                end
            end)
            ArenaCfg.ACTIVE_PROFILE = savedProfile
            if not profOk then error(profErr, 0) end

            -- 5. Drow wc_drow_slide_multishot OnProjectileHit_ExtraData accepts wcPractice dummy even without winterFoe
            package.loaded["winter.pack_common"] = nil
            package.loaded["winter.second_drow"] = nil
            local X = require("winter.pack_common")
            require("winter.second_drow")
            local drow = env.makeUnit("npc_dota_hero_drow_ranger", Vector(0, 0, 0), DOTA_TEAM_GOODGUYS, true, 0)
            local dummy = env.makeUnit("npc_wc_practice", Vector(200, 0, 0), DOTA_TEAM_BADGUYS, false)
            dummy.wcPractice = true
            dummy.winterFoe = false
            local hpBefore = dummy:GetHealth()
            local msAb = setmetatable({
                _salvos = { s1 = { id = "s1", epoch = X.epoch, waveHits = {} } },
                GetCaster = function() return drow end,
            }, { __index = _G.wc_drow_slide_multishot })
            local hitRet = msAb:OnProjectileHit_ExtraData(dummy, dummy:GetAbsOrigin(), { salvoId = "s1", wave = 1, dmgPct = 100, hasFrost = 0 })
            assert(hitRet == true and dummy:GetHealth() < hpBefore, "Multishot projectile must damage wcPractice dummy without winterFoe")

            -- 6. BH hunter.lua: jin applies exact 3-slot mix counts (no math.max inflation), symmetric poison kv.stacks, & fly uses "modifier_kill"
            package.loaded["winter.modifier_wc_bh_poisons"] = nil
            local savedPoisons = {
                dot = rawget(_G, "modifier_wc_poison_dot"),
                slow = rawget(_G, "modifier_wc_poison_slow"),
                vuln = rawget(_G, "modifier_wc_poison_vuln"),
            }
            require("winter.modifier_wc_bh_poisons")
            local function makeModInst(clsTbl, parent, caster)
                local inst = setmetatable({
                    _stacks = 0,
                    GetParent = function() return parent end,
                    GetCaster = function() return caster end,
                    GetAbility = function() return nil end,
                    SetStackCount = function(s, c) s._stacks = c end,
                    GetStackCount = function(s) return s._stacks end,
                    StartIntervalThink = function() end,
                }, { __index = clsTbl })
                return inst
            end
            package.loaded["winter.hunter"] = nil
            local BH = require("winter.hunter")
            local bhHero = env.makeUnit("npc_dota_hero_bounty_hunter", Vector(0, 0, 0), DOTA_TEAM_GOODGUYS, true, 0)
            bhHero.PassivesDisabled = function() return false end
            bhHero.GetCurrentActiveAbility = function() return nil end
            bhHero.GetAverageTrueAttackDamage = function() return 100 end
            bhHero.HasScepter = function() return false end
            local jinAb = bhHero:AddAbility("bounty_hunter_jinada")
            jinAb:SetLevel(1)
            jinAb.IsCooldownReady = function() return true end
            jinAb.GetAutoCastState = function() return true end
            local tossOrig = bhHero:AddAbility("bounty_hunter_shuriken_toss")
            tossOrig:SetLevel(1)
            tossOrig._specials = { speed = 1000, bonus_damage = 50, bounce_aoe = 1200, slow_duration = 0.5, passthrough_width = 175 }
            tossOrig.GetSpecialValueFor = function(s, k) return s._specials[k] or 0 end
            local bhTarget = env.makeUnit("npc_winter_wolf", Vector(150, 0, 0), DOTA_TEAM_BADGUYS, false)
            bhTarget.winterFoe = true
            bhTarget.IsMagicImmune = function() return false end
            bhTarget.TriggerSpellAbsorb = function() return false end
            local bhTarget2 = env.makeUnit("npc_winter_wolf", Vector(350, 0, 0), DOTA_TEAM_BADGUYS, false)
            bhTarget2.winterFoe = true
            bhTarget2.IsMagicImmune = function() return false end
            bhTarget2.TriggerSpellAbsorb = function() return false end
            -- Verify symmetric OnCreated/OnRefresh kv.stacks across all 3 modifiers
            local dotM = makeModInst(_G.modifier_wc_poison_dot, bhTarget, bhHero)
            dotM:OnCreated({ duration = 4.0, stacks = 3 })
            assert(dotM:GetStackCount() == 3, "modifier_wc_poison_dot:OnCreated must apply kv.stacks=3")
            dotM:OnRefresh({ duration = 4.0, stacks = 1 })
            assert(dotM:GetStackCount() == 1, "modifier_wc_poison_dot:OnRefresh must update to exact kv.stacks=1")
            local slowM = makeModInst(_G.modifier_wc_poison_slow, bhTarget, bhHero)
            slowM:OnCreated({ duration = 4.0, stacks = 2 })
            assert(slowM:GetStackCount() == 2 and slowM:GetModifierMoveSpeedBonus_Percentage() == -30 and slowM:GetModifierAttackSpeedBonus_Constant() == -30,
                "modifier_wc_poison_slow:OnCreated must apply kv.stacks=2")
            slowM:OnRefresh({ duration = 4.0, stacks = 1 })
            assert(slowM:GetStackCount() == 1 and slowM:GetModifierMoveSpeedBonus_Percentage() == -15 and slowM:GetModifierAttackSpeedBonus_Constant() == -15,
                "modifier_wc_poison_slow:OnRefresh must update to exact kv.stacks=1")
            local vulnM = makeModInst(_G.modifier_wc_poison_vuln, bhTarget, bhHero)
            vulnM:OnCreated({ duration = 4.0, stacks = 2 })
            assert(vulnM:GetStackCount() == 2 and vulnM:GetModifierIncomingDamage_Percentage() == 20,
                "modifier_wc_poison_vuln:OnCreated must apply kv.stacks=2")
            vulnM:OnRefresh({ duration = 4.0, stacks = 1 })
            assert(vulnM:GetStackCount() == 1 and vulnM:GetModifierIncomingDamage_Percentage() == 10,
                "modifier_wc_poison_vuln:OnRefresh must update to exact kv.stacks=1")
            rawset(_G, "modifier_wc_poison_dot", savedPoisons.dot)
            rawset(_G, "modifier_wc_poison_slow", savedPoisons.slow)
            rawset(_G, "modifier_wc_poison_vuln", savedPoisons.vuln)

            local bhMod = {
                kind = "bounty_hunter", h = bhHero, on = { 1, 1, 1, 0 }, marks = { [bhTarget2] = env.getTime() + 10 },
                mix = { 1, 1, 1 }, record = function() end,
                IsNull = function() return false end,
                has = function(s, k, i) return s.kind == k and s.on[i] == 1 end,
            }
            BH.start(bhMod, { target = bhTarget, record = 1 })
            BH.landed(bhMod, { target = bhTarget, record = 1 })
            assert(bhTarget:FindModifierByName("modifier_wc_poison_dot"):GetStackCount() == 3, "Initial 3x DoT mix must apply 3 stacks")
            bhMod.mix = { 1, 2, 2 }
            BH.start(bhMod, { target = bhTarget, record = 2 })
            BH.landed(bhMod, { target = bhTarget, record = 2 })
            assert(bhTarget:FindModifierByName("modifier_wc_poison_dot"):GetStackCount() == 1,
                "Switching mix 3x DoT -> 1x DoT+2x Slow must set DoT stacks to exact mix count 1 (no math.max inflation)")
            assert(bhTarget:FindModifierByName("modifier_wc_poison_slow"):GetStackCount() == 2,
                "Switching mix 3x DoT -> 1x DoT+2x Slow must apply 2 Slow stacks")

            local thinkerCalls, unitAnchorCalls = 0, 0
            local origCreate = CreateUnitByName
            CreateModifierThinker = function(caster, ab, modName, kvTbl, pos)
                thinkerCalls = thinkerCalls + 1
                assert(modName == "modifier_kill" and kvTbl and kvTbl.duration == 8.0, "CreateModifierThinker anchor must pass 'modifier_kill' and duration=8.0")
                return {
                    _pos = pos, _null = false,
                    IsNull = function(s) return s._null end,
                    SetAbsOrigin = function(s, p) s._pos = p end,
                    GetAbsOrigin = function(s) return s._pos end,
                }
            end
            CreateUnitByName = function(unitName, ...)
                if unitName == "npc_dota_thinker" then unitAnchorCalls = unitAnchorCalls + 1 end
                return origCreate(unitName, ...)
            end
            local prevAll = X.all
            X.all = function() return { bhTarget2 } end
            local wcTossAb = setmetatable({
                IsNull = function() return false end,
                GetCaster = function() return bhHero end,
                GetCursorTarget = function() return bhTarget end,
            }, { __index = _G.wc_toss })
            local origBhFind = bhHero.FindModifierByName
            bhHero.FindModifierByName = function(s, n)
                if n == "modifier_winter_gifts" then return bhMod end
                return origBhFind and origBhFind(s, n) or nil
            end
            local origApply = ApplyDamage
            ApplyDamage = function(spec)
                local d = origApply(spec)
                if spec and spec.victim == bhTarget then
                    bhTarget._alive = false
                    bhTarget._hp = 0
                end
                return d
            end
            bhTarget:SetHealth(10)
            wcTossAb:OnSpellStart()
            wcTossAb:OnProjectileHit_ExtraData(bhTarget, bhTarget:GetAbsOrigin(), { flight = wcTossAb.serial })
            assert(thinkerCalls == 1 and unitAnchorCalls == 0, "Dead-target bounce anchor must prefer CreateModifierThinker")
            CreateModifierThinker = function() error("engine rejects nil") end
            bhTarget:RespawnHero()
            bhTarget:SetHealth(10)
            bhMod.marks[bhTarget2] = env.getTime() + 10
            wcTossAb:OnSpellStart()
            wcTossAb:OnProjectileHit_ExtraData(bhTarget, bhTarget:GetAbsOrigin(), { flight = wcTossAb.serial })
            ApplyDamage = origApply
            assert(unitAnchorCalls == 1, "Dead-target bounce anchor must fall back to CreateUnitByName('npc_dota_thinker') if CreateModifierThinker errors")
            X.all = prevAll
            CreateUnitByName = origCreate
            BH.cleanup(bhMod)

            -- 7. Meepo wearables: flung KV-equipped npc_winter_meepo arcEnt skips duplicate runtime wearables; stage-1 MegaMeepo swaps cleanly to native KV npc_winter_meepo (0 SetModel, 0 runtime equipUnit)
            package.loaded["winter.encounters.meepo"] = nil
            local Meepo = require("winter.encounters.meepo")
            local mega = env.makeUnit("npc_winter_megameepo", Vector(0, 0, 0), DOTA_TEAM_BADGUYS, false)
            mega.wc = "megameepo"
            mega.SetOriginalModel = function(s, m) s._origModel = m end
            mega.SetModel = function(s, m) s._model = m end
            Meepo.setupMega(mega)
            local okF1, _, rec1 = Meepo.castMegaFling(mega, p0, false)
            assert(okF1 and rec1 and rec1.arcEnt and rec1.arcEnt.wcOutfit == nil and rec1.arcOutfit == nil,
                "Thrown KV-equipped npc_winter_meepo arcEnt must not spawn duplicate runtime wearables")
            rec1.arcEnt._null = true
            Meepo.clearAll()
            assert(rec1.cleaned == true, "Meepo.clearAll must clean active fling record even when arcEnt is null")
            Meepo.setupMega(mega)
            local stMega = Meepo.runtime.megaState[mega]
            stMega.stack = 2
            local okF2, _, rec2 = Meepo.castMegaFling(mega, p0, false)
            assert(okF2 and mega._origModel == nil and mega._model == nil and mega.wcOutfit == nil and mega:IsNull(),
                "Stage-1 MegaMeepo must cleanly replace mega with native KV npc_winter_meepo (0 SetModel/equipUnit)")
            assert(rec2 and rec2.owner and rec2.owner ~= mega and rec2.owner:GetUnitName() == "npc_winter_meepo" and rec2.owner.wc == "meepo",
                "Stage-1 MegaMeepo replacement must be a live KV npc_winter_meepo owning rec2")
            Meepo.onUnitDied(rec2.owner)
            Meepo.clearAll()
            if rec2 and rec2.arcOutfit then
                for _, piece in ipairs(rec2.arcOutfit) do assert(piece:IsNull(), "rec2 arcEnt wearables leaked") end
            end
        end)

        for _, k in ipairs(gKeys) do rawset(_G, k, savedG[k]) end
        for _, k in ipairs(mKeys) do package.loaded[k] = savedLoaded[k] end
        if not testOk then error(testErr, 0) end
    end)
    record(ok and "PASS" or "FAIL", "L2_ROSTER_FIXES_PARITY",
        ok and "Primeval Predator 22806..22812, Winter Revenant 9657..9687, no double outfit, Ogre SoundSet Melee, Tiny stone, setColor, Arena 2.5s dead-enemy grace+cleanup, Duels ArenaCfg, Drow wcPractice, BH exact 3-slot mix + symmetric poison kv.stacks + modifier_kill anchor, Meepo arcOutfit & onUnitDied & stage-1 wearables passed" or tostring(err))
end

-- ============================================================================
-- L2_CLIENT_VM_ABILITY_PROXIES: Every wc_* Lua ability class under Client VM
-- with stripped C_DOTABaseAbility proxy (no server-only getters) & nil caster
-- ============================================================================
do
    local ok, err = pcall(function()
        local savedIsServer = rawget(_G, "IsServer")
        local savedIsClient = rawget(_G, "IsClient")
        local savedLoaded = {}
        for k, v in pairs(package.loaded) do savedLoaded[k] = v end
        local savedWc = {}
        for k, v in pairs(_G) do
            if type(k) == "string" and k:match("^wc_") then savedWc[k] = v end
        end

        local testedClasses = {}
        local failures = {}

        local runOk, runErr = pcall(function()
            -- Load all ability-defining addon scripts under mock server env first so all wc_* classes register in _G.
            installMockDota()
            for _, modName in ipairs({ "wc_pack", "wc_second", "wc_third", "wc_roster", "winter.brewmaster_cyclic", "winter.wc_lasso_release" }) do
                package.loaded[modName] = nil
                require(modName)
            end

            -- Now switch to Client VM and strip server-only methods from C_DOTABaseAbility & hero proxies.
            rawset(_G, "IsServer", function() return false end)
            rawset(_G, "IsClient", function() return true end)

            local strippedAbilityProxy = {
                IsNull = function() return false end,
                GetLevel = function() return 1 end,
                GetSpecialValueFor = function() return 0 end,
                -- Explicitly absent in Source 2 Client VM C_DOTABaseAbility:
                GetManaCost = nil,
                GetCastRange = nil,
                GetCooldown = nil,
                GetChannelTime = nil,
            }
            local symMod = {
                IsNull = function() return false end,
                GetStackCount = function() return 5 end,
                GetTexture = function() return "juggernaut_omni_slash" end,
            }
            local function makeClientHero(withSymmetry)
                return {
                    IsNull = function() return false end,
                    IsAlive = function() return true end,
                    GetTeamNumber = function() return DOTA_TEAM_GOODGUYS end,
                    GetPlayerOwnerID = function() return 0 end,
                    HasScepter = function() return false end,
                    HasModifier = function() return false end,
                    GetCastRangeBonus = nil,
                    GetMaxHealth = function() return 1000 end,
                    GetMaxMana = function() return 500 end,
                    GetHealth = function() return 1000 end,
                    GetMana = function() return 500 end,
                    FindAbilityByName = function() return strippedAbilityProxy end,
                    FindModifierByName = function(_, name)
                        if withSymmetry and name == "modifier_wc_symmetry" then return symMod end
                        if name == "modifier_wc_stance" then return symMod end
                        return nil
                    end,
                }
            end

            local function isAbilityClass(tbl)
                if type(tbl) ~= "table" then return false end
                local markerMethods = {
                    "OnSpellStart", "GetManaCost", "GetCooldown", "GetCastRange",
                    "GetChannelTime", "GetAbilityTextureName",
                    "CastFilterResult", "CastFilterResultTarget", "CastFilterResultLocation",
                }
                for _, m in ipairs(markerMethods) do
                    if type(tbl[m]) == "function" then return true end
                end
                return false
            end

            local keys = {}
            for k, v in pairs(_G) do
                if type(k) == "string" and k:match("^wc_") and isAbilityClass(v) then
                    keys[#keys + 1] = k
                end
            end
            table.sort(keys)
            assert(#keys >= 30, "Expected at least 30 wc_* ability classes, discovered " .. #keys)

            local methodSpecs = {
                { name = "GetManaCost", args = { 0 }, expect = "number" },
                { name = "GetCooldown", args = { 0 }, expect = "number" },
                { name = "GetCastRange", args = { Vector(0, 0, 0), nil }, expect = "number" },
                { name = "GetChannelTime", args = {}, expect = "number" },
                { name = "GetAbilityTextureName", args = {}, expect = "string" },
                { name = "CastFilterResultTarget", args = { nil }, expect = "number" },
                { name = "CastFilterResultLocation", args = { Vector(0, 0, 0) }, expect = "number" },
                { name = "CastFilterResult", args = {}, expect = "number" },
            }

            local scenarios = {
                { label = "stripped_proxy", caster = makeClientHero(false) },
                { label = "stripped_symmetry", caster = makeClientHero(true) },
                { label = "nil_caster", caster = nil },
            }

            for _, name in ipairs(keys) do
                local cls = _G[name]
                testedClasses[#testedClasses + 1] = name
                for _, sc in ipairs(scenarios) do
                    local inst = setmetatable({
                        BaseClass = nil,
                        IsNull = function() return false end,
                        GetAbilityName = function() return name end,
                        GetLevel = function() return 1 end,
                        GetCaster = function() return sc.caster end,
                    }, { __index = cls })
                    for _, spec in ipairs(methodSpecs) do
                        local fn = inst[spec.name]
                        if type(fn) == "function" then
                            local callOk, ret = pcall(fn, inst, spec.args[1], spec.args[2])
                            if not callOk then
                                failures[#failures + 1] = string.format("%s:%s [%s] threw: %s", name, spec.name, sc.label, tostring(ret))
                            elseif type(ret) ~= spec.expect then
                                failures[#failures + 1] = string.format("%s:%s [%s] expected %s, got %s (%s)", name, spec.name, sc.label, spec.expect, type(ret), tostring(ret))
                            end
                        end
                    end
                end
            end
        end)

        rawset(_G, "IsServer", savedIsServer)
        rawset(_G, "IsClient", savedIsClient)
        for k in pairs(_G) do
            if type(k) == "string" and k:match("^wc_") and savedWc[k] == nil then rawset(_G, k, nil) end
        end
        for k, v in pairs(savedWc) do rawset(_G, k, v) end
        for k in pairs(package.loaded) do
            if savedLoaded[k] == nil then package.loaded[k] = nil end
        end
        for k, v in pairs(savedLoaded) do package.loaded[k] = v end

        if not runOk then error(runErr, 0) end
        if #failures > 0 then
            error(string.format("%d Client-VM ability proxy failure(s) across %d wc_* classes: %s", #failures, #testedClasses, table.concat(failures, " | ")), 0)
        end
        _G.__wcClientVmProxyCount = #testedClasses
    end)
    local cnt = rawget(_G, "__wcClientVmProxyCount") or 0
    rawset(_G, "__wcClientVmProxyCount", nil)
    record(ok and "PASS" or "FAIL", "L2_CLIENT_VM_ABILITY_PROXIES",
        ok and string.format("Verified %d wc_* ability classes under Client VM (stripped C_DOTABaseAbility proxy, symmetry proxy without GetCastRangeBonus, nil caster) with 0 errors", cnt) or tostring(err))
end

-- ============================================================================
-- L2_PANORAMA_JS_HYGIENE: Static Panorama JS guardrails on winter.js
-- ============================================================================
do
    local ok, err = pcall(function()
        local jsPath = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js"
        local f = io.open(jsPath, "rb")
        assert(f, "Missing Panorama JS file: " .. jsPath)
        local src = f:read("*a")
        f:close()
        assert(src and #src > 0, "Empty Panorama JS file: " .. jsPath)

        local gradMatch = src:match("style%.backgroundColor%s*=%s*[\"']gradient%(")
        assert(not gradMatch, "Forbidden Panorama JS pattern style.backgroundColor='gradient(...)' found: " .. tostring(gradMatch))

        local wrongHeroApi = src:match("Players%.GetPlayerHeroEntity%(")
        assert(not wrongHeroApi, "Forbidden API Players.GetPlayerHeroEntity( found (must use GetPlayerHeroEntityIndex)")

        assert(src:find("GetLocalPlayerPortraitUnit", 1, true), "Missing required portrait-scoped HUD guard GetLocalPlayerPortraitUnit in winter.js")
    end)
    record(ok and "PASS" or "FAIL", "L2_PANORAMA_JS_HYGIENE",
        ok and "winter.js passed Panorama JS hygiene (0 gradient backgroundColor, 0 Players.GetPlayerHeroEntity, GetLocalPlayerPortraitUnit present)" or tostring(err))
end

-- ============================================================================
-- L2_JUGGERNAUT_SF9_COUNTER_HEAL: juggernaut_9 counterattack lifesteal guard
-- ============================================================================
do
    local ok, err = pcall(function()
        local savedLoaded = {}
        for k, v in pairs(package.loaded) do savedLoaded[k] = v end
        local savedRoll = rawget(_G, "RollPercentage")
        local runOk, runErr = pcall(function()
            local env = installMockDota()
            rawset(_G, "RollPercentage", function(pct) return (pct or 0) >= 100 end)
            local sfVal = 20
            package.loaded["winter.snowflakes"] = {
                getStat = function(_, key)
                    if key == "juggernaut_9" then return sfVal end
                    return 0
                end,
            }
            package.loaded["winter.pack_common"] = nil
            package.loaded["winter.swordsman"] = nil
            local J = require("winter.swordsman")
            local hero = env.makeUnit("npc_dota_hero_juggernaut", Vector(0, 0, 0), DOTA_TEAM_GOODGUYS, true, 0)
            local foe = env.makeUnit("npc_winter_wolf", Vector(100, 0, 0), DOTA_TEAM_BADGUYS, false)
            foe.winterFoe = true
            local healed = {}
            hero.Heal = function(s, amt, ab) healed[#healed + 1] = { amt = amt, ab = ab }; s:SetHealth(math.min(s:GetMaxHealth(), s:GetHealth() + amt)) end
            hero.GetAttackTarget = function() return foe end
            hero.IsStunned = function() return false end
            hero.IsDisarmed = function() return false end
            hero.PassivesDisabled = function() return false end
            hero.StartGesture = function() end
            local shouldError = false
            hero.PerformAttack = function(_, tgt)
                if shouldError then error("mock performattack failure") end
                tgt:SetHealth(math.max(0, tgt:GetHealth() - 150))
            end
            hero:AddNewModifier(hero, nil, "modifier_wc_stance", {})
            local danceAb = hero:AddAbility("wc_dance")
            local m = { kind = "juggernaut", h = hero, on = { 1, 1, 1, 1 }, stance = 1, counter = -1, chain = 0 }

            -- 1. Regular attack by Juggernaut must NEVER trigger counter-heal.
            J.landed(m, { attacker = hero, target = foe, record = 1 })
            assert(#healed == 0, "Regular attack must not trigger juggernaut_9 counter-heal")

            -- 2. Stance 1 counterattack dealing 150 dmg with 20% juggernaut_9 heals 30 HP & clears m.reply/wcReply.
            hero:SetHealth(hero:GetMaxHealth() - 200)
            J.landed(m, { attacker = foe, target = hero, record = 2 })
            assert(#healed == 1 and math.abs(healed[1].amt - 30) < 0.001 and healed[1].ab == danceAb,
                "Expected juggernaut_9 counter-heal of 30 (20% of 150 dmg), got " .. tostring(healed[1] and healed[1].amt))
            assert(m.reply == nil and hero.wcReply == nil, "m.reply and wcReply must be cleared after counterattack")

            -- 3. Error inside PerformAttack still clears m.reply and wcReply and does not heal.
            m.counter = -1
            shouldError = true
            local errOk = pcall(J.landed, m, { attacker = foe, target = hero, record = 3 })
            assert(not errOk, "PerformAttack error must propagate")
            assert(m.reply == nil and hero.wcReply == nil, "m.reply and wcReply must be cleared on PerformAttack error")
            assert(#healed == 1, "Failed counterattack must not heal")

            -- 4. Zero juggernaut_9 does not heal.
            sfVal = 0
            shouldError = false
            m.counter = -1
            J.landed(m, { attacker = foe, target = hero, record = 4 })
            assert(#healed == 1, "Zero juggernaut_9 must not heal on counterattack")
        end)
        rawset(_G, "RollPercentage", savedRoll)
        for k in pairs(package.loaded) do
            if savedLoaded[k] == nil then package.loaded[k] = nil end
        end
        for k, v in pairs(savedLoaded) do package.loaded[k] = v end
        if not runOk then error(runErr, 0) end
    end)
    record(ok and "PASS" or "FAIL", "L2_JUGGERNAUT_SF9_COUNTER_HEAL",
        ok and "juggernaut_9 heals actualDmg*pct/100 on Stance 1 counterattack, skips regular/zero-stat attacks, clears m.reply/wcReply on success & error" or tostring(err))
end

print(string.format("--- L2_MOCK_LUA Summary: %d FAIL, %d WARN, %d PASS ---", failCount, warnCount, passCount))
if jsonOutPath then writeJsonReport(jsonOutPath, results, passCount, failCount, warnCount) end
if failCount > 0 then os.exit(1) end
os.exit(0)
