local function SetSidebarSelection(targetName)
    currentSidebarTarget = targetName
    local allItems = {}
    for _, item in ipairs(navItems) do
        table.insert(allItems, item)
    end
    table.insert(allItems, navGamesItem)

    for _, item in ipairs(allItems) do
        local selected = (item.Name == targetName)
        item.Button:SetAttribute("Selected", selected)
        TweenService:Create(item.Button, TWEEN_FAST, {
            BackgroundTransparency = selected and (transparentBgEnabled and 0.24 or 0) or 1,
            BackgroundColor3 = selected and THEME.ActiveTab or THEME.Sidebar
        }):Play()
        TweenService:Create(item.Stroke, TWEEN_FAST, {
            Color = THEME.Border,
            Transparency = selected and 0.15 or 1
        }):Play()
        TweenService:Create(item.ActiveBar, TWEEN_SMOOTH, {
            BackgroundColor3 = THEME.Accent,
            Size = selected and UDim2.new(0, 3, 0, 16) or UDim2.new(0, 3, 0, 0)
        }):Play()
        TweenService:Create(item.Label, TWEEN_FAST, {
            TextColor3 = selected and THEME.TextPrimary or THEME.TextSecondary
        }):Play()
        if type(item.TintIcon) == "function" then
            item.TintIcon(selected and THEME.Accent or THEME.TextSecondary, true)
        else
            IconEngine.SetColor(item.Icon, selected and THEME.Accent or THEME.TextSecondary, true)
        end
    end
end

local function RenderCurrentPage(filterQuery, opts)
    local preserveScroll = type(opts) == "table" and opts.preserveScroll == true
    local previousScroll = UI.PageScroll.CanvasPosition
    ClearPageRows()
    UI.PageScroll.CanvasPosition = preserveScroll and previousScroll or Vector2.new(0, 0)

    local query = string.lower(filterQuery or "")
    local tabConfig = RegisteredTabs[activePage]
    local defs = (tabConfig and tabConfig.Items) or {}
    local shownCount = 0

    for order, def in ipairs(defs) do
        if def.hidden == true then
            -- Hidden via control:SetVisible(false)
        elseif def.section then
            if query == "" then
                CreateSectionHeader(def.section, order)
            end
        elseif def.divider then
            if query == "" then
                CreateFeatureRow(def, order)
            end
        else
            local titleMatch = string.find(string.lower(def.title or ""), query, 1, true)
            local descMatch = string.find(string.lower(def.description or ""), query, 1, true)
            if query == "" or titleMatch or descMatch then
                CreateFeatureRow(def, order)
                shownCount = shownCount + 1
            end
        end
    end

    if shownCount == 0 and query ~= "" then
        local empty = Instance.new("TextLabel")
        empty.Parent = UI.PageScroll
        empty.BackgroundTransparency = 1
        empty.Size = UDim2.new(1, 0, 0, 64)
        empty.Font = Enum.Font.GothamMedium
        empty.Text = 'No features matching "' .. filterQuery .. '"'
        empty.TextColor3 = THEME.TextMuted
        empty.TextSize = 12
        empty.ZIndex = 5
    end
end

local pendingRenderTabs = {}
ScheduleRender = function(tabName)
    if isRuntimeDestroyed or activePage ~= tabName then
        return
    end
    if pendingRenderTabs[tabName] then
        return
    end
    pendingRenderTabs[tabName] = true
    task.defer(function()
        local shouldRun = pendingRenderTabs[tabName] == true
        pendingRenderTabs[tabName] = nil
        if not shouldRun or isRuntimeDestroyed or activePage ~= tabName then
            return
        end
        RenderCurrentPage(UI.SearchInput.Text, { preserveScroll = true })
    end)
end

