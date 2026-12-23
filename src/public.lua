-- [ PUBLIC UI LIBRARY FACADE ]
local SharedState = {
    Flags = {},
}

local activeRuntime = nil

local YanzHubLibrary = {
    Version = YANZHUB_VERSION,
    Build = YANZHUB_BUILD,
    ApiVersion = YANZHUB_API_VERSION,
    SchemaVersion = YANZHUB_SCHEMA_VERSION,
    Name = "Yanz Hub UI Library",
    Flags = SharedState.Flags,
}

function YanzHubLibrary:GetFlag(flagName)
    return SharedState.Flags[flagName]
end

function YanzHubLibrary:GetIcons()
    return IconEngine.GetNames()
end

function YanzHubLibrary:AddTheme(themeName, palette)
    local registered = RegisterCustomTheme(themeName, palette)
    if activeRuntime and activeRuntime.Alive() and type(activeRuntime.RefreshThemes) == "function" then
        activeRuntime.RefreshThemes(themeName)
    end
    return registered
end

function YanzHubLibrary:GetThemes()
    return GetThemeNames()
end

function YanzHubLibrary:SaveSettings()
    if activeRuntime and activeRuntime.Alive() then
        return activeRuntime.SaveSettings()
    end
    return false
end

function YanzHubLibrary:ResetSettings()
    if activeRuntime and activeRuntime.Alive() then
        return activeRuntime.ResetSettings()
    end
    return false
end

function YanzHubLibrary:GetSettingsStatus()
    if activeRuntime and activeRuntime.Alive() then
        return activeRuntime.GetSettingsStatus()
    end
    local rf = ResolveExecutorFunction(readfile, read_file, "readfile", "read_file")
    local wf = ResolveExecutorFunction(writefile, write_file, "writefile", "write_file")
    return {
        Version = YANZHUB_SCHEMA_VERSION,
        LibraryVersion = YANZHUB_VERSION,
        ApiVersion = YANZHUB_API_VERSION,
        File = "YanzHub_Settings.json",
        CanRead = type(rf) == "function",
        CanWrite = type(wf) == "function",
        SessionCacheAvailable = type(executionEnv) == "table",
        Theme = "Black",
        ToggleKey = "RightShift",
        Active = false,
    }
end

function YanzHubLibrary:CreateWindow(options)
    options = type(options) == "table" and options or {}
    if activeRuntime and activeRuntime.Alive() then
        return activeRuntime.Window
    end
    activeRuntime = BootRuntime(options, SharedState)
    return activeRuntime.Window
end

return YanzHubLibrary
