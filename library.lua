-- Yanz Hub - (v7.2 - Delta & PC)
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

-- -------------------------------------------------------------
-- [ PERSISTENT CONNECTION CLEANUP ]
-- -------------------------------------------------------------
local executionEnv = _G
pcall(function()
    if typeof(getgenv) == "function" then
        executionEnv = getgenv()
    end
end)

local persistentConnections = {}
do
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

-- -------------------------------------------------------------
-- [ MAIN SCREEN GUI (DELTA / MOBILE SAFE MOUNT) ]
-- -------------------------------------------------------------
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
    -- -------------------------------------------------------------
    -- [ EXECUTOR ASSET CACHING & HTTP ENGINE ]
    -- -------------------------------------------------------------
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
            -- Tier 1: Native MarketplaceService Product Info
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

            -- Tier 2: Executor Local File Cache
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

            -- Tier 3: Universe ID -> rbxthumb://type=GameIcon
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

            -- Tier 4: Direct CDN Download & Local Cache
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

    -- -------------------------------------------------------------
    -- [ CUSTOM HUB LOGO ENGINE (GIST URL + RBXASSETID FALLBACK) ]
    -- -------------------------------------------------------------
    -- Supports: rbxassetid://, rbxthumb://, numeric ID, direct image URL,
    -- Base64 / data:image URI, or raw PNG/JPG bytes inside the Gist.
    -- Immediately displays HUB_LOGO_FALLBACK_ASSET so the UI never flickers.
    local hubLogoCache = {}
    local hubLogoTargets = {}

    local function DecodeBase64(data)
        if type(data) ~= "string" or data == "" then
            return nil
        end

        -- Fast path: use native executor Base64 decoder when available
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

        -- Pure-Lua fallback Base64 decoder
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

        -- Direct Roblox Asset / Thumbnail URI
        if string.match(trimmed, "^rbxassetid://%d+") or string.match(trimmed, "^rbxthumb://") then
            hubLogoCache[trimmed] = trimmed
            return trimmed
        end

        -- Pure numeric Asset ID
        if string.match(trimmed, "^%d+$") then
            local asset = "rbxassetid://" .. trimmed
            hubLogoCache[trimmed] = asset
            return asset
        end

        -- Remote URL (Gist text, direct image URL, etc.)
        if string.match(trimmed, "^https?://") then
            local raw = FetchAsync(trimmed)
            if type(raw) == "string" and #raw > 0 then
                -- Case 1: Raw binary image returned directly
                if DetectImageExtension(raw) then
                    local asset = SaveBytesToCustomAsset(raw, "hub_logo_custom")
                    if asset then
                        hubLogoCache[trimmed] = asset
                        return asset
                    end
                end

                local body = string.gsub(raw, "^%s*(.-)%s*$", "%1")

                -- Case 2: Text containing rbxassetid:// or rbxthumb://
                local rbxAsset = string.match(body, "(rbxassetid://%d+)") or string.match(body, "(rbxthumb://%S+)")
                if rbxAsset then
                    hubLogoCache[trimmed] = rbxAsset
                    return rbxAsset
                end

                -- Case 3: Pure numeric ID inside text
                if string.match(body, "^%d+$") then
                    local asset = "rbxassetid://" .. body
                    hubLogoCache[trimmed] = asset
                    return asset
                end

                -- Case 4: Text containing another http(s) image URL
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

                -- Case 5: Data URI or raw Base64-encoded image inside the Gist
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

-- -------------------------------------------------------------
-- [ DUAL THEME SYSTEM (BLACK & WHITE), LAYOUT & MOTION ]
-- -------------------------------------------------------------
local WINDOW_RADIUS = 12
local SIDEBAR_WIDTH = 212
local HEADER_HEIGHT = 54
local DEFAULT_WIDTH = 780
local DEFAULT_HEIGHT = 540
local MIN_WINDOW_WIDTH = 560
local MIN_WINDOW_HEIGHT = 380
local DEFAULT_SIZE = UDim2.new(0, DEFAULT_WIDTH, 0, DEFAULT_HEIGHT)

local THEMES = {
    Black = {
        Void = Color3.fromRGB(7, 7, 9),                -- Deepest pitch black
        TopBar = Color3.fromRGB(9, 9, 11),             -- Opaque matte header
        Sidebar = Color3.fromRGB(10, 10, 12),          -- Matte carbon sidebar
        Canvas = Color3.fromRGB(12, 12, 15),           -- Content backdrop
        Card = Color3.fromRGB(18, 18, 21),             -- Surface card
        CardHover = Color3.fromRGB(24, 24, 29),        -- Card hover state
        Elevated = Color3.fromRGB(30, 30, 36),         -- Pills, badges, switches
        Border = Color3.fromRGB(36, 36, 43),           -- 1px hairline divider
        BorderBright = Color3.fromRGB(68, 68, 80),     -- Active/hover hairline
        TextPrimary = Color3.fromRGB(246, 246, 248),   -- Crisp off-white
        TextSecondary = Color3.fromRGB(142, 142, 154), -- Zinc gray
        TextMuted = Color3.fromRGB(88, 88, 98),        -- Metadata / section labels
        Accent = Color3.fromRGB(255, 255, 255),        -- Pure white accent
        AccentInverse = Color3.fromRGB(9, 9, 11),      -- Black text/knob on white
        ActiveTab = Color3.fromRGB(24, 24, 28),        -- Selected sidebar row
        Success = Color3.fromRGB(74, 222, 128),        -- Online / Current game
        Danger = Color3.fromRGB(248, 113, 113),        -- Close hover / error
        DangerSurface = Color3.fromRGB(44, 18, 22),    -- Subtle crimson tint
        SpecularAlpha = 0.84,
    },
    White = {
        Void = Color3.fromRGB(255, 255, 255),          -- Pure white
        TopBar = Color3.fromRGB(250, 250, 252),        -- Clean matte top bar
        Sidebar = Color3.fromRGB(244, 244, 247),       -- Soft alabaster sidebar
        Canvas = Color3.fromRGB(255, 255, 255),        -- Crisp white canvas
        Card = Color3.fromRGB(245, 245, 248),          -- Light surface card
        CardHover = Color3.fromRGB(236, 236, 242),     -- Card hover state
        Elevated = Color3.fromRGB(228, 228, 235),      -- Pills, badges, switches
        Border = Color3.fromRGB(218, 218, 226),        -- 1px hairline divider
        BorderBright = Color3.fromRGB(164, 164, 178),  -- Active/hover hairline
        TextPrimary = Color3.fromRGB(14, 14, 18),      -- Deep ink black
        TextSecondary = Color3.fromRGB(88, 88, 100),   -- Neutral slate
        TextMuted = Color3.fromRGB(132, 132, 146),     -- Metadata / section labels
        Accent = Color3.fromRGB(14, 14, 18),           -- Monochrome black accent
        AccentInverse = Color3.fromRGB(255, 255, 255), -- White text/knob on black
        ActiveTab = Color3.fromRGB(232, 232, 239),     -- Selected sidebar row
        Success = Color3.fromRGB(22, 163, 74),         -- Crisp emerald green
        Danger = Color3.fromRGB(220, 38, 38),          -- Crisp red
        DangerSurface = Color3.fromRGB(254, 226, 226), -- Soft rose tint
        SpecularAlpha = 0.96,
    },
}

local currentThemeName = "Black"
local transparentBgEnabled = false
local THEME = {}
for k, v in pairs(THEMES.Black) do THEME[k] = v end

-- [ FULL SETTINGS PERSISTENCE — TOGGLES, DROPDOWNS & UI PREFERENCES ]
local loadedSettings = {Version = 3, Toggles = {}, Dropdowns = {}, UI = {}}
local hasSavedToggleProfile = false

