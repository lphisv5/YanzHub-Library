-- Yanz Hub - (v8.4 - Android & PC)
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RawTweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalPlayer = Players.LocalPlayer

local animationsDisabled = false
local TweenService = setmetatable({}, { __index = RawTweenService })
function TweenService:Create(instance, tweenInfo, goal)
    if not animationsDisabled then
        return RawTweenService:Create(instance, tweenInfo, goal)
    end

    local completedCallbacks = {}
    local played = false
    local canceled = false
    local proxy = {
        Instance = instance,
        TweenInfo = tweenInfo,
        PlaybackState = Enum.PlaybackState.Begin,
    }
    proxy.Completed = {
        Connect = function(_, fn)
            if type(fn) == "function" then
                if played and not canceled then
                    task.defer(function()
                        if not canceled then
                            fn(Enum.PlaybackState.Completed)
                        end
                    end)
                elseif not canceled then
                    table.insert(completedCallbacks, fn)
                end
            end
            return {
                Connected = true,
                Disconnect = function(conn)
                    conn.Connected = false
                    for idx = #completedCallbacks, 1, -1 do
                        if completedCallbacks[idx] == fn then
                            table.remove(completedCallbacks, idx)
                        end
                    end
                end,
            }
        end,
        Once = function(sig, fn)
            return sig:Connect(fn)
        end,
        Wait = function()
            return Enum.PlaybackState.Completed
        end,
    }
    function proxy:Play()
        if canceled then return end
        played = true
        proxy.PlaybackState = Enum.PlaybackState.Completed
        if instance and type(goal) == "table" then
            for prop, val in pairs(goal) do
                pcall(function()
                    instance[prop] = val
                end)
            end
        end
        if #completedCallbacks > 0 then
            local list = completedCallbacks
            completedCallbacks = {}
            for _, fn in ipairs(list) do
                task.defer(function()
                    if not canceled then
                        fn(Enum.PlaybackState.Completed)
                    end
                end)
            end
        end
    end
    function proxy:Cancel()
        canceled = true
        proxy.PlaybackState = Enum.PlaybackState.Cancelled
        table.clear(completedCallbacks)
    end
    function proxy:Pause()
        proxy.PlaybackState = Enum.PlaybackState.Paused
    end
    return proxy
end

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
    local API_GAMES_URL = "https://yanzhub.pages.dev/api/games"
    local HUB_LOGO_GIST_URL = "https://gist.githubusercontent.com/lphisv5/1570b5fded15f350fc3be812b129e138/raw/74326a42cbd4080d4543a8c856ed746ad4be17dd/gistfile1.txt"
    local HUB_LOGO_FALLBACK_ASSET = "rbxassetid://129869506503221"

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

-- [ EXTERNAL THEME SYSTEM (loaded from themes.lua), LAYOUT & MOTION ]
local THEMES_URL = "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/themes.lua"
local WINDOW_RADIUS = 12
local SIDEBAR_WIDTH = 212
local COLLAPSED_SIDEBAR_WIDTH = 64
local isSidebarCollapsed = false
local function GetCurrentSidebarWidth()
    return isSidebarCollapsed and COLLAPSED_SIDEBAR_WIDTH or SIDEBAR_WIDTH
end
local HEADER_HEIGHT = 54
local DEFAULT_WIDTH = 780
local DEFAULT_HEIGHT = 540
local MIN_WINDOW_WIDTH = 560
local MIN_WINDOW_HEIGHT = 380
local DEFAULT_SIZE = UDim2.new(0, DEFAULT_WIDTH, 0, DEFAULT_HEIGHT)

-- Minimal offline fallback (replaced immediately by themes.lua when fetched)
local FALLBACK_THEMES = {
    Dark = {
        Void = Color3.fromRGB(9, 10, 10),
        TopBar = Color3.fromRGB(11, 12, 12),
        Sidebar = Color3.fromRGB(13, 14, 14),
        Canvas = Color3.fromRGB(13, 14, 14),
        Card = Color3.fromRGB(19, 20, 20),
        CardHover = Color3.fromRGB(27, 28, 29),
        Elevated = Color3.fromRGB(32, 33, 33),
        Border = Color3.fromRGB(38, 39, 41),
        BorderBright = Color3.fromRGB(74, 76, 80),
        TextPrimary = Color3.fromRGB(236, 236, 238),
        TextSecondary = Color3.fromRGB(148, 150, 156),
        TextMuted = Color3.fromRGB(94, 96, 102),
        Accent = Color3.fromRGB(236, 236, 238),
        AccentInverse = Color3.fromRGB(13, 14, 14),
        ActiveTab = Color3.fromRGB(26, 27, 28),
        Success = Color3.fromRGB(74, 222, 128),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(44, 18, 22),
        SpecularAlpha = 0.84,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(13, 14, 14),
            Color3.fromRGB(19, 20, 20),
            Color3.fromRGB(13, 14, 14),
            Color3.fromRGB(236, 236, 238),
        },
    },
    Light = {
        Void = Color3.fromRGB(255, 255, 255),
        TopBar = Color3.fromRGB(250, 250, 250),
        Sidebar = Color3.fromRGB(244, 244, 246),
        Canvas = Color3.fromRGB(247, 247, 247),
        Card = Color3.fromRGB(255, 255, 255),
        CardHover = Color3.fromRGB(240, 240, 242),
        Elevated = Color3.fromRGB(235, 235, 238),
        Border = Color3.fromRGB(220, 220, 225),
        BorderBright = Color3.fromRGB(156, 156, 166),
        TextPrimary = Color3.fromRGB(14, 14, 16),
        TextSecondary = Color3.fromRGB(92, 92, 102),
        TextMuted = Color3.fromRGB(136, 136, 146),
        Accent = Color3.fromRGB(0, 0, 0),
        AccentInverse = Color3.fromRGB(255, 255, 255),
        ActiveTab = Color3.fromRGB(232, 232, 236),
        Success = Color3.fromRGB(22, 163, 74),
        Danger = Color3.fromRGB(220, 38, 38),
        DangerSurface = Color3.fromRGB(254, 226, 226),
        SpecularAlpha = 0.94,
        IsLight = true,
        Category = "Light Themes",
        Swatches = {
            Color3.fromRGB(247, 247, 247),
            Color3.fromRGB(255, 255, 255),
            Color3.fromRGB(247, 247, 247),
            Color3.fromRGB(0, 0, 0),
        },
    },
}

local ThemePack = nil
local THEMES = FALLBACK_THEMES
local THEME_ORDER = { "Dark", "Light" }
local THEME_ALIASES = { Black = "Dark", White = "Light" }
local THEME_CATEGORIES = { "Color Themes", "Dark Themes", "Light Themes", "Custom Themes" }
local customThemesStore = {}

local function LoadExternalThemes()
    local ok, source = pcall(Assets.FetchAsync, THEMES_URL)
    if not ok or type(source) ~= "string" or source == "" then
        return false
    end
    local parseOk, chunk = pcall(loadstring, source, "@YanzHubThemes")
    if not parseOk or type(chunk) ~= "function" then
        return false
    end
    local runOk, pack = pcall(chunk)
    if not runOk or type(pack) ~= "table" or type(pack.Themes) ~= "table" then
        return false
    end
    ThemePack = pack
    THEMES = pack.Themes
    if type(pack.Order) == "table" and #pack.Order > 0 then
        THEME_ORDER = pack.Order
    end
    if type(pack.Aliases) == "table" then
        THEME_ALIASES = pack.Aliases
    end
    if type(pack.Categories) == "table" and #pack.Categories > 0 then
        THEME_CATEGORIES = pack.Categories
    end
    return true
end
LoadExternalThemes()

local function ResolveThemeName(name)
    if type(name) ~= "string" or name == "" then return nil end
    if THEMES[name] then return name end
    local aliased = THEME_ALIASES[name]
    if aliased and THEMES[aliased] then
        return aliased
    end
    return nil
end

local function BlendColor(a, b, t)
    return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

local function BuildCustomThemePalette(bg, surface, accent, textPrimary)
    if ThemePack and type(ThemePack.BuildCustomTheme) == "function" then
        return ThemePack.BuildCustomTheme(bg, surface, accent, textPrimary)
    end
    bg = bg or Color3.fromRGB(16, 18, 24)
    surface = surface or BlendColor(bg, Color3.new(1, 1, 1), 0.08)
    accent = accent or Color3.fromRGB(138, 196, 239)
    textPrimary = textPrimary or Color3.fromRGB(240, 242, 248)
    local lum = 0.299 * bg.R + 0.587 * bg.G + 0.114 * bg.B
    local isLight = lum > 0.55
    local opp = isLight and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
    local accentLum = 0.299 * accent.R + 0.587 * accent.G + 0.114 * accent.B
    return {
        Void = BlendColor(bg, isLight and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), 0.25),
        TopBar = BlendColor(bg, opp, 0.03),
        Sidebar = bg,
        Canvas = bg,
        Card = surface,
        CardHover = BlendColor(surface, opp, isLight and 0.06 or 0.09),
        Elevated = BlendColor(surface, opp, isLight and 0.10 or 0.14),
        Border = BlendColor(surface, opp, isLight and 0.16 or 0.18),
        BorderBright = BlendColor(accent, surface, 0.35),
        TextPrimary = textPrimary,
        TextSecondary = BlendColor(textPrimary, bg, 0.38),
        TextMuted = BlendColor(textPrimary, bg, 0.58),
        Accent = accent,
        AccentInverse = (accentLum > 0.55) and Color3.fromRGB(12, 12, 16) or Color3.fromRGB(255, 255, 255),
        ActiveTab = BlendColor(surface, bg, 0.25),
        Success = isLight and Color3.fromRGB(22, 163, 74) or Color3.fromRGB(74, 222, 128),
        Danger = isLight and Color3.fromRGB(220, 38, 38) or Color3.fromRGB(248, 113, 113),
        DangerSurface = isLight and Color3.fromRGB(254, 226, 226) or Color3.fromRGB(52, 22, 26),
        SpecularAlpha = isLight and 0.92 or 0.78,
        IsLight = isLight,
        IsCustom = true,
        Category = "Custom Themes",
        Swatches = { bg, surface, accent, textPrimary },
    }
end

local currentThemeName = "Dark"
local currentThemeCategory = "Color Themes"
local transparentBgEnabled = false
local THEME = {}
for k, v in pairs(THEMES.Dark or FALLBACK_THEMES.Dark) do THEME[k] = v end

-- [ EXTERNAL SETTINGS SYSTEM (loaded from settings.lua) ]
local SETTINGS_URL = "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/settings.lua"
local SettingsModule = nil
do
    local ok, source = pcall(Assets.FetchAsync, SETTINGS_URL)
    if ok and type(source) == "string" and source ~= "" then
        local parseOk, chunk = pcall(loadstring, source, "@YanzHubSettings")
        if parseOk and type(chunk) == "function" then
            local runOk, mod = pcall(chunk)
            if runOk and type(mod) == "table" then
                SettingsModule = mod
            end
        end
    end
end

local function FallbackResolveKeyCodeByName(keyName)
    if type(keyName) ~= "string" or keyName == "" or keyName == "None" then return nil end
    local ok, keyEnum = pcall(function() return Enum.KeyCode[keyName] end)
    if ok and typeof(keyEnum) == "EnumItem" and keyEnum.EnumType == Enum.KeyCode and keyEnum ~= Enum.KeyCode.Unknown then
        return keyEnum
    end
    return nil
end

local function FallbackColor3ToHex(col)
    if typeof(col) ~= "Color3" then return "#FFFFFF" end
    return string.format(
        "#%02X%02X%02X",
        math.clamp(math.floor(col.R * 255 + 0.5), 0, 255),
        math.clamp(math.floor(col.G * 255 + 0.5), 0, 255),
        math.clamp(math.floor(col.B * 255 + 0.5), 0, 255)
    )
end

local function FallbackHexToColor3(hex)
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

local ResolveKeyCodeByName = (SettingsModule and SettingsModule.ResolveKeyCodeByName) or FallbackResolveKeyCodeByName
local Color3ToHex = (SettingsModule and SettingsModule.Color3ToHex) or FallbackColor3ToHex
local HexToColor3 = (SettingsModule and SettingsModule.HexToColor3) or FallbackHexToColor3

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

if SettingsModule and type(SettingsModule.Load) == "function" then
    local loaded, hasProfile = SettingsModule.Load({
        HttpService = HttpService,
        executionEnv = executionEnv,
        readfile = Assets.readfile,
        settingsFile = Assets.SETTINGS_FILE,
        cacheKey = Assets.SETTINGS_CACHE_KEY,
        ResolveThemeName = ResolveThemeName,
        OnCustomTheme = function(cName, serialized, bg, surf, acc, txt)
            customThemesStore[cName] = serialized
            THEMES[cName] = BuildCustomThemePalette(bg, surf, acc, txt)
        end,
    })
    if type(loaded) == "table" then
        loadedSettings = loaded
        hasSavedToggleProfile = (hasProfile == true)
    end
else
    warn("[YanzHub] Could not load settings.lua; using in-memory defaults.")
end

animationsDisabled = (type(loadedSettings.UI) == "table" and loadedSettings.UI.DisableAnimations == true)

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
    sliders = "settings",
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
    pointer = "click",
    cursor = "click",
    tap = "click",
    button = "click",
    press = "click",
}

local IconBuilders = {}

-- Vector helpers (coordinates are 0-1 inside the square icon holder)
function IconEngine.Path(h, c, z, points, closed, thickness)
    local t = thickness or 1.5
    local count = closed and #points or (#points - 1)
    for i = 1, count do
        local a, b = points[i], points[(i % #points) + 1]
        local dx, dy = b[1] - a[1], b[2] - a[2]
        AddPart(h, {Pos = UDim2.new((a[1] + b[1]) / 2, 0, (a[2] + b[2]) / 2, 0), Size = UDim2.new(math.sqrt(dx * dx + dy * dy), t, 0, t), Rot = math.deg(math.atan2(dy, dx)), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    end
end

function IconEngine.Dot(h, c, z, x, y, d)
    AddPart(h, {Pos = UDim2.new(x, 0, y, 0), Size = UDim2.new(d, 0, d, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

function IconEngine.Ring(h, c, z, x, y, d)
    AddPart(h, {Pos = UDim2.new(x, 0, y, 0), Size = UDim2.new(d, 0, d, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
end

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

IconBuilders.gear = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.58, 0, 0.58, 0), Color = c, Stroke = 1.5, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.24, 0, 0.24, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 2})
    for i = 0, 7 do
        local deg = i * 45
        local rad = math.rad(deg)
        local tx = 0.5 + math.cos(rad) * 0.38
        local ty = 0.5 + math.sin(rad) * 0.38
        AddPart(h, {Pos = UDim2.new(tx, 0, ty, 0), Size = UDim2.new(0.18, 0, 0.14, 0), Rot = deg, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
    end
end

IconBuilders.cog = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0), Color = c, Stroke = 2, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.22, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 2})
    for i = 0, 5 do
        local deg = i * 60
        local rad = math.rad(deg)
        local tx = 0.5 + math.cos(rad) * 0.37
        local ty = 0.5 + math.sin(rad) * 0.37
        AddPart(h, {Pos = UDim2.new(tx, 0, ty, 0), Size = UDim2.new(0.20, 0, 0.18, 0), Rot = deg, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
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
    -- Open circular arc (clockwise, gap at top-right) + arrowhead
    local cx, cy, r = 0.5, 0.5, 0.34
    local startDeg, endDeg, steps = -40, 250, 14
    local pts = {}
    for i = 0, steps do
        local a = math.rad(startDeg + (endDeg - startDeg) * i / steps)
        pts[#pts + 1] = {cx + r * math.cos(a), cy + r * math.sin(a)}
    end
    IconEngine.Path(h, c, z, pts, false, 1.5)

    -- Arrowhead at the arc's end, pointing along the clockwise tangent
    local a = math.rad(endDeg)
    local tx, ty = cx + r * math.cos(a), cy + r * math.sin(a)
    local dx, dy = -math.sin(a), math.cos(a)
    local nx, ny = -dy, dx
    local len, wid = 0.2, 0.18
    local tipX, tipY = tx + dx * 0.06, ty + dy * 0.06
    IconEngine.Path(h, c, z + 1, {
        {tipX - dx * len + nx * wid, tipY - dy * len + ny * wid},
        {tipX, tipY},
        {tipX - dx * len - nx * wid, tipY - dy * len - ny * wid},
    }, false, 1.5)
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

IconBuilders.sidebar = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0.72, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.36, 0, 0.5, 0), Size = UDim2.new(0, 1.5, 0.68, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.38, 0), Size = UDim2.new(0.28, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.62, 0), Size = UDim2.new(0.28, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.click = function(h, c, z)
    IconEngine.Path(h, c, z + 1, {
        {0.375, 0.375},
        {0.583, 0.875},
        {0.658, 0.658},
        {0.875, 0.583},
    }, true, 1.4)
    IconEngine.Path(h, c, z, { {0.583, 0.171}, {0.500, 0.250} }, false, 1.3)
    IconEngine.Path(h, c, z, { {0.300, 0.092}, {0.333, 0.213} }, false, 1.3)
    IconEngine.Path(h, c, z, { {0.092, 0.300}, {0.213, 0.333} }, false, 1.3)
    IconEngine.Path(h, c, z, { {0.250, 0.500}, {0.171, 0.583} }, false, 1.3)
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
    IconEngine.Ring(h, c, z, 0.5, 0.5, 0.86)
    IconEngine.Path(h, c, z, {{0.63, 0.33}, {0.42, 0.33}, {0.36, 0.41}, {0.42, 0.49}, {0.58, 0.51}, {0.64, 0.59}, {0.58, 0.67}, {0.37, 0.67}})
    IconEngine.Path(h, c, z, {{0.5, 0.23}, {0.5, 0.77}})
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
    IconEngine.Path(h, c, z, {{0.08, 0.2}, {0.36, 0.1}, {0.64, 0.2}, {0.92, 0.1}, {0.92, 0.8}, {0.64, 0.9}, {0.36, 0.8}, {0.08, 0.9}}, true)
    IconEngine.Path(h, c, z, {{0.36, 0.1}, {0.36, 0.8}})
    IconEngine.Path(h, c, z, {{0.64, 0.2}, {0.64, 0.9}})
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
    IconEngine.Path(h, c, z, {{0.18, 0.3}, {0.82, 0.3}, {0.88, 0.9}, {0.12, 0.9}}, true)
    IconEngine.Path(h, c, z, {{0.34, 0.42}, {0.34, 0.22}, {0.42, 0.1}, {0.58, 0.1}, {0.66, 0.22}, {0.66, 0.42}})
end

IconBuilders.misc = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.86, 0, 0.54, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.50, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.wrench = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.14, 0.74}, {0.46, 0.42}, {0.42, 0.24}, {0.54, 0.1}, {0.72, 0.08}, {0.6, 0.22}, {0.64, 0.36}, {0.78, 0.4}, {0.92, 0.28}, {0.9, 0.46}, {0.76, 0.58}, {0.58, 0.54}, {0.26, 0.86}, {0.14, 0.86}}, true)
end

IconBuilders.info = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0.84, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0, 2.4, 0, 2.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.8, 0.30, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.warning = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.5, 0.1}, {0.94, 0.86}, {0.06, 0.86}}, true)
    IconEngine.Path(h, c, z, {{0.5, 0.38}, {0.5, 0.6}})
    IconEngine.Dot(h, c, z, 0.5, 0.74, 0.1)
end

IconBuilders.shield = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.5, 0.06}, {0.86, 0.2}, {0.82, 0.6}, {0.68, 0.8}, {0.5, 0.94}, {0.32, 0.8}, {0.18, 0.6}, {0.14, 0.2}}, true)
    IconEngine.Path(h, c, z, {{0.34, 0.48}, {0.46, 0.6}, {0.68, 0.36}})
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
    IconEngine.Path(h, c, z, {{0.08, 0.2}, {0.38, 0.2}, {0.48, 0.32}, {0.92, 0.32}, {0.92, 0.82}, {0.08, 0.82}}, true)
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
    IconEngine.Path(h, c, z, {{0.34, 0.2}, {0.18, 0.28}, {0.08, 0.62}, {0.1, 0.74}, {0.3, 0.84}, {0.38, 0.72}, {0.62, 0.72}, {0.7, 0.84}, {0.9, 0.74}, {0.92, 0.62}, {0.82, 0.28}, {0.66, 0.2}, {0.6, 0.28}, {0.4, 0.28}}, true)
    IconEngine.Dot(h, c, z, 0.36, 0.52, 0.14)
    IconEngine.Dot(h, c, z, 0.64, 0.52, 0.14)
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
    IconEngine.Path(h, c, z, {{0.5, 0.07}, {0.618, 0.368}, {0.937, 0.388}, {0.69, 0.592}, {0.77, 0.902}, {0.5, 0.73}, {0.23, 0.902}, {0.31, 0.592}, {0.063, 0.388}, {0.382, 0.368}}, true)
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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.55, 0), Size = UDim2.new(0.48, 0, 0.48, 0), Rot = 45, Color = c, Fill = true, ZIndex = z})
    IconEngine.Dot(h, c, z, 0.33, 0.38, 0.48)
    IconEngine.Dot(h, c, z, 0.67, 0.38, 0.48)
end

IconBuilders.zap = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.58, 0.06}, {0.18, 0.56}, {0.48, 0.56}, {0.42, 0.94}, {0.82, 0.44}, {0.52, 0.44}}, true)
end

IconBuilders.flag = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.26, 0, 0.52, 0), Size = UDim2.new(0, 1.7, 0.76, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.58, 0, 0.32, 0), Size = UDim2.new(0.52, 0, 0.34, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.crown = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.16, 0.72}, {0.08, 0.26}, {0.32, 0.46}, {0.5, 0.16}, {0.68, 0.46}, {0.92, 0.26}, {0.84, 0.72}}, true)
    IconEngine.Path(h, c, z, {{0.18, 0.88}, {0.82, 0.88}})
end

IconBuilders.gem = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.28, 0.14}, {0.72, 0.14}, {0.92, 0.38}, {0.5, 0.9}, {0.08, 0.38}}, true)
    IconEngine.Path(h, c, z, {{0.08, 0.38}, {0.92, 0.38}})
    IconEngine.Path(h, c, z, {{0.36, 0.38}, {0.5, 0.9}, {0.64, 0.38}})
end

IconBuilders.gift = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.1, 0.3}, {0.9, 0.3}, {0.9, 0.46}, {0.1, 0.46}}, true)
    IconEngine.Path(h, c, z, {{0.18, 0.46}, {0.18, 0.9}, {0.82, 0.9}, {0.82, 0.46}})
    IconEngine.Path(h, c, z, {{0.5, 0.3}, {0.5, 0.9}})
    IconEngine.Path(h, c, z, {{0.5, 0.3}, {0.3, 0.22}, {0.3, 0.1}, {0.42, 0.1}, {0.5, 0.3}, {0.58, 0.1}, {0.7, 0.1}, {0.7, 0.22}, {0.5, 0.3}})
end

IconBuilders.timer = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0.70, 0, 0.70, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.6, 0.28, 0), Rot = -42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.16, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.16, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.bell = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.14, 0.72}, {0.24, 0.6}, {0.24, 0.38}, {0.34, 0.2}, {0.5, 0.14}, {0.66, 0.2}, {0.76, 0.38}, {0.76, 0.6}, {0.86, 0.72}}, true)
    IconEngine.Path(h, c, z, {{0.5, 0.06}, {0.5, 0.14}})
    IconEngine.Path(h, c, z, {{0.42, 0.88}, {0.58, 0.88}})
end

IconBuilders.download = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.5, 0.08}, {0.5, 0.62}})
    IconEngine.Path(h, c, z, {{0.28, 0.42}, {0.5, 0.64}, {0.72, 0.42}})
    IconEngine.Path(h, c, z, {{0.14, 0.7}, {0.14, 0.88}, {0.86, 0.88}, {0.86, 0.7}})
end

IconBuilders.upload = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.5, 0.1}, {0.5, 0.64}})
    IconEngine.Path(h, c, z, {{0.28, 0.32}, {0.5, 0.1}, {0.72, 0.32}})
    IconEngine.Path(h, c, z, {{0.14, 0.7}, {0.14, 0.88}, {0.86, 0.88}, {0.86, 0.7}})
end

IconBuilders.edit = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.12, 0.88}, {0.18, 0.66}, {0.68, 0.16}, {0.84, 0.32}, {0.34, 0.82}}, true)
    IconEngine.Path(h, c, z, {{0.58, 0.26}, {0.74, 0.42}})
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
    IconEngine.Path(h, c, z, {{0.52, 0.06}, {0.72, 0.3}, {0.82, 0.54}, {0.76, 0.78}, {0.6, 0.91}, {0.4, 0.91}, {0.24, 0.78}, {0.18, 0.56}, {0.32, 0.34}, {0.4, 0.5}})
    IconEngine.Path(h, c, z, {{0.4, 0.5}, {0.52, 0.06}})
    IconEngine.Path(h, c, z, {{0.5, 0.58}, {0.62, 0.76}, {0.5, 0.9}, {0.38, 0.76}}, true)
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
    IconEngine.Ring(h, c, z, 0.5, 0.5, 0.86)
    IconEngine.Path(h, c, z, {{0.37, 0.38}, {0.41, 0.29}, {0.5, 0.26}, {0.6, 0.29}, {0.63, 0.39}, {0.59, 0.47}, {0.5, 0.53}, {0.5, 0.6}})
    IconEngine.Dot(h, c, z, 0.5, 0.74, 0.1)
end

IconBuilders.book = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.5, 0.24}, {0.32, 0.14}, {0.08, 0.16}, {0.08, 0.78}, {0.32, 0.76}, {0.5, 0.86}, {0.68, 0.76}, {0.92, 0.78}, {0.92, 0.16}, {0.68, 0.14}}, true)
    IconEngine.Path(h, c, z, {{0.5, 0.24}, {0.5, 0.86}})
end

IconBuilders.chart = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.62, 0), Size = UDim2.new(0.14, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.14, 0, 0.56, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.40, 0), Size = UDim2.new(0.14, 0, 0.80, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.80, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.trophy = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.28, 0.12}, {0.72, 0.12}, {0.72, 0.4}, {0.62, 0.56}, {0.5, 0.6}, {0.38, 0.56}, {0.28, 0.4}}, true)
    IconEngine.Path(h, c, z, {{0.28, 0.2}, {0.1, 0.2}, {0.14, 0.4}, {0.32, 0.46}})
    IconEngine.Path(h, c, z, {{0.72, 0.2}, {0.9, 0.2}, {0.86, 0.4}, {0.68, 0.46}})
    IconEngine.Path(h, c, z, {{0.5, 0.6}, {0.5, 0.86}})
    IconEngine.Path(h, c, z, {{0.32, 0.88}, {0.68, 0.88}})
end

IconBuilders.medal = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.22, 0.08}, {0.42, 0.42}})
    IconEngine.Path(h, c, z, {{0.78, 0.08}, {0.58, 0.42}})
    IconEngine.Path(h, c, z, {{0.42, 0.08}, {0.55, 0.3}})
    IconEngine.Ring(h, c, z, 0.5, 0.66, 0.46)
    IconEngine.Dot(h, c, z, 0.5, 0.66, 0.14)
end

IconBuilders.rocket = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.5, 0.06}, {0.66, 0.24}, {0.68, 0.5}, {0.62, 0.7}, {0.38, 0.7}, {0.32, 0.5}, {0.34, 0.24}}, true)
    IconEngine.Ring(h, c, z, 0.5, 0.36, 0.12)
    IconEngine.Path(h, c, z, {{0.32, 0.5}, {0.16, 0.68}, {0.18, 0.82}, {0.38, 0.7}})
    IconEngine.Path(h, c, z, {{0.68, 0.5}, {0.84, 0.68}, {0.82, 0.82}, {0.62, 0.7}})
    IconEngine.Path(h, c, z, {{0.5, 0.82}, {0.5, 0.94}})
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
    IconEngine.Path(h, c, z, {{0.1, 0.16}, {0.9, 0.16}, {0.6, 0.5}, {0.6, 0.78}, {0.4, 0.9}, {0.4, 0.5}}, true)
end

IconBuilders.pin = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.5, 0.94}, {0.26, 0.58}, {0.2, 0.38}, {0.29, 0.18}, {0.5, 0.08}, {0.71, 0.18}, {0.8, 0.38}, {0.74, 0.58}}, true)
    IconEngine.Ring(h, c, z, 0.5, 0.38, 0.18)
end

IconBuilders.camera = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.80, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 4), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.new(0.30, 0, 0.14, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.image = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.1, 0.14}, {0.9, 0.14}, {0.9, 0.86}, {0.1, 0.86}}, true)
    IconEngine.Dot(h, c, z, 0.32, 0.36, 0.16)
    IconEngine.Path(h, c, z, {{0.12, 0.8}, {0.38, 0.56}, {0.52, 0.68}, {0.68, 0.48}, {0.88, 0.7}})
end

IconBuilders.music = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.36, 0), Size = UDim2.new(0, 1.8, 0.44, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.28, 0), Size = UDim2.new(0.24, 0, 0.16, 0), Rot = -18, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.68, 0), Size = UDim2.new(0.24, 0, 0.20, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.volume = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.1, 0.36}, {0.26, 0.36}, {0.48, 0.16}, {0.48, 0.84}, {0.26, 0.64}, {0.1, 0.64}}, true)
    IconEngine.Path(h, c, z, {{0.64, 0.36}, {0.71, 0.5}, {0.64, 0.64}})
    IconEngine.Path(h, c, z, {{0.77, 0.22}, {0.9, 0.5}, {0.77, 0.78}})
end

IconBuilders.activity = function(h, c, z)
    IconEngine.Path(h, c, z, {{0.06, 0.52}, {0.28, 0.52}, {0.4, 0.16}, {0.6, 0.86}, {0.72, 0.52}, {0.94, 0.52}})
end

IconBuilders.emotes = function(h, c, z)
    IconEngine.Ring(h, c, z, 0.5, 0.5, 0.86)
    IconEngine.Dot(h, c, z, 0.35, 0.42, 0.10)
    IconEngine.Dot(h, c, z, 0.65, 0.42, 0.10)
    IconEngine.Path(h, c, z, {{0.28, 0.62}, {0.4, 0.74}, {0.6, 0.74}, {0.72, 0.62}})
end

