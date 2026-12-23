-- [ TAB 7: SETTINGS ]
function TabModules.Settings(ctx)
    return {
        Name = "Settings",
        Icon = "settings",
        Group = "System",
        Order = 12,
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
            {
                title = "3D Snow Border",
                description = "Toggle 3D snow & icicles clinging along the GUI borders at all times",
                toggle = true,
                onToggle = function(enabled)
                    ctx.SetSnowBorderEnabled(enabled)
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
