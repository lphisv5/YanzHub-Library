local SettingsModule = {}

SettingsModule.Version = "1.0.0"
SettingsModule.SchemaVersion = 8
SettingsModule.SETTINGS_FILE = "YanzHub_Settings.json"
SettingsModule.SETTINGS_CACHE_KEY = "__YanzHubSettingsCache"

local VALID_FLOATING_POSITIONS = {
    ["Top Left"] = true,
    ["Top Center"] = true,
    ["Top Right"] = true,
    ["Bottom Left"] = true,
    ["Bottom Center"] = true,
    ["Bottom Right"] = true,
}

local VALID_GIFT_POSITIONS = {
    ["Top Left"] = true,
    ["Top Right"] = true,
    ["Bottom Left"] = true,
    ["Bottom Right"] = true,
}

local VALID_TABS_POSITIONS = {
    Left = true,
    Right = true,
    Top = true,
    Bottom = true,
}

function SettingsModule.CreateEmpty()
    return {
        Version = SettingsModule.SchemaVersion,
        Toggles = {},
        Dropdowns = {},
        Sliders = {},
        Inputs = {},
        Keybinds = {},
        Colors = {},
        UI = {},
    }
end

function SettingsModule.ResolveKeyCodeByName(keyName)
    if type(keyName) ~= "string" or keyName == "" or keyName == "None" then
        return nil
    end
    local ok, keyEnum = pcall(function()
        return Enum.KeyCode[keyName]
    end)
    if ok and typeof(keyEnum) == "EnumItem" and keyEnum.EnumType == Enum.KeyCode and keyEnum ~= Enum.KeyCode.Unknown then
        return keyEnum
    end
    return nil
end

function SettingsModule.Color3ToHex(col)
    if typeof(col) ~= "Color3" then
        return "#FFFFFF"
    end
    local r = math.clamp(math.floor(col.R * 255 + 0.5), 0, 255)
    local g = math.clamp(math.floor(col.G * 255 + 0.5), 0, 255)
    local b = math.clamp(math.floor(col.B * 255 + 0.5), 0, 255)
    return string.format("#%02X%02X%02X", r, g, b)
end

function SettingsModule.HexToColor3(hex)
    if typeof(hex) == "Color3" then
        return hex
    end
    if type(hex) ~= "string" then
        return nil
    end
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

