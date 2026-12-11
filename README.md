# YanzHub UI Library

A customizable Roblox UI library designed for executor-based Luau environments, with a responsive interface for desktop and mobile use.

The repository contains the library implementation and a complete example script demonstrating its public API.

## Welcome to **YANZ**

**↓ LINK INVITE ↓**

> https://discord.gg/mNGeUVcjKB

Join the YANZ Discord community for updates, announcements, support, and discussions.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Repository Structure](#repository-structure)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Window Configuration](#window-configuration)
- [Tabs and Navigation](#tabs-and-navigation)
- [UI Components](#ui-components)
  - [Section](#section)
  - [Divider](#divider)
  - [Button](#button)
  - [Toggle](#toggle)
  - [Dropdown](#dropdown)
  - [Slider](#slider)
  - [Input](#input)
  - [Keybind](#keybind)
  - [Color Picker](#color-picker)
  - [Paragraph](#paragraph)
  - [Label](#label)
- [Control Methods](#control-methods)
- [Window Methods](#window-methods)
- [Notifications and Dialogs](#notifications-and-dialogs)
- [Themes](#themes)
- [Settings and Persistence](#settings-and-persistence)
- [Flags](#flags)
- [Lifecycle Management](#lifecycle-management)
- [Mobile and Desktop Support](#mobile-and-desktop-support)
- [Complete Example](#complete-example)
- [Troubleshooting](#troubleshooting)
- [API Notes and Limitations](#api-notes-and-limitations)

## Overview

YanzHub UI Library provides a window-based interface for organizing Roblox Luau scripts into tabs and interactive controls.

The public API supports common interface elements, callbacks, saved control values, theme customization, notifications, dialogs, and lifecycle cleanup.

The library is implemented in `library.lua`. The `examples.lua` file demonstrates how to initialize the library and use its available components.

## Features

- Responsive window interface for desktop and mobile layouts.
- Black and White themes.
- Configurable window title, subtitle, logo, size, and toggle key.
- Tab navigation with icons, ordering, and subtitles.
- Buttons and interactive controls.
- Single-selection and multi-selection dropdowns.
- Numeric sliders with configurable ranges and increments.
- Text input controls.
- Keybind controls with change callbacks.
- Color picker controls.
- Notifications and confirmation dialogs.
- Control flags for retrieving registered controls.
- Saved settings and settings status inspection.
- Window cleanup and unload callbacks.

## Repository Structure

```text
YanzHub-Library/
├── library.lua
├── examples.lua
└── README.md
```

| File | Description |
|---|---|
| `library.lua` | Core UI library implementation. |
| `examples.lua` | Complete examples for the public API. |
| `README.md` | Documentation and usage reference. |

## Requirements

- A Roblox Luau execution environment.
- An environment capable of loading the library source.
- The executor capabilities required by the features being used.

Some optional features depend on executor-provided functions, such as HTTP requests and local file operations. Availability differs between executors.

The library includes fallback paths for several operations, but no executor-specific capability should be assumed to exist universally.

## Installation

### Method 1: Load from GitHub

Load the current library source directly:

```lua
local Source = game:HttpGet(
    "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/library.lua"
)

local Library = assert(loadstring(Source))()
```

### Method 2: Execute a Local Copy

1. Download `library.lua` from this repository.
2. Load the file using the loading mechanism supported by your environment.
3. Call `CreateWindow` to create your interface.

### Example File

See [examples.lua](examples.lua) for a complete implementation containing all documented component types and their main methods.

## Quick Start

```lua
local Source = game:HttpGet(
    "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/library.lua"
)
local Library = assert(loadstring(Source))()

local Window = Library:CreateWindow({
    Name = "My Hub",
    Author = "My Name",
    Subtitle = "My custom interface",
    Theme = "Black",
    Keybind = Enum.KeyCode.RightShift,
    ClearDefaultTabs = true,
})

local MainTab = Window:CreateTab("Main", {
    Icon = "general",
    Order = 1,
    Subtitle = "Main controls",
})

MainTab:CreateSection("General")

MainTab:CreateButton({
    Name = "Example Button",
    Description = "Runs a callback when clicked.",
    Callback = function()
        Window:Notify("Button clicked!", "My Hub")
    end,
})

MainTab:CreateToggle({
    Name = "Example Toggle",
    Default = false,
    Callback = function(enabled)
        print("Toggle:", enabled)
    end,
})
```

## Window Configuration

Create the main interface with:

```lua
local Window = Library:CreateWindow(options)
```

Supported options:

| Option | Type | Description |
|---|---|---|
| `Name` | string | Window and hub title. |
| `Author` | string | Author text displayed in the interface. |
| `Subtitle` | string | Subtitle or author fallback text. |
| `Logo` | string | Logo asset ID or supported URL. |
| `Theme` | string | Initial theme: `Black` or `White`. |
| `Keybind` | EnumItem | Initial window toggle key. |
| `Size` | UDim2 | Initial window size. |
| `ClearDefaultTabs` | boolean | Removes built-in module tabs while retaining Settings. |
| `ShowSupportedGames` | boolean | Controls visibility of the Supported Games navigation item when clearing default tabs. |
| `HidePlayerProfile` | boolean | Hides the player profile card. |

Example:

```lua
local Window = Library:CreateWindow({
    Name = "My Hub",
    Author = "Developer",
    Subtitle = "Custom UI",
    Theme = "White",
    Keybind = Enum.KeyCode.RightControl,
    Size = UDim2.fromOffset(780, 540),
    ClearDefaultTabs = true,
    ShowSupportedGames = false,
    HidePlayerProfile = true,
})
```

The library returns the existing window if `CreateWindow` is called again while its API window is active. Treat the library as a single-window interface.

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

Available tab methods:

```lua
Window:SelectTab("Main")

local ExistingTab = Window:GetTab("Main")
```

A tab name must be unique. Creating a tab with an already registered name raises an error.

## UI Components

All component creation methods below are called on a tab.

### Section

```lua
Tab:CreateSection("General")
```

Adds a section heading to organize related controls.

### Divider

```lua
Tab:CreateDivider()
```

Adds a visual divider between components.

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
| `Callback` | function | Function called when clicked. |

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
| `Default` | boolean | Initial state. |
| `Flag` | string | Optional control lookup identifier. |
| `Callback` | function | Receives the new boolean state. |

The callback is also scheduled when a toggle is restored in the enabled state.

### Dropdown

Single-selection example:

```lua
local Dropdown = Tab:CreateDropdown({
    Name = "Select Mode",
    Options = {"Default", "Fast", "Quality"},
    Default = "Default",
    Flag = "ModeDropdown",
    Callback = function(value)
        print("Selected:", value)
    end,
})
```

Options can also use separate labels and values:

```lua
Options = {
    {Name = "Balanced", Value = "balanced"},
    {Name = "Performance", Value = "performance"},
}
```

For table entries, the label can be supplied through `Name`, `Label`, `label`, or `Value`; the value can be supplied through `Value`, `value`, or the label/name fields.

#### Multi-Selection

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
- `selectedMap`: a lookup table keyed by selected values.
- `selectedList`: an array of selected values in option order.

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
| `Min` | number | Minimum value. |
| `Max` | number | Maximum value. |
| `Default` | number | Initial value. |
| `Increment` / `Step` | number | Slider increment. |
| `Suffix` | string | Text displayed after the value. |
| `Live` | boolean | Enables live value updates. |
| `Save` | boolean | Enables persistence; defaults to true. |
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

The current implementation accepts an Enum.KeyCode or a resolvable key name as the default. The callback is invoked when the keybind triggers. `OnChanged` receives the newly assigned key code.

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

The default can be a Color3 value or a supported hexadecimal color string.

### Paragraph

```lua
local Paragraph = Tab:CreateParagraph({
    Title = "Information",
    Content = "This is an informational paragraph.",
})
```

The returned object supports:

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
```

A string can also be passed directly:

```lua
Tab:CreateLabel("Status")
```

The returned object supports:

```lua
Label:SetText("Ready", "System initialized.")
Label:SetColor(Color3.fromRGB(100, 220, 140))
```

## Control Methods

Control objects expose methods depending on their component type.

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

### Silent Updates

Where supported, the `silent` argument prevents the control callback from being invoked.

```lua
Toggle:SetValue(true, true)
Slider:SetValue(50, true)
Input:SetValue("Updated", true)
ColorPicker:SetValue(Color3.fromRGB(255, 0, 0), true)
```

Use the methods documented for each component. Not every control implements every method.

## Window Methods

| Method | Description |
|---|---|
| `SetTitle(title)` | Changes the window title. |
| `SetLogo(assetOrUrl)` | Changes the window logo source. |
| `SetSubtitle(subtitle)` | Updates the subtitle text. |
| `SetTheme(themeName)` | Changes the theme to Black or White. |
| `Notify(message, title, accentColor, iconName)` | Displays a notification. |
| `Dialog(options)` | Opens a modal dialog. |
| `OnUnload(callback)` | Registers a cleanup callback. |
| `SelectTab(tabName)` | Selects an existing tab. |
| `GetTab(tabName)` | Returns an existing tab. |
| `CreateTab(name, options)` | Creates a new tab. |
| `Destroy()` | Destroys the window and cleans up tracked resources. |

## Notifications and Dialogs

### Notifications

```lua
Window:Notify("Operation completed.", "My Hub")
```

The notification method also accepts an options table:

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
Window:Dialog({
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
```

Each button can define:
- `Title`: button text.
- `Primary`: primary visual style.
- `Danger`: danger visual style.
- `Callback` or `callback`: action invoked when selected.

The dialog returns an object with a `Close()` method.

## Themes

Two theme names are supported:

```lua
Window:SetTheme("Black")
Window:SetTheme("White")
```

The initial theme can also be passed through the `Theme` window option.

## Settings and Persistence

The library provides settings methods:

```lua
local saved = Library:SaveSettings()
local status = Library:GetSettingsStatus()
Library:ResetSettings()
```

The settings status table contains:

| Field | Description |
|---|---|
| `Version` | Settings schema version. |
| `File` | Settings file name. |
| `CanRead` | Whether a read-file function is available. |
| `CanWrite` | Whether a write-file function is available. |
| `SessionCacheAvailable` | Whether the session cache environment is available. |
| `Theme` | Current theme name. |
| `ToggleKey` | Current window toggle key name. |

The current implementation uses the settings file name `YanzHub_Settings.json` and an executor/session cache fallback.

Persistence depends on the capabilities exposed by the execution environment. If local file functions are unavailable, persistent storage may be limited to the current session.

`ResetSettings()` clears saved control state and restores library defaults. It also displays a notification.

## Flags

A control can be registered with a unique flag:

```lua
local Toggle = Tab:CreateToggle({
    Name = "Example",
    Flag = "ExampleToggle",
    Default = false,
})

local RegisteredControl = Library:GetFlag("ExampleToggle")
```

The library also exposes its flag registry through `Library.Flags`.

Flags are identifiers for retrieving registered control objects. Use unique names to avoid collisions.

## Lifecycle Management

Register cleanup callbacks:

```lua
Window:OnUnload(function()
    print("Perform custom cleanup here.")
end)
```

Destroy the interface:

```lua
Window:Destroy()
```

The library runs registered unload callbacks, disconnects tracked library connections, destroys the UI, and clears its active API window reference.

If your own code creates event connections, register their cleanup through `OnUnload`:

```lua
local connection = SomeEvent:Connect(function()
    print("Event fired")
end)

Window:OnUnload(function()
    if connection.Connected then
        connection:Disconnect()
    end
end)
```

## Mobile and Desktop Support

The library contains responsive UI behavior and a mobile-safe GUI mounting strategy.

The interface attempts to mount through available Roblox or executor GUI containers, with fallback behavior. Input handling and executor capabilities can differ across environments.

Compatibility is not identical across all executors. Test the exact features your script depends on in the target environment.

## Complete Example

The repository's [examples.lua](examples.lua) file is the complete reference implementation.

It demonstrates:

- Window creation and configuration.
- Multiple tabs and sections.
- Every public component creation method.
- Component callbacks.
- Reading and changing control values.
- Dropdown option updates.
- Multi-selection handling.
- Keybind and color picker configuration.
- Theme switching and window branding.
- Notifications and dialogs.
- Settings inspection, saving, and resetting.
- Flag lookup and lifecycle cleanup.

Run the example only after reviewing its contents and confirming that the required execution environment capabilities are available.

## Troubleshooting

### The library does not load

- Confirm that the raw GitHub URL is correct.
- Check whether HTTP requests are supported by the environment.
- Confirm that the returned source is valid Lua text.
- Check executor output for compilation or runtime errors.

### A control callback does not run

- Confirm that the callback is a function.
- Check whether the control was restored from saved settings.
- Check whether the update used a supported silent argument.
- Confirm that the control method matches the component type.

### Settings are not persistent

- Check `GetSettingsStatus()`.
- Confirm that the environment provides the required file functions.
- Check whether the executor permits file access.
- Remember that session-cache fallback is not equivalent to permanent file storage.

### A tab cannot be created

- Tab names must be unique.
- Confirm that the name is a non-empty string.
- Check whether `ClearDefaultTabs` was used and whether the tab already exists.

### The UI does not appear

- Check executor GUI mounting support.
- Confirm that the player and GUI containers are available.
- Review runtime errors and test with a minimal window configuration.

## API Notes and Limitations

- The documented API is based on the implementation in the repository's current `library.lua`.
- The library currently exposes a single active API window.
- `CreateWindow` returns the active window when one already exists.
- `ClearDefaultTabs` retains the built-in Settings page.
- Component methods and callback signatures differ by component type.
- Persistence depends on executor file capabilities.
- The library's internal implementation may change. Re-check the source when upgrading.
- This documentation does not claim universal compatibility with every executor or Roblox environment.

## License

No license file was present in the repository when this documentation was prepared. Unless the repository owner adds a license, the source should not be treated as having an open-source license grant. See [Choose a License](https://choosealicense.com/) for information about selecting and adding a license.
