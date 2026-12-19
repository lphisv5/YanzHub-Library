-- Yanz Hub - (v8.4 - Android & PC)
local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalPlayer = Players.LocalPlayer

local function GetViewportSize()
    local cam = workspace.CurrentCamera
    if cam then
        return cam.ViewportSize
    end
    return Vector2.new(1280, 720)
end

-- [ PERSISTENT CONNECTION CLEANUP ]
local executionEnv = _G
pcall(function()
    if typeof(getgenv) == "function" then
        executionEnv = getgenv()
    end
end)

local persistentConnections = {}
local unloadCallbacks = {}
do
    local UNLOAD_KEY = "__YanzHubUIUnloadCallbacks"
    local prevUnloads = executionEnv[UNLOAD_KEY]
    if type(prevUnloads) == "table" then
        for _, fn in ipairs(prevUnloads) do
            if type(fn) == "function" then
                pcall(fn)
            end
        end
    end
    executionEnv[UNLOAD_KEY] = unloadCallbacks

    local CONNECTION_KEY = "__YanzHubUIConnections"
    local previousConnections = executionEnv[CONNECTION_KEY]
    if type(previousConnections) == "table" then
        for _, connection in ipairs(previousConnections) do
            pcall(function()
                connection:Disconnect()
            end)
        end
    end
    executionEnv[CONNECTION_KEY] = persistentConnections
end

local function TrackConnection(connection)
    table.insert(persistentConnections, connection)
    return connection
end

-- [ MAIN SCREEN GUI (DELTA / MOBILE) ]
local YanzHubUI = Instance.new("ScreenGui")
YanzHubUI.Name = "YanzHubUI"
YanzHubUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
YanzHubUI.ResetOnSpawn = false
YanzHubUI.IgnoreGuiInset = true

do
    local function destroyOldIn(container)
        if not container then return end
        pcall(function()
            local old = container:FindFirstChild("YanzHubUI")
            if old then old:Destroy() end
        end)
    end

    local hui = nil
    pcall(function()
        if type(gethui) == "function" then
            hui = gethui()
        end
    end)
    local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")

    destroyOldIn(CoreGui)
    destroyOldIn(hui)
    destroyOldIn(playerGui)

    local mounted = pcall(function()
        YanzHubUI.Parent = CoreGui
    end)
    if not mounted and hui then
        mounted = pcall(function()
            YanzHubUI.Parent = hui
        end)
    end
    if not mounted then
        pcall(function()
            YanzHubUI.Parent = playerGui or (LocalPlayer and LocalPlayer:WaitForChild("PlayerGui", 5))
        end)
    end
end

local SaveSettings
local RegisteredTabs

local Assets = (function()
    -- [ EXECUTOR ASSET CACHING & HTTP ENGINE ]
    local API_GAMES_URL = "https://yanzhub.pages.dev/api/games"
    local HUB_LOGO_GIST_URL = "https://gist.githubusercontent.com/lphisv5/1570b5fded15f350fc3be812b129e138/raw/74326a42cbd4080d4543a8c856ed746ad4be17dd/gistfile1.txt"
    local HUB_LOGO_FALLBACK_ASSET = "rbxassetid://124040918845222"

    local getcustomasset = getcustomasset or syn_getcustomasset or (ezAsset and ezAsset.getcustomasset) or (getsynasset and getsynasset)
    local makefolder = makefolder or make_folder
    local isfolder = isfolder or is_folder
    local isfile = isfile or is_file

    local function ResolveExecutorFunction(primary, legacy, primaryName, legacyName)
        if type(primary) == "function" then
            return primary
        end
        if type(legacy) == "function" then
            return legacy
        end

        local environments = {executionEnv, _G}
        for _, environment in ipairs(environments) do
            if type(environment) == "table" then
                local candidate = environment[primaryName]
                if type(candidate) == "function" then
                    return candidate
                end
                candidate = environment[legacyName]
                if type(candidate) == "function" then
                    return candidate
                end
            end
        end
        return nil
    end

    local writefile = ResolveExecutorFunction(writefile, write_file, "writefile", "write_file")
    local readfile = ResolveExecutorFunction(readfile, read_file, "readfile", "read_file")
    local SETTINGS_FILE = "YanzHub_Settings.json"
    local SETTINGS_CACHE_KEY = "__YanzHubSettingsCache"

    if makefolder and isfolder then
        pcall(function()
            if not isfolder("yanzhub_icons") then
                makefolder("yanzhub_icons")
            end
        end)
    end

    local function FetchAsync(url)
        local success, response = pcall(function()
            if game and typeof(game.HttpGet) == "function" then
                return game:HttpGet(url)
            elseif typeof(request) == "function" then
                local req = request({Url = url, Method = "GET"})
                return req.Body
            elseif typeof(http_request) == "function" then
                local req = http_request({Url = url, Method = "GET"})
                return req.Body
            elseif syn and typeof(syn.request) == "function" then
                local req = syn.request({Url = url, Method = "GET"})
                return req.Body
            end
            error("No HTTP request function available.")
        end)

        if success and response then
            return response
        end
        return nil
    end

    local productInfoCache = {}
    local universeIdCache = {}

    local function LoadGameIconToLabel(imageLabel, fallbackIcon, placeId, iconUrl)
        imageLabel.Image = ""
        imageLabel.ImageTransparency = 1
        if fallbackIcon then
            fallbackIcon.Visible = true
        end

        if not placeId or placeId == 0 then
            return
        end

        local function applyLoadedImage(assetId)
            if not imageLabel or not imageLabel.Parent then
                return
            end
            imageLabel.Image = assetId
            imageLabel.ImageTransparency = 0
            if fallbackIcon then
                fallbackIcon.Visible = false
            end
        end

        task.spawn(function()
            if not productInfoCache[placeId] then
                local ok, info = pcall(function()
                    return MarketplaceService:GetProductInfo(placeId)
                end)
                if ok and info and info.IconImageAssetId and info.IconImageAssetId > 0 then
                    productInfoCache[placeId] = "rbxassetid://" .. tostring(info.IconImageAssetId)
                end
            end

            if productInfoCache[placeId] then
                applyLoadedImage(productInfoCache[placeId])
                return
            end

            local filename = "yanzhub_icons/" .. tostring(placeId) .. ".png"
            if isfile and isfile(filename) and getcustomasset then
                local ok, asset = pcall(function()
                    return getcustomasset(filename)
                end)
                if ok and asset then
                    applyLoadedImage(asset)
                    return
                end
            end

            if not universeIdCache[placeId] then
                local raw = FetchAsync("https://games.roblox.com/v1/games/multiget-place-details?placeIds=" .. tostring(placeId))
                if raw then
                    local ok, parsed = pcall(function()
                        return HttpService:JSONDecode(raw)
                    end)
                    if ok and parsed and parsed[1] and parsed[1].universeId then
                        universeIdCache[placeId] = parsed[1].universeId
                    end
                end
            end

            if universeIdCache[placeId] then
                applyLoadedImage("rbxthumb://type=GameIcon&id=" .. tostring(universeIdCache[placeId]) .. "&w=150&h=150")
                return
            end

            if writefile and getcustomasset then
                local cdnUrl = nil
                if iconUrl and iconUrl:find("http") then
                    local rawThumb = FetchAsync(iconUrl)
                    if rawThumb then
                        local ok, parsed = pcall(function()
                            return HttpService:JSONDecode(rawThumb)
                        end)
                        if ok and parsed and parsed.data and parsed.data[1] and parsed.data[1].imageUrl then
                            cdnUrl = parsed.data[1].imageUrl
                        end
                    end
                end

                if not cdnUrl then
                    cdnUrl = "https://assetgame.roblox.com/Game/Tools/ThumbnailAsset.ashx?aid=" .. tostring(placeId) .. "&fmt=png&wd=150&ht=150"
                end

                local imgData = FetchAsync(cdnUrl)
                if imgData and #imgData > 100 then
                    pcall(function()
                        writefile(filename, imgData)
                        applyLoadedImage(getcustomasset(filename))
                    end)
                end
            end
        end)
    end

    -- [ CUSTOM HUB LOGO ENGINE) ]
    local hubLogoCache = {}
    local hubLogoTargets = {}

    local function DecodeBase64(data)
        if type(data) ~= "string" or data == "" then
            return nil
        end

        local okNative, nativeDecoded = pcall(function()
            if crypt and type(crypt.base64decode) == "function" then
                return crypt.base64decode(data)
            elseif syn and syn.crypt and syn.crypt.base64 and type(syn.crypt.base64.decode) == "function" then
                return syn.crypt.base64.decode(data)
            elseif type(base64_decode) == "function" then
                return base64_decode(data)
            elseif type(base64decode) == "function" then
                return base64decode(data)
            end
            return nil
        end)
        if okNative and type(nativeDecoded) == "string" and #nativeDecoded > 0 then
            return nativeDecoded
        end

        local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local lookup = {}
        for i = 1, #alphabet do
            lookup[string.byte(alphabet, i)] = i - 1
        end

        local cleaned = string.gsub(data, "[^%w%+/=]", "")
        local out = {}
        local outIdx = 1
        local len = #cleaned
        local i = 1

        while i <= len do
            local b1 = lookup[string.byte(cleaned, i)] or 0
            local b2 = lookup[string.byte(cleaned, i + 1)] or 0
            local c3 = string.byte(cleaned, i + 2)
            local c4 = string.byte(cleaned, i + 3)
            local b3 = lookup[c3] or 0
            local b4 = lookup[c4] or 0

            local n = b1 * 262144 + b2 * 4096 + b3 * 64 + b4
            local byte1 = math.floor(n / 65536) % 256
            local byte2 = math.floor(n / 256) % 256
            local byte3 = n % 256

            if c3 == 61 then -- '='
                out[outIdx] = string.char(byte1)
                outIdx = outIdx + 1
            elseif c4 == 61 then -- '='
                out[outIdx] = string.char(byte1, byte2)
                outIdx = outIdx + 1
            else
                out[outIdx] = string.char(byte1, byte2, byte3)
                outIdx = outIdx + 1
            end

            i = i + 4
        end

        return table.concat(out)
    end

    local function DetectImageExtension(bytes)
        if type(bytes) ~= "string" or #bytes < 4 then
            return nil
        end
        local b1, b2, b3, b4 = string.byte(bytes, 1, 4)
        if b1 == 137 and b2 == 80 and b3 == 78 and b4 == 71 then
            return "png"
        elseif b1 == 255 and b2 == 216 and b3 == 255 then
            return "jpg"
        elseif b1 == 71 and b2 == 73 and b3 == 70 and b4 == 56 then
            return "gif"
        elseif b1 == 82 and b2 == 73 and b3 == 70 and b4 == 70 then
            return "webp"
        end
        return nil
    end

    local function SaveBytesToCustomAsset(bytes, cacheName)
        if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then
            return nil
        end
        local ext = DetectImageExtension(bytes) or "png"
        local filePath = "yanzhub_icons/" .. cacheName .. "." .. ext
        local writeOk = pcall(writefile, filePath, bytes)
        if not writeOk then
            return nil
        end
        local assetOk, asset = pcall(getcustomasset, filePath)
        if assetOk and type(asset) == "string" and asset ~= "" then
            return asset
        end
        return nil
    end

    local function ResolveLogoSource(source)
        if type(source) ~= "string" or source == "" then
            return HUB_LOGO_FALLBACK_ASSET
        end

        local trimmed = string.gsub(source, "^%s*(.-)%s*$", "%1")
        if hubLogoCache[trimmed] then
            return hubLogoCache[trimmed]
        end

        if string.match(trimmed, "^rbxassetid://%d+") or string.match(trimmed, "^rbxthumb://") then
            hubLogoCache[trimmed] = trimmed
            return trimmed
        end

        if string.match(trimmed, "^%d+$") then
            local asset = "rbxassetid://" .. trimmed
            hubLogoCache[trimmed] = asset
            return asset
        end

        if string.match(trimmed, "^https?://") then
            local raw = FetchAsync(trimmed)
            if type(raw) == "string" and #raw > 0 then
                if DetectImageExtension(raw) then
                    local asset = SaveBytesToCustomAsset(raw, "hub_logo_custom")
                    if asset then
                        hubLogoCache[trimmed] = asset
                        return asset
                    end
                end

                local body = string.gsub(raw, "^%s*(.-)%s*$", "%1")

                local rbxAsset = string.match(body, "(rbxassetid://%d+)") or string.match(body, "(rbxthumb://%S+)")
                if rbxAsset then
                    hubLogoCache[trimmed] = rbxAsset
                    return rbxAsset
                end

                if string.match(body, "^%d+$") then
                    local asset = "rbxassetid://" .. body
                    hubLogoCache[trimmed] = asset
                    return asset
                end

                local nestedUrl = string.match(body, "^(https?://%S+)$")
                if nestedUrl and nestedUrl ~= trimmed then
                    local imgBytes = FetchAsync(nestedUrl)
                    if type(imgBytes) == "string" and #imgBytes > 64 then
                        local asset = SaveBytesToCustomAsset(imgBytes, "hub_logo_custom")
                        if asset then
                            hubLogoCache[trimmed] = asset
                            return asset
                        end
                    end
                end

                local b64Payload = string.match(body, "^data:image/[%w%+%-]+;base64,(.+)$") or body
                b64Payload = string.gsub(b64Payload, "%s+", "")
                if #b64Payload > 64 then
                    local decoded = DecodeBase64(b64Payload)
                    if type(decoded) == "string" and DetectImageExtension(decoded) then
                        local asset = SaveBytesToCustomAsset(decoded, "hub_logo_custom")
                        if asset then
                            hubLogoCache[trimmed] = asset
                            return asset
                        end
                    end
                end
            end
        end

        return HUB_LOGO_FALLBACK_ASSET
    end

    local function ApplyHubLogo(imageLabel, sourceUrlOrAsset)
        if not imageLabel then return end
        imageLabel.Image = HUB_LOGO_FALLBACK_ASSET
        imageLabel.ImageTransparency = 0

        local src = sourceUrlOrAsset or HUB_LOGO_GIST_URL
        if hubLogoCache[src] then
            imageLabel.Image = hubLogoCache[src]
            return
        end

        task.spawn(function()
            local resolved = ResolveLogoSource(src)
            if imageLabel and imageLabel.Parent and type(resolved) == "string" and resolved ~= "" then
                imageLabel.Image = resolved
            end
        end)
    end

    local function SetAllHubLogos(sourceUrlOrAsset)
        for _, imgLabel in ipairs(hubLogoTargets) do
            if imgLabel and imgLabel.Parent then
                ApplyHubLogo(imgLabel, sourceUrlOrAsset)
            end
        end
    end

    return {
        API_GAMES_URL = API_GAMES_URL,
        HUB_LOGO_GIST_URL = HUB_LOGO_GIST_URL,
        HUB_LOGO_FALLBACK_ASSET = HUB_LOGO_FALLBACK_ASSET,
        SETTINGS_FILE = SETTINGS_FILE,
        SETTINGS_CACHE_KEY = SETTINGS_CACHE_KEY,
        writefile = writefile,
        readfile = readfile,
        FetchAsync = FetchAsync,
        LoadGameIconToLabel = LoadGameIconToLabel,
        ApplyHubLogo = ApplyHubLogo,
        SetAllHubLogos = SetAllHubLogos,
        RegisterHubLogo = function(imgLabel)
            table.insert(hubLogoTargets, imgLabel)
            ApplyHubLogo(imgLabel, HUB_LOGO_GIST_URL)
        end,
    }
end)()

-- [ DUAL THEME SYSTEM (BLACK & WHITE), LAYOUT & MOTION ]
local WINDOW_RADIUS = 4
local SIDEBAR_WIDTH = 176
local HEADER_HEIGHT = 38
local STATUSBAR_HEIGHT = 24
local DEFAULT_WIDTH = 760
local DEFAULT_HEIGHT = 500
local MIN_WINDOW_WIDTH = 520
local MIN_WINDOW_HEIGHT = 360
local DEFAULT_SIZE = UDim2.new(0, DEFAULT_WIDTH, 0, DEFAULT_HEIGHT)

local THEMES = {
    Black = {
        Void = Color3.fromRGB(5, 5, 6),                -- Deep matte obsidian
        TopBar = Color3.fromRGB(8, 8, 9),              -- Machined header / status rail
        Sidebar = Color3.fromRGB(9, 9, 10),            -- Carbon rail sidebar
        Canvas = Color3.fromRGB(12, 12, 13),           -- Tool backdrop
        Card = Color3.fromRGB(16, 16, 18),             -- Groupbox interior
        CardHover = Color3.fromRGB(22, 22, 25),        -- Row hover highlight
        Elevated = Color3.fromRGB(24, 24, 28),         -- Recessed controls & troughs
        Border = Color3.fromRGB(34, 34, 38),           -- 1px structural divider
        BorderBright = Color3.fromRGB(64, 64, 72),     -- Active/outer hairline
        TextPrimary = Color3.fromRGB(242, 242, 244),   -- Crisp off-white
        TextSecondary = Color3.fromRGB(146, 146, 154), -- Technical gray
        TextMuted = Color3.fromRGB(86, 86, 94),        -- Muted telemetry / labels
        Accent = Color3.fromRGB(244, 244, 246),        -- High-contrast white accent
        AccentInverse = Color3.fromRGB(8, 8, 9),       -- Dark glyph on accent
        ActiveTab = Color3.fromRGB(20, 20, 23),        -- Docked active tab
        Success = Color3.fromRGB(74, 222, 128),        -- Active / Current game LED
        Danger = Color3.fromRGB(239, 96, 96),          -- Close / Error
        DangerSurface = Color3.fromRGB(40, 16, 18),    -- Crimson tint
        SpecularAlpha = 1,
    },
    White = {
        Void = Color3.fromRGB(255, 255, 255),          -- Pure white
        TopBar = Color3.fromRGB(245, 245, 247),        -- Technical light rail
        Sidebar = Color3.fromRGB(239, 239, 242),       -- Matte light sidebar
        Canvas = Color3.fromRGB(249, 249, 250),        -- Paper canvas
        Card = Color3.fromRGB(255, 255, 255),          -- Crisp groupbox surface
        CardHover = Color3.fromRGB(238, 238, 241),     -- Row hover highlight
        Elevated = Color3.fromRGB(231, 231, 236),      -- Recessed controls & troughs
        Border = Color3.fromRGB(208, 208, 215),        -- 1px structural divider
        BorderBright = Color3.fromRGB(146, 146, 156),  -- Active/outer hairline
        TextPrimary = Color3.fromRGB(12, 12, 14),      -- Deep ink black
        TextSecondary = Color3.fromRGB(82, 82, 90),    -- Slate gray
        TextMuted = Color3.fromRGB(128, 128, 136),     -- Muted telemetry / labels
        Accent = Color3.fromRGB(14, 14, 16),           -- Monochrome ink accent
        AccentInverse = Color3.fromRGB(255, 255, 255), -- White glyph on ink
        ActiveTab = Color3.fromRGB(226, 226, 231),     -- Docked active tab
        Success = Color3.fromRGB(22, 163, 74),         -- Emerald LED
        Danger = Color3.fromRGB(220, 38, 38),          -- Crisp red
        DangerSurface = Color3.fromRGB(252, 226, 226), -- Soft rose tint
        SpecularAlpha = 1,
    },
}

local currentThemeName = "Black"
local transparentBgEnabled = false
local THEME = {}
for k, v in pairs(THEMES.Black) do THEME[k] = v end

-- [ FULL SETTINGS PERSISTENCE v4 — ALL CONTROLS & UI PREFERENCES ]
local loadedSettings = {
    Version = 4,
    Toggles = {},
    Dropdowns = {},
    Sliders = {},
    Inputs = {},
    Keybinds = {},
    Colors = {},
    UI = {},
}
local hasSavedToggleProfile = false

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

do
    local function DecodeSettings(raw)
        if type(raw) ~= "string" or raw == "" then return nil end

        local decodeOk, decoded = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if not decodeOk or type(decoded) ~= "table" then return nil end

        local activeToggles = {}
        if type(decoded.Toggles) == "table" then
            hasSavedToggleProfile = true
            for stateKey, enabled in pairs(decoded.Toggles) do
                if type(stateKey) == "string" and enabled == true then
                    activeToggles[stateKey] = true
                end
            end
        elseif decoded.Version ~= nil then
            hasSavedToggleProfile = true
        end

        local savedDropdowns = {}
        if type(decoded.Dropdowns) == "table" then
            for stateKey, val in pairs(decoded.Dropdowns) do
                local vt = type(val)
                if type(stateKey) == "string" then
                    if vt == "string" or vt == "number" or vt == "boolean" then
                        savedDropdowns[stateKey] = val
                    elseif vt == "table" then
                        local arr = {}
                        for _, itemVal in ipairs(val) do
                            local ivt = type(itemVal)
                            if ivt == "string" or ivt == "number" or ivt == "boolean" then
                                table.insert(arr, itemVal)
                            end
                        end
                        savedDropdowns[stateKey] = arr
                    end
                end
            end
        end

        local savedSliders = {}
        if type(decoded.Sliders) == "table" then
            for stateKey, val in pairs(decoded.Sliders) do
                if type(stateKey) == "string" and type(val) == "number" then
                    savedSliders[stateKey] = val
                end
            end
        end

        local savedInputs = {}
        if type(decoded.Inputs) == "table" then
            for stateKey, val in pairs(decoded.Inputs) do
                if type(stateKey) == "string" and type(val) == "string" then
                    savedInputs[stateKey] = val
                end
            end
        end

        local savedKeybinds = {}
        if type(decoded.Keybinds) == "table" then
            for stateKey, val in pairs(decoded.Keybinds) do
                if type(stateKey) == "string" and type(val) == "string" then
                    if val == "None" or ResolveKeyCodeByName(val) then
                        savedKeybinds[stateKey] = val
                    end
                end
            end
        end

        local savedColors = {}
        if type(decoded.Colors) == "table" then
            for stateKey, val in pairs(decoded.Colors) do
                if type(stateKey) == "string" and type(val) == "string" and HexToColor3(val) then
                    savedColors[stateKey] = val
                end
            end
        end

        local savedUI = {}
        if type(decoded.UI) == "table" then
            if type(decoded.UI.Theme) == "string" and THEMES[decoded.UI.Theme] then
                savedUI.Theme = decoded.UI.Theme
            end
            if type(decoded.UI.TransparentBackground) == "boolean" then
                savedUI.TransparentBackground = decoded.UI.TransparentBackground
            end
            if type(decoded.UI.DisableNotifications) == "boolean" then
                savedUI.DisableNotifications = decoded.UI.DisableNotifications
            end
            if ResolveKeyCodeByName(decoded.UI.ToggleKey) then
                savedUI.ToggleKey = decoded.UI.ToggleKey
            end
            if type(decoded.UI.SnowBank) == "boolean" then
                savedUI.SnowBank = decoded.UI.SnowBank
            end
            if type(decoded.UI.FallingSnow) == "boolean" then
                savedUI.FallingSnow = decoded.UI.FallingSnow
            end
            if type(decoded.UI.Snowman) == "boolean" then
                savedUI.Snowman = decoded.UI.Snowman
            end
            if type(decoded.UI.SnowBorder) == "boolean" then
                savedUI.SnowBorder = decoded.UI.SnowBorder
            end
        end

        return {
            Version = 4,
            Toggles = activeToggles,
            Dropdowns = savedDropdowns,
            Sliders = savedSliders,
            Inputs = savedInputs,
            Keybinds = savedKeybinds,
            Colors = savedColors,
            UI = savedUI,
        }
    end

    local cachedSettingsRaw
    pcall(function()
        cachedSettingsRaw = executionEnv[Assets.SETTINGS_CACHE_KEY]
    end)

    local cachedSettings = DecodeSettings(cachedSettingsRaw)
    if cachedSettings then
        loadedSettings = cachedSettings
    end

    local settingsLoadedFromFile = false
    if type(Assets.readfile) == "function" then
        local readOk, raw = pcall(Assets.readfile, Assets.SETTINGS_FILE)
        if readOk and type(raw) == "string" and raw ~= "" then
            local fileSettings = DecodeSettings(raw)
            if fileSettings then
                loadedSettings = fileSettings
                settingsLoadedFromFile = true
                pcall(function()
                    executionEnv[Assets.SETTINGS_CACHE_KEY] = raw
                end)
            else
                warn("[YanzHub] Settings file is invalid JSON; session cache will be used.")
            end
        end
    end

    if settingsLoadedFromFile then
        print("[YanzHub] Settings loaded from file:", Assets.SETTINGS_FILE)
    elseif cachedSettings then
        print("[YanzHub] Settings restored from executor session cache.")
    else
        print("[YanzHub] No saved settings found; using defaults.")
    end
end

local function GetCardTransparency(isHovered)
    if not transparentBgEnabled then
        return 0
    end
    return isHovered and 0.14 or 0.24
end

local TWEEN_FAST = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_SMOOTH = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TWEEN_SPRING = TweenInfo.new(0.18, Enum.EasingStyle.Expo, Enum.EasingDirection.Out)
local TWEEN_TOGGLE = TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

-- [ CORNER-SAFE SURFACE HELPER ]
local function CreateCornerSafeSurface(parent, color, radius, roundedCorners, zIndex)
    local surface = Instance.new("Frame")
    surface.Name = "CornerSafeBg"
    surface.Parent = parent
    surface.BackgroundColor3 = color
    surface.BackgroundTransparency = 0
    surface.BorderSizePixel = 0
    surface.Size = UDim2.new(1, 0, 1, 0)
    surface.Active = false
    surface.Selectable = false
    surface.ZIndex = zIndex

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = surface

    local patchSize = radius + 1
    local function addSquarePatch(name, anchor, pos)
        local patch = Instance.new("Frame")
        patch.Name = name
        patch.Parent = surface
        patch.BackgroundColor3 = color
        patch.BackgroundTransparency = 0
        patch.BorderSizePixel = 0
        patch.AnchorPoint = anchor
        patch.Position = pos
        patch.Size = UDim2.new(0, patchSize, 0, patchSize)
        patch.Active = false
        patch.Selectable = false
        patch.ZIndex = zIndex
    end

    if not roundedCorners.TL then
        addSquarePatch("SquareTL", Vector2.new(0, 0), UDim2.new(0, 0, 0, 0))
    end
    if not roundedCorners.TR then
        addSquarePatch("SquareTR", Vector2.new(1, 0), UDim2.new(1, 0, 0, 0))
    end
    if not roundedCorners.BL then
        addSquarePatch("SquareBL", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0))
    end
    if not roundedCorners.BR then
        addSquarePatch("SquareBR", Vector2.new(1, 1), UDim2.new(1, 0, 1, 0))
    end

    return surface
end

local function UpdateCornerSafeSurface(surface, newColor, animated, newTransparency)
    if not surface then return end
    local props = {BackgroundColor3 = newColor}
    if newTransparency ~= nil then
        props.BackgroundTransparency = newTransparency
    end
    if animated then
        TweenService:Create(surface, TWEEN_SMOOTH, props):Play()
    else
        surface.BackgroundColor3 = newColor
        if newTransparency ~= nil then
            surface.BackgroundTransparency = newTransparency
        end
    end
    for _, child in ipairs(surface:GetChildren()) do
        if child:IsA("Frame") then
            if animated then
                TweenService:Create(child, TWEEN_SMOOTH, props):Play()
            else
                child.BackgroundColor3 = newColor
                if newTransparency ~= nil then
                    child.BackgroundTransparency = newTransparency
                end
            end
        end
    end
end

-- [ PROCEDURAL VECTOR ICON ENGINE ]
local IconEngine = {}

local function AddPart(parent, props)
    local part = Instance.new("Frame")
    part.Name = props.Name or "V"
    part.BorderSizePixel = 0
    part.BackgroundColor3 = props.Color or THEME.TextPrimary
    part.BackgroundTransparency = props.Fill and 0 or 1
    part.AnchorPoint = props.Anchor or Vector2.new(0.5, 0.5)
    part.Position = props.Pos or UDim2.new(0.5, 0, 0.5, 0)
    part.Size = props.Size or UDim2.new(0, 4, 0, 4)
    part.Rotation = props.Rot or 0
    part.ZIndex = props.ZIndex or parent.ZIndex
    part.Active = false
    part.Selectable = false
    part.Parent = parent

    if props.Fill then
        part:SetAttribute("IconTintFill", true)
    end

    if props.Radius then
        local corner = Instance.new("UICorner")
        corner.CornerRadius = props.Radius
        corner.Parent = part
    end

    if props.Stroke then
        local stroke = Instance.new("UIStroke")
        stroke.Color = props.Color or THEME.TextPrimary
        stroke.Thickness = props.Stroke
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = part
        stroke:SetAttribute("IconTintStroke", true)
    end

    return part
end

local IconAliases = {
    cash = "money",
    coin = "money",
    dollar = "money",
    fight = "combat",
    pvp = "combat",
    weapon = "sword",
    tp = "teleport",
    warp = "teleport",
    world = "globe",
    network = "globe",
    store = "shop",
    cart = "shop",
    bag = "shop",
    tool = "wrench",
    tools = "wrench",
    alert = "warning",
    warn = "warning",
    safe = "shield",
    security = "shield",
    disk = "save",
    dir = "folder",
    config = "folder",
    delete = "trash",
    remove = "trash",
    clipboard = "copy",
    url = "link",
    chain = "link",
    community = "discord",
    chat = "discord",
    run = "play",
    start = "play",
    view = "eye",
    exit = "power",
    shutdown = "power",
    off = "power",
    leave = "logout",
    signout = "logout",
    sign = "logout",
    script = "code",
    dev = "code",
    developer = "code",
    bug = "code",
    console = "terminal",
    cmd = "terminal",
    shell = "terminal",
    love = "heart",
    hp = "heart",
    health = "heart",
    bolt = "zap",
    lightning = "zap",
    energy = "zap",
    speed = "zap",
    banner = "flag",
    report = "flag",
    king = "crown",
    queen = "crown",
    rank = "crown",
    vip = "crown",
    diamond = "gem",
    crystal = "gem",
    present = "gift",
    reward = "gift",
    daily = "gift",
    time = "timer",
    stopwatch = "timer",
    notif = "bell",
    notification = "bell",
    alarm = "bell",
    import = "download",
    export = "upload",
    share = "upload",
    write = "edit",
    pencil = "edit",
    rename = "edit",
    add = "plus",
    create = "plus",
    new = "plus",
    subtract = "minus",
    account = "user",
    profile = "user",
    person = "user",
    people = "users",
    team = "users",
    friends = "users",
    aim = "target",
    focus = "target",
    scope = "crosshair",
    dead = "skull",
    death = "skull",
    flame = "fire",
    hot = "fire",
    day = "sun",
    light = "sun",
    night = "moon",
    dark = "moon",
    weather = "cloud",
    cold = "snowflake",
    freeze = "snowflake",
    winter = "snowflake",
    block = "ban",
    mute = "ban",
    help = "question",
    faq = "question",
    guide = "book",
    docs = "book",
    wiki = "book",
    stats = "chart",
    graph = "chart",
    analytics = "chart",
    win = "trophy",
    champion = "trophy",
    award = "medal",
    fly = "rocket",
    launch = "rocket",
    more = "grid",
    tiles = "grid",
    menu = "list",
    rows = "list",
    funnel = "filter",
    location = "pin",
    marker = "pin",
    photo = "image",
    picture = "image",
    gallery = "image",
    song = "music",
    note = "music",
    audio = "music",
    sound = "volume",
    speaker = "volume",
    voice = "volume",
}

local IconBuilders = {}

-- [ ICONS ]
IconBuilders.hub_logo = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.68, 0, 0.68, 0), Rot = 45, Color = c, Stroke = 1.6, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Rot = 45, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.general = function(h, c, z)
    local positions = {
        UDim2.new(0.27, 0, 0.27, 0),
        UDim2.new(0.73, 0, 0.27, 0),
        UDim2.new(0.27, 0, 0.73, 0),
        UDim2.new(0.73, 0, 0.73, 0),
    }
    for i, pos in ipairs(positions) do
        AddPart(h, {Pos = pos, Size = UDim2.new(0.32, 0, 0.32, 0), Color = c, Fill = (i == 1), Stroke = (i ~= 1) and 1.3 or nil, Radius = UDim.new(0, 2), ZIndex = z})
    end
end

IconBuilders.raids = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.68, 0, 0.68, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.1, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.9, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.1, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.9, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.hogyoku = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.64, 0, 0.64, 0), Rot = 45, Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.26, 0, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.races = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.48, 0), Size = UDim2.new(0.68, 0, 0.72, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 4), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.48, 0), Size = UDim2.new(0, 1.5, 0.44, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.new(0.42, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.visuals = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.88, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.character = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.28, 0), Size = UDim2.new(0.36, 0, 0.36, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.76, 0), Size = UDim2.new(0.74, 0, 0.34, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.settings = function(h, c, z)
    local rows = {
        {y = 0.24, knobX = 0.32},
        {y = 0.50, knobX = 0.70},
        {y = 0.76, knobX = 0.42},
    }
    for _, r in ipairs(rows) do
        AddPart(h, {Pos = UDim2.new(0.5, 0, r.y, 0), Size = UDim2.new(0.84, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
        AddPart(h, {Pos = UDim2.new(r.knobX, 0, r.y, 0), Size = UDim2.new(0, 5, 0, 5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    end
end

IconBuilders.games = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.88, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 5), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.3, 0, 0.52, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.3, 0, 0.52, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.66, 0, 0.46, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.76, 0, 0.58, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.search = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.42, 0), Size = UDim2.new(0.56, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.76, 0, 0.76, 0), Size = UDim2.new(0.32, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.refresh = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.72, 0, 0.72, 0), Color = c, Stroke = 1.5, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.76, 0, 0.24, 0), Size = UDim2.new(0, 4, 0, 4), Rot = 45, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.minimize = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.54, 0), Size = UDim2.new(0.68, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.maximize = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.restore = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.58, 0), Size = UDim2.new(0.5, 0, 0.5, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.6, 0, 0.4, 0), Size = UDim2.new(0.5, 0, 0.5, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.close = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.76, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.76, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.chevron = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.52, 0, 0.36, 0), Size = UDim2.new(0.46, 0, 0, 1.6), Rot = 42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.52, 0, 0.64, 0), Size = UDim2.new(0.46, 0, 0, 1.6), Rot = -42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.spark = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.55, 0, 0.55, 0), Rot = 45, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.resize_grip = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.52, 0, 0.52, 0), Size = UDim2.new(0.74, 0, 0, 1.5), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.73, 0, 0.73, 0), Size = UDim2.new(0.40, 0, 0, 1.5), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.home = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.30, 0), Size = UDim2.new(0.50, 0, 0, 1.6), Rot = -38, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.68, 0, 0.30, 0), Size = UDim2.new(0.50, 0, 0, 1.6), Rot = 38, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.60, 0, 0.44, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.72, 0), Size = UDim2.new(0.20, 0, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.farm = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.54, 0), Size = UDim2.new(0, 1.6, 0.56, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.34, 0), Size = UDim2.new(0.34, 0, 0.20, 0), Rot = 32, Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.68, 0, 0.30, 0), Size = UDim2.new(0.34, 0, 0.20, 0), Rot = -32, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.84, 0), Size = UDim2.new(0.66, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.money = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0.84, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 1.4, 0.54, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.38, 0), Size = UDim2.new(0.30, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.50, 0), Size = UDim2.new(0.30, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.30, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.combat = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.46, 0), Size = UDim2.new(0.82, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.46, 0), Size = UDim2.new(0.82, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.72, 0), Size = UDim2.new(0.28, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.72, 0), Size = UDim2.new(0.28, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.sword = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.56, 0, 0.44, 0), Size = UDim2.new(0.76, 0, 0, 2.0), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.34, 0, 0.66, 0), Size = UDim2.new(0.34, 0, 0, 1.8), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.22, 0, 0.78, 0), Size = UDim2.new(0.18, 0, 0.18, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.teleport = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.46, 0, 0.56, 0), Size = UDim2.new(0.64, 0, 0.64, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.38, 0), Size = UDim2.new(0.44, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.22, 0), Size = UDim2.new(0.26, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.80, 0, 0.30, 0), Size = UDim2.new(0, 1.6, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.map = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.38, 0), Size = UDim2.new(0.50, 0, 0.50, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.38, 0), Size = UDim2.new(0.18, 0, 0.18, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.70, 0), Size = UDim2.new(0, 1.8, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.56, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.server = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.82, 0, 0.30, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.70, 0), Size = UDim2.new(0.82, 0, 0.30, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.24, 0, 0.30, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.24, 0, 0.70, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.64, 0, 0.30, 0), Size = UDim2.new(0.24, 0, 0, 1.3), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.64, 0, 0.70, 0), Size = UDim2.new(0.24, 0, 0, 1.3), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.globe = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.82, 0, 0.82, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.38, 0, 0.82, 0), Color = c, Stroke = 1.2, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.80, 0, 0, 1.3), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.shop = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.28, 0), Size = UDim2.new(0.38, 0, 0.30, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.72, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.52, 0), Size = UDim2.new(0, 2.2, 0, 2.2), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.52, 0), Size = UDim2.new(0, 2.2, 0, 2.2), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
end

IconBuilders.misc = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.86, 0, 0.54, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.50, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.wrench = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.58, 0), Size = UDim2.new(0.64, 0, 0, 2.2), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.68, 0, 0.32, 0), Size = UDim2.new(0.36, 0, 0.36, 0), Color = c, Stroke = 1.6, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.22, 0, 0.78, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.info = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0.84, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0, 2.4, 0, 2.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.8, 0.30, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.warning = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.68, 0, 0.68, 0), Rot = 45, Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.new(0, 1.8, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.68, 0), Size = UDim2.new(0, 2.2, 0, 2.2), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.shield = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.48, 0), Size = UDim2.new(0.68, 0, 0.76, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 5), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.54, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Rot = 42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.56, 0, 0.48, 0), Size = UDim2.new(0.32, 0, 0, 1.6), Rot = -48, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.key = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.5, 0), Size = UDim2.new(0.38, 0, 0.38, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.66, 0, 0.5, 0), Size = UDim2.new(0.44, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.62, 0), Size = UDim2.new(0, 1.6, 0.18, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.84, 0, 0.60, 0), Size = UDim2.new(0, 1.6, 0.15, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.lock = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.40, 0, 0.34, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.68, 0, 0.46, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0, 2.6, 0, 4.2), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
end