ShowPage = function(pageName)
    local tabConfig = RegisteredTabs[pageName]
    if not tabConfig then return end

    activePage = pageName
    pendingRenderTabs[pageName] = nil
    if isGamesPanelOpen and ToggleGamesPanel then
        ToggleGamesPanel(false)
    end

    UI.PageTitleLabel.Text = tabConfig.Name
    UI.ActiveTabHeaderLabel.Text = tabConfig.Name

    SetSidebarSelection(pageName)
    RenderCurrentPage(UI.SearchInput.Text)

    local targetPosition = UDim2.new(0, 22, 0, 54)
    UI.PageScroll.Position = UDim2.new(0, 22, 0, 64)
    TweenService:Create(UI.PageScroll, TWEEN_SMOOTH, {
        Position = targetPosition
    }):Play()
end

for _, item in ipairs(navItems) do
    local name = item.Name
    item.Button.MouseButton1Click:Connect(function()
        ShowPage(name)
    end)
end

-- -------------------------------------------------------------
-- [ TAB: SUPPORTED GAMES ]
-- -------------------------------------------------------------
UI.GamesPanel = Instance.new("Frame")
UI.GamesPanel.Name = "GamesPanel"
UI.GamesPanel.Parent = UI.MainFrame
UI.GamesPanel.BackgroundTransparency = 1
UI.GamesPanel.BorderSizePixel = 0
UI.GamesPanel.Position = UDim2.new(1, 16, 0, HEADER_HEIGHT)
UI.GamesPanel.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, -HEADER_HEIGHT)
UI.GamesPanel.Visible = false
UI.GamesPanel.ClipsDescendants = true
UI.GamesPanel.ZIndex = 15

UI.GamesHeader = Instance.new("Frame")
UI.GamesHeader.Parent = UI.GamesPanel
UI.GamesHeader.BackgroundTransparency = 1
UI.GamesHeader.Position = UDim2.new(0, 22, 0, 16)
UI.GamesHeader.Size = UDim2.new(1, -44, 0, 26)
UI.GamesHeader.ZIndex = 16

UI.GamesTitle = Instance.new("TextLabel")
UI.GamesTitle.Parent = UI.GamesHeader
UI.GamesTitle.BackgroundTransparency = 1
UI.GamesTitle.Position = UDim2.new(0, 0, 0, 0)
UI.GamesTitle.Size = UDim2.new(1, -90, 0, 26)
UI.GamesTitle.Font = Enum.Font.GothamBold
UI.GamesTitle.Text = "Supported Games"
UI.GamesTitle.TextColor3 = THEME.TextPrimary
UI.GamesTitle.TextSize = 21
UI.GamesTitle.TextXAlignment = Enum.TextXAlignment.Left
UI.GamesTitle.ZIndex = 17

UI.RefreshBtn = Instance.new("TextButton")
UI.RefreshBtn.Name = "RefreshBtn"
UI.RefreshBtn.Parent = UI.GamesHeader
UI.RefreshBtn.BackgroundColor3 = THEME.Card
UI.RefreshBtn.AnchorPoint = Vector2.new(1, 0.5)
UI.RefreshBtn.Position = UDim2.new(1, 0, 0.5, 0)
UI.RefreshBtn.Size = UDim2.new(0, 32, 0, 32)
UI.RefreshBtn.Text = ""
UI.RefreshBtn.AutoButtonColor = false
UI.RefreshBtn.ZIndex = 17

do
    local RefreshCorner = Instance.new("UICorner")
    RefreshCorner.CornerRadius = UDim.new(0, 7)
    RefreshCorner.Parent = UI.RefreshBtn
end

UI.RefreshStroke = Instance.new("UIStroke")
UI.RefreshStroke.Color = THEME.Border
UI.RefreshStroke.Thickness = 1
UI.RefreshStroke.Parent = UI.RefreshBtn

UI.RefreshIcon = IconEngine.Create("refresh", UI.RefreshBtn, 14, THEME.TextSecondary, 18)
UI.RefreshIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.RefreshIcon.Position = UDim2.new(0.5, 0, 0.5, 0)

