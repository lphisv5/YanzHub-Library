local UI = {}

-- [ MAIN WINDOW CONTAINER ]
local savedWindowSize = DEFAULT_SIZE
local savedWindowPos = UDim2.new(0.5, 0, 0.5, 0)
local UpdateResponsiveTopBar

UI.MainFrame = Instance.new("Frame")
UI.MainFrame.Name = "MainFrame"
UI.MainFrame.Parent = YanzHubUI
UI.MainFrame.BackgroundColor3 = THEME.Sidebar
UI.MainFrame.BackgroundTransparency = 0
UI.MainFrame.BorderSizePixel = 0
UI.MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
UI.MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
UI.MainFrame.Size = DEFAULT_SIZE
UI.MainFrame.ClipsDescendants = true
UI.MainFrame.ZIndex = 1

do
    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, WINDOW_RADIUS)
    MainCorner.Parent = UI.MainFrame
end

UI.MainStroke = Instance.new("UIStroke")
UI.MainStroke.Parent = UI.MainFrame
UI.MainStroke.Color = THEME.Border
UI.MainStroke.Thickness = 1
UI.MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

UI.TopSpecular = Instance.new("Frame")
UI.TopSpecular.Name = "TopSpecular"
UI.TopSpecular.Parent = UI.MainFrame
UI.TopSpecular.BackgroundColor3 = THEME.Accent
UI.TopSpecular.BackgroundTransparency = THEME.SpecularAlpha
UI.TopSpecular.BorderSizePixel = 0
UI.TopSpecular.Position = UDim2.new(0, WINDOW_RADIUS + 18, 0, 0)
UI.TopSpecular.Size = UDim2.new(1, -(WINDOW_RADIUS + 18) * 2, 0, 1)
UI.TopSpecular.ZIndex = 25

do
    local TopSpecularGrad = Instance.new("UIGradient")
    TopSpecularGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    TopSpecularGrad.Parent = UI.TopSpecular
end

UI.UIScale = Instance.new("UIScale")
UI.UIScale.Parent = UI.MainFrame

local isWindowMaximized = false
local targetScaleValue = 1.0

local function UpdateAutoScaler()
    if isWindowMaximized then
        UI.UIScale.Scale = 1
        if UpdateResponsiveTopBar then
            UpdateResponsiveTopBar()
        end
        return
    end
    local viewport = GetViewportSize()
    local availableW = math.max(viewport.X - 28, 1)
    local availableH = math.max(viewport.Y - 36, 1)
    local refW = math.max(savedWindowSize.X.Offset, MIN_WINDOW_WIDTH)
    local refH = math.max(savedWindowSize.Y.Offset, MIN_WINDOW_HEIGHT)
    targetScaleValue = math.clamp(math.min(availableW / refW, availableH / refH), 0.38, 1)
    UI.UIScale.Scale = targetScaleValue
    if UpdateResponsiveTopBar then
        UpdateResponsiveTopBar()
    end
end

do
    local camConn = nil
    local function bindCameraViewport(cam)
        if camConn then
            pcall(function() camConn:Disconnect() end)
            camConn = nil
        end
        if cam then
            camConn = TrackConnection(cam:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateAutoScaler))
        end
        UpdateAutoScaler()
    end
    bindCameraViewport(workspace.CurrentCamera)
    TrackConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        bindCameraViewport(workspace.CurrentCamera)
    end))
end
UpdateAutoScaler()

UI.UIScale.Scale = 0.01
TweenService:Create(UI.UIScale, TWEEN_SPRING, {Scale = targetScaleValue}):Play()

-- [ FLOATING MINIMIZED PILL BUTTON ]
UI.FloatingPill = Instance.new("TextButton")
UI.FloatingPill.Name = "FloatingPill"
UI.FloatingPill.Parent = YanzHubUI
UI.FloatingPill.BackgroundColor3 = THEME.Void
UI.FloatingPill.AnchorPoint = Vector2.new(0.5, 0)
UI.FloatingPill.Position = UDim2.new(0.5, 0, 0, 16)
UI.FloatingPill.Size = UDim2.new(0, 134, 0, 36)
UI.FloatingPill.Text = ""
UI.FloatingPill.AutoButtonColor = false
UI.FloatingPill.Visible = false
UI.FloatingPill.ZIndex = 100

do
    local PillCorner = Instance.new("UICorner")
    PillCorner.CornerRadius = UDim.new(1, 0)
    PillCorner.Parent = UI.FloatingPill
end

UI.PillStroke = Instance.new("UIStroke")
UI.PillStroke.Parent = UI.FloatingPill
UI.PillStroke.Color = THEME.BorderBright
UI.PillStroke.Thickness = 1

UI.PillIcon = Instance.new("ImageLabel")
UI.PillIcon.Name = "PillLogo"
UI.PillIcon.Parent = UI.FloatingPill
UI.PillIcon.BackgroundTransparency = 1
UI.PillIcon.BorderSizePixel = 0
UI.PillIcon.AnchorPoint = Vector2.new(0, 0.5)
UI.PillIcon.Position = UDim2.new(0, 8, 0.5, 0)
UI.PillIcon.Size = UDim2.new(0, 22, 0, 22)
UI.PillIcon.ScaleType = Enum.ScaleType.Fit
UI.PillIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
UI.PillIcon.ZIndex = 101