IconBuilders.save = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.76, 0, 0.76, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.46, 0, 0.25, 0), Size = UDim2.new(0.36, 0, 0.22, 0), Color = c, Stroke = 1.2, Radius = UDim.new(0, 1), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.68, 0), Size = UDim2.new(0.46, 0, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.folder = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.30, 0, 0.28, 0), Size = UDim2.new(0.34, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.56, 0), Size = UDim2.new(0.80, 0, 0.54, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
end

IconBuilders.trash = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.18, 0), Size = UDim2.new(0.28, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.28, 0), Size = UDim2.new(0.76, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.56, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.62, 0), Size = UDim2.new(0, 1.3, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.58, 0, 0.62, 0), Size = UDim2.new(0, 1.3, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.copy = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.38, 0), Size = UDim2.new(0.50, 0, 0.56, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.62, 0), Size = UDim2.new(0.50, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.link = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.36, 0, 0.62, 0), Size = UDim2.new(0.46, 0, 0.26, 0), Rot = -45, Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.64, 0, 0.38, 0), Size = UDim2.new(0.46, 0, 0.26, 0), Rot = -45, Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.discord = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.50, 0), Size = UDim2.new(0.86, 0, 0.62, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 6), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.36, 0, 0.52, 0), Size = UDim2.new(0, 3.0, 0, 3.0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.64, 0, 0.52, 0), Size = UDim2.new(0, 3.0, 0, 3.0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.new(0.36, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.play = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.30, 0, 0.50, 0), Size = UDim2.new(0, 1.8, 0.64, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.55, 0, 0.36, 0), Size = UDim2.new(0.56, 0, 0, 1.8), Rot = 30, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.55, 0, 0.64, 0), Size = UDim2.new(0.56, 0, 0, 1.8), Rot = -30, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.eye = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.88, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.check = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.58, 0), Size = UDim2.new(0.34, 0, 0, 1.8), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.60, 0, 0.48, 0), Size = UDim2.new(0.56, 0, 0, 1.8), Rot = -48, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.star = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0), Rot = 45, Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.24, 0, 0.24, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.power = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.56, 0), Size = UDim2.new(0.70, 0, 0.70, 0), Color = c, Stroke = 1.5, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.26, 0), Size = UDim2.new(0, 1.8, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.logout = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.34, 0, 0.5, 0), Size = UDim2.new(0.42, 0, 0.70, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.5, 0), Size = UDim2.new(0.34, 0, 0, 1.7), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.76, 0, 0.36, 0), Size = UDim2.new(0.22, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.76, 0, 0.64, 0), Size = UDim2.new(0.22, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.code = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.30, 0, 0.42, 0), Size = UDim2.new(0.32, 0, 0, 1.7), Rot = -55, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.30, 0, 0.58, 0), Size = UDim2.new(0.32, 0, 0, 1.7), Rot = 55, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.70, 0, 0.42, 0), Size = UDim2.new(0.32, 0, 0, 1.7), Rot = 55, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.70, 0, 0.58, 0), Size = UDim2.new(0.32, 0, 0, 1.7), Rot = -55, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.terminal = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.86, 0, 0.68, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.40, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Rot = -50, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.56, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Rot = 50, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.60, 0, 0.64, 0), Size = UDim2.new(0.26, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.heart = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.34, 0, 0.36, 0), Size = UDim2.new(0.38, 0, 0.38, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.66, 0, 0.36, 0), Size = UDim2.new(0.38, 0, 0.38, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.56, 0, 0.56, 0), Rot = 45, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.zap = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.58, 0, 0.26, 0), Size = UDim2.new(0.34, 0, 0.40, 0), Rot = 26, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.44, 0, 0.60, 0), Size = UDim2.new(0.34, 0, 0.44, 0), Rot = 26, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.44, 0), Size = UDim2.new(0.30, 0, 0.30, 0), Rot = 26, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.flag = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.26, 0, 0.52, 0), Size = UDim2.new(0, 1.7, 0.76, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.58, 0, 0.32, 0), Size = UDim2.new(0.52, 0, 0.34, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.crown = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.68, 0), Size = UDim2.new(0.74, 0, 0.20, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.24, 0, 0.42, 0), Size = UDim2.new(0.24, 0, 0.36, 0), Rot = 18, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.34, 0), Size = UDim2.new(0.24, 0, 0.46, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.76, 0, 0.42, 0), Size = UDim2.new(0.24, 0, 0.36, 0), Rot = -18, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.gem = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.66, 0, 0.66, 0), Rot = 45, Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.38, 0, 0, 1.3), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.gift = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.36, 0, 0.24, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.72, 0, 0.46, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0, 1.6, 0.46, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0, 1.6, 0.24, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
end

IconBuilders.timer = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0.70, 0, 0.70, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.6, 0.28, 0), Rot = -42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.16, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.16, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.bell = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.50, 0), Size = UDim2.new(0.58, 0, 0.60, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.18, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.84, 0), Size = UDim2.new(0.20, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.download = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.36, 0), Size = UDim2.new(0, 1.8, 0.32, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.37, 0, 0.28, 0), Size = UDim2.new(0.24, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.63, 0, 0.28, 0), Size = UDim2.new(0.24, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.62, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.20, 0, 0.78, 0), Size = UDim2.new(0, 1.6, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.80, 0, 0.78, 0), Size = UDim2.new(0, 1.6, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.upload = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.60, 0), Size = UDim2.new(0, 1.8, 0.32, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.37, 0, 0.68, 0), Size = UDim2.new(0.24, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.63, 0, 0.68, 0), Size = UDim2.new(0.24, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.14, 0), Size = UDim2.new(0, 1.8, 0.34, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.62, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.20, 0, 0.78, 0), Size = UDim2.new(0, 1.6, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.80, 0, 0.78, 0), Size = UDim2.new(0, 1.6, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.edit = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.40, 0, 0.60, 0), Size = UDim2.new(0.52, 0, 0, 2.2), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.66, 0, 0.34, 0), Size = UDim2.new(0.34, 0, 0, 2.2), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.24, 0, 0.76, 0), Size = UDim2.new(0.26, 0, 0.16, 0), Rot = -45, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
end

IconBuilders.plus = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.70, 0, 0, 2.0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 2.0, 0.70, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.minus = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.70, 0, 0, 2.0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.user = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.32, 0), Size = UDim2.new(0.36, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.78, 0), Size = UDim2.new(0.70, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.users = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.36, 0, 0.34, 0), Size = UDim2.new(0.30, 0, 0.30, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.40, 0, 0.76, 0), Size = UDim2.new(0.54, 0, 0.32, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.70, 0, 0.36, 0), Size = UDim2.new(0.26, 0, 0.26, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.74, 0), Size = UDim2.new(0.42, 0, 0.28, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.target = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.82, 0, 0.82, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.48, 0, 0.48, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.crosshair = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.80, 0, 0.80, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 1.6, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.26, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.skull = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.new(0.64, 0, 0.62, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.42, 0), Size = UDim2.new(0.14, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.42, 0), Size = UDim2.new(0.14, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.76, 0), Size = UDim2.new(0, 1.4, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.58, 0, 0.76, 0), Size = UDim2.new(0, 1.4, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.fire = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.62, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.34, 0), Size = UDim2.new(0.30, 0, 0.40, 0), Rot = 18, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.66, 0), Size = UDim2.new(0.20, 0, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.sun = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.44, 0, 0.44, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    for i = 0, 7 do
        local a = math.rad(i * 45)
        AddPart(h, {
            Pos = UDim2.new(0.5 + math.cos(a) * 0.34, 0, 0.5 + math.sin(a) * 0.34, 0),
            Size = UDim2.new(0.20, 0, 0, 1.6),
            Rot = math.deg(a),
            Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z,
        })
    end
end

IconBuilders.moon = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.44, 0, 0.5, 0), Size = UDim2.new(0.72, 0, 0.72, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    local cutout = AddPart(h, {Pos = UDim2.new(0.63, 0, 0.40, 0), Size = UDim2.new(0.58, 0, 0.58, 0), Color = THEME.Canvas, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    cutout:SetAttribute("IconTintFill", nil)
    cutout:SetAttribute("IconTintCutout", true)
end

IconBuilders.cloud = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.44, 0), Size = UDim2.new(0.40, 0, 0.40, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.52, 0), Size = UDim2.new(0.46, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.66, 0), Size = UDim2.new(0.72, 0, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.snowflake = function(h, c, z)
    for i = 0, 2 do
        AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0, 1.5), Rot = i * 60, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    end
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.14, 0, 0.14, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.ban = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.82, 0, 0.82, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.74, 0, 0, 1.7), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.question = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.34, 0), Size = UDim2.new(0.52, 0, 0.40, 0), Color = c, Stroke = 1.5, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.7, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.80, 0), Size = UDim2.new(0, 2.4, 0, 2.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.book = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.76, 0, 0.68, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 1.4, 0.56, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.chart = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.62, 0), Size = UDim2.new(0.14, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.14, 0, 0.56, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.40, 0), Size = UDim2.new(0.14, 0, 0.80, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.80, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.trophy = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.36, 0), Size = UDim2.new(0.48, 0, 0.44, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 4), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.70, 0), Size = UDim2.new(0.14, 0, 0.24, 0), Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.46, 0, 0.12, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.medal = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.26, 0), Size = UDim2.new(0.24, 0, 0.36, 0), Rot = 18, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.26, 0), Size = UDim2.new(0.24, 0, 0.36, 0), Rot = -18, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.46, 0, 0.46, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
end

IconBuilders.rocket = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.40, 0), Size = UDim2.new(0.42, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.30, 0, 0.30, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.34, 0, 0.72, 0), Size = UDim2.new(0.22, 0, 0.28, 0), Rot = 24, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.66, 0, 0.72, 0), Size = UDim2.new(0.22, 0, 0.28, 0), Rot = -24, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.84, 0), Size = UDim2.new(0.18, 0, 0.24, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.grid = function(h, c, z)
    local cells = {
        UDim2.new(0.28, 0, 0.28, 0),
        UDim2.new(0.72, 0, 0.28, 0),
        UDim2.new(0.28, 0, 0.72, 0),
        UDim2.new(0.72, 0, 0.72, 0),
    }
    for i, pos in ipairs(cells) do
        AddPart(h, {Pos = pos, Size = UDim2.new(0.36, 0, 0.36, 0), Color = c, Fill = (i % 2 == 0), Stroke = (i % 2 == 1) and 1.3 or nil, Radius = UDim.new(0, 2), ZIndex = z})
    end
end

IconBuilders.list = function(h, c, z)
    for i = 0, 2 do
        local y = 0.28 + i * 0.22
        AddPart(h, {Pos = UDim2.new(0.22, 0, y, 0), Size = UDim2.new(0, 2.4, 0, 2.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
        AddPart(h, {Pos = UDim2.new(0.60, 0, y, 0), Size = UDim2.new(0.52, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    end
end

IconBuilders.filter = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.34, 0), Size = UDim2.new(0.52, 0, 0, 1.7), Rot = -38, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.68, 0, 0.34, 0), Size = UDim2.new(0.52, 0, 0, 1.7), Rot = 38, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.34, 0, 0.34, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.pin = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.36, 0), Size = UDim2.new(0.46, 0, 0.46, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.36, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.72, 0), Size = UDim2.new(0, 1.8, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.camera = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.80, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 4), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.new(0.30, 0, 0.14, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.image = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.80, 0, 0.68, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.34, 0), Size = UDim2.new(0.14, 0, 0.14, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.40, 0, 0.70, 0), Size = UDim2.new(0.34, 0, 0, 1.6), Rot = -32, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.64, 0, 0.56, 0), Size = UDim2.new(0.34, 0, 0, 1.6), Rot = -32, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.music = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.36, 0), Size = UDim2.new(0, 1.8, 0.44, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.28, 0), Size = UDim2.new(0.24, 0, 0.16, 0), Rot = -18, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.68, 0), Size = UDim2.new(0.24, 0, 0.20, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.volume = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.34, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.46, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.46, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.5, 0), Size = UDim2.new(0.26, 0, 0.52, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

function IconEngine.ResolveName(iconName)
    if type(iconName) ~= "string" then
        return nil
    end
    local key = string.lower(string.gsub(iconName, "^%s*(.-)%s*$", "%1"))
    if IconBuilders[key] then
        return key
    end
    local aliased = IconAliases[key]
    if aliased and IconBuilders[aliased] then
        return aliased
    end
    return nil
end

function IconEngine.Has(iconName)
    return IconEngine.ResolveName(iconName) ~= nil
end

function IconEngine.GetNames()
    local names = {}
    for name in pairs(IconBuilders) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function IconEngine.Create(iconName, parent, sizePx, color, zIndex)
    local holder = Instance.new("Frame")
    holder.Name = "Icon_" .. tostring(iconName or "spark")
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.Size = UDim2.new(0, sizePx, 0, sizePx)
    holder.ZIndex = zIndex or (parent and parent.ZIndex + 1 or 5)
    holder.Active = false
    holder.Selectable = false
    holder.Parent = parent

    local c = color or THEME.TextPrimary
    local z = holder.ZIndex

    if type(iconName) == "string" then
        local asset = nil
        if string.match(iconName, "^rbxassetid://") or string.match(iconName, "^rbxthumb://") then
            asset = iconName
        elseif string.match(iconName, "^%d+$") then
            asset = "rbxassetid://" .. iconName
        end
        if asset then
            local img = Instance.new("ImageLabel")
            img.Name = "IconImage"
            img.BackgroundTransparency = 1
            img.BorderSizePixel = 0
            img.Size = UDim2.new(1, 0, 1, 0)
            img.Image = asset
            img.ImageColor3 = c
            img.ScaleType = Enum.ScaleType.Fit
            img.ZIndex = z
            img.Active = false
            img.Selectable = false
            img.Parent = holder
            img:SetAttribute("IconTintImage", true)
            return holder
        end
    end

    local resolved = IconEngine.ResolveName(iconName)
    local builder = (resolved and IconBuilders[resolved]) or IconBuilders.spark
    builder(holder, c, z)

    return holder
end

function IconEngine.SetColor(iconHolder, newColor, animated)
    if not iconHolder then return end
    for _, desc in ipairs(iconHolder:GetDescendants()) do
        if desc:IsA("Frame") and desc:GetAttribute("IconTintFill") then
            if animated then
                TweenService:Create(desc, TWEEN_FAST, {BackgroundColor3 = newColor}):Play()
            else
                desc.BackgroundColor3 = newColor
            end
        elseif desc:IsA("Frame") and desc:GetAttribute("IconTintCutout") then
            if animated then
                TweenService:Create(desc, TWEEN_FAST, {BackgroundColor3 = THEME.Canvas}):Play()
            else
                desc.BackgroundColor3 = THEME.Canvas
            end
        elseif desc:IsA("UIStroke") and desc:GetAttribute("IconTintStroke") then
            if animated then
                TweenService:Create(desc, TWEEN_FAST, {Color = newColor}):Play()
            else
                desc.Color = newColor
            end
        elseif desc:IsA("ImageLabel") and desc:GetAttribute("IconTintImage") then
            if animated then
                TweenService:Create(desc, TWEEN_FAST, {ImageColor3 = newColor}):Play()
            else
                desc.ImageColor3 = newColor
            end
        end
    end
end

-- [ STACKED TOAST NOTIFICATION SYSTEM ]
local notificationsDisabled = false
local ShowNotification
local SetNotificationsDisabled
do
    local ToastContainer = Instance.new("Frame")
    ToastContainer.Name = "ToastContainer"
    ToastContainer.Parent = YanzHubUI
    ToastContainer.BackgroundTransparency = 1
    ToastContainer.AnchorPoint = Vector2.new(1, 1)
    ToastContainer.Position = UDim2.new(1, -14, 1, -14)
    ToastContainer.Size = UDim2.new(0, 300, 0, 220)
    ToastContainer.ZIndex = 120

    local ToastLayout = Instance.new("UIListLayout")
    ToastLayout.Parent = ToastContainer
    ToastLayout.SortOrder = Enum.SortOrder.LayoutOrder
    ToastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    ToastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    ToastLayout.Padding = UDim.new(0, 5)

    local toastOrderCounter = 0

    local function ClearAllToasts()
        for _, child in ipairs(ToastContainer:GetChildren()) do
            if child:IsA("Frame") then
                child:Destroy()
            end
        end
    end

    ShowNotification = function(message, titleText, accentColor, iconName)
        if notificationsDisabled then
            return
        end
        toastOrderCounter = toastOrderCounter + 1

        local toast = Instance.new("Frame")
        toast.Name = "Toast_" .. toastOrderCounter
        toast.LayoutOrder = toastOrderCounter
        toast.Parent = ToastContainer
        toast.BackgroundColor3 = THEME.Void
        toast.BackgroundTransparency = 1
        toast.Size = UDim2.new(1, 0, 0, 38)
        toast.ClipsDescendants = true
        toast.ZIndex = 121

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 2)
        corner.Parent = toast

        local stroke = Instance.new("UIStroke")
        stroke.Color = THEME.BorderBright
        stroke.Thickness = 1
        stroke.Transparency = 1
        stroke.Parent = toast

        local accentBar = Instance.new("Frame")
        accentBar.Parent = toast
        accentBar.BackgroundColor3 = accentColor or THEME.Accent
        accentBar.BorderSizePixel = 0
        accentBar.Position = UDim2.new(0, 0, 0, 0)
        accentBar.Size = UDim2.new(0, 2, 1, 0)
        accentBar.ZIndex = 122

        local heading = Instance.new("TextLabel")
        heading.Parent = toast
        heading.BackgroundTransparency = 1
        heading.Position = UDim2.new(0, 10, 0, 4)
        heading.Size = UDim2.new(1, -18, 0, 13)
        heading.Font = Enum.Font.Code
        heading.Text = "[" .. string.upper(tostring(titleText or "YANZHUB")) .. "]"
        heading.TextColor3 = accentColor or THEME.Accent
        heading.TextSize = 10
        heading.TextXAlignment = Enum.TextXAlignment.Left
        heading.TextTransparency = 1
        heading.ZIndex = 122

        local body = Instance.new("TextLabel")
        body.Parent = toast
        body.BackgroundTransparency = 1
        body.Position = UDim2.new(0, 10, 0, 18)
        body.Size = UDim2.new(1, -18, 0, 15)
        body.Font = Enum.Font.Gotham
        body.Text = message or "Action unavailable."
        body.TextColor3 = THEME.TextPrimary
        body.TextSize = 11
        body.TextXAlignment = Enum.TextXAlignment.Left
        body.TextTruncate = Enum.TextTruncate.AtEnd
        body.TextTransparency = 1
        body.ZIndex = 122

        local progress = Instance.new("Frame")
        progress.Parent = toast
        progress.BackgroundColor3 = accentColor or THEME.Accent
        progress.BackgroundTransparency = 0.55
        progress.BorderSizePixel = 0
        progress.Position = UDim2.new(0, 2, 1, -1)
        progress.Size = UDim2.new(1, -2, 0, 1)
        progress.ZIndex = 122

        TweenService:Create(toast, TWEEN_SMOOTH, {BackgroundTransparency = transparentBgEnabled and 0.18 or 0.04}):Play()
        TweenService:Create(stroke, TWEEN_SMOOTH, {Transparency = 0}):Play()
        TweenService:Create(heading, TWEEN_SMOOTH, {TextTransparency = 0}):Play()
        TweenService:Create(body, TWEEN_SMOOTH, {TextTransparency = 0}):Play()
        TweenService:Create(progress, TweenInfo.new(2.8, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 0, 1)
        }):Play()

        task.delay(2.8, function()
            if not toast or not toast.Parent then return end
            local fadeOut = TweenService:Create(toast, TWEEN_FAST, {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0)
            })
            TweenService:Create(stroke, TWEEN_FAST, {Transparency = 1}):Play()
            TweenService:Create(heading, TWEEN_FAST, {TextTransparency = 1}):Play()
            TweenService:Create(body, TWEEN_FAST, {TextTransparency = 1}):Play()
            fadeOut:Play()
            fadeOut.Completed:Connect(function()
                if toast then toast:Destroy() end
            end)
        end)
    end

    SetNotificationsDisabled = function(disabled, silent)
        notificationsDisabled = (disabled == true)
        if notificationsDisabled then
            ToastContainer.Visible = false
            ClearAllToasts()
        else
            ToastContainer.Visible = true
            if not silent then
                ShowNotification("GUI notifications enabled.", "Settings", THEME.Success)
            end
        end
        if not silent and SaveSettings then
            SaveSettings()
        end
    end
end

-- =============================================================
-- [ TAB MODULES — แยกฟังก์ชั่นตามแต่ละ Tab เพื่อให้อ่านและแก้ไขง่าย ]
-- =============================================================
-- วิธีเพิ่มโค้ดการทำงานจริง:
--   • สำหรับ Toggle    -> แก้ใน onToggle = function(enabled) ... end
--   • สำหรับ Action    -> แก้ใน onClick  = function() ... end
--   • สำหรับ Segmented -> แก้ใน onSelect = function(value) ... end
--   • ctx.Notify(msg, title, color) สำหรับแสดงแจ้งเตือน
--   • ctx.OpenTab("TabName")        สำหรับสลับหน้า Tab
--   • ctx.OpenGames()               สำหรับเปิดหน้า Supported Games
--   • ctx.SetTheme("Black"/"White") สำหรับสลับธีมสี
-- =============================================================
local TabModules = {}

-- [ TAB 1: GENERAL ]
function TabModules.General(ctx)
    return {
        Name = "General",
        Icon = "general",
        Group = "Modules",
        Order = 2,
        Subtitle = "Workspace shortcuts and live game compatibility.",
        Items = {
            {
                section = "Workspace",
            },
            {
                title = "Supported games",
                description = "View the live list of supported experiences",
                buttonLabel = "Open",
                onClick = function()
                    ctx.OpenGames()
                end,
            },
            {
                title = "Appearance",
                description = "Customize interface theme settings",
                buttonLabel = "Open",
                onClick = function()
                    ctx.OpenTab("Settings")
                end,
            },
        },
    }
end