UI.RefreshBtn.MouseEnter:Connect(function()
    TweenService:Create(UI.RefreshBtn, TWEEN_FAST, {
        BackgroundColor3 = THEME.CardHover,
        BackgroundTransparency = GetCardTransparency(true)
    }):Play()
    TweenService:Create(UI.RefreshStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
    IconEngine.SetColor(UI.RefreshIcon, THEME.Accent, true)
end)
UI.RefreshBtn.MouseLeave:Connect(function()
    TweenService:Create(UI.RefreshBtn, TWEEN_FAST, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = GetCardTransparency(false)
    }):Play()
    TweenService:Create(UI.RefreshStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
    IconEngine.SetColor(UI.RefreshIcon, THEME.TextSecondary, true)
end)

UI.GamesScroll = Instance.new("ScrollingFrame")
UI.GamesScroll.Name = "GamesScroll"
UI.GamesScroll.Parent = UI.GamesPanel
UI.GamesScroll.BackgroundTransparency = 1
UI.GamesScroll.BorderSizePixel = 0
UI.GamesScroll.Position = UDim2.new(0, 22, 0, 54)
UI.GamesScroll.Size = UDim2.new(1, -34, 1, -68)
UI.GamesScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.GamesScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.GamesScroll.ScrollBarThickness = 3
UI.GamesScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.GamesScroll.ZIndex = 16

do
    local GamesLayout = Instance.new("UIListLayout")
    GamesLayout.Parent = UI.GamesScroll
    GamesLayout.SortOrder = Enum.SortOrder.LayoutOrder
    GamesLayout.Padding = UDim.new(0, 8)

    local GamesPadding = Instance.new("UIPadding")
    GamesPadding.Parent = UI.GamesScroll
    GamesPadding.PaddingTop = UDim.new(0, 2)
    GamesPadding.PaddingBottom = UDim.new(0, 14)
    GamesPadding.PaddingRight = UDim.new(0, 10)
end

UI.GamesStatusLabel = Instance.new("TextLabel")
UI.GamesStatusLabel.Parent = UI.GamesScroll
UI.GamesStatusLabel.BackgroundTransparency = 1
UI.GamesStatusLabel.Size = UDim2.new(1, 0, 0, 40)
UI.GamesStatusLabel.Font = Enum.Font.GothamMedium
UI.GamesStatusLabel.Text = "Loading supported games..."
UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary
UI.GamesStatusLabel.TextSize = 12
UI.GamesStatusLabel.ZIndex = 17

local apiLoaded = false
local apiLoading = false
local cachedGamesList = {}

local function RenderGameCards(filterQuery)
    for _, child in ipairs(UI.GamesScroll:GetChildren()) do
        if child:IsA("Frame") and child.Name:find("GameCard_") then
            child:Destroy()
        end
    end

    local query = string.lower(filterQuery or "")
    local shown = 0

    for i, gameData in ipairs(cachedGamesList) do
        local gName = gameData.name or gameData.Name or "Unknown Game"
        local gPlaceId = tonumber(gameData.placeId or gameData.PlaceId)
        local gIconUrl = gameData.iconUrl or gameData.icon_url or gameData.rbxThumb
        local gStatus = gameData.status or gameData.Status or "Supported"

        if query == "" or string.find(string.lower(gName), query, 1, true) then
            shown = shown + 1
            local isCurrentGame = (gPlaceId and game.PlaceId == gPlaceId)

            local card = Instance.new("Frame")
            card.Name = "GameCard_" .. i
            card.LayoutOrder = isCurrentGame and 0 or i
            card.Parent = UI.GamesScroll
            card.BackgroundColor3 = THEME.Card
            card.BackgroundTransparency = GetCardTransparency(false)
            card.Size = UDim2.new(1, 0, 0, 68)
            card.ZIndex = 17

            local cardCorner = Instance.new("UICorner")
            cardCorner.CornerRadius = UDim.new(0, 9)
            cardCorner.Parent = card

            local cardStroke = Instance.new("UIStroke")
            cardStroke.Color = isCurrentGame and THEME.Success or THEME.Border
            cardStroke.Thickness = 1
            cardStroke.Transparency = isCurrentGame and 0.35 or 0
            cardStroke.Parent = card

            local iconWrap = Instance.new("Frame")
            iconWrap.Parent = card
            iconWrap.BackgroundColor3 = THEME.Elevated
            iconWrap.Position = UDim2.new(0, 12, 0.5, -22)
            iconWrap.Size = UDim2.new(0, 44, 0, 44)
            iconWrap.ZIndex = 18

            local iconWrapCorner = Instance.new("UICorner")
            iconWrapCorner.CornerRadius = UDim.new(0, 7)
            iconWrapCorner.Parent = iconWrap

            local fallbackGamepad = IconEngine.Create("games", iconWrap, 20, THEME.TextMuted, 19)
            fallbackGamepad.AnchorPoint = Vector2.new(0.5, 0.5)
            fallbackGamepad.Position = UDim2.new(0.5, 0, 0.5, 0)

            local iconImg = Instance.new("ImageLabel")
            iconImg.Parent = iconWrap
            iconImg.BackgroundTransparency = 1
            iconImg.Size = UDim2.new(1, 0, 1, 0)
            iconImg.ScaleType = Enum.ScaleType.Crop
            iconImg.ZIndex = 20

            local iconImgCorner = Instance.new("UICorner")
            iconImgCorner.CornerRadius = UDim.new(0, 7)
            iconImgCorner.Parent = iconImg

            Assets.LoadGameIconToLabel(iconImg, fallbackGamepad, gPlaceId, gIconUrl)

            local title = Instance.new("TextLabel")
            title.Parent = card
            title.BackgroundTransparency = 1
            title.Position = UDim2.new(0, 68, 0, 14)
            title.Size = UDim2.new(1, -172, 0, 20)
            title.Font = Enum.Font.GothamBold
            title.Text = gName
            title.TextColor3 = THEME.TextPrimary
            title.TextSize = 13
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.TextTruncate = Enum.TextTruncate.AtEnd
            title.ZIndex = 18

            local placeMeta = Instance.new("TextLabel")
            placeMeta.Parent = card
            placeMeta.BackgroundTransparency = 1
            placeMeta.Position = UDim2.new(0, 68, 0, 36)
            placeMeta.Size = UDim2.new(1, -172, 0, 16)
            placeMeta.Font = Enum.Font.Gotham
            placeMeta.Text = gPlaceId and ("Place ID: " .. tostring(gPlaceId)) or "Roblox Experience"
            placeMeta.TextColor3 = THEME.TextMuted
            placeMeta.TextSize = 10
            placeMeta.TextXAlignment = Enum.TextXAlignment.Left
            placeMeta.ZIndex = 18

            local statusPill = Instance.new("TextLabel")
            statusPill.Parent = card
            statusPill.BackgroundColor3 = THEME.Elevated
            statusPill.AnchorPoint = Vector2.new(1, 0.5)
            statusPill.Position = UDim2.new(1, -14, 0.5, 0)
            statusPill.Size = UDim2.new(0, 96, 0, 24)
            statusPill.Font = Enum.Font.GothamBold
            statusPill.Text = isCurrentGame and "● CURRENT" or string.upper(gStatus)
            statusPill.TextColor3 = isCurrentGame and THEME.Success or THEME.TextSecondary
            statusPill.TextSize = 9
            statusPill.ZIndex = 18

            local statusCorner = Instance.new("UICorner")
            statusCorner.CornerRadius = UDim.new(1, 0)
            statusCorner.Parent = statusPill
        end
    end

    if apiLoaded and shown == 0 then
        UI.GamesStatusLabel.Text = 'No games matching "' .. (filterQuery or "") .. '"'
        UI.GamesStatusLabel.TextColor3 = THEME.TextMuted
        UI.GamesStatusLabel.Visible = true
    elseif apiLoaded then
        UI.GamesStatusLabel.Visible = false
    end
end

local function LoadGamesFromAPI(forceRefresh)
    if apiLoading or (apiLoaded and not forceRefresh) then return end
    apiLoading = true

    UI.GamesStatusLabel.Text = "Loading supported games..."
    UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary
    UI.GamesStatusLabel.Visible = true

    task.spawn(function()
        local rawJson = Assets.FetchAsync(Assets.API_GAMES_URL)
        if not rawJson then
            UI.GamesStatusLabel.Text = "Failed to load API."
            UI.GamesStatusLabel.TextColor3 = THEME.Danger
            apiLoading = false
            return
        end

        local ok, data = pcall(function()
            return HttpService:JSONDecode(rawJson)
        end)

        if not ok or type(data) ~= "table" then
            UI.GamesStatusLabel.Text = "Invalid API format."
            UI.GamesStatusLabel.TextColor3 = THEME.Danger
            apiLoading = false
            return
        end

        local list = data.games or data.data or data
        if type(list) ~= "table" or #list == 0 then
            UI.GamesStatusLabel.Text = "No supported games found."
            UI.GamesStatusLabel.TextColor3 = THEME.TextMuted
            apiLoading = false
            return
        end

        cachedGamesList = list
        apiLoaded = true
        apiLoading = false
        RenderGameCards(UI.SearchInput.Text)
    end)
end

UI.RefreshBtn.MouseButton1Click:Connect(function()
    TweenService:Create(UI.RefreshIcon, TWEEN_SMOOTH, {Rotation = UI.RefreshIcon.Rotation + 360}):Play()
    LoadGamesFromAPI(true)
    ShowNotification("Refreshing supported games list...", "Directory")
end)

ToggleGamesPanel = function(forceState)
    local nextState = (forceState ~= nil) and forceState or (not isGamesPanelOpen)
    if nextState == isGamesPanelOpen then return end
    isGamesPanelOpen = nextState

    if isGamesPanelOpen then
        UI.PageHeaderBlock.Visible = false
        UI.PageScroll.Visible = false
        UI.GamesPanel.Visible = true
        UI.ActiveTabHeaderLabel.Text = "Supported Games"
        SetSidebarSelection("Supported Games")
        LoadGamesFromAPI(false)
        TweenService:Create(UI.GamesPanel, TWEEN_SMOOTH, {
            Position = UDim2.new(0, SIDEBAR_WIDTH, 0, HEADER_HEIGHT)
        }):Play()
    else
        UI.PageHeaderBlock.Visible = true
        UI.PageScroll.Visible = true
        local slideOut = TweenService:Create(UI.GamesPanel, TWEEN_SMOOTH, {
            Position = UDim2.new(1, 16, 0, HEADER_HEIGHT)
        })
        slideOut:Play()
        slideOut.Completed:Connect(function()
            if not isGamesPanelOpen then
                UI.GamesPanel.Visible = false
            end
        end)
    end
end

navGamesItem.Button.MouseButton1Click:Connect(function()
    ToggleGamesPanel(true)
end)

TrackConnection(UI.SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
    if isGamesPanelOpen then
        RenderGameCards(UI.SearchInput.Text)
    else
        RenderCurrentPage(UI.SearchInput.Text)
    end
end))