do
    local PillIconCorner = Instance.new("UICorner")
    PillIconCorner.CornerRadius = UDim.new(1, 0)
    PillIconCorner.Parent = UI.PillIcon
end

Assets.RegisterHubLogo(UI.PillIcon)

UI.PillText = Instance.new("TextLabel")
UI.PillText.Parent = UI.FloatingPill
UI.PillText.BackgroundTransparency = 1
UI.PillText.Position = UDim2.new(0, 35, 0, 0)
UI.PillText.Size = UDim2.new(1, -56, 1, 0)
UI.PillText.Font = Enum.Font.GothamBold
UI.PillText.Text = "YanzHub"
UI.PillText.TextColor3 = THEME.TextPrimary
UI.PillText.TextSize = 12
UI.PillText.TextXAlignment = Enum.TextXAlignment.Left
UI.PillText.ZIndex = 101

UI.PillDot = Instance.new("Frame")
UI.PillDot.Parent = UI.FloatingPill
UI.PillDot.BackgroundColor3 = THEME.Success
UI.PillDot.AnchorPoint = Vector2.new(1, 0.5)
UI.PillDot.Position = UDim2.new(1, -13, 0.5, 0)
UI.PillDot.Size = UDim2.new(0, 6, 0, 6)
UI.PillDot.ZIndex = 101

do
    local PillDotCorner = Instance.new("UICorner")
    PillDotCorner.CornerRadius = UDim.new(1, 0)
    PillDotCorner.Parent = UI.PillDot
end

UI.FloatingPill.MouseEnter:Connect(function()
    TweenService:Create(UI.FloatingPill, TWEEN_FAST, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = transparentBgEnabled and 0.12 or 0
    }):Play()
    TweenService:Create(UI.PillStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
end)
UI.FloatingPill.MouseLeave:Connect(function()
    TweenService:Create(UI.FloatingPill, TWEEN_FAST, {
        BackgroundColor3 = THEME.Void,
        BackgroundTransparency = transparentBgEnabled and 0.22 or 0
    }):Play()
    TweenService:Create(UI.PillStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
end)

local function ToggleGuiState()
    isGuiVisible = not isGuiVisible
    if isGuiVisible then
        UI.FloatingPill.Visible = false
        UI.MainFrame.Visible = true
        TweenService:Create(UI.UIScale, TWEEN_SPRING, {
            Scale = isWindowMaximized and 1 or targetScaleValue
        }):Play()
    else
        local shrink = TweenService:Create(UI.UIScale, TWEEN_SMOOTH, {Scale = 0.01})
        shrink:Play()
        shrink.Completed:Connect(function()
            if not isGuiVisible then
                UI.MainFrame.Visible = false
                UI.FloatingPill.Visible = true
            end
        end)
    end
end

UI.FloatingPill.MouseButton1Click:Connect(ToggleGuiState)

TrackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if isCapturingWindowToggleKey then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            windowToggleKey = input.KeyCode
            if UI.KeybindHintLabel then
                UI.KeybindHintLabel.Text = windowToggleKey.Name
            end
            if keybindValueLabel and keybindValueLabel.Parent then
                keybindValueLabel.Text = windowToggleKey.Name
            end
            isCapturingWindowToggleKey = false
            if SaveSettings then
                SaveSettings()
            end
            ShowNotification("GUI toggle key changed to " .. windowToggleKey.Name .. ".", "Settings", THEME.Success)
        end
        return
    end

    if ConfigStore.capturingKeybind then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            local cap = ConfigStore.capturingKeybind
            ConfigStore.capturingKeybind = nil
            local newKey = nil
            if input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Backspace then
                newKey = input.KeyCode
            end
            if type(cap.onCaptured) == "function" then
                cap.onCaptured(newKey)
            end
        end
        return
    end

    if gameProcessed then return end

    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == windowToggleKey then
        ToggleGuiState()
        return
    end

    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
        for _, kb in ipairs(ConfigStore.customKeybinds) do
            local kbDisabled = kb.item and (kb.item.locked == true or kb.item.hidden == true)
            if not kbDisabled and kb.keyCode and kb.keyCode == input.KeyCode then
                local mode = kb.mode or "Press"
                if mode == "Toggle" then
                    kb.active = not kb.active
                    if type(kb.syncVisual) == "function" then
                        kb.syncVisual()
                    end
                    if type(kb.onTrigger) == "function" then
                        task.spawn(kb.onTrigger, kb.active, kb.keyCode)
                    end
                elseif mode == "Hold" then
                    if not kb.active then
                        kb.active = true
                        if type(kb.syncVisual) == "function" then
                            kb.syncVisual()
                        end
                        if type(kb.onTrigger) == "function" then
                            task.spawn(kb.onTrigger, true, kb.keyCode)
                        end
                    end
                else
                    if type(kb.onTrigger) == "function" then
                        task.spawn(kb.onTrigger, kb.keyCode)
                    end
                end
            end
        end
    end
end))