-- [ TAB 2: RAIDS ]
function TabModules.Raids(ctx)
    return {
        Name = "Raids",
        Icon = "raids",
        Group = "Modules",
        Order = 3,
        Subtitle = "Configure automatic raid entry and safety protocols.",
        Items = {
            {
                section = "Raid settings",
            },
            {
                title = "Auto Raid",
                description = "Automatically join and complete raids",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Auto Raid " .. (enabled and "enabled." or "disabled."), "Raids", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Safe Mode",
                description = "Use conservative settings during raids",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Safe Mode " .. (enabled and "enabled." or "disabled."), "Raids", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Auto Start",
                description = "Start a raid when a party is available",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Auto Start " .. (enabled and "enabled." or "disabled."), "Raids", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
        },
    }
end

-- [ TAB 3: HOGYOKU ]
function TabModules.Hogyoku(ctx)
    return {
        Name = "Hogyoku",
        Icon = "hogyoku",
        Group = "Modules",
        Order = 4,
        Subtitle = "Automate Hogyoku collection and reward claims.",
        Items = {
            {
                section = "Hogyoku",
            },
            {
                title = "Auto Collect",
                description = "Collect nearby Hogyoku rewards",
                toggle = true,
                onToggle = function(enabled)
  
                    ctx.Notify("Auto Collect " .. (enabled and "enabled." or "disabled."), "Hogyoku", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Auto Claim",
                description = "Claim available Hogyoku rewards",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Auto Claim " .. (enabled and "enabled." or "disabled."), "Hogyoku", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Safe Mode",
                description = "Pause collection when the character is in danger",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Safe Mode " .. (enabled and "enabled." or "disabled."), "Hogyoku", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
        },
    }
end

-- [ TAB 4: RACES ]
function TabModules.Races(ctx)
    return {
        Name = "Races",
        Icon = "races",
        Group = "Modules",
        Order = 5,
        Subtitle = "Unlock race paths and automate Quincy quests.",
        Items = {
            {
                title = "Unlock Fullbring",
                description = "Unlock Fullbring",
                compact = true,
                buttonLabel = "Run",
                onClick = function()

                    ctx.Notify("Unlock Fullbring action is not connected.", "Races")
                end,
            },
            {
                title = "Get Quincy",
                description = "Unlock Quincy",
                buttonLabel = "Run",
                onClick = function()

                    ctx.Notify("Get Quincy action is not connected.", "Races")
                end,
            },
            {
                section = "Quincy",
            },
            {
                title = "Auto Quincy Volt Quest [Lvl. 50+]",
                description = "Automatically do quincy Volt quest",
                toggle = true,
                onToggle = function(enabled)
                    
                    ctx.Notify("Auto Quincy Volt Quest " .. (enabled and "enabled." or "disabled."), "Races", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Safe Mode",
                description = "Safe mode for Quincy Volt Quest",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Safe Mode " .. (enabled and "enabled." or "disabled."), "Races", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Enabled Switch Servers",
                description = "Enabled switch servers",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Enabled Switch Servers " .. (enabled and "enabled." or "disabled."), "Races", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Accept Schrift Quest",
                description = "Accept Schrift Quest",
                buttonLabel = "Run",
                onClick = function()

                    ctx.Notify("Accept Schrift Quest action is not connected.", "Races")
                end,
            },
        },
    }
end

-- [ TAB 5: VISUALS ]
function TabModules.Visuals(ctx)
    return {
        Name = "Visuals",
        Icon = "visuals",
        Group = "Modules",
        Order = 6,
        Subtitle = "Customize ESP overlays and distance markers.",
        Items = {
            {
                section = "Visuals",
            },
            {
                title = "Player ESP",
                description = "Show player indicators",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Player ESP " .. (enabled and "enabled." or "disabled."), "Visuals", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Item ESP",
                description = "Highlight nearby items",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Item ESP " .. (enabled and "enabled." or "disabled."), "Visuals", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Show distance",
                description = "Display distance on visual markers",
                toggle = true,
                onToggle = function(enabled)

                    ctx.Notify("Show distance " .. (enabled and "enabled." or "disabled."), "Visuals", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
        },
    }
end

-- [ TAB 6: CHARACTER ]
function TabModules.Character(ctx)
    return {
        Name = "Character",
        Icon = "character",
        Group = "Modules",
        Order = 7,
        Subtitle = "Loadout, skill cycling, and movement assists.",
        Items = {
            {
                section = "Character",
            },
            {
                title = "Auto Equip",
                description = "Equip the selected loadout automatically",
                toggle = true,
                onToggle = function(enabled)
                    ctx.Notify("Auto Equip " .. (enabled and "enabled." or "disabled."), "Character", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Auto Skills",
                description = "Use available skills automatically",
                toggle = true,
                onToggle = function(enabled)
                    ctx.Notify("Auto Skills " .. (enabled and "enabled." or "disabled."), "Character", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Movement Assist",
                description = "Enable character movement assistance",
                toggle = true,
                onToggle = function(enabled)
                    ctx.Notify("Movement Assist " .. (enabled and "enabled." or "disabled."), "Character", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
        },
    }
end

-- [ TAB 7: SETTINGS ]
function TabModules.Settings(ctx)
    return {
        Name = "Settings",
        Icon = "settings",
        Group = "System",
        Order = 1002,
        Subtitle = "Customize theme, toggle key, transparency, notifications, and 3D winter layers.",
        Items = {
            {
                title = "Theme",
                description = "Switch between Black and White themes",
                segmented = {
                    {
                        label = "Black",
                        value = "Black",
                        swatch = Color3.fromRGB(14, 14, 18),
                    },
                    {
                        label = "White",
                        value = "White",
                        swatch = Color3.fromRGB(248, 248, 250),
                    },
                },
                getValue = function()
                    return ctx.GetTheme()
                end,
                onSelect = function(themeName)
                    ctx.SetTheme(themeName)
                end,
            },
            {
                title = "Transparent Background",
                description = "Toggle translucent glass background for the GUI",
                toggle = true,
                onToggle = function(enabled)
                    ctx.SetTransparentBackground(enabled)
                end,
            },
            {
                title = "Disable Notifications",
                description = "Mute all GUI and UI toast notifications",
                toggle = true,
                onToggle = function(enabled)
                    ctx.SetNotificationsDisabled(enabled)
                end,
            },
            {
                title = "Toggle Key",
                description = "Click to change the keyboard shortcut used to show or hide this GUI",
                keybind = true,
            },
            {
                section = "3D Snow & Snowman",
            },
            {
                title = "3D Snow Bank",
                description = "Toggle 3D snowdrifts behind the bottom of the GUI",
                toggle = true,
                onToggle = function(enabled)
                    ctx.SetSnowBankEnabled(enabled)
                end,
            },
            {
                title = "3D Falling Snow",
                description = "Toggle 3D crystal snowflakes falling inside the GUI",
                toggle = true,
                onToggle = function(enabled)
                    ctx.SetSnowfallEnabled(enabled)
                end,
            },
            {
                title = "3D Snowman",
                description = "Toggle animated 3D snowman inside the GUI",
                toggle = true,
                onToggle = function(enabled)
                    ctx.SetSnowmanEnabled(enabled)
                end,
            },
            {
                title = "3D Snow Border",
                description = "Toggle 3D snow & icicles clinging along the GUI borders at all times",
                toggle = true,
                onToggle = function(enabled)
                    ctx.SetSnowBorderEnabled(enabled)
                end,
            },
        },
    }
end

local TAB_ORDER = {
    "General",
    "Raids",
    "Hogyoku",
    "Races",
    "Visuals",
    "Character",
    "Settings",
}

local UI = {}

-- [ MAIN WINDOW CONTAINER ]
local savedWindowSize = DEFAULT_SIZE
local savedWindowPos = UDim2.new(0.5, 0, 0.5, 0)
local UpdateResponsiveTopBar

UI.MainFrame = Instance.new("Frame")
UI.MainFrame.Name = "MainFrame"
UI.MainFrame.Parent = YanzHubUI
UI.MainFrame.BackgroundColor3 = THEME.Sidebar
UI.MainFrame.BackgroundTransparency = 0
UI.MainFrame.BorderSizePixel = 0
UI.MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
UI.MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
UI.MainFrame.Size = DEFAULT_SIZE
UI.MainFrame.ClipsDescendants = true
UI.MainFrame.ZIndex = 1

do
    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, WINDOW_RADIUS)
    MainCorner.Parent = UI.MainFrame
end

UI.MainStroke = Instance.new("UIStroke")
UI.MainStroke.Parent = UI.MainFrame
UI.MainStroke.Color = THEME.BorderBright
UI.MainStroke.Thickness = 1
UI.MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

UI.UIScale = Instance.new("UIScale")
UI.UIScale.Parent = UI.MainFrame

local isWindowMaximized = false
local targetScaleValue = 1.0

local function UpdateAutoScaler()
    if isWindowMaximized then
        UI.UIScale.Scale = 1
        if UpdateResponsiveTopBar then
            UpdateResponsiveTopBar()
        end
        return
    end
    local viewport = GetViewportSize()
    local availableW = math.max(viewport.X - 28, 1)
    local availableH = math.max(viewport.Y - 36, 1)
    local refW = math.max(savedWindowSize.X.Offset, MIN_WINDOW_WIDTH)
    local refH = math.max(savedWindowSize.Y.Offset, MIN_WINDOW_HEIGHT)
    targetScaleValue = math.clamp(math.min(availableW / refW, availableH / refH), 0.38, 1)
    UI.UIScale.Scale = targetScaleValue
    if UpdateResponsiveTopBar then
        UpdateResponsiveTopBar()
    end
end

do
    local camConn = nil
    local function bindCameraViewport(cam)
        if camConn then
            pcall(function() camConn:Disconnect() end)
            camConn = nil
        end
        if cam then
            camConn = TrackConnection(cam:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateAutoScaler))
        end
        UpdateAutoScaler()
    end
    bindCameraViewport(workspace.CurrentCamera)
    TrackConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        bindCameraViewport(workspace.CurrentCamera)
    end))
end
UpdateAutoScaler()

UI.UIScale.Scale = 0.01
TweenService:Create(UI.UIScale, TWEEN_SPRING, {Scale = targetScaleValue}):Play()

-- [ FLOATING MINIMIZED HUD CHIP ]
UI.FloatingPill = Instance.new("TextButton")
UI.FloatingPill.Name = "FloatingPill"
UI.FloatingPill.Parent = YanzHubUI
UI.FloatingPill.BackgroundColor3 = THEME.Void
UI.FloatingPill.AnchorPoint = Vector2.new(0.5, 0)
UI.FloatingPill.Position = UDim2.new(0.5, 0, 0, 12)
UI.FloatingPill.Size = UDim2.new(0, 126, 0, 28)
UI.FloatingPill.Text = ""
UI.FloatingPill.AutoButtonColor = false
UI.FloatingPill.Visible = false
UI.FloatingPill.ZIndex = 100

do
    local PillCorner = Instance.new("UICorner")
    PillCorner.CornerRadius = UDim.new(0, 3)
    PillCorner.Parent = UI.FloatingPill
end

UI.PillStroke = Instance.new("UIStroke")
UI.PillStroke.Parent = UI.FloatingPill
UI.PillStroke.Color = THEME.BorderBright
UI.PillStroke.Thickness = 1

UI.PillAccentBar = Instance.new("Frame")
UI.PillAccentBar.Parent = UI.FloatingPill
UI.PillAccentBar.BackgroundColor3 = THEME.Accent
UI.PillAccentBar.BorderSizePixel = 0
UI.PillAccentBar.Position = UDim2.new(0, 0, 0, 0)
UI.PillAccentBar.Size = UDim2.new(0, 2, 1, 0)
UI.PillAccentBar.ZIndex = 101

UI.PillIcon = Instance.new("ImageLabel")
UI.PillIcon.Name = "PillLogo"
UI.PillIcon.Parent = UI.FloatingPill
UI.PillIcon.BackgroundTransparency = 1
UI.PillIcon.BorderSizePixel = 0
UI.PillIcon.AnchorPoint = Vector2.new(0, 0.5)
UI.PillIcon.Position = UDim2.new(0, 8, 0.5, 0)
UI.PillIcon.Size = UDim2.new(0, 16, 0, 16)
UI.PillIcon.ScaleType = Enum.ScaleType.Fit
UI.PillIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
UI.PillIcon.ZIndex = 101

do
    local PillIconCorner = Instance.new("UICorner")
    PillIconCorner.CornerRadius = UDim.new(0, 2)
    PillIconCorner.Parent = UI.PillIcon
end

Assets.RegisterHubLogo(UI.PillIcon)

UI.PillText = Instance.new("TextLabel")
UI.PillText.Parent = UI.FloatingPill
UI.PillText.BackgroundTransparency = 1
UI.PillText.Position = UDim2.new(0, 30, 0, 0)
UI.PillText.Size = UDim2.new(1, -46, 1, 0)
UI.PillText.Font = Enum.Font.Code
UI.PillText.Text = "YANZHUB"
UI.PillText.TextColor3 = THEME.TextPrimary
UI.PillText.TextSize = 11
UI.PillText.TextXAlignment = Enum.TextXAlignment.Left
UI.PillText.ZIndex = 101

UI.PillDot = Instance.new("Frame")
UI.PillDot.Parent = UI.FloatingPill
UI.PillDot.BackgroundColor3 = THEME.Success
UI.PillDot.BorderSizePixel = 0
UI.PillDot.AnchorPoint = Vector2.new(1, 0.5)
UI.PillDot.Position = UDim2.new(1, -9, 0.5, 0)
UI.PillDot.Size = UDim2.new(0, 5, 0, 5)
UI.PillDot.ZIndex = 101

UI.FloatingPill.MouseEnter:Connect(function()
    TweenService:Create(UI.FloatingPill, TWEEN_FAST, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = transparentBgEnabled and 0.12 or 0
    }):Play()
    TweenService:Create(UI.PillStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
end)
UI.FloatingPill.MouseLeave:Connect(function()
    TweenService:Create(UI.FloatingPill, TWEEN_FAST, {
        BackgroundColor3 = THEME.Void,
        BackgroundTransparency = transparentBgEnabled and 0.22 or 0
    }):Play()
    TweenService:Create(UI.PillStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
end)

local isGuiVisible = true
local windowToggleKey = Enum.KeyCode.RightShift
local isCapturingWindowToggleKey = false
local keybindValueLabel = nil
local ConfigStore = {
    sliders = {},
    pendingSliders = {},
    inputs = {},
    pendingInputs = {},
    keybinds = {},
    pendingKeybinds = {},
    colors = {},
    pendingColors = {},
    customKeybinds = {},
    capturingKeybind = nil,
    flags = {},
}

local function ToggleGuiState()
    isGuiVisible = not isGuiVisible
    if isGuiVisible then
        UI.FloatingPill.Visible = false
        UI.MainFrame.Visible = true
        TweenService:Create(UI.UIScale, TWEEN_SPRING, {
            Scale = isWindowMaximized and 1 or targetScaleValue
        }):Play()
    else
        local shrink = TweenService:Create(UI.UIScale, TWEEN_SMOOTH, {Scale = 0.01})
        shrink:Play()
        shrink.Completed:Connect(function()
            if not isGuiVisible then
                UI.MainFrame.Visible = false
                UI.FloatingPill.Visible = true
            end
        end)
    end
end

UI.FloatingPill.MouseButton1Click:Connect(ToggleGuiState)

local function FormatKeyTag(keyCode)
    return "[" .. (keyCode and keyCode.Name or "None") .. "]"
end

TrackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if isCapturingWindowToggleKey then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            isCapturingWindowToggleKey = false
            if input.KeyCode == Enum.KeyCode.Escape then
                if keybindValueLabel and keybindValueLabel.Parent then
                    keybindValueLabel.Text = FormatKeyTag(windowToggleKey)
                end
                ShowNotification("GUI toggle key change cancelled.", "Settings", THEME.TextSecondary)
                return
            end
            windowToggleKey = input.KeyCode
            if UI.KeybindHintLabel then
                UI.KeybindHintLabel.Text = FormatKeyTag(windowToggleKey)
            end
            if keybindValueLabel and keybindValueLabel.Parent then
                keybindValueLabel.Text = FormatKeyTag(windowToggleKey)
            end
            if SaveSettings then
                SaveSettings()
            end
            ShowNotification("GUI toggle key changed to " .. windowToggleKey.Name .. ".", "Settings", THEME.Success)
        end
        return
    end

    if ConfigStore.capturingKeybind then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            local cap = ConfigStore.capturingKeybind
            ConfigStore.capturingKeybind = nil
            local newKey = nil
            if input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Backspace then
                newKey = input.KeyCode
            end
            if type(cap.onCaptured) == "function" then
                cap.onCaptured(newKey)
            end
        end
        return
    end

    if gameProcessed then return end

    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == windowToggleKey then
        ToggleGuiState()
        return
    end

    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
        for _, kb in ipairs(ConfigStore.customKeybinds) do
            if kb.keyCode and kb.keyCode == input.KeyCode then
                local mode = kb.mode or "Press"
                if mode == "Toggle" then
                    kb.active = not kb.active
                    if type(kb.syncVisual) == "function" then
                        kb.syncVisual()
                    end
                    if type(kb.onTrigger) == "function" then
                        task.spawn(kb.onTrigger, kb.active, kb.keyCode)
                    end
                elseif mode == "Hold" then
                    if not kb.active then
                        kb.active = true
                        if type(kb.syncVisual) == "function" then
                            kb.syncVisual()
                        end
                        if type(kb.onTrigger) == "function" then
                            task.spawn(kb.onTrigger, true, kb.keyCode)
                        end
                    end
                else
                    if type(kb.onTrigger) == "function" then
                        task.spawn(kb.onTrigger, kb.keyCode)
                    end
                end
            end
        end
    end
end))

TrackConnection(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    for _, kb in ipairs(ConfigStore.customKeybinds) do
        if kb.mode == "Hold" and kb.active and kb.keyCode == input.KeyCode then
            kb.active = false
            if type(kb.syncVisual) == "function" then
                kb.syncVisual()
            end
            if type(kb.onTrigger) == "function" then
                task.spawn(kb.onTrigger, false, kb.keyCode)
            end
        end
    end
end))

-- [ LEFT SIDEBAR NAVIGATION (SHARP DOCKED RAIL) ]
UI.Sidebar = Instance.new("Frame")
UI.Sidebar.Name = "Sidebar"
UI.Sidebar.Parent = UI.MainFrame
UI.Sidebar.BackgroundTransparency = 1
UI.Sidebar.BorderSizePixel = 0
UI.Sidebar.Position = UDim2.new(0, 0, 0, 0)
UI.Sidebar.Size = UDim2.new(0, SIDEBAR_WIDTH, 1, -STATUSBAR_HEIGHT)
UI.Sidebar.ZIndex = 4

UI.SidebarBg = CreateCornerSafeSurface(UI.Sidebar, THEME.Sidebar, WINDOW_RADIUS, {
    TL = true,
    TR = false,
    BL = false,
    BR = false,
}, 2)

UI.SidebarDivider = Instance.new("Frame")
UI.SidebarDivider.Parent = UI.Sidebar
UI.SidebarDivider.BackgroundColor3 = THEME.Border
UI.SidebarDivider.BorderSizePixel = 0
UI.SidebarDivider.Position = UDim2.new(1, -1, 0, 0)
UI.SidebarDivider.Size = UDim2.new(0, 1, 1, 0)
UI.SidebarDivider.ZIndex = 6

UI.BrandHeader = Instance.new("Frame")
UI.BrandHeader.Name = "BrandHeader"
UI.BrandHeader.Parent = UI.Sidebar
UI.BrandHeader.BackgroundTransparency = 1
UI.BrandHeader.Size = UDim2.new(1, 0, 0, 48)
UI.BrandHeader.Active = true
UI.BrandHeader.ZIndex = 5

UI.LogoBox = Instance.new("Frame")
UI.LogoBox.Parent = UI.BrandHeader
UI.LogoBox.BackgroundColor3 = THEME.Card
UI.LogoBox.Position = UDim2.new(0, 12, 0.5, -13)
UI.LogoBox.Size = UDim2.new(0, 26, 0, 26)
UI.LogoBox.ZIndex = 6

do
    local LogoBoxCorner = Instance.new("UICorner")
    LogoBoxCorner.CornerRadius = UDim.new(0, 3)
    LogoBoxCorner.Parent = UI.LogoBox
end

UI.LogoBoxStroke = Instance.new("UIStroke")
UI.LogoBoxStroke.Color = THEME.BorderBright
UI.LogoBoxStroke.Thickness = 1
UI.LogoBoxStroke.Parent = UI.LogoBox

UI.BrandIcon = Instance.new("ImageLabel")
UI.BrandIcon.Name = "BrandLogo"
UI.BrandIcon.Parent = UI.LogoBox
UI.BrandIcon.BackgroundTransparency = 1
UI.BrandIcon.BorderSizePixel = 0
UI.BrandIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.BrandIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
UI.BrandIcon.Size = UDim2.new(1, -4, 1, -4)
UI.BrandIcon.ScaleType = Enum.ScaleType.Fit
UI.BrandIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
UI.BrandIcon.ZIndex = 7

do
    local BrandIconCorner = Instance.new("UICorner")
    BrandIconCorner.CornerRadius = UDim.new(0, 2)
    BrandIconCorner.Parent = UI.BrandIcon
end

Assets.RegisterHubLogo(UI.BrandIcon)

UI.BrandTitle = Instance.new("TextLabel")
UI.BrandTitle.Parent = UI.BrandHeader
UI.BrandTitle.BackgroundTransparency = 1
UI.BrandTitle.Position = UDim2.new(0, 46, 0, 8)
UI.BrandTitle.Size = UDim2.new(1, -54, 0, 16)
UI.BrandTitle.Font = Enum.Font.GothamBold
UI.BrandTitle.Text = "YanzHub"
UI.BrandTitle.TextColor3 = THEME.TextPrimary
UI.BrandTitle.TextSize = 13
UI.BrandTitle.TextXAlignment = Enum.TextXAlignment.Left
UI.BrandTitle.ZIndex = 6

UI.BrandAuthor = Instance.new("TextLabel")
UI.BrandAuthor.Parent = UI.BrandHeader
UI.BrandAuthor.BackgroundTransparency = 1
UI.BrandAuthor.Position = UDim2.new(0, 46, 0, 25)
UI.BrandAuthor.Size = UDim2.new(1, -52, 0, 13)
UI.BrandAuthor.Font = Enum.Font.Code
UI.BrandAuthor.Text = "By _lphisv5 • ! YANZ"
UI.BrandAuthor.TextColor3 = THEME.TextMuted
UI.BrandAuthor.TextSize = 9
UI.BrandAuthor.TextXAlignment = Enum.TextXAlignment.Left
UI.BrandAuthor.TextTruncate = Enum.TextTruncate.AtEnd
UI.BrandAuthor.ZIndex = 6

UI.BrandBottomLine = Instance.new("Frame")
UI.BrandBottomLine.Parent = UI.BrandHeader
UI.BrandBottomLine.BackgroundColor3 = THEME.Border
UI.BrandBottomLine.BorderSizePixel = 0
UI.BrandBottomLine.Position = UDim2.new(0, 0, 1, -1)
UI.BrandBottomLine.Size = UDim2.new(1, -1, 0, 1)
UI.BrandBottomLine.ZIndex = 6

UI.NavScroll = Instance.new("ScrollingFrame")
UI.NavScroll.Name = "NavScroll"
UI.NavScroll.Parent = UI.Sidebar
UI.NavScroll.BackgroundTransparency = 1
UI.NavScroll.BorderSizePixel = 0
UI.NavScroll.Position = UDim2.new(0, 0, 0, 52)
UI.NavScroll.Size = UDim2.new(1, -1, 1, -56)
UI.NavScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.NavScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.NavScroll.ScrollBarThickness = 2
UI.NavScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.NavScroll.ZIndex = 5

do
    local NavLayout = Instance.new("UIListLayout")
    NavLayout.Parent = UI.NavScroll
    NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
    NavLayout.Padding = UDim.new(0, 1)

    local NavPadding = Instance.new("UIPadding")
    NavPadding.Parent = UI.NavScroll
    NavPadding.PaddingTop = UDim.new(0, 2)
    NavPadding.PaddingBottom = UDim.new(0, 8)
end

local navSectionLabels = {}
local function CreateNavSectionTitle(text, order)
    local wrap = Instance.new("Frame")
    wrap.Name = "NavGroup_" .. text
    wrap.LayoutOrder = order
    wrap.Parent = UI.NavScroll
    wrap.BackgroundTransparency = 1
    wrap.Size = UDim2.new(1, 0, 0, 22)
    wrap.ZIndex = 6

    local lbl = Instance.new("TextLabel")
    lbl.Name = "GroupTitle"
    lbl.Parent = wrap
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 12, 0, 6)
    lbl.Size = UDim2.new(1, -24, 0, 14)
    lbl.Font = Enum.Font.Code
    lbl.Text = string.upper(text)
    lbl.TextColor3 = THEME.TextMuted
    lbl.TextSize = 9
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Center
    lbl.ZIndex = 6

    local rule = Instance.new("Frame")
    rule.Name = "GroupRule"
    rule.Parent = wrap
    rule.BackgroundColor3 = THEME.Border
    rule.BackgroundTransparency = 0.45
    rule.BorderSizePixel = 0
    rule.Position = UDim2.new(0, 12, 1, -1)
    rule.Size = UDim2.new(1, -24, 0, 1)
    rule.ZIndex = 6

    table.insert(navSectionLabels, wrap)
    return wrap
end

local function CreateNavItem(name, iconName, order)
    local btn = Instance.new("TextButton")
    btn.Name = "Nav_" .. name
    btn.LayoutOrder = order
    btn.Parent = UI.NavScroll
    btn.BackgroundColor3 = THEME.ActiveTab
    btn.BackgroundTransparency = 1
    btn.BorderSizePixel = 0
    btn.Size = UDim2.new(1, 0, 0, 29)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 6

    local topBorder = Instance.new("Frame")
    topBorder.Name = "TopLine"
    topBorder.Parent = btn
    topBorder.BackgroundColor3 = THEME.Border
    topBorder.BackgroundTransparency = 1
    topBorder.BorderSizePixel = 0
    topBorder.Position = UDim2.new(0, 0, 0, 0)
    topBorder.Size = UDim2.new(1, 0, 0, 1)
    topBorder.ZIndex = 7

    local botBorder = Instance.new("Frame")
    botBorder.Name = "BotLine"
    botBorder.Parent = btn
    botBorder.BackgroundColor3 = THEME.Border
    botBorder.BackgroundTransparency = 1
    botBorder.BorderSizePixel = 0
    botBorder.Position = UDim2.new(0, 0, 1, -1)
    botBorder.Size = UDim2.new(1, 0, 0, 1)
    botBorder.ZIndex = 7

    local pill = Instance.new("Frame")
    pill.Name = "ActiveBar"
    pill.Parent = btn
    pill.BackgroundColor3 = THEME.Accent
    pill.BorderSizePixel = 0
    pill.AnchorPoint = Vector2.new(0, 0.5)
    pill.Position = UDim2.new(0, 0, 0.5, 0)
    pill.Size = UDim2.new(0, 2, 0, 0)
    pill.ZIndex = 8

    local isImageIcon = false
    local resolvedIconAsset = nil
    if type(iconName) == "string" then
        if string.match(iconName, "^rbxassetid://") or string.match(iconName, "^rbxthumb://") then
            isImageIcon = true
            resolvedIconAsset = iconName
        elseif string.match(iconName, "^%d+$") then
            isImageIcon = true
            resolvedIconAsset = "rbxassetid://" .. iconName
        end
    end

    local icon
    if isImageIcon then
        icon = Instance.new("ImageLabel")
        icon.Name = "TabImageIcon"
        icon.Parent = btn
        icon.BackgroundTransparency = 1
        icon.BorderSizePixel = 0
        icon.AnchorPoint = Vector2.new(0, 0.5)
        icon.Position = UDim2.new(0, 12, 0.5, 0)
        icon.Size = UDim2.new(0, 14, 0, 14)
        icon.Image = resolvedIconAsset
        icon.ImageColor3 = THEME.TextSecondary
        icon.ScaleType = Enum.ScaleType.Fit
        icon.ZIndex = 7
    else
        icon = IconEngine.Create(iconName, btn, 13, THEME.TextSecondary, 7)
        icon.AnchorPoint = Vector2.new(0, 0.5)
        icon.Position = UDim2.new(0, 12, 0.5, 0)
    end

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.Parent = btn
    label.BackgroundTransparency = 1
    label.Position = UDim2.new(0, 33, 0, 0)
    label.Size = UDim2.new(1, -40, 1, 0)
    label.Font = Enum.Font.GothamMedium
    label.Text = name
    label.TextColor3 = THEME.TextSecondary
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.ZIndex = 7

    btn:SetAttribute("Selected", false)

    local function tintNavIcon(col, animated)
        if isImageIcon then
            if animated then
                TweenService:Create(icon, TWEEN_FAST, {ImageColor3 = col}):Play()
            else
                icon.ImageColor3 = col
            end
        else
            IconEngine.SetColor(icon, col, animated)
        end
    end

    btn.MouseEnter:Connect(function()
        if not btn:GetAttribute("Selected") then
            TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 0.45, BackgroundColor3 = THEME.Card}):Play()
            TweenService:Create(label, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
            tintNavIcon(THEME.TextPrimary, true)
        end
    end)

    btn.MouseLeave:Connect(function()
        if not btn:GetAttribute("Selected") then
            TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
            TweenService:Create(label, TWEEN_FAST, {TextColor3 = THEME.TextSecondary}):Play()
            tintNavIcon(THEME.TextSecondary, true)
        end
    end)

    return {
        Button = btn,
        Name = name,
        Icon = icon,
        IsImageIcon = isImageIcon,
        TintIcon = tintNavIcon,
        Label = label,
        ActiveBar = pill,
        TopLine = topBorder,
        BotLine = botBorder,
    }
end

-- [ BOTTOM STATUS BAR (INSTRUMENT TELEMETRY RAIL) ]
UI.StatusBar = Instance.new("Frame")
UI.StatusBar.Name = "StatusBar"
UI.StatusBar.Parent = UI.MainFrame
UI.StatusBar.BackgroundTransparency = 1
UI.StatusBar.BorderSizePixel = 0
UI.StatusBar.Position = UDim2.new(0, 0, 1, -STATUSBAR_HEIGHT)
UI.StatusBar.Size = UDim2.new(1, 0, 0, STATUSBAR_HEIGHT)
UI.StatusBar.ZIndex = 10

UI.StatusBarBg = CreateCornerSafeSurface(UI.StatusBar, THEME.TopBar, WINDOW_RADIUS, {
    TL = false,
    TR = false,
    BL = true,
    BR = true,
}, 9)

UI.StatusBarDivider = Instance.new("Frame")
UI.StatusBarDivider.Parent = UI.StatusBar
UI.StatusBarDivider.BackgroundColor3 = THEME.Border
UI.StatusBarDivider.BorderSizePixel = 0
UI.StatusBarDivider.Position = UDim2.new(0, 0, 0, 0)
UI.StatusBarDivider.Size = UDim2.new(1, 0, 0, 1)
UI.StatusBarDivider.ZIndex = 11

UI.ProfileCard = Instance.new("Frame")
UI.ProfileCard.Name = "ProfileCard"
UI.ProfileCard.Parent = UI.StatusBar
UI.ProfileCard.BackgroundTransparency = 1
UI.ProfileCard.BorderSizePixel = 0
UI.ProfileCard.Position = UDim2.new(0, 10, 0, 0)
UI.ProfileCard.Size = UDim2.new(0, 220, 1, 0)
UI.ProfileCard.ZIndex = 11

UI.AvatarFrame = Instance.new("Frame")
UI.AvatarFrame.Parent = UI.ProfileCard
UI.AvatarFrame.BackgroundColor3 = THEME.Elevated
UI.AvatarFrame.AnchorPoint = Vector2.new(0, 0.5)
UI.AvatarFrame.Position = UDim2.new(0, 0, 0.5, 0)
UI.AvatarFrame.Size = UDim2.new(0, 14, 0, 14)
UI.AvatarFrame.ZIndex = 11

do
    local AvatarCorner = Instance.new("UICorner")
    AvatarCorner.CornerRadius = UDim.new(0, 2)
    AvatarCorner.Parent = UI.AvatarFrame

    local AvatarImg = Instance.new("ImageLabel")
    AvatarImg.Parent = UI.AvatarFrame
    AvatarImg.BackgroundTransparency = 1
    AvatarImg.Size = UDim2.new(1, 0, 1, 0)
    AvatarImg.ScaleType = Enum.ScaleType.Crop
    AvatarImg.ZIndex = 12
    if LocalPlayer and LocalPlayer.UserId and LocalPlayer.UserId > 0 then
        AvatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100"
    end

    local AvatarImgCorner = Instance.new("UICorner")
    AvatarImgCorner.CornerRadius = UDim.new(0, 2)
    AvatarImgCorner.Parent = AvatarImg
end

UI.OnlineDot = Instance.new("Frame")
UI.OnlineDot.Parent = UI.AvatarFrame
UI.OnlineDot.BackgroundColor3 = THEME.Success
UI.OnlineDot.BorderSizePixel = 0
UI.OnlineDot.Position = UDim2.new(1, -4, 1, -4)
UI.OnlineDot.Size = UDim2.new(0, 5, 0, 5)
UI.OnlineDot.ZIndex = 13

UI.OnlineDotStroke = Instance.new("UIStroke")
UI.OnlineDotStroke.Color = THEME.TopBar
UI.OnlineDotStroke.Thickness = 1
UI.OnlineDotStroke.Parent = UI.OnlineDot

UI.PlayerNameLabel = Instance.new("TextLabel")
UI.PlayerNameLabel.Parent = UI.ProfileCard
UI.PlayerNameLabel.BackgroundTransparency = 1
UI.PlayerNameLabel.Position = UDim2.new(0, 21, 0, 0)
UI.PlayerNameLabel.Size = UDim2.new(1, -24, 1, 0)
UI.PlayerNameLabel.Font = Enum.Font.Code
UI.PlayerNameLabel.Text = (LocalPlayer and LocalPlayer.DisplayName) or "Player"
UI.PlayerNameLabel.TextColor3 = THEME.TextSecondary
UI.PlayerNameLabel.TextSize = 10
UI.PlayerNameLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.PlayerNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
UI.PlayerNameLabel.ZIndex = 11

UI.ThemeStatusLabel = Instance.new("TextLabel")
UI.ThemeStatusLabel.Name = "ThemeStatusLabel"
UI.ThemeStatusLabel.Parent = UI.StatusBar
UI.ThemeStatusLabel.BackgroundTransparency = 1
UI.ThemeStatusLabel.AnchorPoint = Vector2.new(1, 0)
UI.ThemeStatusLabel.Position = UDim2.new(1, -26, 0, 0)
UI.ThemeStatusLabel.Size = UDim2.new(0, 44, 1, 0)
UI.ThemeStatusLabel.Font = Enum.Font.Code
UI.ThemeStatusLabel.Text = "BLACK"
UI.ThemeStatusLabel.TextColor3 = THEME.TextMuted
UI.ThemeStatusLabel.TextSize = 10
UI.ThemeStatusLabel.TextXAlignment = Enum.TextXAlignment.Right
UI.ThemeStatusLabel.ZIndex = 11

UI.StatusSep = Instance.new("Frame")
UI.StatusSep.Parent = UI.StatusBar
UI.StatusSep.BackgroundColor3 = THEME.Border
UI.StatusSep.BorderSizePixel = 0
UI.StatusSep.AnchorPoint = Vector2.new(1, 0.5)
UI.StatusSep.Position = UDim2.new(1, -74, 0.5, 0)
UI.StatusSep.Size = UDim2.new(0, 1, 0, 10)
UI.StatusSep.ZIndex = 11

UI.KeybindHintLabel = Instance.new("TextLabel")
UI.KeybindHintLabel.Parent = UI.StatusBar
UI.KeybindHintLabel.BackgroundTransparency = 1
UI.KeybindHintLabel.AnchorPoint = Vector2.new(1, 0)
UI.KeybindHintLabel.Position = UDim2.new(1, -82, 0, 0)
UI.KeybindHintLabel.Size = UDim2.new(0, 120, 1, 0)
UI.KeybindHintLabel.Font = Enum.Font.Code
UI.KeybindHintLabel.Text = "[RightShift]"
UI.KeybindHintLabel.TextColor3 = THEME.TextMuted
UI.KeybindHintLabel.TextSize = 10
UI.KeybindHintLabel.TextXAlignment = Enum.TextXAlignment.Right
UI.KeybindHintLabel.ZIndex = 11

-- [ TOP HEADER BAR (COMPACT SINGLE-STRIP CHROME) ]
UI.TopBar = Instance.new("Frame")
UI.TopBar.Name = "TopBar"
UI.TopBar.Parent = UI.MainFrame
UI.TopBar.BackgroundTransparency = 1
UI.TopBar.BorderSizePixel = 0
UI.TopBar.Position = UDim2.new(0, SIDEBAR_WIDTH, 0, 0)
UI.TopBar.Size = UDim2.new(1, -SIDEBAR_WIDTH, 0, HEADER_HEIGHT)
UI.TopBar.Active = true
UI.TopBar.ZIndex = 5

UI.TopBarBg = CreateCornerSafeSurface(UI.TopBar, THEME.TopBar, WINDOW_RADIUS, {
    TL = false,
    TR = true,
    BL = false,
    BR = false,
}, 2)

UI.TopBarDivider = Instance.new("Frame")
UI.TopBarDivider.Parent = UI.TopBar
UI.TopBarDivider.BackgroundColor3 = THEME.Border
UI.TopBarDivider.BorderSizePixel = 0
UI.TopBarDivider.Position = UDim2.new(0, 0, 1, -1)
UI.TopBarDivider.Size = UDim2.new(1, 0, 0, 1)
UI.TopBarDivider.ZIndex = 6

UI.ActiveTabHeaderLabel = Instance.new("TextLabel")
UI.ActiveTabHeaderLabel.Name = "ActiveTabHeaderLabel"
UI.ActiveTabHeaderLabel.Parent = UI.TopBar
UI.ActiveTabHeaderLabel.BackgroundTransparency = 1
UI.ActiveTabHeaderLabel.Position = UDim2.new(0, 14, 0, 0)
UI.ActiveTabHeaderLabel.Size = UDim2.new(1, -280, 1, 0)
UI.ActiveTabHeaderLabel.Font = Enum.Font.GothamBold
UI.ActiveTabHeaderLabel.Text = "Races"
UI.ActiveTabHeaderLabel.TextColor3 = THEME.TextPrimary
UI.ActiveTabHeaderLabel.TextSize = 12
UI.ActiveTabHeaderLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.ActiveTabHeaderLabel.TextTruncate = Enum.TextTruncate.AtEnd
UI.ActiveTabHeaderLabel.ZIndex = 6

UI.SearchBoxFrame = Instance.new("Frame")
UI.SearchBoxFrame.Name = "SearchBoxFrame"
UI.SearchBoxFrame.Parent = UI.TopBar
UI.SearchBoxFrame.BackgroundColor3 = THEME.Canvas
UI.SearchBoxFrame.AnchorPoint = Vector2.new(1, 0.5)
UI.SearchBoxFrame.Position = UDim2.new(1, -94, 0.5, 0)
UI.SearchBoxFrame.Size = UDim2.new(0, 160, 0, 24)
UI.SearchBoxFrame.ZIndex = 6

do
    local SearchCorner = Instance.new("UICorner")
    SearchCorner.CornerRadius = UDim.new(0, 2)
    SearchCorner.Parent = UI.SearchBoxFrame
end

UI.SearchStroke = Instance.new("UIStroke")
UI.SearchStroke.Color = THEME.Border
UI.SearchStroke.Thickness = 1
UI.SearchStroke.Parent = UI.SearchBoxFrame

UI.SearchIcon = IconEngine.Create("search", UI.SearchBoxFrame, 11, THEME.TextMuted, 7)
UI.SearchIcon.AnchorPoint = Vector2.new(0, 0.5)
UI.SearchIcon.Position = UDim2.new(0, 8, 0.5, 0)

UI.SearchInput = Instance.new("TextBox")
UI.SearchInput.Name = "SearchInput"
UI.SearchInput.Parent = UI.SearchBoxFrame
UI.SearchInput.BackgroundTransparency = 1
UI.SearchInput.Position = UDim2.new(0, 24, 0, 0)
UI.SearchInput.Size = UDim2.new(1, -30, 1, 0)
UI.SearchInput.Font = Enum.Font.Code
UI.SearchInput.PlaceholderText = "filter..."
UI.SearchInput.PlaceholderColor3 = THEME.TextMuted
UI.SearchInput.Text = ""
UI.SearchInput.TextColor3 = THEME.TextPrimary
UI.SearchInput.TextSize = 11
UI.SearchInput.TextXAlignment = Enum.TextXAlignment.Left
UI.SearchInput.ClearTextOnFocus = false
UI.SearchInput.ZIndex = 7

UI.SearchInput.Focused:Connect(function()
    TweenService:Create(UI.SearchStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
    IconEngine.SetColor(UI.SearchIcon, THEME.TextPrimary, true)
end)
UI.SearchInput.FocusLost:Connect(function()
    TweenService:Create(UI.SearchStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
    IconEngine.SetColor(UI.SearchIcon, THEME.TextMuted, true)
end)

local function CreateWindowControl(name, iconName, rightOffset, isDanger)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Parent = UI.TopBar
    btn.BackgroundColor3 = THEME.Card
    btn.BackgroundTransparency = 1
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -rightOffset, 0.5, 0)
    btn.Size = UDim2.new(0, 22, 0, 22)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 7

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 2)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = isDanger and THEME.Danger or THEME.BorderBright
    stroke.Thickness = 1
    stroke.Transparency = 1
    stroke.Parent = btn

    local icon = IconEngine.Create(iconName, btn, 10, THEME.TextSecondary, 8)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.new(0.5, 0, 0.5, 0)

    local function GetCurrentIcon()
        return btn:FindFirstChildWhichIsA("Frame")
    end

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TWEEN_FAST, {
            BackgroundTransparency = 0,
            BackgroundColor3 = isDanger and THEME.DangerSurface or THEME.CardHover
        }):Play()
        TweenService:Create(stroke, TWEEN_FAST, {
            Color = isDanger and THEME.Danger or THEME.BorderBright,
            Transparency = isDanger and 0.25 or 0.45
        }):Play()
        local liveIcon = GetCurrentIcon()
        if liveIcon then
            IconEngine.SetColor(liveIcon, isDanger and THEME.Danger or THEME.TextPrimary, true)
        end
    end)

    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
        TweenService:Create(stroke, TWEEN_FAST, {Transparency = 1}):Play()
        local liveIcon = GetCurrentIcon()
        if liveIcon then
            IconEngine.SetColor(liveIcon, THEME.TextSecondary, true)
        end
    end)

    return btn, icon, stroke
end

UI.MinimizeBtn, UI.MinimizeIcon, UI.MinimizeStroke = CreateWindowControl("MinimizeBtn", "minimize", 62, false)
UI.MaximizeBtn, UI.MaximizeIcon, UI.MaximizeStroke = CreateWindowControl("MaximizeBtn", "maximize", 36, false)
UI.CloseBtn, UI.CloseIcon, UI.CloseStroke = CreateWindowControl("CloseBtn", "close", 10, true)

UI.MinimizeBtn.MouseButton1Click:Connect(ToggleGuiState)
UI.CloseBtn.MouseButton1Click:Connect(ToggleGuiState)

local RefreshPageColumnsIfNeeded
UpdateResponsiveTopBar = function()
    local topBarW = isWindowMaximized
        and (GetViewportSize().X - 20 - SIDEBAR_WIDTH)
        or (savedWindowSize.X.Offset - SIDEBAR_WIDTH)
    local searchW = math.clamp(math.floor(topBarW - 230), 100, 184)
    UI.SearchBoxFrame.Size = UDim2.new(0, searchW, 0, 24)
    UI.ActiveTabHeaderLabel.Size = UDim2.new(1, -(116 + searchW), 1, 0)
    if RefreshPageColumnsIfNeeded then
        RefreshPageColumnsIfNeeded()
    end
end
UpdateResponsiveTopBar()

UI.MaximizeBtn.MouseButton1Click:Connect(function()
    if UI.MaximizeIcon then
        UI.MaximizeIcon:Destroy()
    end
    if isWindowMaximized then
        isWindowMaximized = false
        UI.MainFrame.Size = savedWindowSize
        UI.MainFrame.Position = savedWindowPos
        UpdateAutoScaler()
        if UI.ResizeHandle then
            UI.ResizeHandle.Visible = true
        end
        UI.MaximizeIcon = IconEngine.Create("maximize", UI.MaximizeBtn, 10, THEME.TextPrimary, 8)
    else
        savedWindowSize = UI.MainFrame.Size
        savedWindowPos = UI.MainFrame.Position
        isWindowMaximized = true
        UI.MainFrame.Size = UDim2.new(1, -20, 1, -20)
        UI.MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
        UI.UIScale.Scale = 1
        UpdateResponsiveTopBar()
        if UI.ResizeHandle then
            UI.ResizeHandle.Visible = false
        end
        UI.MaximizeIcon = IconEngine.Create("restore", UI.MaximizeBtn, 10, THEME.TextPrimary, 8)
    end
    UI.MaximizeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    UI.MaximizeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
end)

-- [ MAIN CONTENT CANVAS (MAXIMIZED WORKSPACE) ]
UI.ContentFrame = Instance.new("Frame")
UI.ContentFrame.Name = "ContentFrame"
UI.ContentFrame.Parent = UI.MainFrame
UI.ContentFrame.BackgroundTransparency = 1
UI.ContentFrame.BorderSizePixel = 0
UI.ContentFrame.Position = UDim2.new(0, SIDEBAR_WIDTH, 0, HEADER_HEIGHT)
UI.ContentFrame.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, -(HEADER_HEIGHT + STATUSBAR_HEIGHT))
UI.ContentFrame.ZIndex = 3

UI.ContentBg = CreateCornerSafeSurface(UI.ContentFrame, THEME.Canvas, 0, {
    TL = false,
    TR = false,
    BL = false,
    BR = false,
}, 2)

-- Hidden API compatibility stubs (redundant SaaS header removed for clean tactical layout)
UI.PageHeaderBlock = Instance.new("Frame")
UI.PageHeaderBlock.Parent = UI.ContentFrame
UI.PageHeaderBlock.BackgroundTransparency = 1
UI.PageHeaderBlock.Size = UDim2.new(0, 0, 0, 0)
UI.PageHeaderBlock.Visible = false

UI.PageTitleLabel = Instance.new("TextLabel")
UI.PageTitleLabel.Name = "PageTitleLabel"
UI.PageTitleLabel.Parent = UI.PageHeaderBlock
UI.PageTitleLabel.Visible = false

UI.PageSubLabel = Instance.new("TextLabel")
UI.PageSubLabel.Name = "PageSubLabel"
UI.PageSubLabel.Parent = UI.PageHeaderBlock
UI.PageSubLabel.Visible = false

UI.PageScroll = Instance.new("ScrollingFrame")
UI.PageScroll.Name = "PageScroll"
UI.PageScroll.Parent = UI.ContentFrame
UI.PageScroll.BackgroundTransparency = 1
UI.PageScroll.BorderSizePixel = 0
UI.PageScroll.Position = UDim2.new(0, 10, 0, 8)
UI.PageScroll.Size = UDim2.new(1, -14, 1, -14)
UI.PageScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.PageScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.PageScroll.ScrollBarThickness = 2
UI.PageScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.PageScroll.ZIndex = 4

do
    local PageLayout = Instance.new("UIListLayout")
    PageLayout.Parent = UI.PageScroll
    PageLayout.SortOrder = Enum.SortOrder.LayoutOrder
    PageLayout.Padding = UDim.new(0, 8)

    local PagePadding = Instance.new("UIPadding")
    PagePadding.Parent = UI.PageScroll
    PagePadding.PaddingTop = UDim.new(0, 2)
    PagePadding.PaddingBottom = UDim.new(0, 10)
    PagePadding.PaddingRight = UDim.new(0, 6)
end

-- [ TAB REGISTRY & PAGE RENDERING ENGINE ]
local activePage = "Races"
local currentSidebarTarget = "Races"
local isGamesPanelOpen = false
local toggleStates = {}
local apiToggleKeys = {}
local pendingSavedToggleStates = {}
local dropdownStore = {
    values = {},
    pending = {},
}

for stateKey, enabled in pairs(type(loadedSettings.Toggles) == "table" and loadedSettings.Toggles or {}) do
    if type(stateKey) == "string" and enabled == true then
        toggleStates[stateKey] = true
        pendingSavedToggleStates[stateKey] = true
    end
end
for stateKey, val in pairs(type(loadedSettings.Dropdowns) == "table" and loadedSettings.Dropdowns or {}) do
    local vt = type(val)
    if type(stateKey) == "string" and (vt == "string" or vt == "number" or vt == "boolean" or vt == "table") then
        dropdownStore.pending[stateKey] = val
    end
end
for stateKey, val in pairs(type(loadedSettings.Sliders) == "table" and loadedSettings.Sliders or {}) do
    if type(stateKey) == "string" and type(val) == "number" then
        ConfigStore.pendingSliders[stateKey] = val
    end
end
for stateKey, val in pairs(type(loadedSettings.Inputs) == "table" and loadedSettings.Inputs or {}) do
    if type(stateKey) == "string" and type(val) == "string" then
        ConfigStore.pendingInputs[stateKey] = val
    end
end
for stateKey, val in pairs(type(loadedSettings.Keybinds) == "table" and loadedSettings.Keybinds or {}) do
    if type(stateKey) == "string" and type(val) == "string" then
        ConfigStore.pendingKeybinds[stateKey] = val
    end
end
for stateKey, val in pairs(type(loadedSettings.Colors) == "table" and loadedSettings.Colors or {}) do
    if type(stateKey) == "string" and type(val) == "string" then
        ConfigStore.pendingColors[stateKey] = val
    end
end

local ToggleGamesPanel
local ShowPage
local ApplyTheme
local SetTransparentBackground
local Winter3D

local saveWarningShown = false
local saveSuccessReported = false

SaveSettings = function()
    local activeToggles = {}
    for stateKey, enabled in pairs(pendingSavedToggleStates) do
        if type(stateKey) == "string" and enabled == true then
            activeToggles[stateKey] = true
        end
    end
    for stateKey in pairs(apiToggleKeys) do
        if toggleStates[stateKey] == true then
            activeToggles[stateKey] = true
        end
    end

    local function mergeStore(pendingTbl, activeTbl)
        local merged = {}
        for k, v in pairs(pendingTbl) do
            if type(k) == "string" and v ~= nil then
                merged[k] = v
            end
        end
        for k, v in pairs(activeTbl) do
            if type(k) == "string" and v ~= nil then
                merged[k] = v
            end
        end
        return merged
    end

    local savedDropdowns = mergeStore(dropdownStore.pending, dropdownStore.values)
    local savedSliders = mergeStore(ConfigStore.pendingSliders, ConfigStore.sliders)
    local savedInputs = mergeStore(ConfigStore.pendingInputs, ConfigStore.inputs)
    local savedKeybinds = mergeStore(ConfigStore.pendingKeybinds, ConfigStore.keybinds)
    local savedColors = mergeStore(ConfigStore.pendingColors, ConfigStore.colors)

    local winterState = (Winter3D and type(Winter3D.GetState) == "function") and Winter3D.GetState() or {}
    local uiSettings = {
        Theme = currentThemeName,
        TransparentBackground = transparentBgEnabled == true,
        DisableNotifications = notificationsDisabled == true,
        ToggleKey = (typeof(windowToggleKey) == "EnumItem") and windowToggleKey.Name or "RightShift",
        SnowBank = winterState.SnowBank == true,
        FallingSnow = winterState.FallingSnow == true,
        Snowman = winterState.Snowman == true,
        SnowBorder = winterState.SnowBorder == true,
    }

    local data = {
        Version = 4,
        Toggles = activeToggles,
        Dropdowns = savedDropdowns,
        Sliders = savedSliders,
        Inputs = savedInputs,
        Keybinds = savedKeybinds,
        Colors = savedColors,
        UI = uiSettings,
    }

    local encodeOk, encoded = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not encodeOk or type(encoded) ~= "string" then
        warn("[YanzHub] Failed to encode settings: " .. tostring(encoded))
        return false
    end

    pcall(function()
        executionEnv[Assets.SETTINGS_CACHE_KEY] = encoded
    end)

    if type(Assets.writefile) ~= "function" then
        if not saveWarningShown then
            saveWarningShown = true
            warn("[YanzHub] Disk save unavailable: writefile/write_file was not found. Settings are kept in session cache only.")
        end
        return false
    end

    local writeOk, writeResult = pcall(Assets.writefile, Assets.SETTINGS_FILE, encoded)
    if not writeOk or writeResult == false then
        if not saveWarningShown then
            saveWarningShown = true
            warn("[YanzHub] Failed to write settings: " .. tostring(writeResult))
        end
        return false
    end

    local verified = false
    if type(Assets.readfile) == "function" then
        local readOk, savedContent = pcall(Assets.readfile, Assets.SETTINGS_FILE)
        if readOk and type(savedContent) == "string" then
            if savedContent ~= encoded then
                warn("[YanzHub] Settings write verification failed: file content does not match.")
                return false
            end
            verified = true
        else
            warn("[YanzHub] Settings were written, but readback failed: " .. tostring(savedContent))
        end
    else
        if not saveWarningShown then
            saveWarningShown = true
            warn("[YanzHub] writefile is available but readfile is missing; settings write cannot be verified.")
        end
    end

    if not saveSuccessReported then
        saveSuccessReported = true
        if verified then
            print("[YanzHub] Settings saved and verified:", Assets.SETTINGS_FILE)
        else
            print("[YanzHub] Settings written:", Assets.SETTINGS_FILE)
        end
    end
    return true