do
    -- -------------------------------------------------------------
    -- [ SMOOTH DRAGGING & BOTTOM-RIGHT RESIZE SYSTEM ]
    -- -------------------------------------------------------------
    local isDragging = false
    local dragStartMouse = Vector2.new()
    local dragStartFramePos = UDim2.new()

    local isResizing = false
    local resizeStartMouse = Vector2.new()
    local resizeStartSize = Vector2.new(DEFAULT_WIDTH, DEFAULT_HEIGHT)
    local resizeStartPos = UDim2.new(0.5, 0, 0.5, 0)
    local resizeMoved = false
    local lastResizeClickTime = 0

    UI.ResizeHandle = Instance.new("TextButton")
    UI.ResizeHandle.Name = "ResizeHandle"
    UI.ResizeHandle.Parent = UI.MainFrame
    UI.ResizeHandle.BackgroundColor3 = THEME.CardHover
    UI.ResizeHandle.BackgroundTransparency = 1
    UI.ResizeHandle.AnchorPoint = Vector2.new(1, 1)
    UI.ResizeHandle.Position = UDim2.new(1, -3, 1, -3)
    UI.ResizeHandle.Size = UDim2.new(0, 20, 0, 20)
    UI.ResizeHandle.Text = ""
    UI.ResizeHandle.AutoButtonColor = false
    UI.ResizeHandle.ZIndex = 30

    local ResizeHandleCorner = Instance.new("UICorner")
    ResizeHandleCorner.CornerRadius = UDim.new(0, math.max(WINDOW_RADIUS - 3, 4))
    ResizeHandleCorner.Parent = UI.ResizeHandle

    UI.ResizeGripIcon = IconEngine.Create("resize_grip", UI.ResizeHandle, 13, THEME.TextMuted, 31)
    UI.ResizeGripIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    UI.ResizeGripIcon.Position = UDim2.new(0.5, 1, 0.5, 1)

    UI.ResizeSizePill = Instance.new("TextLabel")
    UI.ResizeSizePill.Name = "ResizeSizePill"
    UI.ResizeSizePill.Parent = UI.MainFrame
    UI.ResizeSizePill.BackgroundColor3 = THEME.Void
    UI.ResizeSizePill.BackgroundTransparency = 1
    UI.ResizeSizePill.AnchorPoint = Vector2.new(1, 1)
    UI.ResizeSizePill.Position = UDim2.new(1, -28, 1, -8)
    UI.ResizeSizePill.Size = UDim2.new(0, 86, 0, 22)
    UI.ResizeSizePill.Font = Enum.Font.GothamBold
    UI.ResizeSizePill.Text = tostring(DEFAULT_WIDTH) .. " × " .. tostring(DEFAULT_HEIGHT)
    UI.ResizeSizePill.TextColor3 = THEME.TextPrimary
    UI.ResizeSizePill.TextSize = 10
    UI.ResizeSizePill.TextTransparency = 1
    UI.ResizeSizePill.Visible = false
    UI.ResizeSizePill.ZIndex = 30

    local ResizePillCorner = Instance.new("UICorner")
    ResizePillCorner.CornerRadius = UDim.new(0, 6)
    ResizePillCorner.Parent = UI.ResizeSizePill

    UI.ResizePillStroke = Instance.new("UIStroke")
    UI.ResizePillStroke.Color = THEME.BorderBright
    UI.ResizePillStroke.Thickness = 1
    UI.ResizePillStroke.Transparency = 1
    UI.ResizePillStroke.Parent = UI.ResizeSizePill

    UI.ResizeHandle.MouseEnter:Connect(function()
        TweenService:Create(UI.ResizeHandle, TWEEN_FAST, {
            BackgroundColor3 = THEME.CardHover,
            BackgroundTransparency = 0.35
        }):Play()
        IconEngine.SetColor(UI.ResizeGripIcon, THEME.Accent, true)
    end)

    UI.ResizeHandle.MouseLeave:Connect(function()
        if not isResizing then
            TweenService:Create(UI.ResizeHandle, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
            IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, true)
        end
    end)

    local function BeginResize(input)
        if isWindowMaximized or isDragging then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isResizing = true
            resizeMoved = false
            resizeStartMouse = Vector2.new(input.Position.X, input.Position.Y)
            resizeStartSize = Vector2.new(UI.MainFrame.Size.X.Offset, UI.MainFrame.Size.Y.Offset)
            resizeStartPos = UI.MainFrame.Position

            TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
            TweenService:Create(UI.ResizeHandle, TWEEN_FAST, {
                BackgroundColor3 = THEME.CardHover,
                BackgroundTransparency = 0.15
            }):Play()
            IconEngine.SetColor(UI.ResizeGripIcon, THEME.Accent, true)

            UI.ResizeSizePill.Text = tostring(math.floor(resizeStartSize.X + 0.5)) .. " × " .. tostring(math.floor(resizeStartSize.Y + 0.5))
            UI.ResizeSizePill.Visible = true
            TweenService:Create(UI.ResizeSizePill, TWEEN_FAST, {BackgroundTransparency = 0.08, TextTransparency = 0}):Play()
            TweenService:Create(UI.ResizePillStroke, TWEEN_FAST, {Transparency = 0.2}):Play()
        end
    end

    TrackConnection(UI.ResizeHandle.InputBegan:Connect(BeginResize))

    local dragPending = false

    local function BeginDrag(input)
        if isWindowMaximized or isResizing then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragPending = true
            isDragging = false
            dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
            dragStartFramePos = UI.MainFrame.Position
        end
    end

    TrackConnection(UI.TopBar.InputBegan:Connect(BeginDrag))
    TrackConnection(UI.BrandHeader.InputBegan:Connect(BeginDrag))

    TrackConnection(UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if isResizing then
            local currentMouse = Vector2.new(input.Position.X, input.Position.Y)
            local delta = currentMouse - resizeStartMouse
            if delta.Magnitude >= 3 then
                resizeMoved = true
            end

            local currentScale = math.max(UI.UIScale.Scale, 0.01)
            local viewport = GetViewportSize()
            local maxW = math.max(math.floor((viewport.X - 24) / currentScale), MIN_WINDOW_WIDTH)
            local maxH = math.max(math.floor((viewport.Y - 28) / currentScale), MIN_WINDOW_HEIGHT)

            local newW = math.clamp(math.floor(resizeStartSize.X + (delta.X / currentScale) + 0.5), MIN_WINDOW_WIDTH, maxW)
            local newH = math.clamp(math.floor(resizeStartSize.Y + (delta.Y / currentScale) + 0.5), MIN_WINDOW_HEIGHT, maxH)

            local appliedDx = newW - resizeStartSize.X
            local appliedDy = newH - resizeStartSize.Y

            savedWindowSize = UDim2.new(0, newW, 0, newH)
            savedWindowPos = UDim2.new(
                resizeStartPos.X.Scale,
                resizeStartPos.X.Offset + (appliedDx * 0.5),
                resizeStartPos.Y.Scale,
                resizeStartPos.Y.Offset + (appliedDy * 0.5)
            )

            if isGuiVisible then
                UI.MainFrame.Size = savedWindowSize
                UI.MainFrame.Position = savedWindowPos
                UI.ResizeSizePill.Text = tostring(newW) .. " × " .. tostring(newH)
                UpdateResponsiveTopBar()
            end
        elseif isDragging or dragPending then
            local currentMouse = Vector2.new(input.Position.X, input.Position.Y)
            local delta = currentMouse - dragStartMouse

            if dragPending then
                if UserInputService:GetFocusedTextBox() then
                    dragPending = false
                    return
                end
                if delta.Magnitude < 4 then
                    return
                end
                dragPending = false
                isDragging = true
                TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
            end

            local currentScale = math.max(UI.UIScale.Scale, 0.01)

            if isGuiVisible then
                savedWindowPos = UDim2.new(
                    dragStartFramePos.X.Scale,
                    dragStartFramePos.X.Offset + (delta.X / currentScale),
                    dragStartFramePos.Y.Scale,
                    dragStartFramePos.Y.Offset + (delta.Y / currentScale)
                )
                UI.MainFrame.Position = savedWindowPos
            end
        end
    end))

    TrackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if isResizing then
            isResizing = false
            TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
            TweenService:Create(UI.ResizeHandle, TWEEN_FAST, {BackgroundTransparency = 1}):Play()
            IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, true)

            local fadePill = TweenService:Create(UI.ResizeSizePill, TWEEN_FAST, {BackgroundTransparency = 1, TextTransparency = 1})
            TweenService:Create(UI.ResizePillStroke, TWEEN_FAST, {Transparency = 1}):Play()
            fadePill:Play()
            fadePill.Completed:Connect(function()
                if not isResizing then
                    UI.ResizeSizePill.Visible = false
                end
            end)

            if not resizeMoved then
                local now = os.clock()
                if (now - lastResizeClickTime) <= 0.35 then
                    lastResizeClickTime = 0
                    savedWindowSize = DEFAULT_SIZE
                    savedWindowPos = UDim2.new(0.5, 0, 0.5, 0)
                    TweenService:Create(UI.MainFrame, TWEEN_SMOOTH, {
                        Size = savedWindowSize,
                        Position = savedWindowPos
                    }):Play()
                    UpdateAutoScaler()
                    ShowNotification("Window size reset to " .. tostring(DEFAULT_WIDTH) .. " × " .. tostring(DEFAULT_HEIGHT) .. ".", "Display")
                else
                    lastResizeClickTime = now
                end
            end
        elseif isDragging or dragPending then
            dragPending = false
            if isDragging then
                isDragging = false
                TweenService:Create(UI.MainStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
            end
        end
    end))
end
