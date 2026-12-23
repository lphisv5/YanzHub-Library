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