do
    local function ResolveKeyCodeByName(keyName)
        if type(keyName) ~= "string" or keyName == "" then return nil end
        local ok, keyEnum = pcall(function()
            return Enum.KeyCode[keyName]
        end)
        if ok and typeof(keyEnum) == "EnumItem" and keyEnum.EnumType == Enum.KeyCode and keyEnum ~= Enum.KeyCode.Unknown then
            return keyEnum
        end
        return nil
    end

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
                if type(stateKey) == "string" and (vt == "string" or vt == "number" or vt == "boolean") then
                    savedDropdowns[stateKey] = val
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
        end

        return {
            Version = 3,
            Toggles = activeToggles,
            Dropdowns = savedDropdowns,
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
    return isHovered and 0.14 or 0.28
end

local TWEEN_FAST = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_SMOOTH = TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local TWEEN_SPRING = TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TWEEN_TOGGLE = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

-- -------------------------------------------------------------
-- [ CORNER-SAFE SURFACE HELPER (ZERO CORNER BLEED) ]
-- -------------------------------------------------------------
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

-- -------------------------------------------------------------
-- [ PROCEDURAL VECTOR ICON ENGINE (ZERO EXTERNAL DEPENDENCIES) ]
-- -------------------------------------------------------------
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

function IconEngine.Create(iconName, parent, sizePx, color, zIndex)
    local holder = Instance.new("Frame")
    holder.Name = "Icon_" .. iconName
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.Size = UDim2.new(0, sizePx, 0, sizePx)
    holder.ZIndex = zIndex or (parent and parent.ZIndex + 1 or 5)
    holder.Active = false
    holder.Selectable = false
    holder.Parent = parent

    local c = color or THEME.TextPrimary
    local z = holder.ZIndex

    if iconName == "hub_logo" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.68, 0, 0.68, 0),
            Rot = 45,
            Color = c,
            Stroke = 1.6,
            Radius = UDim.new(0, 3),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.28, 0, 0.28, 0),
            Rot = 45,
            Color = c,
            Fill = true,
            Radius = UDim.new(0, 1),
            ZIndex = z + 1
        })

    elseif iconName == "general" then
        local positions = {
            UDim2.new(0.27, 0, 0.27, 0),
            UDim2.new(0.73, 0, 0.27, 0),
            UDim2.new(0.27, 0, 0.73, 0),
            UDim2.new(0.73, 0, 0.73, 0),
        }
        for i, pos in ipairs(positions) do
            AddPart(holder, {
                Pos = pos,
                Size = UDim2.new(0.32, 0, 0.32, 0),
                Color = c,
                Fill = (i == 1),
                Stroke = (i ~= 1) and 1.3 or nil,
                Radius = UDim.new(0, 2),
                ZIndex = z
            })
        end

    elseif iconName == "raids" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.68, 0, 0.68, 0),
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.22, 0, 0.22, 0),
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {Pos = UDim2.new(0.5, 0, 0.1, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
        AddPart(holder, {Pos = UDim2.new(0.5, 0, 0.9, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
        AddPart(holder, {Pos = UDim2.new(0.1, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
        AddPart(holder, {Pos = UDim2.new(0.9, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})

    elseif iconName == "hogyoku" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.64, 0, 0.64, 0),
            Rot = 45,
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(0, 2),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.26, 0, 0.26, 0),
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z + 1
        })

    elseif iconName == "races" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.48, 0),
            Size = UDim2.new(0.68, 0, 0.72, 0),
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(0, 4),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.48, 0),
            Size = UDim2.new(0, 1.5, 0.44, 0),
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.42, 0),
            Size = UDim2.new(0.42, 0, 0, 1.5),
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })

    elseif iconName == "visuals" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.88, 0, 0.52, 0),
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.28, 0, 0.28, 0),
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })

    elseif iconName == "character" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.28, 0),
            Size = UDim2.new(0.36, 0, 0.36, 0),
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.76, 0),
            Size = UDim2.new(0.74, 0, 0.34, 0),
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })

    elseif iconName == "settings" then
        local rows = {
            {y = 0.24, knobX = 0.32},
            {y = 0.50, knobX = 0.70},
            {y = 0.76, knobX = 0.42},
        }
        for _, r in ipairs(rows) do
            AddPart(holder, {
                Pos = UDim2.new(0.5, 0, r.y, 0),
                Size = UDim2.new(0.84, 0, 0, 1.5),
                Color = c,
                Fill = true,
                Radius = UDim.new(1, 0),
                ZIndex = z
            })
            AddPart(holder, {
                Pos = UDim2.new(r.knobX, 0, r.y, 0),
                Size = UDim2.new(0, 5, 0, 5),
                Color = c,
                Fill = true,
                Radius = UDim.new(1, 0),
                ZIndex = z + 1
            })
        end

    elseif iconName == "games" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.52, 0),
            Size = UDim2.new(0.88, 0, 0.56, 0),
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(0, 5),
            ZIndex = z
        })
        AddPart(holder, {Pos = UDim2.new(0.3, 0, 0.52, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
        AddPart(holder, {Pos = UDim2.new(0.3, 0, 0.52, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
        AddPart(holder, {Pos = UDim2.new(0.66, 0, 0.46, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
        AddPart(holder, {Pos = UDim2.new(0.76, 0, 0.58, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})

    elseif iconName == "search" then
        AddPart(holder, {
            Pos = UDim2.new(0.42, 0, 0.42, 0),
            Size = UDim2.new(0.56, 0, 0.56, 0),
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.76, 0, 0.76, 0),
            Size = UDim2.new(0.32, 0, 0, 1.6),
            Rot = 45,
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })

    elseif iconName == "refresh" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.72, 0, 0.72, 0),
            Color = c,
            Stroke = 1.5,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.76, 0, 0.24, 0),
            Size = UDim2.new(0, 4, 0, 4),
            Rot = 45,
            Color = c,
            Fill = true,
            Radius = UDim.new(0, 1),
            ZIndex = z + 1
        })

    elseif iconName == "minimize" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.54, 0),
            Size = UDim2.new(0.68, 0, 0, 1.6),
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })

    elseif iconName == "maximize" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.62, 0, 0.62, 0),
            Color = c,
            Stroke = 1.4,
            Radius = UDim.new(0, 2),
            ZIndex = z
        })

    elseif iconName == "restore" then
        AddPart(holder, {
            Pos = UDim2.new(0.42, 0, 0.58, 0),
            Size = UDim2.new(0.5, 0, 0.5, 0),
            Color = c,
            Stroke = 1.3,
            Radius = UDim.new(0, 2),
            ZIndex = z + 1
        })
        AddPart(holder, {
            Pos = UDim2.new(0.6, 0, 0.4, 0),
            Size = UDim2.new(0.5, 0, 0.5, 0),
            Color = c,
            Stroke = 1.3,
            Radius = UDim.new(0, 2),
            ZIndex = z
        })

    elseif iconName == "close" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.76, 0, 0, 1.6),
            Rot = 45,
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.76, 0, 0, 1.6),
            Rot = -45,
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })

    elseif iconName == "chevron" then
        AddPart(holder, {
            Pos = UDim2.new(0.52, 0, 0.36, 0),
            Size = UDim2.new(0.46, 0, 0, 1.6),
            Rot = 42,
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.52, 0, 0.64, 0),
            Size = UDim2.new(0.46, 0, 0, 1.6),
            Rot = -42,
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })

    elseif iconName == "spark" then
        AddPart(holder, {
            Pos = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0.55, 0, 0.55, 0),
            Rot = 45,
            Color = c,
            Fill = true,
            Radius = UDim.new(0, 2),
            ZIndex = z
        })

    elseif iconName == "resize_grip" then
        AddPart(holder, {
            Pos = UDim2.new(0.52, 0, 0.52, 0),
            Size = UDim2.new(0.74, 0, 0, 1.5),
            Rot = -45,
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
        AddPart(holder, {
            Pos = UDim2.new(0.73, 0, 0.73, 0),
            Size = UDim2.new(0.40, 0, 0, 1.5),
            Rot = -45,
            Color = c,
            Fill = true,
            Radius = UDim.new(1, 0),
            ZIndex = z
        })
    end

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
        elseif desc:IsA("UIStroke") and desc:GetAttribute("IconTintStroke") then
            if animated then
                TweenService:Create(desc, TWEEN_FAST, {Color = newColor}):Play()
            else
                desc.Color = newColor
            end
        end
    end
end

-- -------------------------------------------------------------
-- [ STACKED TOAST NOTIFICATION SYSTEM ]
-- -------------------------------------------------------------
local notificationsDisabled = false
local ShowNotification
local SetNotificationsDisabled
do
    local ToastContainer = Instance.new("Frame")
    ToastContainer.Name = "ToastContainer"
    ToastContainer.Parent = YanzHubUI
    ToastContainer.BackgroundTransparency = 1
    ToastContainer.AnchorPoint = Vector2.new(1, 1)
    ToastContainer.Position = UDim2.new(1, -20, 1, -20)
    ToastContainer.Size = UDim2.new(0, 310, 0, 260)
    ToastContainer.ZIndex = 120

    local ToastLayout = Instance.new("UIListLayout")
    ToastLayout.Parent = ToastContainer
    ToastLayout.SortOrder = Enum.SortOrder.LayoutOrder
    ToastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    ToastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    ToastLayout.Padding = UDim.new(0, 8)

    local toastOrderCounter = 0

    local function ClearAllToasts()
        for _, child in ipairs(ToastContainer:GetChildren()) do
            if child:IsA("Frame") then
                child:Destroy()
            end
        end
    end

    ShowNotification = function(message, titleText, accentColor)
        if notificationsDisabled then
            return
        end
        toastOrderCounter = toastOrderCounter + 1

        local toast = Instance.new("Frame")
        toast.Name = "Toast_" .. toastOrderCounter
        toast.LayoutOrder = toastOrderCounter
        toast.Parent = ToastContainer
        toast.BackgroundColor3 = THEME.Sidebar
        toast.BackgroundTransparency = 1
        toast.Size = UDim2.new(1, 0, 0, 56)
        toast.ClipsDescendants = true
        toast.ZIndex = 121

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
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
        accentBar.Position = UDim2.new(0, 0, 0, 10)
        accentBar.Size = UDim2.new(0, 3, 1, -20)
        accentBar.ZIndex = 122

        local accentCorner = Instance.new("UICorner")
        accentCorner.CornerRadius = UDim.new(1, 0)
        accentCorner.Parent = accentBar

        local icon = IconEngine.Create("spark", toast, 14, accentColor or THEME.Accent, 122)
        icon.AnchorPoint = Vector2.new(0, 0.5)
        icon.Position = UDim2.new(0, 16, 0.5, 0)

        local heading = Instance.new("TextLabel")
        heading.Parent = toast
        heading.BackgroundTransparency = 1
        heading.Position = UDim2.new(0, 40, 0, 9)
        heading.Size = UDim2.new(1, -52, 0, 16)
        heading.Font = Enum.Font.GothamBold
        heading.Text = titleText or "YanzHub"
        heading.TextColor3 = THEME.TextPrimary
        heading.TextSize = 12
        heading.TextXAlignment = Enum.TextXAlignment.Left
        heading.TextTransparency = 1
        heading.ZIndex = 122

        local body = Instance.new("TextLabel")
        body.Parent = toast
        body.BackgroundTransparency = 1
        body.Position = UDim2.new(0, 40, 0, 27)
        body.Size = UDim2.new(1, -52, 0, 18)
        body.Font = Enum.Font.Gotham
        body.Text = message or "Action unavailable."
        body.TextColor3 = THEME.TextSecondary
        body.TextSize = 11
        body.TextXAlignment = Enum.TextXAlignment.Left
        body.TextTruncate = Enum.TextTruncate.AtEnd
        body.TextTransparency = 1
        body.ZIndex = 122

        local progress = Instance.new("Frame")
        progress.Parent = toast
        progress.BackgroundColor3 = accentColor or THEME.Accent
        progress.BackgroundTransparency = 0.72
        progress.BorderSizePixel = 0
        progress.Position = UDim2.new(0, 0, 1, -2)
        progress.Size = UDim2.new(1, 0, 0, 2)
        progress.ZIndex = 122

        TweenService:Create(toast, TWEEN_SMOOTH, {BackgroundTransparency = transparentBgEnabled and 0.20 or 0.04}):Play()
        TweenService:Create(stroke, TWEEN_SMOOTH, {Transparency = 0.2}):Play()
        TweenService:Create(heading, TWEEN_SMOOTH, {TextTransparency = 0}):Play()
        TweenService:Create(body, TWEEN_SMOOTH, {TextTransparency = 0}):Play()
        TweenService:Create(progress, TweenInfo.new(3.0, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 0, 2)
        }):Play()

        task.delay(3.0, function()
            if not toast or not toast.Parent then return end
            local fadeOut = TweenService:Create(toast, TWEEN_SMOOTH, {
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

-- -------------------------------------------------------------
-- [ TAB 1: GENERAL ]
-- -------------------------------------------------------------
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

-- -------------------------------------------------------------
-- [ TAB 2: RAIDS ]
-- -------------------------------------------------------------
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
                    -- TODO: ใส่โค้ด Auto Raid ตรงนี้
                    ctx.Notify("Auto Raid " .. (enabled and "enabled." or "disabled."), "Raids", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Safe Mode",
                description = "Use conservative settings during raids",
                toggle = true,
                onToggle = function(enabled)
                    -- TODO: ใส่โค้ด Raid Safe Mode ตรงนี้
                    ctx.Notify("Safe Mode " .. (enabled and "enabled." or "disabled."), "Raids", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Auto Start",
                description = "Start a raid when a party is available",
                toggle = true,
                onToggle = function(enabled)
                    -- TODO: ใส่โค้ด Auto Start ตรงนี้
                    ctx.Notify("Auto Start " .. (enabled and "enabled." or "disabled."), "Raids", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
        },
    }
end

-- -------------------------------------------------------------
-- [ TAB 3: HOGYOKU ]
-- -------------------------------------------------------------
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
                    -- TODO: ใส่โค้ด Auto Collect ตรงนี้
                    ctx.Notify("Auto Collect " .. (enabled and "enabled." or "disabled."), "Hogyoku", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Auto Claim",
                description = "Claim available Hogyoku rewards",
                toggle = true,
                onToggle = function(enabled)
                    -- TODO: ใส่โค้ด Auto Claim ตรงนี้
                    ctx.Notify("Auto Claim " .. (enabled and "enabled." or "disabled."), "Hogyoku", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Safe Mode",
                description = "Pause collection when the character is in danger",
                toggle = true,
                onToggle = function(enabled)
                    -- TODO: ใส่โค้ด Hogyoku Safe Mode ตรงนี้
                    ctx.Notify("Safe Mode " .. (enabled and "enabled." or "disabled."), "Hogyoku", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
        },
    }
end

-- -------------------------------------------------------------
-- [ TAB 4: RACES ]
-- -------------------------------------------------------------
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
                    -- TODO: ใส่โค้ด Unlock Fullbring ตรงนี้
                    ctx.Notify("Unlock Fullbring action is not connected.", "Races")
                end,
            },
            {
                title = "Get Quincy",
                description = "Unlock Quincy",
                buttonLabel = "Run",
                onClick = function()
                    -- TODO: ใส่โค้ด Get Quincy ตรงนี้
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
                    -- TODO: ใส่โค้ด Auto Quincy Volt Quest ตรงนี้
                    ctx.Notify("Auto Quincy Volt Quest " .. (enabled and "enabled." or "disabled."), "Races", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Safe Mode",
                description = "Safe mode for Quincy Volt Quest",
                toggle = true,
                onToggle = function(enabled)
                    -- TODO: ใส่โค้ด Quincy Safe Mode ตรงนี้
                    ctx.Notify("Safe Mode " .. (enabled and "enabled." or "disabled."), "Races", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Enabled Switch Servers",
                description = "Enabled switch servers",
                toggle = true,
                onToggle = function(enabled)
                    -- TODO: ใส่โค้ด Switch Servers ตรงนี้
                    ctx.Notify("Enabled Switch Servers " .. (enabled and "enabled." or "disabled."), "Races", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Accept Schrift Quest",
                description = "Accept Schrift Quest",
                buttonLabel = "Run",
                onClick = function()
                    -- TODO: ใส่โค้ด Accept Schrift Quest ตรงนี้
                    ctx.Notify("Accept Schrift Quest action is not connected.", "Races")
                end,
            },
        },
    }
end

-- -------------------------------------------------------------
-- [ TAB 5: VISUALS ]
-- -------------------------------------------------------------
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

-- -------------------------------------------------------------
-- [ TAB 6: CHARACTER ]
-- -------------------------------------------------------------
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
                    -- TODO: ใส่โค้ด Auto Equip ตรงนี้
                    ctx.Notify("Auto Equip " .. (enabled and "enabled." or "disabled."), "Character", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Auto Skills",
                description = "Use available skills automatically",
                toggle = true,
                onToggle = function(enabled)
                    -- TODO: ใส่โค้ด Auto Skills ตรงนี้
                    ctx.Notify("Auto Skills " .. (enabled and "enabled." or "disabled."), "Character", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
            {
                title = "Movement Assist",
                description = "Enable character movement assistance",
                toggle = true,
                onToggle = function(enabled)
                    -- TODO: ใส่โค้ด Movement Assist ตรงนี้
                    ctx.Notify("Movement Assist " .. (enabled and "enabled." or "disabled."), "Character", enabled and THEME.Success or THEME.TextSecondary)
                end,
            },
        },
    }
end

-- -------------------------------------------------------------
-- [ TAB 7: SETTINGS ]
-- -------------------------------------------------------------
function TabModules.Settings(ctx)
    return {
        Name = "Settings",
        Icon = "settings",
        Group = "System",
        Order = 12,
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

-- -------------------------------------------------------------
-- [ MAIN WINDOW CONTAINER ]
-- -------------------------------------------------------------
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
UI.MainStroke.Color = THEME.Border
UI.MainStroke.Thickness = 1
UI.MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

-- Machined Top Edge Highlight Line (Inset safely inside rounded corners)
UI.TopSpecular = Instance.new("Frame")
UI.TopSpecular.Name = "TopSpecular"
UI.TopSpecular.Parent = UI.MainFrame
UI.TopSpecular.BackgroundColor3 = THEME.Accent
UI.TopSpecular.BackgroundTransparency = THEME.SpecularAlpha
UI.TopSpecular.BorderSizePixel = 0
UI.TopSpecular.Position = UDim2.new(0, WINDOW_RADIUS + 18, 0, 0)
UI.TopSpecular.Size = UDim2.new(1, -(WINDOW_RADIUS + 18) * 2, 0, 1)
UI.TopSpecular.ZIndex = 25

do
    local TopSpecularGrad = Instance.new("UIGradient")
    TopSpecularGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    TopSpecularGrad.Parent = UI.TopSpecular
end

-- Responsive Auto-Scaler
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

-- Entrance Animation
UI.UIScale.Scale = 0.01
TweenService:Create(UI.UIScale, TWEEN_SPRING, {Scale = targetScaleValue}):Play()

-- -------------------------------------------------------------
-- [ FLOATING MINIMIZED PILL BUTTON (TOP CENTER) ]
-- -------------------------------------------------------------
UI.FloatingPill = Instance.new("TextButton")
UI.FloatingPill.Name = "FloatingPill"
UI.FloatingPill.Parent = YanzHubUI
UI.FloatingPill.BackgroundColor3 = THEME.Void
UI.FloatingPill.AnchorPoint = Vector2.new(0.5, 0)
UI.FloatingPill.Position = UDim2.new(0.5, 0, 0, 16)
UI.FloatingPill.Size = UDim2.new(0, 134, 0, 36)
UI.FloatingPill.Text = ""
UI.FloatingPill.AutoButtonColor = false
UI.FloatingPill.Visible = false
UI.FloatingPill.ZIndex = 100

do
    local PillCorner = Instance.new("UICorner")
    PillCorner.CornerRadius = UDim.new(1, 0)
    PillCorner.Parent = UI.FloatingPill
end

UI.PillStroke = Instance.new("UIStroke")
UI.PillStroke.Parent = UI.FloatingPill
UI.PillStroke.Color = THEME.BorderBright
UI.PillStroke.Thickness = 1

UI.PillIcon = Instance.new("ImageLabel")
UI.PillIcon.Name = "PillLogo"
UI.PillIcon.Parent = UI.FloatingPill
UI.PillIcon.BackgroundTransparency = 1
UI.PillIcon.BorderSizePixel = 0
UI.PillIcon.AnchorPoint = Vector2.new(0, 0.5)
UI.PillIcon.Position = UDim2.new(0, 8, 0.5, 0)
UI.PillIcon.Size = UDim2.new(0, 22, 0, 22)
UI.PillIcon.ScaleType = Enum.ScaleType.Fit
UI.PillIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
UI.PillIcon.ZIndex = 101

do
    local PillIconCorner = Instance.new("UICorner")
    PillIconCorner.CornerRadius = UDim.new(1, 0)
    PillIconCorner.Parent = UI.PillIcon
end

Assets.RegisterHubLogo(UI.PillIcon)

UI.PillText = Instance.new("TextLabel")
UI.PillText.Parent = UI.FloatingPill
UI.PillText.BackgroundTransparency = 1
UI.PillText.Position = UDim2.new(0, 35, 0, 0)
UI.PillText.Size = UDim2.new(1, -56, 1, 0)
UI.PillText.Font = Enum.Font.GothamBold
UI.PillText.Text = "YanzHub"
UI.PillText.TextColor3 = THEME.TextPrimary
UI.PillText.TextSize = 12
UI.PillText.TextXAlignment = Enum.TextXAlignment.Left
UI.PillText.ZIndex = 101

UI.PillDot = Instance.new("Frame")
UI.PillDot.Parent = UI.FloatingPill
UI.PillDot.BackgroundColor3 = THEME.Success
UI.PillDot.AnchorPoint = Vector2.new(1, 0.5)
UI.PillDot.Position = UDim2.new(1, -13, 0.5, 0)
UI.PillDot.Size = UDim2.new(0, 6, 0, 6)
UI.PillDot.ZIndex = 101

do
    local PillDotCorner = Instance.new("UICorner")
    PillDotCorner.CornerRadius = UDim.new(1, 0)
    PillDotCorner.Parent = UI.PillDot
end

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

-- Keybind Toggle (RightShift)
TrackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if isCapturingWindowToggleKey then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            windowToggleKey = input.KeyCode
            if UI.KeybindHintLabel then
                UI.KeybindHintLabel.Text = windowToggleKey.Name
            end
            if keybindValueLabel and keybindValueLabel.Parent then
                keybindValueLabel.Text = windowToggleKey.Name
            end
            isCapturingWindowToggleKey = false
            if SaveSettings then
                SaveSettings()
            end
            ShowNotification("GUI toggle key changed to " .. windowToggleKey.Name .. ".", "Settings", THEME.Success)
        end
        return
    end

    if gameProcessed then return end
    if input.KeyCode == windowToggleKey then
        ToggleGuiState()
    end
end))

-- -------------------------------------------------------------
-- [ LEFT SIDEBAR NAVIGATION (CORNER-SAFE TL & BL) ]
-- -------------------------------------------------------------
UI.Sidebar = Instance.new("Frame")
UI.Sidebar.Name = "Sidebar"
UI.Sidebar.Parent = UI.MainFrame
UI.Sidebar.BackgroundTransparency = 1
UI.Sidebar.BorderSizePixel = 0
UI.Sidebar.Position = UDim2.new(0, 0, 0, 0)
UI.Sidebar.Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0)
UI.Sidebar.ZIndex = 4

UI.SidebarBg = CreateCornerSafeSurface(UI.Sidebar, THEME.Sidebar, WINDOW_RADIUS, {
    TL = true,
    TR = false,
    BL = true,
    BR = false,
}, 2)

UI.SidebarDivider = Instance.new("Frame")
UI.SidebarDivider.Parent = UI.Sidebar
UI.SidebarDivider.BackgroundColor3 = THEME.Border
UI.SidebarDivider.BorderSizePixel = 0
UI.SidebarDivider.Position = UDim2.new(1, -1, 0, 0)
UI.SidebarDivider.Size = UDim2.new(0, 1, 1, 0)
UI.SidebarDivider.ZIndex = 6

-- Brand Header Block
UI.BrandHeader = Instance.new("Frame")
UI.BrandHeader.Name = "BrandHeader"
UI.BrandHeader.Parent = UI.Sidebar
UI.BrandHeader.BackgroundTransparency = 1
UI.BrandHeader.Size = UDim2.new(1, 0, 0, 64)
UI.BrandHeader.Active = true
UI.BrandHeader.ZIndex = 5

UI.LogoBox = Instance.new("Frame")
UI.LogoBox.Parent = UI.BrandHeader
UI.LogoBox.BackgroundColor3 = THEME.Card
UI.LogoBox.Position = UDim2.new(0, 16, 0.5, -16)
UI.LogoBox.Size = UDim2.new(0, 32, 0, 32)
UI.LogoBox.ZIndex = 6

do
    local LogoBoxCorner = Instance.new("UICorner")
    LogoBoxCorner.CornerRadius = UDim.new(0, 8)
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
    BrandIconCorner.CornerRadius = UDim.new(0, 6)
    BrandIconCorner.Parent = UI.BrandIcon
end

Assets.RegisterHubLogo(UI.BrandIcon)

UI.BrandTitle = Instance.new("TextLabel")
UI.BrandTitle.Parent = UI.BrandHeader
UI.BrandTitle.BackgroundTransparency = 1
UI.BrandTitle.Position = UDim2.new(0, 58, 0, 15)
UI.BrandTitle.Size = UDim2.new(1, -68, 0, 17)
UI.BrandTitle.Font = Enum.Font.GothamBold
UI.BrandTitle.Text = "YanzHub"
UI.BrandTitle.TextColor3 = THEME.TextPrimary
UI.BrandTitle.TextSize = 14
UI.BrandTitle.TextXAlignment = Enum.TextXAlignment.Left
UI.BrandTitle.ZIndex = 6

UI.BrandAuthor = Instance.new("TextLabel")
UI.BrandAuthor.Parent = UI.BrandHeader
UI.BrandAuthor.BackgroundTransparency = 1
UI.BrandAuthor.Position = UDim2.new(0, 58, 0, 34)
UI.BrandAuthor.Size = UDim2.new(1, -66, 0, 14)
UI.BrandAuthor.Font = Enum.Font.Gotham
UI.BrandAuthor.Text = "By _lphisv5 • ! YANZ"
UI.BrandAuthor.TextColor3 = THEME.TextMuted
UI.BrandAuthor.TextSize = 10
UI.BrandAuthor.TextXAlignment = Enum.TextXAlignment.Left
UI.BrandAuthor.TextTruncate = Enum.TextTruncate.AtEnd
UI.BrandAuthor.ZIndex = 6

UI.BrandBottomLine = Instance.new("Frame")
UI.BrandBottomLine.Parent = UI.BrandHeader
UI.BrandBottomLine.BackgroundColor3 = THEME.Border
UI.BrandBottomLine.BorderSizePixel = 0
UI.BrandBottomLine.Position = UDim2.new(0, 14, 1, -1)
UI.BrandBottomLine.Size = UDim2.new(1, -28, 0, 1)
UI.BrandBottomLine.ZIndex = 6

-- Sidebar Scrollable Navigation List
UI.NavScroll = Instance.new("ScrollingFrame")
UI.NavScroll.Name = "NavScroll"
UI.NavScroll.Parent = UI.Sidebar
UI.NavScroll.BackgroundTransparency = 1
UI.NavScroll.BorderSizePixel = 0
UI.NavScroll.Position = UDim2.new(0, 0, 0, 72)
UI.NavScroll.Size = UDim2.new(1, -1, 1, -142)
UI.NavScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.NavScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.NavScroll.ScrollBarThickness = 2
UI.NavScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.NavScroll.ZIndex = 5

do
    local NavLayout = Instance.new("UIListLayout")
    NavLayout.Parent = UI.NavScroll
    NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
    NavLayout.Padding = UDim.new(0, 3)

    local NavPadding = Instance.new("UIPadding")
    NavPadding.Parent = UI.NavScroll
    NavPadding.PaddingLeft = UDim.new(0, 10)
    NavPadding.PaddingRight = UDim.new(0, 10)
    NavPadding.PaddingBottom = UDim.new(0, 10)
end

local navSectionLabels = {}
local function CreateNavSectionTitle(text, order)
    local lbl = Instance.new("TextLabel")
    lbl.Name = "NavGroup_" .. text
    lbl.LayoutOrder = order
    lbl.Parent = UI.NavScroll
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, 0, 0, 22)
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = "  " .. string.upper(text)
    lbl.TextColor3 = THEME.TextMuted
    lbl.TextSize = 9
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Bottom
    lbl.ZIndex = 6
    table.insert(navSectionLabels, lbl)
    return lbl
end

local function CreateNavItem(name, iconName, order)
    local btn = Instance.new("TextButton")
    btn.Name = "Nav_" .. name
    btn.LayoutOrder = order
    btn.Parent = UI.NavScroll
    btn.BackgroundColor3 = THEME.ActiveTab
    btn.BackgroundTransparency = 1
    btn.BorderSizePixel = 0
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 6

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Name = "Stroke"
    stroke.Color = THEME.Border
    stroke.Thickness = 1
    stroke.Transparency = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = btn

    local pill = Instance.new("Frame")
    pill.Name = "ActiveBar"
    pill.Parent = btn
    pill.BackgroundColor3 = THEME.Accent
    pill.BorderSizePixel = 0
    pill.AnchorPoint = Vector2.new(0, 0.5)
    pill.Position = UDim2.new(0, 0, 0.5, 0)
    pill.Size = UDim2.new(0, 3, 0, 0)
    pill.ZIndex = 7

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(1, 0)
    pillCorner.Parent = pill

    local icon = IconEngine.Create(iconName, btn, 15, THEME.TextSecondary, 7)
    icon.AnchorPoint = Vector2.new(0, 0.5)
    icon.Position = UDim2.new(0, 12, 0.5, 0)

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.Parent = btn
    label.BackgroundTransparency = 1
    label.Position = UDim2.new(0, 36, 0, 0)
    label.Size = UDim2.new(1, -46, 1, 0)
    label.Font = Enum.Font.GothamMedium
    label.Text = name
    label.TextColor3 = THEME.TextSecondary
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 7

    btn:SetAttribute("Selected", false)

    btn.MouseEnter:Connect(function()
        if not btn:GetAttribute("Selected") then
            TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 0.45, BackgroundColor3 = THEME.Card}):Play()
            TweenService:Create(label, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
            IconEngine.SetColor(icon, THEME.TextPrimary, true)
        end
    end)

    btn.MouseLeave:Connect(function()
        if not btn:GetAttribute("Selected") then
            TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
            TweenService:Create(label, TWEEN_FAST, {TextColor3 = THEME.TextSecondary}):Play()
            IconEngine.SetColor(icon, THEME.TextSecondary, true)
        end
    end)

    return {
        Button = btn,
        Name = name,
        Icon = icon,
        Label = label,
        ActiveBar = pill,
        Stroke = stroke
    }
end

-- Sidebar Footer: LocalPlayer Profile Card
UI.ProfileCard = Instance.new("Frame")
UI.ProfileCard.Name = "ProfileCard"
UI.ProfileCard.Parent = UI.Sidebar
UI.ProfileCard.BackgroundColor3 = THEME.Card
UI.ProfileCard.Position = UDim2.new(0, 10, 1, -60)
UI.ProfileCard.Size = UDim2.new(1, -21, 0, 48)
UI.ProfileCard.ZIndex = 6

do
    local ProfileCorner = Instance.new("UICorner")
    ProfileCorner.CornerRadius = UDim.new(0, 9)
    ProfileCorner.Parent = UI.ProfileCard
end

UI.ProfileStroke = Instance.new("UIStroke")
UI.ProfileStroke.Color = THEME.Border
UI.ProfileStroke.Thickness = 1
UI.ProfileStroke.Parent = UI.ProfileCard

UI.AvatarFrame = Instance.new("Frame")
UI.AvatarFrame.Parent = UI.ProfileCard
UI.AvatarFrame.BackgroundColor3 = THEME.Elevated
UI.AvatarFrame.Position = UDim2.new(0, 8, 0.5, -15)
UI.AvatarFrame.Size = UDim2.new(0, 30, 0, 30)
UI.AvatarFrame.ZIndex = 7

do
    local AvatarCorner = Instance.new("UICorner")
    AvatarCorner.CornerRadius = UDim.new(1, 0)
    AvatarCorner.Parent = UI.AvatarFrame

    local AvatarImg = Instance.new("ImageLabel")
    AvatarImg.Parent = UI.AvatarFrame
    AvatarImg.BackgroundTransparency = 1
    AvatarImg.Size = UDim2.new(1, 0, 1, 0)
    AvatarImg.ScaleType = Enum.ScaleType.Crop
    AvatarImg.ZIndex = 8
    if LocalPlayer and LocalPlayer.UserId and LocalPlayer.UserId > 0 then
        AvatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100"
    end

    local AvatarImgCorner = Instance.new("UICorner")
    AvatarImgCorner.CornerRadius = UDim.new(1, 0)
    AvatarImgCorner.Parent = AvatarImg
end

UI.OnlineDot = Instance.new("Frame")
UI.OnlineDot.Parent = UI.AvatarFrame
UI.OnlineDot.BackgroundColor3 = THEME.Success
UI.OnlineDot.Position = UDim2.new(1, -7, 1, -7)
UI.OnlineDot.Size = UDim2.new(0, 8, 0, 8)
UI.OnlineDot.ZIndex = 9

do
    local OnlineDotCorner = Instance.new("UICorner")
    OnlineDotCorner.CornerRadius = UDim.new(1, 0)
    OnlineDotCorner.Parent = UI.OnlineDot
end

UI.OnlineDotStroke = Instance.new("UIStroke")
UI.OnlineDotStroke.Color = THEME.Card
UI.OnlineDotStroke.Thickness = 1.5
UI.OnlineDotStroke.Parent = UI.OnlineDot

UI.PlayerNameLabel = Instance.new("TextLabel")
UI.PlayerNameLabel.Parent = UI.ProfileCard
UI.PlayerNameLabel.BackgroundTransparency = 1
UI.PlayerNameLabel.Position = UDim2.new(0, 46, 0, 8)
UI.PlayerNameLabel.Size = UDim2.new(1, -54, 0, 16)
UI.PlayerNameLabel.Font = Enum.Font.GothamBold
UI.PlayerNameLabel.Text = (LocalPlayer and LocalPlayer.DisplayName) or "Player"
UI.PlayerNameLabel.TextColor3 = THEME.TextPrimary
UI.PlayerNameLabel.TextSize = 11
UI.PlayerNameLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.PlayerNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
UI.PlayerNameLabel.ZIndex = 7

UI.KeybindHintLabel = Instance.new("TextLabel")
UI.KeybindHintLabel.Parent = UI.ProfileCard
UI.KeybindHintLabel.BackgroundTransparency = 1
UI.KeybindHintLabel.Position = UDim2.new(0, 46, 0, 25)
UI.KeybindHintLabel.Size = UDim2.new(1, -54, 0, 14)
UI.KeybindHintLabel.Font = Enum.Font.Gotham
UI.KeybindHintLabel.Text = "RightShift"
UI.KeybindHintLabel.TextColor3 = THEME.TextMuted
UI.KeybindHintLabel.TextSize = 10
UI.KeybindHintLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.KeybindHintLabel.ZIndex = 7

-- -------------------------------------------------------------
-- [ TOP HEADER BAR (CORNER-SAFE TR) ]
-- -------------------------------------------------------------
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
UI.ActiveTabHeaderLabel.Position = UDim2.new(0, 20, 0, 0)
UI.ActiveTabHeaderLabel.Size = UDim2.new(1, -340, 1, 0)
UI.ActiveTabHeaderLabel.Font = Enum.Font.GothamBold
UI.ActiveTabHeaderLabel.Text = "Races"
UI.ActiveTabHeaderLabel.TextColor3 = THEME.TextPrimary
UI.ActiveTabHeaderLabel.TextSize = 13
UI.ActiveTabHeaderLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.ActiveTabHeaderLabel.TextTruncate = Enum.TextTruncate.AtEnd
UI.ActiveTabHeaderLabel.ZIndex = 6

-- Search Input Pill
UI.SearchBoxFrame = Instance.new("Frame")
UI.SearchBoxFrame.Name = "SearchBoxFrame"
UI.SearchBoxFrame.Parent = UI.TopBar
UI.SearchBoxFrame.BackgroundColor3 = THEME.Card
UI.SearchBoxFrame.AnchorPoint = Vector2.new(1, 0.5)
UI.SearchBoxFrame.Position = UDim2.new(1, -124, 0.5, 0)
UI.SearchBoxFrame.Size = UDim2.new(0, 190, 0, 30)
UI.SearchBoxFrame.ZIndex = 6

do
    local SearchCorner = Instance.new("UICorner")
    SearchCorner.CornerRadius = UDim.new(0, 7)
    SearchCorner.Parent = UI.SearchBoxFrame
end

UI.SearchStroke = Instance.new("UIStroke")
UI.SearchStroke.Color = THEME.Border
UI.SearchStroke.Thickness = 1
UI.SearchStroke.Parent = UI.SearchBoxFrame

UI.SearchIcon = IconEngine.Create("search", UI.SearchBoxFrame, 13, THEME.TextMuted, 7)
UI.SearchIcon.AnchorPoint = Vector2.new(0, 0.5)
UI.SearchIcon.Position = UDim2.new(0, 10, 0.5, 0)

UI.SearchInput = Instance.new("TextBox")
UI.SearchInput.Name = "SearchInput"
UI.SearchInput.Parent = UI.SearchBoxFrame
UI.SearchInput.BackgroundTransparency = 1
UI.SearchInput.Position = UDim2.new(0, 29, 0, 0)
UI.SearchInput.Size = UDim2.new(1, -36, 1, 0)
UI.SearchInput.Font = Enum.Font.Gotham
UI.SearchInput.PlaceholderText = "Search..."
UI.SearchInput.PlaceholderColor3 = THEME.TextMuted
UI.SearchInput.Text = ""
UI.SearchInput.TextColor3 = THEME.TextPrimary
UI.SearchInput.TextSize = 11
UI.SearchInput.TextXAlignment = Enum.TextXAlignment.Left
UI.SearchInput.ClearTextOnFocus = false
UI.SearchInput.ZIndex = 7

UI.SearchInput.Focused:Connect(function()
    TweenService:Create(UI.SearchStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
    IconEngine.SetColor(UI.SearchIcon, THEME.TextPrimary, true)
end)
UI.SearchInput.FocusLost:Connect(function()
    TweenService:Create(UI.SearchStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
    IconEngine.SetColor(UI.SearchIcon, THEME.TextMuted, true)
end)

-- Window Control Buttons (Minimize, Maximize, Close)
local function CreateWindowControl(name, iconName, rightOffset, isDanger)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Parent = UI.TopBar
    btn.BackgroundColor3 = THEME.Card
    btn.BackgroundTransparency = 1
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -rightOffset, 0.5, 0)
    btn.Size = UDim2.new(0, 28, 0, 28)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 7

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = isDanger and THEME.Danger or THEME.BorderBright
    stroke.Thickness = 1
    stroke.Transparency = 1
    stroke.Parent = btn

    local icon = IconEngine.Create(iconName, btn, 12, THEME.TextSecondary, 8)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.new(0.5, 0, 0.5, 0)

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TWEEN_FAST, {
            BackgroundTransparency = 0,
            BackgroundColor3 = isDanger and THEME.DangerSurface or THEME.CardHover
        }):Play()
        TweenService:Create(stroke, TWEEN_FAST, {
            Color = isDanger and THEME.Danger or THEME.BorderBright,
            Transparency = isDanger and 0.35 or 0.5
        }):Play()
        IconEngine.SetColor(icon, isDanger and THEME.Danger or THEME.TextPrimary, true)
    end)

    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
        TweenService:Create(stroke, TWEEN_FAST, {Transparency = 1}):Play()
        IconEngine.SetColor(icon, THEME.TextSecondary, true)
    end)

    return btn, icon, stroke