function SettingsModule.Decode(raw, opts)
    opts = type(opts) == "table" and opts or {}
    local HttpService = opts.HttpService or game:GetService("HttpService")
    if type(raw) ~= "string" or raw == "" then
        return nil, false
    end

    local decodeOk, decoded = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not decodeOk or type(decoded) ~= "table" then
        return nil, false
    end

    local hasProfile = false
    local activeToggles = {}
    if type(decoded.Toggles) == "table" then
        hasProfile = true
        for stateKey, enabled in pairs(decoded.Toggles) do
            if type(stateKey) == "string" and enabled == true then
                activeToggles[stateKey] = true
            end
        end
    elseif decoded.Version ~= nil then
        hasProfile = true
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
                if val == "None" or SettingsModule.ResolveKeyCodeByName(val) then
                    savedKeybinds[stateKey] = val
                end
            end
        end
    end

    local savedColors = {}
    if type(decoded.Colors) == "table" then
        for stateKey, val in pairs(decoded.Colors) do
            if type(stateKey) == "string" and type(val) == "string" and SettingsModule.HexToColor3(val) then
                savedColors[stateKey] = val
            end
        end
    end

    local savedUI = {}
    if type(decoded.UI) == "table" then
        if type(decoded.UI.CustomThemes) == "table" then
            savedUI.CustomThemes = {}
            for cName, cData in pairs(decoded.UI.CustomThemes) do
                if type(cName) == "string" and cName ~= "" and type(cData) == "table" then
                    local bg = SettingsModule.HexToColor3(cData.Bg)
                    local surf = SettingsModule.HexToColor3(cData.Surface)
                    local acc = SettingsModule.HexToColor3(cData.Accent)
                    local txt = SettingsModule.HexToColor3(cData.Text)
                    if bg and surf and acc and txt then
                        savedUI.CustomThemes[cName] = {
                            Bg = SettingsModule.Color3ToHex(bg),
                            Surface = SettingsModule.Color3ToHex(surf),
                            Accent = SettingsModule.Color3ToHex(acc),
                            Text = SettingsModule.Color3ToHex(txt),
                        }
                        if type(opts.OnCustomTheme) == "function" then
                            opts.OnCustomTheme(cName, savedUI.CustomThemes[cName], bg, surf, acc, txt)
                        end
                    end
                end
            end
        end

        if type(opts.ResolveThemeName) == "function" then
            local resolvedTheme = opts.ResolveThemeName(decoded.UI.Theme)
            if resolvedTheme then
                savedUI.Theme = resolvedTheme
            end
        elseif type(decoded.UI.Theme) == "string" and decoded.UI.Theme ~= "" then
            savedUI.Theme = decoded.UI.Theme
        end

        if type(decoded.UI.TransparentBackground) == "boolean" then
            savedUI.TransparentBackground = decoded.UI.TransparentBackground
        end
        if type(decoded.UI.DisableNotifications) == "boolean" then
            savedUI.DisableNotifications = decoded.UI.DisableNotifications
        end
        if type(decoded.UI.DisableAnimations) == "boolean" then
            savedUI.DisableAnimations = decoded.UI.DisableAnimations
        end
        if type(decoded.UI.RemoveFog) == "boolean" then
            savedUI.RemoveFog = decoded.UI.RemoveFog
        end
        if type(decoded.UI.FullBright) == "boolean" then
            savedUI.FullBright = decoded.UI.FullBright
        end
        if type(decoded.UI.FpsBoost) == "boolean" then
            savedUI.FpsBoost = decoded.UI.FpsBoost
        end
        if type(decoded.UI.BlackScreen) == "boolean" then
            savedUI.BlackScreen = decoded.UI.BlackScreen
        end
        if SettingsModule.ResolveKeyCodeByName(decoded.UI.ToggleKey) then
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
        if type(decoded.UI.FloatingPillPosition) == "string" and VALID_FLOATING_POSITIONS[decoded.UI.FloatingPillPosition] then
            savedUI.FloatingPillPosition = decoded.UI.FloatingPillPosition
        end
        if type(decoded.UI.NotificationPosition) == "string" and VALID_FLOATING_POSITIONS[decoded.UI.NotificationPosition] then
            savedUI.NotificationPosition = decoded.UI.NotificationPosition
        end
        if type(decoded.UI.GiftBoxes) == "boolean" then
            savedUI.GiftBoxes = decoded.UI.GiftBoxes
        end
        if type(decoded.UI.GiftBoxCount) == "number" then
            savedUI.GiftBoxCount = math.clamp(math.floor(decoded.UI.GiftBoxCount + 0.5), 1, 3)
        end
        if type(decoded.UI.GiftBoxPosition) == "string" and VALID_GIFT_POSITIONS[decoded.UI.GiftBoxPosition] then
            savedUI.GiftBoxPosition = decoded.UI.GiftBoxPosition
        end
        if type(decoded.UI.TabsPosition) == "string" and VALID_TABS_POSITIONS[decoded.UI.TabsPosition] then
            savedUI.TabsPosition = decoded.UI.TabsPosition
        end
        if type(decoded.UI.TabsWidth) == "number" then
            savedUI.TabsWidth = math.clamp(math.floor(decoded.UI.TabsWidth + 0.5), 64, 260)
        end
        if type(decoded.UI.SidebarCollapsed) == "boolean" then
            savedUI.SidebarCollapsed = decoded.UI.SidebarCollapsed
        end
    end

    return {
        Version = SettingsModule.SchemaVersion,
        Toggles = activeToggles,
        Dropdowns = savedDropdowns,
        Sliders = savedSliders,
        Inputs = savedInputs,
        Keybinds = savedKeybinds,
        Colors = savedColors,
        UI = savedUI,
    }, hasProfile
end

function SettingsModule.Load(deps)
    deps = type(deps) == "table" and deps or {}
    local executionEnv = deps.executionEnv or {}
    local settingsFile = deps.settingsFile or SettingsModule.SETTINGS_FILE
    local cacheKey = deps.cacheKey or SettingsModule.SETTINGS_CACHE_KEY

    local result = SettingsModule.CreateEmpty()
    local hasProfile = false

    local cachedSettingsRaw
    pcall(function()
        cachedSettingsRaw = executionEnv[cacheKey]
    end)

    local cachedSettings, cachedHasProfile = SettingsModule.Decode(cachedSettingsRaw, deps)
    if cachedSettings then
        result = cachedSettings
        hasProfile = hasProfile or cachedHasProfile
    end

    local loadedFromFile = false
    if type(deps.readfile) == "function" then
        local readOk, raw = pcall(deps.readfile, settingsFile)
        if readOk and type(raw) == "string" and raw ~= "" then
            local fileSettings, fileHasProfile = SettingsModule.Decode(raw, deps)
            if fileSettings then
                result = fileSettings
                hasProfile = hasProfile or fileHasProfile
                loadedFromFile = true
                pcall(function()
                    executionEnv[cacheKey] = raw
                end)
            else
                warn("[YanzHub] Settings file is invalid JSON; session cache will be used.")
            end
        end
    end

    return result, hasProfile
end

