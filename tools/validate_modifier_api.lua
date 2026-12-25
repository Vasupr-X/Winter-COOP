-- Winter Coop L1 Valve Modifier API Contract Validator (Lua 5.1 / LuaJIT)
-- Verifies every MODIFIER_PROPERTY_* and MODIFIER_EVENT_* declared inside
-- DeclareFunctions() or R.mod(...) exists in tools/schemas/dota_modifier_api.json
-- and has the exact Valve callback method defined on that modifier class.
-- Usage: <luajit|lua5.1> tools/validate_modifier_api.lua <repoRoot> [--schema <path>] [--json <path>]

local function parseArgs(argv)
    local opts = { repoRoot = ".", schema = nil, jsonOut = nil }
    local i = 1
    while i <= #argv do
        local a = argv[i]
        if a == "--schema" then
            i = i + 1
            opts.schema = argv[i]
        elseif a == "--json" then
            i = i + 1
            opts.jsonOut = argv[i]
        elseif not a:match("^%-%-") then
            opts.repoRoot = a
        end
        i = i + 1
    end
    return opts
end

local scriptPath = (arg and arg[0] or "tools/validate_modifier_api.lua"):gsub("\\", "/")
local scriptDir = scriptPath:match("^(.*)/[^/]+$") or "."
local opts = parseArgs(arg or {})
local repoRoot = opts.repoRoot:gsub("\\", "/"):gsub("/+$", "")
local schemaPath = opts.schema or (scriptDir .. "/schemas/dota_modifier_api.json")
local vscripts = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"