TrackConnection(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    for _, kb in ipairs(ConfigStore.customKeybinds) do
        if kb.mode == "Hold" and kb.active and kb.keyCode == input.KeyCode then
            kb.active = false
            if type(kb.syncVisual) == "function" then
                kb.syncVisual()
            end
            if type(kb.onTrigger) == "function" then
                task.spawn(kb.onTrigger, false, kb.keyCode)
            end
        end
    end
end))

-- [ LEFT SIDEBAR NAVIGATION ]
UI.Sidebar = Instance.new("Frame")
UI.Sidebar.Name = "Sidebar"
UI.Sidebar.Parent = UI.MainFrame
UI.Sidebar.BackgroundTransparency = 1
UI.Sidebar.BorderSizePixel = 0
UI.Sidebar.Position = UDim2.new(0, 0, 0, 0)
UI.Sidebar.Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0)
UI.Sidebar.ZIndex = 4

UI.SidebarBg = CreateCornerSafeSurface(UI.Sidebar, THEME.Sidebar, WINDOW_RADIUS, {
    TL = true,
    TR = false,
    BL = true,
    BR = false,
}, 2)

UI.SidebarDivider = Instance.new("Frame")
UI.SidebarDivider.Parent = UI.Sidebar
UI.SidebarDivider.BackgroundColor3 = THEME.Border
UI.SidebarDivider.BorderSizePixel = 0
UI.SidebarDivider.Position = UDim2.new(1, -1, 0, 0)
UI.SidebarDivider.Size = UDim2.new(0, 1, 1, 0)
UI.SidebarDivider.ZIndex = 6

UI.BrandHeader = Instance.new("Frame")
UI.BrandHeader.Name = "BrandHeader"
UI.BrandHeader.Parent = UI.Sidebar
UI.BrandHeader.BackgroundTransparency = 1
UI.BrandHeader.Size = UDim2.new(1, 0, 0, 64)
UI.BrandHeader.Active = true
UI.BrandHeader.ZIndex = 5

UI.LogoBox = Instance.new("Frame")
UI.LogoBox.Parent = UI.BrandHeader
UI.LogoBox.BackgroundColor3 = THEME.Card
UI.LogoBox.Position = UDim2.new(0, 16, 0.5, -16)
UI.LogoBox.Size = UDim2.new(0, 32, 0, 32)
UI.LogoBox.ZIndex = 6

do
    local LogoBoxCorner = Instance.new("UICorner")
    LogoBoxCorner.CornerRadius = UDim.new(0, 8)
    LogoBoxCorner.Parent = UI.LogoBox
end

UI.LogoBoxStroke = Instance.new("UIStroke")
UI.LogoBoxStroke.Color = THEME.BorderBright
UI.LogoBoxStroke.Thickness = 1
UI.LogoBoxStroke.Parent = UI.LogoBox

UI.BrandIcon = Instance.new("ImageLabel")
UI.BrandIcon.Name = "BrandLogo"
UI.BrandIcon.Parent = UI.LogoBox
UI.BrandIcon.BackgroundTransparency = 1
UI.BrandIcon.BorderSizePixel = 0
UI.BrandIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.BrandIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
UI.BrandIcon.Size = UDim2.new(1, -4, 1, -4)
UI.BrandIcon.ScaleType = Enum.ScaleType.Fit
UI.BrandIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
UI.BrandIcon.ZIndex = 7

do
    local BrandIconCorner = Instance.new("UICorner")
    BrandIconCorner.CornerRadius = UDim.new(0, 6)
    BrandIconCorner.Parent = UI.BrandIcon
end

Assets.RegisterHubLogo(UI.BrandIcon)

UI.BrandTitle = Instance.new("TextLabel")
UI.BrandTitle.Parent = UI.BrandHeader
UI.BrandTitle.BackgroundTransparency = 1
UI.BrandTitle.Position = UDim2.new(0, 58, 0, 15)
UI.BrandTitle.Size = UDim2.new(1, -68, 0, 17)
UI.BrandTitle.Font = Enum.Font.GothamBold
UI.BrandTitle.Text = "YanzHub"
UI.BrandTitle.TextColor3 = THEME.TextPrimary
UI.BrandTitle.TextSize = 14
UI.BrandTitle.TextXAlignment = Enum.TextXAlignment.Left
UI.BrandTitle.ZIndex = 6

UI.BrandAuthor = Instance.new("TextLabel")
UI.BrandAuthor.Parent = UI.BrandHeader
UI.BrandAuthor.BackgroundTransparency = 1
UI.BrandAuthor.Position = UDim2.new(0, 58, 0, 34)
UI.BrandAuthor.Size = UDim2.new(1, -66, 0, 14)
UI.BrandAuthor.Font = Enum.Font.Gotham
UI.BrandAuthor.Text = "By _lphisv5 • ! YANZ"
UI.BrandAuthor.TextColor3 = THEME.TextMuted
UI.BrandAuthor.TextSize = 10
UI.BrandAuthor.TextXAlignment = Enum.TextXAlignment.Left
UI.BrandAuthor.TextTruncate = Enum.TextTruncate.AtEnd
UI.BrandAuthor.ZIndex = 6

