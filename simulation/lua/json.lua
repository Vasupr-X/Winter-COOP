-- Deterministic Pure-Lua 5.1 / LuaJIT JSON Encoder & Decoder
-- Zero external dependencies. Object keys are sorted alphabetically for
-- 100% deterministic traces, hashes, and IPC payloads across runs.

local json = {}

local ARRAY_MT = { __json_type = "array" }
local OBJECT_MT = { __json_type = "object" }

function json.array(t)
    return setmetatable(t or {}, ARRAY_MT)
end

function json.object(t)
    return setmetatable(t or {}, OBJECT_MT)
end

function json.isArray(t)
    if type(t) ~= "table" then return false end
    local mt = getmetatable(t)
    if mt == ARRAY_MT then return true end
    if mt == OBJECT_MT then return false end
    local maxIdx = 0
    local count = 0
    for k in pairs(t) do
        if type(k) ~= "number" or k <= 0 or math.floor(k) ~= k then
            return false
        end
        if k > maxIdx then maxIdx = k end
        count = count + 1
    end
    if count == 0 then
        return false
    end
    return maxIdx == count
end

local ESCAPE_MAP = {
    ['"'] = '\\"',
    ['\\'] = '\\\\',
    ['\b'] = '\\b',
    ['\f'] = '\\f',
    ['\n'] = '\\n',
    ['\r'] = '\\r',
    ['\t'] = '\\t',
}

local function encodeString(s)
    return '"' .. s:gsub('[%z\1-\31\\"]', function(ch)
        return ESCAPE_MAP[ch] or string.format("\\u%04x", string.byte(ch))
    end) .. '"'
end

local function encodeNumber(v)
    if v ~= v or v == math.huge or v == -math.huge then
        error("json.encode: non-finite number (" .. tostring(v) .. ")")
    end
    if v == 0 then
        return "0"
    end
    if math.abs(v) < 1e15 and v == math.floor(v) then
        return string.format("%.0f", v)
    end
    local s = string.format("%.6g", v)
    if s == "-0" then return "0" end
    return s
end

local encodeValue