end

local tabContext = {
    Notify = ShowNotification,
    OpenTab = function(tabName)
        if ShowPage then
            ShowPage(tabName)
        end
    end,
    OpenGames = function()
        if ToggleGamesPanel then
            ToggleGamesPanel(true)
        end
    end,
    GetToggle = function(tabName, itemTitle)
        return toggleStates[tabName .. ":" .. itemTitle] == true
    end,
    GetTheme = function()
        return currentThemeName
    end,
    SetTheme = function(themeName)
        if ApplyTheme then
            ApplyTheme(themeName, true)
        end
    end,
    SetTransparentBackground = function(enabled)
        if SetTransparentBackground then
            SetTransparentBackground(enabled)
        end
    end,
    AreNotificationsDisabled = function()
        return notificationsDisabled
    end,
    SetNotificationsDisabled = function(disabled)
        SetNotificationsDisabled(disabled)
    end,
    SetSnowBankEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetSnowBankEnabled(enabled)
        end
    end,
    SetSnowfallEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetSnowfallEnabled(enabled)
        end
    end,
    SetSnowmanEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetSnowmanEnabled(enabled)
        end
    end,
    SetSnowBorderEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetSnowBorderEnabled(enabled)
        end
    end,
}

RegisteredTabs = {}
CreateNavSectionTitle("Modules", 1)
CreateNavSectionTitle("System", 1000)

local navItems = {}
for _, tabKey in ipairs(TAB_ORDER) do
    local builder = TabModules[tabKey]
    if type(builder) == "function" then
        local tabConfig = builder(tabContext)
        RegisteredTabs[tabConfig.Name] = tabConfig
        local navItem = CreateNavItem(tabConfig.Name, tabConfig.Icon, tabConfig.Order)
        table.insert(navItems, navItem)
    end
end

for tabName, tabConfig in pairs(RegisteredTabs) do
    for _, item in ipairs(tabConfig.Items or {}) do
        if item.toggle == true and type(item.title) == "string" then
            local stateKey = tabName .. ":" .. item.title
            toggleStates[stateKey] = nil
            pendingSavedToggleStates[stateKey] = nil
        end
    end
end

local navGamesItem = CreateNavItem("Supported Games", "games", 1001)

local function ClearPageRows()
    for _, child in ipairs(UI.PageScroll:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("TextButton") then
            child:Destroy()
        end
    end
    keybindValueLabel = nil
end

-- -------------------------------------------------------------
-- [ MODULAR CONTROL RENDERERS (HARDWARE INSTRUMENT CRAFT) ]
-- -------------------------------------------------------------
local ControlRenderers = {}

local function FormatSliderNumber(value, increment)
    local step = (type(increment) == "number" and increment > 0) and increment or 1
    if step >= 1 and math.floor(step) == step then
        return tostring(math.floor(value + 0.5))
    end
    local stepStr = tostring(step)
    local dotPos = string.find(stepStr, ".", 1, true)
    local decimals = dotPos and math.min(#stepStr - dotPos, 4) or 2
    local formatted = string.format("%." .. tostring(decimals) .. "f", value)
    formatted = string.gsub(formatted, "(%.%d-)0+$", "%1")
    formatted = string.gsub(formatted, "%.$", "")
    return formatted
end

local function GetTextCharCount(str)
    local s = tostring(str or "")
    local ok, len = pcall(utf8.len, s)
    if ok and type(len) == "number" then
        return len
    end
    return #s
end

local function SnapSliderValue(rawVal, minVal, maxVal, step)
    local clamped = math.clamp(rawVal, minVal, maxVal)
    if type(step) == "number" and step > 0 then
        clamped = minVal + math.floor(((clamped - minVal) / step) + 0.5) * step
        clamped = math.clamp(clamped, minVal, maxVal)
        clamped = tonumber(FormatSliderNumber(clamped, step)) or clamped
    end
    return clamped
end

function ControlRenderers.FormatDropdownSummary(definition)
    if definition.multi then
        local selectedMap = definition.selectedMap or {}
        local labels = {}
        for _, opt in ipairs(definition.dropdown or {}) do
            if selectedMap[opt.value] then
                table.insert(labels, opt.label)
            end
        end
        if #labels == 0 then
            return "None"
        elseif #labels <= 2 then
            return table.concat(labels, ", ")
        end
        return tostring(#labels) .. " selected"
    end
    return definition.selectedLabel or tostring(definition.selectedValue or "Select...")
end

-- [ 1. LABEL / PARAGRAPH RENDERER ]
function ControlRenderers.Paragraph(row, definition)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Size = UDim2.new(1, 0, 0, 0)

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.PaddingLeft = UDim.new(0, definition.accentColor and 14 or 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.Parent = row

    if definition.accentColor then
        local accentBar = Instance.new("Frame")
        accentBar.Name = "AccentBar"
        accentBar.Parent = row
        accentBar.BackgroundColor3 = definition.accentColor
        accentBar.BorderSizePixel = 0
        accentBar.Position = UDim2.new(0, -8, 0, 1)
        accentBar.Size = UDim2.new(0, 2, 1, -2)
        accentBar.ZIndex = 6
    end

    local stack = Instance.new("Frame")
    stack.Parent = row
    stack.BackgroundTransparency = 1
    stack.Size = UDim2.new(1, 0, 0, 0)
    stack.AutomaticSize = Enum.AutomaticSize.Y
    stack.ZIndex = 6

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 2)
    layout.Parent = stack

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Name = "Title"
    titleLbl.LayoutOrder = 1
    titleLbl.Parent = stack
    titleLbl.BackgroundTransparency = 1
    titleLbl.Size = UDim2.new(1, 0, 0, 0)
    titleLbl.AutomaticSize = Enum.AutomaticSize.Y
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.Text = definition.title or ""
    titleLbl.TextColor3 = definition.textColor or THEME.TextPrimary
    titleLbl.TextSize = 11
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.TextWrapped = true
    titleLbl.Visible = (definition.title ~= nil and definition.title ~= "")
    titleLbl.ZIndex = 6

    local bodyLbl = Instance.new("TextLabel")
    bodyLbl.Name = "Body"
    bodyLbl.LayoutOrder = 2
    bodyLbl.Parent = stack
    bodyLbl.BackgroundTransparency = 1
    bodyLbl.Size = UDim2.new(1, 0, 0, 0)
    bodyLbl.AutomaticSize = Enum.AutomaticSize.Y
    bodyLbl.Font = Enum.Font.Gotham
    bodyLbl.Text = definition.description or ""
    bodyLbl.TextColor3 = THEME.TextSecondary
    bodyLbl.TextSize = 10
    bodyLbl.TextXAlignment = Enum.TextXAlignment.Left
    bodyLbl.TextWrapped = true
    bodyLbl.Visible = (definition.description ~= nil and definition.description ~= "")
    bodyLbl.ZIndex = 6

    definition._refs = {
        row = row,
        titleLabel = titleLbl,
        bodyLabel = bodyLbl,
    }
end

-- [ 2. PRECISION INSTRUMENT SLIDER RENDERER ]
function ControlRenderers.Slider(row, definition, hasDesc)
    local minVal = definition.min or 0
    local maxVal = definition.max or 100
    local step = definition.increment or 1
    local suffix = definition.suffix or ""
    local curVal = definition.value or minVal

    local valueBox = Instance.new("TextBox")
    valueBox.Name = "SliderValueBox"
    valueBox.Parent = row
    valueBox.AnchorPoint = Vector2.new(1, 0)
    valueBox.Position = UDim2.new(1, -10, 0, 6)
    valueBox.Size = UDim2.new(0, 64, 0, 18)
    valueBox.BackgroundColor3 = THEME.Elevated
    valueBox.BorderSizePixel = 0
    valueBox.Font = Enum.Font.Code
    valueBox.Text = FormatSliderNumber(curVal, step) .. suffix
    valueBox.TextColor3 = THEME.TextPrimary
    valueBox.TextSize = 10
    valueBox.ClearTextOnFocus = false
    valueBox.ZIndex = 7

    local vbCorner = Instance.new("UICorner")
    vbCorner.CornerRadius = UDim.new(0, 2)
    vbCorner.Parent = valueBox

    local vbStroke = Instance.new("UIStroke")
    vbStroke.Color = THEME.Border
    vbStroke.Thickness = 1
    vbStroke.Parent = valueBox

    local trackY = hasDesc and 39 or 28
    local trackHit = Instance.new("TextButton")
    trackHit.Name = "SliderHitArea"
    trackHit.Parent = row
    trackHit.BackgroundTransparency = 1
    trackHit.Position = UDim2.new(0, 10, 0, trackY)
    trackHit.Size = UDim2.new(1, -20, 0, 16)
    trackHit.Text = ""
    trackHit.AutoButtonColor = false
    trackHit.ZIndex = 7

    local trackBg = Instance.new("Frame")
    trackBg.Parent = trackHit
    trackBg.AnchorPoint = Vector2.new(0, 0.5)
    trackBg.Position = UDim2.new(0, 0, 0.5, 0)
    trackBg.Size = UDim2.new(1, 0, 0, 10)
    trackBg.BackgroundColor3 = THEME.Elevated
    trackBg.BorderSizePixel = 0
    trackBg.ClipsDescendants = true
    trackBg.ZIndex = 7

    local bgCorner = Instance.new("UICorner")
    bgCorner.CornerRadius = UDim.new(0, 2)
    bgCorner.Parent = trackBg

    local bgStroke = Instance.new("UIStroke")
    bgStroke.Color = THEME.Border
    bgStroke.Thickness = 1
    bgStroke.Parent = trackBg

    local fill = Instance.new("Frame")
    fill.Parent = trackBg
    fill.BackgroundColor3 = THEME.Accent
    fill.BorderSizePixel = 0
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.ZIndex = 8

    local needle = Instance.new("Frame")
    needle.Parent = trackBg
    needle.AnchorPoint = Vector2.new(0.5, 0.5)
    needle.Position = UDim2.new(0, 0, 0.5, 0)
    needle.Size = UDim2.new(0, 2, 1, 0)
    needle.BackgroundColor3 = THEME.AccentInverse
    needle.BorderSizePixel = 0
    needle.ZIndex = 9

    local function snapValue(rawVal)
        return SnapSliderValue(rawVal, minVal, maxVal, step)
    end

    local function renderValue(val, animated)
        curVal = val
        local span = math.max(maxVal - minVal, 0.0001)
        local pct = math.clamp((val - minVal) / span, 0, 1)
        valueBox.Text = FormatSliderNumber(val, step) .. suffix
        needle.Visible = (pct > 0.02 and pct < 0.99)
        if animated then
            TweenService:Create(fill, TWEEN_FAST, {Size = UDim2.new(pct, 0, 1, 0)}):Play()
            TweenService:Create(needle, TWEEN_FAST, {Position = UDim2.new(pct, 0, 0.5, 0)}):Play()
        else
            fill.Size = UDim2.new(pct, 0, 1, 0)
            needle.Position = UDim2.new(pct, 0, 0.5, 0)
        end
    end

    renderValue(snapValue(curVal), false)

    local function commitValue(newVal, fireCb, shouldSave)
        local snapped = snapValue(newVal)
        local changed = (snapped ~= definition.value)
        definition.value = snapped
        renderValue(snapped, false)
        if shouldSave and definition.save ~= false and type(definition.stateKey) == "string" then
            ConfigStore.sliders[definition.stateKey] = snapped
            ConfigStore.pendingSliders[definition.stateKey] = nil
            if SaveSettings then SaveSettings() end
        end
        if fireCb and changed and type(definition.onChange) == "function" then
            task.spawn(definition.onChange, snapped)
        end
    end

    local dragging = false
    local function updateFromScreenX(screenX)
        local absPos = trackBg.AbsolutePosition.X
        local absWidth = math.max(trackBg.AbsoluteSize.X, 1)
        local pct = math.clamp((screenX - absPos) / absWidth, 0, 1)
        local raw = minVal + (maxVal - minVal) * pct
        commitValue(raw, definition.live ~= false, false)
    end

    trackHit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            TweenService:Create(bgStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
            updateFromScreenX(input.Position.X)
        end
    end)

    local moveConn = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromScreenX(input.Position.X)
        end
    end)

    local endConn = UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            TweenService:Create(bgStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
            if definition.live == false and type(definition.onChange) == "function" then
                task.spawn(definition.onChange, definition.value)
            end
            if definition.save ~= false and type(definition.stateKey) == "string" then
                ConfigStore.sliders[definition.stateKey] = definition.value
                ConfigStore.pendingSliders[definition.stateKey] = nil
                if SaveSettings then SaveSettings() end
            end
        end
    end)

    row.AncestryChanged:Connect(function(_, parent)
        if not parent then
            pcall(function() moveConn:Disconnect() end)
            pcall(function() endConn:Disconnect() end)
        end
    end)

    valueBox.Focused:Connect(function()
        valueBox.Text = FormatSliderNumber(definition.value or curVal, step)
        TweenService:Create(vbStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
    end)

    valueBox.FocusLost:Connect(function()
        TweenService:Create(vbStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
        local parsed = tonumber(string.match(valueBox.Text, "[%-]?%d+%.?%d*"))
        if parsed then
            commitValue(parsed, true, true)
        else
            renderValue(definition.value or curVal, false)
        end
    end)
end

-- [ 3. TEXT INPUT RENDERER ]
function ControlRenderers.Input(row, definition, isCompactCol)
    local fieldWidth = isCompactCol and 112 or 162
    local boxFrame = Instance.new("Frame")
    boxFrame.Name = "InputBoxFrame"
    boxFrame.Parent = row
    boxFrame.AnchorPoint = Vector2.new(1, 0.5)
    boxFrame.Position = UDim2.new(1, -10, 0.5, 0)
    boxFrame.Size = UDim2.new(0, fieldWidth, 0, 24)
    boxFrame.BackgroundColor3 = THEME.Elevated
    boxFrame.BorderSizePixel = 0
    boxFrame.ZIndex = 6

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 2)
    corner.Parent = boxFrame

    local stroke = Instance.new("UIStroke")
    stroke.Color = THEME.Border
    stroke.Thickness = 1
    stroke.Parent = boxFrame

    local tb = Instance.new("TextBox")
    tb.Name = "InputBox"
    tb.Parent = boxFrame
    tb.BackgroundTransparency = 1
    tb.Position = UDim2.new(0, 7, 0, 0)
    tb.Size = UDim2.new(1, -14, 1, 0)
    tb.Font = Enum.Font.Code
    tb.PlaceholderText = definition.placeholder or "Type here..."
    tb.PlaceholderColor3 = THEME.TextMuted
    tb.Text = tostring(definition.value or "")
    tb.TextColor3 = THEME.TextPrimary
    tb.TextSize = 10
    tb.TextXAlignment = Enum.TextXAlignment.Left
    tb.ClearTextOnFocus = definition.clearOnFocus == true
    tb.ClipsDescendants = true
    tb.ZIndex = 7

    local function sanitize(txt)
        txt = tostring(txt or "")
        if definition.numeric then
            local num = string.match(txt, "^%-?%d*%.?%d*") or ""
            return num
        end
        return txt
    end

    tb.Focused:Connect(function()
        TweenService:Create(stroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
    end)

    if definition.triggerOnChanged then
        tb:GetPropertyChangedSignal("Text"):Connect(function()
            local cleaned = sanitize(tb.Text)
            if cleaned ~= tb.Text then
                tb.Text = cleaned
                return
            end
            definition.value = cleaned
            if type(definition.onChange) == "function" then
                task.spawn(definition.onChange, cleaned, false)
            end
        end)
    end

    tb.FocusLost:Connect(function(enterPressed)
        TweenService:Create(stroke, TWEEN_FAST, {Color = THEME.Border}):Play()
        local cleaned = sanitize(tb.Text)
        tb.Text = cleaned
        definition.value = cleaned
        if definition.save ~= false and type(definition.stateKey) == "string" then
            ConfigStore.inputs[definition.stateKey] = cleaned
            ConfigStore.pendingInputs[definition.stateKey] = nil
            if SaveSettings then SaveSettings() end
        end
        if type(definition.onChange) == "function" then
            task.spawn(definition.onChange, cleaned, enterPressed)
        end
    end)
end

-- [ 4. DROPDOWN RENDERER ]
function ControlRenderers.Dropdown(row, definition, rowHeight, isCompactCol)
    local options = definition.dropdown
    local isMulti = definition.multi == true
    local isOpen = false
    local selWidth = isCompactCol and 112 or 160
    local selCenterY = math.floor(rowHeight * 0.5)

    local selector = Instance.new("TextButton")
    selector.Name = "DropdownSelector"
    selector.Parent = row
    selector.AnchorPoint = Vector2.new(1, 0.5)
    selector.Position = UDim2.new(1, -10, 0, selCenterY)
    selector.Size = UDim2.new(0, selWidth, 0, 24)
    selector.BackgroundColor3 = THEME.Elevated
    selector.BorderSizePixel = 0
    selector.Text = ""
    selector.AutoButtonColor = false
    selector.ZIndex = 7

    local selectorCorner = Instance.new("UICorner")
    selectorCorner.CornerRadius = UDim.new(0, 2)
    selectorCorner.Parent = selector

    local selectorStroke = Instance.new("UIStroke")
    selectorStroke.Color = THEME.Border
    selectorStroke.Thickness = 1
    selectorStroke.Parent = selector

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Parent = selector
    valueLabel.BackgroundTransparency = 1
    valueLabel.Position = UDim2.new(0, 7, 0, 0)
    valueLabel.Size = UDim2.new(1, -24, 1, 0)
    valueLabel.Font = Enum.Font.Code
    valueLabel.Text = ControlRenderers.FormatDropdownSummary(definition)
    valueLabel.TextColor3 = THEME.TextPrimary
    valueLabel.TextSize = 10
    valueLabel.TextXAlignment = Enum.TextXAlignment.Left
    valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
    valueLabel.ZIndex = 8

    local arrow = IconEngine.Create("chevron", selector, 10, THEME.TextSecondary, 8)
    arrow.AnchorPoint = Vector2.new(1, 0.5)
    arrow.Position = UDim2.new(1, -7, 0.5, 0)

    local optionList = Instance.new("ScrollingFrame")
    optionList.Name = "DropdownOptions"
    optionList.Parent = row
    optionList.Position = UDim2.new(0, 10, 0, rowHeight)
    optionList.Size = UDim2.new(1, -20, 0, 0)
    optionList.BackgroundColor3 = THEME.Elevated
    optionList.BorderSizePixel = 0
    optionList.ScrollBarThickness = 2
    optionList.ScrollBarImageColor3 = THEME.BorderBright
    optionList.CanvasSize = UDim2.new(0, 0, 0, math.max(#options * 25 + 4, 0))
    optionList.AutomaticCanvasSize = Enum.AutomaticSize.None
    optionList.Visible = false
    optionList.ZIndex = 20

    local listCorner = Instance.new("UICorner")
    listCorner.CornerRadius = UDim.new(0, 2)
    listCorner.Parent = optionList

    local listStroke = Instance.new("UIStroke")
    listStroke.Color = THEME.BorderBright
    listStroke.Thickness = 1
    listStroke.Parent = optionList

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 1)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = optionList

    local listPadding = Instance.new("UIPadding")
    listPadding.PaddingTop = UDim.new(0, 2)
    listPadding.PaddingBottom = UDim.new(0, 2)
    listPadding.PaddingLeft = UDim.new(0, 2)
    listPadding.PaddingRight = UDim.new(0, 2)
    listPadding.Parent = optionList

    local optionRefs = {}

    local function isOptionSelected(optVal)
        if isMulti then
            return definition.selectedMap and definition.selectedMap[optVal] == true
        end
        return definition.selectedValue == optVal
    end

    local function refreshOptionVisuals()
        valueLabel.Text = ControlRenderers.FormatDropdownSummary(definition)
        for _, ref in ipairs(optionRefs) do
            local sel = isOptionSelected(ref.value)
            ref.label.TextColor3 = sel and THEME.Accent or THEME.TextSecondary
            if ref.checkCore then
                ref.checkCore.Visible = sel
                ref.checkStroke.Color = sel and THEME.Accent or THEME.BorderBright
            end
        end
    end

    for index, option in ipairs(options) do
        local optionButton = Instance.new("TextButton")
        optionButton.Name = "DropdownOption_" .. tostring(index)
        optionButton.LayoutOrder = index
        optionButton.Parent = optionList
        optionButton.Size = UDim2.new(1, -4, 0, 24)
        optionButton.BackgroundColor3 = THEME.CardHover
        optionButton.BackgroundTransparency = 1
        optionButton.BorderSizePixel = 0
        optionButton.Text = ""
        optionButton.AutoButtonColor = false
        optionButton.ZIndex = 21

        local checkCore, checkStroke
        if isMulti then
            local checkBox = Instance.new("Frame")
            checkBox.Parent = optionButton
            checkBox.AnchorPoint = Vector2.new(0, 0.5)
            checkBox.Position = UDim2.new(0, 6, 0.5, 0)
            checkBox.Size = UDim2.new(0, 12, 0, 12)
            checkBox.BackgroundColor3 = THEME.Canvas
            checkBox.BorderSizePixel = 0
            checkBox.ZIndex = 22

            local cbCorner = Instance.new("UICorner")
            cbCorner.CornerRadius = UDim.new(0, 1)
            cbCorner.Parent = checkBox

            checkStroke = Instance.new("UIStroke")
            checkStroke.Color = THEME.BorderBright
            checkStroke.Thickness = 1
            checkStroke.Parent = checkBox

            checkCore = Instance.new("Frame")
            checkCore.Parent = checkBox
            checkCore.AnchorPoint = Vector2.new(0.5, 0.5)
            checkCore.Position = UDim2.new(0.5, 0, 0.5, 0)
            checkCore.Size = UDim2.new(0, 6, 0, 6)
            checkCore.BackgroundColor3 = THEME.Accent
            checkCore.BorderSizePixel = 0
            checkCore.Visible = false
            checkCore.ZIndex = 23
        end

        local optionText = Instance.new("TextLabel")
        optionText.Parent = optionButton
        optionText.BackgroundTransparency = 1
        optionText.Position = UDim2.new(0, isMulti and 24 or 7, 0, 0)
        optionText.Size = UDim2.new(1, isMulti and -28 or -14, 1, 0)
        optionText.Font = Enum.Font.Code
        optionText.Text = option.label
        optionText.TextColor3 = THEME.TextSecondary
        optionText.TextSize = 10
        optionText.TextXAlignment = Enum.TextXAlignment.Left
        optionText.TextTruncate = Enum.TextTruncate.AtEnd
        optionText.ZIndex = 22

        table.insert(optionRefs, {
            value = option.value,
            label = optionText,
            checkCore = checkCore,
            checkStroke = checkStroke,
        })

        optionButton.MouseEnter:Connect(function()
            optionButton.BackgroundTransparency = 0
            optionText.TextColor3 = THEME.TextPrimary
        end)
        optionButton.MouseLeave:Connect(function()
            optionButton.BackgroundTransparency = 1
            optionText.TextColor3 = isOptionSelected(option.value) and THEME.Accent or THEME.TextSecondary
        end)

        optionButton.MouseButton1Click:Connect(function()
            if isMulti then
                definition.selectedMap = definition.selectedMap or {}
                if definition.selectedMap[option.value] then
                    definition.selectedMap[option.value] = nil
                else
                    definition.selectedMap[option.value] = true
                end
                local selectedList = {}
                local saveArr = {}
                for _, opt in ipairs(options) do
                    if definition.selectedMap[opt.value] then
                        table.insert(selectedList, opt.value)
                        local vt = type(opt.value)
                        table.insert(saveArr, (vt == "string" or vt == "number" or vt == "boolean") and opt.value or opt.label)
                    end
                end
                if type(definition.stateKey) == "string" then
                    dropdownStore.values[definition.stateKey] = saveArr
                    dropdownStore.pending[definition.stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                refreshOptionVisuals()
                if type(definition.onSelect) == "function" then
                    task.spawn(definition.onSelect, definition.selectedMap, selectedList)
                end
            else
                definition.selectedValue = option.value
                definition.selectedLabel = option.label
                if type(definition.stateKey) == "string" then
                    local vt = type(option.value)
                    dropdownStore.values[definition.stateKey] = (vt == "string" or vt == "number" or vt == "boolean") and option.value or option.label
                    dropdownStore.pending[definition.stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                refreshOptionVisuals()
                isOpen = false
                local closeList = TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -20, 0, 0)})
                TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)}):Play()
                closeList:Play()
                closeList.Completed:Connect(function()
                    if not isOpen and optionList.Parent then
                        optionList.Visible = false
                    end
                end)
                TweenService:Create(selectorStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
                TweenService:Create(arrow, TWEEN_SMOOTH, {Rotation = 0}):Play()
                IconEngine.SetColor(arrow, THEME.TextSecondary, true)
                if type(definition.onSelect) == "function" then
                    task.spawn(definition.onSelect, option.value, index)
                end
            end
        end)
    end

    refreshOptionVisuals()

    selector.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        local visibleCount = math.min(#options, 5)
        local listHeight = visibleCount * 25 + 5

        if isOpen then
            optionList.Visible = true
            optionList.Size = UDim2.new(1, -20, 0, 0)
            TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -20, 0, listHeight)}):Play()
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight + listHeight + 8)}):Play()
        else
            local closeList = TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -20, 0, 0)})
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)}):Play()
            closeList:Play()
            closeList.Completed:Connect(function()
                if not isOpen and optionList.Parent then
                    optionList.Visible = false
                end
            end)
        end

        TweenService:Create(selectorStroke, TWEEN_FAST, {Color = isOpen and THEME.Accent or THEME.Border}):Play()
        TweenService:Create(arrow, TWEEN_SMOOTH, {Rotation = isOpen and 180 or 0}):Play()
        IconEngine.SetColor(arrow, isOpen and THEME.Accent or THEME.TextSecondary, true)
    end)
end

-- [ 5. COLOR PICKER RENDERER ]
function ControlRenderers.ColorPicker(row, definition, rowHeight)
    local curColor = definition.value or Color3.fromRGB(255, 255, 255)
    local h, s, v = Color3.toHSV(curColor)
    local isOpen = false
    local DRAWER_HEIGHT = 160
    local pillCenterY = math.floor(rowHeight * 0.5)

    local pill = Instance.new("TextButton")
    pill.Name = "ColorPickerPill"
    pill.Parent = row
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -10, 0, pillCenterY)
    pill.Size = UDim2.new(0, 86, 0, 22)
    pill.BackgroundColor3 = THEME.Elevated
    pill.BorderSizePixel = 0
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.ZIndex = 7

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 2)
    pillCorner.Parent = pill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = pill

    local previewSwatch = Instance.new("Frame")
    previewSwatch.Parent = pill
    previewSwatch.AnchorPoint = Vector2.new(0, 0.5)
    previewSwatch.Position = UDim2.new(0, 5, 0.5, 0)
    previewSwatch.Size = UDim2.new(0, 12, 0, 12)
    previewSwatch.BackgroundColor3 = curColor
    previewSwatch.BorderSizePixel = 0
    previewSwatch.ZIndex = 8

    local swCorner = Instance.new("UICorner")
    swCorner.CornerRadius = UDim.new(0, 1)
    swCorner.Parent = previewSwatch

    local swStroke = Instance.new("UIStroke")
    swStroke.Color = THEME.BorderBright
    swStroke.Thickness = 1
    swStroke.Parent = previewSwatch

    local pillHexLabel = Instance.new("TextLabel")
    pillHexLabel.Parent = pill
    pillHexLabel.BackgroundTransparency = 1
    pillHexLabel.Position = UDim2.new(0, 22, 0, 0)
    pillHexLabel.Size = UDim2.new(1, -26, 1, 0)
    pillHexLabel.Font = Enum.Font.Code
    pillHexLabel.Text = Color3ToHex(curColor)
    pillHexLabel.TextColor3 = THEME.TextPrimary
    pillHexLabel.TextSize = 10
    pillHexLabel.TextXAlignment = Enum.TextXAlignment.Left
    pillHexLabel.ZIndex = 8

    local drawer = Instance.new("Frame")
    drawer.Name = "ColorDrawer"
    drawer.Parent = row
    drawer.Position = UDim2.new(0, 10, 0, rowHeight)
    drawer.Size = UDim2.new(1, -20, 0, 0)
    drawer.BackgroundColor3 = THEME.Elevated
    drawer.BorderSizePixel = 0
    drawer.ClipsDescendants = true
    drawer.Visible = false
    drawer.ZIndex = 12

    local drawerCorner = Instance.new("UICorner")
    drawerCorner.CornerRadius = UDim.new(0, 2)
    drawerCorner.Parent = drawer

    local drawerStroke = Instance.new("UIStroke")
    drawerStroke.Color = THEME.BorderBright
    drawerStroke.Thickness = 1
    drawerStroke.Parent = drawer

    local svPad = Instance.new("TextButton")
    svPad.Parent = drawer
    svPad.Position = UDim2.new(0, 8, 0, 8)
    svPad.Size = UDim2.new(1, -16, 0, 92)
    svPad.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
    svPad.BorderSizePixel = 0
    svPad.Text = ""
    svPad.AutoButtonColor = false
    svPad.ClipsDescendants = true
    svPad.ZIndex = 13

    local svCorner = Instance.new("UICorner")
    svCorner.CornerRadius = UDim.new(0, 2)
    svCorner.Parent = svPad

    local whiteOverlay = Instance.new("Frame")
    whiteOverlay.Parent = svPad
    whiteOverlay.Size = UDim2.new(1, 0, 1, 0)
    whiteOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    whiteOverlay.BorderSizePixel = 0
    whiteOverlay.ZIndex = 14
    local wGrad = Instance.new("UIGradient")
    wGrad.Transparency = NumberSequence.new(0, 1)
    wGrad.Parent = whiteOverlay

    local blackOverlay = Instance.new("Frame")
    blackOverlay.Parent = svPad
    blackOverlay.Size = UDim2.new(1, 0, 1, 0)
    blackOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    blackOverlay.BorderSizePixel = 0
    blackOverlay.ZIndex = 15
    local bGrad = Instance.new("UIGradient")
    bGrad.Rotation = 90
    bGrad.Transparency = NumberSequence.new(1, 0)
    bGrad.Parent = blackOverlay

    local svCursor = Instance.new("Frame")
    svCursor.Parent = svPad
    svCursor.AnchorPoint = Vector2.new(0.5, 0.5)
    svCursor.Size = UDim2.new(0, 9, 0, 9)
    svCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    svCursor.BackgroundTransparency = 0.25
    svCursor.BorderSizePixel = 0
    svCursor.ZIndex = 16
    local curS = Instance.new("UIStroke")
    curS.Color = Color3.fromRGB(0, 0, 0)
    curS.Thickness = 1.5
    curS.Parent = svCursor

    local hueBar = Instance.new("TextButton")
    hueBar.Parent = drawer
    hueBar.Position = UDim2.new(0, 8, 0, 108)
    hueBar.Size = UDim2.new(1, -16, 0, 12)
    hueBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueBar.BorderSizePixel = 0
    hueBar.Text = ""
    hueBar.AutoButtonColor = false
    hueBar.ZIndex = 13

    local hueCorner = Instance.new("UICorner")
    hueCorner.CornerRadius = UDim.new(0, 2)
    hueCorner.Parent = hueBar

    local hueGrad = Instance.new("UIGradient")
    hueGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
        ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
        ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
    })
    hueGrad.Parent = hueBar

    local hueThumb = Instance.new("Frame")
    hueThumb.Parent = hueBar
    hueThumb.AnchorPoint = Vector2.new(0.5, 0.5)
    hueThumb.Size = UDim2.new(0, 5, 1, 2)
    hueThumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueThumb.BorderSizePixel = 0
    hueThumb.ZIndex = 14
    local htS = Instance.new("UIStroke")
    htS.Color = Color3.fromRGB(0, 0, 0)
    htS.Thickness = 1
    htS.Parent = hueThumb

    local hexInput = Instance.new("TextBox")
    hexInput.Parent = drawer
    hexInput.Position = UDim2.new(0, 8, 0, 128)
    hexInput.Size = UDim2.new(0, 74, 0, 22)
    hexInput.BackgroundColor3 = THEME.Card
    hexInput.BorderSizePixel = 0
    hexInput.Font = Enum.Font.Code
    hexInput.Text = Color3ToHex(curColor)
    hexInput.TextColor3 = THEME.TextPrimary
    hexInput.TextSize = 10
    hexInput.ClearTextOnFocus = false
    hexInput.ZIndex = 14
    local hiC = Instance.new("UICorner")
    hiC.CornerRadius = UDim.new(0, 2)
    hiC.Parent = hexInput
    local hiS = Instance.new("UIStroke")
    hiS.Color = THEME.Border
    hiS.Thickness = 1
    hiS.Parent = hexInput

    local function syncColorVisuals(fireCb, shouldSave)
        curColor = Color3.fromHSV(h, s, v)
        definition.value = curColor
        local hex = Color3ToHex(curColor)
        svPad.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
        hueThumb.Position = UDim2.new(h, 0, 0.5, 0)
        previewSwatch.BackgroundColor3 = curColor
        pillHexLabel.Text = hex
        hexInput.Text = hex

        if shouldSave and definition.save ~= false and type(definition.stateKey) == "string" then
            ConfigStore.colors[definition.stateKey] = hex
            ConfigStore.pendingColors[definition.stateKey] = nil
            if SaveSettings then SaveSettings() end
        end
        if fireCb and type(definition.onChange) == "function" then
            task.spawn(definition.onChange, curColor)
        end
    end

    local presets = {
        Color3.fromRGB(255, 255, 255),
        Color3.fromRGB(248, 113, 113),
        Color3.fromRGB(251, 191, 36),
        Color3.fromRGB(74, 222, 128),
        Color3.fromRGB(56, 189, 248),
        Color3.fromRGB(168, 85, 247),
    }
    for idx, pCol in ipairs(presets) do
        local pBtn = Instance.new("TextButton")
        pBtn.Parent = drawer
        pBtn.AnchorPoint = Vector2.new(1, 0)
        pBtn.Position = UDim2.new(1, -8 - ((#presets - idx) * 20), 0, 131)
        pBtn.Size = UDim2.new(0, 15, 0, 15)
        pBtn.BackgroundColor3 = pCol
        pBtn.Text = ""
        pBtn.AutoButtonColor = false
        pBtn.ZIndex = 14
        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(0, 1)
        pc.Parent = pBtn
        local ps = Instance.new("UIStroke")
        ps.Color = THEME.BorderBright
        ps.Thickness = 1
        ps.Parent = pBtn
        pBtn.MouseButton1Click:Connect(function()
            h, s, v = Color3.toHSV(pCol)
            syncColorVisuals(true, true)
        end)
    end

    syncColorVisuals(false, false)

    local dragMode = nil
    local function handleDrag(pos)
        if dragMode == "sv" then
            local px = math.clamp((pos.X - svPad.AbsolutePosition.X) / math.max(svPad.AbsoluteSize.X, 1), 0, 1)
            local py = math.clamp((pos.Y - svPad.AbsolutePosition.Y) / math.max(svPad.AbsoluteSize.Y, 1), 0, 1)
            s = px
            v = 1 - py
            syncColorVisuals(true, false)
        elseif dragMode == "hue" then
            h = math.clamp((pos.X - hueBar.AbsolutePosition.X) / math.max(hueBar.AbsoluteSize.X, 1), 0, 1)
            syncColorVisuals(true, false)
        end
    end

    svPad.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragMode = "sv"
            handleDrag(input.Position)
        end
    end)

    hueBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragMode = "hue"
            handleDrag(input.Position)
        end
    end)

    local cMove = UserInputService.InputChanged:Connect(function(input)
        if dragMode and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            handleDrag(input.Position)
        end
    end)

    local cEnd = UserInputService.InputEnded:Connect(function(input)
        if dragMode and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragMode = nil
            syncColorVisuals(false, true)
        end
    end)

    row.AncestryChanged:Connect(function(_, parent)
        if not parent then
            pcall(function() cMove:Disconnect() end)
            pcall(function() cEnd:Disconnect() end)
        end
    end)

    hexInput.FocusLost:Connect(function()
        local parsed = HexToColor3(hexInput.Text)
        if parsed then
            h, s, v = Color3.toHSV(parsed)
            syncColorVisuals(true, true)
        else
            hexInput.Text = Color3ToHex(curColor)
        end
    end)

    pill.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        if isOpen then
            drawer.Visible = true
            drawer.Size = UDim2.new(1, -20, 0, 0)
            TweenService:Create(drawer, TWEEN_SMOOTH, {Size = UDim2.new(1, -20, 0, DRAWER_HEIGHT)}):Play()
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight + DRAWER_HEIGHT + 8)}):Play()
            TweenService:Create(pillStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
        else
            local closeTw = TweenService:Create(drawer, TWEEN_SMOOTH, {Size = UDim2.new(1, -20, 0, 0)})
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)}):Play()
            TweenService:Create(pillStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
            closeTw:Play()
            closeTw.Completed:Connect(function()
                if not isOpen and drawer.Parent then
                    drawer.Visible = false
                end
            end)
        end
    end)