IconBuilders.palette = function(h, c, z)
    IconEngine.Ring(h, c, z, 0.5, 0.5, 0.82)
    IconEngine.Dot(h, c, z, 0.34, 0.36, 0.13)
    IconEngine.Dot(h, c, z, 0.58, 0.27, 0.13)
    IconEngine.Dot(h, c, z, 0.72, 0.46, 0.13)
    IconEngine.Dot(h, c, z, 0.34, 0.64, 0.13)
    IconEngine.Ring(h, c, z, 0.62, 0.7, 0.16)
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

    ShowNotification = function(message, titleText, accentColor, iconName)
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

        local icon = IconEngine.Create(iconName or "spark", toast, 14, accentColor or THEME.Accent, 122)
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

        local targetBgAlpha = transparentBgEnabled and 0.20 or 0.04
        if animationsDisabled then
            toast.BackgroundTransparency = targetBgAlpha
            stroke.Transparency = 0.2
            heading.TextTransparency = 0
            body.TextTransparency = 0
            progress.Visible = false
        else
            TweenService:Create(toast, TWEEN_SMOOTH, {BackgroundTransparency = targetBgAlpha}):Play()
            TweenService:Create(stroke, TWEEN_SMOOTH, {Transparency = 0.2}):Play()
            TweenService:Create(heading, TWEEN_SMOOTH, {TextTransparency = 0}):Play()
            TweenService:Create(body, TWEEN_SMOOTH, {TextTransparency = 0}):Play()
            TweenService:Create(progress, TweenInfo.new(3.0, Enum.EasingStyle.Linear), {
                Size = UDim2.new(0, 0, 0, 2)
            }):Play()
        end

        task.delay(3.0, function()
            if not toast or not toast.Parent then return end
            if animationsDisabled then
                toast:Destroy()
                return
            end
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

local function SetAnimationsDisabled(disabled, silent)
    animationsDisabled = (disabled == true)
    if not silent then
        ShowNotification(
            animationsDisabled and "All GUI animations disabled." or "GUI animations enabled.",
            "Settings",
            animationsDisabled and THEME.TextSecondary or THEME.Success
        )
        if SaveSettings then
            SaveSettings()
        end
    end
end

-- [ GRAPHIC SETTINGS ENGINE: REMOVE FOG, FULL BRIGHT, FPS BOOST, BLACK SCREEN ]
local removeFogEnabled = false
local fullBrightEnabled = false
local fpsBoostEnabled = false
local blackScreenEnabled = false

local SetRemoveFogEnabled
local SetFullBrightEnabled
local SetFpsBoostEnabled
local SetBlackScreenEnabled
local CleanupGraphicSystems

do
    local fogConnections = {}
    local fogOriginals = nil
    local savedAtmospheres = setmetatable({}, { __mode = "k" })
    local applyingFog = false

    local fullBrightConnections = {}
    local fullBrightOriginals = nil
    local applyingFullBright = false

    local fpsConnections = {}
    local fpsTaskToken = 0
    local fpsOrigQuality = nil
    local fpsOrigGlobalShadows = nil
    local fpsOrigTerrain = nil
    local fpsSavedLightingEffects = setmetatable({}, { __mode = "k" })
    local fpsSavedDescendants = setmetatable({}, { __mode = "k" })

    local blackScreenOverlay = nil

    local function clearConnList(list)
        for i = #list, 1, -1 do
            pcall(function() list[i]:Disconnect() end)
            list[i] = nil
        end
    end

    -- 1) Remove Fog
    local function applyFogToAtmosphere(atmo)
        if not atmo or not atmo:IsA("Atmosphere") then return end
        if not savedAtmospheres[atmo] then
            savedAtmospheres[atmo] = {
                Density = atmo.Density,
                Haze = atmo.Haze,
                Glare = atmo.Glare,
            }
        end
        applyingFog = true
        pcall(function()
            atmo.Density = 0
            atmo.Haze = 0
            atmo.Glare = 0
        end)
        applyingFog = false
    end

    local function applyRemoveFog()
        if applyingFog then return end
        applyingFog = true
        pcall(function()
            Lighting.FogStart = 0
            Lighting.FogEnd = 1000000
        end)
        applyingFog = false
        for _, inst in ipairs(Lighting:GetDescendants()) do
            if inst:IsA("Atmosphere") then
                applyFogToAtmosphere(inst)
            end
        end
    end

    SetRemoveFogEnabled = function(enabled, silent)
        removeFogEnabled = (enabled == true)
        clearConnList(fogConnections)

        if removeFogEnabled then
            if not fogOriginals then
                fogOriginals = {
                    FogStart = Lighting.FogStart,
                    FogEnd = Lighting.FogEnd,
                }
            end
            applyRemoveFog()

            table.insert(fogConnections, TrackConnection(Lighting:GetPropertyChangedSignal("FogEnd"):Connect(function()
                if removeFogEnabled and not applyingFog then
                    applyRemoveFog()
                end
            end)))
            table.insert(fogConnections, TrackConnection(Lighting:GetPropertyChangedSignal("FogStart"):Connect(function()
                if removeFogEnabled and not applyingFog then
                    applyRemoveFog()
                end
            end)))
            table.insert(fogConnections, TrackConnection(Lighting.DescendantAdded:Connect(function(inst)
                if removeFogEnabled and inst:IsA("Atmosphere") then
                    task.defer(function()
                        if removeFogEnabled and inst.Parent then
                            applyFogToAtmosphere(inst)
                        end
                    end)
                end
            end)))

            if not silent then
                ShowNotification("Remove Fog enabled.", "Graphic", THEME.Success)
            end
        else
            applyingFog = true
            if fogOriginals then
                pcall(function()
                    Lighting.FogStart = fogOriginals.FogStart
                    Lighting.FogEnd = fogOriginals.FogEnd
                end)
                fogOriginals = nil
            end
            for atmo, orig in pairs(savedAtmospheres) do
                if atmo and atmo.Parent then
                    pcall(function()
                        atmo.Density = orig.Density
                        atmo.Haze = orig.Haze
                        atmo.Glare = orig.Glare
                    end)
                end
                savedAtmospheres[atmo] = nil
            end
            applyingFog = false
            if not silent then
                ShowNotification("Remove Fog disabled.", "Graphic", THEME.TextSecondary)
            end
        end

        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    -- 2) Full Bright
    local FULLBRIGHT_AMBIENT = Color3.fromRGB(178, 178, 178)
    local function applyFullBright()
        if applyingFullBright then return end
        applyingFullBright = true
        pcall(function()
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.GlobalShadows = false
            Lighting.Ambient = FULLBRIGHT_AMBIENT
            Lighting.OutdoorAmbient = FULLBRIGHT_AMBIENT
            Lighting.ExposureCompensation = 0
        end)
        applyingFullBright = false
    end

    SetFullBrightEnabled = function(enabled, silent)
        fullBrightEnabled = (enabled == true)
        clearConnList(fullBrightConnections)

        if fullBrightEnabled then
            if not fullBrightOriginals then
                fullBrightOriginals = {
                    Brightness = Lighting.Brightness,
                    ClockTime = Lighting.ClockTime,
                    GlobalShadows = Lighting.GlobalShadows,
                    Ambient = Lighting.Ambient,
                    OutdoorAmbient = Lighting.OutdoorAmbient,
                    ExposureCompensation = Lighting.ExposureCompensation,
                }
            end
            applyFullBright()

            table.insert(fullBrightConnections, TrackConnection(Lighting.Changed:Connect(function(prop)
                if fullBrightEnabled and not applyingFullBright then
                    if prop == "Brightness" or prop == "ClockTime" or prop == "GlobalShadows" or prop == "Ambient" or prop == "OutdoorAmbient" or prop == "ExposureCompensation" then
                        applyFullBright()
                    end
                end
            end)))

            if not silent then
                ShowNotification("Full Bright enabled.", "Graphic", THEME.Success)
            end
        else
            applyingFullBright = true
            if fullBrightOriginals then
                pcall(function()
                    Lighting.Brightness = fullBrightOriginals.Brightness
                    Lighting.ClockTime = fullBrightOriginals.ClockTime
                    if not fpsBoostEnabled then
                        Lighting.GlobalShadows = fullBrightOriginals.GlobalShadows
                    end
                    Lighting.Ambient = fullBrightOriginals.Ambient
                    Lighting.OutdoorAmbient = fullBrightOriginals.OutdoorAmbient
                    Lighting.ExposureCompensation = fullBrightOriginals.ExposureCompensation
                end)
                fullBrightOriginals = nil
            end
            applyingFullBright = false
            if not silent then
                ShowNotification("Full Bright disabled.", "Graphic", THEME.TextSecondary)
            end
        end

        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    -- 3) FPS Boost
    local function boostInstance(inst)
        if not inst or not inst.Parent then return end
        if inst:IsA("BasePart") then
            if not fpsSavedDescendants[inst] then
                fpsSavedDescendants[inst] = {
                    kind = "BasePart",
                    Material = inst.Material,
                    CastShadow = inst.CastShadow,
                    Reflectance = inst.Reflectance,
                }
            end
            pcall(function()
                inst.Material = Enum.Material.SmoothPlastic
                inst.CastShadow = false
                inst.Reflectance = 0
            end)
        elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
            if not fpsSavedDescendants[inst] then
                fpsSavedDescendants[inst] = {
                    kind = "Effect",
                    Enabled = inst.Enabled,
                }
            end
            pcall(function()
                inst.Enabled = false
            end)
        elseif inst:IsA("Decal") or inst:IsA("Texture") then
            if not fpsSavedDescendants[inst] then
                fpsSavedDescendants[inst] = {
                    kind = "Surface",
                    Transparency = inst.Transparency,
                }
            end
            pcall(function()
                inst.Transparency = 1
            end)
        end
    end

    local function restoreFpsInstance(inst, saved)
        if not inst or not inst.Parent or type(saved) ~= "table" then return end
        pcall(function()
            if saved.kind == "BasePart" then
                inst.Material = saved.Material
                inst.CastShadow = saved.CastShadow
                inst.Reflectance = saved.Reflectance
            elseif saved.kind == "Effect" then
                inst.Enabled = saved.Enabled
            elseif saved.kind == "Surface" then
                inst.Transparency = saved.Transparency
            end
        end)
    end

    SetFpsBoostEnabled = function(enabled, silent)
        fpsBoostEnabled = (enabled == true)
        fpsTaskToken = fpsTaskToken + 1
        local myToken = fpsTaskToken
        clearConnList(fpsConnections)

        if fpsBoostEnabled then
            pcall(function()
                local renderSettings = settings().Rendering
                if fpsOrigQuality == nil then
                    fpsOrigQuality = renderSettings.QualityLevel
                end
                renderSettings.QualityLevel = Enum.QualityLevel.Level01
            end)

            if fpsOrigGlobalShadows == nil then
                fpsOrigGlobalShadows = Lighting.GlobalShadows
            end
            pcall(function()
                Lighting.GlobalShadows = false
            end)

            for _, eff in ipairs(Lighting:GetDescendants()) do
                if eff:IsA("PostEffect") then
                    if fpsSavedLightingEffects[eff] == nil then
                        fpsSavedLightingEffects[eff] = eff.Enabled
                    end
                    pcall(function()
                        eff.Enabled = false
                    end)
                end
            end

            local terrain = workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                if not fpsOrigTerrain then
                    fpsOrigTerrain = {
                        WaterWaveSize = terrain.WaterWaveSize,
                        WaterWaveSpeed = terrain.WaterWaveSpeed,
                        WaterReflectance = terrain.WaterReflectance,
                        WaterTransparency = terrain.WaterTransparency,
                    }
                    pcall(function()
                        fpsOrigTerrain.Decoration = terrain.Decoration
                    end)
                end
                pcall(function()
                    terrain.WaterWaveSize = 0
                    terrain.WaterWaveSpeed = 0
                    terrain.WaterReflectance = 0
                    terrain.WaterTransparency = 0
                end)
                pcall(function()
                    terrain.Decoration = false
                end)
            end

            table.insert(fpsConnections, TrackConnection(workspace.DescendantAdded:Connect(function(inst)
                if fpsBoostEnabled and myToken == fpsTaskToken then
                    boostInstance(inst)
                end
            end)))
            table.insert(fpsConnections, TrackConnection(Lighting.DescendantAdded:Connect(function(eff)
                if fpsBoostEnabled and myToken == fpsTaskToken and eff:IsA("PostEffect") then
                    if fpsSavedLightingEffects[eff] == nil then
                        fpsSavedLightingEffects[eff] = eff.Enabled
                    end
                    pcall(function()
                        eff.Enabled = false
                    end)
                end
            end)))

            task.spawn(function()
                local list = workspace:GetDescendants()
                for idx = 1, #list do
                    if not fpsBoostEnabled or myToken ~= fpsTaskToken then
                        return
                    end
                    boostInstance(list[idx])
                    if idx % 400 == 0 then
                        task.wait()
                    end
                end
            end)

            if not silent then
                ShowNotification("FPS Boost enabled.", "Graphic", THEME.Success)
            end
        else
            if fpsOrigQuality ~= nil then
                pcall(function()
                    settings().Rendering.QualityLevel = fpsOrigQuality
                end)
                fpsOrigQuality = nil
            end
            if fpsOrigGlobalShadows ~= nil then
                if not fullBrightEnabled then
                    pcall(function()
                        Lighting.GlobalShadows = fpsOrigGlobalShadows
                    end)
                end
                fpsOrigGlobalShadows = nil
            end
            for eff, origEnabled in pairs(fpsSavedLightingEffects) do
                if eff and eff.Parent then
                    pcall(function()
                        eff.Enabled = origEnabled
                    end)
                end
                fpsSavedLightingEffects[eff] = nil
            end
            local terrain = workspace:FindFirstChildOfClass("Terrain")
            if terrain and fpsOrigTerrain then
                pcall(function()
                    terrain.WaterWaveSize = fpsOrigTerrain.WaterWaveSize
                    terrain.WaterWaveSpeed = fpsOrigTerrain.WaterWaveSpeed
                    terrain.WaterReflectance = fpsOrigTerrain.WaterReflectance
                    terrain.WaterTransparency = fpsOrigTerrain.WaterTransparency
                end)
                if fpsOrigTerrain.Decoration ~= nil then
                    pcall(function()
                        terrain.Decoration = fpsOrigTerrain.Decoration
                    end)
                end
                fpsOrigTerrain = nil
            end
            for inst, saved in pairs(fpsSavedDescendants) do
                restoreFpsInstance(inst, saved)
                fpsSavedDescendants[inst] = nil
            end
            if not silent then
                ShowNotification("FPS Boost disabled.", "Graphic", THEME.TextSecondary)
            end
        end

        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    -- 4) Black Screen
    local function ensureBlackScreenOverlay()
        if blackScreenOverlay and blackScreenOverlay.Parent then
            return blackScreenOverlay
        end
        local overlay = Instance.new("Frame")
        overlay.Name = "BlackScreenOverlay"
        overlay.Parent = YanzHubUI
        overlay.BackgroundColor3 = Color3.new(0, 0, 0)
        overlay.BackgroundTransparency = 0
        overlay.BorderSizePixel = 0
        overlay.Size = UDim2.fromScale(1, 1)
        overlay.Position = UDim2.fromScale(0, 0)
        overlay.Visible = false
        overlay.Active = false
        overlay.ZIndex = 0

        local watermark = Instance.new("TextLabel")
        watermark.Name = "BlackScreenLabel"
        watermark.Parent = overlay
        watermark.BackgroundTransparency = 1
        watermark.AnchorPoint = Vector2.new(0.5, 1)
        watermark.Position = UDim2.new(0.5, 0, 1, -22)
        watermark.Size = UDim2.new(0, 260, 0, 18)
        watermark.Font = Enum.Font.GothamMedium
        watermark.Text = "Black Screen Active"
        watermark.TextColor3 = Color3.fromRGB(160, 166, 178)
        watermark.TextTransparency = 0.65
        watermark.TextSize = 11
        watermark.ZIndex = 0

        blackScreenOverlay = overlay
        return overlay
    end

    SetBlackScreenEnabled = function(enabled, silent)
        blackScreenEnabled = (enabled == true)
        local overlay = ensureBlackScreenOverlay()
        overlay.Visible = blackScreenEnabled
        pcall(function()
            RunService:Set3dRenderingEnabled(not blackScreenEnabled)
        end)

        if not silent then
            ShowNotification(
                blackScreenEnabled and "Black Screen enabled (3D rendering paused)." or "Black Screen disabled.",
                "Graphic",
                blackScreenEnabled and THEME.Success or THEME.TextSecondary
            )
        end
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    CleanupGraphicSystems = function()
        clearConnList(fogConnections)
        clearConnList(fullBrightConnections)
        clearConnList(fpsConnections)
        fpsTaskToken = fpsTaskToken + 1
        pcall(function()
            RunService:Set3dRenderingEnabled(true)
        end)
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
-- [ EMOTES SYSTEM (YANZHUB NATIVE INTEGRATION) ]
-- The core 7yd7 emotes system is loaded from this repository as a module.
-- No standalone 7yd7 GUI (Settings.lua / Notify.lua / ToggleSettings / DiscordButton /
-- NotificationSystem) is fetched or created; everything runs inside YanzHub.
local EMOTES_SYSTEM_URL = "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/emotes-system.lua"
local EmotesIntegration = {
    loading = false,
    loaded = false,
    system = nil,
    adapter = nil,
    panel = nil,
    overlayHost = nil,
    subTabs = nil,
    activeSubTab = nil,
}

local PERMANENT_SYSTEM_TABS = { Settings = true, Emotes = true }

local TabModules = {}

-- [ TAB 1: GENERAL ]
function TabModules.General(ctx)
    return {
        Name = "General",
        Icon = "general",
        Group = "Modules",
        Order = 2,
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

-- [ TAB 7: SETTINGS (loaded from settings.lua) ]
function TabModules.Settings(ctx)
    if SettingsModule and type(SettingsModule.BuildTab) == "function" then
        return SettingsModule.BuildTab(ctx)
    end
    local initialPillPos = (type(ctx.GetFloatingPillPosition) == "function" and ctx.GetFloatingPillPosition()) or "Top Center"
    return {
        Name = "Settings",
        Icon = "settings",
        Group = "System",
        Order = 12,
        Items = {
            { section = "Interface" },
            {
                title = "Disable Notifications",
                description = "Mute all GUI and UI toast notifications",
                toggle = true,
                onToggle = function(enabled)
                    ctx.SetNotificationsDisabled(enabled)
                end,
            },
            {
                title = "Disable GUI animations",
                description = "Disable all GUI transitions, hover and motion animations",
                toggle = true,
                onToggle = function(enabled)
                    if type(ctx.SetAnimationsDisabled) == "function" then
                        ctx.SetAnimationsDisabled(enabled)
                    end
                end,
            },
            {
                title = "Toggle Button Position",
                description = "Move the minimized floating toggle button on screen",
                selectedValue = initialPillPos,
                selectedLabel = initialPillPos,
                dropdown = {
                    { label = "Top Left", value = "Top Left" },
                    { label = "Top Center", value = "Top Center" },
                    { label = "Top Right", value = "Top Right" },
                    { label = "Bottom Left", value = "Bottom Left" },
                    { label = "Bottom Center", value = "Bottom Center" },
                    { label = "Bottom Right", value = "Bottom Right" },
                },
                onSelect = function(value)
                    if type(ctx.SetFloatingPillPosition) == "function" then
                        ctx.SetFloatingPillPosition(value)
                    end
                end,
            },
            { section = "Graphic" },
            {
                title = "Remove Fog",
                description = "Remove distance fog and atmospheric haze for clearer visibility",
                toggle = true,
                onToggle = function(enabled)
                    if type(ctx.SetRemoveFogEnabled) == "function" then
                        ctx.SetRemoveFogEnabled(enabled)
                    end
                end,
            },
            {
                title = "Full Bright",
                description = "Maximize world brightness and disable dark shadows",
                toggle = true,
                onToggle = function(enabled)
                    if type(ctx.SetFullBrightEnabled) == "function" then
                        ctx.SetFullBrightEnabled(enabled)
                    end
                end,
            },
            {
                title = "FPS Boost",
                description = "Reduce textures, particles, water effects and shadows for higher FPS",
                toggle = true,
                onToggle = function(enabled)
                    if type(ctx.SetFpsBoostEnabled) == "function" then
                        ctx.SetFpsBoostEnabled(enabled)
                    end
                end,
            },
            {
                title = "Black Screen",
                description = "Cover the 3D world with black and disable 3D rendering while AFK",
                toggle = true,
                onToggle = function(enabled)
                    if type(ctx.SetBlackScreenEnabled) == "function" then
                        ctx.SetBlackScreenEnabled(enabled)
                    end
                end,
            },
            { section = "THEME" },
            {
                title = "Theme",
                description = "Overall colour scheme applied to the entire application",
                themeGrid = true,
            },
        },
    }
end

-- [ TAB 8: EMOTES (PERMANENT SYSTEM TAB) ]
function TabModules.Emotes(ctx)
    return {
        Name = "Emotes",
        Icon = "emotes",
        Group = "System",
        Order = 13,
        Items = {
            {
                section = "Emotes System",
            },
            {
                title = "Emotes Wheel & Settings",
                description = "Integrated wheel, favorites, animations, themes, HUD editor and backups",
                buttonLabel = "Open",
                onClick = function()
                    EmotesIntegration.SetVisible(true)
                    EmotesIntegration.Load()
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
    "Emotes",
}

local FLOATING_PILL_POSITIONS = {
    ["Top Left"] = true,
    ["Top Center"] = true,
    ["Top Right"] = true,
    ["Bottom Left"] = true,
    ["Bottom Center"] = true,
    ["Bottom Right"] = true,
}

local GIFT_BOX_POSITIONS = {
    ["Top Left"] = true,
    ["Top Right"] = true,
    ["Bottom Left"] = true,
    ["Bottom Right"] = true,
}

local function ResolveFloatingPillPosition(posName)
    if type(posName) == "string" and FLOATING_PILL_POSITIONS[posName] then
        return posName
    end
    return "Top Center"
end

local function ResolveGiftBoxPosition(posName)
    if type(posName) == "string" and GIFT_BOX_POSITIONS[posName] then
        return posName
    end
    return "Bottom Right"
end

local initialUIPrefs = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}
local floatingPillPosition = ResolveFloatingPillPosition(initialUIPrefs.FloatingPillPosition)
local initialGiftBoxCount = math.clamp(math.floor((tonumber(initialUIPrefs.GiftBoxCount) or 3) + 0.5), 1, 3)
local initialGiftBoxPosition = ResolveGiftBoxPosition(initialUIPrefs.GiftBoxPosition)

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
UI.MainStroke.Color = THEME.Border
UI.MainStroke.Thickness = 1
UI.MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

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

if animationsDisabled then
    UI.UIScale.Scale = targetScaleValue
else
    UI.UIScale.Scale = 0.01
    TweenService:Create(UI.UIScale, TWEEN_SPRING, {Scale = targetScaleValue}):Play()
end

-- [ FLOATING MINIMIZED PILL BUTTON ]
UI.FloatingPill = Instance.new("TextButton")
UI.FloatingPill.Name = "FloatingPill"
UI.FloatingPill.Parent = YanzHubUI
UI.FloatingPill.BackgroundColor3 = THEME.Void
UI.FloatingPill.AnchorPoint = Vector2.new(0.5, 0)
UI.FloatingPill.Position = UDim2.new(0.5, 0, 0, 16)
UI.FloatingPill.Size = UDim2.new(0, 122, 0, 36)
UI.FloatingPill.Text = ""
UI.FloatingPill.AutoButtonColor = false
UI.FloatingPill.Visible = false
UI.FloatingPill.ZIndex = 100

UI.PillScale = Instance.new("UIScale")
UI.PillScale.Name = "PillScale"
UI.PillScale.Scale = 1
UI.PillScale.Parent = UI.FloatingPill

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
UI.PillText.Position = UDim2.new(0, 36, 0, 0)
UI.PillText.Size = UDim2.new(1, -46, 1, 0)
UI.PillText.Font = Enum.Font.GothamBold
UI.PillText.Text = "YanzHub"
UI.PillText.TextColor3 = THEME.TextPrimary
UI.PillText.TextSize = 12
UI.PillText.TextXAlignment = Enum.TextXAlignment.Left
UI.PillText.ZIndex = 101

local function UpdateFloatingPillSize()
    if not (UI.FloatingPill and UI.PillText) then return end
    local textW = math.ceil(UI.PillText.TextBounds.X)
    local pillW = math.clamp(textW + 50, 112, 240)
    UI.FloatingPill.Size = UDim2.new(0, pillW, 0, 36)
end
UpdateFloatingPillSize()
TrackConnection(UI.PillText:GetPropertyChangedSignal("TextBounds"):Connect(UpdateFloatingPillSize))
TrackConnection(UI.PillText:GetPropertyChangedSignal("Text"):Connect(function()
    task.defer(UpdateFloatingPillSize)
end))

local function GetFloatingPillLayout(posName)
    local resolved = ResolveFloatingPillPosition(posName or floatingPillPosition)
    local topInset = 0
    pcall(function()
        local inset = GuiService:GetGuiInset()
        if typeof(inset) == "Vector2" then
            topInset = inset.Y
        end
    end)
    local sideTopY = math.max(topInset + 8, 16)

    if resolved == "Top Left" then
        return Vector2.new(0, 0), UDim2.new(0, 16, 0, sideTopY), -16
    elseif resolved == "Top Right" then
        return Vector2.new(1, 0), UDim2.new(1, -16, 0, sideTopY), -16
    elseif resolved == "Bottom Left" then
        return Vector2.new(0, 1), UDim2.new(0, 16, 1, -16), 16
    elseif resolved == "Bottom Center" then
        return Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), 16
    elseif resolved == "Bottom Right" then
        return Vector2.new(1, 1), UDim2.new(1, -16, 1, -16), 16
    end
    return Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 16), -16
end

local pillAnimSeq = 0
local activePillTweens = {}
local activeMainScaleTween = nil

local function CancelPillTweens()
    for _, tw in ipairs(activePillTweens) do
        pcall(function() tw:Cancel() end)
    end
    table.clear(activePillTweens)
end

local function ApplyFloatingPillLayout(animated)
    local anchor, targetPos = GetFloatingPillLayout(floatingPillPosition)
    UI.FloatingPill.AnchorPoint = anchor
    if animated and UI.FloatingPill.Visible then
        CancelPillTweens()
        local tw = TweenService:Create(UI.FloatingPill, TWEEN_SMOOTH, {Position = targetPos})
        table.insert(activePillTweens, tw)
        tw:Play()
    else
        UI.FloatingPill.Position = targetPos
    end
end
ApplyFloatingPillLayout(false)

local isSearchOpen = false
local CloseSearchOverlay

local function ShowFloatingPillAnimated()
    pillAnimSeq = pillAnimSeq + 1
    local mySeq = pillAnimSeq
    CancelPillTweens()
    UpdateFloatingPillSize()

    local anchor, targetPos, slideDy = GetFloatingPillLayout(floatingPillPosition)
    local targetBgAlpha = transparentBgEnabled and 0.22 or 0

    if animationsDisabled then
        UI.FloatingPill.AnchorPoint = anchor
        UI.FloatingPill.Position = targetPos
        UI.PillScale.Scale = 1
        UI.FloatingPill.BackgroundTransparency = targetBgAlpha
        UI.PillStroke.Transparency = 0
        UI.PillIcon.ImageTransparency = 0
        UI.PillText.TextTransparency = 0
        UI.FloatingPill.Visible = true
        return mySeq
    end

    UI.FloatingPill.AnchorPoint = anchor
    UI.FloatingPill.Position = UDim2.new(
        targetPos.X.Scale,
        targetPos.X.Offset,
        targetPos.Y.Scale,
        targetPos.Y.Offset + slideDy
    )
    UI.PillScale.Scale = 0.72
    UI.FloatingPill.BackgroundTransparency = 1
    UI.PillStroke.Transparency = 1
    UI.PillIcon.ImageTransparency = 1
    UI.PillText.TextTransparency = 1
    UI.FloatingPill.Visible = true

    local twScale = TweenService:Create(UI.PillScale, TWEEN_SPRING, {Scale = 1})
    local twMain = TweenService:Create(UI.FloatingPill, TWEEN_SMOOTH, {
        Position = targetPos,
        BackgroundTransparency = targetBgAlpha,
    })
    local twStroke = TweenService:Create(UI.PillStroke, TWEEN_SMOOTH, {Transparency = 0})
    local twIcon = TweenService:Create(UI.PillIcon, TWEEN_SMOOTH, {ImageTransparency = 0})
    local twText = TweenService:Create(UI.PillText, TWEEN_SMOOTH, {TextTransparency = 0})

    table.insert(activePillTweens, twScale)
    table.insert(activePillTweens, twMain)
    table.insert(activePillTweens, twStroke)
    table.insert(activePillTweens, twIcon)
    table.insert(activePillTweens, twText)

    for _, tw in ipairs(activePillTweens) do
        tw:Play()
    end

    return mySeq
end

local function HideFloatingPillAnimated(instant)
    pillAnimSeq = pillAnimSeq + 1
    local mySeq = pillAnimSeq
    CancelPillTweens()

    if instant or animationsDisabled or not UI.FloatingPill.Visible then
        UI.FloatingPill.Visible = false
        UI.PillScale.Scale = 1
        UI.FloatingPill.BackgroundTransparency = transparentBgEnabled and 0.22 or 0
        UI.PillStroke.Transparency = 0
        UI.PillIcon.ImageTransparency = 0
        UI.PillText.TextTransparency = 0
        return
    end

    local _, targetPos, slideDy = GetFloatingPillLayout(floatingPillPosition)
    local outPos = UDim2.new(
        targetPos.X.Scale,
        targetPos.X.Offset,
        targetPos.Y.Scale,
        targetPos.Y.Offset + (slideDy * 0.6)
    )
    local outTweenInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    local twScale = TweenService:Create(UI.PillScale, outTweenInfo, {Scale = 0.78})
    local twMain = TweenService:Create(UI.FloatingPill, outTweenInfo, {
        Position = outPos,
        BackgroundTransparency = 1,
    })
    local twStroke = TweenService:Create(UI.PillStroke, outTweenInfo, {Transparency = 1})
    local twIcon = TweenService:Create(UI.PillIcon, outTweenInfo, {ImageTransparency = 1})
    local twText = TweenService:Create(UI.PillText, outTweenInfo, {TextTransparency = 1})

    table.insert(activePillTweens, twScale)
    table.insert(activePillTweens, twMain)
    table.insert(activePillTweens, twStroke)
    table.insert(activePillTweens, twIcon)
    table.insert(activePillTweens, twText)

    twMain.Completed:Connect(function()
        if mySeq == pillAnimSeq and UI.FloatingPill and UI.FloatingPill.Parent then
            UI.FloatingPill.Visible = false
            UI.FloatingPill.Position = targetPos
            UI.PillScale.Scale = 1
        end
    end)

    for _, tw in ipairs(activePillTweens) do
        tw:Play()
    end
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
    if activeMainScaleTween then
        pcall(function() activeMainScaleTween:Cancel() end)
        activeMainScaleTween = nil
    end

    if isGuiVisible then
        HideFloatingPillAnimated(animationsDisabled)
        UI.MainFrame.Visible = true
        local goalScale = isWindowMaximized and 1 or targetScaleValue
        if animationsDisabled then
            UI.UIScale.Scale = goalScale
        else
            local tw = TweenService:Create(UI.UIScale, TWEEN_SPRING, {
                Scale = goalScale
            })
            activeMainScaleTween = tw
            tw:Play()
        end
        if Winter3D and Winter3D.SyncGiftVisibility then
            Winter3D.SyncGiftVisibility()
        end
    else
        if isSearchOpen and CloseSearchOverlay then
            CloseSearchOverlay(true)
        end
        if Winter3D and Winter3D.SyncGiftVisibility then
            Winter3D.SyncGiftVisibility()
        end
        if animationsDisabled then
            UI.UIScale.Scale = isWindowMaximized and 1 or targetScaleValue
            UI.MainFrame.Visible = false
            ShowFloatingPillAnimated()
        else
            local shrink = TweenService:Create(UI.UIScale, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Scale = 0.01})
            activeMainScaleTween = shrink
            shrink:Play()
            shrink.Completed:Connect(function()
                if not isGuiVisible then
                    UI.MainFrame.Visible = false
                    ShowFloatingPillAnimated()
                end
            end)
        end
    end
end

UI.FloatingPill.MouseButton1Click:Connect(ToggleGuiState)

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

    if isSearchOpen and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
        if CloseSearchOverlay then
            CloseSearchOverlay(false)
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

-- [ LEFT SIDEBAR NAVIGATION ]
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
UI.LogoBox.BackgroundTransparency = 1
UI.LogoBox.BorderSizePixel = 0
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
UI.LogoBoxStroke.Thickness = 0
UI.LogoBoxStroke.Transparency = 1
UI.LogoBoxStroke.Parent = UI.LogoBox

UI.BrandIcon = Instance.new("ImageLabel")
UI.BrandIcon.Name = "BrandLogo"
UI.BrandIcon.Parent = UI.LogoBox
UI.BrandIcon.BackgroundTransparency = 1
UI.BrandIcon.BorderSizePixel = 0
UI.BrandIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.BrandIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
UI.BrandIcon.Size = UDim2.new(1, 0, 1, 0)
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

UI.NavScroll = Instance.new("ScrollingFrame")
UI.NavScroll.Name = "NavScroll"
UI.NavScroll.Parent = UI.Sidebar
UI.NavScroll.BackgroundTransparency = 1
UI.NavScroll.BorderSizePixel = 0
UI.NavScroll.Position = UDim2.new(0, 0, 0, 72)
UI.NavScroll.Size = UDim2.new(1, -1, 1, -176)
UI.NavScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.NavScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.NavScroll.ClipsDescendants = true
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
    lbl:SetAttribute("HiddenByClearDefault", false)
    if isSidebarCollapsed then
        lbl.Visible = false
    end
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

    local defaultIconX = isImageIcon and 11 or 12
    local icon
    if isImageIcon then
        icon = Instance.new("ImageLabel")
        icon.Name = "TabImageIcon"
        icon.Parent = btn
        icon.BackgroundTransparency = 1
        icon.BorderSizePixel = 0
        icon.Size = UDim2.new(0, 16, 0, 16)
        icon.Image = resolvedIconAsset
        icon.ImageColor3 = THEME.TextSecondary
        icon.ScaleType = Enum.ScaleType.Fit
        icon.ZIndex = 7
    else
        icon = IconEngine.Create(iconName, btn, 15, THEME.TextSecondary, 7)
    end

    if isSidebarCollapsed then
        icon.AnchorPoint = Vector2.new(0.5, 0.5)
        icon.Position = UDim2.new(0.5, 0, 0.5, 0)
    else
        icon.AnchorPoint = Vector2.new(0, 0.5)
        icon.Position = UDim2.new(0, defaultIconX, 0.5, 0)
    end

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
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Visible = not isSidebarCollapsed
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
        DefaultIconX = defaultIconX,
        TintIcon = tintNavIcon,
        Label = label,
        ActiveBar = pill,
        Stroke = stroke
    }
end

UI.SidebarToggleBtn = Instance.new("TextButton")
UI.SidebarToggleBtn.Name = "SidebarToggleBtn"
UI.SidebarToggleBtn.Parent = UI.Sidebar
UI.SidebarToggleBtn.BackgroundColor3 = THEME.Card
UI.SidebarToggleBtn.BackgroundTransparency = GetCardTransparency(false)
UI.SidebarToggleBtn.BorderSizePixel = 0
UI.SidebarToggleBtn.Position = UDim2.new(0, 10, 1, -98)
UI.SidebarToggleBtn.Size = UDim2.new(1, -21, 0, 30)
UI.SidebarToggleBtn.Text = ""
UI.SidebarToggleBtn.AutoButtonColor = false
UI.SidebarToggleBtn.ZIndex = 6

do
    local ToggleBtnCorner = Instance.new("UICorner")
    ToggleBtnCorner.CornerRadius = UDim.new(0, 8)
    ToggleBtnCorner.Parent = UI.SidebarToggleBtn
end

UI.SidebarToggleStroke = Instance.new("UIStroke")
UI.SidebarToggleStroke.Color = THEME.Border
UI.SidebarToggleStroke.Thickness = 1
UI.SidebarToggleStroke.Parent = UI.SidebarToggleBtn

UI.SidebarToggleIcon = IconEngine.Create("sidebar", UI.SidebarToggleBtn, 14, THEME.TextSecondary, 7)
UI.SidebarToggleIcon.AnchorPoint = Vector2.new(0, 0.5)
UI.SidebarToggleIcon.Position = UDim2.new(0, 12, 0.5, 0)

UI.SidebarToggleLabel = Instance.new("TextLabel")
UI.SidebarToggleLabel.Name = "Label"
UI.SidebarToggleLabel.Parent = UI.SidebarToggleBtn
UI.SidebarToggleLabel.BackgroundTransparency = 1
UI.SidebarToggleLabel.Position = UDim2.new(0, 34, 0, 0)
UI.SidebarToggleLabel.Size = UDim2.new(1, -56, 1, 0)
UI.SidebarToggleLabel.Font = Enum.Font.GothamMedium
UI.SidebarToggleLabel.Text = "Sidebar"
UI.SidebarToggleLabel.TextColor3 = THEME.TextSecondary
UI.SidebarToggleLabel.TextSize = 11
UI.SidebarToggleLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.SidebarToggleLabel.ZIndex = 7

UI.SidebarToggleArrow = IconEngine.Create("chevron", UI.SidebarToggleBtn, 10, THEME.TextMuted, 7)
UI.SidebarToggleArrow.AnchorPoint = Vector2.new(1, 0.5)
UI.SidebarToggleArrow.Position = UDim2.new(1, -10, 0.5, 0)
UI.SidebarToggleArrow.Rotation = 180

