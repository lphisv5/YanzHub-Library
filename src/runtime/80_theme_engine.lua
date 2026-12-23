-- [ LIVE THEME & TRANSPARENT BACKGROUND ENGINE ]
local function SyncWindowSurfaces(animated)
    local isGlass = transparentBgEnabled
    local cardAlpha = GetCardTransparency(false)
    local surfaceAlpha = isGlass and 1 or 0
    local mainAlpha = isGlass and 0.28 or 0
    local mainColor = isGlass and THEME.Canvas or THEME.Sidebar

    local function applyProp(obj, props)
        if animated then
            TweenService:Create(obj, TWEEN_SMOOTH, props):Play()
        else
            for k, v in pairs(props) do
                obj[k] = v
            end
        end
    end

    applyProp(UI.MainFrame, {
        BackgroundColor3 = mainColor,
        BackgroundTransparency = mainAlpha
    })
    applyProp(UI.MainStroke, {Color = THEME.Border})
    applyProp(UI.TopSpecular, {
        BackgroundColor3 = THEME.Accent,
        BackgroundTransparency = THEME.SpecularAlpha
    })

    UpdateCornerSafeSurface(UI.SidebarBg, THEME.Sidebar, animated, surfaceAlpha)
    UpdateCornerSafeSurface(UI.TopBarBg, THEME.TopBar, animated, surfaceAlpha)
    UpdateCornerSafeSurface(UI.ContentBg, THEME.Canvas, animated, surfaceAlpha)

    applyProp(UI.FloatingPill, {
        BackgroundColor3 = THEME.Void,
        BackgroundTransparency = isGlass and 0.22 or 0
    })
    applyProp(UI.PillStroke, {Color = THEME.BorderBright})
    applyProp(UI.PillText, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.PillDot, {BackgroundColor3 = THEME.Success})

    applyProp(UI.SidebarDivider, {BackgroundColor3 = THEME.Border})
    applyProp(UI.LogoBox, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.LogoBoxStroke, {Color = THEME.BorderBright})
    applyProp(UI.BrandTitle, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.BrandAuthor, {TextColor3 = THEME.TextMuted})
    applyProp(UI.BrandBottomLine, {BackgroundColor3 = THEME.Border})
    UI.NavScroll.ScrollBarImageColor3 = THEME.BorderBright

    for _, lbl in ipairs(navSectionLabels) do
        applyProp(lbl, {TextColor3 = THEME.TextMuted})
    end

    applyProp(UI.ProfileCard, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.ProfileStroke, {Color = THEME.Border})
    applyProp(UI.AvatarFrame, {BackgroundColor3 = THEME.Elevated})
    applyProp(UI.OnlineDot, {BackgroundColor3 = THEME.Success})
    applyProp(UI.OnlineDotStroke, {Color = THEME.Card})
    applyProp(UI.PlayerNameLabel, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.KeybindHintLabel, {TextColor3 = THEME.TextMuted})

    applyProp(UI.TopBarDivider, {BackgroundColor3 = THEME.Border})
    applyProp(UI.ActiveTabHeaderLabel, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.SearchBoxFrame, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.SearchStroke, {Color = THEME.Border})
    IconEngine.SetColor(UI.SearchIcon, THEME.TextMuted, animated)
    UI.SearchInput.PlaceholderColor3 = THEME.TextMuted
    applyProp(UI.SearchInput, {TextColor3 = THEME.TextPrimary})

    IconEngine.SetColor(UI.MinimizeIcon, THEME.TextSecondary, animated)
    IconEngine.SetColor(UI.MaximizeIcon, THEME.TextSecondary, animated)
    IconEngine.SetColor(UI.CloseIcon, THEME.TextSecondary, animated)
    UI.MinimizeStroke.Color = THEME.BorderBright
    UI.MaximizeStroke.Color = THEME.BorderBright
    UI.CloseStroke.Color = THEME.Danger

    applyProp(UI.PageTitleLabel, {TextColor3 = THEME.TextPrimary})
    UI.PageScroll.ScrollBarImageColor3 = THEME.BorderBright

    applyProp(UI.GamesTitle, {TextColor3 = THEME.TextPrimary})
    applyProp(UI.RefreshBtn, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = cardAlpha
    })
    applyProp(UI.RefreshStroke, {Color = THEME.Border})
    IconEngine.SetColor(UI.RefreshIcon, THEME.TextSecondary, animated)
    UI.GamesScroll.ScrollBarImageColor3 = THEME.BorderBright
    UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary

    UI.ResizeHandle.BackgroundColor3 = THEME.CardHover
    IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, animated)
    UI.ResizeSizePill.BackgroundColor3 = THEME.Void
    UI.ResizeSizePill.TextColor3 = THEME.TextPrimary
    UI.ResizePillStroke.Color = THEME.BorderBright

    for _, child in ipairs(UI.PageScroll:GetChildren()) do
        if (child:IsA("TextButton") or child:IsA("Frame")) and child.Name:sub(1, 4) == "Row_" then
            applyProp(child, {
                BackgroundColor3 = THEME.Card,
                BackgroundTransparency = cardAlpha
            })
        end
    end
    for _, child in ipairs(UI.GamesScroll:GetChildren()) do
        if child:IsA("Frame") and child.Name:find("GameCard_") then
            applyProp(child, {
                BackgroundColor3 = THEME.Card,
                BackgroundTransparency = cardAlpha
            })
        end
    end

    SetSidebarSelection(currentSidebarTarget)
