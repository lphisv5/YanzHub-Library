local currentThemeName = "Black"
local transparentBgEnabled = false
for k, v in pairs(THEMES.Black) do THEME[k] = v end

local onCallbackError = type(windowOptions.OnCallbackError) == "function" and windowOptions.OnCallbackError or nil
local function WrapCallback(kind, name, fn)
    if type(fn) ~= "function" then
        return nil
    end
    local label = string.format('%s "%s"', tostring(kind), tostring(name))
    return function(...)
        SafeCall(label, onCallbackError, fn, ...)
    end
end

-- [ FULL SETTINGS PERSISTENCE v5 — ALL CONTROLS & UI PREFERENCES ]
local loadedSettings = {
    Version = YANZHUB_SCHEMA_VERSION,
    SourceVersion = nil,
    Toggles = {},
    Dropdowns = {},
    Sliders = {},
    Inputs = {},
    Keybinds = {},
    Colors = {},
    UI = {},
}

local DecodeSettings
do
    DecodeSettings = function(raw)
        if type(raw) ~= "string" or raw == "" then return nil end

        local decodeOk, decoded = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if not decodeOk or type(decoded) ~= "table" then return nil end

        local sourceVersion = tonumber(decoded.Version) or 4
        local savedToggles = {}
        if type(decoded.Toggles) == "table" then
            for stateKey, enabled in pairs(decoded.Toggles) do
                if type(stateKey) == "string" and type(enabled) == "boolean" then
                    savedToggles[stateKey] = enabled
                end
            end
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
            Version = YANZHUB_SCHEMA_VERSION,
            SourceVersion = sourceVersion,
            Toggles = savedToggles,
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
    return isHovered and 0.14 or 0.28
end

local notificationsDisabled = false
local isGuiVisible = true
local windowToggleKey = Enum.KeyCode.RightShift
local isCapturingWindowToggleKey = false
local keybindValueLabel = nil
local sharedFlags = (type(sharedState) == "table" and type(sharedState.Flags) == "table") and sharedState.Flags or {}
table.clear(sharedFlags)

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
    flags = sharedFlags,
}

-- [ TAB REGISTRY & PAGE RENDERING ENGINE ]
local activePage = nil
local currentSidebarTarget = nil
local isGamesPanelOpen = false
local toggleStates = {}
local apiToggleKeys = {}
local pendingSavedToggleStates = {}
local dropdownStore = {
    values = {},
    pending = {},
}

local usedStateKeys = {}
local function AllocateStateKey(tabName, title, explicitSaveKey)
    local suffixKey = (type(explicitSaveKey) == "string" and explicitSaveKey ~= "") and explicitSaveKey or title
    local baseKey = tabName .. ":" .. suffixKey
    local count = usedStateKeys[baseKey]
    if not count then
        usedStateKeys[baseKey] = 1
        return baseKey
    end
    count = count + 1
    usedStateKeys[baseKey] = count
    local disambiguated = baseKey .. "#" .. tostring(count)
    warn(string.format(
        "[YanzHub] Duplicate control name '%s' in tab '%s'; state key disambiguated to '%s'. Pass SaveKey to assign a custom key.",
        tostring(suffixKey),
        tostring(tabName),
        disambiguated
    ))
    return disambiguated
end

for stateKey, enabled in pairs(type(loadedSettings.Toggles) == "table" and loadedSettings.Toggles or {}) do
    if type(stateKey) == "string" and type(enabled) == "boolean" then
        toggleStates[stateKey] = enabled
        pendingSavedToggleStates[stateKey] = enabled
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
local ScheduleRender
local ApplyTheme
local SetTransparentBackground
local Winter3D

local SAVE_DEBOUNCE = 0.5
local savePending = false
local saveWarningShown = false
local saveSuccessReported = false

IsSavePending = function()
    return savePending == true
end

FlushSave = function()
    savePending = false
    local savedToggles = {}
    for stateKey, enabled in pairs(pendingSavedToggleStates) do
        if type(stateKey) == "string" and type(enabled) == "boolean" then
            savedToggles[stateKey] = enabled
        end
    end
    for stateKey in pairs(apiToggleKeys) do
        savedToggles[stateKey] = (toggleStates[stateKey] == true)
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
        Version = YANZHUB_SCHEMA_VERSION,
        Toggles = savedToggles,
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

SaveSettings = function()
    if isRuntimeDestroyed then
        return false
    end
    if savePending then
        return true
    end
    savePending = true
    task.delay(SAVE_DEBOUNCE, function()
        if savePending and not isRuntimeDestroyed then
            FlushSave()
        end
    end)
    return true
end

table.insert(unloadCallbacks, function()
    if savePending then
        FlushSave()
    end
end)

local controlsByKey = {}

local function GetConfigProfilesDir()
    local hubFolder = (Assets.CONFIG_NAME ~= "") and Assets.CONFIG_NAME or "default"
    return "YanzHub/configs/" .. hubFolder
end