end

UI.MinimizeBtn, UI.MinimizeIcon, UI.MinimizeStroke = CreateWindowControl("MinimizeBtn", "minimize", 82, false)
UI.MaximizeBtn, UI.MaximizeIcon, UI.MaximizeStroke = CreateWindowControl("MaximizeBtn", "maximize", 48, false)
UI.CloseBtn, UI.CloseIcon, UI.CloseStroke = CreateWindowControl("CloseBtn", "close", 14, true)

UI.MinimizeBtn.MouseButton1Click:Connect(ToggleGuiState)
UI.CloseBtn.MouseButton1Click:Connect(ToggleGuiState)

UpdateResponsiveTopBar = function()
    local topBarW = isWindowMaximized
        and (GetViewportSize().X - 20 - SIDEBAR_WIDTH)
        or (savedWindowSize.X.Offset - SIDEBAR_WIDTH)
    local searchW = math.clamp(math.floor(topBarW - 255), 110, 210)
    UI.SearchBoxFrame.Size = UDim2.new(0, searchW, 0, 30)
    UI.ActiveTabHeaderLabel.Size = UDim2.new(1, -(150 + searchW), 1, 0)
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
        UI.MaximizeIcon = IconEngine.Create("maximize", UI.MaximizeBtn, 12, THEME.TextPrimary, 8)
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
        UI.MaximizeIcon = IconEngine.Create("restore", UI.MaximizeBtn, 12, THEME.TextPrimary, 8)
    end
    UI.MaximizeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    UI.MaximizeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
