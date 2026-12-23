-- Pure Luau JSON encoder/decoder for headless HttpService mocking.
local JSON = {}

local ESCAPE_MAP = {
    ['"'] = '\\"',
    ["\\"] = "\\\\",
    ["\b"] = "\\b",
    ["\f"] = "\\f",
    ["\n"] = "\\n",
    ["\r"] = "\\r",
    ["\t"] = "\\t",
}

local function escapeString(str)
    return (string.gsub(str, '[%z\1-\31"\\]', function(ch)
        return ESCAPE_MAP[ch] or string.format("\\u%04x", string.byte(ch))
    end))
end

local function isArray(tbl)
    local count = 0
    local maxIdx = 0
    for k, _ in pairs(tbl) do
        if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
            return false, 0
        end
        count = count + 1
        if k > maxIdx then
            maxIdx = k
        end
    end
    if count == 0 then
        return true, 0
    end
    if maxIdx ~= count then
        return false, 0
    end
    return true, count
end

local function encodeValue(val, seen)
    local t = type(val)
    if val == nil then
        return "null"
    elseif t == "boolean" then
        return val and "true" or "false"
    elseif t == "number" then
        if val ~= val or val == math.huge or val == -math.huge then
            error("Cannot JSON-encode NaN or Infinity")
        end
        return tostring(val)
    elseif t == "string" then
        return '"' .. escapeString(val) .. '"'
    elseif t == "table" then
        if seen[val] then
            error("Circular table reference in JSONEncode")
        end
        seen[val] = true
        local arr, len = isArray(val)
        local parts = {}
        if arr then
            for i = 1, len do
                parts[i] = encodeValue(val[i], seen)
            end
            seen[val] = nil
            return "[" .. table.concat(parts, ",") .. "]"
        else
            local keys = {}
            for k in pairs(val) do
                if type(k) ~= "string" and type(k) ~= "number" then
                    error("Unsupported table key type in JSONEncode: " .. type(k))
                end
                table.insert(keys, k)
            end
            table.sort(keys, function(a, b)
                return tostring(a) < tostring(b)
            end)
            for _, k in ipairs(keys) do
                local encodedV = encodeValue(val[k], seen)
                table.insert(parts, '"' .. escapeString(tostring(k)) .. '":' .. encodedV)
            end
            seen[val] = nil
            return "{" .. table.concat(parts, ",") .. "}"
        end
    end
    error("Unsupported value type in JSONEncode: " .. t)
end

function JSON.encode(val)
    return encodeValue(val, {})
end

local UNESCAPE_MAP = {
    ['"'] = '"',
    ["\\"] = "\\",
    ["/"] = "/",
    ["b"] = "\b",
    ["f"] = "\f",
    ["n"] = "\n",
    ["r"] = "\r",
    ["t"] = "\t",
}

local function skipWhitespace(str, pos)
    local nextPos = string.find(str, "[^ \t\r\n]", pos)
    return nextPos or (#str + 1)
end

local parseValue

local function parseString(str, pos)
    -- pos points at opening '"'
    local i = pos + 1
    local len = #str
    local out = {}
    while i <= len do
        local ch = string.sub(str, i, i)
        if ch == '"' then
            return table.concat(out), i + 1
        elseif ch == "\\" then
            local esc = string.sub(str, i + 1, i + 1)
            if esc == "" then
                error("Unterminated escape in JSON string")
            elseif esc == "u" then
                local hex = string.sub(str, i + 2, i + 5)
                if #hex ~= 4 or not string.match(hex, "^%x%x%x%x$") then
                    error("Invalid unicode escape in JSON string")
                end
                local code = tonumber(hex, 16)
                table.insert(out, utf8.char(code))
                i = i + 6
            elseif UNESCAPE_MAP[esc] then
                table.insert(out, UNESCAPE_MAP[esc])
                i = i + 2
            else
                error("Invalid escape sequence \\" .. esc)
            end
        elseif string.byte(ch) < 32 then
            error("Unescaped control character in JSON string")
        else
            table.insert(out, ch)
            i = i + 1
        end
    end
    error("Unterminated JSON string")
end

local function parseNumber(str, pos)
    local numStr = string.match(str, "^%-?%d+%.?%d*[eE]?[%+%-]?%d*", pos)
    if not numStr or numStr == "" then
        error("Invalid JSON number at position " .. tostring(pos))
    end
    local n = tonumber(numStr)
    if not n then
        error("Malformed JSON number: " .. tostring(numStr))
    end
    return n, pos + #numStr
end

local function parseArray(str, pos)
    local arr = {}
    local i = skipWhitespace(str, pos + 1)
    if string.sub(str, i, i) == "]" then
        return arr, i + 1
    end
    local idx = 1
    while true do
        local val
        val, i = parseValue(str, i)
        arr[idx] = val
        idx = idx + 1
        i = skipWhitespace(str, i)
        local sep = string.sub(str, i, i)
        if sep == "]" then
            return arr, i + 1
        elseif sep == "," then
            i = skipWhitespace(str, i + 1)
        else
            error("Expected ',' or ']' in JSON array at position " .. tostring(i))
        end
    end
end

local function parseObject(str, pos)
    local obj = {}
    local i = skipWhitespace(str, pos + 1)
    if string.sub(str, i, i) == "}" then
        return obj, i + 1
    end
    while true do
        if string.sub(str, i, i) ~= '"' then
            error("Expected string key in JSON object at position " .. tostring(i))
        end
        local key
        key, i = parseString(str, i)
        i = skipWhitespace(str, i)
        if string.sub(str, i, i) ~= ":" then
            error("Expected ':' in JSON object at position " .. tostring(i))
        end
        i = skipWhitespace(str, i + 1)
        local val
        val, i = parseValue(str, i)
        obj[key] = val
        i = skipWhitespace(str, i)
        local sep = string.sub(str, i, i)
        if sep == "}" then
            return obj, i + 1
        elseif sep == "," then
            i = skipWhitespace(str, i + 1)
        else
            error("Expected ',' or '}' in JSON object at position " .. tostring(i))
        end
    end
end

parseValue = function(str, pos)
    local i = skipWhitespace(str, pos)
    local ch = string.sub(str, i, i)
    if ch == "" then
        error("Unexpected end of JSON input")
    elseif ch == '"' then
        return parseString(str, i)
    elseif ch == "{" then
        return parseObject(str, i)
    elseif ch == "[" then
        return parseArray(str, i)
    elseif ch == "-" or (ch >= "0" and ch <= "9") then
        return parseNumber(str, i)
    elseif string.sub(str, i, i + 3) == "true" then
        return true, i + 4
    elseif string.sub(str, i, i + 4) == "false" then
        return false, i + 5
    elseif string.sub(str, i, i + 3) == "null" then
        return nil, i + 4
    end
    error("Unexpected token '" .. ch .. "' at position " .. tostring(i))
end

function JSON.decode(str)
    if type(str) ~= "string" then
        error("JSONDecode expects a string")
    end
    local val, nextPos = parseValue(str, 1)
    nextPos = skipWhitespace(str, nextPos)
    if nextPos <= #str then
        error("Trailing characters in JSON at position " .. tostring(nextPos))
    end
    return val
end

return JSON
