# YanzHub UI Library

### Welcome **YANZ | Community**
- **↓** LINK INVITE **↓**
> https://discord.gg/mNGeUVcjKB

**Repository:** https://github.com/lphisv5/YanzHub-Library  
**Current library API version:** `2.3.0`

## Contents

- [Repository files](#repository-files)
- [Updated](#updated)
- [What is included](#what-is-included)
- [Requirements](#requirements)
- [Installation](#installation)
- [Loader script](#loader-script)
- [Quick start](#quick-start)
- [Window API](#window-api)
- [Tab and control API](#tab-and-control-api)
- [Emotes system](#emotes-system)
- [Settings and persistence](#settings-and-persistence)
- [Examples](#examples)
- [Troubleshooting](#troubleshooting)

## Repository files

| File | Purpose |
| --- | --- |
| `library.lua` | Main UI library, window lifecycle, navigation, themes, controls, notifications, settings, and Emotes integration. |
| `emotes-system.lua` | Emotes and animations engine loaded by the main library when the Emotes tab is opened. |
| `examples.lua` | Runnable examples of the public library API and common control patterns. |

Keep the three files at the repository root. The main library loads the Emotes module from the repository's raw `main` URL:

`https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/emotes-system.lua`

---

## Updated

The main library and Emotes module are loaded from the repository's `main` branch. Keep the two files compatible when changing internal interfaces. Review `examples.lua` whenever the public API changes, and update this README to match the implementation.

---

### What is included UI library

- Main window with sidebar navigation and a compact/minimized window state.
- Black and White themes.
- Responsive layout for desktop and smaller screens.
- Built-in sections for General, Raids, Hogyoku, Races, Visuals, Character, Settings, and Emotes.
- Dynamic custom tabs and reusable UI controls.
- Notifications and confirmation dialogs.
- Configurable window title, logo, subtitle, size, and toggle key.
- Settings save, restore, reset, and status inspection.
- Icon lookup through the public library API.
- Cleanup callbacks and connection cleanup when the window is destroyed.

The library supplies the UI framework. Game-specific actions must be connected to their actual implementations by the script using the library. A control appearing in a built-in module tab does not, by itself, mean that an external game action has been implemented.

### Emotes integration

The Emotes browser and its settings are hosted inside YanzHub's **Emotes** tab. The Emotes engine is a separate source module, but it is loaded by the main library and uses the library's native settings and notification adapter.

The current Emotes interface includes:

- **Browse** — browse the emote and animation catalog, search by name, and enter an asset ID.
- **General** — notification preferences, owned-emote page behavior, random source, random mode, and deleted-favorite cleanup.
- **Buttons** — show or hide supported controls and open the HUD editor.
- **Theme** — select and manage themes, and customize wheel, background, and icon appearance.
- **Animation** — manage custom animation sets and their Idle and Movement entries.
- **Page** — manage emote, favorite, and animation profiles/pages.
- **Backup** — export and import Emotes configuration.

The browser also exposes actions for playing and stopping emotes, playing a random entry, reloading catalogs, and controlling supported walk and speed behavior. Wheel-related behavior integrates with Roblox's Emotes menu; it is not a second independent game UI framework.

## Requirements

Run the library in a Roblox Luau environment that provides the executor capabilities used by the scripts.

The standard loading example uses:

- `game:HttpGet()` to download source files.
- `loadstring()` to compile and execute the downloaded Luau source.
- Roblox services and UI APIs used by the library.

Some features depend on optional executor file and asset functions. For example, persistent settings and local caches use file access when supported, while custom image assets can require `writefile()` and `getcustomasset()`. Availability differs between environments. Use `Library:GetSettingsStatus()` to inspect settings file read/write support.

## Installation

1. Download or clone this repository.
2. Keep `library.lua`, `emotes-system.lua`, and `examples.lua` in the repository root.
3. Load `library.lua` from a Luau environment that supports the required loading functions.
4. Open the **Emotes** tab to let the library download and initialize `emotes-system.lua`.

The Emotes module is fetched at runtime from the raw GitHub URL shown above. The environment must be able to reach that URL.

## Loader script

Use this standalone script to download and load the latest `library.lua` from the repository's `main` branch, then create a YanzHub window. Copy it into your supported Luau execution environment:

```lua
local LIBRARY_URL = "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/library.lua"

local function loadYanzHubLibrary()
    local success, source = pcall(function()
        return game:HttpGet(LIBRARY_URL)
    end)

    if not success or type(source) ~= "string" or source == "" then
        error("YanzHub Library: failed to download library.lua")
    end

    local compileSuccess, libraryChunk = pcall(loadstring, source)
    if not compileSuccess or type(libraryChunk) ~= "function" then
        error("YanzHub Library: failed to compile library.lua: " .. tostring(libraryChunk))
    end

    local runSuccess, Library = pcall(libraryChunk)
    if not runSuccess or type(Library) ~= "table" then
        error("YanzHub Library: failed to initialize: " .. tostring(Library))
    end

    return Library
end

local Library = loadYanzHubLibrary()

local Window = Library:CreateWindow({
    Name = "My Hub",
    Author = "My Script",
    Theme = "Black",
    Keybind = Enum.KeyCode.RightShift,
})

local MainTab = Window:CreateTab("Main", {
    Icon = "general",
    Order = 1,
    Select = true,
})

MainTab:CreateSection("Getting Started")

MainTab:CreateButton({
    Name = "Test Library",
    Description = "Verify that the library loaded successfully.",
    ButtonText = "Test",
    Callback = function()
        Window:Notify("YanzHub Library loaded successfully.", "My Hub")
    end,
})
```

**Notes:**
- This loads `library.lua` from the latest commit on `main`; it does not pin a specific version.
- The Emotes module is downloaded separately by the library when its Emotes tab is initialized. Keep `emotes-system.lua` in the repository root.
- The runtime must support `game:HttpGet()`, `loadstring()`, and the Roblox APIs used by the library.
- Run the loader once per execution. The library manages its active window instance.

## Quick start

This is the minimal window setup used by the current public API:

```lua
local LibraryUrl = "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/library.lua"

local source = game:HttpGet(LibraryUrl)
local Library = assert(loadstring(source), "Unable to compile YanzHub Library")()

local Window = Library:CreateWindow({
    Name = "My Hub",
    Author = "My Script",
    Theme = "Black", -- "Black" or "White"
    Keybind = Enum.KeyCode.RightShift,
})

local MainTab = Window:CreateTab("Main", {
    Icon = "general",
    Order = 1,
    Select = true,
})

MainTab:CreateSection("Actions")

MainTab:CreateButton({
    Name = "Test notification",
    Description = "Displays a YanzHub notification.",
    ButtonText = "Run",
    Callback = function()
        Window:Notify("The library is running.", "My Hub")
    end,
})

MainTab:CreateToggle({
    Name = "Example toggle",
    Description = "Connect this callback to your own feature.",
    Default = false,
    Flag = "ExampleToggle",
    Callback = function(enabled)
        print("Example toggle:", enabled)
    end,
})
```

### Window options

The current `CreateWindow(options)` implementation recognizes these options:

| Option | Type | Description |
| --- | --- | --- |
| `Name` | string | Window and hub title. |
| `Logo` | string | Roblox asset ID, supported image URL, or asset URI. |
| `Author` | string | Text displayed beneath the hub title. |
| `Subtitle` | string | Alternate author/subtitle text when `Author` is not supplied. |
| `Size` | UDim2 | Initial window size. |
| `Keybind` | Enum.KeyCode | Initial window toggle key when no saved key is present. |
| `Theme` | string | Initial theme: `"Black"` or `"White"`, when no saved theme is present. |
| `HidePlayerProfile` | boolean | Hides the profile card when set to `true`. |
| `ClearDefaultTabs` | boolean | Removes default module tabs while retaining the permanent Supported Games, Settings, and Emotes entries. |

The library maintains one active API window per execution. Calling `CreateWindow()` again returns the existing window.

## Window API

The returned `Window` object exposes:

| Method | Purpose |
| --- | --- |
| `Window:SetTitle(title)` | Change the hub title. |
| `Window:SetLogo(assetOrUrl)` | Change the hub logo. |
| `Window:SetSubtitle(subtitle)` | Change the author/subtitle text. |
| `Window:SetTheme("Black")` | Switch to the Black or White theme. |
| `Window:Notify(message, title, color, icon)` | Display a notification. A notification options table is also supported. |
| `Window:Dialog(options)` | Open a confirmation dialog. |
| `Window:OnUnload(callback)` | Register cleanup work to run when the window is destroyed or unloaded. |
| `Window:CreateTab(name, options)` | Add a custom tab. |
| `Window:GetTab(name)` | Get a previously created tab. |
| `Window:SelectTab(name)` | Select an existing tab. |
| `Window:Destroy()` | Run unload callbacks, disconnect tracked connections, and destroy the UI. |

## Tab and control API

Create a tab with `Window:CreateTab(name, options)`. The supported tab options are `Icon`, `Order`, and `Select`.

A tab exposes these methods:

| Method | Purpose |
| --- | --- |
| `CreateSection(name)` | Add a section heading. |
| `CreateDivider()` | Add a divider. |
| `CreateButton(options)` | Add a button with a callback. |
| `CreateToggle(options)` | Add a toggle with a callback. |
| `CreateDropdown(options)` | Add a single- or multi-select dropdown. |
| `CreateSlider(options)` | Add a numeric slider. |
| `CreateInput(options)` | Add a text input. |
| `CreateKeybind(options)` | Add a configurable keybind. |
| `CreateColorPicker(options)` | Add a color picker. |
| `CreateParagraph(options)` | Add a title and descriptive text. |
| `CreateLabel(options)` | Add a label and optional description. |
| `GetToggle(name)` | Read a toggle value from the tab. |

### Common control options

Controls accept an options table. The exact options vary by control:

- **Common:** `Name` (or `Title`), `Description`, `Callback`, and `Flag` where supported.
- **Button:** `ButtonText` (or `Label`), `Icon`, and `Compact`.
- **Toggle:** `Default`.
- **Dropdown:** `Options`, `Default`, and `Multi`.
- **Slider:** `Min`, `Max`, `Default`, `Increment` (or `Step`), `Suffix`, `Live`, and `Save`.
- **Input:** `Placeholder`, `Default`, `Numeric`, `ClearOnFocus`, `TriggerOnChanged`, and `Save`.
- **Keybind:** `Default`, `Mode`, `Save`, and `OnChanged`. The supported keybind modes are Press, Toggle, and Hold.
- **Color picker:** `Default` (Color3 or supported hex value) and `Save`.

Controls that return a control object expose methods appropriate to their type, such as `GetValue()`, `SetValue(value)`, `GetSelectedList()`, `SetOptions(options)`, `SetRange(min, max)`, `SetKey(key)`, and `GetHex()`. See `examples.lua` for working examples of the current methods and callback signatures.

### Example: dropdown and slider

```lua
local Mode = MainTab:CreateDropdown({
    Name = "Mode",
    Options = {"Balanced", "Performance", "Quality"},
    Default = "Balanced",
    Callback = function(value)
        print("Selected mode:", value)
    end,
})

local Amount = MainTab:CreateSlider({
    Name = "Amount",
    Min = 0,
    Max = 100,
    Default = 50,
    Increment = 5,
    Suffix = "%",
    Callback = function(value)
        print("Amount:", value)
    end,
})

-- Read or update values later:
print(Mode:GetValue())
Mode:SetValue("Performance")
print(Amount:GetValue())
Amount:SetValue(75)
```

For a multi-select dropdown, set `Multi = true`. Its callback receives the selected-value map and selected-value list.

## Emotes system

The Emotes system initializes when the Emotes tab is opened. The main library creates the native YanzHub adapter and passes it to the Emotes module. This keeps Emotes settings and notifications inside the main YanzHub interface.

### Emotes data and actions

The Emotes module returns a system table used internally by the integration. Its current API includes:

| Method / field | Purpose |
| --- | --- |
| `GetEmotes()` | Get the loaded emote catalog. |
| `GetAnimations()` | Get the loaded animation catalog. |
| `GetOwnedEmotes()` | Get owned emotes exposed by the current character/game data. |
| `GetFavoriteEmotes()` | Get favorite emotes. |
| `GetFavoriteAnimations()` | Get favorite animations. |
| `IsFavoriteEmote(id)` | Check whether an emote is a favorite. |
| `IsFavoriteAnimation(item)` | Check whether an animation is a favorite. |
| `ToggleFavoriteEmote(id, name)` | Toggle an emote favorite. |
| `ToggleFavoriteAnimation(item)` | Toggle an animation favorite. |
| `PlayEmote(id, name)` | Play an emote by ID. |
| `PlayAnimation(item)` | Apply an animation entry. |
| `StopEmote()` | Stop the current emote. |
| `SetSpeed(value)` / `GetSpeed()` | Set or read emote speed. |
| `SetSpeedEnabled(enabled)` / `GetSpeedEnabled()` | Enable or read speed control. |
| `SetWalk(enabled)` / `GetWalk()` | Enable or read emote-walk behavior. |
| `PlayRandom()` | Play a random loaded emote. |
| `ReloadCatalog()` | Reload emote and animation catalogs. |
| `ToggleWheelOverlay()` | Toggle the Roblox Emotes wheel integration. |
| `GetThumbnail(item, isAnimation)` | Resolve a thumbnail URI for an emote or animation item. |

These methods are part of the Emotes module returned to the library integration. They are not methods on the top-level `Library` object.

### Emotes storage

The Emotes module stores its configuration, favorites, animation data, theme data, and cache files through the file functions available in the runtime. The exact files are defined in `emotes-system.lua`. If the environment does not provide the required file functions, persistent local data and cache-dependent behavior may be unavailable.

The Backup tab provides the in-interface export and import workflow for Emotes settings.

## Settings and persistence

The top-level library exposes:

```lua
-- Save the current library settings.
local saved = Library:SaveSettings()

-- Inspect file support and current UI preferences.
local status = Library:GetSettingsStatus()
print("Can read:", status.CanRead)
print("Can write:", status.CanWrite)
print("Theme:", status.Theme)
print("Toggle key:", status.ToggleKey)

-- Reset saved library settings to their defaults.
Library:ResetSettings()

-- Read a control registered with a Flag.
local toggleControl = Library:GetFlag("ExampleToggle")
```

Persistent storage depends on the runtime's supported file functions. If file writing is unavailable, settings may only remain available for the current execution session.

## Examples

Run or inspect [`examples.lua`](./examples.lua) for a complete reference. It demonstrates:

- Loading the library and creating a window.
- Creating tabs and sections.
- Buttons, toggles, dropdowns, sliders, and inputs.
- Keybinds and color pickers.
- Theme and window customization.
- Settings inspection, saving, and resetting.
- Notifications, dialogs, tab selection, and unload cleanup.

The examples are intended as API demonstrations. Replace sample callbacks with the actual implementation of your feature before using them in a production script.

## Troubleshooting

| Problem | Checks |
| --- | --- |
| Library does not load | Confirm that the runtime supports `game:HttpGet()` and `loadstring()`, and that the raw GitHub URL is reachable. |
| Emotes tab does not initialize | Confirm that `emotes-system.lua` exists on the repository's `main` branch and that the runtime can download it. Check the YanzHub notification for download or parse errors. |
| Settings do not persist | Check `Library:GetSettingsStatus()` and verify whether file read/write functions are available. |
| Custom images do not appear | Verify the asset ID or image URL and whether the runtime supports the required custom-asset functions. |
| A game action does nothing | Verify that the callback is connected to a real implementation. UI controls do not automatically implement game-specific behavior. |

---

**Source of truth:** the current implementation in `library.lua`, `emotes-system.lua`, and `examples.lua`.

---
