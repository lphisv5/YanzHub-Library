local isRuntimeDestroyed = false
local persistentConnections = {}
local rowConnections = {}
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

    local ROW_CONNECTION_KEY = "__YanzHubUIRowConnections"
    local prevRowConnections = executionEnv[ROW_CONNECTION_KEY]
    if type(prevRowConnections) == "table" then
        for _, connection in ipairs(prevRowConnections) do
            pcall(function()
                connection:Disconnect()
            end)
        end
    end
    executionEnv[ROW_CONNECTION_KEY] = rowConnections
end

local function TrackConnection(connection)
    for i = #persistentConnections, 1, -1 do
        local existing = persistentConnections[i]
        if existing and existing.Connected == false then
            table.remove(persistentConnections, i)
        end
    end
    table.insert(persistentConnections, connection)
    return connection
end

local function TrackRowConnection(connection)
    table.insert(rowConnections, connection)
    return connection
end

local function ClearRowConnections()
    for i = #rowConnections, 1, -1 do
        local conn = rowConnections[i]
        rowConnections[i] = nil
        pcall(function()
            conn:Disconnect()
        end)
    end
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
local FlushSave
local IsSavePending
local RegisteredTabs

local Assets = (function()
    -- [ EXECUTOR ASSET CACHING & HTTP ENGINE ]
    local API_GAMES_URL = (type(windowOptions.GamesApiUrl) == "string" and windowOptions.GamesApiUrl ~= "")
        and windowOptions.GamesApiUrl
        or "https://yanzhub.pages.dev/api/games"
    local HUB_LOGO_GIST_URL = "https://gist.githubusercontent.com/lphisv5/1570b5fded15f350fc3be812b129e138/raw/74326a42cbd4080d4543a8c856ed746ad4be17dd/gistfile1.txt"
    local HUB_LOGO_FALLBACK_ASSET = "rbxassetid://124040918845222"
    local initialLogoSource = (type(windowOptions.Logo) == "string" and windowOptions.Logo ~= "")
        and windowOptions.Logo
        or HUB_LOGO_GIST_URL

    local getCustomAssetFn = getcustomasset or syn_getcustomasset or (ezAsset and ezAsset.getcustomasset) or (getsynasset and getsynasset)
    local makeFolderFn = ResolveExecutorFunction(makefolder, make_folder, "makefolder", "make_folder")
    local isFolderFn = ResolveExecutorFunction(isfolder, is_folder, "isfolder", "is_folder")
    local isFileFn = ResolveExecutorFunction(isfile, is_file, "isfile", "is_file")
    local writeFileFn = ResolveExecutorFunction(writefile, write_file, "writefile", "write_file")
    local readFileFn = ResolveExecutorFunction(readfile, read_file, "readfile", "read_file")
    local delFileFn = ResolveExecutorFunction(delfile, del_file, "delfile", "del_file")
    local listFilesFn = ResolveExecutorFunction(listfiles, list_files, "listfiles", "list_files")

    local cleanConfigName = SanitizeIdentifier(windowOptions.ConfigName)
    local SETTINGS_FILE = "YanzHub_Settings.json"
    local SETTINGS_CACHE_KEY = "__YanzHubSettingsCache"
    if cleanConfigName ~= "" then
        SETTINGS_FILE = "YanzHub/" .. cleanConfigName .. ".json"
        SETTINGS_CACHE_KEY = "__YanzHubSettingsCache_" .. cleanConfigName
    end

    local function EnsureFolder(folderPath)
        if not makeFolderFn or not isFolderFn then
            return false
        end
        local ok = pcall(function()
            local cur = ""
            for part in string.gmatch(folderPath, "[^/]+") do
                cur = (cur == "") and part or (cur .. "/" .. part)
                if not isFolderFn(cur) then
                    makeFolderFn(cur)
                end
            end
        end)
        return ok
    end

    EnsureFolder("yanzhub_icons")
    if cleanConfigName ~= "" then
        EnsureFolder("YanzHub")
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
            if isFileFn and isFileFn(filename) and getCustomAssetFn then
                local ok, asset = pcall(function()
                    return getCustomAssetFn(filename)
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

            if writeFileFn and getCustomAssetFn then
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
                        writeFileFn(filename, imgData)
                        applyLoadedImage(getCustomAssetFn(filename))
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
        if type(writeFileFn) ~= "function" or type(getCustomAssetFn) ~= "function" then
            return nil
        end
        local ext = DetectImageExtension(bytes) or "png"
        local filePath = "yanzhub_icons/" .. cacheName .. "." .. ext
        local writeOk = pcall(writeFileFn, filePath, bytes)
        if not writeOk then
            return nil
        end
        local assetOk, asset = pcall(getCustomAssetFn, filePath)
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

        local src = sourceUrlOrAsset or initialLogoSource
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
        initialLogoSource = sourceUrlOrAsset or initialLogoSource
        for _, imgLabel in ipairs(hubLogoTargets) do
            if imgLabel and imgLabel.Parent then
                ApplyHubLogo(imgLabel, initialLogoSource)
            end
        end
    end

    return {
        API_GAMES_URL = API_GAMES_URL,
        HUB_LOGO_GIST_URL = HUB_LOGO_GIST_URL,
        HUB_LOGO_FALLBACK_ASSET = HUB_LOGO_FALLBACK_ASSET,
        CONFIG_NAME = cleanConfigName,
        SETTINGS_FILE = SETTINGS_FILE,
        SETTINGS_CACHE_KEY = SETTINGS_CACHE_KEY,
        EnsureFolder = EnsureFolder,
        writefile = writeFileFn,
        readfile = readFileFn,
        isfile = isFileFn,
        isfolder = isFolderFn,
        makefolder = makeFolderFn,
        delfile = delFileFn,
        listfiles = listFilesFn,
        FetchAsync = FetchAsync,
        LoadGameIconToLabel = LoadGameIconToLabel,
        ApplyHubLogo = ApplyHubLogo,
        SetAllHubLogos = SetAllHubLogos,
        RegisterHubLogo = function(imgLabel)
            table.insert(hubLogoTargets, imgLabel)
            ApplyHubLogo(imgLabel, initialLogoSource)
        end,
    }
end)()