-- Minimal strict JSON decoder (Lua 5.1 / LuaJIT, zero external dependencies)
local function decodeJson(str)
    local pos, len = 1, #str
    local function skipWs()
        while pos <= len do
            local c = str:byte(pos)
            if c == 32 or c == 9 or c == 10 or c == 13 then pos = pos + 1
            else break end
        end
    end
    local parseValue
    local function parseString()
        if str:sub(pos, pos) ~= '"' then error("Expected '\"' at " .. pos) end
        pos = pos + 1
        local buf = {}
        while pos <= len do
            local ch = str:sub(pos, pos)
            if ch == '"' then pos = pos + 1; return table.concat(buf) end
            if ch == "\\" then
                local esc = str:sub(pos + 1, pos + 1)
                if esc == '"' or esc == "\\" or esc == "/" then buf[#buf + 1] = esc; pos = pos + 2
                elseif esc == "n" then buf[#buf + 1] = "\n"; pos = pos + 2
                elseif esc == "r" then buf[#buf + 1] = "\r"; pos = pos + 2
                elseif esc == "t" then buf[#buf + 1] = "\t"; pos = pos + 2
                elseif esc == "b" then buf[#buf + 1] = "\b"; pos = pos + 2
                elseif esc == "f" then buf[#buf + 1] = "\f"; pos = pos + 2
                elseif esc == "u" then buf[#buf + 1] = "?"; pos = pos + 6
                else error("Invalid escape at " .. pos) end
            else
                buf[#buf + 1] = ch
                pos = pos + 1
            end
        end
        error("Unterminated string")
    end
    local function parseArray()
        pos = pos + 1
        local arr = {}
        skipWs()
        if str:sub(pos, pos) == "]" then pos = pos + 1; return arr end
        while true do
            skipWs()
            arr[#arr + 1] = parseValue()
            skipWs()
            local sep = str:sub(pos, pos)
            if sep == "]" then pos = pos + 1; return arr end
            if sep ~= "," then error("Expected ',' or ']' at " .. pos) end
            pos = pos + 1
        end
    end
    local function parseObject()
        pos = pos + 1
        local obj = {}
        skipWs()
        if str:sub(pos, pos) == "}" then pos = pos + 1; return obj end
        while true do
            skipWs()
            local k = parseString()
            skipWs()
            if str:sub(pos, pos) ~= ":" then error("Expected ':' at " .. pos) end
            pos = pos + 1
            skipWs()
            obj[k] = parseValue()
            skipWs()
            local sep = str:sub(pos, pos)
            if sep == "}" then pos = pos + 1; return obj end
            if sep ~= "," then error("Expected ',' or '}' at " .. pos) end
            pos = pos + 1
        end
    end
    parseValue = function()
        skipWs()
        local ch = str:sub(pos, pos)
        if ch == '"' then return parseString()
        elseif ch == "{" then return parseObject()
        elseif ch == "[" then return parseArray()
        elseif str:sub(pos, pos + 3) == "true" then pos = pos + 4; return true
        elseif str:sub(pos, pos + 4) == "false" then pos = pos + 5; return false
        elseif str:sub(pos, pos + 3) == "null" then pos = pos + 4; return nil
        else
            local num = str:match("^%-?%d+%.?%d*[eE]?[%+%-]?%d*", pos)
            if num and #num > 0 then pos = pos + #num; return tonumber(num) end
            error("Unexpected token at " .. pos .. ": " .. str:sub(pos, pos + 16))
        end
    end
    local val = parseValue()
    skipWs()
    return val
end

local function jsonEscape(s)
    return (tostring(s or "")
        :gsub("\\", "\\\\")
        :gsub('"', '\\"')
        :gsub("\r", "\\r")
        :gsub("\n", "\\n")
        :gsub("\t", "\\t"))
end

local function writeJsonFindings(path, findings, passCount, failCount)
    local out = {}
    out[#out + 1] = "{"
    out[#out + 1] = string.format('  "pass": %d,', passCount)
    out[#out + 1] = string.format('  "fail": %d,', failCount)
    out[#out + 1] = '  "findings": ['
    for i, f in ipairs(findings) do
        local comma = (i < #findings) and "," or ""
        out[#out + 1] = string.format(
            '    {"severity":"%s","ruleId":"%s","location":"%s","message":"%s"}%s',
            jsonEscape(f.severity),
            jsonEscape(f.ruleId),
            jsonEscape(f.location),
            jsonEscape(f.message),
            comma
        )
    end
    out[#out + 1] = "  ]"
    out[#out + 1] = "}"
    local fh = assert(io.open(path, "wb"))
    fh:write(table.concat(out, "\n") .. "\n")
    fh:close()
end

-- Load Valve modifier API schema
local sfh = io.open(schemaPath, "rb")
if not sfh then
    print("[FAIL] L1_MODIFIER_API_CONTRACT [" .. schemaPath .. "]: Schema file not found")
    os.exit(2)
end
local schemaText = sfh:read("*a")
sfh:close()
local okSchema, schema = pcall(decodeJson, schemaText)
if not okSchema or type(schema) ~= "table" or type(schema.properties) ~= "table" or type(schema.events) ~= "table" then
    print("[FAIL] L1_MODIFIER_API_CONTRACT [" .. schemaPath .. "]: Invalid schema JSON: " .. tostring(schema))
    os.exit(2)
end

-- Strip Lua comments while preserving strings and newlines (so line numbers stay exact)
local function stripLuaComments(src)
    local out = {}
    local i, n = 1, #src
    while i <= n do
        local ch = src:sub(i, i)
        if ch == '"' or ch == "'" then
            local quote = ch
            local start = i
            i = i + 1
            while i <= n do
                local c = src:sub(i, i)
                if c == "\\" then i = i + 2
                elseif c == quote then i = i + 1; break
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
                local chunk = src:sub(i, stop)
                out[#out + 1] = chunk:gsub("[^\n]", " ")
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

local function lineOfOffset(text, offset)
    local line = 1
    local i = 1
    while true do
        local nl = text:find("\n", i, true)
        if not nl or nl >= offset then return line end
        line = line + 1
        i = nl + 1
    end
end

local function listLuaFiles(dir)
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

-- Extract balanced {...} starting at openIdx
local function extractBraced(text, openIdx)
    if text:sub(openIdx, openIdx) ~= "{" then return nil, openIdx end
    local depth = 0
    local i, n = openIdx, #text
    while i <= n do
        local c = text:sub(i, i)
        if c == '"' or c == "'" then
            local q = c
            i = i + 1
            while i <= n do
                local ch = text:sub(i, i)
                if ch == "\\" then i = i + 2
                elseif ch == q then i = i + 1; break
                else i = i + 1 end
            end
        else
            if c == "{" then depth = depth + 1
            elseif c == "}" then
                depth = depth - 1
                if depth == 0 then return text:sub(openIdx, i), i end
            end
            i = i + 1
        end
    end
    return nil, n
end

-- Extract function body ending at matching 'end'
local function extractFunctionBody(text, startAfterHeader)
    local i, n = startAfterHeader, #text
    local depth = 1
    while i <= n do
        local s, e, word = text:find("([%a_][%w_]*)", i)
        if not s then return text:sub(startAfterHeader), n end
        local prevChar = (s > 1) and text:sub(s - 1, s - 1) or " "
        local isIdentPart = prevChar:match("[%.:]") ~= nil
        if not isIdentPart then
            if word == "function" or word == "if" or word == "for" or word == "while" or word == "repeat" then
                depth = depth + 1
            elseif word == "do" then
                -- Skip 'do' paired with preceding for/while; only standalone 'do' opens a new block
                -- Simple heuristic: track pending header keywords separately if needed.
                -- Since DeclareFunctions rarely uses standalone 'do', check if preceding text on line has for/while.
                local lineStart = s
                while lineStart > 1 and text:sub(lineStart - 1, lineStart - 1) ~= "\n" do lineStart = lineStart - 1 end
                local prefix = text:sub(lineStart, s - 1)
                if not prefix:match("%f[%a](for|while)%f[%A]") and not prefix:match("%b()") then
                    -- ignore paired do unless clearly standalone
                end
            elseif word == "end" or word == "until" then
                depth = depth - 1
                if depth == 0 then
                    return text:sub(startAfterHeader, s - 1), e
                end
            end
        end
        i = e + 1
    end
    return text:sub(startAfterHeader), n
end

-- Build alias equivalence groups within a file: aliasName -> set of names (including itself)
local function buildAliasGroups(clean)
    local parent = {}
    local function find(x)
        if not parent[x] then parent[x] = x end
        while parent[x] ~= x do
            parent[x] = parent[parent[x]]
            x = parent[x]
        end
        return x
    end
    local function union(a, b)
        if not a or not b or a == "" or b == "" then return end
        local ra, rb = find(a), find(b)
        if ra ~= rb then parent[ra] = rb end
    end
    -- local M = modifier_wc_foo (or local Shield = modifier_wc_ogre_frost_shield)
    for lhs, rhs in clean:gmatch("%f[%a]local%s+([%a_][%w_]*)%s*=%s*([%a_][%w_]*)%f[^%w_]") do
        if rhs:match("^modifier_") or lhs:match("^modifier_") then
            union(lhs, rhs)
        end
    end
    -- modifier_wc_foo = M
    for lhs, rhs in clean:gmatch("([%a_][%w_]*)%s*=%s*([%a_][%w_]*)%f[^%w_]") do
        if (lhs:match("^modifier_") or rhs:match("^modifier_")) and rhs ~= "class" and rhs ~= "nil" and rhs ~= "true" and rhs ~= "false" then
            if lhs:match("^modifier_") and rhs:match("^modifier_") then
                -- Skip chaining distinct modifier globals
            else
                union(lhs, rhs)
            end
        end
    end
    -- local sym = R.mod("symmetry", ...) -> link sym to modifier_wc_symmetry
    for lhs, modSuffix in clean:gmatch("%f[%a]local%s+([%a_][%w_]*)%s*=%s*[%a_][%w_]*%.mod%s*%(%s*[\"']([%w_]+)[\"']") do
        union(lhs, "modifier_wc_" .. modSuffix)
    end
    local groups = {}
    for name in pairs(parent) do
        local r = find(name)
        groups[r] = groups[r] or {}
        groups[r][name] = true
    end
    return function(name)
        if not parent[name] then return { [name] = true } end
        return groups[find(name)]
    end
end

-- Collect all methods defined in a file per class/table name
local function collectMethods(clean)
    local methods = {}
    local function add(cls, meth)
        methods[cls] = methods[cls] or {}
        methods[cls][meth] = true
    end
    for cls, meth in clean:gmatch("function%s+([%a_][%w_]*)%s*[:%.]%s*([%a_][%w_]*)%s*%(") do
        add(cls, meth)
    end
    for cls, meth in clean:gmatch("([%a_][%w_]*)%.([%a_][%w_]*)%s*=%s*function%s*%(") do
        add(cls, meth)
    end
    return methods
end

local function findNearMiss(aliasSet, methodsByCls, expected)
    local prefix = expected:gsub("_.*$", ""):lower()
    for name in pairs(aliasSet) do
        local tbl = methodsByCls[name]
        if tbl then
            for meth in pairs(tbl) do
                if meth ~= expected and (meth:lower():find(prefix, 1, true) == 1 or expected:lower():find(meth:lower(), 1, true) == 1) then
                    return meth
                end
            end
        end
    end
    return nil
end

local function hasMethod(aliasSet, methodsByCls, expected)
    for name in pairs(aliasSet) do
        local tbl = methodsByCls[name]
        if tbl and tbl[expected] then return true end
    end
    return false
end

local findings = {}
local passCount, failCount = 0, 0
local function record(sev, loc, msg)
    findings[#findings + 1] = { severity = sev, ruleId = "L1_MODIFIER_API_CONTRACT", location = loc, message = msg }
    if sev == "FAIL" then failCount = failCount + 1 else passCount = passCount + 1 end
    print(string.format("[%s] L1_MODIFIER_API_CONTRACT [%s]: %s", sev, loc, msg))
end

local function lookupExpected(enumName)
    if enumName:match("^MODIFIER_PROPERTY_") then
        return schema.properties[enumName], "property"
    elseif enumName:match("^MODIFIER_EVENT_") then
        return schema.events[enumName], "event"
    end
    return nil, nil
end

local files = listLuaFiles(vscripts)
local checkedDeclarations = 0
local checkedEnums = 0

for _, fullPath in ipairs(files) do
    local fh = io.open(fullPath, "rb")
    if fh then
        local raw = fh:read("*a")
        fh:close()
        local rel = fullPath
        if fullPath:sub(1, #repoRoot + 1):lower() == (repoRoot .. "/"):lower() then
            rel = fullPath:sub(#repoRoot + 2)
        end
        if not rel:match("check_[^/]*%.lua$") then
            local clean = stripLuaComments(raw)
            local getAliases = buildAliasGroups(clean)
            local methodsByCls = collectMethods(clean)

            -- 1) Standard function <cls>:DeclareFunctions() ... end
            local searchPos = 1
            while true do
                local s, e, cls = clean:find("function%s+([%a_][%w_]*)%s*[:%.]%s*DeclareFunctions%s*%(%s*%)", searchPos)
                if not s then break end
                local body, endIdx = extractFunctionBody(clean, e + 1)
                local line = lineOfOffset(clean, s)
                local aliases = getAliases(cls)
                checkedDeclarations = checkedDeclarations + 1

                for mPos, enumName in body:gmatch("()(MODIFIER_[A-Z0-9_]+)") do
                    if enumName:match("^MODIFIER_PROPERTY_") or enumName:match("^MODIFIER_EVENT_") then
                        checkedEnums = checkedEnums + 1
                        local expected = lookupExpected(enumName)
                        local enumLine = lineOfOffset(clean, e + mPos)
                        local loc = rel .. ":" .. tostring(enumLine)
                        if not expected then
                            record("FAIL", loc, string.format("Unknown Valve enum '%s' declared on '%s' (missing from dota_modifier_api.json)", enumName, cls))
                        elseif not hasMethod(aliases, methodsByCls, expected) then
                            local near = findNearMiss(aliases, methodsByCls, expected)
                            local hint = near and (" (found near-miss '" .. near .. "')") or ""
                            record("FAIL", loc, string.format("Modifier '%s' declares %s requiring callback '%s', but it is not defined%s", cls, enumName, expected, hint))
                        end
                    end
                end
                searchPos = endIdx + 1
            end

            -- 2) Winter Coop factory helper: local var = R.mod("name", { ... }, ...)
            searchPos = 1
            while true do
                local s, e, varName, modSuffix = clean:find("local%s+([%a_][%w_]*)%s*=%s*[%a_][%w_]*%.mod%s*%(%s*[\"']([%w_]+)[\"']%s*,%s*{", searchPos)
                if not s then break end
                local braceIdx = e
                local tblText, closeIdx = extractBraced(clean, braceIdx)
                local cls = "modifier_wc_" .. modSuffix
                local aliases = getAliases(varName)
                aliases[cls] = true
                checkedDeclarations = checkedDeclarations + 1
                if tblText then
                    for mPos, enumName in tblText:gmatch("()(MODIFIER_[A-Z0-9_]+)") do
                        if enumName:match("^MODIFIER_PROPERTY_") or enumName:match("^MODIFIER_EVENT_") then
                            checkedEnums = checkedEnums + 1
                            local expected = lookupExpected(enumName)
                            local enumLine = lineOfOffset(clean, braceIdx + mPos - 1)
                            local loc = rel .. ":" .. tostring(enumLine)
                            if not expected then
                                record("FAIL", loc, string.format("Unknown Valve enum '%s' declared via R.mod('%s') (missing from dota_modifier_api.json)", enumName, modSuffix))
                            elseif not hasMethod(aliases, methodsByCls, expected) then
                                local near = findNearMiss(aliases, methodsByCls, expected)
                                local hint = near and (" (found near-miss '" .. near .. "')") or ""
                                record("FAIL", loc, string.format("Modifier '%s' (R.mod '%s') declares %s requiring callback '%s', but it is not defined%s", cls, modSuffix, enumName, expected, hint))
                            end
                        end
                    end
                end
                searchPos = (closeIdx or e) + 1
            end

            -- 3) Helper pattern in gifts.lua: bonus("modifier_winter_mind", MODIFIER_PROPERTY_..., "CallbackName")
            for mPos, modName, enumName, cbName in clean:gmatch("()bonus%s*%(%s*[\"'](modifier_[%w_]+)[\"']%s*,%s*(MODIFIER_[A-Z0-9_]+)%s*,%s*[\"']([%a_][%w_]*)[\"']") do
                if enumName:match("^MODIFIER_PROPERTY_") or enumName:match("^MODIFIER_EVENT_") then
                    checkedEnums = checkedEnums + 1
                    local expected = lookupExpected(enumName)
                    local loc = rel .. ":" .. tostring(lineOfOffset(clean, mPos))
                    if not expected then
                        record("FAIL", loc, string.format("Unknown Valve enum '%s' passed to bonus('%s') (missing from dota_modifier_api.json)", enumName, modName))
                    elseif cbName ~= expected then
                        record("FAIL", loc, string.format("Modifier '%s' maps %s to '%s', expected exact Valve callback '%s'", modName, enumName, cbName, expected))
                    end
                end
            end
        end
    end
end

if failCount == 0 then
    record("PASS", "scripts/vscripts/", string.format("Validated %d lua files, %d modifier declarations (%d MODIFIER_PROPERTY/EVENT entries) against dota_modifier_api.json", #files, checkedDeclarations, checkedEnums))
end

if opts.jsonOut then
    writeJsonFindings(opts.jsonOut, findings, passCount, failCount)
end

if failCount > 0 then os.exit(1) end
os.exit(0)