UI.BrandBottomLine = Instance.new("Frame")
UI.BrandBottomLine.Parent = UI.BrandHeader
UI.BrandBottomLine.BackgroundColor3 = THEME.Border
UI.BrandBottomLine.BorderSizePixel = 0
UI.BrandBottomLine.Position = UDim2.new(0, 14, 1, -1)
UI.BrandBottomLine.Size = UDim2.new(1, -28, 0, 1)
UI.BrandBottomLine.ZIndex = 6

UI.NavScroll = Instance.new("ScrollingFrame")
UI.NavScroll.Name = "NavScroll"
UI.NavScroll.Parent = UI.Sidebar
UI.NavScroll.BackgroundTransparency = 1
UI.NavScroll.BorderSizePixel = 0
UI.NavScroll.Position = UDim2.new(0, 0, 0, 72)
UI.NavScroll.Size = UDim2.new(1, -1, 1, -142)
UI.NavScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.NavScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.NavScroll.ScrollBarThickness = 2
UI.NavScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.NavScroll.ZIndex = 5

do
    local NavLayout = Instance.new("UIListLayout")
    NavLayout.Parent = UI.NavScroll
    NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
    NavLayout.Padding = UDim.new(0, 3)

    local NavPadding = Instance.new("UIPadding")
    NavPadding.Parent = UI.NavScroll
    NavPadding.PaddingLeft = UDim.new(0, 10)
    NavPadding.PaddingRight = UDim.new(0, 10)
    NavPadding.PaddingBottom = UDim.new(0, 10)
end

local navSectionLabels = {}
local function CreateNavSectionTitle(text, order)
    local lbl = Instance.new("TextLabel")
    lbl.Name = "NavGroup_" .. text
    lbl.LayoutOrder = order
    lbl.Parent = UI.NavScroll
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, 0, 0, 22)
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = "  " .. string.upper(text)
    lbl.TextColor3 = THEME.TextMuted
    lbl.TextSize = 9
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Bottom
    lbl.ZIndex = 6
    table.insert(navSectionLabels, lbl)
    return lbl
end

local function CreateNavItem(name, iconName, order)
    local btn = Instance.new("TextButton")
    btn.Name = "Nav_" .. name
    btn.LayoutOrder = order
    btn.Parent = UI.NavScroll
    btn.BackgroundColor3 = THEME.ActiveTab
    btn.BackgroundTransparency = 1
    btn.BorderSizePixel = 0
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 6

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Name = "Stroke"
    stroke.Color = THEME.Border
    stroke.Thickness = 1
    stroke.Transparency = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = btn

    local pill = Instance.new("Frame")
    pill.Name = "ActiveBar"
    pill.Parent = btn
    pill.BackgroundColor3 = THEME.Accent
    pill.BorderSizePixel = 0
    pill.AnchorPoint = Vector2.new(0, 0.5)
    pill.Position = UDim2.new(0, 0, 0.5, 0)
    pill.Size = UDim2.new(0, 3, 0, 0)
    pill.ZIndex = 7

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(1, 0)
    pillCorner.Parent = pill

    local isImageIcon = false
    local resolvedIconAsset = nil
    local iconStr = type(iconName) == "string" and iconName or ""
    if iconStr ~= "" then
        if string.match(iconStr, "^rbxassetid://") or string.match(iconStr, "^rbxthumb://") then
            isImageIcon = true
            resolvedIconAsset = iconStr
        elseif string.match(iconStr, "^%d+$") then
            isImageIcon = true
            resolvedIconAsset = "rbxassetid://" .. iconStr
        end
    end

    local icon
    if isImageIcon then
        icon = Instance.new("ImageLabel")
        icon.Name = "TabImageIcon"
        icon.Parent = btn
        icon.BackgroundTransparency = 1
        icon.BorderSizePixel = 0
        icon.AnchorPoint = Vector2.new(0, 0.5)
        icon.Position = UDim2.new(0, 11, 0.5, 0)
        icon.Size = UDim2.new(0, 16, 0, 16)
        icon.Image = resolvedIconAsset
        icon.ImageColor3 = THEME.TextSecondary
        icon.ScaleType = Enum.ScaleType.Fit
        icon.ZIndex = 7
    else
        icon = IconEngine.Create(iconName, btn, 15, THEME.TextSecondary, 7)
        icon.AnchorPoint = Vector2.new(0, 0.5)
        icon.Position = UDim2.new(0, 12, 0.5, 0)
    end

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.Parent = btn
    label.BackgroundTransparency = 1
    label.Position = UDim2.new(0, 36, 0, 0)
    label.Size = UDim2.new(1, -46, 1, 0)
    label.Font = Enum.Font.GothamMedium
    label.Text = name
    label.TextColor3 = THEME.TextSecondary
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 7

    btn:SetAttribute("Selected", false)

    local function tintNavIcon(col, animated)
        if isImageIcon then
            if animated then
                TweenService:Create(icon, TWEEN_FAST, {ImageColor3 = col}):Play()
            else
                icon.ImageColor3 = col
            end
        else
            IconEngine.SetColor(icon, col, animated)
        end
    end

    btn.MouseEnter:Connect(function()
        if not btn:GetAttribute("Selected") then
            TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 0.45, BackgroundColor3 = THEME.Card}):Play()
            TweenService:Create(label, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
            tintNavIcon(THEME.TextPrimary, true)
        end
    end)

    btn.MouseLeave:Connect(function()
        if not btn:GetAttribute("Selected") then
            TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
            TweenService:Create(label, TWEEN_FAST, {TextColor3 = THEME.TextSecondary}):Play()
            tintNavIcon(THEME.TextSecondary, true)
        end
    end)

    return {
        Button = btn,
        Name = name,
        Icon = icon,
        IsImageIcon = isImageIcon,
        TintIcon = tintNavIcon,
        Label = label,
        ActiveBar = pill,
        Stroke = stroke
    }