UI.SidebarToggleBtn.MouseEnter:Connect(function()
    TweenService:Create(UI.SidebarToggleBtn, TWEEN_FAST, {
        BackgroundColor3 = THEME.CardHover,
        BackgroundTransparency = GetCardTransparency(true)
    }):Play()
    TweenService:Create(UI.SidebarToggleStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
    TweenService:Create(UI.SidebarToggleLabel, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
    IconEngine.SetColor(UI.SidebarToggleIcon, THEME.Accent, true)
    IconEngine.SetColor(UI.SidebarToggleArrow, THEME.TextPrimary, true)
end)

UI.SidebarToggleBtn.MouseLeave:Connect(function()
    TweenService:Create(UI.SidebarToggleBtn, TWEEN_FAST, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = GetCardTransparency(false)
    }):Play()
    TweenService:Create(UI.SidebarToggleStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
    TweenService:Create(UI.SidebarToggleLabel, TWEEN_FAST, {TextColor3 = THEME.TextSecondary}):Play()
    IconEngine.SetColor(UI.SidebarToggleIcon, isSidebarCollapsed and THEME.Accent or THEME.TextSecondary, true)
    IconEngine.SetColor(UI.SidebarToggleArrow, THEME.TextMuted, true)
end)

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

-- [ TOP HEADER BAR ]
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

local topBarSystemItems = {}
local topBarTooltips = {}
local SyncSearchButtonState

local function CreateTopBarDivider(name, rightOffset)
    local sep = Instance.new("Frame")
    sep.Name = name
    sep.Parent = UI.TopBar
    sep.BackgroundColor3 = THEME.Border
    sep.BorderSizePixel = 0
    sep.AnchorPoint = Vector2.new(1, 0.5)
    sep.Position = UDim2.new(1, -rightOffset, 0.5, 0)
    sep.Size = UDim2.new(0, 1, 0, 16)
    sep.ZIndex = 6
    return sep
end

local function AttachTopBarTooltip(btn, tooltipText)
    if type(tooltipText) ~= "string" or tooltipText == "" then
        return nil
    end
    local tipFrame = Instance.new("Frame")
    tipFrame.Name = "Tooltip"
    tipFrame.Parent = btn
    tipFrame.BackgroundColor3 = THEME.Void
    tipFrame.BorderSizePixel = 0
    tipFrame.AnchorPoint = Vector2.new(0.5, 0)
    tipFrame.Position = UDim2.new(0.5, 0, 1, 6)
    tipFrame.Size = UDim2.new(0, 0, 0, 20)
    tipFrame.AutomaticSize = Enum.AutomaticSize.X
    tipFrame.Visible = false
    tipFrame.ZIndex = 45

    local tipCorner = Instance.new("UICorner")
    tipCorner.CornerRadius = UDim.new(0, 5)
    tipCorner.Parent = tipFrame

    local tipStroke = Instance.new("UIStroke")
    tipStroke.Color = THEME.BorderBright
    tipStroke.Thickness = 1
    tipStroke.Transparency = 0.25
    tipStroke.Parent = tipFrame

    local tipPad = Instance.new("UIPadding")
    tipPad.PaddingLeft = UDim.new(0, 7)
    tipPad.PaddingRight = UDim.new(0, 7)
    tipPad.Parent = tipFrame

    local tipLabel = Instance.new("TextLabel")
    tipLabel.Parent = tipFrame
    tipLabel.BackgroundTransparency = 1
    tipLabel.Size = UDim2.new(0, 0, 1, 0)
    tipLabel.AutomaticSize = Enum.AutomaticSize.X
    tipLabel.Font = Enum.Font.GothamMedium
    tipLabel.Text = tooltipText
    tipLabel.TextColor3 = THEME.TextPrimary
    tipLabel.TextSize = 10
    tipLabel.ZIndex = 46

    table.insert(topBarTooltips, {
        Frame = tipFrame,
        Stroke = tipStroke,
        Label = tipLabel,
    })

    return tipFrame
end

local function CreateTopBarSystemButton(name, targetName, iconName, rightOffset, tooltipText)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Parent = UI.TopBar
    btn.BackgroundColor3 = THEME.CardHover
    btn.BackgroundTransparency = 1
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -rightOffset, 0.5, 0)
    btn.Size = UDim2.new(0, 28, 0, 28)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 7
    btn:SetAttribute("Selected", false)

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = THEME.BorderBright
    stroke.Thickness = 1
    stroke.Transparency = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = btn

    local activeBar = Instance.new("Frame")
    activeBar.Name = "ActiveBar"
    activeBar.Parent = btn
    activeBar.BackgroundColor3 = THEME.Accent
    activeBar.BorderSizePixel = 0
    activeBar.AnchorPoint = Vector2.new(0.5, 1)
    activeBar.Position = UDim2.new(0.5, 0, 1, -2)
    activeBar.Size = UDim2.new(0, 0, 0, 2)
    activeBar.ZIndex = 8

    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = activeBar

    local icon = IconEngine.Create(iconName, btn, 13, THEME.TextSecondary, 8)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.new(0.5, 0, 0.5, 0)

    local tooltip = AttachTopBarTooltip(btn, tooltipText)

    btn.MouseEnter:Connect(function()
        if tooltip then tooltip.Visible = true end
        if not btn:GetAttribute("Selected") then
            TweenService:Create(btn, TWEEN_FAST, {
                BackgroundTransparency = 0,
                BackgroundColor3 = THEME.CardHover
            }):Play()
            TweenService:Create(stroke, TWEEN_FAST, {
                Color = THEME.BorderBright,
                Transparency = 0.5
            }):Play()
            IconEngine.SetColor(icon, THEME.TextPrimary, true)
        end
    end)

    btn.MouseLeave:Connect(function()
        if tooltip then tooltip.Visible = false end
        if not btn:GetAttribute("Selected") then
            TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
            TweenService:Create(stroke, TWEEN_FAST, {Transparency = 1}):Play()
            IconEngine.SetColor(icon, THEME.TextSecondary, true)
        end
    end)

    btn.MouseButton1Click:Connect(function()
        if tooltip then tooltip.Visible = false end
    end)

    local entry = {
        Name = targetName,
        Button = btn,
        Icon = icon,
        Stroke = stroke,
        ActiveBar = activeBar,
        Tooltip = tooltip,
    }
    table.insert(topBarSystemItems, entry)
    return btn, icon, stroke, activeBar
end

-- [ TOPBAR SEARCH ICON BUTTON + CENTER EXPANDING SEARCH OVERLAY ]
UI.SearchBtn = Instance.new("TextButton")
UI.SearchBtn.Name = "SearchBtn"
UI.SearchBtn.Parent = UI.TopBar
UI.SearchBtn.BackgroundColor3 = THEME.CardHover
UI.SearchBtn.BackgroundTransparency = 1
UI.SearchBtn.AnchorPoint = Vector2.new(1, 0.5)
UI.SearchBtn.Position = UDim2.new(1, -224, 0.5, 0)
UI.SearchBtn.Size = UDim2.new(0, 28, 0, 28)
UI.SearchBtn.Text = ""
UI.SearchBtn.AutoButtonColor = false
UI.SearchBtn.ZIndex = 7
UI.SearchBtn:SetAttribute("Selected", false)

do
    local SearchBtnCorner = Instance.new("UICorner")
    SearchBtnCorner.CornerRadius = UDim.new(0, 6)
    SearchBtnCorner.Parent = UI.SearchBtn
end

UI.SearchBtnStroke = Instance.new("UIStroke")
UI.SearchBtnStroke.Color = THEME.BorderBright
UI.SearchBtnStroke.Thickness = 1
UI.SearchBtnStroke.Transparency = 1
UI.SearchBtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
UI.SearchBtnStroke.Parent = UI.SearchBtn

UI.SearchBtnIcon = IconEngine.Create("search", UI.SearchBtn, 13, THEME.TextSecondary, 8)
UI.SearchBtnIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.SearchBtnIcon.Position = UDim2.new(0.5, 0, 0.5, 0)

UI.SearchActiveDot = Instance.new("Frame")
UI.SearchActiveDot.Name = "SearchActiveDot"
UI.SearchActiveDot.Parent = UI.SearchBtn
UI.SearchActiveDot.BackgroundColor3 = THEME.Accent
UI.SearchActiveDot.BorderSizePixel = 0
UI.SearchActiveDot.AnchorPoint = Vector2.new(1, 0)
UI.SearchActiveDot.Position = UDim2.new(1, -4, 0, 4)
UI.SearchActiveDot.Size = UDim2.new(0, 5, 0, 5)
UI.SearchActiveDot.Visible = false
UI.SearchActiveDot.ZIndex = 9

do
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = UI.SearchActiveDot
end

local searchBtnTooltip = AttachTopBarTooltip(UI.SearchBtn, "Search")

UI.SearchOverlay = Instance.new("Frame")
UI.SearchOverlay.Name = "SearchOverlay"
UI.SearchOverlay.Parent = UI.MainFrame
UI.SearchOverlay.BackgroundTransparency = 1
UI.SearchOverlay.BorderSizePixel = 0
UI.SearchOverlay.Size = UDim2.new(1, 0, 1, 0)
UI.SearchOverlay.Visible = false
UI.SearchOverlay.ZIndex = 80

UI.SearchBackdrop = Instance.new("TextButton")
UI.SearchBackdrop.Name = "SearchBackdrop"
UI.SearchBackdrop.Parent = UI.SearchOverlay
UI.SearchBackdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
UI.SearchBackdrop.BackgroundTransparency = 1
UI.SearchBackdrop.BorderSizePixel = 0
UI.SearchBackdrop.Size = UDim2.new(1, 0, 1, 0)
UI.SearchBackdrop.Text = ""
UI.SearchBackdrop.AutoButtonColor = false
UI.SearchBackdrop.Active = true
UI.SearchBackdrop.ZIndex = 80

do
    local backdropCorner = Instance.new("UICorner")
    backdropCorner.CornerRadius = UDim.new(0, WINDOW_RADIUS)
    backdropCorner.Parent = UI.SearchBackdrop
end

UI.SearchBoxFrame = Instance.new("Frame")
UI.SearchBoxFrame.Name = "SearchBoxFrame"
UI.SearchBoxFrame.Parent = UI.SearchOverlay
UI.SearchBoxFrame.BackgroundColor3 = THEME.Sidebar
UI.SearchBoxFrame.BackgroundTransparency = 0
UI.SearchBoxFrame.BorderSizePixel = 0
UI.SearchBoxFrame.AnchorPoint = Vector2.new(0.5, 0.5)
UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
UI.SearchBoxFrame.Size = UDim2.new(0.64, 0, 0, 48)
UI.SearchBoxFrame.Active = true
UI.SearchBoxFrame.ZIndex = 82

do
    local SearchSizeLimit = Instance.new("UISizeConstraint")
    SearchSizeLimit.MinSize = Vector2.new(260, 48)
    SearchSizeLimit.MaxSize = Vector2.new(440, 48)
    SearchSizeLimit.Parent = UI.SearchBoxFrame

    local SearchCorner = Instance.new("UICorner")
    SearchCorner.CornerRadius = UDim.new(0, 12)
    SearchCorner.Parent = UI.SearchBoxFrame
end

UI.SearchScale = Instance.new("UIScale")
UI.SearchScale.Name = "SearchScale"
UI.SearchScale.Scale = 1
UI.SearchScale.Parent = UI.SearchBoxFrame

UI.SearchStroke = Instance.new("UIStroke")
UI.SearchStroke.Color = THEME.Accent
UI.SearchStroke.Thickness = 1.2
UI.SearchStroke.Transparency = 0.2
UI.SearchStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
UI.SearchStroke.Parent = UI.SearchBoxFrame

UI.SearchIcon = IconEngine.Create("search", UI.SearchBoxFrame, 15, THEME.Accent, 83)
UI.SearchIcon.AnchorPoint = Vector2.new(0, 0.5)
UI.SearchIcon.Position = UDim2.new(0, 16, 0.5, 0)

UI.SearchInput = Instance.new("TextBox")
UI.SearchInput.Name = "SearchInput"
UI.SearchInput.Parent = UI.SearchBoxFrame
UI.SearchInput.BackgroundTransparency = 1
UI.SearchInput.Position = UDim2.new(0, 40, 0, 0)
UI.SearchInput.Size = UDim2.new(1, -84, 1, 0)
UI.SearchInput.Font = Enum.Font.GothamMedium
UI.SearchInput.PlaceholderText = "Search features, games, emotes..."
UI.SearchInput.PlaceholderColor3 = THEME.TextMuted
UI.SearchInput.Text = ""
UI.SearchInput.TextColor3 = THEME.TextPrimary
UI.SearchInput.TextSize = 13
UI.SearchInput.TextXAlignment = Enum.TextXAlignment.Left
UI.SearchInput.ClearTextOnFocus = false
UI.SearchInput.ZIndex = 83

UI.SearchClearBtn = Instance.new("TextButton")
UI.SearchClearBtn.Name = "SearchClearBtn"
UI.SearchClearBtn.Parent = UI.SearchBoxFrame
UI.SearchClearBtn.BackgroundColor3 = THEME.Elevated
UI.SearchClearBtn.BorderSizePixel = 0
UI.SearchClearBtn.AnchorPoint = Vector2.new(1, 0.5)
UI.SearchClearBtn.Position = UDim2.new(1, -42, 0.5, 0)
UI.SearchClearBtn.Size = UDim2.new(0, 40, 0, 24)
UI.SearchClearBtn.Font = Enum.Font.GothamBold
UI.SearchClearBtn.Text = "Clear"
UI.SearchClearBtn.TextColor3 = THEME.TextSecondary
UI.SearchClearBtn.TextSize = 10
UI.SearchClearBtn.AutoButtonColor = false
UI.SearchClearBtn.Visible = false
UI.SearchClearBtn.ZIndex = 83

do
    local clearCorner = Instance.new("UICorner")
    clearCorner.CornerRadius = UDim.new(0, 6)
    clearCorner.Parent = UI.SearchClearBtn
end

UI.SearchCloseBtn = Instance.new("TextButton")
UI.SearchCloseBtn.Name = "SearchCloseBtn"
UI.SearchCloseBtn.Parent = UI.SearchBoxFrame
UI.SearchCloseBtn.BackgroundColor3 = THEME.CardHover
UI.SearchCloseBtn.BackgroundTransparency = 1
UI.SearchCloseBtn.BorderSizePixel = 0
UI.SearchCloseBtn.AnchorPoint = Vector2.new(1, 0.5)
UI.SearchCloseBtn.Position = UDim2.new(1, -10, 0.5, 0)
UI.SearchCloseBtn.Size = UDim2.new(0, 26, 0, 26)
UI.SearchCloseBtn.Text = ""
UI.SearchCloseBtn.AutoButtonColor = false
UI.SearchCloseBtn.ZIndex = 83

do
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = UI.SearchCloseBtn
end

UI.SearchCloseIcon = IconEngine.Create("close", UI.SearchCloseBtn, 11, THEME.TextSecondary, 84)
UI.SearchCloseIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.SearchCloseIcon.Position = UDim2.new(0.5, 0, 0.5, 0)

local searchAnimSeq = 0

SyncSearchButtonState = function(animated)
    local hasQuery = (UI.SearchInput and UI.SearchInput.Text ~= "")
    if UI.SearchActiveDot then
        UI.SearchActiveDot.Visible = hasQuery and not isSearchOpen
        UI.SearchActiveDot.BackgroundColor3 = THEME.Accent
    end
    if UI.SearchClearBtn then
        UI.SearchClearBtn.Visible = hasQuery
    end
    if UI.SearchInput then
        UI.SearchInput.Size = UDim2.new(1, hasQuery and -130 or -84, 1, 0)
    end
    if UI.SearchBtn then
        UI.SearchBtn:SetAttribute("Selected", isSearchOpen)
        local active = isSearchOpen or hasQuery
        local doAnim = (animated == true) and (not animationsDisabled)
        local bgProps = {
            BackgroundTransparency = isSearchOpen and (transparentBgEnabled and 0.24 or 0) or 1,
            BackgroundColor3 = isSearchOpen and THEME.ActiveTab or THEME.CardHover,
        }
        local strokeProps = {
            Color = isSearchOpen and THEME.Accent or THEME.BorderBright,
            Transparency = isSearchOpen and 0.25 or 1,
        }
        if doAnim then
            TweenService:Create(UI.SearchBtn, TWEEN_FAST, bgProps):Play()
            TweenService:Create(UI.SearchBtnStroke, TWEEN_FAST, strokeProps):Play()
        else
            UI.SearchBtn.BackgroundTransparency = bgProps.BackgroundTransparency
            UI.SearchBtn.BackgroundColor3 = bgProps.BackgroundColor3
            UI.SearchBtnStroke.Color = strokeProps.Color
            UI.SearchBtnStroke.Transparency = strokeProps.Transparency
        end
        IconEngine.SetColor(UI.SearchBtnIcon, active and THEME.Accent or THEME.TextSecondary, doAnim)
    end
end

local function OpenSearchOverlay()
    if isSearchOpen then
        if UI.SearchInput and UI.SearchInput.Parent then
            UI.SearchInput:CaptureFocus()
        end
        return
    end
    isSearchOpen = true
    searchAnimSeq = searchAnimSeq + 1
    if searchBtnTooltip then searchBtnTooltip.Visible = false end

    UI.SearchBoxFrame.BackgroundColor3 = THEME.Sidebar
    UI.SearchBoxFrame.BackgroundTransparency = transparentBgEnabled and 0.08 or 0
    UI.SearchStroke.Color = THEME.Accent
    IconEngine.SetColor(UI.SearchIcon, THEME.Accent, false)
    UI.SearchOverlay.Visible = true
    SyncSearchButtonState(true)

    if animationsDisabled then
        UI.SearchBackdrop.BackgroundTransparency = 0.48
        UI.SearchScale.Scale = 1
        UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    else
        UI.SearchBackdrop.BackgroundTransparency = 1
        UI.SearchScale.Scale = 0.80
        UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, -14)
        TweenService:Create(UI.SearchBackdrop, TWEEN_SMOOTH, {BackgroundTransparency = 0.48}):Play()
        TweenService:Create(UI.SearchScale, TWEEN_SPRING, {Scale = 1}):Play()
        TweenService:Create(UI.SearchBoxFrame, TWEEN_SMOOTH, {Position = UDim2.new(0.5, 0, 0.5, 0)}):Play()
    end

    task.defer(function()
        if isSearchOpen and UI.SearchInput and UI.SearchInput.Parent then
            UI.SearchInput:CaptureFocus()
        end
    end)
end

CloseSearchOverlay = function(instant)
    if not isSearchOpen then return end
    isSearchOpen = false
    searchAnimSeq = searchAnimSeq + 1
    local mySeq = searchAnimSeq

    if UI.SearchInput and UI.SearchInput:IsFocused() then
        UI.SearchInput:ReleaseFocus()
    end
    SyncSearchButtonState(not instant)

    if instant or animationsDisabled then
        UI.SearchOverlay.Visible = false
        UI.SearchBackdrop.BackgroundTransparency = 1
        UI.SearchScale.Scale = 1
        UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
        return
    end

    TweenService:Create(UI.SearchScale, TWEEN_FAST, {Scale = 0.88}):Play()
    TweenService:Create(UI.SearchBoxFrame, TWEEN_FAST, {Position = UDim2.new(0.5, 0, 0.5, -10)}):Play()
    local fade = TweenService:Create(UI.SearchBackdrop, TWEEN_FAST, {BackgroundTransparency = 1})
    fade:Play()
    fade.Completed:Connect(function()
        if mySeq == searchAnimSeq and not isSearchOpen and UI.SearchOverlay then
            UI.SearchOverlay.Visible = false
            UI.SearchScale.Scale = 1
            UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
        end
    end)
end

local function ToggleSearchOverlay()
    if isSearchOpen then
        CloseSearchOverlay(false)
    else
        OpenSearchOverlay()
    end
end

UI.SearchBtn.MouseEnter:Connect(function()
    if searchBtnTooltip and not isSearchOpen then
        searchBtnTooltip.Visible = true
    end
    if not isSearchOpen then
        TweenService:Create(UI.SearchBtn, TWEEN_FAST, {
            BackgroundTransparency = 0,
            BackgroundColor3 = THEME.CardHover
        }):Play()
        TweenService:Create(UI.SearchBtnStroke, TWEEN_FAST, {
            Color = THEME.BorderBright,
            Transparency = 0.5
        }):Play()
        IconEngine.SetColor(UI.SearchBtnIcon, THEME.TextPrimary, true)
    end
end)

UI.SearchBtn.MouseLeave:Connect(function()
    if searchBtnTooltip then searchBtnTooltip.Visible = false end
    if not isSearchOpen then
        SyncSearchButtonState(true)
    end
end)

UI.SearchBtn.MouseButton1Click:Connect(ToggleSearchOverlay)
UI.SearchBackdrop.MouseButton1Click:Connect(function()
    CloseSearchOverlay(false)
end)
UI.SearchCloseBtn.MouseEnter:Connect(function()
    TweenService:Create(UI.SearchCloseBtn, TWEEN_FAST, {
        BackgroundTransparency = 0,
        BackgroundColor3 = THEME.CardHover
    }):Play()
    IconEngine.SetColor(UI.SearchCloseIcon, THEME.TextPrimary, true)
end)
UI.SearchCloseBtn.MouseLeave:Connect(function()
    TweenService:Create(UI.SearchCloseBtn, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
    IconEngine.SetColor(UI.SearchCloseIcon, THEME.TextSecondary, true)
end)
UI.SearchCloseBtn.MouseButton1Click:Connect(function()
    CloseSearchOverlay(false)
end)
UI.SearchClearBtn.MouseEnter:Connect(function()
    TweenService:Create(UI.SearchClearBtn, TWEEN_FAST, {
        BackgroundColor3 = THEME.CardHover,
        TextColor3 = THEME.TextPrimary
    }):Play()
end)
UI.SearchClearBtn.MouseLeave:Connect(function()
    TweenService:Create(UI.SearchClearBtn, TWEEN_FAST, {
        BackgroundColor3 = THEME.Elevated,
        TextColor3 = THEME.TextSecondary
    }):Play()
end)
UI.SearchClearBtn.MouseButton1Click:Connect(function()
    UI.SearchInput.Text = ""
    SyncSearchButtonState(true)
    if isSearchOpen and UI.SearchInput and UI.SearchInput.Parent then
        UI.SearchInput:CaptureFocus()
    end
end)

UI.SearchInput.Focused:Connect(function()
    TweenService:Create(UI.SearchStroke, TWEEN_FAST, {Color = THEME.Accent, Transparency = 0.1}):Play()
    IconEngine.SetColor(UI.SearchIcon, THEME.Accent, true)
end)
UI.SearchInput.FocusLost:Connect(function(enterPressed)
    TweenService:Create(UI.SearchStroke, TWEEN_FAST, {Color = THEME.BorderBright, Transparency = 0.25}):Play()
    if enterPressed and isSearchOpen then
        CloseSearchOverlay(false)
    end
end)

UI.TopBarSearchSep = CreateTopBarDivider("TopBarSearchSep", 216)

-- [ TOPBAR PERMANENT SYSTEM ICON BUTTONS ]
UI.TopBarGamesBtn, UI.TopBarGamesIcon, UI.TopBarGamesStroke = CreateTopBarSystemButton("TopBarGamesBtn", "Supported Games", "games", 182, "Supported Games")
UI.TopBarEmotesBtn, UI.TopBarEmotesIcon, UI.TopBarEmotesStroke = CreateTopBarSystemButton("TopBarEmotesBtn", "Emotes", "emotes", 150, "Emotes")
UI.TopBarSettingsBtn, UI.TopBarSettingsIcon, UI.TopBarSettingsStroke = CreateTopBarSystemButton("TopBarSettingsBtn", "Settings", "settings", 118, "Settings")

UI.TopBarControlSep = CreateTopBarDivider("TopBarControlSep", 110)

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
            Transparency = isDanger and 0.35 or 0.5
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

UI.MinimizeBtn, UI.MinimizeIcon, UI.MinimizeStroke = CreateWindowControl("MinimizeBtn", "minimize", 76, false)
UI.MaximizeBtn, UI.MaximizeIcon, UI.MaximizeStroke = CreateWindowControl("MaximizeBtn", "maximize", 44, false)
UI.CloseBtn, UI.CloseIcon, UI.CloseStroke = CreateWindowControl("CloseBtn", "close", 12, true)

UI.MinimizeBtn.MouseButton1Click:Connect(ToggleGuiState)
UI.CloseBtn.MouseButton1Click:Connect(ToggleGuiState)

UpdateResponsiveTopBar = function(animated)
end


local TWEEN_MAXIMIZE = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local activeMaximizeTweens = {}
local maximizeIconSeq = 0

local function cancelMaximizeTweens()
    for _, tw in ipairs(activeMaximizeTweens) do
        pcall(function() tw:Cancel() end)
    end
    table.clear(activeMaximizeTweens)
end

local function computeNormalTargetScale()
    local viewport = GetViewportSize()
    local availableW = math.max(viewport.X - 28, 1)
    local availableH = math.max(viewport.Y - 36, 1)
    local refW = math.max(savedWindowSize.X.Offset, MIN_WINDOW_WIDTH)
    local refH = math.max(savedWindowSize.Y.Offset, MIN_WINDOW_HEIGHT)
    return math.clamp(math.min(availableW / refW, availableH / refH), 0.38, 1)
end

local function animateMaximizeIcon(iconName, rotateFrom)
    maximizeIconSeq = maximizeIconSeq + 1
    local mySeq = maximizeIconSeq
    local oldIcon = UI.MaximizeIcon

    if animationsDisabled then
        if oldIcon and oldIcon.Parent then
            oldIcon:Destroy()
        end
        local newIcon = IconEngine.Create(iconName, UI.MaximizeBtn, 12, THEME.TextPrimary, 8)
        newIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        newIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        newIcon.Rotation = 0
        UI.MaximizeIcon = newIcon
        return
    end

    if oldIcon and oldIcon.Parent then
        local oldScale = oldIcon:FindFirstChildWhichIsA("UIScale")
        if not oldScale then
            oldScale = Instance.new("UIScale")
            oldScale.Parent = oldIcon
        end
        TweenService:Create(oldScale, TWEEN_FAST, { Scale = 0.55 }):Play()
        TweenService:Create(oldIcon, TWEEN_FAST, { Rotation = -rotateFrom * 0.6 }):Play()
        task.delay(0.11, function()
            if oldIcon and oldIcon.Parent then
                oldIcon:Destroy()
            end
        end)
    end

    local newIcon = IconEngine.Create(iconName, UI.MaximizeBtn, 12, THEME.TextPrimary, 8)
    newIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    newIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
    newIcon.Rotation = rotateFrom
    local newScale = Instance.new("UIScale")
    newScale.Scale = 0.6
    newScale.Parent = newIcon
    UI.MaximizeIcon = newIcon

    task.delay(oldIcon and 0.04 or 0, function()
        if mySeq ~= maximizeIconSeq or not newIcon.Parent then return end
        TweenService:Create(newScale, TWEEN_SPRING, { Scale = 1 }):Play()
        TweenService:Create(newIcon, TWEEN_SMOOTH, { Rotation = 0 }):Play()
    end)
end

UI.MaximizeBtn.MouseButton1Click:Connect(function()
    cancelMaximizeTweens()

    local goalSize
    local goalPos
    local goalScale
    local nextIconName
    local rotDir

    if isWindowMaximized then
        isWindowMaximized = false
        goalSize = savedWindowSize
        goalPos = savedWindowPos
        targetScaleValue = computeNormalTargetScale()
        goalScale = targetScaleValue
        nextIconName = "maximize"
        rotDir = -18
        if UI.ResizeHandle then
            UI.ResizeHandle.Visible = true
        end
    else
        savedWindowSize = UI.MainFrame.Size
        savedWindowPos = UI.MainFrame.Position
        isWindowMaximized = true
        goalSize = UDim2.new(1, -20, 1, -20)
        goalPos = UDim2.new(0.5, 0, 0.5, 0)
        goalScale = 1
        nextIconName = "restore"
        rotDir = 18
        if UI.ResizeHandle then
            UI.ResizeHandle.Visible = false
        end
    end

    local twFrame = TweenService:Create(UI.MainFrame, TWEEN_MAXIMIZE, {
        Size = goalSize,
        Position = goalPos,
    })
    local twScale = TweenService:Create(UI.UIScale, TWEEN_MAXIMIZE, {
        Scale = goalScale,
    })

    table.insert(activeMaximizeTweens, twFrame)
    table.insert(activeMaximizeTweens, twScale)

    twFrame:Play()
    twScale:Play()

    animateMaximizeIcon(nextIconName, rotDir)

    -- Subtle button press feedback
    if not animationsDisabled then
        local btnScale = UI.MaximizeBtn:FindFirstChildWhichIsA("UIScale")
        if not btnScale then
            btnScale = Instance.new("UIScale")
            btnScale.Parent = UI.MaximizeBtn
        end
        btnScale.Scale = 0.86
        TweenService:Create(btnScale, TWEEN_SPRING, { Scale = 1 }):Play()
    end
end)

-- [ MAIN CONTENT CANVAS ]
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
UI.PageHeaderBlock.Size = UDim2.new(1, -44, 0, 26)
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

UI.PageScroll = Instance.new("ScrollingFrame")
UI.PageScroll.Name = "PageScroll"
UI.PageScroll.Parent = UI.ContentFrame
UI.PageScroll.BackgroundTransparency = 1
UI.PageScroll.BorderSizePixel = 0
UI.PageScroll.Position = UDim2.new(0, 22, 0, 54)
UI.PageScroll.Size = UDim2.new(1, -34, 1, -68)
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

local function SetFloatingPillPosition(posName, silent)
    floatingPillPosition = ResolveFloatingPillPosition(posName)
    ApplyFloatingPillLayout(true)
    if not silent then
        ShowNotification("Toggle button moved to " .. floatingPillPosition .. ".", "Settings", THEME.Success)
        if SaveSettings then
            SaveSettings()
        end
    end
end

local ApplySidebarState
local function ToggleSidebarCollapsed()
    if ApplySidebarState then
        ApplySidebarState(not isSidebarCollapsed, true)
    end
end
UI.SidebarToggleBtn.MouseButton1Click:Connect(ToggleSidebarCollapsed)

local saveWarningShown = false
local saveSuccessReported = false

SaveSettings = function()
    if not (SettingsModule and type(SettingsModule.Save) == "function") then
        if not saveWarningShown then
            saveWarningShown = true
            warn("[YanzHub] settings.lua is unavailable; settings cannot be saved.")
        end
        return false
    end

    local winterState = (Winter3D and type(Winter3D.GetState) == "function") and Winter3D.GetState() or {}
    return SettingsModule.Save({
        HttpService = HttpService,
        executionEnv = executionEnv,
        writefile = Assets.writefile,
        readfile = Assets.readfile,
        settingsFile = Assets.SETTINGS_FILE,
        cacheKey = Assets.SETTINGS_CACHE_KEY,
        pendingSavedToggleStates = pendingSavedToggleStates,
        apiToggleKeys = apiToggleKeys,
        toggleStates = toggleStates,
        pendingDropdowns = dropdownStore.pending,
        dropdownValues = dropdownStore.values,
        pendingSliders = ConfigStore.pendingSliders,
        sliders = ConfigStore.sliders,
        pendingInputs = ConfigStore.pendingInputs,
        inputs = ConfigStore.inputs,
        pendingKeybinds = ConfigStore.pendingKeybinds,
        keybinds = ConfigStore.keybinds,
        pendingColors = ConfigStore.pendingColors,
        colors = ConfigStore.colors,
        customThemesStore = customThemesStore,
        currentThemeName = currentThemeName,
        transparentBgEnabled = transparentBgEnabled,
        notificationsDisabled = notificationsDisabled,
        animationsDisabled = animationsDisabled,
        removeFogEnabled = removeFogEnabled,
        fullBrightEnabled = fullBrightEnabled,
        fpsBoostEnabled = fpsBoostEnabled,
        blackScreenEnabled = blackScreenEnabled,
        windowToggleKey = windowToggleKey,
        floatingPillPosition = floatingPillPosition,
        winterState = winterState,
    })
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
    AreAnimationsDisabled = function()
        return animationsDisabled
    end,
    SetAnimationsDisabled = function(disabled)
        SetAnimationsDisabled(disabled)
    end,
    SetRemoveFogEnabled = function(enabled)
        if SetRemoveFogEnabled then
            SetRemoveFogEnabled(enabled)
        end
    end,
    SetFullBrightEnabled = function(enabled)
        if SetFullBrightEnabled then
            SetFullBrightEnabled(enabled)
        end
    end,
    SetFpsBoostEnabled = function(enabled)
        if SetFpsBoostEnabled then
            SetFpsBoostEnabled(enabled)
        end
    end,
    SetBlackScreenEnabled = function(enabled)
        if SetBlackScreenEnabled then
            SetBlackScreenEnabled(enabled)
        end
    end,
    GetFloatingPillPosition = function()
        return floatingPillPosition
    end,
    SetFloatingPillPosition = function(posName)
        SetFloatingPillPosition(posName, false)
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
    SetGiftBoxesEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetGiftBoxesEnabled(enabled)
        end
    end,
    GetGiftBoxCount = function()
        if Winter3D and Winter3D.GetGiftBoxCount then
            return Winter3D.GetGiftBoxCount()
        end
        return initialGiftBoxCount
    end,
    SetGiftBoxCount = function(count)
        if Winter3D then
            Winter3D.SetGiftBoxCount(count)
        end
    end,
    GetGiftBoxPosition = function()
        if Winter3D and Winter3D.GetGiftBoxPosition then
            return Winter3D.GetGiftBoxPosition()
        end
        return initialGiftBoxPosition
    end,
    SetGiftBoxPosition = function(posName)
        if Winter3D then
            Winter3D.SetGiftBoxPosition(posName)
        end
    end,
}

RegisteredTabs = {}
CreateNavSectionTitle("Modules", 1)

local navItems = {}
for _, tabKey in ipairs(TAB_ORDER) do
    local builder = TabModules[tabKey]
    if type(builder) == "function" then
        local tabConfig = builder(tabContext)
        RegisteredTabs[tabConfig.Name] = tabConfig
        if tabConfig.Group ~= "System" and not PERMANENT_SYSTEM_TABS[tabConfig.Name] then
            local navItem = CreateNavItem(tabConfig.Name, tabConfig.Icon, tabConfig.Order)
            table.insert(navItems, navItem)
        end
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