end

-- [ 6. SEGMENTED CONTROL RENDERER ]
function ControlRenderers.Segmented(row, definition, isCompactCol)
    local options = definition.segmented
    local optionCount = math.max(#options, 1)
    local segWidth = isCompactCol and 122 or 146

    local segHolder = Instance.new("Frame")
    segHolder.Name = "SegmentedControl"
    segHolder.Parent = row
    segHolder.BackgroundColor3 = THEME.Elevated
    segHolder.AnchorPoint = Vector2.new(1, 0.5)
    segHolder.Position = UDim2.new(1, -10, 0.5, 0)
    segHolder.Size = UDim2.new(0, segWidth, 0, 24)
    segHolder.ZIndex = 6

    local segCorner = Instance.new("UICorner")
    segCorner.CornerRadius = UDim.new(0, 2)
    segCorner.Parent = segHolder

    local segStroke = Instance.new("UIStroke")
    segStroke.Color = THEME.Border
    segStroke.Thickness = 1
    segStroke.Parent = segHolder

    local segPadding = Instance.new("UIPadding")
    segPadding.Parent = segHolder
    segPadding.PaddingTop = UDim.new(0, 2)
    segPadding.PaddingBottom = UDim.new(0, 2)
    segPadding.PaddingLeft = UDim.new(0, 2)
    segPadding.PaddingRight = UDim.new(0, 2)

    local segLayout = Instance.new("UIListLayout")
    segLayout.Parent = segHolder
    segLayout.FillDirection = Enum.FillDirection.Horizontal
    segLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    segLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    segLayout.Padding = UDim.new(0, 2)

    local selectedVal = (type(definition.getValue) == "function") and definition.getValue() or options[1].value
    local optionButtons = {}

    local function refreshSegmentedVisuals()
        for _, entry in ipairs(optionButtons) do
            local isActive = (entry.value == selectedVal)
            entry.button:SetAttribute("ActiveOption", isActive)
            TweenService:Create(entry.button, TWEEN_FAST, {
                BackgroundColor3 = THEME.Accent,
                BackgroundTransparency = isActive and 0 or 1,
            }):Play()
            TweenService:Create(entry.label, TWEEN_FAST, {
                TextColor3 = isActive and THEME.AccentInverse or THEME.TextSecondary,
            }):Play()
        end
    end

    local btnWidth = math.floor((segWidth - 4 - (optionCount - 1) * 2) / optionCount)

    for _, opt in ipairs(options) do
        local optBtn = Instance.new("TextButton")
        optBtn.Name = "Opt_" .. opt.label
        optBtn.Parent = segHolder
        optBtn.BackgroundColor3 = THEME.Accent
        optBtn.BackgroundTransparency = 1
        optBtn.BorderSizePixel = 0
        optBtn.Size = UDim2.new(0, btnWidth, 1, 0)
        optBtn.Text = ""
        optBtn.AutoButtonColor = false
        optBtn.ZIndex = 7

        local optCorner = Instance.new("UICorner")
        optCorner.CornerRadius = UDim.new(0, 1)
        optCorner.Parent = optBtn

        local swatch = Instance.new("Frame")
        swatch.Parent = optBtn
        swatch.BackgroundColor3 = opt.swatch or THEME.Accent
        swatch.AnchorPoint = Vector2.new(0, 0.5)
        swatch.Position = UDim2.new(0, 6, 0.5, 0)
        swatch.Size = UDim2.new(0, 8, 0, 8)
        swatch.ZIndex = 8

        local swatchCorner = Instance.new("UICorner")
        swatchCorner.CornerRadius = UDim.new(0, 1)
        swatchCorner.Parent = swatch

        local swatchStroke = Instance.new("UIStroke")
        swatchStroke.Color = THEME.BorderBright
        swatchStroke.Thickness = 1
        swatchStroke.Parent = swatch

        local optLabel = Instance.new("TextLabel")
        optLabel.Parent = optBtn
        optLabel.BackgroundTransparency = 1
        optLabel.Position = UDim2.new(0, 18, 0, 0)
        optLabel.Size = UDim2.new(1, -20, 1, 0)
        optLabel.Font = Enum.Font.Code
        optLabel.Text = opt.label
        optLabel.TextColor3 = THEME.TextSecondary
        optLabel.TextSize = 10
        optLabel.TextXAlignment = Enum.TextXAlignment.Left
        optLabel.ZIndex = 8

        optBtn.MouseEnter:Connect(function()
            if not optBtn:GetAttribute("ActiveOption") then
                TweenService:Create(optLabel, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
            end
        end)

        optBtn.MouseLeave:Connect(function()
            if not optBtn:GetAttribute("ActiveOption") then
                TweenService:Create(optLabel, TWEEN_FAST, {TextColor3 = THEME.TextSecondary}):Play()
            end
        end)

        optBtn.MouseButton1Click:Connect(function()
            if selectedVal == opt.value then return end
            selectedVal = opt.value
            refreshSegmentedVisuals()
            if type(definition.onSelect) == "function" then
                task.spawn(definition.onSelect, opt.value)
            end
        end)

        table.insert(optionButtons, {
            value = opt.value,
            button = optBtn,
            label = optLabel,
        })
    end

    refreshSegmentedVisuals()
end

-- [ 7. RECTILINEAR HARDWARE TOGGLE RENDERER ]
function ControlRenderers.Toggle(row, definition)
    local track = Instance.new("Frame")
    track.Name = "ToggleTrack"
    track.Parent = row
    track.AnchorPoint = Vector2.new(1, 0.5)
    track.Position = UDim2.new(1, -10, 0.5, 0)
    track.Size = UDim2.new(0, 30, 0, 15)
    track.BackgroundColor3 = THEME.Elevated
    track.BorderSizePixel = 0
    track.ZIndex = 6

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(0, 2)
    trackCorner.Parent = track

    local trackStroke = Instance.new("UIStroke")
    trackStroke.Color = THEME.BorderBright
    trackStroke.Thickness = 1
    trackStroke.Parent = track

    local knob = Instance.new("Frame")
    knob.Name = "Knob"
    knob.Parent = track
    knob.AnchorPoint = Vector2.new(0, 0.5)
    knob.Position = UDim2.new(0, 2, 0.5, 0)
    knob.Size = UDim2.new(0, 11, 0, 11)
    knob.BackgroundColor3 = THEME.TextSecondary
    knob.BorderSizePixel = 0
    knob.ZIndex = 7

    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(0, 1)
    knobCorner.Parent = knob

    local stateKey = tostring(activePage or "") .. ":" .. tostring(definition.title or "")

    local function applyState(enabled, animated)
        toggleStates[stateKey] = enabled
        if animated and apiToggleKeys[stateKey] and SaveSettings then
            SaveSettings()
        end
        local info = animated and TWEEN_TOGGLE or TweenInfo.new(0)
        TweenService:Create(track, info, {
            BackgroundColor3 = enabled and THEME.Accent or THEME.Elevated
        }):Play()
        TweenService:Create(trackStroke, info, {
            Color = enabled and THEME.Accent or THEME.BorderBright
        }):Play()
        TweenService:Create(knob, info, {
            Position = enabled and UDim2.new(1, -13, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
            BackgroundColor3 = enabled and THEME.AccentInverse or THEME.TextSecondary
        }):Play()
    end

    applyState(toggleStates[stateKey] == true, false)

    row.MouseButton1Click:Connect(function()
        local nextState = not toggleStates[stateKey]
        applyState(nextState, true)
        if type(definition.onToggle) == "function" then
            task.spawn(definition.onToggle, nextState)
        end
    end)
end

-- [ 8. CUSTOM KEYBIND RENDERER (PRESS / TOGGLE / HOLD) ]
function ControlRenderers.CustomKeybind(row, definition)
    local kbEntry = definition.customKeybind
    local pill = Instance.new("Frame")
    pill.Parent = row
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -10, 0.5, 0)
    pill.Size = UDim2.new(0, 86, 0, 22)
    pill.BackgroundColor3 = THEME.Elevated
    pill.BorderSizePixel = 0
    pill.ZIndex = 6

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 2)
    pillCorner.Parent = pill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = pill

    local statusDot = Instance.new("Frame")
    statusDot.Parent = pill
    statusDot.AnchorPoint = Vector2.new(0, 0.5)
    statusDot.Position = UDim2.new(0, 6, 0.5, 0)
    statusDot.Size = UDim2.new(0, 5, 0, 5)
    statusDot.BackgroundColor3 = THEME.Success
    statusDot.BorderSizePixel = 0
    statusDot.Visible = false
    statusDot.ZIndex = 7

    local keyText = Instance.new("TextLabel")
    keyText.Parent = pill
    keyText.BackgroundTransparency = 1
    keyText.Position = UDim2.new(0, 6, 0, 0)
    keyText.Size = UDim2.new(1, -12, 1, 0)
    keyText.Font = Enum.Font.Code
    keyText.Text = FormatKeyTag(kbEntry.keyCode)
    keyText.TextColor3 = THEME.TextPrimary
    keyText.TextSize = 10
    keyText.TextXAlignment = Enum.TextXAlignment.Center
    keyText.TextTruncate = Enum.TextTruncate.AtEnd
    keyText.ZIndex = 7

    local function syncVisual()
        if not pill.Parent then return end
        keyText.Text = FormatKeyTag(kbEntry.keyCode)
        local showActive = (kbEntry.mode == "Toggle" or kbEntry.mode == "Hold") and kbEntry.active == true
        statusDot.Visible = showActive
        keyText.Position = UDim2.new(0, showActive and 15 or 6, 0, 0)
        keyText.Size = UDim2.new(1, showActive and -20 or -12, 1, 0)
        pillStroke.Color = showActive and THEME.Success or THEME.Border
    end
    kbEntry.syncVisual = syncVisual
    syncVisual()

    row.MouseEnter:Connect(function()
        TweenService:Create(pill, TWEEN_FAST, {BackgroundColor3 = THEME.Accent}):Play()
        TweenService:Create(keyText, TWEEN_FAST, {TextColor3 = THEME.AccentInverse}):Play()
    end)

    row.MouseLeave:Connect(function()
        TweenService:Create(pill, TWEEN_FAST, {BackgroundColor3 = THEME.Elevated}):Play()
        TweenService:Create(keyText, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
    end)

    row.MouseButton1Click:Connect(function()
        isCapturingWindowToggleKey = false
        keyText.Text = "[...]"
        pillStroke.Color = THEME.Accent
        ConfigStore.capturingKeybind = {
            onCaptured = function(newKey)
                kbEntry.keyCode = newKey
                if definition.save ~= false and type(kbEntry.stateKey) == "string" then
                    ConfigStore.keybinds[kbEntry.stateKey] = newKey and newKey.Name or "None"
                    ConfigStore.pendingKeybinds[kbEntry.stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                syncVisual()
                if type(kbEntry.onChanged) == "function" then
                    task.spawn(kbEntry.onChanged, newKey)
                end
                ShowNotification(
                    definition.title .. " bound to " .. (newKey and newKey.Name or "None") .. ".",
                    "Keybind",
                    newKey and THEME.Success or THEME.TextSecondary
                )
            end,
        }
        ShowNotification("Press any key (Esc/Backspace to clear).", definition.title, THEME.Accent)
    end)
end

-- [ 9. BUTTON / WINDOW TOGGLE KEYBIND RENDERER ]
function ControlRenderers.ButtonOrKeybind(row, definition, isKeybind)
    local btnLabelText = isKeybind and FormatKeyTag(windowToggleKey) or (type(definition.buttonLabel) == "string" and definition.buttonLabel ~= "" and definition.buttonLabel or nil)
    local hasText = btnLabelText ~= nil
    local customIcon = (not isKeybind and type(definition.icon) == "string" and definition.icon ~= "") and definition.icon or nil
    local showIcon = (not isKeybind) and (customIcon ~= nil or not hasText)
    local iconToRender = customIcon or "play"
    local labelCharLen = hasText and GetTextCharCount(btnLabelText) or 0
    local pillWidth = isKeybind and 88
        or (hasText and showIcon and math.clamp(labelCharLen * 7 + 34, 62, 128))
        or (hasText and math.clamp(labelCharLen * 7 + 18, 46, 116))
        or 28

    local actionPill = Instance.new("Frame")
    actionPill.Parent = row
    actionPill.AnchorPoint = Vector2.new(1, 0.5)
    actionPill.Position = UDim2.new(1, -10, 0.5, 0)
    actionPill.Size = UDim2.new(0, pillWidth, 0, 22)
    actionPill.BackgroundColor3 = THEME.Elevated
    actionPill.BorderSizePixel = 0
    actionPill.ZIndex = 6

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 2)
    pillCorner.Parent = actionPill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = actionPill

    local actionIcon = showIcon and IconEngine.Create(iconToRender, actionPill, 11, hasText and THEME.TextPrimary or THEME.TextSecondary, 7) or nil
    if actionIcon then
        if hasText then
            actionIcon.AnchorPoint = Vector2.new(0, 0.5)
            actionIcon.Position = UDim2.new(0, 7, 0.5, 0)
        else
            actionIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            actionIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        end
    end

    local actionText = Instance.new("TextLabel")
    actionText.Parent = actionPill
    actionText.BackgroundTransparency = 1
    actionText.Position = UDim2.new(0, (hasText and showIcon) and 22 or 6, 0, 0)
    actionText.Size = UDim2.new(1, (hasText and showIcon) and -28 or -12, 1, 0)
    actionText.Font = Enum.Font.Code
    actionText.Text = btnLabelText or ""
    actionText.TextColor3 = THEME.TextPrimary
    actionText.TextSize = 10
    actionText.TextXAlignment = (hasText and showIcon) and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    actionText.TextTruncate = Enum.TextTruncate.AtEnd
    actionText.Visible = hasText
    actionText.ZIndex = 7
    if isKeybind then
        keybindValueLabel = actionText
    end

    row.MouseEnter:Connect(function()
        TweenService:Create(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Accent}):Play()
        if hasText then
            TweenService:Create(actionText, TWEEN_FAST, {TextColor3 = THEME.AccentInverse}):Play()
        end
        if actionIcon then
            IconEngine.SetColor(actionIcon, THEME.AccentInverse, true)
        end
    end)

    row.MouseLeave:Connect(function()
        TweenService:Create(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Elevated}):Play()
        if hasText then
            TweenService:Create(actionText, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
        end
        if actionIcon then
            IconEngine.SetColor(actionIcon, hasText and THEME.TextPrimary or THEME.TextSecondary, true)
        end
    end)

    row.MouseButton1Click:Connect(function()
        if isKeybind then
            ConfigStore.capturingKeybind = nil
            isCapturingWindowToggleKey = true
            actionText.Text = "[...]"
            ShowNotification("Press any keyboard key (Esc to cancel).", "Settings", THEME.Accent, "key")
        elseif type(definition.onClick) == "function" then
            task.spawn(definition.onClick)
        end
    end)
end

local function CreateFeatureRow(parentContainer, definition, order, showTopDivider, isCompactCol)
    if definition.divider == true then
        local divWrap = Instance.new("Frame")
        divWrap.Name = "Divider_" .. tostring(order)
        divWrap.LayoutOrder = order
        divWrap.Parent = parentContainer
        divWrap.BackgroundTransparency = 1
        divWrap.Size = UDim2.new(1, 0, 0, 7)
        divWrap.ZIndex = 5

        local line = Instance.new("Frame")
        line.Parent = divWrap
        line.AnchorPoint = Vector2.new(0, 0.5)
        line.Position = UDim2.new(0, 8, 0.5, 0)
        line.Size = UDim2.new(1, -16, 0, 1)
        line.BackgroundColor3 = THEME.Border
        line.BorderSizePixel = 0
        line.ZIndex = 5
        return
    end

    local isParagraph = definition.paragraph == true
    local isSlider = definition.slider == true
    local isInput = definition.input == true
    local isColorPicker = definition.colorPicker == true
    local isSegmented = type(definition.segmented) == "table"
    local isDropdown = type(definition.dropdown) == "table"
    local isCustomKeybind = type(definition.customKeybind) == "table"
    local isKeybind = definition.keybind == true
    local isCompact = definition.compact == true

    local rawDesc = type(definition.description) == "string" and definition.description or ""
    local hasDesc = (not isCompact)
        and rawDesc ~= ""
        and string.lower(rawDesc) ~= string.lower(tostring(definition.title or ""))

    local rowHeight = isSlider and (hasDesc and 58 or 48) or (hasDesc and 44 or 34)
    local useFrameRoot = isParagraph or isSlider or isInput or isColorPicker or isSegmented or isDropdown

    local row = Instance.new(useFrameRoot and "Frame" or "TextButton")
    row.Name = "Row_" .. tostring(definition.title or order)
    row.LayoutOrder = order
    row.Parent = parentContainer
    row.BackgroundColor3 = THEME.CardHover
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.Size = UDim2.new(1, 0, 0, rowHeight)
    row.ZIndex = 5
    if row:IsA("TextButton") then
        row.Text = ""
        row.AutoButtonColor = false
    end

    if showTopDivider then
        local sep = Instance.new("Frame")
        sep.Name = "RowSep"
        sep.Parent = row
        sep.BackgroundColor3 = THEME.Border
        sep.BackgroundTransparency = 0.45
        sep.BorderSizePixel = 0
        sep.Position = UDim2.new(0, 8, 0, 0)
        sep.Size = UDim2.new(1, -16, 0, 1)
        sep.ZIndex = 6
    end

    if isParagraph then
        ControlRenderers.Paragraph(row, definition)
        return
    end

    local rightReserve = isSegmented and (isCompactCol and 138 or 164)
        or (isDropdown or isInput) and (isCompactCol and 128 or 178)
        or (isKeybind or isCustomKeybind or isColorPicker) and 104
        or isSlider and 82
        or (definition.toggle and 50 or 98)

    local title = Instance.new("TextLabel")
    title.Parent = row
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 10, 0, isSlider and 6 or (hasDesc and 6 or 0))
    title.Size = UDim2.new(1, -rightReserve, 0, isSlider and 18 or (hasDesc and 17 or rowHeight))
    title.Font = Enum.Font.GothamMedium
    title.Text = definition.title
    title.TextColor3 = THEME.TextPrimary
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.ZIndex = 6

    if hasDesc then
        local desc = Instance.new("TextLabel")
        desc.Parent = row
        desc.BackgroundTransparency = 1
        desc.Position = UDim2.new(0, 10, 0, 23)
        desc.Size = UDim2.new(1, -rightReserve, 0, 15)
        desc.Font = Enum.Font.Gotham
        desc.Text = rawDesc
        desc.TextColor3 = THEME.TextSecondary
        desc.TextSize = 10
        desc.TextXAlignment = Enum.TextXAlignment.Left
        desc.TextTruncate = Enum.TextTruncate.AtEnd
        desc.ZIndex = 6
    end

    row.MouseEnter:Connect(function()
        TweenService:Create(row, TWEEN_FAST, {
            BackgroundColor3 = THEME.CardHover,
            BackgroundTransparency = transparentBgEnabled and 0.35 or 0.25
        }):Play()
    end)

    row.MouseLeave:Connect(function()
        TweenService:Create(row, TWEEN_FAST, {
            BackgroundTransparency = 1
        }):Play()
    end)

    if isSlider then
        ControlRenderers.Slider(row, definition, hasDesc)
    elseif isInput then
        ControlRenderers.Input(row, definition, isCompactCol)
    elseif isColorPicker then
        ControlRenderers.ColorPicker(row, definition, rowHeight)
    elseif isDropdown then
        ControlRenderers.Dropdown(row, definition, rowHeight, isCompactCol)
    elseif isSegmented then
        ControlRenderers.Segmented(row, definition, isCompactCol)
    elseif definition.toggle then
        ControlRenderers.Toggle(row, definition)
    elseif isCustomKeybind then
        ControlRenderers.CustomKeybind(row, definition)
    else
        ControlRenderers.ButtonOrKeybind(row, definition, isKeybind)
    end
end

local function CreateGroupBox(parentColumn, groupTitle, order)
    local box = Instance.new("Frame")
    box.Name = "GroupBox_" .. tostring(order)
    box.LayoutOrder = order
    box.Parent = parentColumn
    box.BackgroundColor3 = THEME.Card
    box.BackgroundTransparency = GetCardTransparency(false)
    box.BorderSizePixel = 0
    box.Size = UDim2.new(1, 0, 0, 0)
    box.AutomaticSize = Enum.AutomaticSize.Y
    box.ZIndex = 5

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 3)
    corner.Parent = box

    local stroke = Instance.new("UIStroke")
    stroke.Name = "GroupStroke"
    stroke.Color = THEME.Border
    stroke.Thickness = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = box

    local boxLayout = Instance.new("UIListLayout")
    boxLayout.SortOrder = Enum.SortOrder.LayoutOrder
    boxLayout.Padding = UDim.new(0, 0)
    boxLayout.Parent = box

    local header = Instance.new("Frame")
    header.Name = "GroupHeader"
    header.LayoutOrder = 0
    header.Parent = box
    header.BackgroundColor3 = THEME.TopBar
    header.BackgroundTransparency = transparentBgEnabled and 0.16 or 0
    header.BorderSizePixel = 0
    header.Size = UDim2.new(1, 0, 0, 24)
    header.ZIndex = 6

    local hCorner = Instance.new("UICorner")
    hCorner.CornerRadius = UDim.new(0, 3)
    hCorner.Parent = header

    local hTick = Instance.new("Frame")
    hTick.Name = "HeaderTick"
    hTick.Parent = header
    hTick.BackgroundColor3 = THEME.Accent
    hTick.BorderSizePixel = 0
    hTick.AnchorPoint = Vector2.new(0, 0.5)
    hTick.Position = UDim2.new(0, 0, 0.5, 0)
    hTick.Size = UDim2.new(0, 2, 0, 10)
    hTick.ZIndex = 7

    local hLabel = Instance.new("TextLabel")
    hLabel.Name = "HeaderTitle"
    hLabel.Parent = header
    hLabel.BackgroundTransparency = 1
    hLabel.Position = UDim2.new(0, 10, 0, 0)
    hLabel.Size = UDim2.new(1, -18, 1, 0)
    hLabel.Font = Enum.Font.Code
    hLabel.Text = string.upper(tostring(groupTitle or "MODULE"))
    hLabel.TextColor3 = THEME.TextSecondary
    hLabel.TextSize = 10
    hLabel.TextXAlignment = Enum.TextXAlignment.Left
    hLabel.TextTruncate = Enum.TextTruncate.AtEnd
    hLabel.ZIndex = 7

    local hLine = Instance.new("Frame")
    hLine.Name = "HeaderLine"
    hLine.Parent = header
    hLine.BackgroundColor3 = THEME.Border
    hLine.BorderSizePixel = 0
    hLine.Position = UDim2.new(0, 0, 1, -1)
    hLine.Size = UDim2.new(1, 0, 0, 1)
    hLine.ZIndex = 7

    return box
end

local function SetSidebarSelection(targetName)
    currentSidebarTarget = targetName
    local allItems = {}
    for _, item in ipairs(navItems) do
        table.insert(allItems, item)
    end
    table.insert(allItems, navGamesItem)

    for _, item in ipairs(allItems) do
        local selected = (item.Name == targetName)
        item.Button:SetAttribute("Selected", selected)
        TweenService:Create(item.Button, TWEEN_FAST, {
            BackgroundTransparency = selected and (transparentBgEnabled and 0.24 or 0) or 1,
            BackgroundColor3 = selected and THEME.ActiveTab or THEME.Sidebar
        }):Play()
        if item.TopLine then
            TweenService:Create(item.TopLine, TWEEN_FAST, {
                BackgroundColor3 = THEME.Border,
                BackgroundTransparency = selected and 0.35 or 1
            }):Play()
        end
        if item.BotLine then
            TweenService:Create(item.BotLine, TWEEN_FAST, {
                BackgroundColor3 = THEME.Border,
                BackgroundTransparency = selected and 0.35 or 1
            }):Play()
        end
        TweenService:Create(item.ActiveBar, TWEEN_SMOOTH, {
            BackgroundColor3 = THEME.Accent,
            Size = selected and UDim2.new(0, 2, 1, 0) or UDim2.new(0, 2, 0, 0)
        }):Play()
        TweenService:Create(item.Label, TWEEN_FAST, {
            TextColor3 = selected and THEME.TextPrimary or THEME.TextSecondary
        }):Play()
        if type(item.TintIcon) == "function" then
            item.TintIcon(selected and THEME.Accent or THEME.TextSecondary, true)
        else
            IconEngine.SetColor(item.Icon, selected and THEME.Accent or THEME.TextSecondary, true)
        end
    end
end

local lastRenderedTwoCol = nil

local function ShouldUseTwoColumns()
    local contentW = (isWindowMaximized and (GetViewportSize().X - 20) or savedWindowSize.X.Offset) - SIDEBAR_WIDTH
    return contentW >= 500
end

local function RenderCurrentPage(filterQuery)
    ClearPageRows()
    UI.PageScroll.CanvasPosition = Vector2.new(0, 0)

    local query = string.lower(filterQuery or "")
    local tabConfig = RegisteredTabs[activePage]
    local defs = (tabConfig and tabConfig.Items) or {}

    local groups = {}
    local currentGroup = nil

    for _, def in ipairs(defs) do
        if def.section then
            currentGroup = {
                title = def.section,
                items = {},
            }
            table.insert(groups, currentGroup)
        elseif def.divider then
            if query == "" then
                if not currentGroup then
                    currentGroup = {title = activePage or "GENERAL", items = {}}
                    table.insert(groups, currentGroup)
                end
                table.insert(currentGroup.items, def)
            end
        else
            local titleMatch = string.find(string.lower(def.title or ""), query, 1, true)
            local descMatch = string.find(string.lower(def.description or ""), query, 1, true)
            if query == "" or titleMatch or descMatch then
                if not currentGroup then
                    currentGroup = {title = activePage or "GENERAL", items = {}}
                    table.insert(groups, currentGroup)
                end
                table.insert(currentGroup.items, def)
            end
        end
    end

    local nonEmptyGroups = {}
    for _, g in ipairs(groups) do
        if #g.items > 0 then
            table.insert(nonEmptyGroups, g)
        end
    end

    if #nonEmptyGroups == 0 then
        if query ~= "" then
            local empty = Instance.new("TextLabel")
            empty.Parent = UI.PageScroll
            empty.BackgroundTransparency = 1
            empty.Size = UDim2.new(1, 0, 0, 56)
            empty.Font = Enum.Font.Code
            empty.Text = 'NO MATCH: "' .. filterQuery .. '"'
            empty.TextColor3 = THEME.TextMuted
            empty.TextSize = 11
            empty.ZIndex = 5
        end
        return
    end

    local useTwoCols = (#nonEmptyGroups >= 2) and ShouldUseTwoColumns()
    lastRenderedTwoCol = useTwoCols

    if useTwoCols then
        local gridRow = Instance.new("Frame")
        gridRow.Name = "TwoColumnGrid"
        gridRow.LayoutOrder = 1
        gridRow.Parent = UI.PageScroll
        gridRow.BackgroundTransparency = 1
        gridRow.Size = UDim2.new(1, 0, 0, 0)
        gridRow.AutomaticSize = Enum.AutomaticSize.Y
        gridRow.ZIndex = 4

        local leftCol = Instance.new("Frame")
        leftCol.Name = "LeftColumn"
        leftCol.Parent = gridRow
        leftCol.BackgroundTransparency = 1
        leftCol.Position = UDim2.new(0, 0, 0, 0)
        leftCol.Size = UDim2.new(0.5, -4, 0, 0)
        leftCol.AutomaticSize = Enum.AutomaticSize.Y
        leftCol.ZIndex = 4

        local leftLayout = Instance.new("UIListLayout")
        leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
        leftLayout.Padding = UDim.new(0, 8)
        leftLayout.Parent = leftCol

        local rightCol = Instance.new("Frame")
        rightCol.Name = "RightColumn"
        rightCol.Parent = gridRow
        rightCol.BackgroundTransparency = 1
        rightCol.Position = UDim2.new(0.5, 4, 0, 0)
        rightCol.Size = UDim2.new(0.5, -4, 0, 0)
        rightCol.AutomaticSize = Enum.AutomaticSize.Y
        rightCol.ZIndex = 4

        local rightLayout = Instance.new("UIListLayout")
        rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
        rightLayout.Padding = UDim.new(0, 8)
        rightLayout.Parent = rightCol

        local leftWeight = 0
        local rightWeight = 0

        for gIdx, grp in ipairs(nonEmptyGroups) do
            local targetCol
            if leftWeight <= rightWeight then
                targetCol = leftCol
                leftWeight = leftWeight + #grp.items + 1
            else
                targetCol = rightCol
                rightWeight = rightWeight + #grp.items + 1
            end

            local box = CreateGroupBox(targetCol, grp.title, gIdx)
            for itemIdx, itemDef in ipairs(grp.items) do
                CreateFeatureRow(box, itemDef, itemIdx, itemIdx > 1, true)
            end
        end
    else
        for gIdx, grp in ipairs(nonEmptyGroups) do
            local box = CreateGroupBox(UI.PageScroll, grp.title, gIdx)
            for itemIdx, itemDef in ipairs(grp.items) do
                CreateFeatureRow(box, itemDef, itemIdx, itemIdx > 1, false)
            end
        end
    end
end

RefreshPageColumnsIfNeeded = function()
    if isGamesPanelOpen or not activePage then return end
    local wantTwo = ShouldUseTwoColumns()
    if lastRenderedTwoCol ~= nil and wantTwo ~= lastRenderedTwoCol then
        RenderCurrentPage(UI.SearchInput.Text)
    end
end

ShowPage = function(pageName)
    local tabConfig = RegisteredTabs[pageName]
    if not tabConfig then return end

    activePage = pageName
    if isGamesPanelOpen and ToggleGamesPanel then
        ToggleGamesPanel(false)
    end

    UI.PageTitleLabel.Text = tabConfig.Name
    UI.PageSubLabel.Text = tabConfig.Subtitle or "Manage workspace modules."
    UI.ActiveTabHeaderLabel.Text = tabConfig.Name

    SetSidebarSelection(pageName)
    RenderCurrentPage(UI.SearchInput.Text)

    local targetPosition = UDim2.new(0, 10, 0, 8)
    UI.PageScroll.Position = UDim2.new(0, 10, 0, 14)
    TweenService:Create(UI.PageScroll, TWEEN_SMOOTH, {
        Position = targetPosition
    }):Play()
end

for _, item in ipairs(navItems) do
    local name = item.Name
    item.Button.MouseButton1Click:Connect(function()
        ShowPage(name)
    end)
end

-- -------------------------------------------------------------
-- [ TAB: SUPPORTED GAMES ]
-- -------------------------------------------------------------
UI.GamesPanel = Instance.new("Frame")
UI.GamesPanel.Name = "GamesPanel"
UI.GamesPanel.Parent = UI.MainFrame
UI.GamesPanel.BackgroundTransparency = 1
UI.GamesPanel.BorderSizePixel = 0
UI.GamesPanel.Position = UDim2.new(1, 16, 0, HEADER_HEIGHT)
UI.GamesPanel.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, -(HEADER_HEIGHT + STATUSBAR_HEIGHT))
UI.GamesPanel.Visible = false
UI.GamesPanel.ClipsDescendants = true
UI.GamesPanel.ZIndex = 15

UI.GamesHeader = Instance.new("Frame")
UI.GamesHeader.Parent = UI.GamesPanel
UI.GamesHeader.BackgroundTransparency = 1
UI.GamesHeader.Position = UDim2.new(0, 10, 0, 6)
UI.GamesHeader.Size = UDim2.new(1, -20, 0, 28)
UI.GamesHeader.ZIndex = 16

UI.GamesTitle = Instance.new("TextLabel")
UI.GamesTitle.Parent = UI.GamesHeader
UI.GamesTitle.Visible = false

UI.GamesSub = Instance.new("TextLabel")
UI.GamesSub.Parent = UI.GamesHeader
UI.GamesSub.BackgroundTransparency = 1
UI.GamesSub.Position = UDim2.new(0, 2, 0, 0)
UI.GamesSub.Size = UDim2.new(1, -44, 1, 0)
UI.GamesSub.Font = Enum.Font.Code
UI.GamesSub.Text = "YANZHUB API DIRECTORY"
UI.GamesSub.TextColor3 = THEME.TextSecondary
UI.GamesSub.TextSize = 10
UI.GamesSub.TextXAlignment = Enum.TextXAlignment.Left
UI.GamesSub.ZIndex = 17

UI.RefreshBtn = Instance.new("TextButton")
UI.RefreshBtn.Name = "RefreshBtn"
UI.RefreshBtn.Parent = UI.GamesHeader
UI.RefreshBtn.BackgroundColor3 = THEME.Card
UI.RefreshBtn.AnchorPoint = Vector2.new(1, 0.5)
UI.RefreshBtn.Position = UDim2.new(1, 0, 0.5, 0)
UI.RefreshBtn.Size = UDim2.new(0, 24, 0, 24)
UI.RefreshBtn.Text = ""
UI.RefreshBtn.AutoButtonColor = false
UI.RefreshBtn.ZIndex = 17

do
    local RefreshCorner = Instance.new("UICorner")
    RefreshCorner.CornerRadius = UDim.new(0, 2)
    RefreshCorner.Parent = UI.RefreshBtn
end

UI.RefreshStroke = Instance.new("UIStroke")
UI.RefreshStroke.Color = THEME.Border
UI.RefreshStroke.Thickness = 1
UI.RefreshStroke.Parent = UI.RefreshBtn

UI.RefreshIcon = IconEngine.Create("refresh", UI.RefreshBtn, 12, THEME.TextSecondary, 18)
UI.RefreshIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.RefreshIcon.Position = UDim2.new(0.5, 0, 0.5, 0)