end

SetTransparentBackground = function(enabled, silent)
    transparentBgEnabled = (enabled == true)
    SyncWindowSurfaces(not silent)
    if not silent then
        ShowNotification(
            transparentBgEnabled and "Transparent glass background enabled." or "Solid background restored.",
            "Settings",
            transparentBgEnabled and THEME.Success or THEME.TextSecondary
        )
        if SaveSettings then
            SaveSettings()
        end
    end
end

ApplyTheme = function(themeName, notifyUser, skipSave)
    local palette = THEMES[themeName]
    if not palette then return end

    currentThemeName = themeName
    for k, v in pairs(palette) do
        THEME[k] = v
    end

    SyncWindowSurfaces(not skipSave)

    if Winter3D then
        Winter3D.UpdateTheme(themeName)
    end

    if isGamesPanelOpen then
        if apiLoaded then
            RenderGameCards(UI.SearchInput.Text)
        end
    else
        RenderCurrentPage(UI.SearchInput.Text)
    end

    if not skipSave and SaveSettings then
        SaveSettings()
    end

    if notifyUser then
        ShowNotification("Switched to " .. themeName .. " theme.", "Settings", THEME.Accent)
    end
end

-- [ RESTORE SAVED UI PREFERENCES & INITIALIZE DEFAULT VIEW ]
do
    local ui = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}

    if type(ui.ToggleKey) == "string" then
        local okKey, savedKey = pcall(function()
            return Enum.KeyCode[ui.ToggleKey]
        end)
        if okKey and typeof(savedKey) == "EnumItem" and savedKey.EnumType == Enum.KeyCode and savedKey ~= Enum.KeyCode.Unknown then
            windowToggleKey = savedKey
            if UI.KeybindHintLabel then
                UI.KeybindHintLabel.Text = savedKey.Name
            end
        end
    end

    if type(ui.Theme) == "string" and THEMES[ui.Theme] then
        ApplyTheme(ui.Theme, false, true)
    end

    if ui.TransparentBackground == true then
        toggleStates["Settings:Transparent Background"] = true
        SetTransparentBackground(true, true)
    end

    if Winter3D then
        if ui.SnowBank == true then
            toggleStates["Settings:3D Snow Bank"] = true
            Winter3D.SetSnowBankEnabled(true, true)
        end
        if ui.FallingSnow == true then
            toggleStates["Settings:3D Falling Snow"] = true
            Winter3D.SetSnowfallEnabled(true, true)
        end
        if ui.Snowman == true then
            toggleStates["Settings:3D Snowman"] = true
            Winter3D.SetSnowmanEnabled(true, true)
        end
        if ui.SnowBorder == true then
            toggleStates["Settings:3D Snow Border"] = true
            Winter3D.SetSnowBorderEnabled(true, true)
        end
    end

    if ui.DisableNotifications == true then
        toggleStates["Settings:Disable Notifications"] = true
        SetNotificationsDisabled(true, true)
    end
end

ShowPage("Races")
ShowNotification("YanzHub loaded. Press " .. windowToggleKey.Name .. " to toggle.", "YanzHub", THEME.Accent)