local function ClearPageRows()
    for _, child in ipairs(UI.PageScroll:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("TextButton") then
            child:Destroy()
        end
    end
    keybindValueLabel = nil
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

-- -------------------------------------------------------------
-- [ MODULAR CONTROL RENDERERS ]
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
    pad.PaddingTop = UDim.new(0, 12)
    pad.PaddingBottom = UDim.new(0, 12)
    pad.PaddingLeft = UDim.new(0, definition.accentColor and 20 or 16)
    pad.PaddingRight = UDim.new(0, 16)
    pad.Parent = row

    if definition.accentColor then
        local accentBar = Instance.new("Frame")
        accentBar.Name = "AccentBar"
        accentBar.Parent = row
        accentBar.BackgroundColor3 = definition.accentColor
        accentBar.BorderSizePixel = 0
        accentBar.Position = UDim2.new(0, -12, 0, 2)
        accentBar.Size = UDim2.new(0, 3, 1, -4)
        accentBar.ZIndex = 6
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(1, 0)
        c.Parent = accentBar
    end

    local stack = Instance.new("Frame")
    stack.Parent = row
    stack.BackgroundTransparency = 1
    stack.Size = UDim2.new(1, 0, 0, 0)
    stack.AutomaticSize = Enum.AutomaticSize.Y
    stack.ZIndex = 6

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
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
    titleLbl.TextSize = definition.isLabel and 12 or 13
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
    bodyLbl.TextSize = 11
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

-- [ 2. SLIDER RENDERER ]
function ControlRenderers.Slider(row, definition)
    local minVal = definition.min or 0
    local maxVal = definition.max or 100
    local step = definition.increment or 1
    local suffix = definition.suffix or ""
    local curVal = definition.value or minVal

    local valueBox = Instance.new("TextBox")
    valueBox.Name = "SliderValueBox"
    valueBox.Parent = row
    valueBox.AnchorPoint = Vector2.new(1, 0)
    valueBox.Position = UDim2.new(1, -14, 0, 12)
    valueBox.Size = UDim2.new(0, 76, 0, 24)
    valueBox.BackgroundColor3 = THEME.Elevated
    valueBox.BorderSizePixel = 0
    valueBox.Font = Enum.Font.GothamBold
    valueBox.Text = FormatSliderNumber(curVal, step) .. suffix
    valueBox.TextColor3 = THEME.TextPrimary
    valueBox.TextSize = 11
    valueBox.ClearTextOnFocus = false
    valueBox.ZIndex = 7

    local vbCorner = Instance.new("UICorner")
    vbCorner.CornerRadius = UDim.new(0, 6)
    vbCorner.Parent = valueBox

    local vbStroke = Instance.new("UIStroke")
    vbStroke.Color = THEME.Border
    vbStroke.Thickness = 1
    vbStroke.Parent = valueBox

    local trackHit = Instance.new("TextButton")
    trackHit.Name = "SliderHitArea"
    trackHit.Parent = row
    trackHit.BackgroundTransparency = 1
    trackHit.Position = UDim2.new(0, 16, 0, 52)
    trackHit.Size = UDim2.new(1, -32, 0, 20)
    trackHit.Text = ""
    trackHit.AutoButtonColor = false
    trackHit.ZIndex = 7

    local trackBg = Instance.new("Frame")
    trackBg.Parent = trackHit
    trackBg.AnchorPoint = Vector2.new(0, 0.5)
    trackBg.Position = UDim2.new(0, 0, 0.5, 0)
    trackBg.Size = UDim2.new(1, 0, 0, 5)
    trackBg.BackgroundColor3 = THEME.Elevated
    trackBg.BorderSizePixel = 0
    trackBg.ZIndex = 7

    local bgCorner = Instance.new("UICorner")
    bgCorner.CornerRadius = UDim.new(1, 0)
    bgCorner.Parent = trackBg

    local fill = Instance.new("Frame")
    fill.Parent = trackBg
    fill.BackgroundColor3 = THEME.Accent
    fill.BorderSizePixel = 0
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.ZIndex = 8

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local thumb = Instance.new("Frame")
    thumb.Parent = trackBg
    thumb.AnchorPoint = Vector2.new(0.5, 0.5)
    thumb.Position = UDim2.new(0, 0, 0.5, 0)
    thumb.Size = UDim2.new(0, 14, 0, 14)
    thumb.BackgroundColor3 = THEME.Accent
    thumb.BorderSizePixel = 0
    thumb.ZIndex = 9

    local thumbCorner = Instance.new("UICorner")
    thumbCorner.CornerRadius = UDim.new(1, 0)
    thumbCorner.Parent = thumb

    local thumbStroke = Instance.new("UIStroke")
    thumbStroke.Color = THEME.AccentInverse
    thumbStroke.Thickness = 2
    thumbStroke.Parent = thumb

    local function snapValue(rawVal)
        local clamped = math.clamp(rawVal, minVal, maxVal)
        if step > 0 then
            clamped = minVal + math.floor(((clamped - minVal) / step) + 0.5) * step
            clamped = math.clamp(clamped, minVal, maxVal)
            clamped = tonumber(FormatSliderNumber(clamped, step)) or clamped
        end
        return clamped
    end

    local function renderValue(val, animated)
        curVal = val
        local span = math.max(maxVal - minVal, 0.0001)
        local pct = math.clamp((val - minVal) / span, 0, 1)
        valueBox.Text = FormatSliderNumber(val, step) .. suffix
        if animated then
            TweenService:Create(fill, TWEEN_FAST, {Size = UDim2.new(pct, 0, 1, 0)}):Play()
            TweenService:Create(thumb, TWEEN_FAST, {Position = UDim2.new(pct, 0, 0.5, 0)}):Play()
        else
            fill.Size = UDim2.new(pct, 0, 1, 0)
            thumb.Position = UDim2.new(pct, 0, 0.5, 0)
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
            TweenService:Create(thumb, TWEEN_FAST, {Size = UDim2.new(0, 16, 0, 16)}):Play()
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
            TweenService:Create(thumb, TWEEN_FAST, {Size = UDim2.new(0, 14, 0, 14)}):Play()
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
function ControlRenderers.Input(row, definition)
    local boxFrame = Instance.new("Frame")
    boxFrame.Name = "InputBoxFrame"
    boxFrame.Parent = row
    boxFrame.AnchorPoint = Vector2.new(1, 0.5)
    boxFrame.Position = UDim2.new(1, -14, 0.5, 0)
    boxFrame.Size = UDim2.new(0, 174, 0, 32)
    boxFrame.BackgroundColor3 = THEME.Elevated
    boxFrame.BorderSizePixel = 0
    boxFrame.ZIndex = 6

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = boxFrame

    local stroke = Instance.new("UIStroke")
    stroke.Color = THEME.Border
    stroke.Thickness = 1
    stroke.Parent = boxFrame

    local tb = Instance.new("TextBox")
    tb.Name = "InputBox"
    tb.Parent = boxFrame
    tb.BackgroundTransparency = 1
    tb.Position = UDim2.new(0, 10, 0, 0)
    tb.Size = UDim2.new(1, -20, 1, 0)
    tb.Font = Enum.Font.GothamMedium
    tb.PlaceholderText = definition.placeholder or "Type here..."
    tb.PlaceholderColor3 = THEME.TextMuted
    tb.Text = tostring(definition.value or "")
    tb.TextColor3 = THEME.TextPrimary
    tb.TextSize = 11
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
function ControlRenderers.Dropdown(row, definition, rowHeight)
    local options = definition.dropdown
    local isMulti = definition.multi == true
    local isOpen = false

    local selector = Instance.new("TextButton")
    selector.Name = "DropdownSelector"
    selector.Parent = row
    selector.AnchorPoint = Vector2.new(1, 0.5)
    selector.Position = UDim2.new(1, -14, 0, 33)
    selector.Size = UDim2.new(0, 168, 0, 32)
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
    valueLabel.Text = ControlRenderers.FormatDropdownSummary(definition)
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
    optionList.CanvasSize = UDim2.new(0, 0, 0, #options * 30 + 6)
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
            if ref.checkBox then
                ref.checkBox.BackgroundColor3 = sel and THEME.Accent or THEME.Card
                ref.checkMark.Visible = sel
            end
        end
    end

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

        local optCorner = Instance.new("UICorner")
        optCorner.CornerRadius = UDim.new(0, 5)
        optCorner.Parent = optionButton

        local checkBox, checkMark
        if isMulti then
            checkBox = Instance.new("Frame")
            checkBox.Parent = optionButton
            checkBox.AnchorPoint = Vector2.new(0, 0.5)
            checkBox.Position = UDim2.new(0, 8, 0.5, 0)
            checkBox.Size = UDim2.new(0, 14, 0, 14)
            checkBox.BackgroundColor3 = THEME.Card
            checkBox.BorderSizePixel = 0
            checkBox.ZIndex = 22

            local cbCorner = Instance.new("UICorner")
            cbCorner.CornerRadius = UDim.new(0, 4)
            cbCorner.Parent = checkBox

            local cbStroke = Instance.new("UIStroke")
            cbStroke.Color = THEME.BorderBright
            cbStroke.Thickness = 1
            cbStroke.Parent = checkBox

            checkMark = Instance.new("TextLabel")
            checkMark.Parent = checkBox
            checkMark.BackgroundTransparency = 1
            checkMark.Size = UDim2.new(1, 0, 1, 0)
            checkMark.Font = Enum.Font.GothamBold
            checkMark.Text = "✓"
            checkMark.TextColor3 = THEME.AccentInverse
            checkMark.TextSize = 10
            checkMark.Visible = false
            checkMark.ZIndex = 23
        end

        local optionText = Instance.new("TextLabel")
        optionText.Parent = optionButton
        optionText.BackgroundTransparency = 1
        optionText.Position = UDim2.new(0, isMulti and 28 or 9, 0, 0)
        optionText.Size = UDim2.new(1, isMulti and -34 or -18, 1, 0)
        optionText.Font = Enum.Font.Gotham
        optionText.Text = option.label
        optionText.TextColor3 = THEME.TextSecondary
        optionText.TextSize = 11
        optionText.TextXAlignment = Enum.TextXAlignment.Left
        optionText.TextTruncate = Enum.TextTruncate.AtEnd
        optionText.ZIndex = 22

        table.insert(optionRefs, {
            value = option.value,
            label = optionText,
            checkBox = checkBox,
            checkMark = checkMark,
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
                local closeList = TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, 0)})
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
        local listHeight = visibleCount * 29 + 7

        if isOpen then
            optionList.Visible = true
            optionList.Size = UDim2.new(1, -24, 0, 0)
            TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, listHeight)}):Play()
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight + listHeight + 8)}):Play()
        else
            local closeList = TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, 0)})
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
    local DRAWER_HEIGHT = 178

    local pill = Instance.new("TextButton")
    pill.Name = "ColorPickerPill"
    pill.Parent = row
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -14, 0, 33)
    pill.Size = UDim2.new(0, 104, 0, 30)
    pill.BackgroundColor3 = THEME.Elevated
    pill.BorderSizePixel = 0
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.ZIndex = 7

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 7)
    pillCorner.Parent = pill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = pill

    local previewSwatch = Instance.new("Frame")
    previewSwatch.Parent = pill
    previewSwatch.AnchorPoint = Vector2.new(0, 0.5)
    previewSwatch.Position = UDim2.new(0, 7, 0.5, 0)
    previewSwatch.Size = UDim2.new(0, 16, 0, 16)
    previewSwatch.BackgroundColor3 = curColor
    previewSwatch.BorderSizePixel = 0
    previewSwatch.ZIndex = 8

    local swCorner = Instance.new("UICorner")
    swCorner.CornerRadius = UDim.new(0, 4)
    swCorner.Parent = previewSwatch

    local swStroke = Instance.new("UIStroke")
    swStroke.Color = THEME.BorderBright
    swStroke.Thickness = 1
    swStroke.Parent = previewSwatch

    local pillHexLabel = Instance.new("TextLabel")
    pillHexLabel.Parent = pill
    pillHexLabel.BackgroundTransparency = 1
    pillHexLabel.Position = UDim2.new(0, 29, 0, 0)
    pillHexLabel.Size = UDim2.new(1, -35, 1, 0)
    pillHexLabel.Font = Enum.Font.GothamBold
    pillHexLabel.Text = Color3ToHex(curColor)
    pillHexLabel.TextColor3 = THEME.TextPrimary
    pillHexLabel.TextSize = 10
    pillHexLabel.TextXAlignment = Enum.TextXAlignment.Left
    pillHexLabel.ZIndex = 8

    local drawer = Instance.new("Frame")
    drawer.Name = "ColorDrawer"
    drawer.Parent = row
    drawer.Position = UDim2.new(0, 14, 0, 68)
    drawer.Size = UDim2.new(1, -28, 0, 0)
    drawer.BackgroundColor3 = THEME.Elevated
    drawer.BorderSizePixel = 0
    drawer.ClipsDescendants = true
    drawer.Visible = false
    drawer.ZIndex = 12

    local drawerCorner = Instance.new("UICorner")
    drawerCorner.CornerRadius = UDim.new(0, 8)
    drawerCorner.Parent = drawer

    local drawerStroke = Instance.new("UIStroke")
    drawerStroke.Color = THEME.Border
    drawerStroke.Thickness = 1
    drawerStroke.Parent = drawer

    local svPad = Instance.new("TextButton")
    svPad.Parent = drawer
    svPad.Position = UDim2.new(0, 10, 0, 10)
    svPad.Size = UDim2.new(1, -20, 0, 102)
    svPad.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
    svPad.BorderSizePixel = 0
    svPad.Text = ""
    svPad.AutoButtonColor = false
    svPad.ClipsDescendants = true
    svPad.ZIndex = 13

    local svCorner = Instance.new("UICorner")
    svCorner.CornerRadius = UDim.new(0, 6)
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
    svCursor.Size = UDim2.new(0, 12, 0, 12)
    svCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    svCursor.BackgroundTransparency = 0.2
    svCursor.ZIndex = 16
    local curC = Instance.new("UICorner")
    curC.CornerRadius = UDim.new(1, 0)
    curC.Parent = svCursor
    local curS = Instance.new("UIStroke")
    curS.Color = Color3.fromRGB(0, 0, 0)
    curS.Thickness = 1.5
    curS.Parent = svCursor

    local hueBar = Instance.new("TextButton")
    hueBar.Parent = drawer
    hueBar.Position = UDim2.new(0, 10, 0, 120)
    hueBar.Size = UDim2.new(1, -20, 0, 14)
    hueBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueBar.BorderSizePixel = 0
    hueBar.Text = ""
    hueBar.AutoButtonColor = false
    hueBar.ZIndex = 13

    local hueCorner = Instance.new("UICorner")
    hueCorner.CornerRadius = UDim.new(1, 0)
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
    hueThumb.Size = UDim2.new(0, 8, 1, 4)
    hueThumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueThumb.ZIndex = 14
    local htC = Instance.new("UICorner")
    htC.CornerRadius = UDim.new(1, 0)
    htC.Parent = hueThumb
    local htS = Instance.new("UIStroke")
    htS.Color = Color3.fromRGB(0, 0, 0)
    htS.Thickness = 1.2
    htS.Parent = hueThumb

    local hexInput = Instance.new("TextBox")
    hexInput.Parent = drawer
    hexInput.Position = UDim2.new(0, 10, 0, 144)
    hexInput.Size = UDim2.new(0, 84, 0, 24)
    hexInput.BackgroundColor3 = THEME.Card
    hexInput.BorderSizePixel = 0
    hexInput.Font = Enum.Font.GothamBold
    hexInput.Text = Color3ToHex(curColor)
    hexInput.TextColor3 = THEME.TextPrimary
    hexInput.TextSize = 10
    hexInput.ClearTextOnFocus = false
    hexInput.ZIndex = 14
    local hiC = Instance.new("UICorner")
    hiC.CornerRadius = UDim.new(0, 5)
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
        pBtn.Position = UDim2.new(1, -10 - ((#presets - idx) * 24), 0, 147)
        pBtn.Size = UDim2.new(0, 18, 0, 18)
        pBtn.BackgroundColor3 = pCol
        pBtn.Text = ""
        pBtn.AutoButtonColor = false
        pBtn.ZIndex = 14
        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(1, 0)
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
            drawer.Size = UDim2.new(1, -28, 0, 0)
            TweenService:Create(drawer, TWEEN_SMOOTH, {Size = UDim2.new(1, -28, 0, DRAWER_HEIGHT)}):Play()
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight + DRAWER_HEIGHT + 12)}):Play()
            TweenService:Create(pillStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
        else
            local closeTw = TweenService:Create(drawer, TWEEN_SMOOTH, {Size = UDim2.new(1, -28, 0, 0)})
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
function ControlRenderers.Segmented(row, definition)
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
end

-- [ 7. TOGGLE RENDERER ]
function ControlRenderers.Toggle(row, definition)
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
end

-- [ 8. CUSTOM KEYBIND RENDERER (PRESS / TOGGLE / HOLD) ]
function ControlRenderers.CustomKeybind(row, definition)
    local kbEntry = definition.customKeybind
    local pill = Instance.new("Frame")
    pill.Parent = row
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -14, 0.5, 0)
    pill.Size = UDim2.new(0, 96, 0, 28)
    pill.BackgroundColor3 = THEME.Elevated
    pill.ZIndex = 6

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 6)
    pillCorner.Parent = pill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = pill

    local statusDot = Instance.new("Frame")
    statusDot.Parent = pill
    statusDot.AnchorPoint = Vector2.new(0, 0.5)
    statusDot.Position = UDim2.new(0, 8, 0.5, 0)
    statusDot.Size = UDim2.new(0, 6, 0, 6)
    statusDot.BackgroundColor3 = THEME.Success
    statusDot.Visible = false
    statusDot.ZIndex = 7
    local sdC = Instance.new("UICorner")
    sdC.CornerRadius = UDim.new(1, 0)
    sdC.Parent = statusDot

    local keyText = Instance.new("TextLabel")
    keyText.Parent = pill
    keyText.BackgroundTransparency = 1
    keyText.Position = UDim2.new(0, 8, 0, 0)
    keyText.Size = UDim2.new(1, -16, 1, 0)
    keyText.Font = Enum.Font.GothamBold
    keyText.Text = kbEntry.keyCode and kbEntry.keyCode.Name or "None"
    keyText.TextColor3 = THEME.TextPrimary
    keyText.TextSize = 11
    keyText.TextXAlignment = Enum.TextXAlignment.Center
    keyText.TextTruncate = Enum.TextTruncate.AtEnd
    keyText.ZIndex = 7

    local function syncVisual()
        if not pill.Parent then return end
        keyText.Text = kbEntry.keyCode and kbEntry.keyCode.Name or "None"
        local showActive = (kbEntry.mode == "Toggle" or kbEntry.mode == "Hold") and kbEntry.active == true
        statusDot.Visible = showActive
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
        keyText.Text = "Press key..."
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
    local rawBtnLabel = (not isKeybind and type(definition.buttonLabel) == "string")
        and string.match(definition.buttonLabel, "^%s*(.-)%s*$")
        or nil
    local btnLabelText = isKeybind and windowToggleKey.Name or ((rawBtnLabel and rawBtnLabel ~= "") and rawBtnLabel or nil)
    local hasText = btnLabelText ~= nil
    local customIcon = (not isKeybind and type(definition.icon) == "string" and definition.icon ~= "") and definition.icon or nil
    local showIcon = (not isKeybind) and (customIcon ~= nil or not hasText)
    local isIconOnly = (not isKeybind) and (not hasText)
    local iconToRender = customIcon or "click"
    local pillWidth = isKeybind and 88
        or (hasText and showIcon and math.clamp(#btnLabelText * 7 + 42, 74, 146))
        or (hasText and math.clamp(#btnLabelText * 7 + 24, 54, 128))
        or 28

    local actionPill = Instance.new("Frame")
    actionPill.Parent = row
    actionPill.AnchorPoint = Vector2.new(1, 0.5)
    actionPill.Position = UDim2.new(1, -14, 0.5, 0)
    actionPill.Size = UDim2.new(0, pillWidth, 0, 28)
    actionPill.BackgroundColor3 = THEME.Elevated
    actionPill.BackgroundTransparency = isIconOnly and 1 or 0
    actionPill.BorderSizePixel = 0
    actionPill.ZIndex = 6

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 6)
    pillCorner.Parent = actionPill

    if not isIconOnly then
        local pillStroke = Instance.new("UIStroke")
        pillStroke.Color = THEME.Border
        pillStroke.Thickness = 1
        pillStroke.Parent = actionPill
    end

    local actionIcon = showIcon and IconEngine.Create(iconToRender, actionPill, isIconOnly and 16 or 14, hasText and THEME.TextPrimary or THEME.TextSecondary, 7) or nil
    if actionIcon then
        if hasText then
            actionIcon.AnchorPoint = Vector2.new(0, 0.5)
            actionIcon.Position = UDim2.new(0, 9, 0.5, 0)
        else
            actionIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            actionIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        end
    end

    local actionText = Instance.new("TextLabel")
    actionText.Parent = actionPill
    actionText.BackgroundTransparency = 1
    actionText.Position = UDim2.new(0, (hasText and showIcon) and 27 or 8, 0, 0)
    actionText.Size = UDim2.new(1, (hasText and showIcon) and -35 or -16, 1, 0)
    actionText.Font = Enum.Font.GothamBold
    actionText.Text = btnLabelText or ""
    actionText.TextColor3 = THEME.TextPrimary
    actionText.TextSize = 11
    actionText.TextXAlignment = (hasText and showIcon) and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    actionText.TextTruncate = Enum.TextTruncate.AtEnd
    actionText.Visible = hasText
    actionText.ZIndex = 7
    if isKeybind then
        keybindValueLabel = actionText
    end

    row.MouseEnter:Connect(function()
        if not isIconOnly then
            TweenService:Create(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Accent}):Play()
        end
        if hasText then
            TweenService:Create(actionText, TWEEN_FAST, {TextColor3 = THEME.AccentInverse}):Play()
        end
        if actionIcon then
            IconEngine.SetColor(actionIcon, isIconOnly and THEME.Accent or THEME.AccentInverse, true)
        end
    end)

    row.MouseLeave:Connect(function()
        if not isIconOnly then
            TweenService:Create(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Elevated}):Play()
        end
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
            actionText.Text = "Press key..."
            ShowNotification("Press any keyboard key to set the GUI toggle shortcut.", "Settings", THEME.Accent, "key")
        elseif type(definition.onClick) == "function" then
            task.spawn(definition.onClick)
        end
    end)
end

local function CreateFeatureRow(definition, order)
    if definition.divider == true then
        local divWrap = Instance.new("Frame")
        divWrap.Name = "Divider_" .. tostring(order)
        divWrap.LayoutOrder = order
        divWrap.Parent = UI.PageScroll
        divWrap.BackgroundTransparency = 1
        divWrap.Size = UDim2.new(1, 0, 0, 10)
        divWrap.ZIndex = 5

        local line = Instance.new("Frame")
        line.Parent = divWrap
        line.AnchorPoint = Vector2.new(0, 0.5)
        line.Position = UDim2.new(0, 4, 0.5, 0)
        line.Size = UDim2.new(1, -8, 0, 1)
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
    local hasDescription = type(definition.description) == "string" and string.match(definition.description, "%S") ~= nil
    local isCompact = (definition.compact == true) or (not isSlider and not hasDescription)

    local rowHeight = isSlider and 78 or (isCompact and 46 or 66)
    local useFrameRoot = isParagraph or isSlider or isInput or isColorPicker or isSegmented or isDropdown

    local row = Instance.new(useFrameRoot and "Frame" or "TextButton")
    row.Name = "Row_" .. tostring(definition.title or order)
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

    if isParagraph then
        ControlRenderers.Paragraph(row, definition)
        return
    end

    local rightReserve = (isSegmented or isKeybind or isDropdown or isInput) and 198
        or (isColorPicker or isCustomKeybind) and 126
        or isSlider and 104
        or 108

    local centerTitle = isCompact and not isSlider
    local title = Instance.new("TextLabel")
    title.Parent = row
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 16, 0, centerTitle and 0 or 12)
    title.Size = UDim2.new(1, -rightReserve, 0, centerTitle and rowHeight or 20)
    title.Font = Enum.Font.GothamMedium
    title.Text = definition.title
    title.TextColor3 = THEME.TextPrimary
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.ZIndex = 6

    if not centerTitle and hasDescription then
        local desc = Instance.new("TextLabel")
        desc.Parent = row
        desc.BackgroundTransparency = 1
        desc.Position = UDim2.new(0, 16, 0, 32)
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

    if isSlider then
        ControlRenderers.Slider(row, definition)
    elseif isInput then
        ControlRenderers.Input(row, definition)
    elseif isColorPicker then
        ControlRenderers.ColorPicker(row, definition, rowHeight)
    elseif isDropdown then
        ControlRenderers.Dropdown(row, definition, rowHeight)
    elseif isSegmented then
        ControlRenderers.Segmented(row, definition)
    elseif definition.toggle then
        ControlRenderers.Toggle(row, definition)
    elseif isCustomKeybind then
        ControlRenderers.CustomKeybind(row, definition)
    else
        ControlRenderers.ButtonOrKeybind(row, definition, isKeybind)
    end
end

local function SetSidebarSelection(targetName)
    currentSidebarTarget = targetName
    for _, item in ipairs(navItems) do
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
        if type(item.TintIcon) == "function" then
            item.TintIcon(selected and THEME.Accent or THEME.TextSecondary, true)
        else
            IconEngine.SetColor(item.Icon, selected and THEME.Accent or THEME.TextSecondary, true)
        end
    end

    if type(topBarSystemItems) == "table" then
        for _, item in ipairs(topBarSystemItems) do
            local selected = (item.Name == targetName)
            item.Button:SetAttribute("Selected", selected)
            TweenService:Create(item.Button, TWEEN_FAST, {
                BackgroundTransparency = selected and (transparentBgEnabled and 0.24 or 0) or 1,
                BackgroundColor3 = selected and THEME.ActiveTab or THEME.CardHover
            }):Play()
            TweenService:Create(item.Stroke, TWEEN_FAST, {
                Color = selected and THEME.Accent or THEME.BorderBright,
                Transparency = selected and 0.25 or 1
            }):Play()
            if item.ActiveBar then
                TweenService:Create(item.ActiveBar, TWEEN_SMOOTH, {
                    BackgroundColor3 = THEME.Accent,
                    Size = selected and UDim2.new(0, 14, 0, 2) or UDim2.new(0, 0, 0, 2)
                }):Play()
            end
            IconEngine.SetColor(item.Icon, selected and THEME.Accent or THEME.TextSecondary, true)
        end
    end
end

local function OpenCustomThemeModal()
    local existing = UI.MainFrame:FindFirstChild("YanzCustomThemeModal")
    if existing then existing:Destroy() end

    local overlay = Instance.new("TextButton")
    overlay.Name = "YanzCustomThemeModal"
    overlay.Parent = UI.MainFrame
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.BackgroundColor3 = Color3.new(0, 0, 0)
    overlay.BackgroundTransparency = 0.45
    overlay.BorderSizePixel = 0
    overlay.Text = ""
    overlay.AutoButtonColor = false
    overlay.Active = true
    overlay.ZIndex = 160

    local modal = Instance.new("Frame")
    modal.Parent = overlay
    modal.AnchorPoint = Vector2.new(0.5, 0.5)
    modal.Position = UDim2.fromScale(0.5, 0.5)
    modal.Size = UDim2.fromOffset(360, 344)
    modal.BackgroundColor3 = THEME.Sidebar
    modal.BorderSizePixel = 0
    modal.Active = true
    modal.ZIndex = 161
    local mCorner = Instance.new("UICorner")
    mCorner.CornerRadius = UDim.new(0, 12)
    mCorner.Parent = modal
    local mStroke = Instance.new("UIStroke")
    mStroke.Color = THEME.BorderBright
    mStroke.Thickness = 1
    mStroke.Parent = modal

    local mScale = Instance.new("UIScale")
    mScale.Scale = 0.92
    mScale.Parent = modal
    TweenService:Create(mScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

    local mPad = Instance.new("UIPadding")
    mPad.PaddingTop = UDim.new(0, 16)
    mPad.PaddingBottom = UDim.new(0, 16)
    mPad.PaddingLeft = UDim.new(0, 16)
    mPad.PaddingRight = UDim.new(0, 16)
    mPad.Parent = modal

    local mTitle = Instance.new("TextLabel")
    mTitle.Parent = modal
    mTitle.BackgroundTransparency = 1
    mTitle.Size = UDim2.new(1, -28, 0, 20)
    mTitle.Font = Enum.Font.GothamBold
    mTitle.Text = "Add Custom Theme"
    mTitle.TextColor3 = THEME.TextPrimary
    mTitle.TextSize = 15
    mTitle.TextXAlignment = Enum.TextXAlignment.Left
    mTitle.ZIndex = 162

    local mSub = Instance.new("TextLabel")
    mSub.Parent = modal
    mSub.BackgroundTransparency = 1
    mSub.Position = UDim2.new(0, 0, 0, 22)
    mSub.Size = UDim2.new(1, 0, 0, 16)
    mSub.Font = Enum.Font.Gotham
    mSub.Text = "Enter 4 hex colors to create and save your theme"
    mSub.TextColor3 = THEME.TextSecondary
    mSub.TextSize = 11
    mSub.TextXAlignment = Enum.TextXAlignment.Left
    mSub.ZIndex = 162

    local closeBtn = Instance.new("TextButton")
    closeBtn.Parent = modal
    closeBtn.AnchorPoint = Vector2.new(1, 0)
    closeBtn.Position = UDim2.new(1, 0, 0, 0)
    closeBtn.Size = UDim2.fromOffset(24, 24)
    closeBtn.BackgroundColor3 = THEME.Elevated
    closeBtn.BorderSizePixel = 0
    closeBtn.AutoButtonColor = false
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Text = "X"
    closeBtn.TextColor3 = THEME.TextSecondary
    closeBtn.TextSize = 11
    closeBtn.ZIndex = 163
    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(0, 6)
    cc.Parent = closeBtn

    local function dismiss()
        if overlay and overlay.Parent then overlay:Destroy() end
    end
    closeBtn.MouseButton1Click:Connect(dismiss)
    overlay.MouseButton1Click:Connect(function()
        dismiss()
    end)

    -- Live 4-swatch preview bar
    local previewFrame = Instance.new("Frame")
    previewFrame.Parent = modal
    previewFrame.Position = UDim2.new(0, 0, 0, 46)
    previewFrame.Size = UDim2.new(1, 0, 0, 30)
    previewFrame.BackgroundTransparency = 1
    previewFrame.ClipsDescendants = true
    previewFrame.ZIndex = 162
    local pvCorner = Instance.new("UICorner")
    pvCorner.CornerRadius = UDim.new(0, 6)
    pvCorner.Parent = previewFrame
    local pvStroke = Instance.new("UIStroke")
    pvStroke.Color = THEME.BorderBright
    pvStroke.Thickness = 1
    pvStroke.Parent = previewFrame

    local previewSwatches = {}
    for i = 1, 4 do
        local seg = Instance.new("Frame")
        seg.Parent = previewFrame
        seg.BorderSizePixel = 0
        seg.Position = UDim2.new((i - 1) * 0.25, 0, 0, 0)
        seg.Size = UDim2.new(0.251, 0, 1, 0)
        seg.ZIndex = 162
        previewSwatches[i] = seg
    end

    -- Name input
    local nameLbl = Instance.new("TextLabel")
    nameLbl.Parent = modal
    nameLbl.BackgroundTransparency = 1
    nameLbl.Position = UDim2.new(0, 0, 0, 86)
    nameLbl.Size = UDim2.new(0, 96, 0, 28)
    nameLbl.Font = Enum.Font.GothamMedium
    nameLbl.Text = "Theme Name"
    nameLbl.TextColor3 = THEME.TextPrimary
    nameLbl.TextSize = 11
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.ZIndex = 162

    local nameBox = Instance.new("TextBox")
    nameBox.Parent = modal
    nameBox.Position = UDim2.new(0, 102, 0, 86)
    nameBox.Size = UDim2.new(1, -102, 0, 28)
    nameBox.BackgroundColor3 = THEME.Card
    nameBox.BorderSizePixel = 0
    nameBox.Font = Enum.Font.GothamMedium
    nameBox.PlaceholderText = "e.g. Midnight Rose"
    nameBox.PlaceholderColor3 = THEME.TextMuted
    nameBox.Text = ""
    nameBox.TextColor3 = THEME.TextPrimary
    nameBox.TextSize = 11
    nameBox.TextXAlignment = Enum.TextXAlignment.Left
    nameBox.ClearTextOnFocus = false
    nameBox.ZIndex = 162
    local nbCorner = Instance.new("UICorner")
    nbCorner.CornerRadius = UDim.new(0, 7)
    nbCorner.Parent = nameBox
    local nbStroke = Instance.new("UIStroke")
    nbStroke.Color = THEME.Border
    nbStroke.Thickness = 1
    nbStroke.Parent = nameBox
    local nbPad = Instance.new("UIPadding")
    nbPad.PaddingLeft = UDim.new(0, 9)
    nbPad.PaddingRight = UDim.new(0, 9)
    nbPad.Parent = nameBox

    local defaults = {
        { label = "Background", hex = Color3ToHex(THEME.Canvas) },
        { label = "Surface", hex = Color3ToHex(THEME.Elevated) },
        { label = "Accent", hex = Color3ToHex(THEME.Accent) },
        { label = "Text", hex = Color3ToHex(THEME.TextPrimary) },
    }
    local colorBoxes = {}
    local colorChips = {}

    local function syncPreview()
        for i = 1, 4 do
            local col = HexToColor3(colorBoxes[i].Text)
            if col then
                previewSwatches[i].BackgroundColor3 = col
                colorChips[i].BackgroundColor3 = col
            end
        end
    end

    for i, item in ipairs(defaults) do
        local yPos = 122 + (i - 1) * 35

        local lbl = Instance.new("TextLabel")
        lbl.Parent = modal
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 0, 0, yPos)
        lbl.Size = UDim2.new(0, 96, 0, 28)
        lbl.Font = Enum.Font.GothamMedium
        lbl.Text = item.label
        lbl.TextColor3 = THEME.TextSecondary
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 162

        local chip = Instance.new("Frame")
        chip.Parent = modal
        chip.Position = UDim2.new(0, 102, 0, yPos + 2)
        chip.Size = UDim2.fromOffset(24, 24)
        chip.BackgroundColor3 = HexToColor3(item.hex) or Color3.new(1, 1, 1)
        chip.BorderSizePixel = 0
        chip.ZIndex = 162
        local chCorner = Instance.new("UICorner")
        chCorner.CornerRadius = UDim.new(0, 6)
        chCorner.Parent = chip
        local chStroke = Instance.new("UIStroke")
        chStroke.Color = THEME.BorderBright
        chStroke.Thickness = 1
        chStroke.Parent = chip
        colorChips[i] = chip

        local box = Instance.new("TextBox")
        box.Parent = modal
        box.Position = UDim2.new(0, 134, 0, yPos)
        box.Size = UDim2.new(1, -134, 0, 28)
        box.BackgroundColor3 = THEME.Card
        box.BorderSizePixel = 0
        box.Font = Enum.Font.GothamBold
        box.PlaceholderText = "#RRGGBB"
        box.PlaceholderColor3 = THEME.TextMuted
        box.Text = item.hex
        box.TextColor3 = THEME.TextPrimary
        box.TextSize = 11
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.ClearTextOnFocus = false
        box.ZIndex = 162
        local bxCorner = Instance.new("UICorner")
        bxCorner.CornerRadius = UDim.new(0, 7)
        bxCorner.Parent = box
        local bxStroke = Instance.new("UIStroke")
        bxStroke.Color = THEME.Border
        bxStroke.Thickness = 1
        bxStroke.Parent = box
        local bxPad = Instance.new("UIPadding")
        bxPad.PaddingLeft = UDim.new(0, 9)
        bxPad.Parent = box
        colorBoxes[i] = box

        box:GetPropertyChangedSignal("Text"):Connect(syncPreview)
    end
    syncPreview()

    local btnRow = Instance.new("Frame")
    btnRow.Parent = modal
    btnRow.AnchorPoint = Vector2.new(0, 1)
    btnRow.Position = UDim2.new(0, 0, 1, 0)
    btnRow.Size = UDim2.new(1, 0, 0, 34)
    btnRow.BackgroundTransparency = 1
    btnRow.ZIndex = 162

    local cancelBtn = Instance.new("TextButton")
    cancelBtn.Parent = btnRow
    cancelBtn.Size = UDim2.new(0.48, 0, 1, 0)
    cancelBtn.BackgroundColor3 = THEME.Elevated
    cancelBtn.BorderSizePixel = 0
    cancelBtn.AutoButtonColor = false
    cancelBtn.Font = Enum.Font.GothamBold
    cancelBtn.Text = "Cancel"
    cancelBtn.TextColor3 = THEME.TextPrimary
    cancelBtn.TextSize = 12
    cancelBtn.ZIndex = 163
    local cbC = Instance.new("UICorner")
    cbC.CornerRadius = UDim.new(0, 8)
    cbC.Parent = cancelBtn
    local cbS = Instance.new("UIStroke")
    cbS.Color = THEME.Border
    cbS.Thickness = 1
    cbS.Parent = cancelBtn
    cancelBtn.MouseButton1Click:Connect(dismiss)

    local createBtn = Instance.new("TextButton")
    createBtn.Parent = btnRow
    createBtn.AnchorPoint = Vector2.new(1, 0)
    createBtn.Position = UDim2.new(1, 0, 0, 0)
    createBtn.Size = UDim2.new(0.48, 0, 1, 0)
    createBtn.BackgroundColor3 = THEME.Accent
    createBtn.BorderSizePixel = 0
    createBtn.AutoButtonColor = false
    createBtn.Font = Enum.Font.GothamBold
    createBtn.Text = "Create & Apply"
    createBtn.TextColor3 = THEME.AccentInverse
    createBtn.TextSize = 12
    createBtn.ZIndex = 163
    local crC = Instance.new("UICorner")
    crC.CornerRadius = UDim.new(0, 8)
    crC.Parent = createBtn

    createBtn.MouseButton1Click:Connect(function()
        local rawName = tostring(nameBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if rawName == "" then
            ShowNotification("Please enter a theme name.", "Theme", THEME.Danger)
            return
        end
        local bg = HexToColor3(colorBoxes[1].Text)
        local surf = HexToColor3(colorBoxes[2].Text)
        local acc = HexToColor3(colorBoxes[3].Text)
        local txt = HexToColor3(colorBoxes[4].Text)
        if not (bg and surf and acc and txt) then
            ShowNotification("Please enter valid #RRGGBB hex colors.", "Theme", THEME.Danger)
            return
        end
        if THEMES[rawName] and not THEMES[rawName].IsCustom then
            ShowNotification("Cannot overwrite built-in theme \"" .. rawName .. "\".", "Theme", THEME.Danger)
            return
        end
        customThemesStore[rawName] = {
            Bg = Color3ToHex(bg),
            Surface = Color3ToHex(surf),
            Accent = Color3ToHex(acc),
            Text = Color3ToHex(txt),
        }
        THEMES[rawName] = BuildCustomThemePalette(bg, surf, acc, txt)
        dismiss()
        ApplyTheme(rawName, true)
    end)
end

local function CreateThemeAppearanceCard(definition, order)
    local card = Instance.new("Frame")
    card.Name = "Row_AppearanceThemeGrid"
    card.LayoutOrder = order
    card.Parent = UI.PageScroll
    card.BackgroundColor3 = THEME.Card
    card.BackgroundTransparency = GetCardTransparency(false)
    card.BorderSizePixel = 0
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.ZIndex = 5

    local cardCorner = Instance.new("UICorner")
    cardCorner.CornerRadius = UDim.new(0, 12)
    cardCorner.Parent = card

    local cardStroke = Instance.new("UIStroke")
    cardStroke.Color = THEME.Border
    cardStroke.Thickness = 1
    cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    cardStroke.Parent = card

    local cardPad = Instance.new("UIPadding")
    cardPad.PaddingTop = UDim.new(0, 14)
    cardPad.PaddingBottom = UDim.new(0, 16)
    cardPad.PaddingLeft = UDim.new(0, 16)
    cardPad.PaddingRight = UDim.new(0, 16)
    cardPad.Parent = card

    local cardLayout = Instance.new("UIListLayout")
    cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
    cardLayout.Padding = UDim.new(0, 14)
    cardLayout.Parent = card

    -- Header row: palette icon + Theme title/subtitle + Category dropdown
    local header = Instance.new("Frame")
    header.Name = "AppearanceHeader"
    header.LayoutOrder = 1
    header.Parent = card
    header.BackgroundTransparency = 1
    header.Size = UDim2.new(1, 0, 0, 38)
    header.ZIndex = 6

    local iconHolder = Instance.new("Frame")
    iconHolder.Parent = header
    iconHolder.BackgroundTransparency = 1
    iconHolder.AnchorPoint = Vector2.new(0, 0.5)
    iconHolder.Position = UDim2.new(0, 0, 0.5, 0)
    iconHolder.Size = UDim2.fromOffset(24, 24)
    iconHolder.ZIndex = 7
    local palIcon = IconEngine.Create("palette", iconHolder, 18, THEME.TextPrimary, 7)
    if palIcon then
        palIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        palIcon.Position = UDim2.fromScale(0.5, 0.5)
    end

    local heading = Instance.new("TextLabel")
    heading.Parent = header
    heading.BackgroundTransparency = 1
    heading.Position = UDim2.new(0, 34, 0, 1)
    heading.Size = UDim2.new(1, -34, 0, 19)
    heading.Font = Enum.Font.GothamBold
    heading.Text = definition.title or "Theme"
    heading.TextColor3 = THEME.TextPrimary
    heading.TextSize = 14
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.TextTruncate = Enum.TextTruncate.AtEnd
    heading.ZIndex = 7

    local subtitle = Instance.new("TextLabel")
    subtitle.Parent = header
    subtitle.BackgroundTransparency = 1
    subtitle.Position = UDim2.new(0, 34, 0, 20)
    subtitle.Size = UDim2.new(1, -34, 0, 16)
    subtitle.Font = Enum.Font.Gotham
    subtitle.Text = definition.description or "Overall colour scheme applied to the entire application"
    subtitle.TextColor3 = THEME.TextSecondary
    subtitle.TextSize = 11
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.TextTruncate = Enum.TextTruncate.AtEnd
    subtitle.ZIndex = 7

    -- 3-Column responsive theme grid
    local grid = Instance.new("Frame")
    grid.Name = "ThemeSwatchGrid"
    grid.LayoutOrder = 2
    grid.Parent = card
    grid.BackgroundTransparency = 1
    grid.Size = UDim2.new(1, 0, 0, 0)
    grid.AutomaticSize = Enum.AutomaticSize.Y
    grid.ZIndex = 6

    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0.32, 0, 0, 68)
    gridLayout.CellPadding = UDim2.new(0.02, 0, 0, 10)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    gridLayout.Parent = grid

    local function syncGridCols()
        if not grid.Parent then return end
        local w = grid.AbsoluteSize.X
        if w > 0 and w < 420 then
            gridLayout.CellSize = UDim2.new(0.485, 0, 0, 68)
            gridLayout.CellPadding = UDim2.new(0.03, 0, 0, 10)
        else
            gridLayout.CellSize = UDim2.new(0.32, 0, 0, 68)
            gridLayout.CellPadding = UDim2.new(0.02, 0, 0, 10)
        end
    end
    grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncGridCols)
    task.defer(syncGridCols)

    local tileOrder = 0
    local function attachTileHover(btn, stroke, isSelected)
        local sc = Instance.new("UIScale")
        sc.Scale = 1
        sc.Parent = btn
        btn.MouseEnter:Connect(function()
            if btn.Parent then
                if not animationsDisabled then
                    TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.022 }):Play()
                end
                if not isSelected then
                    TweenService:Create(stroke, TWEEN_FAST, { Color = THEME.BorderBright }):Play()
                end
            end
        end)
        btn.MouseLeave:Connect(function()
            if btn.Parent then
                if animationsDisabled then
                    sc.Scale = 1
                else
                    TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
                if not isSelected then
                    TweenService:Create(stroke, TWEEN_FAST, { Color = THEME.Border }):Play()
                end
            end
        end)
        btn.MouseButton1Down:Connect(function()
            if not animationsDisabled and btn.Parent then
                TweenService:Create(sc, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.96 }):Play()
            end
        end)
        btn.MouseButton1Up:Connect(function()
            if not animationsDisabled and btn.Parent then
                TweenService:Create(sc, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.022 }):Play()
            end
        end)
    end

    -- Slot 1: "Add Custom Theme" card
    do
        tileOrder = tileOrder + 1
        local addBtn = Instance.new("TextButton")
        addBtn.Name = "ThemeTile_AddCustom"
        addBtn.LayoutOrder = tileOrder
        addBtn.Parent = grid
        addBtn.BackgroundColor3 = THEME.IsLight and THEME.Elevated or Color3.fromRGB(22, 23, 24)
        addBtn.BorderSizePixel = 0
        addBtn.AutoButtonColor = false
        addBtn.Text = ""
        addBtn.ZIndex = 7
        local ac = Instance.new("UICorner")
        ac.CornerRadius = UDim.new(0, 9)
        ac.Parent = addBtn
        local as = Instance.new("UIStroke")
        as.Color = THEME.Border
        as.Thickness = 1
        as.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        as.Parent = addBtn

        local plusBar = Instance.new("Frame")
        plusBar.Parent = addBtn
        plusBar.Position = UDim2.new(0, 10, 0, 10)
        plusBar.Size = UDim2.new(1, -20, 0, 24)
        plusBar.BackgroundColor3 = THEME.IsLight and THEME.CardHover or Color3.fromRGB(32, 33, 35)
        plusBar.BorderSizePixel = 0
        plusBar.ZIndex = 8
        local pbc = Instance.new("UICorner")
        pbc.CornerRadius = UDim.new(0, 4)
        pbc.Parent = plusBar
        local plusIcon = IconEngine.Create("plus", plusBar, 13, THEME.TextSecondary, 9)
        if plusIcon then
            plusIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            plusIcon.Position = UDim2.fromScale(0.5, 0.5)
        end

        local addLbl = Instance.new("TextLabel")
        addLbl.Parent = addBtn
        addLbl.BackgroundTransparency = 1
        addLbl.Position = UDim2.new(0, 10, 1, -25)
        addLbl.Size = UDim2.new(1, -20, 0, 18)
        addLbl.Font = Enum.Font.GothamBold
        addLbl.Text = "Add Custom Theme"
        addLbl.TextColor3 = THEME.TextPrimary
        addLbl.TextSize = 11
        addLbl.TextXAlignment = Enum.TextXAlignment.Left
        addLbl.TextTruncate = Enum.TextTruncate.AtEnd
        addLbl.ZIndex = 8

        attachTileHover(addBtn, as, false)
        addBtn.MouseButton1Click:Connect(function()
            OpenCustomThemeModal()
        end)
    end

    -- Ordered list of built-in themes + custom themes
    local displayList = {}
    local seen = {}
    for _, nm in ipairs(THEME_ORDER) do
        if THEMES[nm] and not seen[nm] then
            seen[nm] = true
            table.insert(displayList, nm)
        end
    end
    local customNames = {}
    for nm, pal in pairs(THEMES) do
        if not seen[nm] and pal and pal.IsCustom then
            table.insert(customNames, nm)
        end
    end
    table.sort(customNames)
    for _, nm in ipairs(customNames) do
        table.insert(displayList, nm)
    end

    for _, tName in ipairs(displayList) do
        local pal = THEMES[tName]
        local match = (pal ~= nil)
        if match then
            tileOrder = tileOrder + 1
            local isSelected = (currentThemeName == tName)
            local tile = Instance.new("TextButton")
            tile.Name = "ThemeTile_" .. tName
            tile.LayoutOrder = tileOrder
            tile.Parent = grid
            tile.BackgroundColor3 = isSelected and THEME.CardHover or (THEME.IsLight and THEME.Elevated or Color3.fromRGB(21, 22, 23))
            tile.BorderSizePixel = 0
            tile.AutoButtonColor = false
            tile.Text = ""
            tile.ZIndex = 7
            local tc = Instance.new("UICorner")
            tc.CornerRadius = UDim.new(0, 9)
            tc.Parent = tile
            local ts = Instance.new("UIStroke")
            ts.Color = isSelected and THEME.TextPrimary or THEME.Border
            ts.Thickness = isSelected and 1.5 or 1
            ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            ts.Parent = tile

            -- 4-swatch horizontal preview bar (exact match to screenshot)
            local swBar = Instance.new("Frame")
            swBar.Parent = tile
            swBar.Position = UDim2.new(0, 10, 0, 10)
            swBar.Size = UDim2.new(1, -20, 0, 24)
            swBar.BackgroundTransparency = 1
            swBar.ClipsDescendants = true
            swBar.ZIndex = 8
            local swc = Instance.new("UICorner")
            swc.CornerRadius = UDim.new(0, 4)
            swc.Parent = swBar
            local sws = Instance.new("UIStroke")
            sws.Color = THEME.Border
            sws.Thickness = 1
            sws.Transparency = 0.45
            sws.Parent = swBar

            local swatches = pal.Swatches or { pal.Canvas, pal.Elevated, pal.Accent, pal.TextPrimary }
            for si = 1, 4 do
                local seg = Instance.new("Frame")
                seg.Parent = swBar
                seg.BorderSizePixel = 0
                seg.BackgroundColor3 = swatches[si] or pal.Card
                seg.Position = UDim2.new((si - 1) * 0.25, 0, 0, 0)
                seg.Size = UDim2.new(0.255, 0, 1, 0)
                seg.ZIndex = 8
            end

            local lbl = Instance.new("TextLabel")
            lbl.Parent = tile
            lbl.BackgroundTransparency = 1
            lbl.Position = UDim2.new(0, 10, 1, -25)
            lbl.Size = UDim2.new(1, isSelected and -36 or -20, 0, 18)
            lbl.Font = Enum.Font.GothamBold
            lbl.Text = tName
            lbl.TextColor3 = THEME.TextPrimary
            lbl.TextSize = 11
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextTruncate = Enum.TextTruncate.AtEnd
            lbl.ZIndex = 8

            if isSelected then
                local chk = IconEngine.Create("check", tile, 12, THEME.TextPrimary, 9)
                if chk then
                    chk.AnchorPoint = Vector2.new(1, 1)
                    chk.Position = UDim2.new(1, -10, 1, -10)
                end
            end

            if pal.IsCustom then
                local delBtn = Instance.new("TextButton")
                delBtn.Parent = tile
                delBtn.AnchorPoint = Vector2.new(1, 0)
                delBtn.Position = UDim2.new(1, -4, 0, 4)
                delBtn.Size = UDim2.fromOffset(18, 18)
                delBtn.BackgroundColor3 = THEME.DangerSurface
                delBtn.BorderSizePixel = 0
                delBtn.AutoButtonColor = false
                delBtn.Font = Enum.Font.GothamBold
                delBtn.Text = "x"
                delBtn.TextColor3 = THEME.Danger
                delBtn.TextSize = 10
                delBtn.ZIndex = 11
                local dc = Instance.new("UICorner")
                dc.CornerRadius = UDim.new(1, 0)
                dc.Parent = delBtn
                delBtn.MouseButton1Click:Connect(function()
                    customThemesStore[tName] = nil
                    THEMES[tName] = nil
                    if currentThemeName == tName then
                        ApplyTheme("Dark", false)
                    else
                        SaveSettings()
                        RenderCurrentPage(UI.SearchInput.Text)
                    end
                    ShowNotification("Removed custom theme \"" .. tName .. "\".", "Theme", THEME.TextSecondary)
                end)
            end

            attachTileHover(tile, ts, isSelected)
            tile.MouseButton1Click:Connect(function()
                if currentThemeName ~= tName then
                    ApplyTheme(tName, true)
                end
            end)
        end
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
        elseif def.themeGrid then
            local titleMatch = string.find(string.lower(def.title or ""), query, 1, true)
            local descMatch = string.find(string.lower(def.description or ""), query, 1, true)
            if query == "" or titleMatch or descMatch then
                CreateThemeAppearanceCard(def, order)
                shownCount = shownCount + 1
            end
        elseif def.divider then
            if query == "" then
                CreateFeatureRow(def, order)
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

    if isSearchOpen and CloseSearchOverlay then
        CloseSearchOverlay(false)
    end

    activePage = pageName
    if isGamesPanelOpen and ToggleGamesPanel then
        ToggleGamesPanel(false)
    end

    UI.PageTitleLabel.Text = tabConfig.Name

    SetSidebarSelection(pageName)
    UI.PageScroll.Visible = (pageName ~= "Emotes")
    if EmotesIntegration.SetVisible then
        EmotesIntegration.SetVisible(pageName == "Emotes")
    end
    RenderCurrentPage(UI.SearchInput.Text)

    local targetPosition = UDim2.new(0, 22, 0, 54)
    if animationsDisabled then
        UI.PageScroll.Position = targetPosition
    else
        UI.PageScroll.Position = UDim2.new(0, 22, 0, 64)
        TweenService:Create(UI.PageScroll, TWEEN_SMOOTH, {
            Position = targetPosition
        }):Play()
    end

    if pageName == "Emotes" and EmotesIntegration.Load and not _G.YanzHubEmotesActive then
        EmotesIntegration.Load()
    end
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
UI.GamesPanel.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, -HEADER_HEIGHT)
UI.GamesPanel.Visible = false
UI.GamesPanel.ClipsDescendants = true
UI.GamesPanel.ZIndex = 15