local function BuildControlValuesSnapshot()
    local savedToggles = {}
    for stateKey, enabled in pairs(pendingSavedToggleStates) do
        if type(stateKey) == "string" and type(enabled) == "boolean" then
            savedToggles[stateKey] = enabled
        end
    end
    for stateKey in pairs(apiToggleKeys) do
        savedToggles[stateKey] = (toggleStates[stateKey] == true)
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

    return {
        Version = YANZHUB_SCHEMA_VERSION,
        Toggles = savedToggles,
        Dropdowns = mergeStore(dropdownStore.pending, dropdownStore.values),
        Sliders = mergeStore(ConfigStore.pendingSliders, ConfigStore.sliders),
        Inputs = mergeStore(ConfigStore.pendingInputs, ConfigStore.inputs),
        Keybinds = mergeStore(ConfigStore.pendingKeybinds, ConfigStore.keybinds),
        Colors = mergeStore(ConfigStore.pendingColors, ConfigStore.colors),
    }
end

local function SaveConfigProfile(profileName)
    local cleanName = SanitizeIdentifier(profileName)
    if cleanName == "" then
        return false, "invalid_name"
    end
    if type(Assets.writefile) ~= "function" then
        return false, "unsupported"
    end

    local dir = GetConfigProfilesDir()
    Assets.EnsureFolder(dir)

    local payload = BuildControlValuesSnapshot()
    payload.Profile = cleanName

    local encodeOk, encoded = pcall(function()
        return HttpService:JSONEncode(payload)
    end)
    if not encodeOk or type(encoded) ~= "string" then
        return false, "encode_failed"
    end

    local filePath = dir .. "/" .. cleanName .. ".json"
    local writeOk, writeRes = pcall(Assets.writefile, filePath, encoded)
    if not writeOk or writeRes == false then
        return false, "write_failed"
    end
    return true, filePath
end

local function LoadConfigProfile(profileName, silent)
    local cleanName = SanitizeIdentifier(profileName)
    if cleanName == "" then
        return false, "invalid_name"
    end
    if type(Assets.readfile) ~= "function" then
        return false, "unsupported"
    end

    local filePath = GetConfigProfilesDir() .. "/" .. cleanName .. ".json"
    if type(Assets.isfile) == "function" and not Assets.isfile(filePath) then
        return false, "not_found"
    end

    local readOk, raw = pcall(Assets.readfile, filePath)
    if not readOk or type(raw) ~= "string" or raw == "" then
        return false, "not_found"
    end

    local decoded = DecodeSettings(raw)
    if not decoded then
        return false, "invalid_json"
    end

    local isSilent = (silent == true)

    for stateKey, enabled in pairs(decoded.Toggles or {}) do
        local entry = controlsByKey[stateKey]
        if entry and entry.kind == "toggle" then
            entry.control:SetValue(enabled, isSilent)
        else
            toggleStates[stateKey] = enabled
            pendingSavedToggleStates[stateKey] = enabled
        end
    end

    for stateKey, val in pairs(decoded.Dropdowns or {}) do
        local entry = controlsByKey[stateKey]
        if entry and (entry.kind == "dropdown" or entry.kind == "multi_dropdown") then
            entry.control:SetValue(val, isSilent)
        else
            dropdownStore.pending[stateKey] = val
        end
    end

    for stateKey, val in pairs(decoded.Sliders or {}) do
        local entry = controlsByKey[stateKey]
        if entry and entry.kind == "slider" then
            entry.control:SetValue(val, isSilent)
        else
            ConfigStore.pendingSliders[stateKey] = val
        end
    end

    for stateKey, val in pairs(decoded.Inputs or {}) do
        local entry = controlsByKey[stateKey]
        if entry and entry.kind == "input" then
            entry.control:SetValue(val, isSilent)
        else
            ConfigStore.pendingInputs[stateKey] = val
        end
    end

    for stateKey, keyName in pairs(decoded.Keybinds or {}) do
        local entry = controlsByKey[stateKey]
        if entry and entry.kind == "keybind" then
            entry.control:SetKey(keyName == "None" and nil or keyName, isSilent)
        else
            ConfigStore.pendingKeybinds[stateKey] = keyName
        end
    end

    for stateKey, hex in pairs(decoded.Colors or {}) do
        local entry = controlsByKey[stateKey]
        if entry and entry.kind == "color" then
            entry.control:SetValue(hex, isSilent)
        else
            ConfigStore.pendingColors[stateKey] = hex
        end
    end

    if SaveSettings then
        SaveSettings()
    end
    return true
end

local function DeleteConfigProfile(profileName)
    local cleanName = SanitizeIdentifier(profileName)
    if cleanName == "" then
        return false, "invalid_name"
    end
    if type(Assets.delfile) ~= "function" then
        return false, "unsupported"
    end

    local filePath = GetConfigProfilesDir() .. "/" .. cleanName .. ".json"
    if type(Assets.isfile) == "function" and not Assets.isfile(filePath) then
        return false, "not_found"
    end

    local delOk, err = pcall(Assets.delfile, filePath)
    if not delOk then
        return false, tostring(err)
    end
    return true
end

local function ListConfigProfiles()
    if type(Assets.listfiles) ~= "function" then
        return {}, "unsupported"
    end
    local dir = GetConfigProfilesDir()
    if type(Assets.isfolder) == "function" and not Assets.isfolder(dir) then
        return {}
    end

    local listOk, files = pcall(Assets.listfiles, dir)
    if not listOk or type(files) ~= "table" then
        return {}
    end

    local names = {}
    for _, rawPath in ipairs(files) do
        if type(rawPath) == "string" then
            local normalized = string.gsub(rawPath, "\\", "/")
            local baseName = string.match(normalized, "([^/]+)%.json$")
            if baseName and baseName ~= "" then
                table.insert(names, baseName)
            end
        end
    end
    table.sort(names)
    return names
end