end

UI.ProfileCard = Instance.new("Frame")
UI.ProfileCard.Name = "ProfileCard"
UI.ProfileCard.Parent = UI.Sidebar
UI.ProfileCard.BackgroundColor3 = THEME.Card
UI.ProfileCard.Position = UDim2.new(0, 10, 1, -60)
UI.ProfileCard.Size = UDim2.new(1, -21, 0, 48)
UI.ProfileCard.ZIndex = 6

do
    local ProfileCorner = Instance.new("UICorner")
    ProfileCorner.CornerRadius = UDim.new(0, 9)
    ProfileCorner.Parent = UI.ProfileCard
end

UI.ProfileStroke = Instance.new("UIStroke")
UI.ProfileStroke.Color = THEME.Border
UI.ProfileStroke.Thickness = 1
UI.ProfileStroke.Parent = UI.ProfileCard

UI.AvatarFrame = Instance.new("Frame")
UI.AvatarFrame.Parent = UI.ProfileCard
UI.AvatarFrame.BackgroundColor3 = THEME.Elevated
UI.AvatarFrame.Position = UDim2.new(0, 8, 0.5, -15)
UI.AvatarFrame.Size = UDim2.new(0, 30, 0, 30)
UI.AvatarFrame.ZIndex = 7

do
    local AvatarCorner = Instance.new("UICorner")
    AvatarCorner.CornerRadius = UDim.new(1, 0)
    AvatarCorner.Parent = UI.AvatarFrame

    local AvatarImg = Instance.new("ImageLabel")
    AvatarImg.Parent = UI.AvatarFrame
    AvatarImg.BackgroundTransparency = 1
    AvatarImg.Size = UDim2.new(1, 0, 1, 0)
    AvatarImg.ScaleType = Enum.ScaleType.Crop
    AvatarImg.ZIndex = 8
    if LocalPlayer and LocalPlayer.UserId and LocalPlayer.UserId > 0 then
        AvatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100"
    end

    local AvatarImgCorner = Instance.new("UICorner")
    AvatarImgCorner.CornerRadius = UDim.new(1, 0)
    AvatarImgCorner.Parent = AvatarImg
end

UI.OnlineDot = Instance.new("Frame")
UI.OnlineDot.Parent = UI.AvatarFrame
UI.OnlineDot.BackgroundColor3 = THEME.Success
UI.OnlineDot.Position = UDim2.new(1, -7, 1, -7)
UI.OnlineDot.Size = UDim2.new(0, 8, 0, 8)
UI.OnlineDot.ZIndex = 9

do
    local OnlineDotCorner = Instance.new("UICorner")
    OnlineDotCorner.CornerRadius = UDim.new(1, 0)
    OnlineDotCorner.Parent = UI.OnlineDot
end

UI.OnlineDotStroke = Instance.new("UIStroke")
UI.OnlineDotStroke.Color = THEME.Card
UI.OnlineDotStroke.Thickness = 1.5
UI.OnlineDotStroke.Parent = UI.OnlineDot

UI.PlayerNameLabel = Instance.new("TextLabel")
UI.PlayerNameLabel.Parent = UI.ProfileCard
UI.PlayerNameLabel.BackgroundTransparency = 1
UI.PlayerNameLabel.Position = UDim2.new(0, 46, 0, 8)
UI.PlayerNameLabel.Size = UDim2.new(1, -54, 0, 16)
UI.PlayerNameLabel.Font = Enum.Font.GothamBold
UI.PlayerNameLabel.Text = (LocalPlayer and LocalPlayer.DisplayName) or "Player"
UI.PlayerNameLabel.TextColor3 = THEME.TextPrimary
UI.PlayerNameLabel.TextSize = 11
UI.PlayerNameLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.PlayerNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
UI.PlayerNameLabel.ZIndex = 7

