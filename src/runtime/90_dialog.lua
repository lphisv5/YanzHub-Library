-- [ MODAL / CONFIRMATION DIALOG SYSTEM ]
local function ShowModalDialog(options)
    options = type(options) == "table" and options or {}

    local existing = UI.MainFrame:FindFirstChild("YanzModalOverlay")
    if existing then
        existing:Destroy()
    end

    local overlay = Instance.new("TextButton")
    overlay.Name = "YanzModalOverlay"
    overlay.Parent = UI.MainFrame
    overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    overlay.BackgroundTransparency = 1
    overlay.BorderSizePixel = 0
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.Text = ""
    overlay.AutoButtonColor = false
    overlay.Active = true
    overlay.ZIndex = 90

    local ovCorner = Instance.new("UICorner")
    ovCorner.CornerRadius = UDim.new(0, WINDOW_RADIUS)
    ovCorner.Parent = overlay

    local modal = Instance.new("Frame")
    modal.Name = "DialogCard"
    modal.Parent = overlay
    modal.AnchorPoint = Vector2.new(0.5, 0.5)
    modal.Position = UDim2.new(0.5, 0, 0.5, 0)
    modal.Size = UDim2.new(0, 344, 0, 0)
    modal.AutomaticSize = Enum.AutomaticSize.Y
    modal.BackgroundColor3 = THEME.Sidebar
    modal.BorderSizePixel = 0
    modal.ZIndex = 91

    local modalScale = Instance.new("UIScale")
    modalScale.Scale = 0.88
    modalScale.Parent = modal

    local mCorner = Instance.new("UICorner")
    mCorner.CornerRadius = UDim.new(0, 11)
    mCorner.Parent = modal

    local mStroke = Instance.new("UIStroke")
    mStroke.Color = THEME.BorderBright
    mStroke.Thickness = 1
    mStroke.Parent = modal

    local mPad = Instance.new("UIPadding")
    mPad.PaddingTop = UDim.new(0, 18)
    mPad.PaddingBottom = UDim.new(0, 16)
    mPad.PaddingLeft = UDim.new(0, 18)
    mPad.PaddingRight = UDim.new(0, 18)
    mPad.Parent = modal

    local mLayout = Instance.new("UIListLayout")
    mLayout.SortOrder = Enum.SortOrder.LayoutOrder
    mLayout.Padding = UDim.new(0, 10)
    mLayout.Parent = modal

    local heading = Instance.new("TextLabel")
    heading.LayoutOrder = 1
    heading.Parent = modal
    heading.BackgroundTransparency = 1
    heading.Size = UDim2.new(1, 0, 0, 22)
    heading.Font = Enum.Font.GothamBold
    heading.Text = tostring(options.Title or "Confirm Action")
    heading.TextColor3 = THEME.TextPrimary
    heading.TextSize = 15
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.TextTruncate = Enum.TextTruncate.AtEnd
    heading.ZIndex = 92

    local contentLbl = Instance.new("TextLabel")
    contentLbl.LayoutOrder = 2
    contentLbl.Parent = modal
    contentLbl.BackgroundTransparency = 1
    contentLbl.Size = UDim2.new(1, 0, 0, 0)
    contentLbl.AutomaticSize = Enum.AutomaticSize.Y
    contentLbl.Font = Enum.Font.Gotham
    contentLbl.Text = tostring(options.Content or options.Description or "Are you sure you want to continue?")
    contentLbl.TextColor3 = THEME.TextSecondary
    contentLbl.TextSize = 12
    contentLbl.TextXAlignment = Enum.TextXAlignment.Left
    contentLbl.TextWrapped = true
    contentLbl.ZIndex = 92

    local btnRow = Instance.new("Frame")
    btnRow.LayoutOrder = 3
    btnRow.Parent = modal
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 34)
    btnRow.ZIndex = 92

    local btnLayout = Instance.new("UIListLayout")
    btnLayout.FillDirection = Enum.FillDirection.Horizontal
    btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    btnLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    btnLayout.Padding = UDim.new(0, 8)
    btnLayout.Parent = btnRow

    local closed = false
    local function closeDialog()
        if closed then return end
        closed = true
        TweenService:Create(modalScale, TWEEN_FAST, {Scale = 0.90}):Play()
        local fade = TweenService:Create(overlay, TWEEN_FAST, {BackgroundTransparency = 1})
        fade:Play()
        fade.Completed:Connect(function()
            if overlay and overlay.Parent then
                overlay:Destroy()
            end
        end)
    end

    local buttons = options.Buttons
    if type(buttons) ~= "table" or #buttons == 0 then
        buttons = {
            {Title = "Cancel"},
            {Title = "Confirm", Primary = true, Callback = options.Callback},
        }
    end

    for idx, bDef in ipairs(buttons) do
        local isPrimary = bDef.Primary == true
        local isDanger = bDef.Danger == true
        local bgCol = isDanger and THEME.Danger or (isPrimary and THEME.Accent or THEME.Elevated)
        local txtCol = isDanger and Color3.fromRGB(255, 255, 255) or (isPrimary and THEME.AccentInverse or THEME.TextPrimary)

        local btn = Instance.new("TextButton")
        btn.LayoutOrder = idx
        btn.Parent = btnRow
        btn.Size = UDim2.new(0, math.max(#tostring(bDef.Title or "OK") * 8 + 26, 76), 0, 30)
        btn.BackgroundColor3 = bgCol
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.Text = tostring(bDef.Title or "OK")
        btn.TextColor3 = txtCol
        btn.TextSize = 11
        btn.AutoButtonColor = false
        btn.ZIndex = 93

        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 7)
        bc.Parent = btn

        if not isPrimary and not isDanger then
            local bs = Instance.new("UIStroke")
            bs.Color = THEME.Border
            bs.Thickness = 1
            bs.Parent = btn
        end

        local safeBtnCb = WrapCallback("DialogButton", bDef.Title or "OK", bDef.Callback or bDef.callback)
        btn.MouseButton1Click:Connect(function()
            closeDialog()
            if safeBtnCb then
                task.spawn(safeBtnCb)
            end
        end)
    end

    if options.DismissOnBackdrop == true then
        overlay.MouseButton1Click:Connect(closeDialog)
    end

    TweenService:Create(overlay, TWEEN_SMOOTH, {BackgroundTransparency = 0.42}):Play()
    TweenService:Create(modalScale, TWEEN_SPRING, {Scale = 1}):Play()

    return {
        Close = closeDialog,
    }
end