end)

-- -------------------------------------------------------------
-- [ MAIN CONTENT CANVAS (CORNER-SAFE BR) ]
-- -------------------------------------------------------------
UI.ContentFrame = Instance.new("Frame")
UI.ContentFrame.Name = "ContentFrame"
UI.ContentFrame.Parent = UI.MainFrame
UI.ContentFrame.BackgroundTransparency = 1
UI.ContentFrame.BorderSizePixel = 0
UI.ContentFrame.Position = UDim2.new(0, SIDEBAR_WIDTH, 0, HEADER_HEIGHT)
UI.ContentFrame.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, -HEADER_HEIGHT)
UI.ContentFrame.ZIndex = 3

UI.ContentBg = CreateCornerSafeSurface(UI.ContentFrame, THEME.Canvas, WINDOW_RADIUS, {
    TL = false,
    TR = false,
    BL = false,
    BR = true,
}, 2)

UI.PageHeaderBlock = Instance.new("Frame")
UI.PageHeaderBlock.Parent = UI.ContentFrame
UI.PageHeaderBlock.BackgroundTransparency = 1
UI.PageHeaderBlock.Position = UDim2.new(0, 22, 0, 16)
UI.PageHeaderBlock.Size = UDim2.new(1, -44, 0, 48)
UI.PageHeaderBlock.ZIndex = 4