local function MergeStore(pendingTbl, activeTbl)
    local merged = {}
    if type(pendingTbl) == "table" then
        for k, v in pairs(pendingTbl) do
            if type(k) == "string" and v ~= nil then
                merged[k] = v
            end
        end
    end
    if type(activeTbl) == "table" then
        for k, v in pairs(activeTbl) do
            if type(k) == "string" and v ~= nil then
                merged[k] = v
            end
        end
    end
    return merged
end

local saveWarningShown = false
local saveSuccessReported = false

function SettingsModule.Save(deps)
    deps = type(deps) == "table" and deps or {}
    local HttpService = deps.HttpService or game:GetService("HttpService")
    local executionEnv = deps.executionEnv or {}
    local settingsFile = deps.settingsFile or SettingsModule.SETTINGS_FILE
    local cacheKey = deps.cacheKey or SettingsModule.SETTINGS_CACHE_KEY

    local activeToggles = {}
    if type(deps.pendingSavedToggleStates) == "table" then
        for stateKey, enabled in pairs(deps.pendingSavedToggleStates) do
            if type(stateKey) == "string" and enabled == true then
                activeToggles[stateKey] = true
            end
        end
    end
    if type(deps.apiToggleKeys) == "table" and type(deps.toggleStates) == "table" then
        for stateKey in pairs(deps.apiToggleKeys) do
            if deps.toggleStates[stateKey] == true then
                activeToggles[stateKey] = true
            end
        end
    end

    local savedCustomThemes = {}
    if type(deps.customThemesStore) == "table" then
        for cName, cData in pairs(deps.customThemesStore) do
            if type(cName) == "string" and type(cData) == "table" then
                savedCustomThemes[cName] = {
                    Bg = cData.Bg,
                    Surface = cData.Surface,
                    Accent = cData.Accent,
                    Text = cData.Text,
                }
            end
        end
    end

    local winterState = type(deps.winterState) == "table" and deps.winterState or {}
    local data = {
        Version = SettingsModule.SchemaVersion,
        Toggles = activeToggles,
        Dropdowns = MergeStore(deps.pendingDropdowns, deps.dropdownValues),
        Sliders = MergeStore(deps.pendingSliders, deps.sliders),
        Inputs = MergeStore(deps.pendingInputs, deps.inputs),
        Keybinds = MergeStore(deps.pendingKeybinds, deps.keybinds),
        Colors = MergeStore(deps.pendingColors, deps.colors),
        UI = {
            Theme = deps.currentThemeName,
            CustomThemes = savedCustomThemes,
            TransparentBackground = deps.transparentBgEnabled == true,
            DisableNotifications = deps.notificationsDisabled == true,
            DisableAnimations = deps.animationsDisabled == true,
            RemoveFog = deps.removeFogEnabled == true,
            FullBright = deps.fullBrightEnabled == true,
            FpsBoost = deps.fpsBoostEnabled == true,
            BlackScreen = deps.blackScreenEnabled == true,
            ToggleKey = (typeof(deps.windowToggleKey) == "EnumItem") and deps.windowToggleKey.Name or "RightShift",
            FloatingPillPosition = VALID_FLOATING_POSITIONS[deps.floatingPillPosition] and deps.floatingPillPosition or "Top Center",
            NotificationPosition = VALID_FLOATING_POSITIONS[deps.notificationPosition] and deps.notificationPosition or "Bottom Right",
            SnowBank = winterState.SnowBank == true,
            FallingSnow = winterState.FallingSnow == true,
            Snowman = winterState.Snowman == true,
            SnowBorder = winterState.SnowBorder == true,
            GiftBoxes = winterState.GiftBoxes == true,
            GiftBoxCount = math.clamp(math.floor((tonumber(winterState.GiftBoxCount) or 3) + 0.5), 1, 3),
            GiftBoxPosition = VALID_GIFT_POSITIONS[winterState.GiftBoxPosition] and winterState.GiftBoxPosition or "Bottom Right",
            TabsPosition = VALID_TABS_POSITIONS[deps.tabsPosition] and deps.tabsPosition or "Left",
            TabsWidth = math.clamp(math.floor((tonumber(deps.tabsWidth) or 212) + 0.5), 64, 260),
            SidebarCollapsed = deps.isSidebarCollapsed == true,
        },
    }

    local encodeOk, encoded = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not encodeOk or type(encoded) ~= "string" then
        warn("[YanzHub] Failed to encode settings: " .. tostring(encoded))
        return false
    end

    pcall(function()
        executionEnv[cacheKey] = encoded
    end)

    if type(deps.writefile) ~= "function" then
        if not saveWarningShown then
            saveWarningShown = true
            warn("[YanzHub] Disk save unavailable: writefile/write_file was not found. Settings are kept in session cache only.")
        end
        return false
    end

    local writeOk, writeResult = pcall(deps.writefile, settingsFile, encoded)
    if not writeOk or writeResult == false then
        if not saveWarningShown then
            saveWarningShown = true
            warn("[YanzHub] Failed to write settings: " .. tostring(writeResult))
        end
        return false
    end

    local verified = false
    if type(deps.readfile) == "function" then
        local readOk, savedContent = pcall(deps.readfile, settingsFile)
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

    return true
