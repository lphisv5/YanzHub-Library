# YanzHub UI Library

**Current library build: 8.4 (Android & PC)**

A customizable Roblox Luau UI library with a responsive desktop/mobile interface, configurable themes, tab navigation, interactive controls, settings persistence, notifications, dialogs, and lifecycle cleanup.

The implementation in [library.lua](library.lua) is the source of truth for the public API. [examples.lua](examples.lua) demonstrates the supported API in an executable example.

## Welcome to YANZ

**Discord invite:** https://discord.gg/mNGeUVcjKB

Join the YANZ Discord community for updates, announcements, support, and discussions.

## Table of Contents

- [Version](#version)
- [Features](#features)
- [Repository Structure](#repository-structure)
- [Requirements and Compatibility](#requirements-and-compatibility)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Window Configuration](#window-configuration)
- [Tabs and Navigation](#tabs-and-navigation)
- [Components](#components)
- [Control Object Methods](#control-object-methods)
- [Window Methods](#window-methods)
- [Library Methods](#library-methods)
- [Notifications and Dialogs](#notifications-and-dialogs)
- [Themes and Built-in Settings](#themes-and-built-in-settings)
- [Settings Persistence](#settings-persistence)
- [Flags](#flags)
- [Lifecycle and Cleanup](#lifecycle-and-cleanup)
- [Mobile and Desktop](#mobile-and-desktop)
- [Examples](#examples)
- [Troubleshooting](#troubleshooting)
- [API Notes and Limitations](#api-notes-and-limitations)

## Version

- **Library build:** 8.4 (Android & PC), as identified by the header in `library.lua`.
- **Public API version field:** `Library.Version` currently reports `2.3.0`. This is the API's internal version value; it is not the 8.4 build label.
- **Settings schema version:** `Library:GetSettingsStatus().Version` currently reports `4`.

Check the source file when upgrading because the implementation is authoritative if documentation and source ever differ.

## Features

- Responsive window interface for desktop and mobile.
- Black and White themes.
- Configurable window name, author/subtitle, logo, size, and toggle key.
- Optional removal of built-in module tabs while retaining Settings.
- Optional visibility control for Supported Games.
- Optional player profile visibility.
- Custom tabs with icons, ordering, subtitles, and selection.
- Sections, dividers, buttons, paragraphs, and labels.
- Toggle, single-select dropdown, multi-select dropdown, slider, text input, keybind, and color picker controls.
- Control callbacks, flags, and programmatic value updates.
- Window notifications and modal confirmation dialogs.
- Settings inspection, saving, and reset.
- Icon-name enumeration through `Library:GetIcons()`.
- Unload callbacks, connection cleanup, and window destruction.
- Built-in Settings controls for UI preferences, including theme, transparency, notification behavior, and available 3D winter effects.

## Repository Structure

```text
YanzHub-Library/
├── library.lua
├── examples.lua
└── README.md
```

| File | Purpose |
|---|---|
| `library.lua` | Core UI implementation and public API. |
| `examples.lua` | Executable examples for the public API. |
| `README.md` | Installation and API documentation. |

## Requirements and Compatibility

- Roblox Luau execution environment.
- A supported way to retrieve and execute the library source.
- Executor capabilities required by the features in use.

Optional functionality can depend on executor-provided functions, including HTTP requests and local file operations. Function availability and behavior vary by executor. The library includes fallback paths for selected operations, but compatibility with every executor is not guaranteed.

## Installation

### Load from GitHub

```lua
local Source = game:HttpGet(
    "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/library.lua"
)

local Library = assert(loadstring(Source), "Unable to compile YanzHub Library")()
```

### Use a local copy

1. Download `library.lua`.
2. Load it using the execution method supported by your environment.
3. Call `Library:CreateWindow(options)` to obtain the active window API.

See [examples.lua](examples.lua) for a complete runnable demonstration.

## Quick Start

```lua
local Source = game:HttpGet(
    "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/library.lua"
)
local Library = assert(loadstring(Source), "Unable to compile YanzHub Library")()

local Window = Library:CreateWindow({
    Name = "My Hub",
    Author = "Developer",
    Subtitle = "My custom interface",
    Theme = "Black",
    Keybind = Enum.KeyCode.RightShift,
    ClearDefaultTabs = true,
    ShowSupportedGames = false,
})

local MainTab = Window:CreateTab("Main", {
    Icon = "general",
    Order = 1,
    Subtitle = "Main controls",
    Select = true,
})

MainTab:CreateSection("General")

MainTab:CreateButton({
    Name = "Example Button",
    Description = "Runs a callback when clicked.",
    ButtonText = "Execute",
    Callback = function()
        Window:Notify("Button clicked.", "My Hub")
    end,
})

local Enabled = MainTab:CreateToggle({
    Name = "Example Toggle",
    Default = false,
    Callback = function(value)
        print("Enabled:", value)
    end,
})
```

## Window Configuration

Create or retrieve the active window:

```lua
local Window = Library:CreateWindow(options)
```

Supported options:

| Option | Type | Description |
|---|---|---|
| `Name` | string | Window and hub title. |
| `Author` | string | Author text displayed in the brand area. |
| `Subtitle` | string | Subtitle/author fallback text; also used for the initial page subtitle when clearing default tabs. |
| `Logo` | string | Roblox asset ID or supported image URL. |
| `Theme` | string | Initial theme: `Black` or `White`, unless a saved theme takes precedence. |
| `Keybind` | Enum.KeyCode | Initial window toggle key, unless a saved key takes precedence. |
| `Size` | UDim2 | Initial window size. |
| `ClearDefaultTabs` | boolean | Removes built-in module tabs while retaining the built-in Settings page. |
| `ShowSupportedGames` | boolean | With `ClearDefaultTabs = true`, controls visibility of Supported Games. Without clearing defaults, defaults to visible unless explicitly false. |
| `HidePlayerProfile` | boolean | Hides the player profile card when true. |

Example:

```lua
local Window = Library:CreateWindow({
    Name = "YanzHub",
    Author = "Developer",
    Subtitle = "Custom interface",
    Logo = "rbxassetid://124040918845222",
    Theme = "White",
    Keybind = Enum.KeyCode.RightControl,
    Size = UDim2.fromOffset(780, 540),
    ClearDefaultTabs = true,
    ShowSupportedGames = false,
    HidePlayerProfile = true,
})
```

The library uses a single active API window. Calling `CreateWindow` again while that window is active returns the existing window instead of creating another one.

## Tabs and Navigation

Create a tab:

```lua
local Tab = Window:CreateTab("Main", {
    Icon = "general",
    Order = 1,
    Subtitle = "Main controls",
    Select = true,
})
```

| Option | Type | Description |
|---|---|---|
| `Icon` | string | Navigation icon name. |
| `Order` | number | Navigation ordering value. |
| `Subtitle` | string | Page subtitle. |
| `Select` | boolean | Requests selection when the tab is created. |

Tab names must be unique. Creating a duplicate name raises an error.

Available navigation methods:

```lua
Window:SelectTab("Main")

local ExistingTab = Window:GetTab("Main")
local Enabled = ExistingTab:GetToggle("Example Toggle")
```

## Components

All component creation methods are called on a tab.

### Section and Divider

```lua
Tab:CreateSection("General")
Tab:CreateDivider()
```

### Button

```lua
Tab:CreateButton({
    Name = "Run Action",
    Description = "Description shown below the title.",
    ButtonText = "Execute",
    Icon = "play",
    Compact = false,
    Callback = function()
        print("Button clicked")
    end,
})
```

| Option | Type | Description |
|---|---|---|
| `Name` / `Title` | string | Required component title. |
| `Description` | string | Optional description. |
| `ButtonText` / `Label` | string | Optional button label. |
| `Icon` | string | Optional icon name. |
| `Compact` | boolean | Enables compact presentation. |
| `Callback` | function | Invoked when clicked. |

### Toggle

```lua
local Toggle = Tab:CreateToggle({
    Name = "Enable Feature",
    Description = "Enable or disable a feature.",
    Default = false,
    Flag = "EnableFeature",
    Callback = function(enabled)
        print("Enabled:", enabled)
    end,
})
```

| Option | Type | Description |
|---|---|---|
| `Name` / `Title` | string | Required title. |
| `Description` | string | Optional description. |
| `Default` | boolean | Initial state when no saved state overrides it. |
| `Flag` | string | Optional control lookup identifier. |
| `Callback` | function | Receives the new boolean state. |

The callback is also scheduled when the saved toggle state is enabled during initialization.

### Dropdown

Single-selection:

```lua
local Dropdown = Tab:CreateDropdown({
    Name = "Select Mode",
    Options = {"Balanced", "Performance", "Quality"},
    Default = "Balanced",
    Flag = "ModeDropdown",
    Callback = function(value)
        print("Selected:", value)
    end,
})
```

Dropdown entries can also define separate labels and values:

```lua
Options = {
    {Name = "Balanced", Value = "balanced"},
    {Name = "Performance", Value = "performance"},
}
```

For table entries, the label accepts `Name`, `Label`, `label`, or `Value`; the value accepts `Value`, `value`, or the name/label fields.

Multi-selection:

```lua
local MultiDropdown = Tab:CreateDropdown({
    Name = "Select Features",
    Options = {"Notifications", "Effects", "Sounds"},
    Multi = true,
    Default = {"Notifications"},
    Callback = function(selectedMap, selectedList)
        print("Selected:", table.concat(selectedList, ", "))
    end,
})
```

The multi-selection callback receives:
- `selectedMap`: lookup table keyed by selected values.
- `selectedList`: array of selected values in option order.

### Slider

```lua
local Slider = Tab:CreateSlider({
    Name = "Walk Speed",
    Description = "Select a numeric value.",
    Min = 0,
    Max = 100,
    Default = 16,
    Increment = 1,
    Suffix = " studs",
    Live = true,
    Save = true,
    Flag = "WalkSpeed",
    Callback = function(value)
        print("Slider:", value)
    end,
})
```

| Option | Type | Description |
|---|---|---|
| `Min` / `Max` | number | Minimum and maximum values. |
| `Default` | number | Initial value, clamped to the range. |
| `Increment` / `Step` | number | Slider increment; values less than or equal to zero use 1. |
| `Suffix` | string | Text displayed after the value. |
| `Live` | boolean | Enables live value updates; defaults to true. |
| `Save` | boolean | Enables persistence; defaults to true. |
| `Flag` | string | Optional control lookup identifier. |
| `Callback` | function | Receives the numeric value. |

### Input

```lua
local Input = Tab:CreateInput({
    Name = "Player Name",
    Description = "Enter a name.",
    Placeholder = "Type here...",
    Default = "",
    Numeric = false,
    ClearOnFocus = false,
    TriggerOnChanged = false,
    Save = true,
    Flag = "PlayerName",
    Callback = function(value, isEnter)
        print("Input:", value, isEnter)
    end,
})
```

| Option | Type | Description |
|---|---|---|
| `Placeholder` | string | Placeholder text. |
| `Default` | string | Initial input value. |
| `Numeric` | boolean | Enables numeric input mode. |
| `ClearOnFocus` | boolean | Clears the field on focus. |
| `TriggerOnChanged` | boolean | Configures change-trigger behavior. |
| `Save` | boolean | Enables persistence; defaults to true. |
| `Flag` | string | Optional control lookup identifier. |
| `Callback` | function | Receives the input value and enter state. |

### Keybind

```lua
local Keybind = Tab:CreateKeybind({
    Name = "Action Key",
    Description = "Press the assigned key.",
    Default = Enum.KeyCode.G,
    Mode = "Press",
    Save = true,
    Flag = "ActionKey",
    Callback = function()
        print("Keybind triggered")
    end,
    OnChanged = function(keyCode)
        print("Key changed:", keyCode)
    end,
})
```

The default accepts an `Enum.KeyCode` or a resolvable key-name string. `Callback` runs when the keybind triggers. `OnChanged` receives the newly assigned key code.

### Color Picker

```lua
local ColorPicker = Tab:CreateColorPicker({
    Name = "Accent Color",
    Default = Color3.fromRGB(80, 170, 255),
    Save = true,
    Flag = "AccentColor",
    Callback = function(color)
        print("Color changed:", color)
    end,
})
```

The default accepts a `Color3` value or a supported hexadecimal color string.

### Paragraph

```lua
local Paragraph = Tab:CreateParagraph({
    Title = "Information",
    Content = "This is an informational paragraph.",
})
```

Methods on the returned object:

```lua
Paragraph:SetTitle("Updated Title")
Paragraph:SetDescription("Updated description.")
Paragraph:SetText("Updated content.", "Updated Title")
Paragraph:SetColor(Color3.fromRGB(255, 255, 255))
```

### Label

```lua
local Label = Tab:CreateLabel({
    Text = "Status",
    Description = "Waiting for an action.",
})

-- A string can also be passed directly.
Tab:CreateLabel("Status")
```

Methods on the returned object:

```lua
Label:SetText("Ready", "System initialized.")
Label:SetColor(Color3.fromRGB(100, 220, 140))
```

## Control Object Methods

Methods depend on the component type.

| Component | Methods |
|---|---|
| Toggle | `GetValue()`, `SetValue(enabled, silent)` |
| Single Dropdown | `GetValue()`, `SetValue(value, silent)`, `SetOptions(options, preserveValue)` |
| Multi Dropdown | `GetValue()`, `GetSelectedList()`, `SetValue(values, silent)`, `SetOptions(options, preserveValue)` |
| Slider | `GetValue()`, `SetValue(value, silent)`, `SetRange(min, max)` |
| Input | `GetValue()`, `SetValue(text, silent)`, `SetPlaceholder(text)` |
| Keybind | `GetKey()`, `GetState()`, `SetKey(key, silent)` |
| Color Picker | `GetValue()`, `GetHex()`, `SetValue(color, silent)` |
| Paragraph | `SetTitle()`, `SetDescription()`, `SetText()`, `SetColor()` |
| Label | `SetText()`, `SetColor()` |

Where supported, the `silent` argument updates a control without invoking its callback:

```lua
Toggle:SetValue(true, true)
Slider:SetValue(50, true)
Input:SetValue("Updated", true)
ColorPicker:SetValue(Color3.fromRGB(255, 0, 0), true)
```

Use only methods implemented by the specific control type. For example, a Button returns its item record, not the same control interface as a Toggle or Slider.

## Window Methods

| Method | Description |
|---|---|
| `SetTitle(title)` | Changes the window title. |
| `SetLogo(assetOrUrl)` | Changes the window logo source. |
| `SetSubtitle(subtitle)` | Updates the brand and page subtitle text. |
| `SetTheme(themeName)` | Changes the theme to Black or White. |
| `Notify(message, title, accentColor, iconName)` | Displays a notification; also accepts an options table. |
| `Dialog(options)` | Opens a modal dialog and returns an object with `Close()`. |
| `OnUnload(callback)` | Registers a cleanup callback. |
| `SelectTab(tabName)` | Selects an existing tab. |
| `GetTab(tabName)` | Returns an existing tab or nil. |
| `CreateTab(name, options)` | Creates a custom tab. |
| `Destroy()` | Runs cleanup and destroys the window. |

## Library Methods

| Method / Field | Description |
|---|---|
| `Library.Version` | Current public API version field (currently `2.3.0` in build 8.4). |
| `Library.Name` | Library name. |
| `Library.Flags` | Flag registry table. |
| `GetFlag(flagName)` | Returns the registered control for a flag, or nil. |
| `GetIcons()` | Returns the icon names exposed by the icon engine. |
| `SaveSettings()` | Saves settings and returns a boolean success value. |
| `ResetSettings()` | Clears saved settings and restores defaults. |
| `GetSettingsStatus()` | Returns storage capability and current UI preference information. |
| `CreateWindow(options)` | Returns the active window API, creating it if needed. |

Example:

```lua
local icons = Library:GetIcons()
print("Available icons:", #icons)

local control = Library:GetFlag("WalkSpeed")
if control then
    print("Registered control:", control.Name)
end
```

## Notifications and Dialogs

### Notifications

Positional form:

```lua
Window:Notify("Operation completed.", "My Hub")
```

Options-table form:

```lua
Window:Notify({
    Message = "Operation completed.",
    Title = "My Hub",
    Color = Color3.fromRGB(80, 170, 255),
    Icon = "check",
})
```

The positional form accepts a message, title, accent color, and icon name.

### Dialogs

```lua
local Dialog = Window:Dialog({
    Title = "Confirm Action",
    Content = "Do you want to continue?",
    DismissOnBackdrop = true,
    Buttons = {
        {
            Title = "Cancel",
            Callback = function()
                print("Cancelled")
            end,
        },
        {
            Title = "Confirm",
            Primary = true,
            Callback = function()
                print("Confirmed")
            end,
        },
    },
})

-- Close the dialog programmatically if required.
-- Dialog:Close()
```

Each button supports `Title`, `Primary`, `Danger`, and `Callback` (or lowercase `callback`). If no button list is supplied, the dialog creates default Cancel and Confirm buttons. The dialog closes before its selected callback runs.

## Themes and Built-in Settings

The supported theme names are:

```lua
Window:SetTheme("Black")
Window:SetTheme("White")
```

The built-in Settings page also exposes UI preferences. The current implementation includes transparent background, notification disabling, and 3D winter visual options (snow bank, falling snow, snowman, and snow border). These are built-in UI settings, not methods on the custom Window API.

## Settings Persistence

The library provides:

```lua
local saved = Library:SaveSettings()
local status = Library:GetSettingsStatus()
local reset = Library:ResetSettings()
```

The status table includes:

| Field | Description |
|---|---|
| `Version` | Settings schema version. |
| `File` | Settings file name. |
| `CanRead` | Whether a read-file function is available. |
| `CanWrite` | Whether a write-file function is available. |
| `SessionCacheAvailable` | Whether the session cache environment is available. |
| `Theme` | Current theme name. |
| `ToggleKey` | Current window toggle key name. |

The current settings file is `YanzHub_Settings.json`. Persistence uses executor file functions when available and a session-cache fallback where supported. A session cache is not equivalent to permanent file storage.

`ResetSettings()` clears saved control and UI preference state, restores defaults, saves the reset state when possible, and displays a notification.

## Flags

Register a control with a unique flag:

```lua
local Toggle = Tab:CreateToggle({
    Name = "Example",
    Flag = "ExampleToggle",
    Default = false,
})

local RegisteredControl = Library:GetFlag("ExampleToggle")
```

The flag registry is also exposed through `Library.Flags`. Use unique flag names to avoid collisions. Only controls that implement flag registration are retrievable through this registry.

## Lifecycle and Cleanup

Register cleanup callbacks for resources created by your script:

```lua
local connection = SomeEvent:Connect(function()
    print("Event fired")
end)

Window:OnUnload(function()
    if connection and connection.Connected then
        connection:Disconnect()
    end
end)
```

Destroy the interface:

```lua
Window:Destroy()
```

Destroying the window runs registered unload callbacks, disconnects tracked library connections, destroys the UI, clears the flag registry, and releases the active API window reference. Register your own event connections with `OnUnload` so they are cleaned up too.

## Mobile and Desktop

The library includes responsive layout behavior and a GUI mounting fallback strategy for desktop and mobile environments. It attempts to use available Roblox or executor GUI containers. Input behavior, GUI permissions, and executor functions vary between environments, so test the exact features required by your script on the target executor/device.

## Examples

[examples.lua](examples.lua) is the complete runnable reference. It demonstrates:

- Library loading and metadata inspection.
- Window configuration and custom tab creation.
- Sections, dividers, buttons, paragraphs, and labels.
- Toggle, dropdown, multi-dropdown, slider, input, keybind, and color picker.
- Reading and changing control values.
- Dropdown option updates and slider range changes.
- Tab selection and toggle-state inspection.
- Theme and window branding changes.
- Notifications and confirmation dialogs.
- Settings status, saving, reset, and flag lookup.
- Icon enumeration and unload cleanup.

Review the example before execution and confirm that the required executor capabilities are available.

## Troubleshooting

### The library does not load

- Confirm that the raw GitHub URL is correct.
- Check whether HTTP requests are supported by the environment.
- Confirm that the response contains Lua source rather than an error page.
- Check executor output for compilation or runtime errors.

### A control callback does not run

- Confirm that the callback is a function.
- Check whether the control was restored from saved settings.
- Check whether a silent update was used.
- Confirm that the method and callback signature match the component type.

### Settings are not persistent

- Check the result of `GetSettingsStatus()`.
- Confirm that the environment provides the required file functions.
- Check whether the executor permits local file access.
- Remember that session-cache fallback is not permanent file storage.

### A tab cannot be created

- Tab names must be unique and non-empty.
- Check whether the requested tab already exists.
- Check whether `ClearDefaultTabs` removed a built-in tab you expected to use.

### The UI does not appear

- Check executor GUI mounting support and permissions.
- Confirm that the player and GUI containers are available.
- Review runtime errors and test with a minimal window configuration.

## API Notes and Limitations

- Documentation is based on the public methods and implementation in the repository's current `library.lua`.
- Build 8.4 is the file's release/build label; `Library.Version` is a separate API version field.
- The library supports one active API window. A repeated `CreateWindow` call returns that active window.
- `ClearDefaultTabs` retains the built-in Settings page.
- Component methods and callback signatures differ by component type.
- Persistence depends on executor file capabilities.
- Executor compatibility is not universal.
- Re-check `library.lua` when upgrading; source behavior takes precedence over this document.

## License

No license file was present in the repository when this documentation was prepared. Unless a license is added, do not assume the source has an open-source license grant. See [Choose a License](https://choosealicense.com/) for information about selecting and adding a license.