UI.PageTitleLabel = Instance.new("TextLabel")
UI.PageTitleLabel.Name = "PageTitleLabel"
UI.PageTitleLabel.Parent = UI.PageHeaderBlock
UI.PageTitleLabel.BackgroundTransparency = 1
UI.PageTitleLabel.Position = UDim2.new(0, 0, 0, 0)
UI.PageTitleLabel.Size = UDim2.new(1, 0, 0, 26)
UI.PageTitleLabel.Font = Enum.Font.GothamBold
UI.PageTitleLabel.Text = "Races"
UI.PageTitleLabel.TextColor3 = THEME.TextPrimary
UI.PageTitleLabel.TextSize = 21
UI.PageTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.PageTitleLabel.ZIndex = 5

UI.PageSubLabel = Instance.new("TextLabel")
UI.PageSubLabel.Name = "PageSubLabel"
UI.PageSubLabel.Parent = UI.PageHeaderBlock
UI.PageSubLabel.BackgroundTransparency = 1
UI.PageSubLabel.Position = UDim2.new(0, 0, 0, 28)
UI.PageSubLabel.Size = UDim2.new(1, 0, 0, 16)
UI.PageSubLabel.Font = Enum.Font.Gotham
UI.PageSubLabel.Text = "Unlock race paths and automate Quincy quests."
UI.PageSubLabel.TextColor3 = THEME.TextSecondary
UI.PageSubLabel.TextSize = 11
UI.PageSubLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.PageSubLabel.ZIndex = 5

UI.PageScroll = Instance.new("ScrollingFrame")
UI.PageScroll.Name = "PageScroll"
UI.PageScroll.Parent = UI.ContentFrame
UI.PageScroll.BackgroundTransparency = 1
UI.PageScroll.BorderSizePixel = 0
UI.PageScroll.Position = UDim2.new(0, 22, 0, 72)
UI.PageScroll.Size = UDim2.new(1, -34, 1, -86)
UI.PageScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.PageScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.PageScroll.ScrollBarThickness = 3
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
    PagePadding.PaddingBottom = UDim.new(0, 14)
    PagePadding.PaddingRight = UDim.new(0, 10)
end

-- -------------------------------------------------------------
-- [ TAB REGISTRY & PAGE RENDERING ENGINE ]
-- -------------------------------------------------------------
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
    if type(stateKey) == "string" and (vt == "string" or vt == "number" or vt == "boolean") then
        dropdownStore.pending[stateKey] = val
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

    -- Keep prior custom toggle states until their controls register in this session.
    for stateKey, enabled in pairs(pendingSavedToggleStates) do
        if type(stateKey) == "string" and enabled == true then
            activeToggles[stateKey] = true
        end
    end

    -- Save API-created toggles that are ON.
    for stateKey in pairs(apiToggleKeys) do
        if toggleStates[stateKey] == true then
            activeToggles[stateKey] = true
        end
    end

    -- Save Dropdown selections (prior unregistered + active API dropdowns).
    local savedDropdowns = {}
    for stateKey, val in pairs(dropdownStore.pending) do
        local vt = type(val)
        if type(stateKey) == "string" and (vt == "string" or vt == "number" or vt == "boolean") then
            savedDropdowns[stateKey] = val
        end
    end
    for stateKey, val in pairs(dropdownStore.values) do
        local vt = type(val)
        if type(stateKey) == "string" and (vt == "string" or vt == "number" or vt == "boolean") then
            savedDropdowns[stateKey] = val
        end
    end

    -- Save UI preferences: Theme, Transparent Background, Notifications, Toggle Key & 3D Winter layers.
    local winterState = (Winter3D and type(Winter3D.GetState) == "function") and Winter3D.GetState() or {}
    local uiSettings = {
        Theme = currentThemeName,
        TransparentBackground = transparentBgEnabled == true,
        DisableNotifications = notificationsDisabled == true,
        ToggleKey = (typeof(windowToggleKey) == "EnumItem") and windowToggleKey.Name or "RightShift",
        SnowBank = winterState.SnowBank == true,
        FallingSnow = winterState.FallingSnow == true,
        Snowman = winterState.Snowman == true,
    }

    local data = {
        Version = 3,
        Toggles = activeToggles,
        Dropdowns = savedDropdowns,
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
}

-- Build all tab configs from modular TabModules
RegisteredTabs = {}
CreateNavSectionTitle("Modules", 1)
CreateNavSectionTitle("System", 10)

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

-- Remove legacy states belonging to built-in UI/settings toggles.
for tabName, tabConfig in pairs(RegisteredTabs) do
    for _, item in ipairs(tabConfig.Items or {}) do
        if item.toggle == true and type(item.title) == "string" then
            local stateKey = tabName .. ":" .. item.title
            toggleStates[stateKey] = nil
            pendingSavedToggleStates[stateKey] = nil
        end
    end
end

local navGamesItem = CreateNavItem("Supported Games", "games", 11)

local function ClearPageRows()
    for _, child in ipairs(UI.PageScroll:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("TextButton") then
            child:Destroy()
        end
    end
end

local function CreateSectionHeader(text, order)
    local wrap = Instance.new("Frame")
    wrap.Name = "Section_" .. text
    wrap.LayoutOrder = order
    wrap.Parent = UI.PageScroll
    wrap.BackgroundTransparency = 1
    wrap.Size = UDim2.new(1, 0, 0, 26)
    wrap.ZIndex = 5

    local lbl = Instance.new("TextLabel")
    lbl.Parent = wrap
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 2, 0, 6)
    lbl.Size = UDim2.new(0, 200, 0, 16)
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = string.upper(text)
    lbl.TextColor3 = THEME.TextMuted
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6

    local line = Instance.new("Frame")
    line.Parent = wrap
    line.BackgroundColor3 = THEME.Border
    line.BorderSizePixel = 0
    line.Position = UDim2.new(0, 0, 1, -1)
    line.Size = UDim2.new(1, 0, 0, 1)
    line.ZIndex = 5
end