UI.GamesHeader = Instance.new("Frame")
UI.GamesHeader.Parent = UI.GamesPanel
UI.GamesHeader.BackgroundTransparency = 1
UI.GamesHeader.Position = UDim2.new(0, 22, 0, 16)
UI.GamesHeader.Size = UDim2.new(1, -44, 0, 26)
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
UI.GamesScroll.Position = UDim2.new(0, 22, 0, 54)
UI.GamesScroll.Size = UDim2.new(1, -34, 1, -68)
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
        RenderGameCards(UI.SearchInput.Text)
    end)
end

UI.RefreshBtn.MouseButton1Click:Connect(function()
    if not animationsDisabled then
        TweenService:Create(UI.RefreshIcon, TWEEN_SMOOTH, {Rotation = UI.RefreshIcon.Rotation + 360}):Play()
    end
    LoadGamesFromAPI(true)
    ShowNotification("Refreshing supported games list...", "Directory")
end)

ToggleGamesPanel = function(forceState)
    local nextState = (forceState ~= nil) and forceState or (not isGamesPanelOpen)
    if nextState == isGamesPanelOpen then return end
    isGamesPanelOpen = nextState

    if isSearchOpen and CloseSearchOverlay then
        CloseSearchOverlay(false)
    end

    if isGamesPanelOpen then
        UI.PageHeaderBlock.Visible = false
        UI.PageScroll.Visible = false
        if EmotesIntegration.SetVisible then
            EmotesIntegration.SetVisible(false)
        end
        UI.GamesPanel.Visible = true
        SetSidebarSelection("Supported Games")
        LoadGamesFromAPI(false)
        TweenService:Create(UI.GamesPanel, TWEEN_SMOOTH, {
            Position = UDim2.new(0, GetCurrentSidebarWidth(), 0, HEADER_HEIGHT)
        }):Play()
    else
        UI.PageHeaderBlock.Visible = true
        UI.PageScroll.Visible = (activePage ~= "Emotes")
        if activePage == "Emotes" and EmotesIntegration.SetVisible then
            EmotesIntegration.SetVisible(true)
        end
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

if UI.TopBarGamesBtn then
    UI.TopBarGamesBtn.MouseButton1Click:Connect(function()
        if isGamesPanelOpen and activePage and RegisteredTabs[activePage] then
            ShowPage(activePage)
        else
            ToggleGamesPanel(true)
        end
    end)
end
if UI.TopBarEmotesBtn then
    UI.TopBarEmotesBtn.MouseButton1Click:Connect(function()
        ShowPage("Emotes")
    end)
end
if UI.TopBarSettingsBtn then
    UI.TopBarSettingsBtn.MouseButton1Click:Connect(function()
        ShowPage("Settings")
    end)
end

ApplySidebarState = function(collapsed, animated)
    isSidebarCollapsed = (collapsed == true)
    local targetW = GetCurrentSidebarWidth()
    local doAnim = (animated == true) and (not animationsDisabled)
    local animTween = doAnim and TWEEN_SMOOTH or TweenInfo.new(0)

    local function setOrTween(obj, props)
        if doAnim then
            TweenService:Create(obj, animTween, props):Play()
        else
            for k, v in pairs(props) do
                obj[k] = v
            end
        end
    end

    setOrTween(UI.Sidebar, {Size = UDim2.new(0, targetW, 1, 0)})
    setOrTween(UI.TopBar, {
        Position = UDim2.new(0, targetW, 0, 0),
        Size = UDim2.new(1, -targetW, 0, HEADER_HEIGHT),
    })
    setOrTween(UI.ContentFrame, {
        Position = UDim2.new(0, targetW, 0, HEADER_HEIGHT),
        Size = UDim2.new(1, -targetW, 1, -HEADER_HEIGHT),
    })
    setOrTween(UI.GamesPanel, {
        Size = UDim2.new(1, -targetW, 1, -HEADER_HEIGHT),
    })
    if isGamesPanelOpen then
        setOrTween(UI.GamesPanel, {
            Position = UDim2.new(0, targetW, 0, HEADER_HEIGHT),
        })
    end

    UpdateResponsiveTopBar(doAnim)

    -- Header branding collapse -> icon only
    UI.BrandTitle.Visible = not isSidebarCollapsed
    UI.BrandAuthor.Visible = not isSidebarCollapsed
    setOrTween(UI.LogoBox, {
        Position = isSidebarCollapsed and UDim2.new(0.5, -16, 0.5, -16) or UDim2.new(0, 16, 0.5, -16),
    })

    -- Section labels
    for _, lbl in ipairs(navSectionLabels) do
        lbl.Visible = (not isSidebarCollapsed) and (lbl:GetAttribute("HiddenByClearDefault") ~= true)
    end

    -- Navigation tabs -> centered icon-only when collapsed
    for _, item in ipairs(navItems) do
        if item and item.Button and item.Icon then
            item.Label.Visible = not isSidebarCollapsed
            if isSidebarCollapsed then
                item.Icon.AnchorPoint = Vector2.new(0.5, 0.5)
                setOrTween(item.Icon, {Position = UDim2.new(0.5, 0, 0.5, 0)})
            else
                item.Icon.AnchorPoint = Vector2.new(0, 0.5)
                setOrTween(item.Icon, {Position = UDim2.new(0, item.DefaultIconX or 12, 0.5, 0)})
            end
        end
    end

    -- Sidebar Toggle button
    local profileHidden = (UI.ProfileCard.Visible == false)
    UI.SidebarToggleLabel.Visible = not isSidebarCollapsed
    UI.SidebarToggleArrow.Visible = not isSidebarCollapsed
    if isSidebarCollapsed then
        UI.SidebarToggleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        setOrTween(UI.SidebarToggleIcon, {Position = UDim2.new(0.5, 0, 0.5, 0)})
        IconEngine.SetColor(UI.SidebarToggleIcon, THEME.Accent, doAnim)
        UI.SidebarToggleArrow.Rotation = 0
    else
        UI.SidebarToggleIcon.AnchorPoint = Vector2.new(0, 0.5)
        setOrTween(UI.SidebarToggleIcon, {Position = UDim2.new(0, 12, 0.5, 0)})
        IconEngine.SetColor(UI.SidebarToggleIcon, THEME.TextSecondary, doAnim)
        UI.SidebarToggleArrow.Rotation = 180
    end
    setOrTween(UI.SidebarToggleBtn, {
        Position = profileHidden and UDim2.new(0, 10, 1, -44) or UDim2.new(0, 10, 1, -98),
        Size = UDim2.new(1, -21, 0, 30),
    })
    setOrTween(UI.NavScroll, {
        Size = profileHidden and UDim2.new(1, -1, 1, -124) or UDim2.new(1, -1, 1, -176),
    })

    -- ProfileCard -> circular avatar icon only when collapsed
    UI.PlayerNameLabel.Visible = not isSidebarCollapsed
    UI.KeybindHintLabel.Visible = not isSidebarCollapsed
    if isSidebarCollapsed then
        setOrTween(UI.AvatarFrame, {Position = UDim2.new(0.5, -15, 0.5, -15)})
    else
        setOrTween(UI.AvatarFrame, {Position = UDim2.new(0, 8, 0.5, -15)})
    end

    if activePage == "Emotes" and EmotesIntegration.RefreshBrowser then
        if doAnim then
            task.delay(0.26, function()
                if activePage == "Emotes" and EmotesIntegration.RefreshBrowser then
                    EmotesIntegration.RefreshBrowser()
                end
            end)
        else
            EmotesIntegration.RefreshBrowser()
        end
    end
end

TrackConnection(UI.SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
    if SyncSearchButtonState then
        SyncSearchButtonState(true)
    end
    if isGamesPanelOpen then
        RenderGameCards(UI.SearchInput.Text)
    elseif activePage == "Emotes" and EmotesIntegration.SetFilter then
        EmotesIntegration.SetFilter(UI.SearchInput.Text)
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
                UI.ResizeSizePill.Text = tostring(newW) .. " × " .. tostring(newH)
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
        elseif isDragging or dragPending then
            dragPending = false
            if isDragging then
                isDragging = false
                TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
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
    local CRYSTAL_FLAKE_COUNT = 10
    local POWDER_FLAKE_COUNT = 16
    local SNOWFALL_INTERVAL = 1 / 30
    local GIFT_INTERVAL = 1 / 35
    local SPARKLE_INTERVAL = 0.08
    local GIFT_CAM_POS = Vector3.new(0, 0.42, 6.2)
    local GIFT_CAM_LOOK = Vector3.new(0, -0.18, 0.4)
    local GIFT_CAM_FOV = 34
    local GIFT_TAN_HALF_FOV = math.tan(math.rad(GIFT_CAM_FOV * 0.5))
    local GIFT_CAM_FORWARD = (GIFT_CAM_LOOK - GIFT_CAM_POS).Unit
    local GIFT_ANCHOR_Y = -0.34
    local GIFT_VP_H = 68
    local GIFT_VP_WIDTHS = {
        [1] = 60,
        [2] = 88,
        [3] = 116,
    }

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
    snowflakesViewport.ImageTransparency = 0.14
    local snowBorderViewport = createLayerViewport("WinterSnowBorder3D", 24)

    -- External 3D Gift Boxes ViewportFrame (strictly outside MainFrame, flush to selected corner)
    local giftViewport = Instance.new("ViewportFrame")
    giftViewport.Name = "WinterGiftBoxes3D"
    giftViewport.Parent = YanzHubUI
    giftViewport.BackgroundTransparency = 1
    giftViewport.BorderSizePixel = 0
    giftViewport.Position = UDim2.new(0, 0, 0, 0)
    giftViewport.Size = UDim2.new(0, GIFT_VP_WIDTHS[3], 0, GIFT_VP_H)
    giftViewport.Active = false
    giftViewport.Selectable = false
    giftViewport.ClipsDescendants = true
    giftViewport.Visible = false
    giftViewport.ZIndex = 2
    giftViewport.Ambient = Color3.fromRGB(196, 214, 238)
    giftViewport.LightColor = Color3.fromRGB(255, 255, 255)
    giftViewport.LightDirection = Vector3.new(-0.45, -1, -0.75)

    do
        local giftCam = Instance.new("Camera")
        giftCam.Name = "WinterGiftBoxes3D_Camera"
        giftCam.FieldOfView = GIFT_CAM_FOV
        giftCam.CFrame = CFrame.lookAt(GIFT_CAM_POS, GIFT_CAM_LOOK)
        giftCam.Parent = giftViewport
        giftViewport.CurrentCamera = giftCam
    end

    local allViewports = {snowBankViewport, snowmanViewport, snowflakesViewport, snowBorderViewport, giftViewport}

    local snowBankModel = Instance.new("Model")
    snowBankModel.Name = "SnowBank3D"
    snowBankModel.Parent = snowBankViewport

    local snowmanModel = Instance.new("Model")
    snowmanModel.Name = "AnimatedSnowman3D"
    snowmanModel.Parent = snowmanViewport

    local snowModel = Instance.new("Model")
    snowModel.Name = "Snowflakes3D"
    snowModel.Parent = snowflakesViewport

    local giftModel = Instance.new("Model")
    giftModel.Name = "GiftBoxes3D"
    giftModel.Parent = giftViewport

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

    -- [ 3. TRUE 3D 6-POINTED STAR SNOWFLAKES (OPTIMIZED) ]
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

    local function create3DCrystalSnowflake(index, radius, color)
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
                0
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
                0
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
                0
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
            0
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
            0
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
        local radius = rng:NextNumber(0.25, 0.41)
        local colorIdx = rng:NextInteger(1, 3)

        crystalFlakes[i] = {
            parts = create3DCrystalSnowflake(i, radius, flakeColorsDark[colorIdx]),
            colorIndex = colorIdx,
            z = zDepth,
            halfH = (CAM_Z - zDepth) * TAN_HALF_FOV,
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
        local sizeVal = rng:NextNumber(0.085, 0.165)
        local colorIdx = rng:NextInteger(1, 3)
        local p = makePart(
            snowModel,
            "PowderSnow3D_" .. i,
            Enum.PartType.Ball,
            Vector3.new(sizeVal, sizeVal, sizeVal),
            flakeColorsDark[colorIdx],
            Enum.Material.SmoothPlastic,
            0
        )

        powderFlakes[i] = {
            part = p,
            colorIndex = colorIdx,
            z = zDepth,
            halfH = (CAM_Z - zDepth) * TAN_HALF_FOV,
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
        local lastSparkleAspect = -1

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
            local posDirty = math.abs(aspect - lastSparkleAspect) >= 0.002
            local halfW, halfH
            if posDirty then
                lastSparkleAspect = aspect
                halfH = (CAM_Z - (BORDER_Z + 0.35)) * TAN_HALF_FOV
                halfW = halfH * aspect
            end
            for _, entry in ipairs(sparkleEntries) do
                local d = entry.def
                local twinkle = 0.5 + 0.5 * math.sin(t * d.speed + d.phase)
                entry.part.Transparency = 0.12 + (1 - twinkle) * 0.80
                if posDirty then
                    entry.part.CFrame = CFrame.new(d.nx * halfW, d.ny * halfH, BORDER_Z + 0.35)
                end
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
            ResetCache = function()
                lastAspect = -1
                lastSparkleAspect = -1
            end,
        }
    end)()

    -- [ 5. ANIMATED 3D GIFT BOXES (OUTSIDE GUI CORNERS, COUNT 1-3) ]
    local giftBoxes = {}
    local giftPadParts = {}

    local function buildGiftBox(idx, cfg)
        local model = Instance.new("Model")
        model.Name = "GiftBox_" .. idx
        model.Parent = giftModel

        local baseParts = {}
        local lidParts = {}

        local bw, bh, bd = cfg.w, cfg.h, cfg.d
        local lh = cfg.lidH
        local lw, ld = bw + 0.14, bd + 0.14
        local ribT = 0.045

        local pad = makeEllipsoid(
            model,
            "GiftSnowPad_" .. idx,
            Vector3.new(bw * 1.26, 0.20, bd * 1.20),
            Color3.fromRGB(238, 246, 255),
            Enum.Material.SmoothPlastic,
            0
        )
        table.insert(giftPadParts, pad)

        local body = makePart(model, "GiftBody_" .. idx, Enum.PartType.Block, Vector3.new(bw, bh, bd), cfg.boxColor, Enum.Material.SmoothPlastic, 0)
        table.insert(baseParts, {part = body, offset = CFrame.new(0, 0, 0)})

        local ribX = makePart(model, "GiftRibX_" .. idx, Enum.PartType.Block, Vector3.new(bw + ribT, bh + 0.01, cfg.ribW), cfg.ribbonColor, Enum.Material.SmoothPlastic, 0)
        table.insert(baseParts, {part = ribX, offset = CFrame.new(0, 0, 0)})

        local ribZ = makePart(model, "GiftRibZ_" .. idx, Enum.PartType.Block, Vector3.new(cfg.ribW, bh + 0.01, bd + ribT), cfg.ribbonColor, Enum.Material.SmoothPlastic, 0)
        table.insert(baseParts, {part = ribZ, offset = CFrame.new(0, 0, 0)})

        local lidBaseY = bh * 0.5 + lh * 0.42
        local lid = makePart(model, "GiftLid_" .. idx, Enum.PartType.Block, Vector3.new(lw, lh, ld), cfg.lidColor, Enum.Material.SmoothPlastic, 0)
        table.insert(lidParts, {part = lid, offset = CFrame.new(0, 0, 0)})

        local lidRibX = makePart(model, "GiftLidRibX_" .. idx, Enum.PartType.Block, Vector3.new(lw + ribT, lh + 0.02, cfg.ribW), cfg.ribbonColor, Enum.Material.SmoothPlastic, 0)
        table.insert(lidParts, {part = lidRibX, offset = CFrame.new(0, 0.005, 0)})

        local lidRibZ = makePart(model, "GiftLidRibZ_" .. idx, Enum.PartType.Block, Vector3.new(cfg.ribW, lh + 0.02, ld + ribT), cfg.ribbonColor, Enum.Material.SmoothPlastic, 0)
        table.insert(lidParts, {part = lidRibZ, offset = CFrame.new(0, 0.005, 0)})

        local bowY = lh * 0.5 + 0.10
        local knot = makePart(model, "GiftKnot_" .. idx, Enum.PartType.Ball, Vector3.new(cfg.ribW * 1.45, cfg.ribW * 1.35, cfg.ribW * 1.45), cfg.ribbonColor, Enum.Material.SmoothPlastic, 0)
        table.insert(lidParts, {part = knot, offset = CFrame.new(0, bowY, 0)})

        local loopL = makeEllipsoid(model, "GiftLoopL_" .. idx, Vector3.new(bw * 0.36, bw * 0.22, cfg.ribW * 1.05), cfg.ribbonColor, Enum.Material.SmoothPlastic, 0)
        table.insert(lidParts, {part = loopL, offset = CFrame.new(-bw * 0.18, bowY + 0.08, 0) * CFrame.Angles(0, 0, math.rad(28))})

        local loopR = makeEllipsoid(model, "GiftLoopR_" .. idx, Vector3.new(bw * 0.36, bw * 0.22, cfg.ribW * 1.05), cfg.ribbonColor, Enum.Material.SmoothPlastic, 0)
        table.insert(lidParts, {part = loopR, offset = CFrame.new(bw * 0.18, bowY + 0.08, 0) * CFrame.Angles(0, 0, math.rad(-28))})

        local sparkle = makePart(model, "GiftSparkle_" .. idx, Enum.PartType.Ball, Vector3.new(0.11, 0.11, 0.11), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, 0.1)

        return {
            model = model,
            pad = pad,
            padOffsetY = -bh * 0.5 - 0.10,
            lidBaseY = lidBaseY,
            baseParts = baseParts,
            lidParts = lidParts,
            sparkle = sparkle,
            sparkleBase = Vector3.new(bw * 0.42, bh * 0.5 + lh + 0.44, 0.36),
            cfg = cfg,
        }
    end

    local giftBoxConfigs = {
        {
            w = 1.46, h = 1.24, d = 1.46, lidH = 0.28, ribW = 0.22,
            boxColor = Color3.fromRGB(214, 48, 62),
            lidColor = Color3.fromRGB(232, 66, 80),
            ribbonColor = Color3.fromRGB(246, 202, 74),
            yaw = -14, phase = 0.0, bobAmp = 0.11, speed = 2.6,
        },
        {
            w = 1.18, h = 1.02, d = 1.18, lidH = 0.24, ribW = 0.18,
            boxColor = Color3.fromRGB(56, 134, 232),
            lidColor = Color3.fromRGB(76, 154, 248),
            ribbonColor = Color3.fromRGB(244, 248, 255),
            yaw = 16, phase = 2.1, bobAmp = 0.10, speed = 2.9,
        },
        {
            w = 0.96, h = 0.86, d = 0.96, lidH = 0.20, ribW = 0.16,
            boxColor = Color3.fromRGB(42, 178, 122),
            lidColor = Color3.fromRGB(60, 198, 140),
            ribbonColor = Color3.fromRGB(252, 212, 86),
            yaw = -8, phase = 4.2, bobAmp = 0.09, speed = 3.2,
        },
    }

    for idx, cfg in ipairs(giftBoxConfigs) do
        giftBoxes[idx] = buildGiftBox(idx, cfg)
    end

    local snowBankEnabled = false
    local snowfallEnabled = false
    local snowmanEnabled = false
    local snowBorderEnabled = false
    local giftBoxesEnabled = false
    local giftBoxCount = initialGiftBoxCount
    local giftBoxPosition = initialGiftBoxPosition

    local renderConn = nil
    local elapsed = 0
    local lastBankAspect = -1
    local lastBankSparkleAspect = -1
    local snowfallAccum = 0
    local giftAccum = 0
    local sparkleAccum = 0

    local function syncGiftBoxModels()
        for i, gb in ipairs(giftBoxes) do
            gb.model.Parent = (i <= giftBoxCount) and giftModel or nil
        end
    end
    syncGiftBoxModels()

    local function syncGiftVisibility()
        giftViewport.Visible = (giftBoxesEnabled == true)
            and isGuiVisible
            and UI.MainFrame.Visible
            and (not UI.UIScale or UI.UIScale.Scale > 0.25)
    end

    local function updateGiftViewportLayout()
        syncGiftVisibility()
        if not giftViewport.Visible then
            return
        end

        local mainPos = UI.MainFrame.AbsolutePosition
        local mainSize = UI.MainFrame.AbsoluteSize
        local hostPos = YanzHubUI.AbsolutePosition
        local hostSize = YanzHubUI.AbsoluteSize
        local vpFallback = GetViewportSize()
        local screenW = (hostSize.X > 10) and hostSize.X or vpFallback.X
        local screenH = (hostSize.Y > 10) and hostSize.Y or vpFallback.Y

        local relMainX = mainPos.X - hostPos.X
        local relMainY = mainPos.Y - hostPos.Y

        local uiScale = math.clamp(UI.UIScale and UI.UIScale.Scale or 1, 0.25, 1.25)
        local baseW = GIFT_VP_WIDTHS[giftBoxCount] or GIFT_VP_WIDTHS[3]
        local vpW = math.floor(baseW * uiScale + 0.5)
        local vpH = math.floor(GIFT_VP_H * uiScale + 0.5)

        local contactOverlapX = math.floor(8 * uiScale + 0.5)
        local topAlignY = math.floor(15 * uiScale + 0.5)
        local bottomAlignY = math.floor(58 * uiScale + 0.5)

        local xPos, yPos
        if giftBoxPosition == "Top Left" then
            xPos = relMainX - vpW + contactOverlapX
            yPos = relMainY - topAlignY
        elseif giftBoxPosition == "Top Right" then
            xPos = relMainX + mainSize.X - contactOverlapX
            yPos = relMainY - topAlignY
        elseif giftBoxPosition == "Bottom Left" then
            xPos = relMainX - vpW + contactOverlapX
            yPos = relMainY + mainSize.Y - bottomAlignY
        else -- "Bottom Right"
            xPos = relMainX + mainSize.X - contactOverlapX
            yPos = relMainY + mainSize.Y - bottomAlignY
        end

        xPos = math.clamp(math.floor(xPos + 0.5), 2, math.max(2, math.floor(screenW - vpW - 2)))
        yPos = math.clamp(math.floor(yPos + 0.5), 2, math.max(2, math.floor(screenH - vpH - 2)))

        giftViewport.Size = UDim2.new(0, vpW, 0, vpH)
        giftViewport.Position = UDim2.new(0, xPos, 0, yPos)
    end

    TrackConnection(UI.MainFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateGiftViewportLayout))
    TrackConnection(UI.MainFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateGiftViewportLayout))
    TrackConnection(UI.UIScale:GetPropertyChangedSignal("Scale"):Connect(updateGiftViewportLayout))
    TrackConnection(YanzHubUI:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateGiftViewportLayout))
    TrackConnection(YanzHubUI:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateGiftViewportLayout))

    local giftSlotDpx = {
        [1] = {27.5},
        [2] = {29.0, 57.5},
        [3] = {30.5, 59.0, 85.0},
    }

    local giftSlotMeta = {
        {z = 0.26, yOff =  0.00},
        {z = 0.56, yOff = -0.09},
        {z = 0.80, yOff = -0.15},
    }

    local function animateGiftBoxes(t)
        local isLeft = (giftBoxPosition == "Top Left" or giftBoxPosition == "Bottom Left")
        local mirror = isLeft and -1 or 1
        local count = math.clamp(giftBoxCount or 3, 1, 3)
        local vpW = GIFT_VP_WIDTHS[count] or GIFT_VP_WIDTHS[3]
        local dpxList = giftSlotDpx[count] or giftSlotDpx[3]

        for i = 1, count do
            local gb = giftBoxes[i]
            local slotDpx = dpxList[i]
            local slotMeta = giftSlotMeta[i]
            if gb and slotDpx and slotMeta then
                local cfg = gb.cfg
                local targetDpx = isLeft and (vpW - slotDpx) or slotDpx
                local baseY = GIFT_ANCHOR_Y + slotMeta.yOff
                local camDist = (Vector3.new(0, baseY, slotMeta.z) - GIFT_CAM_POS):Dot(GIFT_CAM_FORWARD)
                local baseX = ((-vpW + 2 * targetDpx) * camDist * GIFT_TAN_HALF_FOV) / GIFT_VP_H

                local phase = t * cfg.speed + cfg.phase
                local sinVal = math.sin(phase)
                local hop = math.max(0, sinVal) * cfg.bobAmp
                local tiltZ = math.sin(t * (cfg.speed * 0.62) + cfg.phase) * math.rad(6) * mirror
                local tiltX = math.cos(t * (cfg.speed * 0.55) + cfg.phase) * math.rad(4)
                local yawRad = (math.rad(cfg.yaw) + math.sin(t * 1.1 + cfg.phase) * math.rad(8)) * mirror

                local groundCF = CFrame.new(baseX, baseY + gb.padOffsetY, slotMeta.z) * CFrame.Angles(0, yawRad * 0.35, 0)
                gb.pad.CFrame = groundCF

                local boxCF = CFrame.new(baseX, baseY + hop, slotMeta.z) * CFrame.Angles(tiltX, yawRad, tiltZ)
                for _, entry in ipairs(gb.baseParts) do
                    entry.part.CFrame = boxCF * entry.offset
                end

                local lidLift = (hop * 0.32) + math.max(0, sinVal) * 0.04
                local lidTilt = math.sin(phase + 0.4) * math.rad(5) * mirror
                local lidCF = boxCF * CFrame.new(0, gb.lidBaseY + lidLift, 0) * CFrame.Angles(lidTilt * 0.5, 0, lidTilt)
                for _, entry in ipairs(gb.lidParts) do
                    entry.part.CFrame = lidCF * entry.offset
                end

                local twinkle = 0.5 + 0.5 * math.sin(t * 3.4 + cfg.phase)
                gb.sparkle.Transparency = 0.1 + (1 - twinkle) * 0.85
                gb.sparkle.CFrame = boxCF * CFrame.new(gb.sparkleBase.X * mirror, gb.sparkleBase.Y + (1 - twinkle) * 0.08, gb.sparkleBase.Z)
            end
        end
    end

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
        if not UI.MainFrame.Visible or (UI.UIScale and UI.UIScale.Scale <= 0.12) then
            if giftViewport.Visible then
                giftViewport.Visible = false
            end
            return
        end
        if not (snowBankEnabled or snowfallEnabled or snowmanEnabled or snowBorderEnabled or giftBoxesEnabled) then
            return
        end

        local clampedDt = math.min(dt, 0.05)
        elapsed = elapsed + clampedDt
        local absSize = UI.MainFrame.AbsoluteSize
        local aspect = (absSize.Y > 1) and (absSize.X / absSize.Y) or (DEFAULT_WIDTH / DEFAULT_HEIGHT)

        sparkleAccum = sparkleAccum + clampedDt
        local doSparkle = (sparkleAccum >= SPARKLE_INTERVAL) or (dt == 0)
        if sparkleAccum >= SPARKLE_INTERVAL then
            sparkleAccum = 0
        end

        if snowBankEnabled then
            layoutSnowBank(aspect)
            local posDirty = math.abs(aspect - lastBankSparkleAspect) >= 0.002
            local spHalfW, spHalfH
            if posDirty then
                lastBankSparkleAspect = aspect
                spHalfW, spHalfH = getHalfBoundsAtZ(3.15, aspect)
            end
            if posDirty or doSparkle then
                for _, entry in ipairs(bankSparkles) do
                    local def = entry.def
                    if doSparkle then
                        local twinkle = 0.5 + 0.5 * math.sin(elapsed * def.speed + def.phase)
                        entry.part.Transparency = 0.15 + (1 - twinkle) * 0.78
                    end
                    if posDirty then
                        entry.part.CFrame = CFrame.new(def.normX * spHalfW, -spHalfH + def.yOff, 3.15)
                    end
                end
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
            snowfallAccum = snowfallAccum + clampedDt
            if snowfallAccum >= SNOWFALL_INTERVAL or dt == 0 then
                local stepDt = (dt == 0) and 0 or snowfallAccum
                snowfallAccum = 0

                for i = 1, CRYSTAL_FLAKE_COUNT do
                    local cf = crystalFlakes[i]
                    cf.normY = cf.normY - cf.fallSpeed * stepDt
                    cf.normX = cf.normX + cf.driftSpeed * stepDt

                    if cf.normY < -1.06 then
                        cf.normY = 1.18
                        cf.normX = rng:NextNumber(-1.05, 1.05)
                    end
                    if cf.normX > 1.14 then
                        cf.normX = -1.14
                    elseif cf.normX < -1.14 then
                        cf.normX = 1.14
                    end

                    cf.rotX = cf.rotX + cf.rotSpeedX * stepDt
                    cf.rotY = cf.rotY + cf.rotSpeedY * stepDt
                    cf.rotZ = cf.rotZ + cf.rotSpeedZ * stepDt

                    local halfH = cf.halfH
                    local halfW = halfH * aspect
                    local xPos = (cf.normX + math.sin(elapsed * cf.swayFreq + cf.phase) * cf.swayAmp) * halfW
                    local yPos = cf.normY * halfH
                    local centerCF = CFrame.new(xPos, yPos, cf.z) * CFrame.Angles(cf.rotX, cf.rotY, cf.rotZ)

                    local flakeParts = cf.parts
                    for j = 1, #flakeParts do
                        local sub = flakeParts[j]
                        sub.part.CFrame = centerCF * sub.offset
                    end
                end

                for i = 1, POWDER_FLAKE_COUNT do
                    local pf = powderFlakes[i]
                    pf.normY = pf.normY - pf.fallSpeed * stepDt
                    pf.normX = pf.normX + pf.driftSpeed * stepDt

                    if pf.normY < -1.06 then
                        pf.normY = 1.18
                        pf.normX = rng:NextNumber(-1.08, 1.08)
                    end
                    if pf.normX > 1.14 then
                        pf.normX = -1.14
                    elseif pf.normX < -1.14 then
                        pf.normX = 1.14
                    end

                    local halfH = pf.halfH
                    local halfW = halfH * aspect
                    local xPos = (pf.normX + math.sin(elapsed * pf.swayFreq + pf.phase) * pf.swayAmp) * halfW
                    local yPos = pf.normY * halfH
                    pf.part.CFrame = CFrame.new(xPos, yPos, pf.z)
                end
            end
        end

        if snowBorderEnabled then
            snowBorder.Layout(aspect, false)
            if doSparkle then
                snowBorder.UpdateSparkles(elapsed, aspect)
            end
        end

        if giftBoxesEnabled then
            updateGiftViewportLayout()
            giftAccum = giftAccum + clampedDt
            if giftAccum >= GIFT_INTERVAL or dt == 0 then
                giftAccum = 0
                animateGiftBoxes(elapsed)
            end
        end
    end

    local function syncRenderLoop()
        local anyActive = snowBankEnabled or snowfallEnabled or snowmanEnabled or snowBorderEnabled or giftBoxesEnabled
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
        local pal = THEMES[ResolveThemeName(themeName) or themeName] or THEME
        local isLight = (pal and pal.IsLight == true) or themeName == "White" or themeName == "Light"
        local ambientCol = isLight and Color3.fromRGB(142, 178, 216) or Color3.fromRGB(190, 212, 238)
        local lightCol = isLight and Color3.fromRGB(240, 248, 255) or Color3.fromRGB(255, 255, 255)

        for _, vp in ipairs(allViewports) do
            vp.Ambient = ambientCol
            vp.LightColor = lightCol
        end

        local giftPadCol = isLight and Color3.fromRGB(214, 232, 252) or Color3.fromRGB(238, 246, 255)
        for _, gp in ipairs(giftPadParts) do
            gp.Color = giftPadCol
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
            lastBankSparkleAspect = -1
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
            snowfallAccum = SNOWFALL_INTERVAL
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

    local function setGiftBoxesEnabled(enabled, silent)
        giftBoxesEnabled = (enabled == true)
        if giftBoxesEnabled then
            syncGiftBoxModels()
            updateTheme(currentThemeName)
            updateGiftViewportLayout()
            giftAccum = GIFT_INTERVAL
            if not silent then
                ShowNotification("3D Gift Boxes enabled outside GUI.", "Settings", THEME.Success)
            end
        else
            giftViewport.Visible = false
            if not silent then
                ShowNotification("3D Gift Boxes disabled.", "Settings", THEME.TextSecondary)
            end
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    local function setGiftBoxCount(count, silent)
        local n = math.clamp(math.floor((tonumber(count) or 3) + 0.5), 1, 3)
        giftBoxCount = n
        syncGiftBoxModels()
        if giftBoxesEnabled then
            updateGiftViewportLayout()
            giftAccum = GIFT_INTERVAL
            animateGiftBoxes(elapsed)
        end
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    local function setGiftBoxPosition(posName, silent)
        giftBoxPosition = ResolveGiftBoxPosition(posName)
        if giftBoxesEnabled then
            updateGiftViewportLayout()
            giftAccum = GIFT_INTERVAL
            animateGiftBoxes(elapsed)
        end
        if not silent then
            ShowNotification("3D Gift Boxes moved to " .. giftBoxPosition .. ".", "Settings", THEME.Success)
            if SaveSettings then
                SaveSettings()
            end
        end
    end

    updateTheme(currentThemeName)

    return {
        SnowBankViewport = snowBankViewport,
        SnowmanViewport = snowmanViewport,
        SnowflakesViewport = snowflakesViewport,
        SnowBorderViewport = snowBorderViewport,
        GiftViewport = giftViewport,
        SyncGiftVisibility = syncGiftVisibility,
        UpdateGiftLayout = updateGiftViewportLayout,
        SetSnowBankEnabled = setSnowBankEnabled,
        SetSnowfallEnabled = setSnowfallEnabled,
        SetSnowmanEnabled = setSnowmanEnabled,
        SetSnowBorderEnabled = setSnowBorderEnabled,
        SetGiftBoxesEnabled = setGiftBoxesEnabled,
        GetGiftBoxCount = function()
            return giftBoxCount
        end,
        SetGiftBoxCount = setGiftBoxCount,
        GetGiftBoxPosition = function()
            return giftBoxPosition
        end,
        SetGiftBoxPosition = setGiftBoxPosition,
        UpdateTheme = updateTheme,
        GetState = function()
            return {
                SnowBank = snowBankEnabled == true,
                FallingSnow = snowfallEnabled == true,
                Snowman = snowmanEnabled == true,
                SnowBorder = snowBorderEnabled == true,
                GiftBoxes = giftBoxesEnabled == true,
                GiftBoxCount = giftBoxCount,
                GiftBoxPosition = giftBoxPosition,
            }
        end,
    }