UI.KeybindHintLabel = Instance.new("TextLabel")
UI.KeybindHintLabel.Parent = UI.ProfileCard
UI.KeybindHintLabel.BackgroundTransparency = 1
UI.KeybindHintLabel.Position = UDim2.new(0, 46, 0, 25)
UI.KeybindHintLabel.Size = UDim2.new(1, -54, 0, 14)
UI.KeybindHintLabel.Font = Enum.Font.Gotham
UI.KeybindHintLabel.Text = "RightShift"
UI.KeybindHintLabel.TextColor3 = THEME.TextMuted
UI.KeybindHintLabel.TextSize = 10
UI.KeybindHintLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.KeybindHintLabel.ZIndex = 7

-- [ TOP HEADER BAR ]
UI.TopBar = Instance.new("Frame")
UI.TopBar.Name = "TopBar"
UI.TopBar.Parent = UI.MainFrame
UI.TopBar.BackgroundTransparency = 1
UI.TopBar.BorderSizePixel = 0
UI.TopBar.Position = UDim2.new(0, SIDEBAR_WIDTH, 0, 0)
UI.TopBar.Size = UDim2.new(1, -SIDEBAR_WIDTH, 0, HEADER_HEIGHT)
UI.TopBar.Active = true
UI.TopBar.ZIndex = 5

UI.TopBarBg = CreateCornerSafeSurface(UI.TopBar, THEME.TopBar, WINDOW_RADIUS, {
    TL = false,
    TR = true,
    BL = false,
    BR = false,
}, 2)

UI.TopBarDivider = Instance.new("Frame")
UI.TopBarDivider.Parent = UI.TopBar
UI.TopBarDivider.BackgroundColor3 = THEME.Border
UI.TopBarDivider.BorderSizePixel = 0
UI.TopBarDivider.Position = UDim2.new(0, 0, 1, -1)
UI.TopBarDivider.Size = UDim2.new(1, 0, 0, 1)
UI.TopBarDivider.ZIndex = 6

UI.ActiveTabHeaderLabel = Instance.new("TextLabel")
UI.ActiveTabHeaderLabel.Name = "ActiveTabHeaderLabel"
UI.ActiveTabHeaderLabel.Parent = UI.TopBar
UI.ActiveTabHeaderLabel.BackgroundTransparency = 1
UI.ActiveTabHeaderLabel.Position = UDim2.new(0, 20, 0, 0)
UI.ActiveTabHeaderLabel.Size = UDim2.new(1, -340, 1, 0)
UI.ActiveTabHeaderLabel.Font = Enum.Font.GothamBold
UI.ActiveTabHeaderLabel.Text = "Races"
UI.ActiveTabHeaderLabel.TextColor3 = THEME.TextPrimary
UI.ActiveTabHeaderLabel.TextSize = 13
UI.ActiveTabHeaderLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.ActiveTabHeaderLabel.TextTruncate = Enum.TextTruncate.AtEnd
UI.ActiveTabHeaderLabel.ZIndex = 6

UI.SearchBoxFrame = Instance.new("Frame")
UI.SearchBoxFrame.Name = "SearchBoxFrame"
UI.SearchBoxFrame.Parent = UI.TopBar
UI.SearchBoxFrame.BackgroundColor3 = THEME.Card
UI.SearchBoxFrame.AnchorPoint = Vector2.new(1, 0.5)
UI.SearchBoxFrame.Position = UDim2.new(1, -124, 0.5, 0)
UI.SearchBoxFrame.Size = UDim2.new(0, 190, 0, 30)
UI.SearchBoxFrame.ZIndex = 6

do
    local SearchCorner = Instance.new("UICorner")
    SearchCorner.CornerRadius = UDim.new(0, 7)
    SearchCorner.Parent = UI.SearchBoxFrame
end

UI.SearchStroke = Instance.new("UIStroke")
UI.SearchStroke.Color = THEME.Border
UI.SearchStroke.Thickness = 1
UI.SearchStroke.Parent = UI.SearchBoxFrame

UI.SearchIcon = IconEngine.Create("search", UI.SearchBoxFrame, 13, THEME.TextMuted, 7)
UI.SearchIcon.AnchorPoint = Vector2.new(0, 0.5)
UI.SearchIcon.Position = UDim2.new(0, 10, 0.5, 0)

UI.SearchInput = Instance.new("TextBox")
UI.SearchInput.Name = "SearchInput"
UI.SearchInput.Parent = UI.SearchBoxFrame
UI.SearchInput.BackgroundTransparency = 1
UI.SearchInput.Position = UDim2.new(0, 29, 0, 0)
UI.SearchInput.Size = UDim2.new(1, -36, 1, 0)
UI.SearchInput.Font = Enum.Font.Gotham
UI.SearchInput.PlaceholderText = "Search..."
UI.SearchInput.PlaceholderColor3 = THEME.TextMuted
UI.SearchInput.Text = ""
UI.SearchInput.TextColor3 = THEME.TextPrimary
UI.SearchInput.TextSize = 11
UI.SearchInput.TextXAlignment = Enum.TextXAlignment.Left
UI.SearchInput.ClearTextOnFocus = false
UI.SearchInput.ZIndex = 7

