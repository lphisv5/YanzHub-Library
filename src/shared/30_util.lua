local function ResolveKeyCodeByName(keyName)
    if type(keyName) ~= "string" or keyName == "" or keyName == "None" then return nil end
    local ok, keyEnum = pcall(function()
        return Enum.KeyCode[keyName]
    end)
    if ok and typeof(keyEnum) == "EnumItem" and keyEnum.EnumType == Enum.KeyCode and keyEnum ~= Enum.KeyCode.Unknown then
        return keyEnum
    end
    return nil
end

local function Color3ToHex(col)
    if typeof(col) ~= "Color3" then return "#FFFFFF" end
    local r = math.clamp(math.floor(col.R * 255 + 0.5), 0, 255)
    local g = math.clamp(math.floor(col.G * 255 + 0.5), 0, 255)
    local b = math.clamp(math.floor(col.B * 255 + 0.5), 0, 255)
    return string.format("#%02X%02X%02X", r, g, b)
end

local function HexToColor3(hex)
    if typeof(hex) == "Color3" then return hex end
    if type(hex) ~= "string" then return nil end
    local cleaned = string.gsub(hex, "^#", "")
    if #cleaned == 6 and string.match(cleaned, "^%x%x%x%x%x%x$") then
        local r = tonumber(string.sub(cleaned, 1, 2), 16)
        local g = tonumber(string.sub(cleaned, 3, 4), 16)
        local b = tonumber(string.sub(cleaned, 5, 6), 16)
        if r and g and b then
            return Color3.fromRGB(r, g, b)
        end
    end
    return nil
end

local function SafeCall(label, errorHandler, fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local args = table.pack(...)
    local ok, err = xpcall(function()
        return fn(table.unpack(args, 1, args.n))
    end, debug.traceback)
    if not ok then
        local formatted = string.format("[YanzHub] Callback error in %s:\n%s", tostring(label), tostring(err))
        warn(formatted)
        if type(errorHandler) == "function" then
            pcall(errorHandler, tostring(label), tostring(err))
        end
    end
end