end)()

-- [ LIVE THEME & TRANSPARENT BACKGROUND ENGINE ]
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

    applyProp(UI.FloatingPill, {
        BackgroundColor3 = THEME.Void,
        BackgroundTransparency = isGlass and 0.22 or 0
    })
    applyProp(UI.PillStroke, {Color = THEME.BorderBright})
    applyProp(UI.PillText, {TextColor3 = THEME.TextPrimary})

    applyProp(UI.SidebarDivider, {BackgroundColor3 = THEME.Border})
    applyProp(UI.LogoBox, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = 1
    })
    applyProp(UI.LogoBoxStroke, {Color = THEME.BorderBright, Transparency = 1})
    applyProp(UI.BrandTitle, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.BrandAuthor, {TextColor3 = THEME.TextMuted})
    applyProp(UI.BrandBottomLine, {BackgroundColor3 = THEME.Border})
    UI.NavScroll.ScrollBarImageColor3 = THEME.BorderBright

    for _, lbl in ipairs(navSectionLabels) do
        applyProp(lbl, {TextColor3 = THEME.TextMuted})
    end

    applyProp(UI.SidebarToggleBtn, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.SidebarToggleStroke, {Color = THEME.Border})
    applyProp(UI.SidebarToggleLabel, {TextColor3 = THEME.TextSecondary})
    IconEngine.SetColor(UI.SidebarToggleIcon, isSidebarCollapsed and THEME.Accent or THEME.TextSecondary, animated)
    IconEngine.SetColor(UI.SidebarToggleArrow, THEME.TextMuted, animated)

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

    applyProp(UI.TopBarDivider, {BackgroundColor3 = THEME.Border})
    if UI.TopBarControlSep then
        applyProp(UI.TopBarControlSep, {BackgroundColor3 = THEME.Border})
    end
    if UI.TopBarSearchSep then
        applyProp(UI.TopBarSearchSep, {BackgroundColor3 = THEME.Border})
    end
    applyProp(UI.SearchBoxFrame, {
        BackgroundColor3 = THEME.Sidebar,
        BackgroundTransparency = isGlass and 0.08 or 0
    })
    applyProp(UI.SearchStroke, {Color = isSearchOpen and THEME.Accent or THEME.BorderBright})
    IconEngine.SetColor(UI.SearchIcon, THEME.Accent, animated)
    UI.SearchInput.PlaceholderColor3 = THEME.TextMuted
    applyProp(UI.SearchInput, {TextColor3 = THEME.TextPrimary})
    if UI.SearchClearBtn then
        applyProp(UI.SearchClearBtn, {
            BackgroundColor3 = THEME.Elevated,
            TextColor3 = THEME.TextSecondary
        })
    end
    if UI.SearchCloseIcon then
        IconEngine.SetColor(UI.SearchCloseIcon, THEME.TextSecondary, animated)
    end
    if SyncSearchButtonState then
        SyncSearchButtonState(animated)
    end
    if type(topBarTooltips) == "table" then
        for _, tip in ipairs(topBarTooltips) do
            if tip and tip.Frame and tip.Label then
                tip.Frame.BackgroundColor3 = THEME.Void
                tip.Label.TextColor3 = THEME.TextPrimary
                if tip.Stroke then
                    tip.Stroke.Color = THEME.BorderBright
                end
            end
        end
    end

    IconEngine.SetColor(UI.MinimizeIcon, THEME.TextSecondary, animated)
    IconEngine.SetColor(UI.MaximizeIcon, THEME.TextSecondary, animated)
    IconEngine.SetColor(UI.CloseIcon, THEME.TextSecondary, animated)
    UI.MinimizeStroke.Color = THEME.BorderBright
    UI.MaximizeStroke.Color = THEME.BorderBright
    UI.CloseStroke.Color = THEME.Danger

    applyProp(UI.PageTitleLabel, {TextColor3 = THEME.TextPrimary})
    UI.PageScroll.ScrollBarImageColor3 = THEME.BorderBright

    applyProp(UI.GamesTitle, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.RefreshBtn, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.RefreshStroke, {Color = THEME.Border})
    IconEngine.SetColor(UI.RefreshIcon, THEME.TextSecondary, animated)
    UI.GamesScroll.ScrollBarImageColor3 = THEME.BorderBright
    UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary

    UI.ResizeHandle.BackgroundColor3 = THEME.CardHover
    IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, animated)
    UI.ResizeSizePill.BackgroundColor3 = THEME.Void
    UI.ResizeSizePill.TextColor3 = THEME.TextPrimary
    UI.ResizePillStroke.Color = THEME.BorderBright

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
    if EmotesIntegration.RefreshTheme then
        EmotesIntegration.RefreshTheme()
    end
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
    local resolved = ResolveThemeName(themeName)
    local palette = resolved and THEMES[resolved] or nil
    if not palette then return end

    currentThemeName = resolved
    for k, v in pairs(palette) do
        THEME[k] = v
    end

    SyncWindowSurfaces(not skipSave)

    if Winter3D then
        Winter3D.UpdateTheme(resolved)
    end

    if isGamesPanelOpen then
        if apiLoaded then
            RenderGameCards(UI.SearchInput.Text)
        end
    else
        local prevScroll = UI.PageScroll.CanvasPosition
        RenderCurrentPage(UI.SearchInput.Text)
        task.defer(function()
            if UI.PageScroll and UI.PageScroll.Parent then
                UI.PageScroll.CanvasPosition = prevScroll
            end
        end)
    end

    if not skipSave and SaveSettings then
        SaveSettings()
    end

    if notifyUser then
        ShowNotification("Switched to " .. resolved .. " theme.", "Settings", THEME.Accent)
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
                UI.KeybindHintLabel.Text = savedKey.Name
            end
        end
    end

    if type(ui.FloatingPillPosition) == "string" then
        SetFloatingPillPosition(ui.FloatingPillPosition, true)
    end

    local savedThemeName = ResolveThemeName(ui.Theme)
    if savedThemeName then
        ApplyTheme(savedThemeName, false, true)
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
        if type(ui.GiftBoxCount) == "number" and Winter3D.SetGiftBoxCount then
            Winter3D.SetGiftBoxCount(ui.GiftBoxCount, true)
        end
        if type(ui.GiftBoxPosition) == "string" and Winter3D.SetGiftBoxPosition then
            Winter3D.SetGiftBoxPosition(ui.GiftBoxPosition, true)
        end
        if ui.GiftBoxes == true and Winter3D.SetGiftBoxesEnabled then
            toggleStates["Settings:3D Gift Boxes"] = true
            Winter3D.SetGiftBoxesEnabled(true, true)
        end
    end

    if ui.DisableNotifications == true then
        toggleStates["Settings:Disable Notifications"] = true
        SetNotificationsDisabled(true, true)
    end

    if ui.DisableAnimations == true then
        toggleStates["Settings:Disable GUI animations"] = true
        SetAnimationsDisabled(true, true)
    end

    if ui.RemoveFog == true and SetRemoveFogEnabled then
        toggleStates["Settings:Remove Fog"] = true
        SetRemoveFogEnabled(true, true)
    end

    if ui.FullBright == true and SetFullBrightEnabled then
        toggleStates["Settings:Full Bright"] = true
        SetFullBrightEnabled(true, true)
    end

    if ui.FpsBoost == true and SetFpsBoostEnabled then
        toggleStates["Settings:FPS Boost"] = true
        SetFpsBoostEnabled(true, true)
    end

    if ui.BlackScreen == true and SetBlackScreenEnabled then
        toggleStates["Settings:Black Screen"] = true
        SetBlackScreenEnabled(true, true)
    end
end

ShowPage("Races")
ShowNotification("YanzHub loaded. Press " .. windowToggleKey.Name .. " to toggle.", "YanzHub", THEME.Accent)