UI.RefreshBtn.MouseEnter:Connect(function()
    TweenService:Create(UI.RefreshBtn, TWEEN_FAST, {
        BackgroundColor3 = THEME.CardHover,
        BackgroundTransparency = GetCardTransparency(true)
    }):Play()
    TweenService:Create(UI.RefreshStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
    IconEngine.SetColor(UI.RefreshIcon, THEME.Accent, true)
end)
UI.RefreshBtn.MouseLeave:Connect(function()
    TweenService:Create(UI.RefreshBtn, TWEEN_FAST, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = GetCardTransparency(false)
    }):Play()
    TweenService:Create(UI.RefreshStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
    IconEngine.SetColor(UI.RefreshIcon, THEME.TextSecondary, true)
end)

UI.GamesScroll = Instance.new("ScrollingFrame")
UI.GamesScroll.Name = "GamesScroll"
UI.GamesScroll.Parent = UI.GamesPanel
UI.GamesScroll.BackgroundTransparency = 1
UI.GamesScroll.BorderSizePixel = 0
UI.GamesScroll.Position = UDim2.new(0, 10, 0, 38)
UI.GamesScroll.Size = UDim2.new(1, -14, 1, -44)
UI.GamesScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.GamesScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.GamesScroll.ScrollBarThickness = 2
UI.GamesScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.GamesScroll.ZIndex = 16

do
    local GamesLayout = Instance.new("UIListLayout")
    GamesLayout.Parent = UI.GamesScroll
    GamesLayout.SortOrder = Enum.SortOrder.LayoutOrder
    GamesLayout.Padding = UDim.new(0, 4)

    local GamesPadding = Instance.new("UIPadding")
    GamesPadding.Parent = UI.GamesScroll
    GamesPadding.PaddingTop = UDim.new(0, 2)
    GamesPadding.PaddingBottom = UDim.new(0, 10)
    GamesPadding.PaddingRight = UDim.new(0, 6)
end

UI.GamesStatusLabel = Instance.new("TextLabel")
UI.GamesStatusLabel.Parent = UI.GamesScroll
UI.GamesStatusLabel.BackgroundTransparency = 1
UI.GamesStatusLabel.Size = UDim2.new(1, 0, 0, 36)
UI.GamesStatusLabel.Font = Enum.Font.Code
UI.GamesStatusLabel.Text = "LOADING SUPPORTED GAMES..."
UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary
UI.GamesStatusLabel.TextSize = 11
UI.GamesStatusLabel.ZIndex = 17

local apiLoaded = false
local apiLoading = false
local cachedGamesList = {}

local function RenderGameCards(filterQuery)
    for _, child in ipairs(UI.GamesScroll:GetChildren()) do
        if child:IsA("Frame") and child.Name:find("GameCard_") then
            child:Destroy()
        end
    end

    local query = string.lower(filterQuery or "")
    local shown = 0

    for i, gameData in ipairs(cachedGamesList) do
        local gName = gameData.name or gameData.Name or "Unknown Game"
        local gPlaceId = tonumber(gameData.placeId or gameData.PlaceId)
        local gIconUrl = gameData.iconUrl or gameData.icon_url or gameData.rbxThumb
        local gStatus = gameData.status or gameData.Status or "Supported"

        if query == "" or string.find(string.lower(gName), query, 1, true) then
            shown = shown + 1
            local isCurrentGame = (gPlaceId and game.PlaceId == gPlaceId)

            local card = Instance.new("Frame")
            card.Name = "GameCard_" .. i
            card.LayoutOrder = isCurrentGame and 0 or i
            card.Parent = UI.GamesScroll
            card.BackgroundColor3 = THEME.Card
            card.BackgroundTransparency = GetCardTransparency(false)
            card.Size = UDim2.new(1, 0, 0, 48)
            card.ZIndex = 17

            local cardCorner = Instance.new("UICorner")
            cardCorner.CornerRadius = UDim.new(0, 3)
            cardCorner.Parent = card

            local cardStroke = Instance.new("UIStroke")
            cardStroke.Color = isCurrentGame and THEME.Success or THEME.Border
            cardStroke.Thickness = 1
            cardStroke.Transparency = isCurrentGame and 0.25 or 0
            cardStroke.Parent = card

            local iconWrap = Instance.new("Frame")
            iconWrap.Parent = card
            iconWrap.BackgroundColor3 = THEME.Elevated
            iconWrap.Position = UDim2.new(0, 8, 0.5, -16)
            iconWrap.Size = UDim2.new(0, 32, 0, 32)
            iconWrap.ZIndex = 18

            local iconWrapCorner = Instance.new("UICorner")
            iconWrapCorner.CornerRadius = UDim.new(0, 2)
            iconWrapCorner.Parent = iconWrap

            local fallbackGamepad = IconEngine.Create("games", iconWrap, 16, THEME.TextMuted, 19)
            fallbackGamepad.AnchorPoint = Vector2.new(0.5, 0.5)
            fallbackGamepad.Position = UDim2.new(0.5, 0, 0.5, 0)

            local iconImg = Instance.new("ImageLabel")
            iconImg.Parent = iconWrap
            iconImg.BackgroundTransparency = 1
            iconImg.Size = UDim2.new(1, 0, 1, 0)
            iconImg.ScaleType = Enum.ScaleType.Crop
            iconImg.ZIndex = 20

            local iconImgCorner = Instance.new("UICorner")
            iconImgCorner.CornerRadius = UDim.new(0, 2)
            iconImgCorner.Parent = iconImg

            Assets.LoadGameIconToLabel(iconImg, fallbackGamepad, gPlaceId, gIconUrl)

            local title = Instance.new("TextLabel")
            title.Parent = card
            title.BackgroundTransparency = 1
            title.Position = UDim2.new(0, 48, 0, 7)
            title.Size = UDim2.new(1, -148, 0, 17)
            title.Font = Enum.Font.GothamBold
            title.Text = gName
            title.TextColor3 = THEME.TextPrimary
            title.TextSize = 12
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.TextTruncate = Enum.TextTruncate.AtEnd
            title.ZIndex = 18

            local placeMeta = Instance.new("TextLabel")
            placeMeta.Parent = card
            placeMeta.BackgroundTransparency = 1
            placeMeta.Position = UDim2.new(0, 48, 0, 25)
            placeMeta.Size = UDim2.new(1, -148, 0, 14)
            placeMeta.Font = Enum.Font.Code
            placeMeta.Text = gPlaceId and ("ID: " .. tostring(gPlaceId)) or "ROBLOX EXPERIENCE"
            placeMeta.TextColor3 = THEME.TextMuted
            placeMeta.TextSize = 10
            placeMeta.TextXAlignment = Enum.TextXAlignment.Left
            placeMeta.ZIndex = 18

            local statusPill = Instance.new("TextLabel")
            statusPill.Parent = card
            statusPill.BackgroundColor3 = THEME.Elevated
            statusPill.AnchorPoint = Vector2.new(1, 0.5)
            statusPill.Position = UDim2.new(1, -10, 0.5, 0)
            statusPill.Size = UDim2.new(0, 86, 0, 20)
            statusPill.Font = Enum.Font.Code
            statusPill.Text = isCurrentGame and "CURRENT" or string.upper(gStatus)
            statusPill.TextColor3 = isCurrentGame and THEME.Success or THEME.TextSecondary
            statusPill.TextSize = 9
            statusPill.ZIndex = 18

            local statusCorner = Instance.new("UICorner")
            statusCorner.CornerRadius = UDim.new(0, 2)
            statusCorner.Parent = statusPill

            local statusStroke = Instance.new("UIStroke")
            statusStroke.Color = isCurrentGame and THEME.Success or THEME.Border
            statusStroke.Thickness = 1
            statusStroke.Transparency = isCurrentGame and 0.45 or 0
            statusStroke.Parent = statusPill
        end
    end

    if apiLoaded and shown == 0 then
        UI.GamesStatusLabel.Text = 'NO MATCH: "' .. (filterQuery or "") .. '"'
        UI.GamesStatusLabel.TextColor3 = THEME.TextMuted
        UI.GamesStatusLabel.Visible = true
    elseif apiLoaded then
        UI.GamesStatusLabel.Visible = false
    end
end

local function LoadGamesFromAPI(forceRefresh)
    if apiLoading or (apiLoaded and not forceRefresh) then return end
    apiLoading = true

    UI.GamesStatusLabel.Text = "LOADING SUPPORTED GAMES..."
    UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary
    UI.GamesStatusLabel.Visible = true

    task.spawn(function()
        local rawJson = Assets.FetchAsync(Assets.API_GAMES_URL)
        if not rawJson then
            UI.GamesStatusLabel.Text = "FAILED TO LOAD API."
            UI.GamesStatusLabel.TextColor3 = THEME.Danger
            apiLoading = false
            return
        end

        local ok, data = pcall(function()
            return HttpService:JSONDecode(rawJson)
        end)

        if not ok or type(data) ~= "table" then
            UI.GamesStatusLabel.Text = "INVALID API FORMAT."
            UI.GamesStatusLabel.TextColor3 = THEME.Danger
            apiLoading = false
            return
        end

        local list = data.games or data.data or data
        if type(list) ~= "table" or #list == 0 then
            UI.GamesStatusLabel.Text = "NO SUPPORTED GAMES FOUND."
            UI.GamesStatusLabel.TextColor3 = THEME.TextMuted
            apiLoading = false
            return
        end

        cachedGamesList = list
        apiLoaded = true
        apiLoading = false
        UI.GamesSub.Text = "YANZHUB API DIRECTORY — " .. tostring(#list) .. " GAMES"
        RenderGameCards(UI.SearchInput.Text)
    end)
end

UI.RefreshBtn.MouseButton1Click:Connect(function()
    TweenService:Create(UI.RefreshIcon, TWEEN_SMOOTH, {Rotation = UI.RefreshIcon.Rotation + 360}):Play()
    LoadGamesFromAPI(true)
    ShowNotification("Refreshing supported games list...", "Directory")
end)

ToggleGamesPanel = function(forceState)
    local nextState = (forceState ~= nil) and forceState or (not isGamesPanelOpen)
    if nextState == isGamesPanelOpen then return end
    isGamesPanelOpen = nextState

    if isGamesPanelOpen then
        UI.PageScroll.Visible = false
        UI.GamesPanel.Visible = true
        UI.ActiveTabHeaderLabel.Text = "Supported Games"
        SetSidebarSelection("Supported Games")
        LoadGamesFromAPI(false)
        TweenService:Create(UI.GamesPanel, TWEEN_SMOOTH, {
            Position = UDim2.new(0, SIDEBAR_WIDTH, 0, HEADER_HEIGHT)
        }):Play()
    else
        UI.PageScroll.Visible = true
        local slideOut = TweenService:Create(UI.GamesPanel, TWEEN_SMOOTH, {
            Position = UDim2.new(1, 16, 0, HEADER_HEIGHT)
        })
        slideOut:Play()
        slideOut.Completed:Connect(function()
            if not isGamesPanelOpen then
                UI.GamesPanel.Visible = false
            end
        end)
    end
end

navGamesItem.Button.MouseButton1Click:Connect(function()
    ToggleGamesPanel(true)
end)

TrackConnection(UI.SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
    if isGamesPanelOpen then
        RenderGameCards(UI.SearchInput.Text)
    else
        RenderCurrentPage(UI.SearchInput.Text)
    end
end))

do
    -- -------------------------------------------------------------
    -- [ SMOOTH DRAGGING & BOTTOM-RIGHT RESIZE SYSTEM ]
    -- -------------------------------------------------------------
    local isDragging = false
    local dragStartMouse = Vector2.new()
    local dragStartFramePos = UDim2.new()

    local isResizing = false
    local resizeStartMouse = Vector2.new()
    local resizeStartSize = Vector2.new(DEFAULT_WIDTH, DEFAULT_HEIGHT)
    local resizeStartPos = UDim2.new(0.5, 0, 0.5, 0)
    local resizeMoved = false
    local lastResizeClickTime = 0

    UI.ResizeHandle = Instance.new("TextButton")
    UI.ResizeHandle.Name = "ResizeHandle"
    UI.ResizeHandle.Parent = UI.MainFrame
    UI.ResizeHandle.BackgroundColor3 = THEME.CardHover
    UI.ResizeHandle.BackgroundTransparency = 1
    UI.ResizeHandle.AnchorPoint = Vector2.new(1, 1)
    UI.ResizeHandle.Position = UDim2.new(1, -3, 1, -3)
    UI.ResizeHandle.Size = UDim2.new(0, 18, 0, 18)
    UI.ResizeHandle.Text = ""
    UI.ResizeHandle.AutoButtonColor = false
    UI.ResizeHandle.ZIndex = 30

    local ResizeHandleCorner = Instance.new("UICorner")
    ResizeHandleCorner.CornerRadius = UDim.new(0, 2)
    ResizeHandleCorner.Parent = UI.ResizeHandle

    UI.ResizeGripIcon = IconEngine.Create("resize_grip", UI.ResizeHandle, 11, THEME.TextMuted, 31)
    UI.ResizeGripIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    UI.ResizeGripIcon.Position = UDim2.new(0.5, 1, 0.5, 1)

    UI.ResizeSizePill = Instance.new("TextLabel")
    UI.ResizeSizePill.Name = "ResizeSizePill"
    UI.ResizeSizePill.Parent = UI.MainFrame
    UI.ResizeSizePill.BackgroundColor3 = THEME.Void
    UI.ResizeSizePill.BackgroundTransparency = 1
    UI.ResizeSizePill.AnchorPoint = Vector2.new(1, 1)
    UI.ResizeSizePill.Position = UDim2.new(1, -10, 1, -(STATUSBAR_HEIGHT + 6))
    UI.ResizeSizePill.Size = UDim2.new(0, 78, 0, 20)
    UI.ResizeSizePill.Font = Enum.Font.Code
    UI.ResizeSizePill.Text = tostring(DEFAULT_WIDTH) .. "x" .. tostring(DEFAULT_HEIGHT)
    UI.ResizeSizePill.TextColor3 = THEME.TextPrimary
    UI.ResizeSizePill.TextSize = 10
    UI.ResizeSizePill.TextTransparency = 1
    UI.ResizeSizePill.Visible = false
    UI.ResizeSizePill.ZIndex = 30

    local ResizePillCorner = Instance.new("UICorner")
    ResizePillCorner.CornerRadius = UDim.new(0, 2)
    ResizePillCorner.Parent = UI.ResizeSizePill

    UI.ResizePillStroke = Instance.new("UIStroke")
    UI.ResizePillStroke.Color = THEME.BorderBright
    UI.ResizePillStroke.Thickness = 1
    UI.ResizePillStroke.Transparency = 1
    UI.ResizePillStroke.Parent = UI.ResizeSizePill

    UI.ResizeHandle.MouseEnter:Connect(function()
        TweenService:Create(UI.ResizeHandle, TWEEN_FAST, {
            BackgroundColor3 = THEME.CardHover,
            BackgroundTransparency = 0.35
        }):Play()
        IconEngine.SetColor(UI.ResizeGripIcon, THEME.Accent, true)
    end)

    UI.ResizeHandle.MouseLeave:Connect(function()
        if not isResizing then
            TweenService:Create(UI.ResizeHandle, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
            IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, true)
        end
    end)

    local function BeginResize(input)
        if isWindowMaximized or isDragging then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isResizing = true
            resizeMoved = false
            resizeStartMouse = Vector2.new(input.Position.X, input.Position.Y)
            resizeStartSize = Vector2.new(UI.MainFrame.Size.X.Offset, UI.MainFrame.Size.Y.Offset)
            resizeStartPos = UI.MainFrame.Position

            TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
            TweenService:Create(UI.ResizeHandle, TWEEN_FAST, {
                BackgroundColor3 = THEME.CardHover,
                BackgroundTransparency = 0.15
            }):Play()
            IconEngine.SetColor(UI.ResizeGripIcon, THEME.Accent, true)

            UI.ResizeSizePill.Text = tostring(math.floor(resizeStartSize.X + 0.5)) .. "x" .. tostring(math.floor(resizeStartSize.Y + 0.5))
            UI.ResizeSizePill.Visible = true
            TweenService:Create(UI.ResizeSizePill, TWEEN_FAST, {BackgroundTransparency = 0.08, TextTransparency = 0}):Play()
            TweenService:Create(UI.ResizePillStroke, TWEEN_FAST, {Transparency = 0.2}):Play()
        end
    end

    TrackConnection(UI.ResizeHandle.InputBegan:Connect(BeginResize))

    local dragPending = false

    local function BeginDrag(input)
        if isWindowMaximized or isResizing then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragPending = true
            isDragging = false
            dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
            dragStartFramePos = UI.MainFrame.Position
        end
    end

    TrackConnection(UI.TopBar.InputBegan:Connect(BeginDrag))
    TrackConnection(UI.BrandHeader.InputBegan:Connect(BeginDrag))

    TrackConnection(UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if isResizing then
            local currentMouse = Vector2.new(input.Position.X, input.Position.Y)
            local delta = currentMouse - resizeStartMouse
            if delta.Magnitude >= 3 then
                resizeMoved = true
            end

            local currentScale = math.max(UI.UIScale.Scale, 0.01)
            local viewport = GetViewportSize()
            local maxW = math.max(math.floor((viewport.X - 24) / currentScale), MIN_WINDOW_WIDTH)
            local maxH = math.max(math.floor((viewport.Y - 28) / currentScale), MIN_WINDOW_HEIGHT)

            local newW = math.clamp(math.floor(resizeStartSize.X + (delta.X / currentScale) + 0.5), MIN_WINDOW_WIDTH, maxW)
            local newH = math.clamp(math.floor(resizeStartSize.Y + (delta.Y / currentScale) + 0.5), MIN_WINDOW_HEIGHT, maxH)

            local appliedDx = newW - resizeStartSize.X
            local appliedDy = newH - resizeStartSize.Y

            savedWindowSize = UDim2.new(0, newW, 0, newH)
            savedWindowPos = UDim2.new(
                resizeStartPos.X.Scale,
                resizeStartPos.X.Offset + (appliedDx * 0.5),
                resizeStartPos.Y.Scale,
                resizeStartPos.Y.Offset + (appliedDy * 0.5)
            )

            if isGuiVisible then
                UI.MainFrame.Size = savedWindowSize
                UI.MainFrame.Position = savedWindowPos
                UI.ResizeSizePill.Text = tostring(newW) .. "x" .. tostring(newH)
                UpdateResponsiveTopBar()
            end
        elseif isDragging or dragPending then
            local currentMouse = Vector2.new(input.Position.X, input.Position.Y)
            local delta = currentMouse - dragStartMouse

            if dragPending then
                if UserInputService:GetFocusedTextBox() then
                    dragPending = false
                    return
                end
                if delta.Magnitude < 4 then
                    return
                end
                dragPending = false
                isDragging = true
                TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
            end

            local currentScale = math.max(UI.UIScale.Scale, 0.01)

            if isGuiVisible then
                savedWindowPos = UDim2.new(
                    dragStartFramePos.X.Scale,
                    dragStartFramePos.X.Offset + (delta.X / currentScale),
                    dragStartFramePos.Y.Scale,
                    dragStartFramePos.Y.Offset + (delta.Y / currentScale)
                )
                UI.MainFrame.Position = savedWindowPos
            end
        end
    end))

    TrackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if isResizing then
            isResizing = false
            TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
            TweenService:Create(UI.ResizeHandle, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
            IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, true)

            local fadePill = TweenService:Create(UI.ResizeSizePill, TWEEN_FAST, {BackgroundTransparency = 1, TextTransparency = 1})
            TweenService:Create(UI.ResizePillStroke, TWEEN_FAST, {Transparency = 1}):Play()
            fadePill:Play()
            fadePill.Completed:Connect(function()
                if not isResizing then
                    UI.ResizeSizePill.Visible = false
                end
            end)

            if not resizeMoved then
                local now = os.clock()
                if (now - lastResizeClickTime) <= 0.35 then
                    lastResizeClickTime = 0
                    savedWindowSize = DEFAULT_SIZE
                    savedWindowPos = UDim2.new(0.5, 0, 0.5, 0)
                    TweenService:Create(UI.MainFrame, TWEEN_SMOOTH, {
                        Size = savedWindowSize,
                        Position = savedWindowPos
                    }):Play()
                    UpdateAutoScaler()
                    ShowNotification("Window size reset to " .. tostring(DEFAULT_WIDTH) .. " × " .. tostring(DEFAULT_HEIGHT) .. ".", "Display")
                else
                    lastResizeClickTime = now
                end
            end
        elseif isDragging or dragPending then
            dragPending = false
            if isDragging then
                isDragging = false
                TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
            end
        end
    end))
end