local function encodeTable(t, seen, out)
    if seen[t] then
        error("json.encode: circular reference detected")
    end
    seen[t] = true
    if json.isArray(t) then
        out[#out + 1] = "["
        local n = #t
        for i = 1, n do
            if i > 1 then out[#out + 1] = "," end
            encodeValue(t[i], seen, out)
        end
        out[#out + 1] = "]"
    else
        local keys = {}
        for k in pairs(t) do
            local kt = type(k)
            if kt == "string" or kt == "number" or kt == "boolean" then
                keys[#keys + 1] = k
            end
        end
        table.sort(keys, function(a, b)
            return tostring(a) < tostring(b)
        end)
        out[#out + 1] = "{"
        local wrote = 0
        for i = 1, #keys do
            local k = keys[i]
            local v = t[k]
            local vt = type(v)
            if vt ~= "function" and vt ~= "userdata" and vt ~= "thread" then
                if wrote > 0 then out[#out + 1] = "," end
                out[#out + 1] = encodeString(tostring(k))
                out[#out + 1] = ":"
                encodeValue(v, seen, out)
                wrote = wrote + 1
            end
        end
        out[#out + 1] = "}"
    end
    seen[t] = nil
end

encodeValue = function(v, seen, out)
    local tv = type(v)
    if tv == "nil" then
        out[#out + 1] = "null"
    elseif tv == "boolean" then
        out[#out + 1] = v and "true" or "false"
    elseif tv == "number" then
        out[#out + 1] = encodeNumber(v)
    elseif tv == "string" then
        out[#out + 1] = encodeString(v)
    elseif tv == "table" then
        encodeTable(v, seen, out)
    else
        out[#out + 1] = "null"
    end
end

function json.encode(val)
    local out = {}
    encodeValue(val, {}, out)
    return table.concat(out)
end

-- ============================================================================
-- Decoder
-- ============================================================================

local function utf8FromCodepoint(cp)
    if cp <= 0x7F then
        return string.char(cp)
    elseif cp <= 0x7FF then
        return string.char(
            0xC0 + math.floor(cp / 0x40),
            0x80 + (cp % 0x40)
        )
    elseif cp <= 0xFFFF then
        return string.char(
            0xE0 + math.floor(cp / 0x1000),
            0x80 + (math.floor(cp / 0x40) % 0x40),
            0x80 + (cp % 0x40)
        )
    elseif cp <= 0x10FFFF then
        return string.char(
            0xF0 + math.floor(cp / 0x40000),
            0x80 + (math.floor(cp / 0x1000) % 0x40),
            0x80 + (math.floor(cp / 0x40) % 0x40),
            0x80 + (cp % 0x40)
        )
    end
    return "?"
end

local UNESCAPE_MAP = {
    ['"'] = '"',
    ['\\'] = '\\',
    ['/'] = '/',
    ['b'] = '\b',
    ['f'] = '\f',
    ['n'] = '\n',
    ['r'] = '\r',
    ['t'] = '\t',
}

function json.decode(str)
    if type(str) ~= "string" then
        error("json.decode: expected string, got " .. type(str))
    end
    local n = #str
    local pos = 1

    local function skipWS()
        while pos <= n do
            local b = string.byte(str, pos)
            if b == 32 or b == 9 or b == 10 or b == 13 then
                pos = pos + 1
            else
                break
            end
        end
    end

    local function parseString()
        pos = pos + 1 -- skip opening quote
        local chunks = {}
        local chunkStart = pos
        while pos <= n do
            local ch = string.sub(str, pos, pos)
            if ch == '"' then
                if pos > chunkStart then
                    chunks[#chunks + 1] = string.sub(str, chunkStart, pos - 1)
                end
                pos = pos + 1
                return table.concat(chunks)
            elseif ch == "\\" then
                if pos > chunkStart then
                    chunks[#chunks + 1] = string.sub(str, chunkStart, pos - 1)
                end
                pos = pos + 1
                if pos > n then
                    error("json.decode: unterminated escape at end of input")
                end
                local esc = string.sub(str, pos, pos)
                local mapped = UNESCAPE_MAP[esc]
                if mapped then
                    chunks[#chunks + 1] = mapped
                    pos = pos + 1
                elseif esc == "u" then
                    local hex = string.sub(str, pos + 1, pos + 4)
                    local cp = tonumber(hex, 16)
                    if #hex ~= 4 or not cp then
                        error("json.decode: invalid unicode escape at pos " .. pos)
                    end
                    pos = pos + 5
                    if cp >= 0xD800 and cp <= 0xDBFF and string.sub(str, pos, pos + 1) == "\\u" then
                        local hex2 = string.sub(str, pos + 2, pos + 5)
                        local low = tonumber(hex2, 16)
                        if #hex2 == 4 and low and low >= 0xDC00 and low <= 0xDFFF then
                            cp = 0x10000 + (cp - 0xD800) * 0x400 + (low - 0xDC00)
                            pos = pos + 6
                        end
                    end
                    chunks[#chunks + 1] = utf8FromCodepoint(cp)
                else
                    error("json.decode: invalid escape '\\" .. esc .. "' at pos " .. pos)
                end
                chunkStart = pos
            else
                pos = pos + 1
            end
        end
        error("json.decode: unterminated string")
    end

    local function parseNumber()
        local startPos = pos
        if string.sub(str, pos, pos) == "-" then pos = pos + 1 end
        local digits = 0
        while pos <= n do
            local b = string.byte(str, pos)
            if b >= 48 and b <= 57 then
                digits = digits + 1
                pos = pos + 1
            else
                break
            end
        end
        if digits == 0 then
            error("json.decode: invalid number at pos " .. startPos)
        end
        if pos <= n and string.sub(str, pos, pos) == "." then
            pos = pos + 1
            local fracDigits = 0
            while pos <= n do
                local b = string.byte(str, pos)
                if b >= 48 and b <= 57 then
                    fracDigits = fracDigits + 1
                    pos = pos + 1
                else
                    break
                end
            end
            if fracDigits == 0 then
                error("json.decode: invalid fractional number at pos " .. startPos)
            end
        end
        if pos <= n then
            local e = string.sub(str, pos, pos)
            if e == "e" or e == "E" then
                pos = pos + 1
                local sign = string.sub(str, pos, pos)
                if sign == "+" or sign == "-" then pos = pos + 1 end
                local expDigits = 0
                while pos <= n do
                    local b = string.byte(str, pos)
                    if b >= 48 and b <= 57 then
                        expDigits = expDigits + 1
                        pos = pos + 1
                    else
                        break
                    end
                end
                if expDigits == 0 then
                    error("json.decode: invalid exponent at pos " .. startPos)
                end
            end
        end
        local num = tonumber(string.sub(str, startPos, pos - 1))
        if not num then
            error("json.decode: failed to parse number at pos " .. startPos)
        end
        return num
    end

    local parseValue

    local function parseArray()
        pos = pos + 1 -- skip '['
        local arr = {}
        local idx = 0
        skipWS()
        if pos <= n and string.sub(str, pos, pos) == "]" then
            pos = pos + 1
            return setmetatable(arr, ARRAY_MT)
        end
        while true do
            skipWS()
            idx = idx + 1
            local v = parseValue()
            arr[idx] = v -- null -> nil
            skipWS()
            if pos > n then
                error("json.decode: unterminated array")
            end
            local sep = string.sub(str, pos, pos)
            if sep == "]" then
                pos = pos + 1
                return arr
            elseif sep == "," then
                pos = pos + 1
            else
                error("json.decode: expected ',' or ']' at pos " .. pos)
            end
        end
    end

    local function parseObject()
        pos = pos + 1 -- skip '{'
        local obj = {}
        skipWS()
        if pos <= n and string.sub(str, pos, pos) == "}" then
            pos = pos + 1
            return setmetatable(obj, OBJECT_MT)
        end
        while true do
            skipWS()
            if pos > n or string.sub(str, pos, pos) ~= '"' then
                error("json.decode: expected string key at pos " .. pos)
            end
            local key = parseString()
            skipWS()
            if pos > n or string.sub(str, pos, pos) ~= ":" then
                error("json.decode: expected ':' after key at pos " .. pos)
            end
            pos = pos + 1
            skipWS()
            local val = parseValue()
            if val ~= nil then
                obj[key] = val
            end
            skipWS()
            if pos > n then
                error("json.decode: unterminated object")
            end
            local sep = string.sub(str, pos, pos)
            if sep == "}" then
                pos = pos + 1
                return obj
            elseif sep == "," then
                pos = pos + 1
            else
                error("json.decode: expected ',' or '}' at pos " .. pos)
            end
        end
    end

    parseValue = function()
        skipWS()
        if pos > n then
            error("json.decode: unexpected end of input")
        end
        local ch = string.sub(str, pos, pos)
        if ch == '"' then
            return parseString()
        elseif ch == "{" then
            return parseObject()
        elseif ch == "[" then
            return parseArray()
        elseif ch == "t" then
            if string.sub(str, pos, pos + 3) == "true" then
                pos = pos + 4
                return true
            end
        elseif ch == "f" then
            if string.sub(str, pos, pos + 4) == "false" then
                pos = pos + 5
                return false
            end
        elseif ch == "n" then
            if string.sub(str, pos, pos + 3) == "null" then
                pos = pos + 4
                return nil
            end
        elseif ch == "-" or (ch >= "0" and ch <= "9") then
            return parseNumber()
        end
        error("json.decode: unexpected token '" .. ch .. "' at pos " .. pos)
    end

    local result = parseValue()
    skipWS()
    if pos <= n then
        error("json.decode: trailing characters at pos " .. pos)
    end
    return result
end

return json