end

function SettingsModule.BuildTab(ctx)
    local initialPillPos = (type(ctx.GetFloatingPillPosition) == "function" and ctx.GetFloatingPillPosition()) or "Top Center"
    local initialNotifPos = (type(ctx.GetNotificationPosition) == "function" and ctx.GetNotificationPosition()) or "Bottom Right"
    local initialTabsPos = (type(ctx.GetTabsPosition) == "function" and ctx.GetTabsPosition()) or "Left"
    local initialTabsWidth = (type(ctx.GetTabsWidth) == "function" and ctx.GetTabsWidth()) or 212
    local initialGiftCount = (type(ctx.GetGiftBoxCount) == "function" and ctx.GetGiftBoxCount()) or 3
    local initialGiftPos = (type(ctx.GetGiftBoxPosition) == "function" and ctx.GetGiftBoxPosition()) or "Bottom Right"

    return {
        Name = "Settings",
        Icon = "gear",
        Group = "System",
        Order = 12,
        Items = {
            {
                section = "Interface",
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
                title = "Notification Position",
                description = "Choose where toast notifications appear on screen",
                selectedValue = initialNotifPos,
                selectedLabel = initialNotifPos,
                dropdown = {
                    { label = "Top Left", value = "Top Left" },
                    { label = "Top Right", value = "Top Right" },
                    { label = "Top Center", value = "Top Center" },
                    { label = "Bottom Center", value = "Bottom Center" },
                    { label = "Bottom Left", value = "Bottom Left" },
                    { label = "Bottom Right", value = "Bottom Right" },
                },
                onSelect = function(value)
                    if type(ctx.SetNotificationPosition) == "function" then
                        ctx.SetNotificationPosition(value)
                    end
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
                title = "Tabs Position",
                description = "Move navigation tabs to Left, Right, Top or Bottom (locked order)",
                selectedValue = initialTabsPos,
                selectedLabel = initialTabsPos,
                dropdown = {
                    { label = "Left", value = "Left" },
                    { label = "Right", value = "Right" },
                    { label = "Top", value = "Top" },
                    { label = "Bottom", value = "Bottom" },
                },
                onSelect = function(value)
                    if type(ctx.SetTabsPosition) == "function" then
                        ctx.SetTabsPosition(value)
                    end
                end,
            },
            {
                title = "Adjust Tabs Width",
                description = "Resize Left/Right tabs width down to icon-only mode (64 - 260)",
                slider = true,
                min = 64,
                max = 260,
                increment = 1,
                suffix = "px",
                value = initialTabsWidth,
                save = false,
                onChange = function(val)
                    if type(ctx.SetTabsWidth) == "function" then
                        ctx.SetTabsWidth(val)
                    end
                end,
            },
            {
                title = "Toggle Key",
                description = "Click to change the keyboard shortcut used to show or hide this GUI",
                keybind = true,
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
            {
                section = "Graphic",
            },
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
            {
                title = "3D Gift Boxes",
                description = "Toggle animated 3D gift boxes outside the GUI corners",
                toggle = true,
                onToggle = function(enabled)
                    if type(ctx.SetGiftBoxesEnabled) == "function" then
                        ctx.SetGiftBoxesEnabled(enabled)
                    end
                end,
            },
            {
                title = "3D Gift Box Count",
                description = "Adjust how many 3D gift boxes appear outside the GUI (1 - 3)",
                slider = true,
                min = 1,
                max = 3,
                increment = 1,
                suffix = "",
                value = initialGiftCount,
                save = false,
                onChange = function(val)
                    if type(ctx.SetGiftBoxCount) == "function" then
                        ctx.SetGiftBoxCount(val)
                    end
                end,
            },
            {
                title = "3D Gift Box Position",
                description = "Select which outer corner displays the 3D gift boxes",
                selectedValue = initialGiftPos,
                selectedLabel = initialGiftPos,
                dropdown = {
                    { label = "Top Left", value = "Top Left" },
                    { label = "Top Right", value = "Top Right" },
                    { label = "Bottom Left", value = "Bottom Left" },
                    { label = "Bottom Right", value = "Bottom Right" },
                },
                onSelect = function(value)
                    if type(ctx.SetGiftBoxPosition) == "function" then
                        ctx.SetGiftBoxPosition(value)
                    end
                end,
            },
            {
                section = "THEME",
            },
            {
                title = "Theme",
                description = "Overall colour scheme applied to the entire application",
                themeGrid = true,
            },
        },
    }
end

return SettingsModule