-- -------------------------------------------------------------
-- [ 3D UI-ONLY WINTER ENGINE: 4 SEPARATE LAYERED 3D SYSTEMS ]
-- -------------------------------------------------------------
Winter3D = (function()
    local CAM_Z = 18
    local CAM_FOV = 42
    local TAN_HALF_FOV = math.tan(math.rad(CAM_FOV * 0.5))
    local SNOWMAN_Z = 2.05
    local SNOWMAN_SCALE = 0.66
    local CRYSTAL_FLAKE_COUNT = 18
    local POWDER_FLAKE_COUNT = 28

    local function createLayerViewport(name, zIndex)
        local vp = Instance.new("ViewportFrame")
        vp.Name = name
        vp.Parent = UI.MainFrame
        vp.BackgroundTransparency = 1
        vp.BorderSizePixel = 0
        vp.Position = UDim2.new(0, 0, 0, 0)
        vp.Size = UDim2.new(1, 0, 1, 0)
        vp.Active = false
        vp.Selectable = false
        vp.ClipsDescendants = true
        vp.Visible = false
        vp.ZIndex = zIndex
        vp.Ambient = Color3.fromRGB(190, 212, 238)
        vp.LightColor = Color3.fromRGB(255, 255, 255)
        vp.LightDirection = Vector3.new(-0.45, -1, -0.78)

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, WINDOW_RADIUS)
        corner.Parent = vp

        local cam = Instance.new("Camera")
        cam.Name = name .. "_Camera"
        cam.FieldOfView = CAM_FOV
        cam.CFrame = CFrame.new(0, 0, CAM_Z)
        cam.Parent = vp
        vp.CurrentCamera = cam

        return vp
    end

    local snowBankViewport = createLayerViewport("WinterSnowBank3D", 3)
    local snowmanViewport = createLayerViewport("WinterSnowman3D", 21)
    local snowflakesViewport = createLayerViewport("WinterSnowflakes3D", 22)
    local snowBorderViewport = createLayerViewport("WinterSnowBorder3D", 24)

    local allViewports = {snowBankViewport, snowmanViewport, snowflakesViewport, snowBorderViewport}

    local snowBankModel = Instance.new("Model")
    snowBankModel.Name = "SnowBank3D"
    snowBankModel.Parent = snowBankViewport

    local snowmanModel = Instance.new("Model")
    snowmanModel.Name = "AnimatedSnowman3D"
    snowmanModel.Parent = snowmanViewport

    local snowModel = Instance.new("Model")
    snowModel.Name = "Snowflakes3D"
    snowModel.Parent = snowflakesViewport

    local function makePart(parent, name, shape, size, color, material, transparency)
        local p = Instance.new("Part")
        p.Name = name
        p.Shape = shape or Enum.PartType.Ball
        p.Size = size
        p.Color = color
        p.Material = material or Enum.Material.SmoothPlastic
        p.Transparency = transparency or 0
        p.Anchored = true
        p.CanCollide = false
        p.CastShadow = false
        p.TopSurface = Enum.SurfaceType.Smooth
        p.BottomSurface = Enum.SurfaceType.Smooth
        p.Parent = parent
        return p
    end

    local function makeEllipsoid(parent, name, size, color, material, transparency)
        local p = makePart(parent, name, Enum.PartType.Block, size, color, material, transparency)
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Sphere
        mesh.Scale = Vector3.new(1, 1, 1)
        mesh.Parent = p
        return p
    end

    -- [ 1. SCULPTED 3D BOTTOM SNOW BANK ]
    local backDriftDefs = {
        {normX = -0.96, widthFrac = 0.42, height = 2.25, depth = 2.6, yLift = 0.34, z = 0.95},
        {normX = -0.64, widthFrac = 0.40, height = 1.90, depth = 2.4, yLift = 0.22, z = 0.85},
        {normX = -0.32, widthFrac = 0.42, height = 1.72, depth = 2.3, yLift = 0.14, z = 0.90},
        {normX =  0.00, widthFrac = 0.44, height = 1.84, depth = 2.5, yLift = 0.18, z = 0.82},
        {normX =  0.34, widthFrac = 0.42, height = 1.96, depth = 2.4, yLift = 0.22, z = 0.88},
        {normX =  0.66, widthFrac = 0.42, height = 2.30, depth = 2.7, yLift = 0.36, z = 0.92},
        {normX =  0.96, widthFrac = 0.44, height = 2.55, depth = 2.8, yLift = 0.44, z = 0.96},
    }

    local frontDriftDefs = {
        {normX = -0.98, widthFrac = 0.36, height = 1.80, depth = 2.3, yLift = 0.20, z = 2.48},
        {normX = -0.72, widthFrac = 0.36, height = 1.58, depth = 2.2, yLift = 0.10, z = 2.54},
        {normX = -0.44, widthFrac = 0.38, height = 1.38, depth = 2.1, yLift = 0.04, z = 2.50},
        {normX = -0.14, widthFrac = 0.40, height = 1.32, depth = 2.1, yLift = 0.00, z = 2.56},
        {normX =  0.16, widthFrac = 0.38, height = 1.46, depth = 2.2, yLift = 0.06, z = 2.52},
        {normX =  0.46, widthFrac = 0.38, height = 1.64, depth = 2.2, yLift = 0.14, z = 2.48},
        {normX =  0.76, widthFrac = 0.40, height = 1.98, depth = 2.5, yLift = 0.26, z = 2.38},
        {normX =  1.00, widthFrac = 0.38, height = 2.14, depth = 2.6, yLift = 0.32, z = 2.44},
    }

    local backDriftParts = {}
    for idx, def in ipairs(backDriftDefs) do
        local p = makeEllipsoid(snowBankModel, "SnowDriftBack_" .. idx, Vector3.new(4, def.height, def.depth), Color3.fromRGB(190, 214, 240), Enum.Material.SmoothPlastic, 0)
        table.insert(backDriftParts, {part = p, def = def})
    end

    local frontDriftParts = {}
    for idx, def in ipairs(frontDriftDefs) do
        local p = makeEllipsoid(snowBankModel, "SnowDriftFront_" .. idx, Vector3.new(4, def.height, def.depth), Color3.fromRGB(242, 248, 255), Enum.Material.SmoothPlastic, 0)
        table.insert(frontDriftParts, {part = p, def = def})
    end

    local sparkleDefs = {
        {normX = -0.84, yOff = 0.74, phase = 0.3, speed = 2.6},
        {normX = -0.58, yOff = 0.58, phase = 1.7, speed = 3.1},
        {normX = -0.26, yOff = 0.50, phase = 2.9, speed = 2.3},
        {normX =  0.06, yOff = 0.52, phase = 4.1, speed = 2.9},
        {normX =  0.38, yOff = 0.64, phase = 5.2, speed = 3.4},
        {normX =  0.64, yOff = 0.80, phase = 0.9, speed = 2.7},
        {normX =  0.90, yOff = 0.94, phase = 2.1, speed = 3.0},
    }
    local bankSparkles = {}
    for idx, sd in ipairs(sparkleDefs) do
        local sp = makePart(snowBankModel, "BankSparkle_" .. idx, Enum.PartType.Ball, Vector3.new(0.08, 0.08, 0.08), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, 0.2)
        table.insert(bankSparkles, {part = sp, def = sd})
    end

    -- [ 2. ANIMATED 3D SNOWMAN ]
    local S = SNOWMAN_SCALE
    local snowParts = {}

    local function makeSnowBall(name, size)
        local p = makeEllipsoid(snowmanModel, name, size * S, Color3.fromRGB(244, 248, 255), Enum.Material.SmoothPlastic, 0)
        table.insert(snowParts, p)
        return p
    end

    local snowMound = makeSnowBall("SnowMound", Vector3.new(2.35, 0.52, 2.15))
    local lowerBody = makeSnowBall("LowerBody", Vector3.new(2.08, 1.84, 2.08))
    local midBody = makeSnowBall("MidBody", Vector3.new(1.54, 1.40, 1.54))
    local headBall = makeSnowBall("Head", Vector3.new(1.14, 1.06, 1.14))

    local coalColor = Color3.fromRGB(24, 24, 30)
    local buttons = {
        {part = makePart(snowmanModel, "BtnTop", Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.14) * S, coalColor), offset = CFrame.new(0, 0.24 * S, 0.72 * S)},
        {part = makePart(snowmanModel, "BtnMid", Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.14) * S, coalColor), offset = CFrame.new(0, 0.0 * S, 0.75 * S)},
        {part = makePart(snowmanModel, "BtnBot", Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.14) * S, coalColor), offset = CFrame.new(0, -0.24 * S, 0.71 * S)},
    }

    local scarfColor = Color3.fromRGB(214, 46, 58)
    local scarfStripeColor = Color3.fromRGB(246, 246, 248)
    local scarfCollar = makePart(snowmanModel, "ScarfCollar", Enum.PartType.Cylinder, Vector3.new(0.24, 1.16, 1.16) * S, scarfColor)
    local scarfTailTop = makeEllipsoid(snowmanModel, "ScarfTailTop", Vector3.new(0.28, 0.50, 0.16) * S, scarfColor)
    local scarfTailTip = makeEllipsoid(snowmanModel, "ScarfTailTip", Vector3.new(0.26, 0.16, 0.17) * S, scarfStripeColor)

    local glintColor = Color3.fromRGB(255, 255, 255)
    local cheekColor = Color3.fromRGB(246, 152, 166)
    local carrotColor = Color3.fromRGB(246, 128, 32)

    local faceParts = {
        {part = makePart(snowmanModel, "EyeL", Enum.PartType.Ball, Vector3.new(0.14, 0.15, 0.14) * S, coalColor), offset = CFrame.new(-0.22 * S, 0.15 * S, 0.50 * S)},
        {part = makePart(snowmanModel, "EyeR", Enum.PartType.Ball, Vector3.new(0.14, 0.15, 0.14) * S, coalColor), offset = CFrame.new(0.22 * S, 0.15 * S, 0.50 * S)},
        {part = makePart(snowmanModel, "GlintL", Enum.PartType.Ball, Vector3.new(0.05, 0.05, 0.05) * S, glintColor, Enum.Material.Neon), offset = CFrame.new(-0.19 * S, 0.18 * S, 0.555 * S)},
        {part = makePart(snowmanModel, "GlintR", Enum.PartType.Ball, Vector3.new(0.05, 0.05, 0.05) * S, glintColor, Enum.Material.Neon), offset = CFrame.new(0.25 * S, 0.18 * S, 0.555 * S)},
        {part = makeEllipsoid(snowmanModel, "CheekL", Vector3.new(0.16, 0.10, 0.09) * S, cheekColor), offset = CFrame.new(-0.34 * S, 0.02 * S, 0.44 * S)},
        {part = makeEllipsoid(snowmanModel, "CheekR", Vector3.new(0.16, 0.10, 0.09) * S, cheekColor), offset = CFrame.new(0.34 * S, 0.02 * S, 0.44 * S)},
        {part = makeEllipsoid(snowmanModel, "Carrot1", Vector3.new(0.19, 0.19, 0.24) * S, carrotColor), offset = CFrame.new(0, 0.02 * S, 0.56 * S)},
        {part = makeEllipsoid(snowmanModel, "Carrot2", Vector3.new(0.15, 0.15, 0.22) * S, carrotColor), offset = CFrame.new(0, 0.01 * S, 0.68 * S)},
        {part = makeEllipsoid(snowmanModel, "Carrot3", Vector3.new(0.11, 0.11, 0.20) * S, carrotColor), offset = CFrame.new(0, 0.00 * S, 0.79 * S)},
        {part = makeEllipsoid(snowmanModel, "Carrot4", Vector3.new(0.07, 0.07, 0.16) * S, carrotColor), offset = CFrame.new(0, -0.01 * S, 0.88 * S)},
    }

    local smileOffsets = {
        Vector3.new(-0.24, -0.11, 0.49),
        Vector3.new(-0.12, -0.18, 0.53),
        Vector3.new(0.00, -0.20, 0.545),
        Vector3.new(0.12, -0.18, 0.53),
        Vector3.new(0.24, -0.11, 0.49),
    }
    for idx, vec in ipairs(smileOffsets) do
        table.insert(faceParts, {
            part = makePart(snowmanModel, "Smile_" .. idx, Enum.PartType.Ball, Vector3.new(0.075, 0.075, 0.075) * S, coalColor),
            offset = CFrame.new(vec * S),
        })
    end

    local hatDark = Color3.fromRGB(28, 28, 35)
    local hatTilt = CFrame.new(0, 0.48 * S, 0) * CFrame.Angles(math.rad(-6), 0, math.rad(7))
    local hatParts = {
        {part = makePart(snowmanModel, "HatBrim", Enum.PartType.Cylinder, Vector3.new(0.10, 1.38, 1.38) * S, hatDark), offset = hatTilt * CFrame.new(0, 0.04 * S, 0) * CFrame.Angles(0, 0, math.rad(90))},
        {part = makePart(snowmanModel, "HatBand", Enum.PartType.Cylinder, Vector3.new(0.16, 0.96, 0.96) * S, scarfColor), offset = hatTilt * CFrame.new(0, 0.16 * S, 0) * CFrame.Angles(0, 0, math.rad(90))},
        {part = makePart(snowmanModel, "HatCrown", Enum.PartType.Cylinder, Vector3.new(0.72, 0.90, 0.90) * S, hatDark), offset = hatTilt * CFrame.new(0, 0.50 * S, 0) * CFrame.Angles(0, 0, math.rad(90))},
    }

    local woodColor = Color3.fromRGB(122, 80, 48)
    local leftArmMain = makePart(snowmanModel, "LeftArm", Enum.PartType.Cylinder, Vector3.new(1.12, 0.10, 0.10) * S, woodColor)
    local leftTwigA = makePart(snowmanModel, "LeftTwigA", Enum.PartType.Cylinder, Vector3.new(0.32, 0.06, 0.06) * S, woodColor)
    local leftTwigB = makePart(snowmanModel, "LeftTwigB", Enum.PartType.Cylinder, Vector3.new(0.28, 0.06, 0.06) * S, woodColor)

    local rightArmMain = makePart(snowmanModel, "RightArm", Enum.PartType.Cylinder, Vector3.new(1.16, 0.10, 0.10) * S, woodColor)
    local rightTwigA = makePart(snowmanModel, "RightTwigA", Enum.PartType.Cylinder, Vector3.new(0.32, 0.06, 0.06) * S, woodColor)
    local rightTwigB = makePart(snowmanModel, "RightTwigB", Enum.PartType.Cylinder, Vector3.new(0.28, 0.06, 0.06) * S, woodColor)

    -- [ 3. TRUE 3D 6-POINTED STAR SNOWFLAKES ]
    local rng = Random.new(202612)
    local crystalFlakes = {}
    local powderFlakes = {}

    local flakeColorsDark = {
        Color3.fromRGB(255, 255, 255),
        Color3.fromRGB(224, 242, 255),
        Color3.fromRGB(194, 228, 255),
    }
    local flakeColorsLight = {
        Color3.fromRGB(108, 176, 240),
        Color3.fromRGB(134, 196, 248),
        Color3.fromRGB(82, 154, 226),
    }

    local function create3DCrystalSnowflake(index, radius, color, alpha)
        local parts = {}
        local armThickness = radius * 0.145
        local branchLen = radius * 0.44
        local branchThickness = armThickness * 0.82
        local branchDist = radius * 0.54

        for axisIdx = 0, 2 do
            local arm = makePart(
                snowModel,
                "CrystalArm_" .. index .. "_" .. axisIdx,
                Enum.PartType.Cylinder,
                Vector3.new(radius * 2, armThickness, armThickness),
                color,
                Enum.Material.SmoothPlastic,
                alpha
            )
            table.insert(parts, {
                part = arm,
                offset = CFrame.Angles(0, 0, math.rad(axisIdx * 60)),
                isCore = false,
            })
        end

        for tipIdx = 0, 5 do
            local armAngle = math.rad(tipIdx * 60)
            local jointCF = CFrame.Angles(0, 0, armAngle) * CFrame.new(branchDist, 0, 0)

            local brL = makePart(
                snowModel,
                "CrystalBrL_" .. index .. "_" .. tipIdx,
                Enum.PartType.Cylinder,
                Vector3.new(branchLen, branchThickness, branchThickness),
                color,
                Enum.Material.SmoothPlastic,
                alpha
            )
            table.insert(parts, {
                part = brL,
                offset = jointCF * CFrame.Angles(0, 0, math.rad(48)) * CFrame.new(branchLen * 0.44, 0, 0),
                isCore = false,
            })

            local brR = makePart(
                snowModel,
                "CrystalBrR_" .. index .. "_" .. tipIdx,
                Enum.PartType.Cylinder,
                Vector3.new(branchLen, branchThickness, branchThickness),
                color,
                Enum.Material.SmoothPlastic,
                alpha
            )
            table.insert(parts, {
                part = brR,
                offset = jointCF * CFrame.Angles(0, 0, math.rad(-48)) * CFrame.new(branchLen * 0.44, 0, 0),
                isCore = false,
            })
        end

        local depthSpike = makePart(
            snowModel,
            "CrystalDepth_" .. index,
            Enum.PartType.Cylinder,
            Vector3.new(radius * 0.68, armThickness * 1.05, armThickness * 1.05),
            color,
            Enum.Material.SmoothPlastic,
            alpha
        )
        table.insert(parts, {
            part = depthSpike,
            offset = CFrame.Angles(0, math.rad(90), 0),
            isCore = false,
        })

        local core = makePart(
            snowModel,
            "CrystalCore_" .. index,
            Enum.PartType.Ball,
            Vector3.new(radius * 0.36, radius * 0.36, radius * 0.36),
            color,
            Enum.Material.Neon,
            math.max(alpha - 0.08, 0)
        )
        table.insert(parts, {
            part = core,
            offset = CFrame.new(),
            isCore = true,
        })

        return parts
    end

    for i = 1, CRYSTAL_FLAKE_COUNT do
        local zDepth = rng:NextNumber(-3.2, 4.4)
        local radius = rng:NextNumber(0.24, 0.40)
        local colorIdx = rng:NextInteger(1, 3)
        local alpha = rng:NextNumber(0.04, 0.22)

        crystalFlakes[i] = {
            parts = create3DCrystalSnowflake(i, radius, flakeColorsDark[colorIdx], alpha),
            colorIndex = colorIdx,
            z = zDepth,
            normX = rng:NextNumber(-1.05, 1.05),
            normY = rng:NextNumber(-1.10, 1.18),
            fallSpeed = rng:NextNumber(0.11, 0.24) * (1 + (zDepth + 4) * 0.045),
            driftSpeed = rng:NextNumber(-0.035, 0.045),
            swayAmp = rng:NextNumber(0.035, 0.095),
            swayFreq = rng:NextNumber(0.75, 1.65),
            phase = rng:NextNumber(0, math.pi * 2),
            rotX = rng:NextNumber(0, math.pi * 2),
            rotY = rng:NextNumber(0, math.pi * 2),
            rotZ = rng:NextNumber(0, math.pi * 2),
            rotSpeedX = rng:NextNumber(-1.35, 1.35),
            rotSpeedY = rng:NextNumber(-1.55, 1.55),
            rotSpeedZ = rng:NextNumber(-1.15, 1.15),
        }
    end

    for i = 1, POWDER_FLAKE_COUNT do
        local zDepth = rng:NextNumber(-4.8, 4.8)
        local sizeVal = rng:NextNumber(0.075, 0.16)
        local colorIdx = rng:NextInteger(1, 3)
        local p = makePart(
            snowModel,
            "PowderSnow3D_" .. i,
            Enum.PartType.Ball,
            Vector3.new(sizeVal, sizeVal, sizeVal),
            flakeColorsDark[colorIdx],
            Enum.Material.SmoothPlastic,
            rng:NextNumber(0.08, 0.34)
        )

        powderFlakes[i] = {
            part = p,
            colorIndex = colorIdx,
            z = zDepth,
            normX = rng:NextNumber(-1.08, 1.08),
            normY = rng:NextNumber(-1.12, 1.18),
            fallSpeed = rng:NextNumber(0.14, 0.30) * (1 + (zDepth + 5) * 0.04),
            driftSpeed = rng:NextNumber(-0.04, 0.05),
            swayAmp = rng:NextNumber(0.03, 0.085),
            swayFreq = rng:NextNumber(0.95, 2.15),
            phase = rng:NextNumber(0, math.pi * 2),
        }
    end

    -- [ 4. 3D SNOW BORDER & ICICLES CLINGING TO GUI EDGES ]
    local snowBorder = (function()
        local BORDER_Z = 2.65
        local borderModel = Instance.new("Model")
        borderModel.Name = "SnowBorder3D"
        borderModel.Parent = snowBorderViewport

        local frontSnowParts = {}
        local backSnowParts = {}
        local icicleParts = {}
        local sparkleEntries = {}

        local function makeConeIcicle(name, size)
            local p = makePart(borderModel, name, Enum.PartType.Block, size, Color3.fromRGB(196, 232, 255), Enum.Material.Glass, 0.24)
            local mesh = Instance.new("SpecialMesh")
            mesh.MeshType = Enum.MeshType.Wedge
            mesh.Scale = Vector3.new(1, 1, 1)
            mesh.Parent = p
            return p
        end

        local topDefs = {
            {nx = -0.96, wf = 0.14, h = 0.56, d = 0.72, yIn = 0.04},
            {nx = -0.82, wf = 0.16, h = 0.44, d = 0.62, yIn = 0.03},
            {nx = -0.66, wf = 0.17, h = 0.50, d = 0.66, yIn = 0.04},
            {nx = -0.50, wf = 0.16, h = 0.38, d = 0.56, yIn = 0.02},
            {nx = -0.34, wf = 0.18, h = 0.48, d = 0.64, yIn = 0.04},
            {nx = -0.18, wf = 0.16, h = 0.42, d = 0.58, yIn = 0.03},
            {nx =  0.00, wf = 0.18, h = 0.52, d = 0.66, yIn = 0.04},
            {nx =  0.18, wf = 0.16, h = 0.40, d = 0.56, yIn = 0.02},
            {nx =  0.34, wf = 0.17, h = 0.46, d = 0.62, yIn = 0.03},
            {nx =  0.50, wf = 0.16, h = 0.36, d = 0.54, yIn = 0.02},
            {nx =  0.66, wf = 0.16, h = 0.42, d = 0.58, yIn = 0.03},
            {nx =  0.82, wf = 0.15, h = 0.38, d = 0.56, yIn = 0.02},
            {nx =  0.96, wf = 0.14, h = 0.52, d = 0.68, yIn = 0.04},
        }
        local topNodes = {}
        for i, d in ipairs(topDefs) do
            local backP = makeEllipsoid(borderModel, "BorderTopBack_" .. i, Vector3.new(1, d.h * 1.18, d.d), Color3.fromRGB(186, 214, 244), Enum.Material.SmoothPlastic, 0)
            local frontP = makeEllipsoid(borderModel, "BorderTopFront_" .. i, Vector3.new(1, d.h, d.d * 0.92), Color3.fromRGB(246, 250, 255), Enum.Material.SmoothPlastic, 0)
            table.insert(backSnowParts, backP)
            table.insert(frontSnowParts, frontP)
            table.insert(topNodes, {back = backP, front = frontP, def = d})
        end

        local icicleDefs = {
            {nx = -0.90, w = 0.10, len = 0.46, rotY =  18},
            {nx = -0.74, w = 0.08, len = 0.32, rotY = -22},
            {nx = -0.58, w = 0.11, len = 0.50, rotY =  10},
            {nx = -0.40, w = 0.08, len = 0.30, rotY = -14},
            {nx = -0.24, w = 0.10, len = 0.44, rotY =  24},
            {nx = -0.06, w = 0.09, len = 0.38, rotY = -18},
            {nx =  0.10, w = 0.10, len = 0.42, rotY =  15},
            {nx =  0.28, w = 0.08, len = 0.30, rotY = -20},
            {nx =  0.46, w = 0.09, len = 0.36, rotY =  12},
            {nx =  0.64, w = 0.08, len = 0.28, rotY = -15},
            {nx =  0.92, w = 0.09, len = 0.34, rotY =  20},
        }
        local icicleNodes = {}
        for i, d in ipairs(icicleDefs) do
            local ic = makeConeIcicle("BorderIcicle_" .. i, Vector3.new(d.w, d.len, d.w))
            table.insert(icicleParts, ic)
            table.insert(icicleNodes, {part = ic, def = d})
        end

        local bottomDefs = {
            {nx = -0.95, wf = 0.16, h = 0.50, d = 0.66, yIn = 0.04},
            {nx = -0.78, wf = 0.18, h = 0.38, d = 0.56, yIn = 0.02},
            {nx = -0.58, wf = 0.18, h = 0.44, d = 0.60, yIn = 0.03},
            {nx = -0.38, wf = 0.18, h = 0.34, d = 0.54, yIn = 0.02},
            {nx = -0.18, wf = 0.18, h = 0.40, d = 0.58, yIn = 0.03},
            {nx =  0.02, wf = 0.20, h = 0.36, d = 0.54, yIn = 0.02},
            {nx =  0.22, wf = 0.18, h = 0.44, d = 0.60, yIn = 0.03},
            {nx =  0.42, wf = 0.18, h = 0.36, d = 0.54, yIn = 0.02},
            {nx =  0.62, wf = 0.18, h = 0.42, d = 0.58, yIn = 0.03},
            {nx =  0.80, wf = 0.16, h = 0.36, d = 0.54, yIn = 0.02},
            {nx =  0.96, wf = 0.15, h = 0.48, d = 0.64, yIn = 0.04},
        }
        local bottomNodes = {}
        for i, d in ipairs(bottomDefs) do
            local backP = makeEllipsoid(borderModel, "BorderBotBack_" .. i, Vector3.new(1, d.h * 1.18, d.d), Color3.fromRGB(186, 214, 244), Enum.Material.SmoothPlastic, 0)
            local frontP = makeEllipsoid(borderModel, "BorderBotFront_" .. i, Vector3.new(1, d.h, d.d * 0.92), Color3.fromRGB(246, 250, 255), Enum.Material.SmoothPlastic, 0)
            table.insert(backSnowParts, backP)
            table.insert(frontSnowParts, frontP)
            table.insert(bottomNodes, {back = backP, front = frontP, def = d})
        end

        local sideDefs = {
            {ny =  0.80, hf = 0.24, w = 0.38, d = 0.56},
            {ny =  0.54, hf = 0.24, w = 0.28, d = 0.48},
            {ny =  0.26, hf = 0.26, w = 0.24, d = 0.44},
            {ny =  0.00, hf = 0.26, w = 0.26, d = 0.46},
            {ny = -0.26, hf = 0.26, w = 0.24, d = 0.44},
            {ny = -0.54, hf = 0.24, w = 0.30, d = 0.50},
            {ny = -0.80, hf = 0.24, w = 0.40, d = 0.58},
        }
        local sideNodes = {}
        for _, sideSign in ipairs({-1, 1}) do
            local tag = (sideSign < 0) and "L" or "R"
            for i, d in ipairs(sideDefs) do
                local backP = makeEllipsoid(borderModel, "BorderSide" .. tag .. "Back_" .. i, Vector3.new(d.w * 1.18, 1, d.d), Color3.fromRGB(186, 214, 244), Enum.Material.SmoothPlastic, 0)
                local frontP = makeEllipsoid(borderModel, "BorderSide" .. tag .. "Front_" .. i, Vector3.new(d.w, 1, d.d * 0.92), Color3.fromRGB(246, 250, 255), Enum.Material.SmoothPlastic, 0)
                table.insert(backSnowParts, backP)
                table.insert(frontSnowParts, frontP)
                table.insert(sideNodes, {back = backP, front = frontP, sign = sideSign, def = d})
            end
        end

        local cornerDefs = {
            {sx = -1, sy =  1, rx = 0.72, ry = 0.64},
            {sx =  1, sy =  1, rx = 0.68, ry = 0.60},
            {sx = -1, sy = -1, rx = 0.72, ry = 0.62},
            {sx =  1, sy = -1, rx = 0.66, ry = 0.58},
        }
        local cornerNodes = {}
        for i, d in ipairs(cornerDefs) do
            local backP = makeEllipsoid(borderModel, "BorderCornerBack_" .. i, Vector3.new(d.rx * 1.14, d.ry * 1.14, 0.78), Color3.fromRGB(186, 214, 244), Enum.Material.SmoothPlastic, 0)
            local frontP = makeEllipsoid(borderModel, "BorderCornerFront_" .. i, Vector3.new(d.rx, d.ry, 0.72), Color3.fromRGB(248, 252, 255), Enum.Material.SmoothPlastic, 0)
            table.insert(backSnowParts, backP)
            table.insert(frontSnowParts, frontP)
            table.insert(cornerNodes, {back = backP, front = frontP, def = d})
        end

        local spDefs = {
            {nx = -0.92, ny =  0.96, phase = 0.2, speed = 2.6},
            {nx = -0.54, ny =  0.97, phase = 1.4, speed = 3.1},
            {nx = -0.10, ny =  0.97, phase = 2.7, speed = 2.4},
            {nx =  0.36, ny =  0.97, phase = 4.0, speed = 2.9},
            {nx =  0.88, ny =  0.96, phase = 5.1, speed = 3.3},
            {nx = -0.98, ny =  0.34, phase = 0.8, speed = 2.7},
            {nx = -0.98, ny = -0.44, phase = 2.2, speed = 3.0},
            {nx =  0.98, ny =  0.26, phase = 3.6, speed = 2.5},
            {nx =  0.98, ny = -0.50, phase = 4.9, speed = 3.2},
            {nx = -0.68, ny = -0.97, phase = 1.1, speed = 2.8},
            {nx =  0.04, ny = -0.97, phase = 2.5, speed = 2.6},
            {nx =  0.72, ny = -0.97, phase = 3.9, speed = 3.1},
        }
        for i, sd in ipairs(spDefs) do
            local sp = makePart(borderModel, "BorderSparkle_" .. i, Enum.PartType.Ball, Vector3.new(0.085, 0.085, 0.085), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, 0.18)
            table.insert(sparkleEntries, {part = sp, def = sd})
        end

        local lastAspect = -1

        local function layout(aspect, force)
            if not force and math.abs(aspect - lastAspect) < 0.002 then
                return
            end
            lastAspect = aspect

            local halfH = (CAM_Z - BORDER_Z) * TAN_HALF_FOV
            local halfW = halfH * aspect

            for _, n in ipairs(topNodes) do
                local d = n.def
                local w = math.max(halfW * 2 * d.wf, 1.35)
                local x = d.nx * halfW
                local y = halfH - d.yIn
                n.back.Size = Vector3.new(w * 1.05, d.h * 1.20, d.d)
                n.back.CFrame = CFrame.new(x, y - 0.06, BORDER_Z - 0.16)
                n.front.Size = Vector3.new(w, d.h, d.d * 0.92)
                n.front.CFrame = CFrame.new(x, y, BORDER_Z)
            end

            for _, n in ipairs(icicleNodes) do
                local d = n.def
                local x = d.nx * halfW
                local y = halfH - 0.18 - (d.len * 0.45)
                n.part.Size = Vector3.new(d.w, d.len, d.w)
                n.part.CFrame = CFrame.new(x, y, BORDER_Z - 0.06) * CFrame.Angles(math.rad(180), math.rad(d.rotY), 0)
            end

            for _, n in ipairs(bottomNodes) do
                local d = n.def
                local w = math.max(halfW * 2 * d.wf, 1.35)
                local x = d.nx * halfW
                local y = -halfH + d.yIn
                n.back.Size = Vector3.new(w * 1.05, d.h * 1.20, d.d)
                n.back.CFrame = CFrame.new(x, y + 0.06, BORDER_Z - 0.16)
                n.front.Size = Vector3.new(w, d.h, d.d * 0.92)
                n.front.CFrame = CFrame.new(x, y, BORDER_Z)
            end

            for _, n in ipairs(sideNodes) do
                local d = n.def
                local h = math.max(halfH * 2 * d.hf, 1.35)
                local x = n.sign * halfW
                local y = d.ny * halfH
                n.back.Size = Vector3.new(d.w * 1.22, h * 1.05, d.d)
                n.back.CFrame = CFrame.new(x - n.sign * 0.05, y, BORDER_Z - 0.16)
                n.front.Size = Vector3.new(d.w, h, d.d * 0.92)
                n.front.CFrame = CFrame.new(x, y, BORDER_Z)
            end

            for _, n in ipairs(cornerNodes) do
                local d = n.def
                local x = d.sx * (halfW - 0.08)
                local y = d.sy * (halfH - 0.08)
                n.back.CFrame = CFrame.new(x - d.sx * 0.05, y - d.sy * 0.05, BORDER_Z - 0.12)
                n.front.CFrame = CFrame.new(x, y, BORDER_Z + 0.04)
            end
        end

        local function updateSparkles(t, aspect)
            local halfH = (CAM_Z - (BORDER_Z + 0.35)) * TAN_HALF_FOV
            local halfW = halfH * aspect
            for _, entry in ipairs(sparkleEntries) do
                local d = entry.def
                local twinkle = 0.5 + 0.5 * math.sin(t * d.speed + d.phase)
                entry.part.Transparency = 0.12 + (1 - twinkle) * 0.80
                entry.part.CFrame = CFrame.new(d.nx * halfW, d.ny * halfH, BORDER_Z + 0.35)
            end
        end

        local function updateTheme(isLight)
            local frontCol = isLight and Color3.fromRGB(218, 236, 254) or Color3.fromRGB(246, 250, 255)
            local backCol = isLight and Color3.fromRGB(154, 194, 236) or Color3.fromRGB(186, 214, 244)
            local iceCol = isLight and Color3.fromRGB(118, 184, 246) or Color3.fromRGB(196, 232, 255)
            local spCol = isLight and Color3.fromRGB(98, 174, 246) or Color3.fromRGB(255, 255, 255)

            for _, p in ipairs(frontSnowParts) do p.Color = frontCol end
            for _, p in ipairs(backSnowParts) do p.Color = backCol end
            for _, p in ipairs(icicleParts) do p.Color = iceCol end
            for _, entry in ipairs(sparkleEntries) do entry.part.Color = spCol end
        end

        return {
            Layout = layout,
            UpdateSparkles = updateSparkles,
            UpdateTheme = updateTheme,
            ResetCache = function() lastAspect = -1 end,
        }
    end)()

    local snowBankEnabled = false
    local snowfallEnabled = false
    local snowmanEnabled = false
    local snowBorderEnabled = false
    local renderConn = nil
    local elapsed = 0
    local lastBankAspect = -1

    local function getHalfBoundsAtZ(zVal, aspect)
        local halfH = (CAM_Z - zVal) * TAN_HALF_FOV
        local halfW = halfH * aspect
        return halfW, halfH
    end

    local function layoutSnowBank(aspect)
        if math.abs(aspect - lastBankAspect) < 0.002 then
            return
        end
        lastBankAspect = aspect

        for _, entry in ipairs(backDriftParts) do
            local def = entry.def
            local halfW, halfH = getHalfBoundsAtZ(def.z, aspect)
            local moundW = math.max(halfW * 2 * def.widthFrac, 3.2)
            entry.part.Size = Vector3.new(moundW, def.height, def.depth)
            entry.part.CFrame = CFrame.new(def.normX * halfW, -halfH + def.yLift, def.z)
        end

        for _, entry in ipairs(frontDriftParts) do
            local def = entry.def
            local halfW, halfH = getHalfBoundsAtZ(def.z, aspect)
            local moundW = math.max(halfW * 2 * def.widthFrac, 2.8)
            entry.part.Size = Vector3.new(moundW, def.height, def.depth)
            entry.part.CFrame = CFrame.new(def.normX * halfW, -halfH + def.yLift, def.z)
        end
    end

    local function updateScene(dt)
        if not UI.MainFrame.Visible then
            return
        end
        if not (snowBankEnabled or snowfallEnabled or snowmanEnabled or snowBorderEnabled) then
            return
        end

        elapsed = elapsed + math.min(dt, 0.05)
        local absSize = UI.MainFrame.AbsoluteSize
        local aspect = (absSize.Y > 1) and (absSize.X / absSize.Y) or (DEFAULT_WIDTH / DEFAULT_HEIGHT)

        if snowBankEnabled then
            layoutSnowBank(aspect)
            local spHalfW, spHalfH = getHalfBoundsAtZ(3.15, aspect)
            for _, entry in ipairs(bankSparkles) do
                local def = entry.def
                local twinkle = 0.5 + 0.5 * math.sin(elapsed * def.speed + def.phase)
                entry.part.Transparency = 0.15 + (1 - twinkle) * 0.78
                entry.part.CFrame = CFrame.new(def.normX * spHalfW, -spHalfH + def.yOff, 3.15)
            end
        end

        if snowmanEnabled then
            local smHalfW, smHalfH = getHalfBoundsAtZ(SNOWMAN_Z, aspect)
            local anchorX = smHalfW - (2.05 * S)
            local anchorY = -smHalfH + ((snowBankEnabled and 0.92 or 0.62) * S)
            local rootCF = CFrame.new(anchorX, anchorY, SNOWMAN_Z) * CFrame.Angles(0, math.rad(-22), 0)

            local bounceY = math.abs(math.sin(elapsed * 2.45)) * (0.14 * S)
            local bodySway = math.sin(elapsed * 1.65) * math.rad(6.5)
            local bodyYaw = math.sin(elapsed * 0.95) * math.rad(11)

            snowMound.CFrame = rootCF * CFrame.new(0, -0.18 * S, 0.08 * S)

            local lowerCF = rootCF * CFrame.new(0, (0.72 * S) + bounceY * 0.65, 0) * CFrame.Angles(0, bodyYaw * 0.5, bodySway * 0.45)
            lowerBody.CFrame = lowerCF

            local midCF = lowerCF * CFrame.new(0, (1.14 * S) + bounceY * 0.35, 0) * CFrame.Angles(math.sin(elapsed * 2.45) * math.rad(2.5), bodyYaw * 0.65, bodySway * 0.75)
            midBody.CFrame = midCF

            for _, b in ipairs(buttons) do
                b.part.CFrame = midCF * b.offset
            end

            local neckCF = midCF * CFrame.new(0, 0.66 * S, 0)
            scarfCollar.CFrame = neckCF * CFrame.Angles(0, 0, math.rad(90))
            local scarfFlutter = math.sin(elapsed * 3.4) * math.rad(15)
            local tailPivot = neckCF * CFrame.new(-0.34 * S, -0.08 * S, 0.48 * S) * CFrame.Angles(math.rad(-10), math.rad(18), math.rad(-14) + scarfFlutter)
            scarfTailTop.CFrame = tailPivot * CFrame.new(0, -0.22 * S, 0)
            scarfTailTip.CFrame = tailPivot * CFrame.new(0, -0.46 * S, 0)

            local headCF = neckCF * CFrame.new(0, 0.48 * S, 0) * CFrame.Angles(
                math.sin(elapsed * 2.1) * math.rad(6),
                math.sin(elapsed * 1.15) * math.rad(15),
                -bodySway * 0.45 + math.sin(elapsed * 1.65 + 0.6) * math.rad(5)
            )
            headBall.CFrame = headCF

            for _, f in ipairs(faceParts) do
                f.part.CFrame = headCF * f.offset
            end
            for _, h in ipairs(hatParts) do
                h.part.CFrame = headCF * h.offset
            end

            local leftWave = math.sin(elapsed * 2.45 + math.pi) * math.rad(12)
            local leftShoulder = midCF * CFrame.new(-0.68 * S, 0.20 * S, 0.05 * S) * CFrame.Angles(0, math.rad(10), math.rad(24) + leftWave)
            leftArmMain.CFrame = leftShoulder * CFrame.new(-0.54 * S, 0, 0)
            leftTwigA.CFrame = leftShoulder * CFrame.new(-1.02 * S, 0.11 * S, 0) * CFrame.Angles(0, 0, math.rad(-32))
            leftTwigB.CFrame = leftShoulder * CFrame.new(-0.96 * S, -0.10 * S, 0.04 * S) * CFrame.Angles(0, 0, math.rad(28))

            local rightWave = math.sin(elapsed * 4.4) * math.rad(26)
            local rightShoulder = midCF * CFrame.new(0.68 * S, 0.24 * S, 0.08 * S) * CFrame.Angles(math.rad(-10), math.rad(-12), math.rad(34) + rightWave)
            rightArmMain.CFrame = rightShoulder * CFrame.new(0.56 * S, 0, 0)
            rightTwigA.CFrame = rightShoulder * CFrame.new(1.06 * S, 0.11 * S, 0) * CFrame.Angles(0, 0, math.rad(34))
            rightTwigB.CFrame = rightShoulder * CFrame.new(1.00 * S, -0.10 * S, 0.04 * S) * CFrame.Angles(0, 0, math.rad(-26))
        end

        if snowfallEnabled then
            for _, cf in ipairs(crystalFlakes) do
                cf.normY = cf.normY - cf.fallSpeed * dt
                cf.normX = cf.normX + cf.driftSpeed * dt

                if cf.normY < -1.06 then
                    cf.normY = 1.18
                    cf.normX = rng:NextNumber(-1.05, 1.05)
                end
                if cf.normX > 1.14 then
                    cf.normX = -1.14
                elseif cf.normX < -1.14 then
                    cf.normX = 1.14
                end

                cf.rotX = cf.rotX + cf.rotSpeedX * dt
                cf.rotY = cf.rotY + cf.rotSpeedY * dt
                cf.rotZ = cf.rotZ + cf.rotSpeedZ * dt

                local halfW, halfH = getHalfBoundsAtZ(cf.z, aspect)
                local xPos = (cf.normX + math.sin(elapsed * cf.swayFreq + cf.phase) * cf.swayAmp) * halfW
                local yPos = cf.normY * halfH
                local centerCF = CFrame.new(xPos, yPos, cf.z) * CFrame.Angles(cf.rotX, cf.rotY, cf.rotZ)

                for _, sub in ipairs(cf.parts) do
                    sub.part.CFrame = centerCF * sub.offset
                end
            end

            for _, pf in ipairs(powderFlakes) do
                pf.normY = pf.normY - pf.fallSpeed * dt
                pf.normX = pf.normX + pf.driftSpeed * dt

                if pf.normY < -1.06 then
                    pf.normY = 1.18
                    pf.normX = rng:NextNumber(-1.08, 1.08)
                end
                if pf.normX > 1.14 then
                    pf.normX = -1.14
                elseif pf.normX < -1.14 then
                    pf.normX = 1.14
                end

                local halfW, halfH = getHalfBoundsAtZ(pf.z, aspect)
                local xPos = (pf.normX + math.sin(elapsed * pf.swayFreq + pf.phase) * pf.swayAmp) * halfW
                local yPos = pf.normY * halfH
                pf.part.CFrame = CFrame.new(xPos, yPos, pf.z)
            end
        end

        if snowBorderEnabled then
            snowBorder.Layout(aspect, false)
            snowBorder.UpdateSparkles(elapsed, aspect)
        end
    end

    local function syncRenderLoop()
        local anyActive = snowBankEnabled or snowfallEnabled or snowmanEnabled or snowBorderEnabled
        if anyActive then
            updateScene(0)
            if not renderConn then
                renderConn = TrackConnection(RunService.RenderStepped:Connect(updateScene))
            end
        else
            if renderConn then
                pcall(function()
                    renderConn:Disconnect()
                end)
                renderConn = nil
            end
        end
    end

    local function updateTheme(themeName)
        local isLight = (themeName == "White")
        local ambientCol = isLight and Color3.fromRGB(142, 178, 216) or Color3.fromRGB(190, 212, 238)
        local lightCol = isLight and Color3.fromRGB(240, 248, 255) or Color3.fromRGB(255, 255, 255)

        for _, vp in ipairs(allViewports) do
            vp.Ambient = ambientCol
            vp.LightColor = lightCol
        end

        if isLight then
            for _, sp in ipairs(snowParts) do
                sp.Color = Color3.fromRGB(230, 242, 254)
            end
            for _, entry in ipairs(backDriftParts) do
                entry.part.Color = Color3.fromRGB(178, 206, 236)
            end
            for _, entry in ipairs(frontDriftParts) do
                entry.part.Color = Color3.fromRGB(220, 236, 252)
            end
            for _, entry in ipairs(bankSparkles) do
                entry.part.Color = Color3.fromRGB(130, 192, 248)
            end
            for _, cf in ipairs(crystalFlakes) do
                local col = flakeColorsLight[cf.colorIndex]
                for _, sub in ipairs(cf.parts) do
                    sub.part.Color = col
                    sub.part.Material = Enum.Material.SmoothPlastic
                end
            end
            for _, pf in ipairs(powderFlakes) do
                pf.part.Color = flakeColorsLight[pf.colorIndex]
            end
        else
            for _, sp in ipairs(snowParts) do
                sp.Color = Color3.fromRGB(244, 248, 255)
            end
            for _, entry in ipairs(backDriftParts) do
                entry.part.Color = Color3.fromRGB(190, 214, 240)
            end
            for _, entry in ipairs(frontDriftParts) do
                entry.part.Color = Color3.fromRGB(242, 248, 255)
            end
            for _, entry in ipairs(bankSparkles) do
                entry.part.Color = Color3.fromRGB(255, 255, 255)
            end
            for _, cf in ipairs(crystalFlakes) do
                local col = flakeColorsDark[cf.colorIndex]
                for _, sub in ipairs(cf.parts) do
                    sub.part.Color = col
                    sub.part.Material = sub.isCore and Enum.Material.Neon or Enum.Material.SmoothPlastic
                end
            end
            for _, pf in ipairs(powderFlakes) do
                pf.part.Color = flakeColorsDark[pf.colorIndex]
            end
        end

        snowBorder.UpdateTheme(isLight)
    end

    local function setSnowBankEnabled(enabled, silent)
        snowBankEnabled = (enabled == true)
        snowBankViewport.Visible = snowBankEnabled
        if snowBankEnabled then
            lastBankAspect = -1
            updateTheme(currentThemeName)
            if not silent then
                ShowNotification("3D Snow Bank enabled behind GUI.", "Settings", THEME.Success)
            end
        elseif not silent then
            ShowNotification("3D Snow Bank disabled.", "Settings", THEME.TextSecondary)
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    local function setSnowfallEnabled(enabled, silent)
        snowfallEnabled = (enabled == true)
        snowflakesViewport.Visible = snowfallEnabled
        if snowfallEnabled then
            updateTheme(currentThemeName)
            if not silent then
                ShowNotification("3D Falling Snow enabled.", "Settings", THEME.Success)
            end
        elseif not silent then
            ShowNotification("3D Falling Snow disabled.", "Settings", THEME.TextSecondary)
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    local function setSnowmanEnabled(enabled, silent)
        snowmanEnabled = (enabled == true)
        snowmanViewport.Visible = snowmanEnabled
        if snowmanEnabled then
            updateTheme(currentThemeName)
            if not silent then
                ShowNotification("3D Snowman enabled.", "Settings", THEME.Success)
            end
        elseif not silent then
            ShowNotification("3D Snowman disabled.", "Settings", THEME.TextSecondary)
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    local function setSnowBorderEnabled(enabled, silent)
        snowBorderEnabled = (enabled == true)
        snowBorderViewport.Visible = snowBorderEnabled
        if snowBorderEnabled then
            snowBorder.ResetCache()
            updateTheme(currentThemeName)
            if not silent then
                ShowNotification("3D Snow Border enabled around GUI edges.", "Settings", THEME.Success)
            end
        elseif not silent then
            ShowNotification("3D Snow Border disabled.", "Settings", THEME.TextSecondary)
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    updateTheme(currentThemeName)

    return {
        SnowBankViewport = snowBankViewport,
        SnowmanViewport = snowmanViewport,
        SnowflakesViewport = snowflakesViewport,
        SnowBorderViewport = snowBorderViewport,
        SetSnowBankEnabled = setSnowBankEnabled,
        SetSnowfallEnabled = setSnowfallEnabled,
        SetSnowmanEnabled = setSnowmanEnabled,
        SetSnowBorderEnabled = setSnowBorderEnabled,
        UpdateTheme = updateTheme,
        GetState = function()
            return {
                SnowBank = snowBankEnabled == true,
                FallingSnow = snowfallEnabled == true,
                Snowman = snowmanEnabled == true,
                SnowBorder = snowBorderEnabled == true,
            }
        end,
    }
end)()

-- [ LIVE THEME & TRANSPARENT BACKGROUND ENGINE ]
local function SyncWindowSurfaces(animated)
    local isGlass = transparentBgEnabled
    local cardAlpha = GetCardTransparency(false)
    local surfaceAlpha = isGlass and 1 or 0
    local mainAlpha = isGlass and 0.26 or 0
    local mainColor = isGlass and THEME.Canvas or THEME.Sidebar

    local function applyProp(obj, props)
        if animated then
            TweenService:Create(obj, TWEEN_SMOOTH, props):Play()
        else
            for k, v in pairs(props) do
                obj[k] = v
            end
        end
    end

    applyProp(UI.MainFrame, {
        BackgroundColor3 = mainColor,
        BackgroundTransparency = mainAlpha
    })
    applyProp(UI.MainStroke, {Color = THEME.BorderBright})

    UpdateCornerSafeSurface(UI.SidebarBg, THEME.Sidebar, animated, surfaceAlpha)
    UpdateCornerSafeSurface(UI.TopBarBg, THEME.TopBar, animated, surfaceAlpha)
    UpdateCornerSafeSurface(UI.ContentBg, THEME.Canvas, animated, surfaceAlpha)
    UpdateCornerSafeSurface(UI.StatusBarBg, THEME.TopBar, animated, surfaceAlpha)

    applyProp(UI.FloatingPill, {
        BackgroundColor3 = THEME.Void,
        BackgroundTransparency = isGlass and 0.20 or 0
    })
    applyProp(UI.PillStroke, {Color = THEME.BorderBright})
    applyProp(UI.PillAccentBar, {BackgroundColor3 = THEME.Accent})
    applyProp(UI.PillText, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.PillDot, {BackgroundColor3 = THEME.Success})

    applyProp(UI.SidebarDivider, {BackgroundColor3 = THEME.Border})
    applyProp(UI.LogoBox, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.LogoBoxStroke, {Color = THEME.BorderBright})
    applyProp(UI.BrandTitle, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.BrandAuthor, {TextColor3 = THEME.TextMuted})
    applyProp(UI.BrandBottomLine, {BackgroundColor3 = THEME.Border})
    UI.NavScroll.ScrollBarImageColor3 = THEME.BorderBright

    for _, grp in ipairs(navSectionLabels) do
        local lbl = grp:FindFirstChild("GroupTitle")
        local rule = grp:FindFirstChild("GroupRule")
        if lbl then applyProp(lbl, {TextColor3 = THEME.TextMuted}) end
        if rule then applyProp(rule, {BackgroundColor3 = THEME.Border}) end
    end

    -- Status Bar
    applyProp(UI.StatusBarDivider, {BackgroundColor3 = THEME.Border})
    applyProp(UI.AvatarFrame, {BackgroundColor3 = THEME.Elevated})
    applyProp(UI.OnlineDot, {BackgroundColor3 = THEME.Success})
    applyProp(UI.OnlineDotStroke, {Color = THEME.TopBar})
    applyProp(UI.PlayerNameLabel, {TextColor3 = THEME.TextSecondary})
    applyProp(UI.KeybindHintLabel, {TextColor3 = THEME.TextMuted})
    applyProp(UI.StatusSep, {BackgroundColor3 = THEME.Border})
    applyProp(UI.ThemeStatusLabel, {TextColor3 = THEME.TextMuted})
    UI.ThemeStatusLabel.Text = string.upper(currentThemeName)

    -- Top Bar
    applyProp(UI.TopBarDivider, {BackgroundColor3 = THEME.Border})
    applyProp(UI.ActiveTabHeaderLabel, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.SearchBoxFrame, {
        BackgroundColor3 = THEME.Canvas,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.SearchStroke, {Color = THEME.Border})
    IconEngine.SetColor(UI.SearchIcon, THEME.TextMuted, animated)
    UI.SearchInput.PlaceholderColor3 = THEME.TextMuted
    applyProp(UI.SearchInput, {TextColor3 = THEME.TextPrimary})

    IconEngine.SetColor(UI.MinimizeIcon, THEME.TextSecondary, animated)
    IconEngine.SetColor(UI.MaximizeIcon, THEME.TextSecondary, animated)
    IconEngine.SetColor(UI.CloseIcon, THEME.TextSecondary, animated)
    UI.MinimizeStroke.Color = THEME.BorderBright
    UI.MaximizeStroke.Color = THEME.BorderBright
    UI.CloseStroke.Color = THEME.Danger

    UI.PageScroll.ScrollBarImageColor3 = THEME.BorderBright

    -- Supported Games Panel
    applyProp(UI.GamesSub, {TextColor3 = THEME.TextSecondary})
    applyProp(UI.RefreshBtn, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.RefreshStroke, {Color = THEME.Border})
    IconEngine.SetColor(UI.RefreshIcon, THEME.TextSecondary, animated)
    UI.GamesScroll.ScrollBarImageColor3 = THEME.BorderBright
    UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary

    -- Resize Handle & Readout
    UI.ResizeHandle.BackgroundColor3 = THEME.CardHover
    IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, animated)
    UI.ResizeSizePill.BackgroundColor3 = THEME.Void
    UI.ResizeSizePill.TextColor3 = THEME.TextPrimary
    UI.ResizePillStroke.Color = THEME.BorderBright

    -- Live-update GroupBoxes (including inside 2-column grid)
    for _, desc in ipairs(UI.PageScroll:GetDescendants()) do
        if desc:IsA("Frame") and desc.Name:sub(1, 9) == "GroupBox_" then
            applyProp(desc, {
                BackgroundColor3 = THEME.Card,
                BackgroundTransparency = cardAlpha
            })
            local header = desc:FindFirstChild("GroupHeader")
            if header then
                applyProp(header, {
                    BackgroundColor3 = THEME.TopBar,
                    BackgroundTransparency = isGlass and 0.16 or 0
                })
            end
        end
    end
    for _, child in ipairs(UI.GamesScroll:GetChildren()) do
        if child:IsA("Frame") and child.Name:find("GameCard_") then
            applyProp(child, {
                BackgroundColor3 = THEME.Card,
                BackgroundTransparency = cardAlpha
            })
        end
    end

    SetSidebarSelection(currentSidebarTarget)
end

SetTransparentBackground = function(enabled, silent)
    transparentBgEnabled = (enabled == true)
    SyncWindowSurfaces(not silent)
    if not silent then
        ShowNotification(
            transparentBgEnabled and "Transparent glass background enabled." or "Solid background restored.",
            "Settings",
            transparentBgEnabled and THEME.Success or THEME.TextSecondary
        )
        if SaveSettings then
            SaveSettings()
        end
    end
end

ApplyTheme = function(themeName, notifyUser, skipSave)
    local palette = THEMES[themeName]
    if not palette then return end

    currentThemeName = themeName
    for k, v in pairs(palette) do
        THEME[k] = v
    end

    SyncWindowSurfaces(not skipSave)

    if Winter3D then
        Winter3D.UpdateTheme(themeName)
    end

    if isGamesPanelOpen then
        if apiLoaded then
            RenderGameCards(UI.SearchInput.Text)
        end
    else
        RenderCurrentPage(UI.SearchInput.Text)
    end

    if not skipSave and SaveSettings then
        SaveSettings()
    end

    if notifyUser then
        ShowNotification("Switched to " .. themeName .. " theme.", "Settings", THEME.Accent)
    end
end

-- [ RESTORE SAVED UI PREFERENCES & INITIALIZE DEFAULT VIEW ]
do
    local ui = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}

    if type(ui.ToggleKey) == "string" then
        local okKey, savedKey = pcall(function()
            return Enum.KeyCode[ui.ToggleKey]
        end)
        if okKey and typeof(savedKey) == "EnumItem" and savedKey.EnumType == Enum.KeyCode and savedKey ~= Enum.KeyCode.Unknown then
            windowToggleKey = savedKey
            if UI.KeybindHintLabel then
                UI.KeybindHintLabel.Text = FormatKeyTag(savedKey)
            end
        end
    end

    if type(ui.Theme) == "string" and THEMES[ui.Theme] then
        ApplyTheme(ui.Theme, false, true)
    end

    if ui.TransparentBackground == true then
        toggleStates["Settings:Transparent Background"] = true
        SetTransparentBackground(true, true)
    end

    if Winter3D then
        if ui.SnowBank == true then
            toggleStates["Settings:3D Snow Bank"] = true
            Winter3D.SetSnowBankEnabled(true, true)
        end
        if ui.FallingSnow == true then
            toggleStates["Settings:3D Falling Snow"] = true
            Winter3D.SetSnowfallEnabled(true, true)
        end
        if ui.Snowman == true then
            toggleStates["Settings:3D Snowman"] = true
            Winter3D.SetSnowmanEnabled(true, true)
        end
        if ui.SnowBorder == true then
            toggleStates["Settings:3D Snow Border"] = true
            Winter3D.SetSnowBorderEnabled(true, true)
        end
    end

    if ui.DisableNotifications == true then
        toggleStates["Settings:Disable Notifications"] = true
        SetNotificationsDisabled(true, true)
    end
end

ShowPage("Races")
ShowNotification("YanzHub loaded. Press " .. windowToggleKey.Name .. " to toggle.", "YanzHub", THEME.Accent)


