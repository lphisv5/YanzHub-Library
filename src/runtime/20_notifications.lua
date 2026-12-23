-- [ STACKED TOAST NOTIFICATION SYSTEM ]
notificationsDisabled = false
local ShowNotification
local SetNotificationsDisabled
do
    local ToastContainer = Instance.new("Frame")
    ToastContainer.Name = "ToastContainer"
    ToastContainer.Parent = YanzHubUI
    ToastContainer.BackgroundTransparency = 1
    ToastContainer.AnchorPoint = Vector2.new(1, 1)
    ToastContainer.Position = UDim2.new(1, -20, 1, -20)
    ToastContainer.Size = UDim2.new(0, 310, 0, 260)
    ToastContainer.ZIndex = 120

    local ToastLayout = Instance.new("UIListLayout")
    ToastLayout.Parent = ToastContainer
    ToastLayout.SortOrder = Enum.SortOrder.LayoutOrder
    ToastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    ToastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    ToastLayout.Padding = UDim.new(0, 8)

    local toastOrderCounter = 0

    local function ClearAllToasts()
        for _, child in ipairs(ToastContainer:GetChildren()) do
            if child:IsA("Frame") then
                child:Destroy()
            end
        end
    end

    ShowNotification = function(message, titleText, accentColor, iconName)
        if notificationsDisabled then
            return
        end
        toastOrderCounter = toastOrderCounter + 1

        local toast = Instance.new("Frame")
        toast.Name = "Toast_" .. toastOrderCounter
        toast.LayoutOrder = toastOrderCounter
        toast.Parent = ToastContainer
        toast.BackgroundColor3 = THEME.Sidebar
        toast.BackgroundTransparency = 1
        toast.Size = UDim2.new(1, 0, 0, 56)
        toast.ClipsDescendants = true
        toast.ZIndex = 121

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = toast

        local stroke = Instance.new("UIStroke")
        stroke.Color = THEME.BorderBright
        stroke.Thickness = 1
        stroke.Transparency = 1
        stroke.Parent = toast

        local accentBar = Instance.new("Frame")
        accentBar.Parent = toast
        accentBar.BackgroundColor3 = accentColor or THEME.Accent
        accentBar.BorderSizePixel = 0
        accentBar.Position = UDim2.new(0, 0, 0, 10)
        accentBar.Size = UDim2.new(0, 3, 1, -20)
        accentBar.ZIndex = 122

        local accentCorner = Instance.new("UICorner")
        accentCorner.CornerRadius = UDim.new(1, 0)
        accentCorner.Parent = accentBar

        local icon = IconEngine.Create(iconName or "spark", toast, 14, accentColor or THEME.Accent, 122)
        icon.AnchorPoint = Vector2.new(0, 0.5)
        icon.Position = UDim2.new(0, 16, 0.5, 0)

        local heading = Instance.new("TextLabel")
        heading.Parent = toast
        heading.BackgroundTransparency = 1
        heading.Position = UDim2.new(0, 40, 0, 9)
        heading.Size = UDim2.new(1, -52, 0, 16)
        heading.Font = Enum.Font.GothamBold
        heading.Text = titleText or "YanzHub"
        heading.TextColor3 = THEME.TextPrimary
        heading.TextSize = 12
        heading.TextXAlignment = Enum.TextXAlignment.Left
        heading.TextTransparency = 1
        heading.ZIndex = 122

        local body = Instance.new("TextLabel")
        body.Parent = toast
        body.BackgroundTransparency = 1
        body.Position = UDim2.new(0, 40, 0, 27)
        body.Size = UDim2.new(1, -52, 0, 18)
        body.Font = Enum.Font.Gotham
        body.Text = message or "Action unavailable."
        body.TextColor3 = THEME.TextSecondary
        body.TextSize = 11
        body.TextXAlignment = Enum.TextXAlignment.Left
        body.TextTruncate = Enum.TextTruncate.AtEnd
        body.TextTransparency = 1
        body.ZIndex = 122

        local progress = Instance.new("Frame")
        progress.Parent = toast
        progress.BackgroundColor3 = accentColor or THEME.Accent
        progress.BackgroundTransparency = 0.72
        progress.BorderSizePixel = 0
        progress.Position = UDim2.new(0, 0, 1, -2)
        progress.Size = UDim2.new(1, 0, 0, 2)
        progress.ZIndex = 122

        TweenService:Create(toast, TWEEN_SMOOTH, {BackgroundTransparency = transparentBgEnabled and 0.20 or 0.04}):Play()
        TweenService:Create(stroke, TWEEN_SMOOTH, {Transparency = 0.2}):Play()
        TweenService:Create(heading, TWEEN_SMOOTH, {TextTransparency = 0}):Play()
        TweenService:Create(body, TWEEN_SMOOTH, {TextTransparency = 0}):Play()
        TweenService:Create(progress, TweenInfo.new(3.0, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 0, 2)
        }):Play()

        task.delay(3.0, function()
            if not toast or not toast.Parent then return end
            local fadeOut = TweenService:Create(toast, TWEEN_SMOOTH, {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0)
            })
            TweenService:Create(stroke, TWEEN_FAST, {Transparency = 1}):Play()
            TweenService:Create(heading, TWEEN_FAST, {TextTransparency = 1}):Play()
            TweenService:Create(body, TWEEN_FAST, {TextTransparency = 1}):Play()
            fadeOut:Play()
            fadeOut.Completed:Connect(function()
                if toast then toast:Destroy() end
            end)
        end)
    end

    SetNotificationsDisabled = function(disabled, silent)
        notificationsDisabled = (disabled == true)
        if notificationsDisabled then
            ToastContainer.Visible = false
            ClearAllToasts()
        else
            ToastContainer.Visible = true
            if not silent then
                ShowNotification("GUI notifications enabled.", "Settings", THEME.Success)
            end
        end
        if not silent and SaveSettings then
            SaveSettings()
        end
    end
end