local function CreateFeatureRow(definition, order)
    local isCompact = definition.compact == true
    local isSegmented = type(definition.segmented) == "table"
    local isDropdown = type(definition.dropdown) == "table"
    local isKeybind = definition.keybind == true
    local rowHeight = isCompact and 46 or 66

    local row = Instance.new((isSegmented or isDropdown) and "Frame" or "TextButton")
    row.Name = "Row_" .. definition.title
    row.LayoutOrder = order
    row.Parent = UI.PageScroll
    row.BackgroundColor3 = THEME.Card
    row.BackgroundTransparency = GetCardTransparency(false)
    row.BorderSizePixel = 0
    row.Size = UDim2.new(1, 0, 0, rowHeight)
    row.ZIndex = 5
    if row:IsA("TextButton") then
        row.Text = ""
        row.AutoButtonColor = false
    end

    local rowCorner = Instance.new("UICorner")
    rowCorner.CornerRadius = UDim.new(0, 9)
    rowCorner.Parent = row

    local rowStroke = Instance.new("UIStroke")
    rowStroke.Color = THEME.Border
    rowStroke.Thickness = 1
    rowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    rowStroke.Parent = row

    local rightReserve = (isSegmented or isKeybind or isDropdown) and 194 or 108

    local title = Instance.new("TextLabel")
    title.Parent = row
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 16, 0, isCompact and 0 or 12)
    title.Size = UDim2.new(1, -rightReserve, 0, isCompact and rowHeight or 20)
    title.Font = Enum.Font.GothamMedium
    title.Text = definition.title
    title.TextColor3 = THEME.TextPrimary
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.ZIndex = 6

    if not isCompact then
        local desc = Instance.new("TextLabel")
        desc.Parent = row
        desc.BackgroundTransparency = 1
        desc.Position = UDim2.new(0, 16, 0, 34)
        desc.Size = UDim2.new(1, -rightReserve, 0, 18)
        desc.Font = Enum.Font.Gotham
        desc.Text = definition.description or ""
        desc.TextColor3 = THEME.TextSecondary
        desc.TextSize = 11
        desc.TextXAlignment = Enum.TextXAlignment.Left
        desc.TextTruncate = Enum.TextTruncate.AtEnd
        desc.ZIndex = 6
    end

    row.MouseEnter:Connect(function()
        TweenService:Create(row, TWEEN_FAST, {
            BackgroundColor3 = THEME.CardHover,
            BackgroundTransparency = GetCardTransparency(true)
        }):Play()
        TweenService:Create(rowStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
    end)

    row.MouseLeave:Connect(function()
        TweenService:Create(row, TWEEN_FAST, {
            BackgroundColor3 = THEME.Card,
            BackgroundTransparency = GetCardTransparency(false)
        }):Play()
        TweenService:Create(rowStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
    end)

    if isDropdown then
        local options = definition.dropdown
        local selectedValue = definition.selectedValue
        local selectedLabel = definition.selectedLabel or tostring(selectedValue or "Select...")
        local isOpen = false

        local selector = Instance.new("TextButton")
        selector.Name = "DropdownSelector"
        selector.Parent = row
        selector.AnchorPoint = Vector2.new(1, 0.5)
        selector.Position = UDim2.new(1, -14, 0, 33)
        selector.Size = UDim2.new(0, 164, 0, 32)
        selector.BackgroundColor3 = THEME.Elevated
        selector.BorderSizePixel = 0
        selector.Text = ""
        selector.AutoButtonColor = false
        selector.ZIndex = 7

        local selectorCorner = Instance.new("UICorner")
        selectorCorner.CornerRadius = UDim.new(0, 7)
        selectorCorner.Parent = selector

        local selectorStroke = Instance.new("UIStroke")
        selectorStroke.Color = THEME.Border
        selectorStroke.Thickness = 1
        selectorStroke.Parent = selector

        local valueLabel = Instance.new("TextLabel")
        valueLabel.Parent = selector
        valueLabel.BackgroundTransparency = 1
        valueLabel.Position = UDim2.new(0, 10, 0, 0)
        valueLabel.Size = UDim2.new(1, -32, 1, 0)
        valueLabel.Font = Enum.Font.GothamMedium
        valueLabel.Text = selectedLabel
        valueLabel.TextColor3 = THEME.TextPrimary
        valueLabel.TextSize = 11
        valueLabel.TextXAlignment = Enum.TextXAlignment.Left
        valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
        valueLabel.ZIndex = 8

        local arrow = IconEngine.Create("chevron", selector, 11, THEME.TextSecondary, 8)
        arrow.AnchorPoint = Vector2.new(1, 0.5)
        arrow.Position = UDim2.new(1, -9, 0.5, 0)

        local optionList = Instance.new("ScrollingFrame")
        optionList.Name = "DropdownOptions"
        optionList.Parent = row
        optionList.Position = UDim2.new(0, 12, 0, 66)
        optionList.Size = UDim2.new(1, -24, 0, 0)
        optionList.BackgroundColor3 = THEME.Elevated
        optionList.BorderSizePixel = 0
        optionList.ScrollBarThickness = 3
        optionList.ScrollBarImageColor3 = THEME.BorderBright
        optionList.CanvasSize = UDim2.new(0, 0, 0, #options * 30)
        optionList.AutomaticCanvasSize = Enum.AutomaticSize.None
        optionList.Visible = false
        optionList.ZIndex = 20

        local listCorner = Instance.new("UICorner")
        listCorner.CornerRadius = UDim.new(0, 7)
        listCorner.Parent = optionList

        local listStroke = Instance.new("UIStroke")
        listStroke.Color = THEME.Border
        listStroke.Thickness = 1
        listStroke.Parent = optionList

        local listLayout = Instance.new("UIListLayout")
        listLayout.Padding = UDim.new(0, 1)
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent = optionList

        local listPadding = Instance.new("UIPadding")
        listPadding.PaddingTop = UDim.new(0, 3)
        listPadding.PaddingBottom = UDim.new(0, 3)
        listPadding.PaddingLeft = UDim.new(0, 3)
        listPadding.PaddingRight = UDim.new(0, 3)
        listPadding.Parent = optionList

        for index, option in ipairs(options) do
            local optionButton = Instance.new("TextButton")
            optionButton.Name = "DropdownOption_" .. tostring(index)
            optionButton.LayoutOrder = index
            optionButton.Parent = optionList
            optionButton.Size = UDim2.new(1, -6, 0, 28)
            optionButton.BackgroundColor3 = THEME.Card
            optionButton.BackgroundTransparency = 1
            optionButton.BorderSizePixel = 0
            optionButton.Text = ""
            optionButton.AutoButtonColor = false
            optionButton.ZIndex = 21

            local optionText = Instance.new("TextLabel")
            optionText.Parent = optionButton
            optionText.BackgroundTransparency = 1
            optionText.Position = UDim2.new(0, 9, 0, 0)
            optionText.Size = UDim2.new(1, -18, 1, 0)
            optionText.Font = Enum.Font.Gotham
            optionText.Text = option.label
            optionText.TextColor3 = option.value == selectedValue and THEME.Accent or THEME.TextSecondary
            optionText.TextSize = 11
            optionText.TextXAlignment = Enum.TextXAlignment.Left
            optionText.ZIndex = 22

            optionButton.MouseEnter:Connect(function()
                optionButton.BackgroundTransparency = 0
                optionText.TextColor3 = THEME.TextPrimary
            end)
            optionButton.MouseLeave:Connect(function()
                optionButton.BackgroundTransparency = 1
                optionText.TextColor3 = option.value == selectedValue and THEME.Accent or THEME.TextSecondary
            end)
            optionButton.MouseButton1Click:Connect(function()
                selectedValue = option.value
                selectedLabel = option.label
                definition.selectedValue = selectedValue
                definition.selectedLabel = selectedLabel
                valueLabel.Text = selectedLabel
                if type(definition.stateKey) == "string" then
                    local vt = type(selectedValue)
                    dropdownStore.values[definition.stateKey] = (vt == "string" or vt == "number" or vt == "boolean") and selectedValue or selectedLabel
                    dropdownStore.pending[definition.stateKey] = nil
                    if SaveSettings then
                        SaveSettings()
                    end
                end
                isOpen = false
                local closeList = TweenService:Create(optionList, TWEEN_SMOOTH, {
                    Size = UDim2.new(1, -24, 0, 0)
                })
                TweenService:Create(row, TWEEN_SMOOTH, {
                    Size = UDim2.new(1, 0, 0, rowHeight)
                }):Play()
                closeList:Play()
                closeList.Completed:Connect(function()
                    if not isOpen and optionList.Parent then
                        optionList.Visible = false
                    end
                end)
                TweenService:Create(selectorStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
                TweenService:Create(arrow, TWEEN_SMOOTH, {Rotation = 0}):Play()
                if type(definition.onSelect) == "function" then
                    task.spawn(definition.onSelect, selectedValue, index)
                end
                for _, child in ipairs(optionList:GetChildren()) do
                    if child:IsA("TextButton") then
                        local label = child:FindFirstChildOfClass("TextLabel")
                        if label then
                            label.TextColor3 = child.Name == "DropdownOption_" .. tostring(index) and THEME.Accent or THEME.TextSecondary
                        end
                    end
                end
            end)
        end

        selector.MouseButton1Click:Connect(function()
            isOpen = not isOpen
            local visibleCount = math.min(#options, 5)
            local listHeight = visibleCount * 29 + 7

            if isOpen then
                optionList.Visible = true
                optionList.Size = UDim2.new(1, -24, 0, 0)
                TweenService:Create(optionList, TWEEN_SMOOTH, {
                    Size = UDim2.new(1, -24, 0, listHeight)
                }):Play()
                TweenService:Create(row, TWEEN_SMOOTH, {
                    Size = UDim2.new(1, 0, 0, rowHeight + listHeight + 8)
                }):Play()
            else
                local closeList = TweenService:Create(optionList, TWEEN_SMOOTH, {
                    Size = UDim2.new(1, -24, 0, 0)
                })
                TweenService:Create(row, TWEEN_SMOOTH, {
                    Size = UDim2.new(1, 0, 0, rowHeight)
                }):Play()
                closeList:Play()
                closeList.Completed:Connect(function()
                    if not isOpen and optionList.Parent then
                        optionList.Visible = false
                    end
                end)
            end

            TweenService:Create(selectorStroke, TWEEN_FAST, {
                Color = isOpen and THEME.Accent or THEME.Border
            }):Play()
            TweenService:Create(arrow, TWEEN_SMOOTH, {
                Rotation = isOpen and 180 or 0
            }):Play()
            IconEngine.SetColor(arrow, isOpen and THEME.Accent or THEME.TextSecondary, true)
        end)

    elseif isSegmented then
        local options = definition.segmented
        local optionCount = math.max(#options, 1)
        local segWidth = 164

        local segHolder = Instance.new("Frame")
        segHolder.Name = "SegmentedControl"
        segHolder.Parent = row
        segHolder.BackgroundColor3 = THEME.Elevated
        segHolder.AnchorPoint = Vector2.new(1, 0.5)
        segHolder.Position = UDim2.new(1, -14, 0.5, 0)
        segHolder.Size = UDim2.new(0, segWidth, 0, 32)
        segHolder.ZIndex = 6

        local segCorner = Instance.new("UICorner")
        segCorner.CornerRadius = UDim.new(0, 8)
        segCorner.Parent = segHolder

        local segStroke = Instance.new("UIStroke")
        segStroke.Color = THEME.Border
        segStroke.Thickness = 1
        segStroke.Parent = segHolder

        local segPadding = Instance.new("UIPadding")
        segPadding.Parent = segHolder
        segPadding.PaddingTop = UDim.new(0, 3)
        segPadding.PaddingBottom = UDim.new(0, 3)
        segPadding.PaddingLeft = UDim.new(0, 3)
        segPadding.PaddingRight = UDim.new(0, 3)

        local segLayout = Instance.new("UIListLayout")
        segLayout.Parent = segHolder
        segLayout.FillDirection = Enum.FillDirection.Horizontal
        segLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        segLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        segLayout.Padding = UDim.new(0, 3)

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

        local btnWidth = math.floor((segWidth - 6 - (optionCount - 1) * 3) / optionCount)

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
            optCorner.CornerRadius = UDim.new(0, 6)
            optCorner.Parent = optBtn

            local swatch = Instance.new("Frame")
            swatch.Parent = optBtn
            swatch.BackgroundColor3 = opt.swatch or THEME.Accent
            swatch.AnchorPoint = Vector2.new(0, 0.5)
            swatch.Position = UDim2.new(0, 10, 0.5, 0)
            swatch.Size = UDim2.new(0, 10, 0, 10)
            swatch.ZIndex = 8

            local swatchCorner = Instance.new("UICorner")
            swatchCorner.CornerRadius = UDim.new(1, 0)
            swatchCorner.Parent = swatch

            local swatchStroke = Instance.new("UIStroke")
            swatchStroke.Color = THEME.BorderBright
            swatchStroke.Thickness = 1
            swatchStroke.Parent = swatch

            local optLabel = Instance.new("TextLabel")
            optLabel.Parent = optBtn
            optLabel.BackgroundTransparency = 1
            optLabel.Position = UDim2.new(0, 26, 0, 0)
            optLabel.Size = UDim2.new(1, -30, 1, 0)
            optLabel.Font = Enum.Font.GothamBold
            optLabel.Text = opt.label
            optLabel.TextColor3 = THEME.TextSecondary
            optLabel.TextSize = 11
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

    elseif definition.toggle then
        local track = Instance.new("Frame")
        track.Name = "ToggleTrack"
        track.Parent = row
        track.AnchorPoint = Vector2.new(1, 0.5)
        track.Position = UDim2.new(1, -16, 0.5, 0)
        track.Size = UDim2.new(0, 44, 0, 24)
        track.BackgroundColor3 = THEME.Elevated
        track.ZIndex = 6

        local trackCorner = Instance.new("UICorner")
        trackCorner.CornerRadius = UDim.new(1, 0)
        trackCorner.Parent = track

        local trackStroke = Instance.new("UIStroke")
        trackStroke.Color = THEME.BorderBright
        trackStroke.Thickness = 1
        trackStroke.Parent = track

        local knob = Instance.new("Frame")
        knob.Name = "Knob"
        knob.Parent = track
        knob.AnchorPoint = Vector2.new(0, 0.5)
        knob.Position = UDim2.new(0, 3, 0.5, 0)
        knob.Size = UDim2.new(0, 18, 0, 18)
        knob.BackgroundColor3 = THEME.TextSecondary
        knob.ZIndex = 7

        local knobCorner = Instance.new("UICorner")
        knobCorner.CornerRadius = UDim.new(1, 0)
        knobCorner.Parent = knob

        local stateKey = activePage .. ":" .. definition.title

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
                Position = enabled and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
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
    else
        local actionPill = Instance.new("Frame")
        actionPill.Parent = row
        actionPill.AnchorPoint = Vector2.new(1, 0.5)
        actionPill.Position = UDim2.new(1, -14, 0.5, 0)
        actionPill.Size = UDim2.new(0, isKeybind and 88 or 36, 0, 28)
        actionPill.BackgroundColor3 = THEME.Elevated
        actionPill.ZIndex = 6

        local pillCorner = Instance.new("UICorner")
        pillCorner.CornerRadius = UDim.new(0, 6)
        pillCorner.Parent = actionPill

        local pillStroke = Instance.new("UIStroke")
        pillStroke.Color = THEME.Border
        pillStroke.Thickness = 1
        pillStroke.Parent = actionPill

        local actionText = Instance.new("TextLabel")
        actionText.Parent = actionPill
        actionText.BackgroundTransparency = 1
        actionText.Position = UDim2.new(0, 8, 0, 0)
        actionText.Size = UDim2.new(1, -16, 1, 0)
        actionText.Font = Enum.Font.GothamBold
        actionText.Text = isKeybind and windowToggleKey.Name or ""
        actionText.TextColor3 = THEME.TextPrimary
        actionText.TextSize = 11
        actionText.TextXAlignment = Enum.TextXAlignment.Center
        actionText.Visible = isKeybind
        actionText.ZIndex = 7
        if isKeybind then
            keybindValueLabel = actionText
        end

        local actionIcon = not isKeybind and IconEngine.Create("refresh", actionPill, 14, THEME.TextSecondary, 7) or nil
        if actionIcon then
            actionIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            actionIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        end

        row.MouseEnter:Connect(function()
            TweenService:Create(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Accent}):Play()
            if isKeybind then
                TweenService:Create(actionText, TWEEN_FAST, {TextColor3 = THEME.AccentInverse}):Play()
            elseif actionIcon then
                IconEngine.SetColor(actionIcon, THEME.AccentInverse, true)
            end
        end)

        row.MouseLeave:Connect(function()
            TweenService:Create(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Elevated}):Play()
            if isKeybind then
                TweenService:Create(actionText, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
            elseif actionIcon then
                IconEngine.SetColor(actionIcon, THEME.TextSecondary, true)
            end
        end)

        row.MouseButton1Click:Connect(function()
            if isKeybind then
                isCapturingWindowToggleKey = true
                actionText.Text = "Press key..."
                ShowNotification("Press any keyboard key to set the GUI toggle shortcut.", "Settings", THEME.Accent)
            elseif type(definition.onClick) == "function" then
                task.spawn(definition.onClick)
            end
        end)
    end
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
        TweenService:Create(item.Stroke, TWEEN_FAST, {
            Color = THEME.Border,
            Transparency = selected and 0.15 or 1
        }):Play()
        TweenService:Create(item.ActiveBar, TWEEN_SMOOTH, {
            BackgroundColor3 = THEME.Accent,
            Size = selected and UDim2.new(0, 3, 0, 16) or UDim2.new(0, 3, 0, 0)
        }):Play()
        TweenService:Create(item.Label, TWEEN_FAST, {
            TextColor3 = selected and THEME.TextPrimary or THEME.TextSecondary
        }):Play()
        IconEngine.SetColor(item.Icon, selected and THEME.Accent or THEME.TextSecondary, true)
    end
end

local function RenderCurrentPage(filterQuery)
    ClearPageRows()
    UI.PageScroll.CanvasPosition = Vector2.new(0, 0)

    local query = string.lower(filterQuery or "")
    local tabConfig = RegisteredTabs[activePage]
    local defs = (tabConfig and tabConfig.Items) or {}
    local shownCount = 0

    for order, def in ipairs(defs) do
        if def.section then
            if query == "" then
                CreateSectionHeader(def.section, order)
            end
        else
            local titleMatch = string.find(string.lower(def.title or ""), query, 1, true)
            local descMatch = string.find(string.lower(def.description or ""), query, 1, true)
            if query == "" or titleMatch or descMatch then
                CreateFeatureRow(def, order)
                shownCount = shownCount + 1
            end
        end
    end

    if shownCount == 0 and query ~= "" then
        local empty = Instance.new("TextLabel")
        empty.Parent = UI.PageScroll
        empty.BackgroundTransparency = 1
        empty.Size = UDim2.new(1, 0, 0, 64)
        empty.Font = Enum.Font.GothamMedium
        empty.Text = 'No features matching "' .. filterQuery .. '"'
        empty.TextColor3 = THEME.TextMuted
        empty.TextSize = 12
        empty.ZIndex = 5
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

    -- Subtle upward page entrance, constrained to the visible content viewport.
    local targetPosition = UDim2.new(0, 22, 0, 72)
    UI.PageScroll.Position = UDim2.new(0, 22, 0, 82)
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
-- [ TAB: SUPPORTED GAMES (SLIDE-OVER LIVE API PANEL, CORNER-SAFE BR) ]
-- -------------------------------------------------------------
UI.GamesPanel = Instance.new("Frame")
UI.GamesPanel.Name = "GamesPanel"
UI.GamesPanel.Parent = UI.MainFrame
UI.GamesPanel.BackgroundTransparency = 1
UI.GamesPanel.BorderSizePixel = 0
UI.GamesPanel.Position = UDim2.new(1, 16, 0, HEADER_HEIGHT)
UI.GamesPanel.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, -HEADER_HEIGHT)
UI.GamesPanel.Visible = false
UI.GamesPanel.ClipsDescendants = true
UI.GamesPanel.ZIndex = 15

-- Uses ContentBg (ZIndex = 2) so 3D Snow Bank (ZIndex = 3) stays cleanly behind Supported Games cards
-- and Transparent Background never double-blends.

UI.GamesHeader = Instance.new("Frame")
UI.GamesHeader.Parent = UI.GamesPanel
UI.GamesHeader.BackgroundTransparency = 1
UI.GamesHeader.Position = UDim2.new(0, 22, 0, 16)
UI.GamesHeader.Size = UDim2.new(1, -44, 0, 48)
UI.GamesHeader.ZIndex = 16

UI.GamesTitle = Instance.new("TextLabel")
UI.GamesTitle.Parent = UI.GamesHeader
UI.GamesTitle.BackgroundTransparency = 1
UI.GamesTitle.Position = UDim2.new(0, 0, 0, 0)
UI.GamesTitle.Size = UDim2.new(1, -90, 0, 26)
UI.GamesTitle.Font = Enum.Font.GothamBold
UI.GamesTitle.Text = "Supported Games"
UI.GamesTitle.TextColor3 = THEME.TextPrimary
UI.GamesTitle.TextSize = 21
UI.GamesTitle.TextXAlignment = Enum.TextXAlignment.Left
UI.GamesTitle.ZIndex = 17

UI.GamesSub = Instance.new("TextLabel")
UI.GamesSub.Parent = UI.GamesHeader
UI.GamesSub.BackgroundTransparency = 1
UI.GamesSub.Position = UDim2.new(0, 0, 0, 28)
UI.GamesSub.Size = UDim2.new(1, -90, 0, 16)
UI.GamesSub.Font = Enum.Font.Gotham
UI.GamesSub.Text = "Live directory fetched from YanzHub API."
UI.GamesSub.TextColor3 = THEME.TextSecondary
UI.GamesSub.TextSize = 11
UI.GamesSub.TextXAlignment = Enum.TextXAlignment.Left
UI.GamesSub.ZIndex = 17

UI.RefreshBtn = Instance.new("TextButton")
UI.RefreshBtn.Name = "RefreshBtn"
UI.RefreshBtn.Parent = UI.GamesHeader
UI.RefreshBtn.BackgroundColor3 = THEME.Card
UI.RefreshBtn.AnchorPoint = Vector2.new(1, 0.5)
UI.RefreshBtn.Position = UDim2.new(1, 0, 0.5, 0)
UI.RefreshBtn.Size = UDim2.new(0, 32, 0, 32)
UI.RefreshBtn.Text = ""
UI.RefreshBtn.AutoButtonColor = false
UI.RefreshBtn.ZIndex = 17

do
    local RefreshCorner = Instance.new("UICorner")
    RefreshCorner.CornerRadius = UDim.new(0, 7)
    RefreshCorner.Parent = UI.RefreshBtn
end

UI.RefreshStroke = Instance.new("UIStroke")
UI.RefreshStroke.Color = THEME.Border
UI.RefreshStroke.Thickness = 1
UI.RefreshStroke.Parent = UI.RefreshBtn

UI.RefreshIcon = IconEngine.Create("refresh", UI.RefreshBtn, 14, THEME.TextSecondary, 18)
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
UI.GamesScroll.Position = UDim2.new(0, 22, 0, 72)
UI.GamesScroll.Size = UDim2.new(1, -34, 1, -86)
UI.GamesScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.GamesScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.GamesScroll.ScrollBarThickness = 3
UI.GamesScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.GamesScroll.ZIndex = 16

do
    local GamesLayout = Instance.new("UIListLayout")
    GamesLayout.Parent = UI.GamesScroll
    GamesLayout.SortOrder = Enum.SortOrder.LayoutOrder
    GamesLayout.Padding = UDim.new(0, 8)

    local GamesPadding = Instance.new("UIPadding")
    GamesPadding.Parent = UI.GamesScroll
    GamesPadding.PaddingTop = UDim.new(0, 2)
    GamesPadding.PaddingBottom = UDim.new(0, 14)
    GamesPadding.PaddingRight = UDim.new(0, 10)
end

UI.GamesStatusLabel = Instance.new("TextLabel")
UI.GamesStatusLabel.Parent = UI.GamesScroll
UI.GamesStatusLabel.BackgroundTransparency = 1
UI.GamesStatusLabel.Size = UDim2.new(1, 0, 0, 40)
UI.GamesStatusLabel.Font = Enum.Font.GothamMedium
UI.GamesStatusLabel.Text = "Loading supported games..."
UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary
UI.GamesStatusLabel.TextSize = 12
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
            card.Size = UDim2.new(1, 0, 0, 68)
            card.ZIndex = 17

            local cardCorner = Instance.new("UICorner")
            cardCorner.CornerRadius = UDim.new(0, 9)
            cardCorner.Parent = card

            local cardStroke = Instance.new("UIStroke")
            cardStroke.Color = isCurrentGame and THEME.Success or THEME.Border
            cardStroke.Thickness = 1
            cardStroke.Transparency = isCurrentGame and 0.35 or 0
            cardStroke.Parent = card

            local iconWrap = Instance.new("Frame")
            iconWrap.Parent = card
            iconWrap.BackgroundColor3 = THEME.Elevated
            iconWrap.Position = UDim2.new(0, 12, 0.5, -22)
            iconWrap.Size = UDim2.new(0, 44, 0, 44)
            iconWrap.ZIndex = 18

            local iconWrapCorner = Instance.new("UICorner")
            iconWrapCorner.CornerRadius = UDim.new(0, 7)
            iconWrapCorner.Parent = iconWrap

            local fallbackGamepad = IconEngine.Create("games", iconWrap, 20, THEME.TextMuted, 19)
            fallbackGamepad.AnchorPoint = Vector2.new(0.5, 0.5)
            fallbackGamepad.Position = UDim2.new(0.5, 0, 0.5, 0)

            local iconImg = Instance.new("ImageLabel")
            iconImg.Parent = iconWrap
            iconImg.BackgroundTransparency = 1
            iconImg.Size = UDim2.new(1, 0, 1, 0)
            iconImg.ScaleType = Enum.ScaleType.Crop
            iconImg.ZIndex = 20

            local iconImgCorner = Instance.new("UICorner")
            iconImgCorner.CornerRadius = UDim.new(0, 7)
            iconImgCorner.Parent = iconImg

            Assets.LoadGameIconToLabel(iconImg, fallbackGamepad, gPlaceId, gIconUrl)

            local title = Instance.new("TextLabel")
            title.Parent = card
            title.BackgroundTransparency = 1
            title.Position = UDim2.new(0, 68, 0, 14)
            title.Size = UDim2.new(1, -172, 0, 20)
            title.Font = Enum.Font.GothamBold
            title.Text = gName
            title.TextColor3 = THEME.TextPrimary
            title.TextSize = 13
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.TextTruncate = Enum.TextTruncate.AtEnd
            title.ZIndex = 18

            local placeMeta = Instance.new("TextLabel")
            placeMeta.Parent = card
            placeMeta.BackgroundTransparency = 1
            placeMeta.Position = UDim2.new(0, 68, 0, 36)
            placeMeta.Size = UDim2.new(1, -172, 0, 16)
            placeMeta.Font = Enum.Font.Gotham
            placeMeta.Text = gPlaceId and ("Place ID: " .. tostring(gPlaceId)) or "Roblox Experience"
            placeMeta.TextColor3 = THEME.TextMuted
            placeMeta.TextSize = 10
            placeMeta.TextXAlignment = Enum.TextXAlignment.Left
            placeMeta.ZIndex = 18

            local statusPill = Instance.new("TextLabel")
            statusPill.Parent = card
            statusPill.BackgroundColor3 = THEME.Elevated
            statusPill.AnchorPoint = Vector2.new(1, 0.5)
            statusPill.Position = UDim2.new(1, -14, 0.5, 0)
            statusPill.Size = UDim2.new(0, 96, 0, 24)
            statusPill.Font = Enum.Font.GothamBold
            statusPill.Text = isCurrentGame and "● CURRENT" or string.upper(gStatus)
            statusPill.TextColor3 = isCurrentGame and THEME.Success or THEME.TextSecondary
            statusPill.TextSize = 9
            statusPill.ZIndex = 18

            local statusCorner = Instance.new("UICorner")
            statusCorner.CornerRadius = UDim.new(1, 0)
            statusCorner.Parent = statusPill
        end
    end

    if apiLoaded and shown == 0 then
        UI.GamesStatusLabel.Text = 'No games matching "' .. (filterQuery or "") .. '"'
        UI.GamesStatusLabel.TextColor3 = THEME.TextMuted
        UI.GamesStatusLabel.Visible = true
    elseif apiLoaded then
        UI.GamesStatusLabel.Visible = false
    end
end

local function LoadGamesFromAPI(forceRefresh)
    if apiLoading or (apiLoaded and not forceRefresh) then return end
    apiLoading = true

    UI.GamesStatusLabel.Text = "Loading supported games..."
    UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary
    UI.GamesStatusLabel.Visible = true

    task.spawn(function()
        local rawJson = Assets.FetchAsync(Assets.API_GAMES_URL)
        if not rawJson then
            UI.GamesStatusLabel.Text = "Failed to load API."
            UI.GamesStatusLabel.TextColor3 = THEME.Danger
            apiLoading = false
            return
        end

        local ok, data = pcall(function()
            return HttpService:JSONDecode(rawJson)
        end)

        if not ok or type(data) ~= "table" then
            UI.GamesStatusLabel.Text = "Invalid API format."
            UI.GamesStatusLabel.TextColor3 = THEME.Danger
            apiLoading = false
            return
        end

        local list = data.games or data.data or data
        if type(list) ~= "table" or #list == 0 then
            UI.GamesStatusLabel.Text = "No supported games found."
            UI.GamesStatusLabel.TextColor3 = THEME.TextMuted
            apiLoading = false
            return
        end

        cachedGamesList = list
        apiLoaded = true
        apiLoading = false
        UI.GamesSub.Text = tostring(#list) .. " experiences available via YanzHub API."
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
        UI.PageHeaderBlock.Visible = false
        UI.PageScroll.Visible = false
        UI.GamesPanel.Visible = true
        UI.ActiveTabHeaderLabel.Text = "Supported Games"
        SetSidebarSelection("Supported Games")
        LoadGamesFromAPI(false)
        TweenService:Create(UI.GamesPanel, TWEEN_SMOOTH, {
            Position = UDim2.new(0, SIDEBAR_WIDTH, 0, HEADER_HEIGHT)
        }):Play()
    else
        UI.PageHeaderBlock.Visible = true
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

-- Live Search Binding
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
    UI.ResizeHandle.Size = UDim2.new(0, 20, 0, 20)
    UI.ResizeHandle.Text = ""
    UI.ResizeHandle.AutoButtonColor = false
    UI.ResizeHandle.ZIndex = 30

    local ResizeHandleCorner = Instance.new("UICorner")
    ResizeHandleCorner.CornerRadius = UDim.new(0, math.max(WINDOW_RADIUS - 3, 4))
    ResizeHandleCorner.Parent = UI.ResizeHandle

    UI.ResizeGripIcon = IconEngine.Create("resize_grip", UI.ResizeHandle, 13, THEME.TextMuted, 31)
    UI.ResizeGripIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    UI.ResizeGripIcon.Position = UDim2.new(0.5, 1, 0.5, 1)

    UI.ResizeSizePill = Instance.new("TextLabel")
    UI.ResizeSizePill.Name = "ResizeSizePill"
    UI.ResizeSizePill.Parent = UI.MainFrame
    UI.ResizeSizePill.BackgroundColor3 = THEME.Void
    UI.ResizeSizePill.BackgroundTransparency = 1
    UI.ResizeSizePill.AnchorPoint = Vector2.new(1, 1)
    UI.ResizeSizePill.Position = UDim2.new(1, -28, 1, -8)
    UI.ResizeSizePill.Size = UDim2.new(0, 86, 0, 22)
    UI.ResizeSizePill.Font = Enum.Font.GothamBold
    UI.ResizeSizePill.Text = tostring(DEFAULT_WIDTH) .. " × " .. tostring(DEFAULT_HEIGHT)
    UI.ResizeSizePill.TextColor3 = THEME.TextPrimary
    UI.ResizeSizePill.TextSize = 10
    UI.ResizeSizePill.TextTransparency = 1
    UI.ResizeSizePill.Visible = false
    UI.ResizeSizePill.ZIndex = 30

    local ResizePillCorner = Instance.new("UICorner")
    ResizePillCorner.CornerRadius = UDim.new(0, 6)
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

            UI.ResizeSizePill.Text = tostring(math.floor(resizeStartSize.X + 0.5)) .. " × " .. tostring(math.floor(resizeStartSize.Y + 0.5))
            UI.ResizeSizePill.Visible = true
            TweenService:Create(UI.ResizeSizePill, TWEEN_FAST, {BackgroundTransparency = 0.08, TextTransparency = 0}):Play()
            TweenService:Create(UI.ResizePillStroke, TWEEN_FAST, {Transparency = 0.2}):Play()
        end
    end

    TrackConnection(UI.ResizeHandle.InputBegan:Connect(BeginResize))

    local function BeginDrag(input)
        if isWindowMaximized or isResizing then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = true
            dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
            dragStartFramePos = UI.MainFrame.Position
            TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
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
                UI.ResizeSizePill.Text = tostring(newW) .. " × " .. tostring(newH)
                UpdateResponsiveTopBar()
            end
        elseif isDragging then
            local currentMouse = Vector2.new(input.Position.X, input.Position.Y)
            local delta = currentMouse - dragStartMouse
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
            TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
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
        elseif isDragging then
            isDragging = false
            TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
        end
    end))
end

-- -------------------------------------------------------------
-- [ 3D UI-ONLY WINTER ENGINE: 3 SEPARATE LAYERED 3D SYSTEMS ]
-- -------------------------------------------------------------
-- Layer 1 (ZIndex = 3)  : SnowBankViewport   -> STRICTLY BEHIND all UI cards, ProfileCard & text!
-- Layer 2 (ZIndex = 21) : SnowmanViewport    -> Animated 3D snowman (click-through)
-- Layer 3 (ZIndex = 22) : SnowflakesViewport -> True 3D 6-pointed star snowflakes (click-through)
-- Zero objects are ever added to Workspace; each system toggles independently.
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

    -- 3 Independent ViewportFrames with strict Z-ordering
    local snowBankViewport = createLayerViewport("WinterSnowBank3D", 3)      -- BEHIND all UI content
    local snowmanViewport = createLayerViewport("WinterSnowman3D", 21)       -- Animated snowman
    local snowflakesViewport = createLayerViewport("WinterSnowflakes3D", 22) -- 3D crystal snowflakes

    local allViewports = {snowBankViewport, snowmanViewport, snowflakesViewport}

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

    -- ---------------------------------------------------------
    -- [ 1. SCULPTED 3D BOTTOM SNOW BANK (STRICTLY IN BACK LAYER Z=3) ]
    -- ---------------------------------------------------------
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

    -- ---------------------------------------------------------
    -- [ 2. ANIMATED 3D SNOWMAN (INDEPENDENT LAYER Z=21) ]
    -- ---------------------------------------------------------
    local S = SNOWMAN_SCALE
    local snowParts = {}

    local function makeSnowBall(name, size)
        local p = makeEllipsoid(snowmanModel, name, size * S, Color3.fromRGB(244, 248, 255), Enum.Material.SmoothPlastic, 0)
        table.insert(snowParts, p)
        return p
    end

    -- Compact snow cushion under the snowman's base + 3-tier sculpted snow body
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

    -- ---------------------------------------------------------
    -- [ 3. TRUE 3D 6-POINTED STAR SNOWFLAKES (INDEPENDENT LAYER Z=22) ]
    -- ---------------------------------------------------------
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

    -- Independent toggle states
    local snowBankEnabled = false
    local snowfallEnabled = false
    local snowmanEnabled = false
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
        if not (snowBankEnabled or snowfallEnabled or snowmanEnabled) then
            return
        end

        elapsed = elapsed + math.min(dt, 0.05)
        local absSize = UI.MainFrame.AbsoluteSize
        local aspect = (absSize.Y > 1) and (absSize.X / absSize.Y) or (DEFAULT_WIDTH / DEFAULT_HEIGHT)

        -- 1. Update 3D Bottom Snow Bank (Back Layer Z=3)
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

        -- 2. Update Animated 3D Snowman (Layer Z=21)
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

        -- 3. Update True 3D Falling Snowflakes & Powder Snow (Layer Z=22)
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
    end

    local function syncRenderLoop()
        local anyActive = snowBankEnabled or snowfallEnabled or snowmanEnabled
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

    updateTheme(currentThemeName)

    return {
        SnowBankViewport = snowBankViewport,
        SnowmanViewport = snowmanViewport,
        SnowflakesViewport = snowflakesViewport,
        SetSnowBankEnabled = setSnowBankEnabled,
        SetSnowfallEnabled = setSnowfallEnabled,
        SetSnowmanEnabled = setSnowmanEnabled,
        UpdateTheme = updateTheme,
        GetState = function()
            return {
                SnowBank = snowBankEnabled == true,
                FallingSnow = snowfallEnabled == true,
                Snowman = snowmanEnabled == true,
            }
        end,
    }
end)()

-- -------------------------------------------------------------
-- [ LIVE THEME & TRANSPARENT BACKGROUND ENGINE ]
-- -------------------------------------------------------------
local function SyncWindowSurfaces(animated)
    local isGlass = transparentBgEnabled
    local cardAlpha = GetCardTransparency(false)
    local surfaceAlpha = isGlass and 1 or 0
    local mainAlpha = isGlass and 0.28 or 0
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

    -- Unified Window Glass vs Corner-Safe Opaque Layers
    applyProp(UI.MainFrame, {
        BackgroundColor3 = mainColor,
        BackgroundTransparency = mainAlpha
    })
    applyProp(UI.MainStroke, {Color = THEME.Border})
    applyProp(UI.TopSpecular, {
        BackgroundColor3 = THEME.Accent,
        BackgroundTransparency = THEME.SpecularAlpha
    })

    UpdateCornerSafeSurface(UI.SidebarBg, THEME.Sidebar, animated, surfaceAlpha)
    UpdateCornerSafeSurface(UI.TopBarBg, THEME.TopBar, animated, surfaceAlpha)
    UpdateCornerSafeSurface(UI.ContentBg, THEME.Canvas, animated, surfaceAlpha)

    -- Floating Minimized Pill
    applyProp(UI.FloatingPill, {
        BackgroundColor3 = THEME.Void,
        BackgroundTransparency = isGlass and 0.22 or 0
    })
    applyProp(UI.PillStroke, {Color = THEME.BorderBright})
    applyProp(UI.PillText, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.PillDot, {BackgroundColor3 = THEME.Success})

    -- Sidebar & Brand Header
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

    for _, lbl in ipairs(navSectionLabels) do
        applyProp(lbl, {TextColor3 = THEME.TextMuted})
    end

    -- Profile Card
    applyProp(UI.ProfileCard, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.ProfileStroke, {Color = THEME.Border})
    applyProp(UI.AvatarFrame, {BackgroundColor3 = THEME.Elevated})
    applyProp(UI.OnlineDot, {BackgroundColor3 = THEME.Success})
    applyProp(UI.OnlineDotStroke, {Color = THEME.Card})
    applyProp(UI.PlayerNameLabel, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.KeybindHintLabel, {TextColor3 = THEME.TextMuted})

    -- Top Bar & Controls
    applyProp(UI.TopBarDivider, {BackgroundColor3 = THEME.Border})
    applyProp(UI.ActiveTabHeaderLabel, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.SearchBoxFrame, {
        BackgroundColor3 = THEME.Card,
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

    -- Content Canvas
    applyProp(UI.PageTitleLabel, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.PageSubLabel, {TextColor3 = THEME.TextSecondary})
    UI.PageScroll.ScrollBarImageColor3 = THEME.BorderBright

    -- Supported Games Panel
    applyProp(UI.GamesTitle, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.GamesSub, {TextColor3 = THEME.TextSecondary})
    applyProp(UI.RefreshBtn, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.RefreshStroke, {Color = THEME.Border})
    IconEngine.SetColor(UI.RefreshIcon, THEME.TextSecondary, animated)
    UI.GamesScroll.ScrollBarImageColor3 = THEME.BorderBright
    UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary

    -- Resize Handle & Size Pill
    UI.ResizeHandle.BackgroundColor3 = THEME.CardHover
    IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, animated)
    UI.ResizeSizePill.BackgroundColor3 = THEME.Void
    UI.ResizeSizePill.TextColor3 = THEME.TextPrimary
    UI.ResizePillStroke.Color = THEME.BorderBright

    -- Update Active Row Cards & Game Cards without re-creating them unnecessarily
    for _, child in ipairs(UI.PageScroll:GetChildren()) do
        if (child:IsA("TextButton") or child:IsA("Frame")) and child.Name:sub(1, 4) == "Row_" then
            applyProp(child, {
                BackgroundColor3 = THEME.Card,
                BackgroundTransparency = cardAlpha
            })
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

    RenderCurrentPage(UI.SearchInput.Text)
    if apiLoaded then
        RenderGameCards(UI.SearchInput.Text)
    end

    if not skipSave and SaveSettings then
        SaveSettings()
    end

    if notifyUser then
        ShowNotification("Switched to " .. themeName .. " theme.", "Settings", THEME.Accent)
    end
end

-- -------------------------------------------------------------
-- [ RESTORE SAVED UI PREFERENCES & INITIALIZE DEFAULT VIEW ]
-- -------------------------------------------------------------
do
    local ui = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}

    if type(ui.ToggleKey) == "string" then
        local okKey, savedKey = pcall(function()
            return Enum.KeyCode[ui.ToggleKey]
        end)
        if okKey and typeof(savedKey) == "EnumItem" and savedKey.EnumType == Enum.KeyCode and savedKey ~= Enum.KeyCode.Unknown then
            windowToggleKey = savedKey
            if UI.KeybindHintLabel then
                UI.KeybindHintLabel.Text = savedKey.Name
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
    end

    if ui.DisableNotifications == true then
        toggleStates["Settings:Disable Notifications"] = true
        SetNotificationsDisabled(true, true)
    end
end

ShowPage("Races")
ShowNotification("YanzHub loaded. Press " .. windowToggleKey.Name .. " to toggle.", "YanzHub", THEME.Accent)


-- =============================================================
-- [ PUBLIC UI LIBRARY API ]
-- =============================================================
local YanzHubLibrary = {
    Version = "1.0.0",
    Name = "YanzHub UI Library",
}

function YanzHubLibrary:SaveSettings()
    return SaveSettings and SaveSettings() == true or false
end

function YanzHubLibrary:GetSettingsStatus()
    return {
        Version = 3,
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

    -- Keep the original YanzHub modules visible unless the caller explicitly opts out.
    local clearDefaultTabs = options.ClearDefaultTabs == true

    if clearDefaultTabs then
        -- Keep the built-in Settings page so users can configure the library
        -- from the GUI instead of passing theme/keybind options in code.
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
        UI.PillText.Text = options.Name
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
    end

    local savedUIPrefs = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}

    if savedUIPrefs.ToggleKey == nil and typeof(options.Keybind) == "EnumItem" and options.Keybind.EnumType == Enum.KeyCode then
        windowToggleKey = options.Keybind
        UI.KeybindHintLabel.Text = options.Keybind.Name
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
        UI.PillText.Text = title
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

    function window:Notify(message, title, accentColor)
        ShowNotification(
            tostring(message or ""),
            title or self.Name,
            accentColor or THEME.Accent
        )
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

        function tab:CreateButton(controlOptions)
            assert(type(controlOptions) == "table", "CreateButton expects an options table")

            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Button Name is required")

            local callback = controlOptions.Callback or controlOptions.callback
            assert(callback == nil or type(callback) == "function", "Button Callback must be a function")

            local item = {
                title = title,
                description = controlOptions.Description or "",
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

            local stateKey = tabName .. ":" .. title
            local savedDropdownVal = dropdownStore.pending[stateKey]
            if savedDropdownVal == nil then
                savedDropdownVal = dropdownStore.values[stateKey]
            end

            local options = {}
            local selectedValue = controlOptions.Default
            local selectedLabel = nil
            local restoredFromSave = false

            for index, option in ipairs(sourceOptions) do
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
                options[index] = entry
            end

            -- Restore saved value first (matches either exact value or label fallback)
            if savedDropdownVal ~= nil then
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

            local item = {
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

            local control = {Name = title}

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
                local rebuilt = {}
                for index, option in ipairs(newOptions) do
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
                    rebuilt[index] = entry
                end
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

            local control = {
                Name = title,
            }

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