-- [ MODAL / CONFIRMATION DIALOG SYSTEM (SHARP HARDWARE DIALOG) ]
local function ShowModalDialog(options)
    options = type(options) == "table" and options or {}

    local existing = UI.MainFrame:FindFirstChild("YanzModalOverlay")
    if existing then
        existing:Destroy()
    end

    local overlay = Instance.new("TextButton")
    overlay.Name = "YanzModalOverlay"
    overlay.Parent = UI.MainFrame
    overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    overlay.BackgroundTransparency = 1
    overlay.BorderSizePixel = 0
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.Text = ""
    overlay.AutoButtonColor = false
    overlay.Active = true
    overlay.ZIndex = 90

    local ovCorner = Instance.new("UICorner")
    ovCorner.CornerRadius = UDim.new(0, WINDOW_RADIUS)
    ovCorner.Parent = overlay

    local modal = Instance.new("Frame")
    modal.Name = "DialogCard"
    modal.Parent = overlay
    modal.AnchorPoint = Vector2.new(0.5, 0.5)
    modal.Position = UDim2.new(0.5, 0, 0.5, 0)
    modal.Size = UDim2.new(0, 332, 0, 0)
    modal.AutomaticSize = Enum.AutomaticSize.Y
    modal.BackgroundColor3 = THEME.Card
    modal.BorderSizePixel = 0
    modal.ZIndex = 91

    local modalScale = Instance.new("UIScale")
    modalScale.Scale = 0.94
    modalScale.Parent = modal

    local mCorner = Instance.new("UICorner")
    mCorner.CornerRadius = UDim.new(0, 3)
    mCorner.Parent = modal

    local mStroke = Instance.new("UIStroke")
    mStroke.Color = THEME.BorderBright
    mStroke.Thickness = 1
    mStroke.Parent = modal

    local mLayout = Instance.new("UIListLayout")
    mLayout.SortOrder = Enum.SortOrder.LayoutOrder
    mLayout.Padding = UDim.new(0, 0)
    mLayout.Parent = modal

    local headerBar = Instance.new("Frame")
    headerBar.LayoutOrder = 1
    headerBar.Parent = modal
    headerBar.BackgroundColor3 = THEME.TopBar
    headerBar.BorderSizePixel = 0
    headerBar.Size = UDim2.new(1, 0, 0, 28)
    headerBar.ZIndex = 92

    local hTick = Instance.new("Frame")
    hTick.Parent = headerBar
    hTick.BackgroundColor3 = THEME.Accent
    hTick.BorderSizePixel = 0
    hTick.Position = UDim2.new(0, 0, 0, 0)
    hTick.Size = UDim2.new(0, 2, 1, 0)
    hTick.ZIndex = 93

    local heading = Instance.new("TextLabel")
    heading.Parent = headerBar
    heading.BackgroundTransparency = 1
    heading.Position = UDim2.new(0, 12, 0, 0)
    heading.Size = UDim2.new(1, -20, 1, 0)
    heading.Font = Enum.Font.Code
    heading.Text = string.upper(tostring(options.Title or "CONFIRM ACTION"))
    heading.TextColor3 = THEME.TextPrimary
    heading.TextSize = 11
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.TextTruncate = Enum.TextTruncate.AtEnd
    heading.ZIndex = 93

    local hLine = Instance.new("Frame")
    hLine.Parent = headerBar
    hLine.BackgroundColor3 = THEME.Border
    hLine.BorderSizePixel = 0
    hLine.Position = UDim2.new(0, 0, 1, -1)
    hLine.Size = UDim2.new(1, 0, 0, 1)
    hLine.ZIndex = 93

    local bodyWrap = Instance.new("Frame")
    bodyWrap.LayoutOrder = 2
    bodyWrap.Parent = modal
    bodyWrap.BackgroundTransparency = 1
    bodyWrap.Size = UDim2.new(1, 0, 0, 0)
    bodyWrap.AutomaticSize = Enum.AutomaticSize.Y
    bodyWrap.ZIndex = 92

    local bPad = Instance.new("UIPadding")
    bPad.PaddingTop = UDim.new(0, 12)
    bPad.PaddingBottom = UDim.new(0, 12)
    bPad.PaddingLeft = UDim.new(0, 14)
    bPad.PaddingRight = UDim.new(0, 14)
    bPad.Parent = bodyWrap

    local bLayout = Instance.new("UIListLayout")
    bLayout.SortOrder = Enum.SortOrder.LayoutOrder
    bLayout.Padding = UDim.new(0, 12)
    bLayout.Parent = bodyWrap

    local contentLbl = Instance.new("TextLabel")
    contentLbl.LayoutOrder = 1
    contentLbl.Parent = bodyWrap
    contentLbl.BackgroundTransparency = 1
    contentLbl.Size = UDim2.new(1, 0, 0, 0)
    contentLbl.AutomaticSize = Enum.AutomaticSize.Y
    contentLbl.Font = Enum.Font.Gotham
    contentLbl.Text = tostring(options.Content or options.Description or "Are you sure you want to continue?")
    contentLbl.TextColor3 = THEME.TextSecondary
    contentLbl.TextSize = 11
    contentLbl.TextXAlignment = Enum.TextXAlignment.Left
    contentLbl.TextWrapped = true
    contentLbl.ZIndex = 92

    local btnRow = Instance.new("Frame")
    btnRow.LayoutOrder = 2
    btnRow.Parent = bodyWrap
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 26)
    btnRow.ZIndex = 92

    local btnLayout = Instance.new("UIListLayout")
    btnLayout.FillDirection = Enum.FillDirection.Horizontal
    btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    btnLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    btnLayout.Padding = UDim.new(0, 6)
    btnLayout.Parent = btnRow

    local closed = false
    local function closeDialog()
        if closed then return end
        closed = true
        TweenService:Create(modalScale, TWEEN_FAST, {Scale = 0.94}):Play()
        local fade = TweenService:Create(overlay, TWEEN_FAST, {BackgroundTransparency = 1})
        fade:Play()
        fade.Completed:Connect(function()
            if overlay and overlay.Parent then
                overlay:Destroy()
            end
        end)
    end

    local buttons = options.Buttons
    if type(buttons) ~= "table" or #buttons == 0 then
        buttons = {
            {Title = "Cancel"},
            {Title = "Confirm", Primary = true, Callback = options.Callback},
        }
    end

    for idx, bDef in ipairs(buttons) do
        local isPrimary = bDef.Primary == true
        local isDanger = bDef.Danger == true
        local bgCol = isDanger and THEME.Danger or (isPrimary and THEME.Accent or THEME.Elevated)
        local txtCol = isDanger and Color3.fromRGB(255, 255, 255) or (isPrimary and THEME.AccentInverse or THEME.TextPrimary)

        local btn = Instance.new("TextButton")
        btn.LayoutOrder = idx
        btn.Parent = btnRow
        btn.Size = UDim2.new(0, math.max(GetTextCharCount(bDef.Title or "OK") * 8 + 22, 68), 0, 24)
        btn.BackgroundColor3 = bgCol
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.Code
        btn.Text = tostring(bDef.Title or "OK")
        btn.TextColor3 = txtCol
        btn.TextSize = 10
        btn.AutoButtonColor = false
        btn.ZIndex = 93

        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 2)
        bc.Parent = btn

        if not isPrimary and not isDanger then
            local bs = Instance.new("UIStroke")
            bs.Color = THEME.Border
            bs.Thickness = 1
            bs.Parent = btn
        end

        btn.MouseButton1Click:Connect(function()
            closeDialog()
            local cb = bDef.Callback or bDef.callback
            if type(cb) == "function" then
                task.spawn(cb)
            end
        end)
    end

    if options.DismissOnBackdrop == true then
        overlay.MouseButton1Click:Connect(closeDialog)
    end

    TweenService:Create(overlay, TWEEN_SMOOTH, {BackgroundTransparency = 0.45}):Play()
    TweenService:Create(modalScale, TWEEN_SPRING, {Scale = 1}):Play()

    return {
        Close = closeDialog,
    }
end

-- [ PUBLIC UI LIBRARY API ]
local YanzHubLibrary = {
    Version = "2.3.0",
    Name = "Yanz Hub UI Library",
    Flags = ConfigStore.flags,
}

function YanzHubLibrary:GetFlag(flagName)
    return ConfigStore.flags[flagName]
end

function YanzHubLibrary:GetIcons()
    return IconEngine.GetNames()
end

function YanzHubLibrary:SaveSettings()
    return SaveSettings and SaveSettings() == true or false
end

function YanzHubLibrary:ResetSettings()
    table.clear(toggleStates)
    table.clear(pendingSavedToggleStates)
    table.clear(dropdownStore.values)
    table.clear(dropdownStore.pending)
    table.clear(ConfigStore.sliders)
    table.clear(ConfigStore.pendingSliders)
    table.clear(ConfigStore.inputs)
    table.clear(ConfigStore.pendingInputs)
    table.clear(ConfigStore.keybinds)
    table.clear(ConfigStore.pendingKeybinds)
    table.clear(ConfigStore.colors)
    table.clear(ConfigStore.pendingColors)

    windowToggleKey = Enum.KeyCode.RightShift
    if UI.KeybindHintLabel then UI.KeybindHintLabel.Text = FormatKeyTag(windowToggleKey) end
    if keybindValueLabel and keybindValueLabel.Parent then
        keybindValueLabel.Text = FormatKeyTag(windowToggleKey)
    end
    for _, kb in ipairs(ConfigStore.customKeybinds) do
        kb.keyCode = nil
        kb.active = false
        if type(kb.syncVisual) == "function" then
            kb.syncVisual()
        end
    end
    SetTransparentBackground(false, true)
    SetNotificationsDisabled(false, true)
    if Winter3D then
        Winter3D.SetSnowBankEnabled(false, true)
        Winter3D.SetSnowfallEnabled(false, true)
        Winter3D.SetSnowmanEnabled(false, true)
        Winter3D.SetSnowBorderEnabled(false, true)
    end
    ApplyTheme("Black", false, true)
    if SaveSettings then SaveSettings() end
    ShowNotification("All saved settings have been reset to defaults.", "Settings", THEME.Success)
    return true
end

function YanzHubLibrary:GetSettingsStatus()
    return {
        Version = 4,
        File = Assets.SETTINGS_FILE,
        CanRead = type(Assets.readfile) == "function",
        CanWrite = type(Assets.writefile) == "function",
        SessionCacheAvailable = type(executionEnv) == "table",
        Theme = currentThemeName,
        ToggleKey = windowToggleKey.Name,
    }
end

local apiWindow = nil

local function refreshApiTab(tabName)
    if activePage == tabName then
        RenderCurrentPage(UI.SearchInput.Text)
    end
end

function YanzHubLibrary:CreateWindow(options)
    options = type(options) == "table" and options or {}

    if apiWindow then
        return apiWindow
    end

    local clearDefaultTabs = options.ClearDefaultTabs == true

    if clearDefaultTabs then
        local retainedSettingsNavItem = nil
        for index = #navItems, 1, -1 do
            local navItem = navItems[index]
            if navItem.Name == "Settings" and RegisteredTabs.Settings then
                retainedSettingsNavItem = navItem
            elseif navItem.Button then
                pcall(function()
                    navItem.Button:Destroy()
                end)
            end
            navItems[index] = nil
        end

        if retainedSettingsNavItem then
            table.insert(navItems, retainedSettingsNavItem)
        end

        for tabName in pairs(RegisteredTabs) do
            if tabName ~= "Settings" then
                RegisteredTabs[tabName] = nil
            end
        end

        for _, sectionLabel in ipairs(navSectionLabels) do
            if sectionLabel.Name == "NavGroup_System" then
                sectionLabel.Visible = true
            elseif sectionLabel.Name == "NavGroup_Modules" then
                sectionLabel.Visible = false
            end
        end

        if navGamesItem and navGamesItem.Button then
            navGamesItem.Button.Visible = options.ShowSupportedGames == true
        end

        ClearPageRows()
        activePage = nil
        currentSidebarTarget = nil
        UI.PageTitleLabel.Text = "Welcome"
        UI.PageSubLabel.Text = options.Subtitle or "Create your own interface."
        UI.ActiveTabHeaderLabel.Text = options.Name or "My Hub"
    elseif navGamesItem and navGamesItem.Button then
        navGamesItem.Button.Visible = options.ShowSupportedGames ~= false
    end

    if type(options.Name) == "string" and options.Name ~= "" then
        UI.BrandTitle.Text = options.Name
        UI.PillText.Text = string.upper(options.Name)
    end

    if type(options.Logo) == "string" and options.Logo ~= "" then
        Assets.SetAllHubLogos(options.Logo)
    end

    if type(options.Author) == "string" then
        UI.BrandAuthor.Text = options.Author
    elseif type(options.Subtitle) == "string" then
        UI.BrandAuthor.Text = options.Subtitle
    end

    if typeof(options.Size) == "UDim2" then
        savedWindowSize = options.Size
        UI.MainFrame.Size = options.Size
        UpdateAutoScaler()
    end

    local savedUIPrefs = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}

    if savedUIPrefs.ToggleKey == nil and typeof(options.Keybind) == "EnumItem" and options.Keybind.EnumType == Enum.KeyCode then
        windowToggleKey = options.Keybind
        UI.KeybindHintLabel.Text = FormatKeyTag(options.Keybind)
    end

    if savedUIPrefs.Theme == nil and type(options.Theme) == "string" and THEMES[options.Theme] then
        ApplyTheme(options.Theme, false, true)
    end

    if options.HidePlayerProfile == true then
        UI.ProfileCard.Visible = false
    end

    local window = {
        Name = options.Name or "My Hub",
    }

    function window:SetTitle(title)
        assert(type(title) == "string" and title ~= "", "SetTitle expects a non-empty string")
        self.Name = title
        UI.BrandTitle.Text = title
        UI.PillText.Text = string.upper(title)
        UI.ActiveTabHeaderLabel.Text = activePage and activePage or title
    end

    function window:SetLogo(assetOrUrl)
        assert(type(assetOrUrl) == "string" and assetOrUrl ~= "", "SetLogo expects a non-empty asset ID or URL")
        Assets.SetAllHubLogos(assetOrUrl)
    end

    function window:SetSubtitle(subtitle)
        assert(type(subtitle) == "string", "SetSubtitle expects a string")
        UI.BrandAuthor.Text = subtitle
        UI.PageSubLabel.Text = subtitle
    end

    function window:SetTheme(themeName)
        assert(THEMES[themeName], "Theme must be 'Black' or 'White'")
        ApplyTheme(themeName, true)
    end

    function window:Notify(message, title, accentColor, iconName)
        if type(message) == "table" then
            local opts = message
            ShowNotification(
                tostring(opts.Message or opts.Content or opts.Description or ""),
                opts.Title or self.Name,
                opts.Color or opts.AccentColor or THEME.Accent,
                opts.Icon
            )
            return
        end
        ShowNotification(
            tostring(message or ""),
            title or self.Name,
            accentColor or THEME.Accent,
            iconName
        )
    end

    function window:Dialog(dialogOptions)
        return ShowModalDialog(dialogOptions)
    end

    function window:OnUnload(callback)
        assert(type(callback) == "function", "OnUnload expects a function")
        table.insert(unloadCallbacks, callback)
        return self
    end

    function window:SelectTab(tabName)
        assert(RegisteredTabs[tabName], "Unknown tab: " .. tostring(tabName))
        ShowPage(tabName)
    end

    function window:GetTab(tabName)
        return self.Tabs and self.Tabs[tabName] or nil
    end

    function window:CreateTab(tabName, tabOptions)
        assert(type(tabName) == "string" and tabName ~= "", "CreateTab expects a tab name")
        assert(not RegisteredTabs[tabName], "Tab already exists: " .. tabName)

        tabOptions = type(tabOptions) == "table" and tabOptions or {}

        local tabConfig = {
            Name = tabName,
            Icon = tabOptions.Icon or "general",
            Group = "Modules",
            Order = tonumber(tabOptions.Order) or (#navItems + 2),
            Subtitle = tabOptions.Subtitle or ("Configure " .. tabName .. "."),
            Items = {},
        }

        RegisteredTabs[tabName] = tabConfig

        for _, sectionLabel in ipairs(navSectionLabels) do
            if sectionLabel.Name == "NavGroup_Modules" then
                sectionLabel.Visible = true
            end
        end

        local navItem = CreateNavItem(tabName, tabConfig.Icon, tabConfig.Order)
        table.insert(navItems, navItem)

        navItem.Button.MouseButton1Click:Connect(function()
            ShowPage(tabName)
        end)

        local tab = {
            Name = tabName,
            Items = tabConfig.Items,
        }

        function tab:CreateSection(sectionName)
            assert(type(sectionName) == "string" and sectionName ~= "", "CreateSection expects a title")
            table.insert(tabConfig.Items, {
                section = sectionName,
            })
            refreshApiTab(tabName)
            return self
        end

        function tab:CreateDivider()
            table.insert(tabConfig.Items, {
                divider = true,
            })
            refreshApiTab(tabName)
            return self
        end

        function tab:CreateButton(controlOptions)
            assert(type(controlOptions) == "table", "CreateButton expects an options table")

            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Button Name is required")

            local callback = controlOptions.Callback or controlOptions.callback
            assert(callback == nil or type(callback) == "function", "Button Callback must be a function")

            local item = {
                title = title,
                description = controlOptions.Description or "",
                buttonLabel = controlOptions.ButtonText or controlOptions.Label,
                icon = controlOptions.Icon or controlOptions.icon,
                compact = controlOptions.Compact == true,
                onClick = function()
                    if callback then
                        callback()
                    end
                end,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            return item
        end

        function tab:CreateDropdown(controlOptions)
            assert(type(controlOptions) == "table", "CreateDropdown expects an options table")

            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Dropdown Name is required")

            local sourceOptions = controlOptions.Options or controlOptions.options
            assert(type(sourceOptions) == "table" and #sourceOptions > 0, "Dropdown Options must be a non-empty array")

            local callback = controlOptions.Callback or controlOptions.callback
            assert(callback == nil or type(callback) == "function", "Dropdown Callback must be a function")

            local isMulti = controlOptions.Multi == true
            local stateKey = tabName .. ":" .. title
            local savedDropdownVal = dropdownStore.pending[stateKey]
            if savedDropdownVal == nil then
                savedDropdownVal = dropdownStore.values[stateKey]
            end

            local function parseOptions(srcList)
                local list = {}
                for index, option in ipairs(srcList) do
                    local entry
                    if type(option) == "table" then
                        entry = {
                            label = tostring(option.Name or option.Label or option.label or option.Value or option.value or ""),
                            value = option.Value ~= nil and option.Value or (option.value ~= nil and option.value or option.Name or option.Label or option.label),
                        }
                    else
                        entry = {label = tostring(option), value = option}
                    end
                    assert(entry.value ~= nil, "Dropdown option values cannot be nil")
                    list[index] = entry
                end
                return list
            end

            local options = parseOptions(sourceOptions)
            local item
            local restoredFromSave = false

            if isMulti then
                local selectedMap = {}
                local function applyMultiSource(src)
                    table.clear(selectedMap)
                    if type(src) ~= "table" then return end
                    local lookup = {}
                    for k, v in pairs(src) do
                        if type(k) == "number" then
                            lookup[v] = true
                        elseif v == true then
                            lookup[k] = true
                        end
                    end
                    for _, entry in ipairs(options) do
                        if lookup[entry.value] or lookup[entry.label] then
                            selectedMap[entry.value] = true
                        end
                    end
                end

                if type(savedDropdownVal) == "table" then
                    applyMultiSource(savedDropdownVal)
                    restoredFromSave = true
                elseif type(controlOptions.Default) == "table" then
                    applyMultiSource(controlOptions.Default)
                end

                local function getSelectedList()
                    local arr = {}
                    for _, entry in ipairs(options) do
                        if selectedMap[entry.value] then
                            table.insert(arr, entry.value)
                        end
                    end
                    return arr
                end

                local function recordMulti()
                    local saveArr = {}
                    for _, entry in ipairs(options) do
                        if selectedMap[entry.value] then
                            local vt = type(entry.value)
                            table.insert(saveArr, (vt == "string" or vt == "number" or vt == "boolean") and entry.value or entry.label)
                        end
                    end
                    dropdownStore.values[stateKey] = saveArr
                    dropdownStore.pending[stateKey] = nil
                end

                recordMulti()
                item = {
                    title = title,
                    description = controlOptions.Description or "",
                    dropdown = options,
                    multi = true,
                    selectedMap = selectedMap,
                    stateKey = stateKey,
                    onSelect = callback,
                }
                table.insert(tabConfig.Items, item)
                refreshApiTab(tabName)
                if restoredFromSave and callback then
                    task.defer(callback, selectedMap, getSelectedList())
                end

                local flag = controlOptions.Flag
                local control = {Name = title, Flag = flag}
                if type(flag) == "string" and flag ~= "" then
                    ConfigStore.flags[flag] = control
                end
                function control:GetValue()
                    return item.selectedMap
                end
                function control:GetSelectedList()
                    return getSelectedList()
                end
                function control:SetValue(valuesTable, silent)
                    applyMultiSource(valuesTable)
                    recordMulti()
                    if SaveSettings then SaveSettings() end
                    refreshApiTab(tabName)
                    if not silent and callback then
                        task.spawn(callback, item.selectedMap, getSelectedList())
                    end
                    return true
                end
                function control:SetOptions(newOptions, preserveValue)
                    assert(type(newOptions) == "table" and #newOptions > 0, "SetOptions expects a non-empty array")
                    local prev = {}
                    if preserveValue ~= false then
                        for k, v in pairs(item.selectedMap) do prev[k] = v end
                    end
                    options = parseOptions(newOptions)
                    item.dropdown = options
                    applyMultiSource(prev)
                    recordMulti()
                    if SaveSettings then SaveSettings() end
                    refreshApiTab(tabName)
                end
                return control
            else
                local selectedValue = controlOptions.Default
                local selectedLabel = nil

                if savedDropdownVal ~= nil and type(savedDropdownVal) ~= "table" then
                    for _, entry in ipairs(options) do
                        if entry.value == savedDropdownVal or entry.label == savedDropdownVal then
                            selectedValue = entry.value
                            selectedLabel = entry.label
                            restoredFromSave = true
                            break
                        end
                    end
                end

                if selectedLabel == nil then
                    for _, entry in ipairs(options) do
                        if selectedValue ~= nil and entry.value == selectedValue then
                            selectedLabel = entry.label
                            break
                        end
                    end
                end

                if selectedLabel == nil then
                    selectedValue = options[1].value
                    selectedLabel = options[1].label
                end

                local function recordDropdownState(val, lbl)
                    local vt = type(val)
                    dropdownStore.values[stateKey] = (vt == "string" or vt == "number" or vt == "boolean") and val or lbl
                    dropdownStore.pending[stateKey] = nil
                end

                recordDropdownState(selectedValue, selectedLabel)

                item = {
                    title = title,
                    description = controlOptions.Description or "",
                    dropdown = options,
                    selectedValue = selectedValue,
                    selectedLabel = selectedLabel,
                    stateKey = stateKey,
                    onSelect = callback,
                }

                table.insert(tabConfig.Items, item)
                refreshApiTab(tabName)
                if restoredFromSave and callback then
                    task.defer(callback, selectedValue)
                end

                local flag = controlOptions.Flag
                local control = {Name = title, Flag = flag}
                if type(flag) == "string" and flag ~= "" then
                    ConfigStore.flags[flag] = control
                end
                function control:GetValue()
                    return item.selectedValue
                end
                function control:SetValue(value, silent)
                    for _, option in ipairs(item.dropdown) do
                        if option.value == value then
                            item.selectedValue = option.value
                            item.selectedLabel = option.label
                            recordDropdownState(option.value, option.label)
                            if SaveSettings then SaveSettings() end
                            refreshApiTab(tabName)
                            if not silent and callback then
                                task.spawn(callback, option.value)
                            end
                            return true
                        end
                    end
                    return false
                end
                function control:SetOptions(newOptions, preserveValue)
                    assert(type(newOptions) == "table" and #newOptions > 0, "SetOptions expects a non-empty array")
                    local previousValue = item.selectedValue
                    local rebuilt = parseOptions(newOptions)
                    item.dropdown = rebuilt
                    local keep = false
                    if preserveValue ~= false then
                        for _, option in ipairs(rebuilt) do
                            if option.value == previousValue then
                                keep = true
                                item.selectedValue = option.value
                                item.selectedLabel = option.label
                                break
                            end
                        end
                    end
                    if not keep then
                        item.selectedValue = rebuilt[1].value
                        item.selectedLabel = rebuilt[1].label
                        recordDropdownState(item.selectedValue, item.selectedLabel)
                        if SaveSettings then SaveSettings() end
                    end
                    refreshApiTab(tabName)
                end
                return control
            end
        end

        function tab:CreateSlider(controlOptions)
            assert(type(controlOptions) == "table", "CreateSlider expects an options table")
            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Slider Name is required")

            local minVal = tonumber(controlOptions.Min) or 0
            local maxVal = tonumber(controlOptions.Max) or 100
            if maxVal <= minVal then maxVal = minVal + 1 end
            local step = tonumber(controlOptions.Increment or controlOptions.Step) or 1
            if step <= 0 then step = 1 end

            local callback = controlOptions.Callback or controlOptions.callback
            assert(callback == nil or type(callback) == "function", "Slider Callback must be a function")

            local stateKey = tabName .. ":" .. title
            local savedVal = ConfigStore.pendingSliders[stateKey]
            if savedVal == nil then savedVal = ConfigStore.sliders[stateKey] end

            local initialVal = tonumber(controlOptions.Default) or minVal
            local restored = false
            if controlOptions.Save ~= false and type(savedVal) == "number" then
                initialVal = savedVal
                restored = true
            end
            initialVal = SnapSliderValue(initialVal, minVal, maxVal, step)

            if controlOptions.Save ~= false then
                ConfigStore.sliders[stateKey] = initialVal
                ConfigStore.pendingSliders[stateKey] = nil
            end

            local item = {
                title = title,
                description = controlOptions.Description or "",
                slider = true,
                min = minVal,
                max = maxVal,
                increment = step,
                suffix = tostring(controlOptions.Suffix or ""),
                live = controlOptions.Live ~= false,
                save = controlOptions.Save ~= false,
                value = initialVal,
                stateKey = stateKey,
                onChange = callback,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            if restored and callback then
                task.defer(callback, initialVal)
            end

            local flag = controlOptions.Flag
            local control = {Name = title, Flag = flag}
            if type(flag) == "string" and flag ~= "" then
                ConfigStore.flags[flag] = control
            end
            function control:GetValue()
                return item.value
            end
            function control:SetValue(newVal, silent)
                local num = tonumber(newVal)
                if not num then return false end
                num = SnapSliderValue(num, item.min, item.max, item.increment)
                item.value = num
                if item.save then
                    ConfigStore.sliders[stateKey] = num
                    ConfigStore.pendingSliders[stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                refreshApiTab(tabName)
                if not silent and callback then
                    task.spawn(callback, num)
                end
                return true
            end
            function control:SetRange(newMin, newMax)
                assert(type(newMin) == "number" and type(newMax) == "number" and newMax > newMin, "Invalid slider range")
                item.min = newMin
                item.max = newMax
                item.value = SnapSliderValue(item.value, newMin, newMax, item.increment)
                refreshApiTab(tabName)
            end
            return control
        end

        function tab:CreateInput(controlOptions)
            assert(type(controlOptions) == "table", "CreateInput expects an options table")
            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Input Name is required")

            local callback = controlOptions.Callback or controlOptions.callback
            assert(callback == nil or type(callback) == "function", "Input Callback must be a function")

            local stateKey = tabName .. ":" .. title
            local savedVal = ConfigStore.pendingInputs[stateKey]
            if savedVal == nil then savedVal = ConfigStore.inputs[stateKey] end

            local initialVal = tostring(controlOptions.Default or "")
            local restored = false
            if controlOptions.Save ~= false and type(savedVal) == "string" then
                initialVal = savedVal
                restored = true
            end

            if controlOptions.Save ~= false then
                ConfigStore.inputs[stateKey] = initialVal
                ConfigStore.pendingInputs[stateKey] = nil
            end

            local item = {
                title = title,
                description = controlOptions.Description or "",
                input = true,
                placeholder = controlOptions.Placeholder or "Type here...",
                numeric = controlOptions.Numeric == true,
                clearOnFocus = controlOptions.ClearOnFocus == true,
                triggerOnChanged = controlOptions.TriggerOnChanged == true,
                save = controlOptions.Save ~= false,
                value = initialVal,
                stateKey = stateKey,
                onChange = callback,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            if restored and initialVal ~= "" and callback then
                task.defer(callback, initialVal, false)
            end

            local flag = controlOptions.Flag
            local control = {Name = title, Flag = flag}
            if type(flag) == "string" and flag ~= "" then
                ConfigStore.flags[flag] = control
            end
            function control:GetValue()
                return item.value
            end
            function control:SetValue(text, silent)
                local val = tostring(text or "")
                item.value = val
                if item.save then
                    ConfigStore.inputs[stateKey] = val
                    ConfigStore.pendingInputs[stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                refreshApiTab(tabName)
                if not silent and callback then
                    task.spawn(callback, val, false)
                end
            end
            function control:SetPlaceholder(placeholder)
                item.placeholder = tostring(placeholder or "")
                refreshApiTab(tabName)
            end
            return control
        end

        function tab:CreateKeybind(controlOptions)
            assert(type(controlOptions) == "table", "CreateKeybind expects an options table")
            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Keybind Name is required")

            local callback = controlOptions.Callback or controlOptions.callback
            local onChanged = controlOptions.OnChanged or controlOptions.onChanged
            assert(callback == nil or type(callback) == "function", "Keybind Callback must be a function")
            assert(onChanged == nil or type(onChanged) == "function", "Keybind OnChanged must be a function")

            local stateKey = tabName .. ":" .. title
            local savedKeyName = ConfigStore.pendingKeybinds[stateKey]
            if savedKeyName == nil then savedKeyName = ConfigStore.keybinds[stateKey] end

            local resolvedKey = nil
            if typeof(controlOptions.Default) == "EnumItem" and controlOptions.Default.EnumType == Enum.KeyCode then
                resolvedKey = controlOptions.Default
            elseif type(controlOptions.Default) == "string" then
                resolvedKey = ResolveKeyCodeByName(controlOptions.Default)
            end

            if controlOptions.Save ~= false and type(savedKeyName) == "string" then
                resolvedKey = (savedKeyName == "None") and nil or ResolveKeyCodeByName(savedKeyName)
            end

            if controlOptions.Save ~= false then
                ConfigStore.keybinds[stateKey] = resolvedKey and resolvedKey.Name or "None"
                ConfigStore.pendingKeybinds[stateKey] = nil
            end

            local mode = controlOptions.Mode or "Press"
            local kbEntry = {
                stateKey = stateKey,
                keyCode = resolvedKey,
                mode = mode,
                active = false,
                onTrigger = callback,
                onChanged = onChanged,
                syncVisual = nil,
            }
            table.insert(ConfigStore.customKeybinds, kbEntry)

            local item = {
                title = title,
                description = controlOptions.Description or ("Mode: " .. mode .. " • Click to rebind"),
                customKeybind = kbEntry,
                save = controlOptions.Save ~= false,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)

            local flag = controlOptions.Flag
            local control = {Name = title, Flag = flag}
            if type(flag) == "string" and flag ~= "" then
                ConfigStore.flags[flag] = control
            end
            function control:GetKey()
                return kbEntry.keyCode
            end
            function control:GetState()
                return kbEntry.active == true
            end
            function control:SetKey(keyOrName, silent)
                local newKey = nil
                if typeof(keyOrName) == "EnumItem" and keyOrName.EnumType == Enum.KeyCode then
                    newKey = keyOrName
                elseif type(keyOrName) == "string" then
                    newKey = ResolveKeyCodeByName(keyOrName)
                end
                kbEntry.keyCode = newKey
                if item.save then
                    ConfigStore.keybinds[stateKey] = newKey and newKey.Name or "None"
                    ConfigStore.pendingKeybinds[stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                if type(kbEntry.syncVisual) == "function" then
                    kbEntry.syncVisual()
                else
                    refreshApiTab(tabName)
                end
                if not silent and onChanged then
                    task.spawn(onChanged, newKey)
                end
            end
            return control
        end

        function tab:CreateColorPicker(controlOptions)
            assert(type(controlOptions) == "table", "CreateColorPicker expects an options table")
            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "ColorPicker Name is required")

            local callback = controlOptions.Callback or controlOptions.callback
            assert(callback == nil or type(callback) == "function", "ColorPicker Callback must be a function")

            local stateKey = tabName .. ":" .. title
            local savedHex = ConfigStore.pendingColors[stateKey]
            if savedHex == nil then savedHex = ConfigStore.colors[stateKey] end

            local initialColor = (typeof(controlOptions.Default) == "Color3") and controlOptions.Default
                or HexToColor3(controlOptions.Default)
                or Color3.fromRGB(255, 255, 255)
            local restored = false

            if controlOptions.Save ~= false and type(savedHex) == "string" then
                local parsed = HexToColor3(savedHex)
                if parsed then
                    initialColor = parsed
                    restored = true
                end
            end

            if controlOptions.Save ~= false then
                ConfigStore.colors[stateKey] = Color3ToHex(initialColor)
                ConfigStore.pendingColors[stateKey] = nil
            end

            local item = {
                title = title,
                description = controlOptions.Description or "",
                colorPicker = true,
                save = controlOptions.Save ~= false,
                value = initialColor,
                stateKey = stateKey,
                onChange = callback,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            if restored and callback then
                task.defer(callback, initialColor)
            end

            local flag = controlOptions.Flag
            local control = {Name = title, Flag = flag}
            if type(flag) == "string" and flag ~= "" then
                ConfigStore.flags[flag] = control
            end
            function control:GetValue()
                return item.value
            end
            function control:GetHex()
                return Color3ToHex(item.value)
            end
            function control:SetValue(colorOrHex, silent)
                local col = (typeof(colorOrHex) == "Color3") and colorOrHex or HexToColor3(colorOrHex)
                if not col then return false end
                item.value = col
                if item.save then
                    ConfigStore.colors[stateKey] = Color3ToHex(col)
                    ConfigStore.pendingColors[stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                refreshApiTab(tabName)
                if not silent and callback then
                    task.spawn(callback, col)
                end
                return true
            end
            return control
        end

        function tab:CreateParagraph(controlOptions)
            assert(type(controlOptions) == "table", "CreateParagraph expects an options table")
            local title = controlOptions.Title or controlOptions.Name or ""
            local content = controlOptions.Content or controlOptions.Description or ""

            local item = {
                title = tostring(title),
                description = tostring(content),
                paragraph = true,
                accentColor = controlOptions.AccentColor,
                textColor = controlOptions.Color,
                _refs = nil,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)

            local control = {Name = item.title}
            local function syncLiveRefs()
                local refs = item._refs
                if refs and refs.row and refs.row.Parent then
                    refs.titleLabel.Text = item.title
                    refs.titleLabel.Visible = (item.title ~= "")
                    refs.titleLabel.TextColor3 = item.textColor or THEME.TextPrimary
                    refs.bodyLabel.Text = item.description
                    refs.bodyLabel.Visible = (item.description ~= "")
                end
            end

            function control:SetTitle(newTitle)
                item.title = tostring(newTitle or "")
                syncLiveRefs()
            end
            function control:SetDescription(newContent)
                item.description = tostring(newContent or "")
                syncLiveRefs()
            end
            function control:SetText(newContent, newTitle)
                if newTitle ~= nil then
                    item.title = tostring(newTitle)
                end
                item.description = tostring(newContent or "")
                syncLiveRefs()
            end
            function control:SetColor(newColor)
                item.textColor = newColor
                syncLiveRefs()
            end
            return control
        end

        function tab:CreateLabel(controlOptions)
            if type(controlOptions) == "string" then
                controlOptions = {Title = controlOptions}
            end
            assert(type(controlOptions) == "table", "CreateLabel expects a string or options table")
            local title = controlOptions.Text or controlOptions.Title or controlOptions.Name or ""
            local desc = controlOptions.Description or controlOptions.Content or ""

            local item = {
                title = tostring(title),
                description = tostring(desc),
                paragraph = true,
                isLabel = true,
                accentColor = controlOptions.AccentColor,
                textColor = controlOptions.Color,
                _refs = nil,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)

            local control = {Name = item.title}
            local function syncLiveRefs()
                local refs = item._refs
                if refs and refs.row and refs.row.Parent then
                    refs.titleLabel.Text = item.title
                    refs.titleLabel.Visible = (item.title ~= "")
                    refs.titleLabel.TextColor3 = item.textColor or THEME.TextPrimary
                    refs.bodyLabel.Text = item.description
                    refs.bodyLabel.Visible = (item.description ~= "")
                end
            end

            function control:SetText(newText, newDesc)
                item.title = tostring(newText or "")
                if newDesc ~= nil then
                    item.description = tostring(newDesc)
                end
                syncLiveRefs()
            end
            function control:SetColor(newColor)
                item.textColor = newColor
                syncLiveRefs()
            end
            return control
        end

        function tab:CreateToggle(controlOptions)
            assert(type(controlOptions) == "table", "CreateToggle expects an options table")

            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Toggle Name is required")

            local callback = controlOptions.Callback or controlOptions.callback
            assert(callback == nil or type(callback) == "function", "Toggle Callback must be a function")

            local stateKey = tabName .. ":" .. title
            if hasSavedToggleProfile then
                toggleStates[stateKey] = toggleStates[stateKey] == true
            elseif toggleStates[stateKey] == nil then
                toggleStates[stateKey] = controlOptions.Default == true
            end

            apiToggleKeys[stateKey] = true
            pendingSavedToggleStates[stateKey] = nil

            local item = {
                title = title,
                description = controlOptions.Description or "",
                toggle = true,
                onToggle = function(enabled)
                    if callback then
                        callback(enabled)
                    end
                end,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            if SaveSettings then SaveSettings() end
            if toggleStates[stateKey] == true and callback then
                task.defer(callback, true)
            end

            local flag = controlOptions.Flag
            local control = {
                Name = title,
                Flag = flag,
            }
            if type(flag) == "string" and flag ~= "" then
                ConfigStore.flags[flag] = control
            end

            function control:GetValue()
                return toggleStates[stateKey] == true
            end

            function control:SetValue(enabled, silent)
                enabled = enabled == true
                toggleStates[stateKey] = enabled
                if SaveSettings then SaveSettings() end
                refreshApiTab(tabName)

                if not silent and callback then
                    task.spawn(callback, enabled)
                end
            end

            return control
        end

        function tab:GetToggle(toggleName)
            return toggleStates[tabName .. ":" .. toggleName] == true
        end

        local isFirstApiTab = next(self.Tabs or {}) == nil
        local shouldSelectTab = tabOptions.Select == true
            or isFirstApiTab
            or not RegisteredTabs[activePage]

        if shouldSelectTab then
            ShowPage(tabName)
        end

        self.Tabs = self.Tabs or {}
        self.Tabs[tabName] = tab
        return tab
    end

    function window:Destroy()
        isCapturingWindowToggleKey = false
        ConfigStore.capturingKeybind = nil
        for _, fn in ipairs(unloadCallbacks) do
            if type(fn) == "function" then
                pcall(fn)
            end
        end
        table.clear(unloadCallbacks)
        table.clear(ConfigStore.customKeybinds)
        table.clear(ConfigStore.flags)

        for _, connection in ipairs(persistentConnections) do
            pcall(function()
                connection:Disconnect()
            end)
        end

        YanzHubUI:Destroy()
        apiWindow = nil
    end

    window.Tabs = {}
    apiWindow = window

    return window
end

return YanzHubLibrary