-- [ MODAL / CONFIRMATION DIALOG SYSTEM ]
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
    modal.Size = UDim2.new(0, 344, 0, 0)
    modal.AutomaticSize = Enum.AutomaticSize.Y
    modal.BackgroundColor3 = THEME.Sidebar
    modal.BorderSizePixel = 0
    modal.ZIndex = 91

    local modalScale = Instance.new("UIScale")
    modalScale.Scale = 0.88
    modalScale.Parent = modal

    local mCorner = Instance.new("UICorner")
    mCorner.CornerRadius = UDim.new(0, 11)
    mCorner.Parent = modal

    local mStroke = Instance.new("UIStroke")
    mStroke.Color = THEME.BorderBright
    mStroke.Thickness = 1
    mStroke.Parent = modal

    local mPad = Instance.new("UIPadding")
    mPad.PaddingTop = UDim.new(0, 18)
    mPad.PaddingBottom = UDim.new(0, 16)
    mPad.PaddingLeft = UDim.new(0, 18)
    mPad.PaddingRight = UDim.new(0, 18)
    mPad.Parent = modal

    local mLayout = Instance.new("UIListLayout")
    mLayout.SortOrder = Enum.SortOrder.LayoutOrder
    mLayout.Padding = UDim.new(0, 10)
    mLayout.Parent = modal

    local heading = Instance.new("TextLabel")
    heading.LayoutOrder = 1
    heading.Parent = modal
    heading.BackgroundTransparency = 1
    heading.Size = UDim2.new(1, 0, 0, 22)
    heading.Font = Enum.Font.GothamBold
    heading.Text = tostring(options.Title or "Confirm Action")
    heading.TextColor3 = THEME.TextPrimary
    heading.TextSize = 15
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.TextTruncate = Enum.TextTruncate.AtEnd
    heading.ZIndex = 92

    local contentLbl = Instance.new("TextLabel")
    contentLbl.LayoutOrder = 2
    contentLbl.Parent = modal
    contentLbl.BackgroundTransparency = 1
    contentLbl.Size = UDim2.new(1, 0, 0, 0)
    contentLbl.AutomaticSize = Enum.AutomaticSize.Y
    contentLbl.Font = Enum.Font.Gotham
    contentLbl.Text = tostring(options.Content or options.Description or "Are you sure you want to continue?")
    contentLbl.TextColor3 = THEME.TextSecondary
    contentLbl.TextSize = 12
    contentLbl.TextXAlignment = Enum.TextXAlignment.Left
    contentLbl.TextWrapped = true
    contentLbl.ZIndex = 92

    local btnRow = Instance.new("Frame")
    btnRow.LayoutOrder = 3
    btnRow.Parent = modal
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 34)
    btnRow.ZIndex = 92

    local btnLayout = Instance.new("UIListLayout")
    btnLayout.FillDirection = Enum.FillDirection.Horizontal
    btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    btnLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    btnLayout.Padding = UDim.new(0, 8)
    btnLayout.Parent = btnRow

    local closed = false
    local function closeDialog()
        if closed then return end
        closed = true
        TweenService:Create(modalScale, TWEEN_FAST, {Scale = 0.90}):Play()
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
        btn.Size = UDim2.new(0, math.max(#tostring(bDef.Title or "OK") * 8 + 26, 76), 0, 30)
        btn.BackgroundColor3 = bgCol
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.Text = tostring(bDef.Title or "OK")
        btn.TextColor3 = txtCol
        btn.TextSize = 11
        btn.AutoButtonColor = false
        btn.ZIndex = 93

        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 7)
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

    TweenService:Create(overlay, TWEEN_SMOOTH, {BackgroundTransparency = 0.42}):Play()
    TweenService:Create(modalScale, TWEEN_SPRING, {Scale = 1}):Play()

    return {
        Close = closeDialog,
    }
end

-- [ PUBLIC UI LIBRARY API ]
-- -------------------------------------------------------------
-- [ EMOTES SYSTEM: YANZHUB NATIVE SETTINGS ADAPTER & LOADER ]
-- All emotes settings render inside YanzHub's Emotes tab using
-- YanzHub colors, fonts and controls. No separate 7yd7 GUI exists.
-- -------------------------------------------------------------
local orderCounters = setmetatable({}, { __mode = "k" })
local function NextOrder(container)
    local n = (orderCounters[container] or 0) + 1
    orderCounters[container] = n
    return n
end

local function AddCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function AddStroke(parent, color)
    local s = Instance.new("UIStroke")
    s.Color = color or THEME.Border
    s.Thickness = 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

function EmotesIntegration.BuildAdapter()
    if EmotesIntegration.adapter then
        return EmotesIntegration.adapter
    end

    local panel = Instance.new("Frame")
    panel.Name = "EmotesPanel"
    panel.Parent = UI.ContentFrame
    panel.BackgroundTransparency = 1
    panel.BorderSizePixel = 0
    panel.Position = UDim2.new(0, 22, 0, 54)
    panel.Size = UDim2.new(1, -34, 1, -68)
    panel.Visible = false
    panel.ZIndex = 5
    EmotesIntegration.panel = panel

    local overlayHost = Instance.new("Frame")
    overlayHost.Name = "EmotesOverlayHost"
    overlayHost.Parent = UI.MainFrame
    overlayHost.BackgroundTransparency = 1
    overlayHost.BorderSizePixel = 0
    overlayHost.Size = UDim2.new(1, 0, 1, 0)
    overlayHost.ZIndex = 80
    overlayHost.Active = false
    EmotesIntegration.overlayHost = overlayHost

    local tabBar = Instance.new("ScrollingFrame")
    tabBar.Name = "EmotesSubTabBar"
    tabBar.Parent = panel
    tabBar.BackgroundTransparency = 1
    tabBar.BorderSizePixel = 0
    tabBar.Size = UDim2.new(1, 0, 0, 36)
    tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
    tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
    tabBar.ScrollingDirection = Enum.ScrollingDirection.X
    tabBar.ScrollBarThickness = 2
    tabBar.ScrollBarImageColor3 = THEME.BorderBright
    tabBar.ClipsDescendants = true
    tabBar.ZIndex = 6

    local tabLayout = Instance.new("UIListLayout")
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
    tabLayout.Padding = UDim.new(0, 6)
    tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    tabLayout.Parent = tabBar

    local tabPad = Instance.new("UIPadding")
    tabPad.PaddingRight = UDim.new(0, 8)
    tabPad.Parent = tabBar

    local content = Instance.new("Frame")
    content.Name = "EmotesSubTabContent"
    content.Parent = panel
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.Position = UDim2.new(0, 0, 0, 42)
    content.Size = UDim2.new(1, 0, 1, -42)
    content.ZIndex = 6

    local subTabs = {}
    EmotesIntegration.subTabs = subTabs
    local activeDropdowns = {}
    local pickerClose = nil

    local function CloseAllDropdowns()
        for _, fn in ipairs(activeDropdowns) do
            pcall(fn)
        end
        activeDropdowns = {}
    end

    local function ActivateSubTab(name)
        CloseAllDropdowns()
        local changed = (EmotesIntegration.activeSubTab ~= name)
        EmotesIntegration.activeSubTab = name
        for n, t in pairs(subTabs) do
            local active = (n == name)
            t.Scroll.Visible = active
            t.Button.TextColor3 = active and THEME.TextPrimary or THEME.TextSecondary
            TweenService:Create(t.Button, TWEEN_FAST, {
                BackgroundColor3 = active and THEME.CardHover or THEME.Card
            }):Play()
            if active then
                t.Indicator.Visible = true
                if changed then
                    t.Indicator.Size = UDim2.new(0, 0, 0, 2)
                    t.Indicator.Position = UDim2.new(0.5, 0, 1, -3)
                    TweenService:Create(t.Indicator, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                        Size = UDim2.new(1, -20, 0, 2),
                        Position = UDim2.new(0, 10, 1, -3),
                    }):Play()
                end
            else
                t.Indicator.Visible = false
            end
        end
        if changed and content and content.Parent then
            content.Position = UDim2.new(0, 0, 0, 50)
            TweenService:Create(content, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                Position = UDim2.new(0, 0, 0, 42)
            }):Play()
        end
    end

    local function CreateSubTab(name, order)
        if subTabs[name] then
            return subTabs[name].Scroll
        end
        local btn = Instance.new("TextButton")
        btn.Name = "SubTab_" .. tostring(name)
        btn.Parent = tabBar
        btn.LayoutOrder = order or (NextOrder(tabBar) + 100)
        btn.BackgroundColor3 = THEME.Card
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.AutomaticSize = Enum.AutomaticSize.X
        btn.Size = UDim2.new(0, 0, 0, 30)
        btn.Font = Enum.Font.GothamMedium
        btn.Text = tostring(name)
        btn.TextColor3 = THEME.TextSecondary
        btn.TextSize = 12
        btn.ZIndex = 7
        AddCorner(btn, 7)
        local btnPad = Instance.new("UIPadding")
        btnPad.PaddingLeft = UDim.new(0, 14)
        btnPad.PaddingRight = UDim.new(0, 14)
        btnPad.Parent = btn
        AddStroke(btn, THEME.Border)

        local indicator = Instance.new("Frame")
        indicator.Parent = btn
        indicator.BackgroundColor3 = THEME.Accent
        indicator.BorderSizePixel = 0
        indicator.Position = UDim2.new(0, 10, 1, -3)
        indicator.Size = UDim2.new(1, -20, 0, 2)
        indicator.Visible = false
        indicator.ZIndex = 8
        AddCorner(indicator, 1)

        local scroll = Instance.new("ScrollingFrame")
        scroll.Name = tostring(name) .. "Page"
        scroll.Parent = content
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.Size = UDim2.new(1, 0, 1, 0)
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.ScrollBarThickness = 3
        scroll.ScrollBarImageColor3 = THEME.BorderBright
        scroll.ZIndex = 7
        scroll.Visible = false

        local list = Instance.new("UIListLayout")
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Padding = UDim.new(0, 8)
        list.HorizontalAlignment = Enum.HorizontalAlignment.Center
        list.Parent = scroll

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 2)
        pad.PaddingBottom = UDim.new(0, 18)
        pad.Parent = scroll

        btn.MouseButton1Click:Connect(function()
            ActivateSubTab(name)
        end)

        subTabs[name] = { Button = btn, Scroll = scroll, Indicator = indicator }
        if not EmotesIntegration.activeSubTab then
            ActivateSubTab(name)
        end
        return scroll
    end

    local function MakeRow(container, title, description, height, order)
        local row = Instance.new("Frame")
        row.Name = "EmotesRow_" .. tostring(title or "Item")
        row.Parent = container
        row.LayoutOrder = order or NextOrder(container)
        row.BackgroundColor3 = THEME.Card
        row.BackgroundTransparency = GetCardTransparency(false)
        row.BorderSizePixel = 0
        row.Size = UDim2.new(0.95, 0, 0, height or 60)
        row.ZIndex = 8
        row:SetAttribute("YanzCard", true)
        row:SetAttribute("SearchText", string.lower(tostring(title or "") .. " " .. tostring(description or "")))
        AddCorner(row, 9)
        local stroke = AddStroke(row, THEME.Border)
        row:SetAttribute("YanzStroke", true)

        local hasDesc = description and description ~= ""
        local titleLbl = Instance.new("TextLabel")
        titleLbl.Name = "Title"
        titleLbl.Parent = row
        titleLbl.BackgroundTransparency = 1
        titleLbl.Position = UDim2.new(0, 12, 0, hasDesc and 10 or 0)
        titleLbl.Size = UDim2.new(0.56, 0, 0, hasDesc and 18 or (height or 46))
        titleLbl.Font = Enum.Font.GothamMedium
        titleLbl.Text = tostring(title or "")
        titleLbl.TextColor3 = THEME.TextPrimary
        titleLbl.TextSize = 13
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
        titleLbl.ZIndex = 9
        titleLbl:SetAttribute("YanzTitle", true)

        if hasDesc then
            local descLbl = Instance.new("TextLabel")
            descLbl.Name = "Desc"
            descLbl.Parent = row
            descLbl.BackgroundTransparency = 1
            descLbl.Position = UDim2.new(0, 12, 0, 31)
            descLbl.Size = UDim2.new(0.56, 0, 0, 18)
            descLbl.Font = Enum.Font.Gotham
            descLbl.Text = tostring(description)
            descLbl.TextColor3 = THEME.TextSecondary
            descLbl.TextSize = 11
            descLbl.TextXAlignment = Enum.TextXAlignment.Left
            descLbl.TextTruncate = Enum.TextTruncate.AtEnd
            descLbl.ZIndex = 9
            descLbl:SetAttribute("YanzDesc", true)
        end

        row.MouseEnter:Connect(function()
            TweenService:Create(row, TWEEN_FAST, {
                BackgroundColor3 = THEME.CardHover,
                BackgroundTransparency = GetCardTransparency(true)
            }):Play()
            TweenService:Create(stroke, TWEEN_FAST, { Color = THEME.BorderBright }):Play()
        end)
        row.MouseLeave:Connect(function()
            TweenService:Create(row, TWEEN_FAST, {
                BackgroundColor3 = THEME.Card,
                BackgroundTransparency = GetCardTransparency(false)
            }):Play()
            TweenService:Create(stroke, TWEEN_FAST, { Color = THEME.Border }):Play()
        end)
        return row
    end

    local function MakeWrapper(row)
        local wrap = Instance.new("Frame")
        wrap.Name = "ControlWrap"
        wrap.Parent = row
        wrap.BackgroundTransparency = 1
        wrap.BorderSizePixel = 0
        wrap.Size = UDim2.new(1, 0, 1, 0)
        wrap.ZIndex = 9
        return wrap
    end

    local function StyleControl(obj, radius)
        obj.BackgroundColor3 = THEME.Elevated
        obj.BorderSizePixel = 0
        obj.ZIndex = 10
        AddCorner(obj, radius or 7)
        AddStroke(obj, THEME.Border)
        obj:SetAttribute("YanzControl", true)
        return obj
    end

    local function OpenPicker(default, callback, includeAlpha)
        if pickerClose then
            pcall(pickerClose)
            pickerClose = nil
        end
        local existing = overlayHost:FindFirstChild("EmotesColorPicker")
        if existing then existing:Destroy() end

        local color = default or Color3.new(1, 1, 1)
        local h, s, v = Color3.toHSV(color)

        local dim = Instance.new("TextButton")
        dim.Name = "EmotesColorPicker"
        dim.Parent = overlayHost
        dim.BackgroundColor3 = Color3.new(0, 0, 0)
        dim.BackgroundTransparency = 0.35
        dim.BorderSizePixel = 0
        dim.Size = UDim2.fromScale(1, 1)
        dim.Text = ""
        dim.AutoButtonColor = false
        dim.ZIndex = 130
        dim.Active = true

        local card = Instance.new("Frame")
        card.Parent = dim
        card.AnchorPoint = Vector2.new(0.5, 0.5)
        card.Position = UDim2.fromScale(0.5, 0.5)
        card.Size = UDim2.fromOffset(300, 238)
        card.BackgroundColor3 = THEME.Sidebar
        card.BorderSizePixel = 0
        card.ZIndex = 131
        AddCorner(card, 11)
        AddStroke(card, THEME.BorderBright)

        local heading = Instance.new("TextLabel")
        heading.Parent = card
        heading.BackgroundTransparency = 1
        heading.Position = UDim2.new(0, 12, 0, 10)
        heading.Size = UDim2.new(1, -24, 0, 20)
        heading.Font = Enum.Font.GothamBold
        heading.Text = "PICK COLOR"
        heading.TextColor3 = THEME.TextPrimary
        heading.TextSize = 12
        heading.TextXAlignment = Enum.TextXAlignment.Left
        heading.ZIndex = 132

        local sv = Instance.new("TextButton")
        sv.Parent = card
        sv.Position = UDim2.new(0, 12, 0, 36)
        sv.Size = UDim2.new(0, 276, 0, 106)
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        sv.BorderSizePixel = 0
        sv.Text = ""
        sv.AutoButtonColor = false
        sv.ClipsDescendants = true
        sv.ZIndex = 132
        AddCorner(sv, 7)

        local whiteGrad = Instance.new("Frame")
        whiteGrad.Parent = sv
        whiteGrad.Size = UDim2.fromScale(1, 1)
        whiteGrad.BackgroundColor3 = Color3.new(1, 1, 1)
        whiteGrad.BorderSizePixel = 0
        whiteGrad.ZIndex = 133
        local wg = Instance.new("UIGradient")
        wg.Transparency = NumberSequence.new(0, 1)
        wg.Parent = whiteGrad

        local blackGrad = Instance.new("Frame")
        blackGrad.Parent = sv
        blackGrad.Size = UDim2.fromScale(1, 1)
        blackGrad.BackgroundColor3 = Color3.new(0, 0, 0)
        blackGrad.BorderSizePixel = 0
        blackGrad.ZIndex = 134
        local bg = Instance.new("UIGradient")
        bg.Rotation = 90
        bg.Transparency = NumberSequence.new(1, 0)
        bg.Parent = blackGrad

        local cursor = Instance.new("Frame")
        cursor.Parent = sv
        cursor.AnchorPoint = Vector2.new(0.5, 0.5)
        cursor.Size = UDim2.fromOffset(12, 12)
        cursor.BackgroundTransparency = 0.2
        cursor.BorderSizePixel = 0
        cursor.ZIndex = 135
        AddCorner(cursor, 12)
        AddStroke(cursor, Color3.new(0, 0, 0))

        local hue = Instance.new("TextButton")
        hue.Parent = card
        hue.Position = UDim2.new(0, 12, 0, 150)
        hue.Size = UDim2.new(0, 276, 0, 14)
        hue.BackgroundColor3 = Color3.new(1, 1, 1)
        hue.BorderSizePixel = 0
        hue.Text = ""
        hue.AutoButtonColor = false
        hue.ZIndex = 132
        AddCorner(hue, 7)
        local hg = Instance.new("UIGradient")
        hg.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
        })
        hg.Parent = hue

        local hueThumb = Instance.new("Frame")
        hueThumb.Parent = hue
        hueThumb.AnchorPoint = Vector2.new(0.5, 0.5)
        hueThumb.Size = UDim2.new(0, 8, 1, 4)
        hueThumb.BackgroundColor3 = Color3.new(1, 1, 1)
        hueThumb.BorderSizePixel = 0
        hueThumb.ZIndex = 133
        AddCorner(hueThumb, 4)
        AddStroke(hueThumb, Color3.new(0, 0, 0))

        local hexBox = Instance.new("TextBox")
        hexBox.Parent = card
        hexBox.Position = UDim2.new(0, 12, 0, 176)
        hexBox.Size = UDim2.new(0, 94, 0, 28)
        hexBox.BackgroundColor3 = THEME.Card
        hexBox.BorderSizePixel = 0
        hexBox.Font = Enum.Font.GothamBold
        hexBox.TextSize = 11
        hexBox.TextColor3 = THEME.TextPrimary
        hexBox.ClearTextOnFocus = false
        hexBox.ZIndex = 132
        AddCorner(hexBox, 6)
        AddStroke(hexBox, THEME.Border)

        local applyBtn = Instance.new("TextButton")
        applyBtn.Parent = card
        applyBtn.Position = UDim2.new(1, -100, 0, 176)
        applyBtn.Size = UDim2.new(0, 88, 0, 28)
        applyBtn.BackgroundColor3 = THEME.Accent
        applyBtn.BorderSizePixel = 0
        applyBtn.Font = Enum.Font.GothamBold
        applyBtn.Text = "APPLY"
        applyBtn.TextColor3 = THEME.AccentInverse
        applyBtn.TextSize = 11
        applyBtn.ZIndex = 132
        AddCorner(applyBtn, 6)

        local function sync(fireCallback)
            color = Color3.fromHSV(h, s, v)
            local hex = Color3ToHex(color)
            sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
            cursor.Position = UDim2.new(s, 0, 1 - v, 0)
            hueThumb.Position = UDim2.new(h, 0, 0.5, 0)
            hexBox.Text = hex
            if fireCallback and type(callback) == "function" then
                task.spawn(callback, color)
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
            local pb = Instance.new("TextButton")
            pb.Parent = card
            pb.AnchorPoint = Vector2.new(0, 0)
            pb.Position = UDim2.new(0, 114 + ((idx - 1) * 27), 0, 181)
            pb.Size = UDim2.fromOffset(22, 18)
            pb.BackgroundColor3 = pCol
            pb.BorderSizePixel = 0
            pb.Text = ""
            pb.AutoButtonColor = false
            pb.ZIndex = 132
            AddCorner(pb, 5)
            AddStroke(pb, THEME.BorderBright)
            pb.MouseButton1Click:Connect(function()
                h, s, v = Color3.toHSV(pCol)
                sync(true)
            end)
        end

        local dragMode = nil
        local function handleDrag(pos)
            if dragMode == "sv" then
                s = math.clamp((pos.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1), 0, 1)
                v = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y) / math.max(sv.AbsoluteSize.Y, 1), 0, 1)
                sync(true)
            elseif dragMode == "hue" then
                h = math.clamp((pos.X - hue.AbsolutePosition.X) / math.max(hue.AbsoluteSize.X, 1), 0, 1)
                sync(true)
            end
        end

        sv.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragMode = "sv"
                handleDrag(input.Position)
            end
        end)
        hue.InputBegan:Connect(function(input)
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
            end
        end)

        hexBox.FocusLost:Connect(function()
            local parsed = HexToColor3(hexBox.Text)
            if parsed then
                h, s, v = Color3.toHSV(parsed)
                sync(true)
            else
                sync(false)
            end
        end)

        local function closePicker()
            pcall(function() cMove:Disconnect() end)
            pcall(function() cEnd:Disconnect() end)
            dim:Destroy()
            if pickerClose == closePicker then pickerClose = nil end
        end
        pickerClose = closePicker
        applyBtn.MouseButton1Click:Connect(closePicker)
        dim.MouseButton1Click:Connect(closePicker)

        sync(false)
        if type(includeAlpha) == "boolean" then
            -- Alpha is ignored by YanzHub's color picker; kept for API compatibility.
        end
        return { SetValue = function(c) h, s, v = Color3.toHSV(c or color); sync(false) end }
    end

    local Widgets = {}
    local Adapter = { UI = overlayHost, IsYanzHubNative = true, OpenPicker = OpenPicker }

    function Widgets.AddItem(container, title, description)
        local hasDesc = description and description ~= ""
        return MakeRow(container, title, description, hasDesc and 60 or 46)
    end

    function Widgets.AddToggle(container, title, description, default, callback)
        local hasDesc = description and description ~= ""
        local row = MakeRow(container, title, description, hasDesc and 60 or 46)
        local wrap = MakeWrapper(row)
        local state = default == true
        local track = Instance.new("TextButton")
        track.Parent = wrap
        track.AnchorPoint = Vector2.new(1, 0.5)
        track.Position = UDim2.new(1, -14, 0.5, 0)
        track.Size = UDim2.new(0, 44, 0, 24)
        track.AutoButtonColor = false
        track.Text = ""
        StyleControl(track, 12)
        local stroke = track:FindFirstChildOfClass("UIStroke")
        local knob = Instance.new("Frame")
        knob.Parent = track
        knob.AnchorPoint = Vector2.new(0, 0.5)
        knob.Size = UDim2.fromOffset(18, 18)
        knob.BorderSizePixel = 0
        knob.ZIndex = 11
        AddCorner(knob, 12)

        local function apply(v, animated)
            state = v == true
            local info = animated and TWEEN_TOGGLE or TweenInfo.new(0)
            TweenService:Create(track, info, {
                BackgroundColor3 = state and THEME.Accent or THEME.Elevated
            }):Play()
            if stroke then
                TweenService:Create(stroke, info, {
                    Color = state and THEME.Accent or THEME.BorderBright
                }):Play()
            end
            TweenService:Create(knob, info, {
                Position = state and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                BackgroundColor3 = state and THEME.AccentInverse or THEME.TextSecondary
            }):Play()
        end
        track.MouseButton1Click:Connect(function()
            apply(not state, true)
            if type(callback) == "function" then task.spawn(callback, state) end
        end)
        apply(state, false)
        return { SetState = function(v) apply(v, true) end, Button = track, Item = row }
    end

    function Widgets.AddDropdown(container, title, options, default, callback)
        local row = MakeRow(container, title, nil, 62)
        local wrap = MakeWrapper(row)
        local selected = default or (options and options[1])
        local list = nil
        local listOpen = false

        local selector = Instance.new("TextButton")
        selector.Parent = wrap
        selector.AnchorPoint = Vector2.new(1, 0.5)
        selector.Position = UDim2.new(1, -14, 0.5, 0)
        selector.Size = UDim2.new(0, 158, 0, 30)
        selector.AutoButtonColor = false
        selector.Font = Enum.Font.GothamMedium
        selector.TextColor3 = THEME.TextPrimary
        selector.TextSize = 11
        selector.TextTruncate = Enum.TextTruncate.AtEnd
        StyleControl(selector, 7)

        local function CloseList()
            listOpen = false
            if list then list:Destroy() list = nil end
        end
        table.insert(activeDropdowns, CloseList)

        local function RebuildList()
            if not list then return end
            for _, child in ipairs(list:GetChildren()) do
                if child:IsA("GuiObject") then child:Destroy() end
            end
            local opts = options or {}
            for idx, opt in ipairs(opts) do
                local ob = Instance.new("TextButton")
                ob.Parent = list
                ob.LayoutOrder = idx
                ob.Size = UDim2.new(1, 0, 0, 28)
                ob.BackgroundColor3 = (tostring(opt) == tostring(selected)) and THEME.CardHover or THEME.Elevated
                ob.BorderSizePixel = 0
                ob.AutoButtonColor = false
                ob.Font = Enum.Font.GothamMedium
                ob.Text = tostring(opt)
                ob.TextColor3 = (tostring(opt) == tostring(selected)) and THEME.Accent or THEME.TextPrimary
                ob.TextSize = 11
                ob.TextXAlignment = Enum.TextXAlignment.Left
                ob.ZIndex = 122
                local op = Instance.new("UIPadding")
                op.PaddingLeft = UDim.new(0, 10)
                op.Parent = ob
                ob.MouseButton1Click:Connect(function()
                    selected = opt
                    selector.Text = tostring(selected) .. "  ▼"
                    CloseList()
                    if type(callback) == "function" then task.spawn(callback, selected) end
                end)
            end
            list.Size = UDim2.fromOffset(158, math.min(#opts * 28 + 8, 224))
        end

        local function OpenList()
            CloseAllDropdowns()
            listOpen = true
            list = Instance.new("ScrollingFrame")
            list.Name = "EmotesDropdownList"
            list.Parent = overlayHost
            list.BackgroundColor3 = THEME.Sidebar
            list.BorderSizePixel = 0
            list.ScrollBarThickness = 3
            list.ScrollBarImageColor3 = THEME.BorderBright
            list.CanvasSize = UDim2.new(0, 0, 0, 0)
            list.AutomaticCanvasSize = Enum.AutomaticSize.Y
            list.ZIndex = 121
            AddCorner(list, 8)
            AddStroke(list, THEME.BorderBright)
            local llist = Instance.new("UIListLayout")
            llist.SortOrder = Enum.SortOrder.LayoutOrder
            llist.Padding = UDim.new(0, 1)
            llist.Parent = list
            local abs = selector.AbsolutePosition
            local absSize = selector.AbsoluteSize
            local hostSize = overlayHost.AbsoluteSize
            list.Position = UDim2.fromOffset(
                math.clamp(abs.X + absSize.X - 158, 8, math.max(hostSize.X - 166, 8)),
                math.clamp(abs.Y + absSize.Y + 4, 8, math.max(hostSize.Y - 230, 8))
            )
            RebuildList()
            table.insert(activeDropdowns, CloseList)
        end

        selector.MouseButton1Click:Connect(function()
            if listOpen then CloseList() else OpenList() end
        end)
        selector.Text = tostring(selected or "Select...") .. "  ▼"

        return {
            Button = selector,
            Item = row,
            Refresh = function(newOptions)
                options = newOptions or {}
                if list then RebuildList() end
            end,
            SetValue = function(v)
                selected = v
                selector.Text = tostring(selected or "Select...") .. "  ▼"
            end,
        }
    end

    function Widgets.AddColorPicker(container, title, default, callback)
        local row = MakeRow(container, title, nil, 46)
        local wrap = MakeWrapper(row)
        local color = default or Color3.new(1, 1, 1)
        local swatch = Instance.new("TextButton")
        swatch.Parent = wrap
        swatch.AnchorPoint = Vector2.new(1, 0.5)
        swatch.Position = UDim2.new(1, -14, 0.5, 0)
        swatch.Size = UDim2.new(0, 56, 0, 26)
        swatch.AutoButtonColor = false
        swatch.Text = Color3ToHex(color)
        swatch.Font = Enum.Font.GothamBold
        swatch.TextSize = 10
        swatch.TextColor3 = Color3.new(1, 1, 1)
        StyleControl(swatch, 6)
        swatch:SetAttribute("YanzColorOverride", true)
        swatch.BackgroundColor3 = color
        swatch.MouseButton1Click:Connect(function()
            OpenPicker(color, function(c)
                color = c
                swatch.BackgroundColor3 = c
                swatch.Text = Color3ToHex(c)
                if type(callback) == "function" then task.spawn(callback, c) end
            end)
        end)
        return {
            Button = swatch,
            Item = row,
            SetValue = function(c)
                color = c or color
                swatch.BackgroundColor3 = color
                swatch.Text = Color3ToHex(color)
            end,
        }
    end

    function Widgets.AddInput(container, title, placeholder, default, callback)
        local row = MakeRow(container, title, nil, 62)
        local wrap = MakeWrapper(row)
        local box = Instance.new("TextBox")
        box.Parent = wrap
        box.AnchorPoint = Vector2.new(1, 0.5)
        box.Position = UDim2.new(1, -14, 0.5, 0)
        box.Size = UDim2.new(0, 168, 0, 30)
        box.BackgroundColor3 = THEME.Elevated
        box.BorderSizePixel = 0
        box.Font = Enum.Font.GothamMedium
        box.PlaceholderText = placeholder or "Type here..."
        box.PlaceholderColor3 = THEME.TextMuted
        box.Text = tostring(default or "")
        box.TextColor3 = THEME.TextPrimary
        box.TextSize = 11
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.ClearTextOnFocus = false
        box.ZIndex = 10
        AddCorner(box, 7)
        AddStroke(box, THEME.Border)
        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, 9)
        padding.PaddingRight = UDim.new(0, 9)
        padding.Parent = box
        box.FocusLost:Connect(function()
            if type(callback) == "function" then task.spawn(callback, box.Text) end
        end)
        return {
            Item = row,
            Box = box,
            SetValue = function(v) box.Text = tostring(v or "") end,
        }
    end

    function Widgets.AddTextArea(container, title, placeholder, default, callback)
        local row = MakeRow(container, title, nil, 108)
        local box = Instance.new("TextBox")
        box.Parent = row
        box.Position = UDim2.new(0, 12, 0, 30)
        box.Size = UDim2.new(1, -24, 0, 66)
        box.BackgroundColor3 = THEME.Elevated
        box.BorderSizePixel = 0
        box.Font = Enum.Font.Gotham
        box.PlaceholderText = placeholder or "..."
        box.PlaceholderColor3 = THEME.TextMuted
        box.Text = tostring(default or "")
        box.TextColor3 = THEME.TextPrimary
        box.TextSize = 11
        box.TextWrapped = true
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.TextYAlignment = Enum.TextYAlignment.Top
        box.ClearTextOnFocus = false
        box.ZIndex = 10
        AddCorner(box, 7)
        AddStroke(box, THEME.Border)
        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 6)
        pad.PaddingLeft = UDim.new(0, 8)
        pad.PaddingRight = UDim.new(0, 8)
        pad.Parent = box
        box.FocusLost:Connect(function()
            if type(callback) == "function" then task.spawn(callback, box.Text) end
        end)
        return { Item = row, Box = box, SetValue = function(v) box.Text = tostring(v or "") end }
    end

    function Widgets.AddButton(container, title, callback)
        local row = MakeRow(container, title, nil, 46)
        local wrap = MakeWrapper(row)
        local btn = Instance.new("TextButton")
        btn.Parent = wrap
        btn.AnchorPoint = Vector2.new(1, 0.5)
        btn.Position = UDim2.new(1, -14, 0.5, 0)
        btn.Size = UDim2.new(0, 96, 0, 28)
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = THEME.Accent
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.Text = "OPEN"
        btn.TextColor3 = THEME.AccentInverse
        btn.TextSize = 10
        btn.ZIndex = 10
        AddCorner(btn, 7)
        btn.MouseButton1Click:Connect(function()
            if type(callback) == "function" then task.spawn(callback) end
        end)
        return { Item = row, Button = btn }
    end

    function Widgets.AddSection(container, title)
        local wrap = Instance.new("Frame")
        wrap.Name = "Section_" .. tostring(title)
        wrap.Parent = container
        wrap.LayoutOrder = NextOrder(container)
        wrap.BackgroundTransparency = 1
        wrap.Size = UDim2.new(0.95, 0, 0, 26)
        wrap.ZIndex = 8
        local lbl = Instance.new("TextLabel")
        lbl.Parent = wrap
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 2, 0, 6)
        lbl.Size = UDim2.new(1, -4, 0, 16)
        lbl.Font = Enum.Font.GothamBold
        lbl.Text = string.upper(tostring(title))
        lbl.TextColor3 = THEME.TextMuted
        lbl.TextSize = 10
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 9
        local line = Instance.new("Frame")
        line.Parent = wrap
        line.BackgroundColor3 = THEME.Border
        line.BorderSizePixel = 0
        line.Position = UDim2.new(0, 0, 1, -1)
        line.Size = UDim2.new(1, 0, 0, 1)
        line.ZIndex = 9
        return wrap
    end

    function Widgets.AddIconButton(container, imageId, callback)
        local holder = Instance.new("TextButton")
        holder.Parent = container
        holder.BackgroundColor3 = THEME.Card
        holder.BackgroundTransparency = 1
        holder.BorderSizePixel = 0
        holder.Size = UDim2.fromOffset(38, 38)
        holder.Text = ""
        holder.AutoButtonColor = false
        holder.ZIndex = 9
        AddCorner(holder, 9)
        local icon = Instance.new("ImageLabel")
        icon.Parent = holder
        icon.BackgroundTransparency = 1
        icon.AnchorPoint = Vector2.new(0.5, 0.5)
        icon.Position = UDim2.fromScale(0.5, 0.5)
        icon.Size = UDim2.fromOffset(22, 22)
        icon.Image = "rbxassetid://" .. tostring(imageId):gsub("rbxassetid://", "")
        icon.ImageColor3 = THEME.TextSecondary
        icon.ScaleType = Enum.ScaleType.Fit
        icon.Active = false
        icon.ZIndex = 10
        holder.MouseEnter:Connect(function()
            TweenService:Create(holder, TWEEN_FAST, { BackgroundTransparency = 0, BackgroundColor3 = THEME.Accent }):Play()
            TweenService:Create(icon, TWEEN_FAST, { ImageColor3 = THEME.AccentInverse }):Play()
        end)
        holder.MouseLeave:Connect(function()
            TweenService:Create(holder, TWEEN_FAST, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(icon, TWEEN_FAST, { ImageColor3 = THEME.TextSecondary }):Play()
        end)
        holder.MouseButton1Click:Connect(function()
            if type(callback) == "function" then task.spawn(callback) end
        end)
        return holder
    end

    function Widgets.AddFolder(container, title)
        local folder = Instance.new("Frame")
        folder.Name = tostring(title) .. "_Folder"
        folder.Parent = container
        folder.LayoutOrder = NextOrder(container)
        folder.BackgroundTransparency = 1
        folder.Size = UDim2.new(0.95, 0, 0, 35)
        folder.AutomaticSize = Enum.AutomaticSize.Y
        folder.ZIndex = 8
        local fl = Instance.new("UIListLayout")
        fl.SortOrder = Enum.SortOrder.LayoutOrder
        fl.Padding = UDim.new(0, 0)
        fl.Parent = folder

        local toggle = Instance.new("TextButton")
        toggle.Parent = folder
        toggle.LayoutOrder = 0
        toggle.BackgroundColor3 = THEME.Card
        toggle.BorderSizePixel = 0
        toggle.Size = UDim2.new(1, 0, 0, 35)
        toggle.Font = Enum.Font.GothamBold
        toggle.Text = "  ▶  " .. tostring(title)
        toggle.TextColor3 = THEME.TextPrimary
        toggle.TextSize = 12
        toggle.TextXAlignment = Enum.TextXAlignment.Left
        toggle.ZIndex = 9
        AddCorner(toggle, 9)
        AddStroke(toggle, THEME.Border)

        local inner = Instance.new("Frame")
        inner.Parent = folder
        inner.LayoutOrder = 1
        inner.BackgroundTransparency = 1
        inner.Size = UDim2.new(1, 0, 0, 0)
        inner.AutomaticSize = Enum.AutomaticSize.Y
        inner.Visible = false
        inner.ClipsDescendants = true
        inner.ZIndex = 8
        local il = Instance.new("UIListLayout")
        il.SortOrder = Enum.SortOrder.LayoutOrder
        il.Padding = UDim.new(0, 8)
        il.HorizontalAlignment = Enum.HorizontalAlignment.Center
        il.Parent = inner
        local ip = Instance.new("UIPadding")
        ip.PaddingTop = UDim.new(0, 8)
        ip.Parent = inner

        local open = false
        toggle.MouseButton1Click:Connect(function()
            open = not open
            toggle.Text = (open and "  ▼  " or "  ▶  ") .. tostring(title)
            inner.Visible = open
        end)
        return inner
    end

    function Widgets.AddInputWithColor(container, title, placeholder, defaultText, defaultColor, callback)
        local row = MakeRow(container, title, nil, 62)
        local wrap = MakeWrapper(row)
        local text = tostring(defaultText or "")
        local color = defaultColor or Color3.new(1, 1, 1)

        local box = Instance.new("TextBox")
        box.Parent = wrap
        box.AnchorPoint = Vector2.new(1, 0.5)
        box.Position = UDim2.new(1, -104, 0.5, 0)
        box.Size = UDim2.new(0, 116, 0, 28)
        box.BackgroundColor3 = THEME.Elevated
        box.BorderSizePixel = 0
        box.Font = Enum.Font.GothamMedium
        box.PlaceholderText = placeholder or "Asset ID..."
        box.PlaceholderColor3 = THEME.TextMuted
        box.Text = text
        box.TextColor3 = THEME.TextPrimary
        box.TextSize = 11
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.ClearTextOnFocus = false
        box.ZIndex = 10
        AddCorner(box, 6)
        AddStroke(box, THEME.Border)
        local bp = Instance.new("UIPadding")
        bp.PaddingLeft = UDim.new(0, 7)
        bp.Parent = box

        local swatch = Instance.new("TextButton")
        swatch.Parent = wrap
        swatch.AnchorPoint = Vector2.new(1, 0.5)
        swatch.Position = UDim2.new(1, -14, 0.5, 0)
        swatch.Size = UDim2.fromOffset(26, 26)
        swatch.BackgroundColor3 = color
        swatch.BorderSizePixel = 0
        swatch.Text = ""
        swatch.AutoButtonColor = false
        swatch.ZIndex = 10
        AddCorner(swatch, 6)
        AddStroke(swatch, THEME.BorderBright)

        local reset = Instance.new("ImageButton")
        reset.Parent = wrap
        reset.AnchorPoint = Vector2.new(1, 0.5)
        reset.Position = UDim2.new(1, -48, 0.5, 0)
        reset.Size = UDim2.fromOffset(20, 20)
        reset.BackgroundTransparency = 1
        reset.Image = "rbxassetid://127493377027615"
        reset.ScaleType = Enum.ScaleType.Fit
        reset.ZIndex = 10

        local function fire()
            if type(callback) == "function" then task.spawn(callback, text, color) end
        end
        box.FocusLost:Connect(function()
            text = box.Text
            fire()
        end)
        swatch.MouseButton1Click:Connect(function()
            OpenPicker(color, function(c)
                color = c
                swatch.BackgroundColor3 = c
                fire()
            end)
        end)
        reset.MouseButton1Click:Connect(function()
            text = ""
            color = Color3.new(1, 1, 1)
            box.Text = text
            swatch.BackgroundColor3 = color
            fire()
        end)
        return {
            Item = row,
            Button = swatch,
            SetValue = function(t, c)
                text = tostring(t or "")
                color = c or color
                box.Text = text
                swatch.BackgroundColor3 = color
            end,
        }
    end

    Widgets.AddAssetColor = function(container, title, placeholder, defaultText, defaultColor, callback)
        return Widgets.AddInputWithColor(container, title, placeholder, defaultText, defaultColor, callback)
    end

    function Adapter.Create(a, b, c, d)
        local className, properties, children
        if a == Adapter then
            className, properties, children = b, c, d
        else
            className, properties, children = a, b, c
        end
        local obj = Instance.new(className)
        if type(properties) == "table" then
            for k, v in pairs(properties) do
                pcall(function() obj[k] = v end)
            end
        end
        if type(children) == "table" then
            for _, child in pairs(children) do
                if typeof(child) == "Instance" then
                    child.Parent = obj
                end
            end
        end
        return obj
    end

    -- ---------------------------------------------------------
    -- [ NATIVE IN-GUI EMOTES BROWSER ("Browse" sub-tab) ]
    -- Lets users search, filter, favorite, and play emotes/anims
    -- directly inside YanzHub without a separate floating wheel.
    -- ---------------------------------------------------------
    local browseScroll = CreateSubTab("Browse", 0)
    browseScroll.ScrollBarThickness = 3
    ActivateSubTab("Browse")

    local browserState = {
        mode = "All", -- All | Favs | Owned | Anims
        query = "",
        page = 1,
        perPage = 12,
        filtered = {},
        playingId = nil,
    }
    EmotesIntegration.browserState = browserState

    local topControls = Instance.new("Frame")
    topControls.Name = "EmoteBrowserControls"
    topControls.Parent = browseScroll
    topControls.LayoutOrder = 1
    topControls.BackgroundColor3 = THEME.Card
    topControls.BackgroundTransparency = GetCardTransparency(false)
    topControls.BorderSizePixel = 0
    topControls.Size = UDim2.new(0.95, 0, 0, 0)
    topControls.AutomaticSize = Enum.AutomaticSize.Y
    topControls.ZIndex = 8
    topControls:SetAttribute("YanzCard", true)
    AddCorner(topControls, 10)
    AddStroke(topControls, THEME.Border)

    local controlsPad = Instance.new("UIPadding")
    controlsPad.PaddingTop = UDim.new(0, 8)
    controlsPad.PaddingBottom = UDim.new(0, 8)
    controlsPad.PaddingLeft = UDim.new(0, 10)
    controlsPad.PaddingRight = UDim.new(0, 10)
    controlsPad.Parent = topControls

    local controlsLayout = Instance.new("UIListLayout")
    controlsLayout.SortOrder = Enum.SortOrder.LayoutOrder
    controlsLayout.Padding = UDim.new(0, 7)
    controlsLayout.Parent = topControls

    -- Row 1: Search / Asset ID + Play ID
    local searchRow = Instance.new("Frame")
    searchRow.Parent = topControls
    searchRow.LayoutOrder = 1
    searchRow.BackgroundTransparency = 1
    searchRow.Size = UDim2.new(1, 0, 0, 28)
    searchRow.ZIndex = 9

    local searchBox = Instance.new("TextBox")
    searchBox.Name = "EmoteSearchBox"
    searchBox.Parent = searchRow
    searchBox.Position = UDim2.new(0, 0, 0, 0)
    searchBox.Size = UDim2.new(1, -74, 1, 0)
    searchBox.Font = Enum.Font.GothamMedium
    searchBox.PlaceholderText = "Search emote name or enter Asset ID..."
    searchBox.PlaceholderColor3 = THEME.TextMuted
    searchBox.Text = ""
    searchBox.TextColor3 = THEME.TextPrimary
    searchBox.TextSize = 11
    searchBox.TextXAlignment = Enum.TextXAlignment.Left
    searchBox.ClearTextOnFocus = false
    StyleControl(searchBox, 7)
    local sbPad = Instance.new("UIPadding")
    sbPad.PaddingLeft = UDim.new(0, 9)
    sbPad.PaddingRight = UDim.new(0, 9)
    sbPad.Parent = searchBox

    local playIdBtn = Instance.new("TextButton")
    playIdBtn.Parent = searchRow
    playIdBtn.AnchorPoint = Vector2.new(1, 0)
    playIdBtn.Position = UDim2.new(1, 0, 0, 0)
    playIdBtn.Size = UDim2.new(0, 66, 1, 0)
    playIdBtn.BackgroundColor3 = THEME.Accent
    playIdBtn.BorderSizePixel = 0
    playIdBtn.AutoButtonColor = false
    playIdBtn.Font = Enum.Font.GothamBold
    playIdBtn.Text = "PLAY ID"
    playIdBtn.TextColor3 = THEME.AccentInverse
    playIdBtn.TextSize = 10
    playIdBtn.ZIndex = 10
    AddCorner(playIdBtn, 7)

    -- Row 2: Mode pills (All | Favs | Owned | Anims) — auto-wraps 4 → 2 cols
    local modeRow = Instance.new("Frame")
    modeRow.Parent = topControls
    modeRow.LayoutOrder = 2
    modeRow.BackgroundTransparency = 1
    modeRow.Size = UDim2.new(1, 0, 0, 0)
    modeRow.AutomaticSize = Enum.AutomaticSize.Y
    modeRow.ZIndex = 9

    local modeLayout = Instance.new("UIGridLayout")
    modeLayout.CellSize = UDim2.new(0.238, 0, 0, 26)
    modeLayout.CellPadding = UDim2.new(0.016, 0, 0, 6)
    modeLayout.SortOrder = Enum.SortOrder.LayoutOrder
    modeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    modeLayout.Parent = modeRow

    local modeButtons = {}
    local modeDefs = {
        { id = "All", label = "All Emotes" },
        { id = "Favs", label = "★ Favorites" },
        { id = "Owned", label = "Owned" },
        { id = "Anims", label = "Animations" },
    }

    local function StyleModeButtons()
        for id, b in pairs(modeButtons) do
            local active = (browserState.mode == id)
            TweenService:Create(b, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = active and THEME.Accent or THEME.Elevated,
                TextColor3 = active and THEME.AccentInverse or THEME.TextSecondary,
            }):Play()
        end
    end

    -- Row 3: Quick action strip — auto-wraps cleanly so AutoReload is NEVER clipped!
    local actionRow = Instance.new("Frame")
    actionRow.Parent = topControls
    actionRow.LayoutOrder = 3
    actionRow.BackgroundTransparency = 1
    actionRow.BorderSizePixel = 0
    actionRow.Size = UDim2.new(1, 0, 0, 0)
    actionRow.AutomaticSize = Enum.AutomaticSize.Y
    actionRow.ZIndex = 9

    local actionLayout = Instance.new("UIGridLayout")
    actionLayout.CellSize = UDim2.new(0.238, 0, 0, 24)
    actionLayout.CellPadding = UDim2.new(0.016, 0, 0, 5)
    actionLayout.SortOrder = Enum.SortOrder.LayoutOrder
    actionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    actionLayout.Parent = actionRow

    local function BindButtonMicroAnim(btn)
        local scale = Instance.new("UIScale")
        scale.Scale = 1
        scale.Parent = btn
        btn.MouseEnter:Connect(function()
            if not animationsDisabled and btn.Parent then
                TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.035 }):Play()
            end
        end)
        btn.MouseLeave:Connect(function()
            if btn.Parent then
                if animationsDisabled then
                    scale.Scale = 1
                else
                    TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
            end
        end)
        btn.MouseButton1Down:Connect(function()
            if not animationsDisabled and btn.Parent then
                TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.94 }):Play()
            end
        end)
        btn.MouseButton1Up:Connect(function()
            if not animationsDisabled and btn.Parent then
                TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.035 }):Play()
            end
        end)
    end
    BindButtonMicroAnim(playIdBtn)

    local function MakeMiniBtn(label, order)
        local b = Instance.new("TextButton")
        b.Parent = actionRow
        b.LayoutOrder = order
        b.Size = UDim2.new(0, 64, 0, 24)
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamBold
        b.Text = label
        b.TextColor3 = THEME.TextPrimary
        b.TextSize = 10
        b.TextTruncate = Enum.TextTruncate.AtEnd
        StyleControl(b, 6)
        BindButtonMicroAnim(b)
        return b
    end

    local stopBtn = MakeMiniBtn("■ Stop", 1)
    local walkBtn = MakeMiniBtn("Walk: OFF", 2)
    local speedToggleBtn = MakeMiniBtn("Speed: OFF", 3)

    local speedInput = Instance.new("TextBox")
    speedInput.Parent = actionRow
    speedInput.LayoutOrder = 4
    speedInput.Size = UDim2.new(0, 48, 0, 24)
    speedInput.Font = Enum.Font.GothamBold
    speedInput.Text = "1"
    speedInput.PlaceholderText = "Speed 1.0"
    speedInput.PlaceholderColor3 = THEME.TextMuted
    speedInput.TextColor3 = THEME.TextPrimary
    speedInput.TextSize = 10
    speedInput.ClearTextOnFocus = false
    StyleControl(speedInput, 6)

    local randomBtn = MakeMiniBtn("Random", 5)
    local reloadBtn = MakeMiniBtn("Reload", 6)
    local wheelBtn = MakeMiniBtn("Wheel", 7)
    local autoReloadBtn = MakeMiniBtn("AutoReload: OFF", 8)

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "EmoteBrowserStatus"
    statusLabel.Parent = browseScroll
    statusLabel.LayoutOrder = 2
    statusLabel.BackgroundTransparency = 1
    statusLabel.Size = UDim2.new(0.95, 0, 0, 18)
    statusLabel.Font = Enum.Font.GothamMedium
    statusLabel.Text = "Loading emotes catalog..."
    statusLabel.TextColor3 = THEME.TextSecondary
    statusLabel.TextSize = 11
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.ZIndex = 8
    statusLabel:SetAttribute("YanzDesc", true)

    -- Card Grid Container
    local gridFrame = Instance.new("Frame")
    gridFrame.Name = "EmoteBrowserGrid"
    gridFrame.Parent = browseScroll
    gridFrame.LayoutOrder = 3
    gridFrame.BackgroundTransparency = 1
    gridFrame.BorderSizePixel = 0
    gridFrame.Size = UDim2.new(0.95, 0, 0, 0)
    gridFrame.AutomaticSize = Enum.AutomaticSize.Y
    gridFrame.ZIndex = 8

    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0.315, 0, 0, 108)
    gridLayout.CellPadding = UDim2.new(0.025, 0, 0, 8)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    gridLayout.Parent = gridFrame

    -- Responsive auto-layout updater (runs immediately + on every window resize)
    local function ApplyResponsiveLayout()
        local w = panel.AbsoluteSize.X
        if w <= 0 then return end

        -- Compact sub-tab bar padding when window gets narrow
        local compactTabs = (w < 540)
        for _, t in pairs(subTabs) do
            if t.Button and t.Button.Parent then
                t.Button.TextSize = compactTabs and 11 or 12
                local pad = t.Button:FindFirstChildOfClass("UIPadding")
                if pad then
                    local px = compactTabs and 9 or 14
                    pad.PaddingLeft = UDim.new(0, px)
                    pad.PaddingRight = UDim.new(0, px)
                end
            end
        end

        -- Mode pills: 4 cols wide, 2×2 narrow
        if w >= 380 then
            modeLayout.CellSize = UDim2.new(0.238, 0, 0, 26)
            modeLayout.CellPadding = UDim2.new(0.016, 0, 0, 6)
        else
            modeLayout.CellSize = UDim2.new(0.485, 0, 0, 26)
            modeLayout.CellPadding = UDim2.new(0.03, 0, 0, 6)
        end

        -- Quick action buttons: 8 cols on huge, 4 cols (2 neat rows) on normal, 2 cols on tiny
        if w >= 720 then
            actionLayout.CellSize = UDim2.new(0.116, 0, 0, 24)
            actionLayout.CellPadding = UDim2.new(0.01, 0, 0, 5)
        elseif w >= 380 then
            actionLayout.CellSize = UDim2.new(0.238, 0, 0, 24)
            actionLayout.CellPadding = UDim2.new(0.016, 0, 0, 5)
        else
            actionLayout.CellSize = UDim2.new(0.485, 0, 0, 24)
            actionLayout.CellPadding = UDim2.new(0.03, 0, 0, 5)
        end

        -- Emote cards grid: auto 4 / 3 / 2 / 1 columns based on panel width
        local innerW = w * 0.95
        if innerW >= 620 then
            gridLayout.CellSize = UDim2.new(0.235, 0, 0, 110)
            gridLayout.CellPadding = UDim2.new(0.02, 0, 0, 8)
        elseif innerW >= 370 then
            gridLayout.CellSize = UDim2.new(0.315, 0, 0, 108)
            gridLayout.CellPadding = UDim2.new(0.025, 0, 0, 8)
        elseif innerW >= 230 then
            gridLayout.CellSize = UDim2.new(0.48, 0, 0, 106)
            gridLayout.CellPadding = UDim2.new(0.04, 0, 0, 8)
        else
            gridLayout.CellSize = UDim2.new(1, 0, 0, 104)
            gridLayout.CellPadding = UDim2.new(0, 0, 0, 8)
        end
    end

    panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(ApplyResponsiveLayout)
    task.defer(ApplyResponsiveLayout)

    -- Pagination Bar
    local pageBar = Instance.new("Frame")
    pageBar.Name = "EmoteBrowserPageBar"
    pageBar.Parent = browseScroll
    pageBar.LayoutOrder = 4
    pageBar.BackgroundColor3 = THEME.Card
    pageBar.BackgroundTransparency = GetCardTransparency(false)
    pageBar.BorderSizePixel = 0
    pageBar.Size = UDim2.new(0.95, 0, 0, 36)
    pageBar.ZIndex = 8
    pageBar:SetAttribute("YanzCard", true)
    AddCorner(pageBar, 9)
    AddStroke(pageBar, THEME.Border)

    local prevBtn = Instance.new("TextButton")
    prevBtn.Parent = pageBar
    prevBtn.AnchorPoint = Vector2.new(0, 0.5)
    prevBtn.Position = UDim2.new(0, 8, 0.5, 0)
    prevBtn.Size = UDim2.new(0, 62, 0, 24)
    prevBtn.AutoButtonColor = false
    prevBtn.Font = Enum.Font.GothamBold
    prevBtn.Text = "◀ Prev"
    prevBtn.TextColor3 = THEME.TextPrimary
    prevBtn.TextSize = 10
    StyleControl(prevBtn, 6)

    local pageInfo = Instance.new("TextLabel")
    pageInfo.Parent = pageBar
    pageInfo.AnchorPoint = Vector2.new(0.5, 0.5)
    pageInfo.Position = UDim2.fromScale(0.5, 0.5)
    pageInfo.Size = UDim2.new(1, -150, 1, 0)
    pageInfo.BackgroundTransparency = 1
    pageInfo.Font = Enum.Font.GothamBold
    pageInfo.Text = "Page 1 / 1"
    pageInfo.TextColor3 = THEME.TextPrimary
    pageInfo.TextSize = 11
    pageInfo.ZIndex = 9
    pageInfo:SetAttribute("YanzTitle", true)

    local nextBtn = Instance.new("TextButton")
    nextBtn.Parent = pageBar
    nextBtn.AnchorPoint = Vector2.new(1, 0.5)
    nextBtn.Position = UDim2.new(1, -8, 0.5, 0)
    nextBtn.Size = UDim2.new(0, 62, 0, 24)
    nextBtn.AutoButtonColor = false
    nextBtn.Font = Enum.Font.GothamBold
    nextBtn.Text = "Next ▶"
    nextBtn.TextColor3 = THEME.TextPrimary
    nextBtn.TextSize = 10
    StyleControl(nextBtn, 6)

    local function SyncQuickToggles()
        local sys = EmotesIntegration.system
        if not sys then return end
        local walkOn = sys.GetWalk and sys.GetWalk() or false
        local speedOn = sys.GetSpeedEnabled and sys.GetSpeedEnabled() or false
        local speedVal = sys.GetSpeed and sys.GetSpeed() or 1
        walkBtn.Text = walkOn and "Walk: ON" or "Walk: OFF"
        walkBtn.BackgroundColor3 = walkOn and THEME.Accent or THEME.Elevated
        walkBtn.TextColor3 = walkOn and THEME.AccentInverse or THEME.TextPrimary
        speedToggleBtn.Text = speedOn and "Speed: ON" or "Speed: OFF"
        speedToggleBtn.BackgroundColor3 = speedOn and THEME.Accent or THEME.Elevated
        speedToggleBtn.TextColor3 = speedOn and THEME.AccentInverse or THEME.TextPrimary
        local autoReloadOn = sys.GetAutoReload and sys.GetAutoReload() or false
        autoReloadBtn.Text = autoReloadOn and "AutoReload: ON" or "AutoReload: OFF"
        autoReloadBtn.BackgroundColor3 = autoReloadOn and THEME.Accent or THEME.Elevated
        autoReloadBtn.TextColor3 = autoReloadOn and THEME.AccentInverse or THEME.TextPrimary
        if not speedInput:IsFocused() then
            speedInput.Text = tostring(speedVal)
        end
    end

    local function GetSourceList()
        local sys = EmotesIntegration.system
        if not sys then return {} end
        if browserState.mode == "Favs" then
            local merged = {}
            for _, e in ipairs(sys.GetFavoriteEmotes and sys.GetFavoriteEmotes() or {}) do
                table.insert(merged, { id = e.id, name = e.name, isAnim = false, raw = e })
            end
            for _, a in ipairs(sys.GetFavoriteAnimations and sys.GetFavoriteAnimations() or {}) do
                table.insert(merged, { id = a.id, name = a.name, isAnim = true, raw = a })
            end
            return merged
        elseif browserState.mode == "Owned" then
            local list = {}
            for _, e in ipairs(sys.GetOwnedEmotes and sys.GetOwnedEmotes() or {}) do
                table.insert(list, { id = e.id, name = e.name, isAnim = false, raw = e })
            end
            return list
        elseif browserState.mode == "Anims" then
            local list = {}
            for _, a in ipairs(sys.GetAnimations and sys.GetAnimations() or {}) do
                table.insert(list, { id = a.id, name = a.name, isAnim = true, raw = a })
            end
            return list
        else
            local list = {}
            for _, e in ipairs(sys.GetEmotes and sys.GetEmotes() or {}) do
                table.insert(list, { id = e.id, name = e.name, isAnim = false, raw = e })
            end
            return list
        end
    end

    local function RenderBrowserPage()
        for _, child in ipairs(gridFrame:GetChildren()) do
            if child:IsA("GuiObject") then child:Destroy() end
        end

        local sys = EmotesIntegration.system
        if not sys then
            statusLabel.Text = EmotesIntegration.loading and "Loading emotes catalog..." or "Waiting for Emotes module..."
            pageInfo.Text = "Page 0 / 0"
            return
        end

        SyncQuickToggles()
        local source = GetSourceList()
        local q = string.lower(tostring(browserState.query or ""):gsub("^%s+", ""):gsub("%s+$", ""))
        local filtered = {}
        if q == "" then
            filtered = source
        else
            for _, item in ipairs(source) do
                local n = string.lower(tostring(item.name or ""))
                local idStr = tostring(item.id or "")
                if string.find(n, q, 1, true) or string.find(idStr, q, 1, true) then
                    table.insert(filtered, item)
                end
            end
        end
        browserState.filtered = filtered

        local total = #filtered
        local totalPages = math.max(1, math.ceil(total / browserState.perPage))
        browserState.page = math.clamp(browserState.page, 1, totalPages)
        local startIdx = (browserState.page - 1) * browserState.perPage + 1
        local endIdx = math.min(total, startIdx + browserState.perPage - 1)

        if total == 0 then
            if browserState.mode == "Anims" and sys.IsLoadingAnimations and sys.IsLoadingAnimations() then
                statusLabel.Text = "Loading animations catalog..."
            elseif browserState.mode == "All" and sys.IsLoadingEmotes and sys.IsLoadingEmotes() then
                statusLabel.Text = "Loading emotes catalog..."
            else
                statusLabel.Text = (browserState.mode == "Favs") and "No favorites yet. Click ★ on any emote to save it."
                    or (q ~= "" and ("No matches for \"" .. q .. "\".") or "Catalog empty — click Reload.")
            end
        else
            statusLabel.Text = string.format("Showing %d–%d of %d %s", startIdx, endIdx, total, browserState.mode == "Anims" and "animations" or "items")
        end
        pageInfo.Text = string.format("Page %d / %d", browserState.page, totalPages)

        for i = startIdx, endIdx do
            local item = filtered[i]
            if item then
                local idStr = tostring(item.id or "")
                local displayName = tostring(item.name or ("Item " .. idStr)):gsub("%s*%-%s*⭐$", "")
                local isFav = item.isAnim
                    and (sys.IsFavoriteAnimation and sys.IsFavoriteAnimation(item.raw))
                    or (sys.IsFavoriteEmote and sys.IsFavoriteEmote(item.id))
                local isPlaying = (browserState.playingId ~= nil and tostring(browserState.playingId) == idStr)

                local card = Instance.new("TextButton")
                card.Name = "EmoteCard_" .. idStr
                card.Parent = gridFrame
                card.LayoutOrder = i - startIdx + 1
                card.BackgroundColor3 = isPlaying and THEME.CardHover or THEME.Card
                card.BackgroundTransparency = GetCardTransparency(isPlaying)
                card.BorderSizePixel = 0
                card.AutoButtonColor = false
                card.Text = ""
                card.ClipsDescendants = true
                card.ZIndex = 9
                card:SetAttribute("YanzCard", true)
                AddCorner(card, 9)
                local cardStroke = AddStroke(card, isPlaying and THEME.Accent or THEME.Border)

                local thumbUrl = ""
                if sys.GetThumbnail then
                    thumbUrl = tostring(sys.GetThumbnail(item.raw, item.isAnim) or "")
                end
                if thumbUrl == "" and tonumber(item.id) and tonumber(item.id) > 0 then
                    thumbUrl = item.isAnim
                        and ("rbxthumb://type=BundleThumbnail&id=" .. idStr .. "&w=150&h=150")
                        or ("rbxthumb://type=Asset&id=" .. idStr .. "&w=150&h=150")
                end

                local thumb = Instance.new("ImageLabel")
                thumb.Parent = card
                thumb.BackgroundColor3 = THEME.Elevated
                thumb.BackgroundTransparency = 0.25
                thumb.BorderSizePixel = 0
                thumb.Position = UDim2.new(0, 6, 0, 6)
                thumb.Size = UDim2.new(1, -12, 0, 58)
                thumb.ScaleType = Enum.ScaleType.Fit
                thumb.Image = thumbUrl
                thumb.ZIndex = 10
                AddCorner(thumb, 7)

                local favBtn = Instance.new("TextButton")
                favBtn.Parent = card
                favBtn.AnchorPoint = Vector2.new(1, 0)
                favBtn.Position = UDim2.new(1, -8, 0, 8)
                favBtn.Size = UDim2.fromOffset(22, 22)
                favBtn.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
                favBtn.BackgroundTransparency = 0.25
                favBtn.BorderSizePixel = 0
                favBtn.Font = Enum.Font.GothamBold
                favBtn.Text = isFav and "★" or "☆"
                favBtn.TextColor3 = isFav and Color3.fromRGB(255, 205, 65) or THEME.TextSecondary
                favBtn.TextSize = 13
                favBtn.ZIndex = 12
                AddCorner(favBtn, 11)

                local nameLbl = Instance.new("TextLabel")
                nameLbl.Parent = card
                nameLbl.BackgroundTransparency = 1
                nameLbl.Position = UDim2.new(0, 7, 0, 68)
                nameLbl.Size = UDim2.new(1, -14, 0, 18)
                nameLbl.Font = Enum.Font.GothamMedium
                nameLbl.Text = displayName
                nameLbl.TextColor3 = isPlaying and THEME.Accent or THEME.TextPrimary
                nameLbl.TextSize = 10
                nameLbl.TextXAlignment = Enum.TextXAlignment.Left
                nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
                nameLbl.ZIndex = 10
                nameLbl:SetAttribute("YanzTitle", true)

                local metaLbl = Instance.new("TextLabel")
                metaLbl.Parent = card
                metaLbl.BackgroundTransparency = 1
                metaLbl.Position = UDim2.new(0, 7, 0, 86)
                metaLbl.Size = UDim2.new(1, -14, 0, 14)
                metaLbl.Font = Enum.Font.Gotham
                metaLbl.Text = (item.isAnim and "ANIM • " or "ID ") .. idStr
                metaLbl.TextColor3 = THEME.TextMuted
                metaLbl.TextSize = 9
                metaLbl.TextXAlignment = Enum.TextXAlignment.Left
                metaLbl.TextTruncate = Enum.TextTruncate.AtEnd
                metaLbl.ZIndex = 10

                local cardScale = Instance.new("UIScale")
                cardScale.Scale = animationsDisabled and 1 or 0.88
                cardScale.Parent = card
                if not animationsDisabled then
                    local staggerDelay = math.min((i - startIdx) * 0.018, 0.18)
                    task.delay(staggerDelay, function()
                        if card and card.Parent and cardScale and cardScale.Parent then
                            TweenService:Create(cardScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                                Scale = 1
                            }):Play()
                        end
                    end)
                end

                local favScale = Instance.new("UIScale")
                favScale.Scale = 1
                favScale.Parent = favBtn

                card.MouseEnter:Connect(function()
                    if not animationsDisabled and card.Parent and cardScale.Parent then
                        TweenService:Create(cardScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.035 }):Play()
                    end
                    if tostring(browserState.playingId) ~= idStr then
                        TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = THEME.CardHover }):Play()
                        TweenService:Create(cardStroke, TWEEN_FAST, { Color = THEME.BorderBright }):Play()
                    end
                end)
                card.MouseLeave:Connect(function()
                    if card.Parent and cardScale.Parent then
                        if animationsDisabled then
                            cardScale.Scale = 1
                        else
                            TweenService:Create(cardScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                        end
                    end
                    local activeNow = tostring(browserState.playingId) == idStr
                    TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = activeNow and THEME.CardHover or THEME.Card }):Play()
                    TweenService:Create(cardStroke, TWEEN_FAST, { Color = activeNow and THEME.Accent or THEME.Border }):Play()
                end)
                card.MouseButton1Down:Connect(function()
                    if not animationsDisabled and card.Parent and cardScale.Parent then
                        TweenService:Create(cardScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.94 }):Play()
                    end
                end)

                card.MouseButton1Click:Connect(function()
                    if item.isAnim then
                        if sys.PlayAnimation then
                            local ok, err = sys.PlayAnimation(item.raw)
                            if ok then
                                browserState.playingId = item.id
                                ShowNotification("Applied animation: " .. displayName, "Emotes", THEME.Success, "emotes")
                            else
                                ShowNotification(tostring(err or ("Failed to apply animation: " .. displayName)), "Emotes", THEME.Danger, "warning")
                            end
                        end
                    else
                        if sys.PlayEmote then
                            local ok, err = sys.PlayEmote(item.id, displayName)
                            if ok then
                                browserState.playingId = item.id
                                ShowNotification("Playing: " .. displayName, "Emotes", THEME.Success, "emotes")
                            else
                                ShowNotification(tostring(err or "Could not play emote"), "Emotes", THEME.Danger, "warning")
                            end
                        end
                    end
                    RenderBrowserPage()
                end)

                favBtn.MouseButton1Click:Connect(function()
                    if not animationsDisabled and favScale and favScale.Parent then
                        favScale.Scale = 1.32
                        TweenService:Create(favScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                    end
                    if item.isAnim then
                        if sys.ToggleFavoriteAnimation then sys.ToggleFavoriteAnimation(item.raw) end
                    else
                        if sys.ToggleFavoriteEmote then sys.ToggleFavoriteEmote(item.id, displayName) end
                    end
                    RenderBrowserPage()
                end)
            end
        end
    end

    BindButtonMicroAnim(prevBtn)
    BindButtonMicroAnim(nextBtn)

    for idx, def in ipairs(modeDefs) do
        local mb = Instance.new("TextButton")
        mb.Parent = modeRow
        mb.LayoutOrder = idx
        mb.Size = UDim2.new(0.238, 0, 0, 26)
        mb.BackgroundColor3 = (def.id == browserState.mode) and THEME.Accent or THEME.Elevated
        mb.BorderSizePixel = 0
        mb.AutoButtonColor = false
        mb.Font = Enum.Font.GothamBold
        mb.Text = def.label
        mb.TextColor3 = (def.id == browserState.mode) and THEME.AccentInverse or THEME.TextSecondary
        mb.TextSize = 10
        mb.TextTruncate = Enum.TextTruncate.AtEnd
        mb.ZIndex = 10
        AddCorner(mb, 6)
        AddStroke(mb, THEME.Border)
        BindButtonMicroAnim(mb)
        modeButtons[def.id] = mb
        mb.MouseButton1Click:Connect(function()
            browserState.mode = def.id
            browserState.page = 1
            StyleModeButtons()
            RenderBrowserPage()
        end)
    end

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        browserState.query = searchBox.Text
        browserState.page = 1
        RenderBrowserPage()
    end)

    playIdBtn.MouseButton1Click:Connect(function()
        local idNum = tonumber(searchBox.Text:match("%d+"))
        local sys = EmotesIntegration.system
        if not idNum then
            ShowNotification("Enter a valid numeric Asset ID first.", "Emotes", THEME.Warning or THEME.Accent, "emotes")
            return
        end
        if sys and sys.PlayEmote then
            local ok, err = sys.PlayEmote(idNum, "Emote " .. tostring(idNum))
            if ok then
                browserState.playingId = idNum
                ShowNotification("Playing ID: " .. tostring(idNum), "Emotes", THEME.Success, "emotes")
                RenderBrowserPage()
            else
                ShowNotification(tostring(err or "Could not play ID"), "Emotes", THEME.Danger, "warning")
            end
        end
    end)

    stopBtn.MouseButton1Click:Connect(function()
        local sys = EmotesIntegration.system
        if sys and sys.StopEmote then sys.StopEmote() end
        browserState.playingId = nil
        RenderBrowserPage()
    end)

    walkBtn.MouseButton1Click:Connect(function()
        local sys = EmotesIntegration.system
        if sys and sys.SetWalk and sys.GetWalk then
            sys.SetWalk(not sys.GetWalk())
            SyncQuickToggles()
        end
    end)

    speedToggleBtn.MouseButton1Click:Connect(function()
        local sys = EmotesIntegration.system
        if sys and sys.SetSpeedEnabled and sys.GetSpeedEnabled then
            sys.SetSpeedEnabled(not sys.GetSpeedEnabled())
            SyncQuickToggles()
        end
    end)

    speedInput.FocusLost:Connect(function()
        local sys = EmotesIntegration.system
        local val = tonumber(speedInput.Text)
        if val and val > 0 and sys and sys.SetSpeed then
            sys.SetSpeed(val)
            if sys.SetSpeedEnabled and not sys.GetSpeedEnabled() then
                sys.SetSpeedEnabled(true)
            end
        end
        SyncQuickToggles()
    end)

    randomBtn.MouseButton1Click:Connect(function()
        local sys = EmotesIntegration.system
        if sys and sys.PlayRandom then
            local ok = sys.PlayRandom()
            if ok then
                browserState.playingId = sys.State and sys.State.lastPlayedEmoteId or nil
                ShowNotification("Playing random emote!", "Emotes", THEME.Success, "emotes")
                RenderBrowserPage()
            end
        end
    end)

    reloadBtn.MouseButton1Click:Connect(function()
        local sys = EmotesIntegration.system
        if sys and sys.ReloadCatalog then
            statusLabel.Text = "Reloading emotes catalog..."
            sys.ReloadCatalog()
        end
    end)

    wheelBtn.MouseButton1Click:Connect(function()
        local sys = EmotesIntegration.system
        if sys and sys.ToggleWheelOverlay then
            sys.ToggleWheelOverlay()
        end
    end)

    autoReloadBtn.MouseButton1Click:Connect(function()
        local sys = EmotesIntegration.system
        if sys and sys.ToggleAutoReload then
            sys.ToggleAutoReload()
            SyncQuickToggles()
        elseif sys and sys.SetAutoReload and sys.GetAutoReload then
            local nextVal = not sys.GetAutoReload()
            sys.SetAutoReload(nextVal)
            SyncQuickToggles()
            ShowNotification("Auto Reload Animation " .. (nextVal and "ON" or "OFF"), "Emotes", nextVal and THEME.Success or THEME.TextSecondary, "emotes")
        end
    end)

    prevBtn.MouseButton1Click:Connect(function()
        if browserState.page > 1 then
            browserState.page = browserState.page - 1
            RenderBrowserPage()
        end
    end)

    nextBtn.MouseButton1Click:Connect(function()
        local totalPages = math.max(1, math.ceil(#browserState.filtered / browserState.perPage))
        if browserState.page < totalPages then
            browserState.page = browserState.page + 1
            RenderBrowserPage()
        end
    end)

    EmotesIntegration.RefreshBrowser = function()
        ApplyResponsiveLayout()
        StyleModeButtons()
        RenderBrowserPage()
    end
    EmotesIntegration.SetBrowserQuery = function(q)
        if searchBox.Text ~= tostring(q or "") then
            searchBox.Text = tostring(q or "")
        end
    end

    Adapter.CreateTab = CreateSubTab
    Adapter.AddToggle = function(...) return Widgets.AddToggle(...) end
    Adapter.AddDropdown = function(...) return Widgets.AddDropdown(...) end
    Adapter.AddColorPicker = function(...) return Widgets.AddColorPicker(...) end
    Adapter.AddButton = function(...) return Widgets.AddButton(...) end
    Adapter.AddInput = function(...) return Widgets.AddInput(...) end
    Adapter.AddTextArea = function(...) return Widgets.AddTextArea(...) end
    Adapter.AddSection = function(...) return Widgets.AddSection(...) end
    Adapter.AddIconButton = function(...) return Widgets.AddIconButton(...) end
    Adapter.AddFolder = function(...) return Widgets.AddFolder(...) end
    Adapter.AddItem = function(...) return Widgets.AddItem(...) end
    Adapter.AddInputWithColor = function(...) return Widgets.AddInputWithColor(...) end
    Adapter.AddAssetColor = function(...) return Widgets.AddAssetColor(...) end

    EmotesIntegration.adapter = Adapter
    return Adapter
end

function EmotesIntegration.SetVisible(visible)
    local show = visible == true
    if EmotesIntegration.panel then
        EmotesIntegration.panel.Visible = show
    end
    if EmotesIntegration.overlayHost then
        EmotesIntegration.overlayHost.Visible = show
    end
    if show and EmotesIntegration.RefreshBrowser then
        task.defer(EmotesIntegration.RefreshBrowser)
    end
    if not show and EmotesIntegration.overlayHost then
        local list = EmotesIntegration.overlayHost:FindFirstChild("EmotesDropdownList")
        if list then list:Destroy() end
    end
end

function EmotesIntegration.SetFilter(query)
    local panel = EmotesIntegration.panel
    if not panel then return end
    local q = string.lower(tostring(query or ""))
    if EmotesIntegration.activeSubTab == "Browse" and EmotesIntegration.SetBrowserQuery then
        EmotesIntegration.SetBrowserQuery(query)
        return
    end
    for _, obj in ipairs(panel:GetDescendants()) do
        if obj:IsA("Frame") and obj:GetAttribute("SearchText") then
            local text = tostring(obj:GetAttribute("SearchText"))
            obj.Visible = (q == "" or string.find(text, q, 1, true) ~= nil)
        end
    end
end

function EmotesIntegration.RefreshTheme()
    local panel = EmotesIntegration.panel
    if not panel then return end
    local alpha = GetCardTransparency(false)
    for _, obj in ipairs(panel:GetDescendants()) do
        if obj:GetAttribute("YanzCard") then
            obj.BackgroundColor3 = THEME.Card
            obj.BackgroundTransparency = alpha
        elseif obj:GetAttribute("YanzTitle") then
            obj.TextColor3 = THEME.TextPrimary
        elseif obj:GetAttribute("YanzDesc") then
            obj.TextColor3 = THEME.TextSecondary
        elseif obj:GetAttribute("YanzControl") then
            if not obj:GetAttribute("YanzColorOverride") then
                obj.BackgroundColor3 = THEME.Elevated
            end
            local stroke = obj:FindFirstChildOfClass("UIStroke")
            if stroke then stroke.Color = THEME.Border end
        end
    end
    for _, t in pairs(EmotesIntegration.subTabs or {}) do
        t.Scroll.ScrollBarImageColor3 = THEME.BorderBright
        t.Indicator.BackgroundColor3 = THEME.Accent
        local stroke = t.Button:FindFirstChildOfClass("UIStroke")
        if stroke then stroke.Color = THEME.Border end
    end
    if EmotesIntegration.RefreshBrowser then
        EmotesIntegration.RefreshBrowser()
    end
end

function EmotesIntegration.Load()
    if EmotesIntegration.loading then
        return false
    end
    if EmotesIntegration.loaded and EmotesIntegration.system then
        if EmotesIntegration.RefreshBrowser then EmotesIntegration.RefreshBrowser() end
        return true
    end
    if _G.YanzHubEmotesActive and not EmotesIntegration.system then
        ShowNotification("Emotes system is already running.", "Emotes", THEME.TextSecondary, "emotes")
        return true
    end

    local adapter = EmotesIntegration.BuildAdapter()
    EmotesIntegration.SetVisible(true)
    local bridge = {
        SettingsLib = adapter,
        IsActive = function() return _G.YanzHubEmotesActive == true end,
        GetSystem = function() return EmotesIntegration.system end,
        OnCatalogUpdated = function()
            if EmotesIntegration.RefreshBrowser then
                task.defer(EmotesIntegration.RefreshBrowser)
            end
        end,
        Notify = function(content, title)
            ShowNotification(tostring(content or ""), tostring(title or "Emotes"), THEME.Accent, "emotes")
        end,
    }
    _G.YanzHubEmotesBridge = bridge
    if type(getgenv) == "function" then
        pcall(function() getgenv().YanzHubEmotesBridge = bridge end)
    end

    EmotesIntegration.loading = true
    task.spawn(function()
        local source = Assets.FetchAsync(EMOTES_SYSTEM_URL)
        if type(source) ~= "string" or source == "" then
            EmotesIntegration.loading = false
            ShowNotification("Could not download the Emotes system module.", "Emotes", THEME.Danger, "warning")
            return
        end

        local loadOk, chunk, parseErr = pcall(loadstring, source, "@YanzHubEmotesSystem")
        if not loadOk or not chunk then
            EmotesIntegration.loading = false
            ShowNotification("Emotes system failed to parse: " .. tostring(parseErr or chunk), "Emotes", THEME.Danger, "warning")
            return
        end

        local ok, system = pcall(chunk)
        EmotesIntegration.loading = false
        if not ok or type(system) ~= "table" then
            ShowNotification(tostring(system), "Emotes failed to start", THEME.Danger, "warning")
            return
        end

        _G.YanzHubEmotesActive = true
        _G.EmotesGUIRunning = true
        EmotesIntegration.system = system
        EmotesIntegration.loaded = true
        if EmotesIntegration.RefreshBrowser then
            task.defer(EmotesIntegration.RefreshBrowser)
        end
        ShowNotification("Emotes browser ready inside YanzHub!", "Emotes", THEME.Success, "emotes")
    end)
    return true
end

local YanzHubLibrary = {
    Version = "2.3.1",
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
    if UI.KeybindHintLabel then UI.KeybindHintLabel.Text = windowToggleKey.Name end
    SetFloatingPillPosition("Top Center", true)
    SetTransparentBackground(false, true)
    SetNotificationsDisabled(false, true)
    SetAnimationsDisabled(false, true)
    if SetRemoveFogEnabled then SetRemoveFogEnabled(false, true) end
    if SetFullBrightEnabled then SetFullBrightEnabled(false, true) end
    if SetFpsBoostEnabled then SetFpsBoostEnabled(false, true) end
    if SetBlackScreenEnabled then SetBlackScreenEnabled(false, true) end
    if Winter3D then
        Winter3D.SetSnowBankEnabled(false, true)
        Winter3D.SetSnowfallEnabled(false, true)
        Winter3D.SetSnowmanEnabled(false, true)
        Winter3D.SetSnowBorderEnabled(false, true)
        if Winter3D.SetGiftBoxesEnabled then Winter3D.SetGiftBoxesEnabled(false, true) end
        if Winter3D.SetGiftBoxCount then Winter3D.SetGiftBoxCount(3, true) end
        if Winter3D.SetGiftBoxPosition then Winter3D.SetGiftBoxPosition("Bottom Right", true) end
    end
    local settingsTab = RegisteredTabs["Settings"]
    if settingsTab and type(settingsTab.Items) == "table" then
        for _, item in ipairs(settingsTab.Items) do
            if item.title == "Toggle Button Position" then
                item.selectedValue = "Top Center"
                item.selectedLabel = "Top Center"
            elseif item.title == "3D Gift Box Count" then
                item.value = 3
            elseif item.title == "3D Gift Box Position" then
                item.selectedValue = "Bottom Right"
                item.selectedLabel = "Bottom Right"
            end
        end
    end
    ApplyTheme("Black", false, true)
    if SaveSettings then SaveSettings() end
    ShowNotification("All saved settings have been reset to defaults.", "Settings", THEME.Success)
    return true
end

function YanzHubLibrary:GetSettingsStatus()
    return {
        Version = 7,
        File = Assets.SETTINGS_FILE,
        CanRead = type(Assets.readfile) == "function",
        CanWrite = type(Assets.writefile) == "function",
        SessionCacheAvailable = type(executionEnv) == "table",
        Theme = currentThemeName,
        ToggleKey = windowToggleKey.Name,
        FloatingPillPosition = floatingPillPosition,
        DisableAnimations = animationsDisabled,
        RemoveFog = removeFogEnabled,
        FullBright = fullBrightEnabled,
        FpsBoost = fpsBoostEnabled,
        BlackScreen = blackScreenEnabled,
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
        for index = #navItems, 1, -1 do
            local navItem = navItems[index]
            if navItem and navItem.Button then
                pcall(function()
                    navItem.Button:Destroy()
                end)
            end
            navItems[index] = nil
        end

        for tabName in pairs(RegisteredTabs) do
            if not PERMANENT_SYSTEM_TABS[tabName] then
                RegisteredTabs[tabName] = nil
            end
        end

        for _, sectionLabel in ipairs(navSectionLabels) do
            if sectionLabel.Name == "NavGroup_Modules" then
                sectionLabel:SetAttribute("HiddenByClearDefault", true)
                sectionLabel.Visible = false
            end
        end

        ClearPageRows()
        activePage = nil
        currentSidebarTarget = nil
        UI.PageTitleLabel.Text = "Welcome"
    end

    -- Supported Games, Settings and Emotes are permanent TopBar system entries; caller options cannot hide them.
    if type(topBarSystemItems) == "table" then
        for _, sysItem in ipairs(topBarSystemItems) do
            if sysItem and sysItem.Button then
                sysItem.Button.Visible = true
            end
        end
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
        UpdateAutoScaler()
        if Winter3D and Winter3D.UpdateGiftLayout then
            Winter3D.UpdateGiftLayout()
        end
    end

    local savedUIPrefs = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}

    if savedUIPrefs.ToggleKey == nil and typeof(options.Keybind) == "EnumItem" and options.Keybind.EnumType == Enum.KeyCode then
        windowToggleKey = options.Keybind
        UI.KeybindHintLabel.Text = options.Keybind.Name
    end

    if savedUIPrefs.Theme == nil and type(options.Theme) == "string" then
        local initTheme = ResolveThemeName(options.Theme)
        if initTheme then
            ApplyTheme(initTheme, false, true)
        end
    end

    if options.HidePlayerProfile == true then
        UI.ProfileCard.Visible = false
        if ApplySidebarState then
            ApplySidebarState(isSidebarCollapsed, false)
        end
    end

    local window = {
        Name = options.Name or "My Hub",
    }

    function window:SetTitle(title)
        assert(type(title) == "string" and title ~= "", "SetTitle expects a non-empty string")
        self.Name = title
        UI.BrandTitle.Text = title
        UI.PillText.Text = title
    end

    function window:SetLogo(assetOrUrl)
        assert(type(assetOrUrl) == "string" and assetOrUrl ~= "", "SetLogo expects a non-empty asset ID or URL")
        Assets.SetAllHubLogos(assetOrUrl)
    end

    function window:SetSubtitle(subtitle)
        assert(type(subtitle) == "string", "SetSubtitle expects a string")
        UI.BrandAuthor.Text = subtitle
    end

    function window:SetTheme(themeName)
        local resolved = ResolveThemeName(themeName)
        assert(resolved, "Unknown theme: " .. tostring(themeName))
        ApplyTheme(resolved, true)
    end

    function window:GetThemes()
        local list = {}
        local seen = {}
        for _, nm in ipairs(THEME_ORDER) do
            if THEMES[nm] and not seen[nm] then
                seen[nm] = true
                table.insert(list, nm)
            end
        end
        for nm in pairs(THEMES) do
            if not seen[nm] then
                table.insert(list, nm)
            end
        end
        return list
    end

    function window:AddCustomTheme(themeName, colors)
        assert(type(themeName) == "string" and themeName ~= "", "AddCustomTheme expects a theme name")
        assert(type(colors) == "table", "AddCustomTheme expects a table with Bg, Surface, Accent, Text")
        local bg = HexToColor3(colors.Bg or colors.Background)
        local surf = HexToColor3(colors.Surface or colors.Card)
        local acc = HexToColor3(colors.Accent)
        local txt = HexToColor3(colors.Text or colors.TextPrimary)
        assert(bg and surf and acc and txt, "AddCustomTheme requires valid Color3 or #RRGGBB values")
        customThemesStore[themeName] = {
            Bg = Color3ToHex(bg),
            Surface = Color3ToHex(surf),
            Accent = Color3ToHex(acc),
            Text = Color3ToHex(txt),
        }
        THEMES[themeName] = BuildCustomThemePalette(bg, surf, acc, txt)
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
            initialVal = math.clamp(initialVal, minVal, maxVal)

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
                num = math.clamp(num, item.min, item.max)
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
                item.value = math.clamp(item.value, newMin, newMax)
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

table.insert(unloadCallbacks, function()
    if CleanupGraphicSystems then
        CleanupGraphicSystems()
    end
    _G.YanzHubEmotesActive = false
    _G.EmotesGUIRunning = false
    EmotesIntegration.loading = false
    EmotesIntegration.loaded = false
    EmotesIntegration.system = nil
    EmotesIntegration.adapter = nil
    EmotesIntegration.panel = nil
    EmotesIntegration.overlayHost = nil
    EmotesIntegration.subTabs = nil
    EmotesIntegration.activeSubTab = nil
    EmotesIntegration.browserState = nil
    EmotesIntegration.RefreshBrowser = nil
    EmotesIntegration.SetBrowserQuery = nil
end)

return YanzHubLibrary
