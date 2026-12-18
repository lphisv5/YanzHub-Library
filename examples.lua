--[[
    YanzHub UI Library - Complete API Examples
    Updated for library build: 8.4 (Android & PC)
    Repository: https://github.com/lphisv5/YanzHub-Library
    Core file:  library.lua

    This file demonstrates the public API exposed by the current library.
    It is intended to be executed in a Roblox Luau environment that supports
    the executor functions required by the library.
]]

-- Load the library.
local LibraryUrl = "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/library.lua"
local LibrarySource = game:HttpGet(LibraryUrl)
local Library = assert(loadstring(LibrarySource), "Unable to compile YanzHub Library")()

-- Inspect the public library metadata and available icon names.
assert(type(Library.GetIcons) == "function", "GetIcons is not available in this library build")
local AvailableIcons = Library:GetIcons()
print("[YanzHub Example] Library API version:", Library.Version)
print("[YanzHub Example] Available icon count:", #AvailableIcons)

-- Create the main window.
-- ClearDefaultTabs removes the built-in module tabs while retaining Settings.
local Window = Library:CreateWindow({
    Name = "YanzHub Example",
    Author = "YanzHub",
    Subtitle = "Complete UI component showcase",
    Theme = "Black", -- "Black" or "White"
    Keybind = Enum.KeyCode.RightShift,
    ClearDefaultTabs = true,
    ShowSupportedGames = false,
    HidePlayerProfile = false,
    -- Size = UDim2.fromOffset(780, 540),
})

-- Optional: register cleanup logic for resources created by this example.
local ExampleConnections = {}

Window:OnUnload(function()
    for _, connection in ipairs(ExampleConnections) do
        if connection and connection.Connected then
            connection:Disconnect()
        end
    end
    table.clear(ExampleConnections)
end)

--[[
    TAB: Overview
]]
local OverviewTab = Window:CreateTab("Overview", {
    Icon = "general",
    Order = 1,
    Subtitle = "Library overview and basic interactions.",
    Select = true,
})

OverviewTab:CreateSection("Welcome")

OverviewTab:CreateParagraph({
    Title = "YanzHub UI Library",
    Content = "This example demonstrates the public UI API, callbacks, control methods, settings, and lifecycle management.",
})

OverviewTab:CreateLabel({
    Text = "Example Status",
    Description = "The example interface has been initialized.",
})

OverviewTab:CreateDivider()

OverviewTab:CreateButton({
    Name = "Show Notification",
    Description = "Display a notification using the current window theme.",
    ButtonText = "Notify",
    Icon = "bell",
    Callback = function()
        Window:Notify("The notification system is working.", "Example", nil, "check")
    end,
})

OverviewTab:CreateButton({
    Name = "Open Confirmation Dialog",
    Description = "Display a confirmation dialog with custom actions.",
    ButtonText = "Open Dialog",
    Callback = function()
        Window:Dialog({
            Title = "Confirm Example Action",
            Content = "This is a demonstration dialog. No game data will be changed.",
            DismissOnBackdrop = true,
            Buttons = {
                {
                    Title = "Cancel",
                    Callback = function()
                        Window:Notify("Action cancelled.", "Dialog")
                    end,
                },
                {
                    Title = "Confirm",
                    Primary = true,
                    Callback = function()
                        Window:Notify("Confirmation received.", "Dialog")
                    end,
                },
            },
        })
    end,
})

--[[
    TAB: Controls
    Demonstrates Toggle, Dropdown, Multi Dropdown, Slider, Input,
    Keybind, Color Picker, and their control methods.
]]
local ControlsTab = Window:CreateTab("Controls", {
    Icon = "sliders",
    Order = 2,
    Subtitle = "Interactive controls and callback examples.",
})

ControlsTab:CreateSection("Toggle")

local DemoToggle = ControlsTab:CreateToggle({
    Name = "Demo Toggle",
    Description = "Enable or disable a sample feature.",
    Default = false,
    Flag = "DemoToggle",
    Callback = function(enabled)
        Window:Notify("Demo Toggle: " .. tostring(enabled), "Toggle")
    end,
})

ControlsTab:CreateButton({
    Name = "Read Toggle Value",
    Description = "Read the current value through GetValue.",
    Callback = function()
        Window:Notify("Current value: " .. tostring(DemoToggle:GetValue()), "Toggle")
    end,
})

ControlsTab:CreateButton({
    Name = "Enable Toggle",
    Callback = function()
        DemoToggle:SetValue(true)
    end,
})

ControlsTab:CreateButton({
    Name = "Disable Toggle",
    Callback = function()
        DemoToggle:SetValue(false)
    end,
})

ControlsTab:CreateDivider()
ControlsTab:CreateSection("Dropdown")

local DemoDropdown = ControlsTab:CreateDropdown({
    Name = "Select Mode",
    Description = "Choose one option.",
    Options = {"Balanced", "Performance", "Quality"},
    Default = "Balanced",
    Flag = "DemoDropdown",
    Callback = function(value)
        Window:Notify("Selected mode: " .. tostring(value), "Dropdown")
    end,
})

ControlsTab:CreateButton({
    Name = "Read Selected Mode",
    Callback = function()
        Window:Notify("Selected: " .. tostring(DemoDropdown:GetValue()), "Dropdown")
    end,
})

ControlsTab:CreateButton({
    Name = "Change Dropdown Options",
    Callback = function()
        DemoDropdown:SetOptions({"Default", "Fast", "Detailed"}, false)
        Window:Notify("Dropdown options updated.", "Dropdown")
    end,
})

ControlsTab:CreateDivider()
ControlsTab:CreateSection("Multi-Selection Dropdown")

local DemoMultiDropdown = ControlsTab:CreateDropdown({
    Name = "Select Features",
    Description = "Select multiple values.",
    Options = {"Notifications", "Animations", "Sounds", "Effects"},
    Multi = true,
    Default = {"Notifications", "Animations"},
    Flag = "DemoMultiDropdown",
    Callback = function(selectedMap, selectedList)
        Window:Notify(
            "Selected items: " .. table.concat(selectedList, ", "),
            "Multi Dropdown"
        )
    end,
})

ControlsTab:CreateButton({
    Name = "Read Multi-Selection",
    Callback = function()
        local selected = DemoMultiDropdown:GetSelectedList()
        Window:Notify("Selected: " .. table.concat(selected, ", "), "Multi Dropdown")
    end,
})

ControlsTab:CreateButton({
    Name = "Set Multi-Selection",
    Callback = function()
        DemoMultiDropdown:SetValue({"Notifications", "Sounds"})
    end,
})

ControlsTab:CreateDivider()
ControlsTab:CreateSection("Slider")

local DemoSlider = ControlsTab:CreateSlider({
    Name = "Demo Slider",
    Description = "Adjust a numeric value.",
    Min = 0,
    Max = 100,
    Default = 50,
    Increment = 5,
    Suffix = "%",
    Live = true,
    Save = true,
    Flag = "DemoSlider",
    Callback = function(value)
        print("[YanzHub Example] Slider value:", value)
    end,
})

ControlsTab:CreateButton({
    Name = "Read Slider Value",
    Callback = function()
        Window:Notify("Slider: " .. tostring(DemoSlider:GetValue()), "Slider")
    end,
})

ControlsTab:CreateButton({
    Name = "Set Slider to 75",
    Callback = function()
        DemoSlider:SetValue(75)
    end,
})

ControlsTab:CreateButton({
    Name = "Change Slider Range",
    Callback = function()
        DemoSlider:SetRange(0, 200)
        Window:Notify("Slider range changed to 0-200.", "Slider")
    end,
})

ControlsTab:CreateDivider()
ControlsTab:CreateSection("Input")

local DemoInput = ControlsTab:CreateInput({
    Name = "Player Message",
    Description = "Enter a sample message.",
    Placeholder = "Type something...",
    Default = "",
    Numeric = false,
    ClearOnFocus = false,
    TriggerOnChanged = false,
    Save = true,
    Flag = "DemoInput",
    Callback = function(value, isEnter)
        print("[YanzHub Example] Input:", value, "Enter:", isEnter)
    end,
})

ControlsTab:CreateButton({
    Name = "Read Input Value",
    Callback = function()
        Window:Notify("Input: " .. DemoInput:GetValue(), "Input")
    end,
})

ControlsTab:CreateButton({
    Name = "Set Input Value",
    Callback = function()
        DemoInput:SetValue("YanzHub UI Library")
    end,
})

ControlsTab:CreateDivider()
ControlsTab:CreateSection("Keybind")

local DemoKeybind = ControlsTab:CreateKeybind({
    Name = "Demo Keybind",
    Description = "Press the assigned key to trigger the callback.",
    Default = Enum.KeyCode.G,
    Mode = "Press",
    Save = true,
    Flag = "DemoKeybind",
    Callback = function()
        Window:Notify("Demo keybind activated.", "Keybind")
    end,
    OnChanged = function(keyCode)
        Window:Notify(
            "New key: " .. (keyCode and keyCode.Name or "None"),
            "Keybind"
        )
    end,
})

ControlsTab:CreateButton({
    Name = "Set Keybind to H",
    Callback = function()
        DemoKeybind:SetKey("H")
    end,
})

ControlsTab:CreateButton({
    Name = "Read Keybind State",
    Callback = function()
        Window:Notify(
            "Active: " .. tostring(DemoKeybind:GetState()),
            "Keybind"
        )
    end,
})

ControlsTab:CreateDivider()
ControlsTab:CreateSection("Color Picker")

local DemoColorPicker = ControlsTab:CreateColorPicker({
    Name = "Accent Color",
    Description = "Choose a sample color.",
    Default = Color3.fromRGB(80, 170, 255),
    Save = true,
    Flag = "DemoColor",
    Callback = function(color)
        print("[YanzHub Example] Color:", color)
    end,
})

ControlsTab:CreateButton({
    Name = "Read Color",
    Callback = function()
        Window:Notify("Color: " .. DemoColorPicker:GetHex(), "Color Picker")
    end,
})

ControlsTab:CreateButton({
    Name = "Set Sample Color",
    Callback = function()
        DemoColorPicker:SetValue(Color3.fromRGB(120, 220, 160))
    end,
})

--[[
    TAB: Customization
]]
local CustomizationTab = Window:CreateTab("Customization", {
    Icon = "palette",
    Order = 3,
    Subtitle = "Window appearance and branding.",
})

CustomizationTab:CreateSection("Themes")

CustomizationTab:CreateButton({
    Name = "Use Black Theme",
    Callback = function()
        Window:SetTheme("Black")
    end,
})

CustomizationTab:CreateButton({
    Name = "Use White Theme",
    Callback = function()
        Window:SetTheme("White")
    end,
})

CustomizationTab:CreateSection("Window Branding")

CustomizationTab:CreateButton({
    Name = "Change Window Title",
    Callback = function()
        Window:SetTitle("YanzHub Custom Title")
    end,
})

CustomizationTab:CreateButton({
    Name = "Change Subtitle",
    Callback = function()
        Window:SetSubtitle("Customized with the public API")
    end,
})

--[[
    TAB: Library Settings
]]
local SettingsTab = Window:CreateTab("Library Settings", {
    Icon = "settings",
    Order = 4,
    Subtitle = "Inspect and manage library settings.",
})

SettingsTab:CreateSection("Settings Status")

SettingsTab:CreateButton({
    Name = "Get Settings Status",
    Description = "Read the current settings storage capabilities.",
    Callback = function()
        local status = Library:GetSettingsStatus()
        local message = string.format(
            "File: %s | Read: %s | Write: %s | Theme: %s | Toggle: %s",
            tostring(status.File),
            tostring(status.CanRead),
            tostring(status.CanWrite),
            tostring(status.Theme),
            tostring(status.ToggleKey)
        )
        Window:Notify(message, "Settings Status")
        print("[YanzHub Example] Settings status:", status)
    end,
})

SettingsTab:CreateButton({
    Name = "Save Settings",
    Callback = function()
        local success = Library:SaveSettings()
        Window:Notify("Save result: " .. tostring(success), "Settings")
    end,
})

SettingsTab:CreateButton({
    Name = "Reset Settings",
    Description = "Restore library settings to their defaults.",
    Callback = function()
        Window:Dialog({
            Title = "Reset Settings",
            Content = "This will reset saved library settings. Continue?",
            Buttons = {
                {Title = "Cancel"},
                {
                    Title = "Reset",
                    Primary = true,
                    Danger = true,
                    Callback = function()
                        local success = Library:ResetSettings()
                        Window:Notify("Reset result: " .. tostring(success), "Settings")
                    end,
                },
            },
        })
    end,
})

SettingsTab:CreateDivider()
SettingsTab:CreateSection("Flags")

SettingsTab:CreateButton({
    Name = "Read Toggle Through Tab",
    Description = "Read the current toggle state through Tab:GetToggle.",
    Callback = function()
        local enabled = ControlsTab:GetToggle("Demo Toggle")
        Window:Notify("Demo Toggle: " .. tostring(enabled), "Tab API")
    end,
})

SettingsTab:CreateButton({
    Name = "Get Available Icons",
    Description = "Inspect the icon names exposed by Library:GetIcons.",
    Callback = function()
        Window:Notify("Available icons: " .. tostring(#AvailableIcons), "Library API")
        print("[YanzHub Example] Icon names:", table.concat(AvailableIcons, ", "))
    end,
})

SettingsTab:CreateButton({
    Name = "Get Demo Toggle Flag",
    Callback = function()
        local flag = Library:GetFlag("DemoToggle")
        Window:Notify(
            flag and ("Flag found: " .. tostring(flag.Name)) or "Flag not found.",
            "Flags"
        )
    end,
})

--[[
    TAB: Lifecycle
]]
local LifecycleTab = Window:CreateTab("Lifecycle", {
    Icon = "activity",
    Order = 5,
    Subtitle = "Window lifecycle and cleanup methods.",
})

LifecycleTab:CreateParagraph({
    Title = "Lifecycle API",
    Content = "OnUnload registers cleanup callbacks. Destroy closes the UI and disconnects tracked library connections.",
})

LifecycleTab:CreateButton({
    Name = "Select Overview Tab",
    Callback = function()
        Window:SelectTab("Overview")
    end,
})

LifecycleTab:CreateButton({
    Name = "Change Window Logo",
    Description = "Uses a Roblox asset ID or a supported image URL.",
    Callback = function()
        Window:SetLogo("rbxassetid://124040918845222")
    end,
})

LifecycleTab:CreateButton({
    Name = "Destroy Window",
    Description = "Close and destroy the library interface.",
    Callback = function()
        Window:Destroy()
    end,
})

-- Select the first example page after all tabs have been registered.
Window:SelectTab("Overview")

print("[YanzHub Example] Loaded successfully.")