UI.SearchInput.Focused:Connect(function()
    TweenService:Create(UI.SearchStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
    IconEngine.SetColor(UI.SearchIcon, THEME.TextPrimary, true)
end)
UI.SearchInput.FocusLost:Connect(function()
    TweenService:Create(UI.SearchStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
    IconEngine.SetColor(UI.SearchIcon, THEME.TextMuted, true)
end)

local function CreateWindowControl(name, iconName, rightOffset, isDanger)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Parent = UI.TopBar
    btn.BackgroundColor3 = THEME.Card
    btn.BackgroundTransparency = 1
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -rightOffset, 0.5, 0)
    btn.Size = UDim2.new(0, 28, 0, 28)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 7

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = isDanger and THEME.Danger or THEME.BorderBright
    stroke.Thickness = 1
    stroke.Transparency = 1
    stroke.Parent = btn

    local icon = IconEngine.Create(iconName, btn, 12, THEME.TextSecondary, 8)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.new(0.5, 0, 0.5, 0)

    local function GetCurrentIcon()
        return btn:FindFirstChildWhichIsA("Frame")
    end

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TWEEN_FAST, {
            BackgroundTransparency = 0,
            BackgroundColor3 = isDanger and THEME.DangerSurface or THEME.CardHover
        }):Play()
        TweenService:Create(stroke, TWEEN_FAST, {
            Color = isDanger and THEME.Danger or THEME.BorderBright,
            Transparency = isDanger and 0.35 or 0.5
        }):Play()
        local liveIcon = GetCurrentIcon()
        if liveIcon then
            IconEngine.SetColor(liveIcon, isDanger and THEME.Danger or THEME.TextPrimary, true)
        end
    end)

    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
        TweenService:Create(stroke, TWEEN_FAST, {Transparency = 1}):Play()
        local liveIcon = GetCurrentIcon()
        if liveIcon then
            IconEngine.SetColor(liveIcon, THEME.TextSecondary, true)
        end
    end)

    return btn, icon, stroke
end

UI.MinimizeBtn, UI.MinimizeIcon, UI.MinimizeStroke = CreateWindowControl("MinimizeBtn", "minimize", 82, false)
UI.MaximizeBtn, UI.MaximizeIcon, UI.MaximizeStroke = CreateWindowControl("MaximizeBtn", "maximize", 48, false)
UI.CloseBtn, UI.CloseIcon, UI.CloseStroke = CreateWindowControl("CloseBtn", "close", 14, true)

UI.MinimizeBtn.MouseButton1Click:Connect(ToggleGuiState)
UI.CloseBtn.MouseButton1Click:Connect(ToggleGuiState)

UpdateResponsiveTopBar = function()
    local topBarW = isWindowMaximized
        and (GetViewportSize().X - 20 - SIDEBAR_WIDTH)
        or (savedWindowSize.X.Offset - SIDEBAR_WIDTH)
    local searchW = math.clamp(math.floor(topBarW - 255), 110, 210)
    UI.SearchBoxFrame.Size = UDim2.new(0, searchW, 0, 30)
    UI.ActiveTabHeaderLabel.Size = UDim2.new(1, -(150 + searchW), 1, 0)
end
UpdateResponsiveTopBar()


UI.MaximizeBtn.MouseButton1Click:Connect(function()
    if UI.MaximizeIcon then
        UI.MaximizeIcon:Destroy()
    end
    if isWindowMaximized then
        isWindowMaximized = false
        UI.MainFrame.Size = savedWindowSize
        UI.MainFrame.Position = savedWindowPos
        UpdateAutoScaler()
        if UI.ResizeHandle then
            UI.ResizeHandle.Visible = true
        end
        UI.MaximizeIcon = IconEngine.Create("maximize", UI.MaximizeBtn, 12, THEME.TextPrimary, 8)
    else
        savedWindowSize = UI.MainFrame.Size
        savedWindowPos = UI.MainFrame.Position
        isWindowMaximized = true
        UI.MainFrame.Size = UDim2.new(1, -20, 1, -20)
        UI.MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
        UI.UIScale.Scale = 1
        UpdateResponsiveTopBar()
        if UI.ResizeHandle then
            UI.ResizeHandle.Visible = false
        end
        UI.MaximizeIcon = IconEngine.Create("restore", UI.MaximizeBtn, 12, THEME.TextPrimary, 8)
    end
    UI.MaximizeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    UI.MaximizeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
end)

-- [ MAIN CONTENT CANVAS ]
UI.ContentFrame = Instance.new("Frame")
UI.ContentFrame.Name = "ContentFrame"
UI.ContentFrame.Parent = UI.MainFrame
UI.ContentFrame.BackgroundTransparency = 1
UI.ContentFrame.BorderSizePixel = 0
UI.ContentFrame.Position = UDim2.new(0, SIDEBAR_WIDTH, 0, HEADER_HEIGHT)
UI.ContentFrame.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, -HEADER_HEIGHT)
UI.ContentFrame.ZIndex = 3

UI.ContentBg = CreateCornerSafeSurface(UI.ContentFrame, THEME.Canvas, WINDOW_RADIUS, {
    TL = false,
    TR = false,
    BL = false,
    BR = true,
}, 2)

UI.PageHeaderBlock = Instance.new("Frame")
UI.PageHeaderBlock.Parent = UI.ContentFrame
UI.PageHeaderBlock.BackgroundTransparency = 1
UI.PageHeaderBlock.Position = UDim2.new(0, 22, 0, 16)
UI.PageHeaderBlock.Size = UDim2.new(1, -44, 0, 26)
UI.PageHeaderBlock.ZIndex = 4

UI.PageTitleLabel = Instance.new("TextLabel")
UI.PageTitleLabel.Name = "PageTitleLabel"
UI.PageTitleLabel.Parent = UI.PageHeaderBlock
UI.PageTitleLabel.BackgroundTransparency = 1
UI.PageTitleLabel.Position = UDim2.new(0, 0, 0, 0)
UI.PageTitleLabel.Size = UDim2.new(1, 0, 0, 26)
UI.PageTitleLabel.Font = Enum.Font.GothamBold
UI.PageTitleLabel.Text = "Races"
UI.PageTitleLabel.TextColor3 = THEME.TextPrimary
UI.PageTitleLabel.TextSize = 21
UI.PageTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
UI.PageTitleLabel.ZIndex = 5

UI.PageScroll = Instance.new("ScrollingFrame")
UI.PageScroll.Name = "PageScroll"
UI.PageScroll.Parent = UI.ContentFrame
UI.PageScroll.BackgroundTransparency = 1
UI.PageScroll.BorderSizePixel = 0
UI.PageScroll.Position = UDim2.new(0, 22, 0, 54)
UI.PageScroll.Size = UDim2.new(1, -34, 1, -68)
UI.PageScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.PageScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.PageScroll.ScrollBarThickness = 3
UI.PageScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.PageScroll.ZIndex = 4

do
    local PageLayout = Instance.new("UIListLayout")
    PageLayout.Parent = UI.PageScroll
    PageLayout.SortOrder = Enum.SortOrder.LayoutOrder
    PageLayout.Padding = UDim.new(0, 8)

    local PagePadding = Instance.new("UIPadding")
    PagePadding.Parent = UI.PageScroll
    PagePadding.PaddingTop = UDim.new(0, 2)
    PagePadding.PaddingBottom = UDim.new(0, 14)
    PagePadding.PaddingRight = UDim.new(0, 10)
end

local tabContext = {
    Notify = ShowNotification,
    OpenTab = function(tabName)
        if ShowPage then
            ShowPage(tabName)
        end
    end,
    OpenGames = function()
        if ToggleGamesPanel then
            ToggleGamesPanel(true)
        end
    end,
    GetToggle = function(tabName, itemTitle)
        return toggleStates[tabName .. ":" .. itemTitle] == true
    end,
    GetTheme = function()
        return currentThemeName
    end,
    SetTheme = function(themeName)
        if ApplyTheme then
            ApplyTheme(themeName, true)
        end
    end,
    SetTransparentBackground = function(enabled)
        if SetTransparentBackground then
            SetTransparentBackground(enabled)
        end
    end,
    AreNotificationsDisabled = function()
        return notificationsDisabled
    end,
    SetNotificationsDisabled = function(disabled)
        SetNotificationsDisabled(disabled)
    end,
    SetSnowBankEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetSnowBankEnabled(enabled)
        end
    end,
    SetSnowfallEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetSnowfallEnabled(enabled)
        end
    end,
    SetSnowmanEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetSnowmanEnabled(enabled)
        end
    end,
    SetSnowBorderEnabled = function(enabled)
        if Winter3D then
            Winter3D.SetSnowBorderEnabled(enabled)
        end
    end,
}

RegisteredTabs = {}
local modulesSectionLabel = CreateNavSectionTitle("Modules", 1)
CreateNavSectionTitle("System", 10)

local showDemoTabs = (windowOptions.ShowDemoTabs == true) and (windowOptions.ClearDefaultTabs ~= true)
modulesSectionLabel.Visible = showDemoTabs

local navItems = {}
if showDemoTabs then
    for _, tabKey in ipairs(DEMO_TAB_ORDER) do
        local builder = TabModules[tabKey]
        if type(builder) == "function" then
            local tabConfig = builder(tabContext)
            RegisteredTabs[tabConfig.Name] = tabConfig
            local navItem = CreateNavItem(tabConfig.Name, tabConfig.Icon, tabConfig.Order)
            table.insert(navItems, navItem)
        end
    end
end

do
    local settingsConfig = TabModules.Settings(tabContext)
    RegisteredTabs[settingsConfig.Name] = settingsConfig
    local settingsNavItem = CreateNavItem(settingsConfig.Name, settingsConfig.Icon, settingsConfig.Order)
    table.insert(navItems, settingsNavItem)
end

for tabName, tabConfig in pairs(RegisteredTabs) do
    for _, item in ipairs(tabConfig.Items or {}) do
        if item.toggle == true and type(item.title) == "string" then
            local stateKey = tabName .. ":" .. item.title
            toggleStates[stateKey] = nil
            pendingSavedToggleStates[stateKey] = nil
        end
    end
end

local navGamesItem = CreateNavItem("Supported Games", "games", 11)
