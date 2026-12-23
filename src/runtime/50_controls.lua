local function ClearPageRows()
    ClearRowConnections()
    if activePage and RegisteredTabs[activePage] and type(RegisteredTabs[activePage].Items) == "table" then
        for _, item in ipairs(RegisteredTabs[activePage].Items) do
            item._sync = nil
            item._syncLock = nil
            item._row = nil
        end
    end
    for _, child in ipairs(UI.PageScroll:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("TextButton") then
            child:Destroy()
        end
    end
    keybindValueLabel = nil
end

local function SyncItem(item)
    if type(item) == "table" and type(item._sync) == "function" then
        item._sync()
        return true
    end
    return false
end

local function CreateSectionHeader(text, order)
    local wrap = Instance.new("Frame")
    wrap.Name = "Section_" .. text
    wrap.LayoutOrder = order
    wrap.Parent = UI.PageScroll
    wrap.BackgroundTransparency = 1
    wrap.Size = UDim2.new(1, 0, 0, 26)
    wrap.ZIndex = 5

    local lbl = Instance.new("TextLabel")
    lbl.Parent = wrap
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 2, 0, 6)
    lbl.Size = UDim2.new(0, 200, 0, 16)
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = string.upper(text)
    lbl.TextColor3 = THEME.TextMuted
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6

    local line = Instance.new("Frame")
    line.Parent = wrap
    line.BackgroundColor3 = THEME.Border
    line.BorderSizePixel = 0
    line.Position = UDim2.new(0, 0, 1, -1)
    line.Size = UDim2.new(1, 0, 0, 1)
    line.ZIndex = 5
end

-- -------------------------------------------------------------
-- [ MODULAR CONTROL RENDERERS ]
-- -------------------------------------------------------------
local ControlRenderers = {}

local function FormatSliderNumber(value, increment)
    local step = (type(increment) == "number" and increment > 0) and increment or 1
    if step >= 1 and math.floor(step) == step then
        return tostring(math.floor(value + 0.5))
    end
    local stepStr = tostring(step)
    local dotPos = string.find(stepStr, ".", 1, true)
    local decimals = dotPos and math.min(#stepStr - dotPos, 4) or 2
    local formatted = string.format("%." .. tostring(decimals) .. "f", value)
    formatted = string.gsub(formatted, "(%.%d-)0+$", "%1")
    formatted = string.gsub(formatted, "%.$", "")
    return formatted
end

function ControlRenderers.FormatDropdownSummary(definition)
    if definition.multi then
        local selectedMap = definition.selectedMap or {}
        local labels = {}
        for _, opt in ipairs(definition.dropdown or {}) do
            if selectedMap[opt.value] then
                table.insert(labels, opt.label)
            end
        end
        if #labels == 0 then
            return "None"
        elseif #labels <= 2 then
            return table.concat(labels, ", ")
        end
        return tostring(#labels) .. " selected"
    end
    return definition.selectedLabel or tostring(definition.selectedValue or "Select...")
end

-- [ 1. LABEL / PARAGRAPH RENDERER ]
function ControlRenderers.Paragraph(row, definition)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Size = UDim2.new(1, 0, 0, 0)

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 12)
    pad.PaddingBottom = UDim.new(0, 12)
    pad.PaddingLeft = UDim.new(0, definition.accentColor and 20 or 16)
    pad.PaddingRight = UDim.new(0, 16)
    pad.Parent = row

    if definition.accentColor then
        local accentBar = Instance.new("Frame")
        accentBar.Name = "AccentBar"
        accentBar.Parent = row
        accentBar.BackgroundColor3 = definition.accentColor
        accentBar.BorderSizePixel = 0
        accentBar.Position = UDim2.new(0, -12, 0, 2)
        accentBar.Size = UDim2.new(0, 3, 1, -4)
        accentBar.ZIndex = 6
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(1, 0)
        c.Parent = accentBar
    end

    local stack = Instance.new("Frame")
    stack.Parent = row
    stack.BackgroundTransparency = 1
    stack.Size = UDim2.new(1, 0, 0, 0)
    stack.AutomaticSize = Enum.AutomaticSize.Y
    stack.ZIndex = 6

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
    layout.Parent = stack

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Name = "Title"
    titleLbl.LayoutOrder = 1
    titleLbl.Parent = stack
    titleLbl.BackgroundTransparency = 1
    titleLbl.Size = UDim2.new(1, 0, 0, 0)
    titleLbl.AutomaticSize = Enum.AutomaticSize.Y
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.Text = definition.title or ""
    titleLbl.TextColor3 = definition.textColor or THEME.TextPrimary
    titleLbl.TextSize = definition.isLabel and 12 or 13
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.TextWrapped = true
    titleLbl.Visible = (definition.title ~= nil and definition.title ~= "")
    titleLbl.ZIndex = 6

    local bodyLbl = Instance.new("TextLabel")
    bodyLbl.Name = "Body"
    bodyLbl.LayoutOrder = 2
    bodyLbl.Parent = stack
    bodyLbl.BackgroundTransparency = 1
    bodyLbl.Size = UDim2.new(1, 0, 0, 0)
    bodyLbl.AutomaticSize = Enum.AutomaticSize.Y
    bodyLbl.Font = Enum.Font.Gotham
    bodyLbl.Text = definition.description or ""
    bodyLbl.TextColor3 = THEME.TextSecondary
    bodyLbl.TextSize = 11
    bodyLbl.TextXAlignment = Enum.TextXAlignment.Left
    bodyLbl.TextWrapped = true
    bodyLbl.Visible = (definition.description ~= nil and definition.description ~= "")
    bodyLbl.ZIndex = 6

    definition._refs = {
        row = row,
        titleLabel = titleLbl,
        bodyLabel = bodyLbl,
    }
end

-- [ 2. SLIDER RENDERER ]
function ControlRenderers.Slider(row, definition)
    local minVal = definition.min or 0
    local maxVal = definition.max or 100
    local step = definition.increment or 1
    local suffix = definition.suffix or ""
    local curVal = definition.value or minVal

    local valueBox = Instance.new("TextBox")
    valueBox.Name = "SliderValueBox"
    valueBox.Parent = row
    valueBox.AnchorPoint = Vector2.new(1, 0)
    valueBox.Position = UDim2.new(1, -14, 0, 12)
    valueBox.Size = UDim2.new(0, 76, 0, 24)
    valueBox.BackgroundColor3 = THEME.Elevated
    valueBox.BorderSizePixel = 0
    valueBox.Font = Enum.Font.GothamBold
    valueBox.Text = FormatSliderNumber(curVal, step) .. suffix
    valueBox.TextColor3 = THEME.TextPrimary
    valueBox.TextSize = 11
    valueBox.ClearTextOnFocus = false
    valueBox.ZIndex = 7

    local vbCorner = Instance.new("UICorner")
    vbCorner.CornerRadius = UDim.new(0, 6)
    vbCorner.Parent = valueBox

    local vbStroke = Instance.new("UIStroke")
    vbStroke.Color = THEME.Border
    vbStroke.Thickness = 1
    vbStroke.Parent = valueBox

    local trackHit = Instance.new("TextButton")
    trackHit.Name = "SliderHitArea"
    trackHit.Parent = row
    trackHit.BackgroundTransparency = 1
    trackHit.Position = UDim2.new(0, 16, 0, 52)
    trackHit.Size = UDim2.new(1, -32, 0, 20)
    trackHit.Text = ""
    trackHit.AutoButtonColor = false
    trackHit.ZIndex = 7

    local trackBg = Instance.new("Frame")
    trackBg.Parent = trackHit
    trackBg.AnchorPoint = Vector2.new(0, 0.5)
    trackBg.Position = UDim2.new(0, 0, 0.5, 0)
    trackBg.Size = UDim2.new(1, 0, 0, 5)
    trackBg.BackgroundColor3 = THEME.Elevated
    trackBg.BorderSizePixel = 0
    trackBg.ZIndex = 7

    local bgCorner = Instance.new("UICorner")
    bgCorner.CornerRadius = UDim.new(1, 0)
    bgCorner.Parent = trackBg

    local fill = Instance.new("Frame")
    fill.Parent = trackBg
    fill.BackgroundColor3 = THEME.Accent
    fill.BorderSizePixel = 0
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.ZIndex = 8

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local thumb = Instance.new("Frame")
    thumb.Parent = trackBg
    thumb.AnchorPoint = Vector2.new(0.5, 0.5)
    thumb.Position = UDim2.new(0, 0, 0.5, 0)
    thumb.Size = UDim2.new(0, 14, 0, 14)
    thumb.BackgroundColor3 = THEME.Accent
    thumb.BorderSizePixel = 0
    thumb.ZIndex = 9

    local thumbCorner = Instance.new("UICorner")
    thumbCorner.CornerRadius = UDim.new(1, 0)
    thumbCorner.Parent = thumb

    local thumbStroke = Instance.new("UIStroke")
    thumbStroke.Color = THEME.AccentInverse
    thumbStroke.Thickness = 2
    thumbStroke.Parent = thumb

    local function snapValue(rawVal)
        minVal = definition.min or 0
        maxVal = definition.max or 100
        step = definition.increment or 1
        local clamped = math.clamp(rawVal, minVal, maxVal)
        if step > 0 then
            clamped = minVal + math.floor(((clamped - minVal) / step) + 0.5) * step
            clamped = math.clamp(clamped, minVal, maxVal)
            clamped = tonumber(FormatSliderNumber(clamped, step)) or clamped
        end
        return clamped
    end

    local function renderValue(val, animated)
        minVal = definition.min or 0
        maxVal = definition.max or 100
        step = definition.increment or 1
        suffix = definition.suffix or ""
        curVal = val
        local span = math.max(maxVal - minVal, 0.0001)
        local pct = math.clamp((val - minVal) / span, 0, 1)
        if UserInputService:GetFocusedTextBox() ~= valueBox then
            valueBox.Text = FormatSliderNumber(val, step) .. suffix
        end
        if animated then
            TweenService:Create(fill, TWEEN_FAST, {Size = UDim2.new(pct, 0, 1, 0)}):Play()
            TweenService:Create(thumb, TWEEN_FAST, {Position = UDim2.new(pct, 0, 0.5, 0)}):Play()
        else
            fill.Size = UDim2.new(pct, 0, 1, 0)
            thumb.Position = UDim2.new(pct, 0, 0.5, 0)
        end
    end

    renderValue(snapValue(curVal), false)

    definition._row = row
    definition._sync = function()
        if not row.Parent then return end
        renderValue(snapValue(definition.value or (definition.min or 0)), true)
    end

    local function commitValue(newVal, fireCb, shouldSave)
        local snapped = snapValue(newVal)
        local changed = (snapped ~= definition.value)
        definition.value = snapped
        renderValue(snapped, false)
        if shouldSave and definition.save ~= false and type(definition.stateKey) == "string" then
            ConfigStore.sliders[definition.stateKey] = snapped
            ConfigStore.pendingSliders[definition.stateKey] = nil
            if SaveSettings then SaveSettings() end
        end
        if fireCb and changed and type(definition.onChange) == "function" then
            task.spawn(definition.onChange, snapped)
        end
    end

    local dragging = false
    local function updateFromScreenX(screenX)
        minVal = definition.min or 0
        maxVal = definition.max or 100
        local absPos = trackBg.AbsolutePosition.X
        local absWidth = math.max(trackBg.AbsoluteSize.X, 1)
        local pct = math.clamp((screenX - absPos) / absWidth, 0, 1)
        local raw = minVal + (maxVal - minVal) * pct
        commitValue(raw, definition.live ~= false, false)
    end

    trackHit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            TweenService:Create(thumb, TWEEN_FAST, {Size = UDim2.new(0, 16, 0, 16)}):Play()
            updateFromScreenX(input.Position.X)
        end
    end)

    local moveConn = TrackRowConnection(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromScreenX(input.Position.X)
        end
    end))

    local endConn = TrackRowConnection(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            TweenService:Create(thumb, TWEEN_FAST, {Size = UDim2.new(0, 14, 0, 14)}):Play()
            if definition.live == false and type(definition.onChange) == "function" then
                task.spawn(definition.onChange, definition.value)
            end
            if definition.save ~= false and type(definition.stateKey) == "string" then
                ConfigStore.sliders[definition.stateKey] = definition.value
                ConfigStore.pendingSliders[definition.stateKey] = nil
                if SaveSettings then SaveSettings() end
            end
        end
    end))

    row.AncestryChanged:Connect(function(_, parent)
        if not parent then
            pcall(function() moveConn:Disconnect() end)
            pcall(function() endConn:Disconnect() end)
        end
    end)

    valueBox.Focused:Connect(function()
        valueBox.Text = FormatSliderNumber(definition.value or curVal, step)
        TweenService:Create(vbStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
    end)

    valueBox.FocusLost:Connect(function()
        TweenService:Create(vbStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
        local parsed = tonumber(string.match(valueBox.Text, "[%-]?%d+%.?%d*"))
        if parsed then
            commitValue(parsed, true, true)
        else
            renderValue(definition.value or curVal, false)
        end
    end)
end

-- [ 3. TEXT INPUT RENDERER ]
function ControlRenderers.Input(row, definition)
    local boxFrame = Instance.new("Frame")
    boxFrame.Name = "InputBoxFrame"
    boxFrame.Parent = row
    boxFrame.AnchorPoint = Vector2.new(1, 0.5)
    boxFrame.Position = UDim2.new(1, -14, 0.5, 0)
    boxFrame.Size = UDim2.new(0, 174, 0, 32)
    boxFrame.BackgroundColor3 = THEME.Elevated
    boxFrame.BorderSizePixel = 0
    boxFrame.ZIndex = 6

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = boxFrame

    local stroke = Instance.new("UIStroke")
    stroke.Color = THEME.Border
    stroke.Thickness = 1
    stroke.Parent = boxFrame

    local tb = Instance.new("TextBox")
    tb.Name = "InputBox"
    tb.Parent = boxFrame
    tb.BackgroundTransparency = 1
    tb.Position = UDim2.new(0, 10, 0, 0)
    tb.Size = UDim2.new(1, -20, 1, 0)
    tb.Font = Enum.Font.GothamMedium
    tb.PlaceholderText = definition.placeholder or "Type here..."
    tb.PlaceholderColor3 = THEME.TextMuted
    tb.Text = tostring(definition.value or "")
    tb.TextColor3 = THEME.TextPrimary
    tb.TextSize = 11
    tb.TextXAlignment = Enum.TextXAlignment.Left
    tb.ClearTextOnFocus = definition.clearOnFocus == true
    tb.ClipsDescendants = true
    tb.ZIndex = 7

    local function sanitize(txt)
        txt = tostring(txt or "")
        if definition.numeric then
            local num = string.match(txt, "^%-?%d*%.?%d*") or ""
            return num
        end
        return txt
    end

    tb.Focused:Connect(function()
        TweenService:Create(stroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
    end)

    if definition.triggerOnChanged then
        tb:GetPropertyChangedSignal("Text"):Connect(function()
            local cleaned = sanitize(tb.Text)
            if cleaned ~= tb.Text then
                tb.Text = cleaned
                return
            end
            definition.value = cleaned
            if type(definition.onChange) == "function" then
                task.spawn(definition.onChange, cleaned, false)
            end
        end)
    end

    tb.FocusLost:Connect(function(enterPressed)
        TweenService:Create(stroke, TWEEN_FAST, {Color = THEME.Border}):Play()
        local cleaned = sanitize(tb.Text)
        tb.Text = cleaned
        definition.value = cleaned
        if definition.save ~= false and type(definition.stateKey) == "string" then
            ConfigStore.inputs[definition.stateKey] = cleaned
            ConfigStore.pendingInputs[definition.stateKey] = nil
            if SaveSettings then SaveSettings() end
        end
        if type(definition.onChange) == "function" then
            task.spawn(definition.onChange, cleaned, enterPressed)
        end
    end)

    definition._row = row
    definition._sync = function()
        if not row.Parent then return end
        tb.PlaceholderText = definition.placeholder or "Type here..."
        if UserInputService:GetFocusedTextBox() ~= tb then
            tb.Text = sanitize(definition.value or "")
        end
    end
end

-- [ 4. DROPDOWN RENDERER ]
function ControlRenderers.Dropdown(row, definition, rowHeight)
    local options = definition.dropdown
    local isMulti = definition.multi == true
    local isOpen = false

    local selector = Instance.new("TextButton")
    selector.Name = "DropdownSelector"
    selector.Parent = row
    selector.AnchorPoint = Vector2.new(1, 0.5)
    selector.Position = UDim2.new(1, -14, 0, 33)
    selector.Size = UDim2.new(0, 168, 0, 32)
    selector.BackgroundColor3 = THEME.Elevated
    selector.BorderSizePixel = 0
    selector.Text = ""
    selector.AutoButtonColor = false
    selector.ZIndex = 7

    local selectorCorner = Instance.new("UICorner")
    selectorCorner.CornerRadius = UDim.new(0, 7)
    selectorCorner.Parent = selector

    local selectorStroke = Instance.new("UIStroke")
    selectorStroke.Color = THEME.Border
    selectorStroke.Thickness = 1
    selectorStroke.Parent = selector

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Parent = selector
    valueLabel.BackgroundTransparency = 1
    valueLabel.Position = UDim2.new(0, 10, 0, 0)
    valueLabel.Size = UDim2.new(1, -32, 1, 0)
    valueLabel.Font = Enum.Font.GothamMedium
    valueLabel.Text = ControlRenderers.FormatDropdownSummary(definition)
    valueLabel.TextColor3 = THEME.TextPrimary
    valueLabel.TextSize = 11
    valueLabel.TextXAlignment = Enum.TextXAlignment.Left
    valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
    valueLabel.ZIndex = 8

    local arrow = IconEngine.Create("chevron", selector, 11, THEME.TextSecondary, 8)
    arrow.AnchorPoint = Vector2.new(1, 0.5)
    arrow.Position = UDim2.new(1, -9, 0.5, 0)

    local optionList = Instance.new("ScrollingFrame")
    optionList.Name = "DropdownOptions"
    optionList.Parent = row
    optionList.Position = UDim2.new(0, 12, 0, 66)
    optionList.Size = UDim2.new(1, -24, 0, 0)
    optionList.BackgroundColor3 = THEME.Elevated
    optionList.BorderSizePixel = 0
    optionList.ScrollBarThickness = 3
    optionList.ScrollBarImageColor3 = THEME.BorderBright
    optionList.CanvasSize = UDim2.new(0, 0, 0, #options * 30 + 6)
    optionList.AutomaticCanvasSize = Enum.AutomaticSize.None
    optionList.Visible = false
    optionList.ZIndex = 20

    local listCorner = Instance.new("UICorner")
    listCorner.CornerRadius = UDim.new(0, 7)
    listCorner.Parent = optionList

    local listStroke = Instance.new("UIStroke")
    listStroke.Color = THEME.Border
    listStroke.Thickness = 1
    listStroke.Parent = optionList

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 1)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = optionList

    local listPadding = Instance.new("UIPadding")
    listPadding.PaddingTop = UDim.new(0, 3)
    listPadding.PaddingBottom = UDim.new(0, 3)
    listPadding.PaddingLeft = UDim.new(0, 3)
    listPadding.PaddingRight = UDim.new(0, 3)
    listPadding.Parent = optionList

    local optionRefs = {}

    local function isOptionSelected(optVal)
        if isMulti then
            return definition.selectedMap and definition.selectedMap[optVal] == true
        end
        return definition.selectedValue == optVal
    end

    local function refreshOptionVisuals()
        valueLabel.Text = ControlRenderers.FormatDropdownSummary(definition)
        for _, ref in ipairs(optionRefs) do
            local sel = isOptionSelected(ref.value)
            ref.label.TextColor3 = sel and THEME.Accent or THEME.TextSecondary
            if ref.checkBox then
                ref.checkBox.BackgroundColor3 = sel and THEME.Accent or THEME.Card
                ref.checkMark.Visible = sel
            end
        end
    end

    for index, option in ipairs(options) do
        local optionButton = Instance.new("TextButton")
        optionButton.Name = "DropdownOption_" .. tostring(index)
        optionButton.LayoutOrder = index
        optionButton.Parent = optionList
        optionButton.Size = UDim2.new(1, -6, 0, 28)
        optionButton.BackgroundColor3 = THEME.Card
        optionButton.BackgroundTransparency = 1
        optionButton.BorderSizePixel = 0
        optionButton.Text = ""
        optionButton.AutoButtonColor = false
        optionButton.ZIndex = 21

        local optCorner = Instance.new("UICorner")
        optCorner.CornerRadius = UDim.new(0, 5)
        optCorner.Parent = optionButton

        local checkBox, checkMark
        if isMulti then
            checkBox = Instance.new("Frame")
            checkBox.Parent = optionButton
            checkBox.AnchorPoint = Vector2.new(0, 0.5)
            checkBox.Position = UDim2.new(0, 8, 0.5, 0)
            checkBox.Size = UDim2.new(0, 14, 0, 14)
            checkBox.BackgroundColor3 = THEME.Card
            checkBox.BorderSizePixel = 0
            checkBox.ZIndex = 22

            local cbCorner = Instance.new("UICorner")
            cbCorner.CornerRadius = UDim.new(0, 4)
            cbCorner.Parent = checkBox

            local cbStroke = Instance.new("UIStroke")
            cbStroke.Color = THEME.BorderBright
            cbStroke.Thickness = 1
            cbStroke.Parent = checkBox

            checkMark = Instance.new("TextLabel")
            checkMark.Parent = checkBox
            checkMark.BackgroundTransparency = 1
            checkMark.Size = UDim2.new(1, 0, 1, 0)
            checkMark.Font = Enum.Font.GothamBold
            checkMark.Text = "✓"
            checkMark.TextColor3 = THEME.AccentInverse
            checkMark.TextSize = 10
            checkMark.Visible = false
            checkMark.ZIndex = 23
        end

        local optionText = Instance.new("TextLabel")
        optionText.Parent = optionButton
        optionText.BackgroundTransparency = 1
        optionText.Position = UDim2.new(0, isMulti and 28 or 9, 0, 0)
        optionText.Size = UDim2.new(1, isMulti and -34 or -18, 1, 0)
        optionText.Font = Enum.Font.Gotham
        optionText.Text = option.label
        optionText.TextColor3 = THEME.TextSecondary
        optionText.TextSize = 11
        optionText.TextXAlignment = Enum.TextXAlignment.Left
        optionText.TextTruncate = Enum.TextTruncate.AtEnd
        optionText.ZIndex = 22

        table.insert(optionRefs, {
            value = option.value,
            label = optionText,
            checkBox = checkBox,
            checkMark = checkMark,
        })

        optionButton.MouseEnter:Connect(function()
            optionButton.BackgroundTransparency = 0
            optionText.TextColor3 = THEME.TextPrimary
        end)
        optionButton.MouseLeave:Connect(function()
            optionButton.BackgroundTransparency = 1
            optionText.TextColor3 = isOptionSelected(option.value) and THEME.Accent or THEME.TextSecondary
        end)

        optionButton.MouseButton1Click:Connect(function()
            if isMulti then
                definition.selectedMap = definition.selectedMap or {}
                if definition.selectedMap[option.value] then
                    definition.selectedMap[option.value] = nil
                else
                    definition.selectedMap[option.value] = true
                end
                local selectedList = {}
                local saveArr = {}
                for _, opt in ipairs(options) do
                    if definition.selectedMap[opt.value] then
                        table.insert(selectedList, opt.value)
                        local vt = type(opt.value)
                        table.insert(saveArr, (vt == "string" or vt == "number" or vt == "boolean") and opt.value or opt.label)
                    end
                end
                if type(definition.stateKey) == "string" then
                    dropdownStore.values[definition.stateKey] = saveArr
                    dropdownStore.pending[definition.stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                refreshOptionVisuals()
                if type(definition.onSelect) == "function" then
                    task.spawn(definition.onSelect, definition.selectedMap, selectedList)
                end
            else
                definition.selectedValue = option.value
                definition.selectedLabel = option.label
                if type(definition.stateKey) == "string" then
                    local vt = type(option.value)
                    dropdownStore.values[definition.stateKey] = (vt == "string" or vt == "number" or vt == "boolean") and option.value or option.label
                    dropdownStore.pending[definition.stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                refreshOptionVisuals()
                isOpen = false
                local closeList = TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, 0)})
                TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)}):Play()
                closeList:Play()
                closeList.Completed:Connect(function()
                    if not isOpen and optionList.Parent then
                        optionList.Visible = false
                    end
                end)
                TweenService:Create(selectorStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
                TweenService:Create(arrow, TWEEN_SMOOTH, {Rotation = 0}):Play()
                IconEngine.SetColor(arrow, THEME.TextSecondary, true)
                if type(definition.onSelect) == "function" then
                    task.spawn(definition.onSelect, option.value, index)
                end
            end
        end)
    end

    refreshOptionVisuals()

    definition._row = row
    definition._sync = function()
        if not row.Parent then return end
        refreshOptionVisuals()
    end

    selector.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        local visibleCount = math.min(#options, 5)
        local listHeight = visibleCount * 29 + 7

        if isOpen then
            optionList.Visible = true
            optionList.Size = UDim2.new(1, -24, 0, 0)
            TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, listHeight)}):Play()
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight + listHeight + 8)}):Play()
        else
            local closeList = TweenService:Create(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, 0)})
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)}):Play()
            closeList:Play()
            closeList.Completed:Connect(function()
                if not isOpen and optionList.Parent then
                    optionList.Visible = false
                end
            end)
        end

        TweenService:Create(selectorStroke, TWEEN_FAST, {Color = isOpen and THEME.Accent or THEME.Border}):Play()
        TweenService:Create(arrow, TWEEN_SMOOTH, {Rotation = isOpen and 180 or 0}):Play()
        IconEngine.SetColor(arrow, isOpen and THEME.Accent or THEME.TextSecondary, true)
    end)
end

-- [ 5. COLOR PICKER RENDERER ]
function ControlRenderers.ColorPicker(row, definition, rowHeight)
    local curColor = definition.value or Color3.fromRGB(255, 255, 255)
    local h, s, v = Color3.toHSV(curColor)
    local isOpen = false
    local DRAWER_HEIGHT = 178

    local pill = Instance.new("TextButton")
    pill.Name = "ColorPickerPill"
    pill.Parent = row
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -14, 0, 33)
    pill.Size = UDim2.new(0, 104, 0, 30)
    pill.BackgroundColor3 = THEME.Elevated
    pill.BorderSizePixel = 0
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.ZIndex = 7

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 7)
    pillCorner.Parent = pill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = pill

    local previewSwatch = Instance.new("Frame")
    previewSwatch.Parent = pill
    previewSwatch.AnchorPoint = Vector2.new(0, 0.5)
    previewSwatch.Position = UDim2.new(0, 7, 0.5, 0)
    previewSwatch.Size = UDim2.new(0, 16, 0, 16)
    previewSwatch.BackgroundColor3 = curColor
    previewSwatch.BorderSizePixel = 0
    previewSwatch.ZIndex = 8

    local swCorner = Instance.new("UICorner")
    swCorner.CornerRadius = UDim.new(0, 4)
    swCorner.Parent = previewSwatch

    local swStroke = Instance.new("UIStroke")
    swStroke.Color = THEME.BorderBright
    swStroke.Thickness = 1
    swStroke.Parent = previewSwatch

    local pillHexLabel = Instance.new("TextLabel")
    pillHexLabel.Parent = pill
    pillHexLabel.BackgroundTransparency = 1
    pillHexLabel.Position = UDim2.new(0, 29, 0, 0)
    pillHexLabel.Size = UDim2.new(1, -35, 1, 0)
    pillHexLabel.Font = Enum.Font.GothamBold
    pillHexLabel.Text = Color3ToHex(curColor)
    pillHexLabel.TextColor3 = THEME.TextPrimary
    pillHexLabel.TextSize = 10
    pillHexLabel.TextXAlignment = Enum.TextXAlignment.Left
    pillHexLabel.ZIndex = 8

    local drawer = Instance.new("Frame")
    drawer.Name = "ColorDrawer"
    drawer.Parent = row
    drawer.Position = UDim2.new(0, 14, 0, 68)
    drawer.Size = UDim2.new(1, -28, 0, 0)
    drawer.BackgroundColor3 = THEME.Elevated
    drawer.BorderSizePixel = 0
    drawer.ClipsDescendants = true
    drawer.Visible = false
    drawer.ZIndex = 12

    local drawerCorner = Instance.new("UICorner")
    drawerCorner.CornerRadius = UDim.new(0, 8)
    drawerCorner.Parent = drawer

    local drawerStroke = Instance.new("UIStroke")
    drawerStroke.Color = THEME.Border
    drawerStroke.Thickness = 1
    drawerStroke.Parent = drawer

    local svPad = Instance.new("TextButton")
    svPad.Parent = drawer
    svPad.Position = UDim2.new(0, 10, 0, 10)
    svPad.Size = UDim2.new(1, -20, 0, 102)
    svPad.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
    svPad.BorderSizePixel = 0
    svPad.Text = ""
    svPad.AutoButtonColor = false
    svPad.ClipsDescendants = true
    svPad.ZIndex = 13

    local svCorner = Instance.new("UICorner")
    svCorner.CornerRadius = UDim.new(0, 6)
    svCorner.Parent = svPad

    local whiteOverlay = Instance.new("Frame")
    whiteOverlay.Parent = svPad
    whiteOverlay.Size = UDim2.new(1, 0, 1, 0)
    whiteOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    whiteOverlay.BorderSizePixel = 0
    whiteOverlay.ZIndex = 14
    local wGrad = Instance.new("UIGradient")
    wGrad.Transparency = NumberSequence.new(0, 1)
    wGrad.Parent = whiteOverlay

    local blackOverlay = Instance.new("Frame")
    blackOverlay.Parent = svPad
    blackOverlay.Size = UDim2.new(1, 0, 1, 0)
    blackOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    blackOverlay.BorderSizePixel = 0
    blackOverlay.ZIndex = 15
    local bGrad = Instance.new("UIGradient")
    bGrad.Rotation = 90
    bGrad.Transparency = NumberSequence.new(1, 0)
    bGrad.Parent = blackOverlay

    local svCursor = Instance.new("Frame")
    svCursor.Parent = svPad
    svCursor.AnchorPoint = Vector2.new(0.5, 0.5)
    svCursor.Size = UDim2.new(0, 12, 0, 12)
    svCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    svCursor.BackgroundTransparency = 0.2
    svCursor.ZIndex = 16
    local curC = Instance.new("UICorner")
    curC.CornerRadius = UDim.new(1, 0)
    curC.Parent = svCursor
    local curS = Instance.new("UIStroke")
    curS.Color = Color3.fromRGB(0, 0, 0)
    curS.Thickness = 1.5
    curS.Parent = svCursor

    local hueBar = Instance.new("TextButton")
    hueBar.Parent = drawer
    hueBar.Position = UDim2.new(0, 10, 0, 120)
    hueBar.Size = UDim2.new(1, -20, 0, 14)
    hueBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueBar.BorderSizePixel = 0
    hueBar.Text = ""
    hueBar.AutoButtonColor = false
    hueBar.ZIndex = 13

    local hueCorner = Instance.new("UICorner")
    hueCorner.CornerRadius = UDim.new(1, 0)
    hueCorner.Parent = hueBar

    local hueGrad = Instance.new("UIGradient")
    hueGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
        ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
        ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
    })
    hueGrad.Parent = hueBar

    local hueThumb = Instance.new("Frame")
    hueThumb.Parent = hueBar
    hueThumb.AnchorPoint = Vector2.new(0.5, 0.5)
    hueThumb.Size = UDim2.new(0, 8, 1, 4)
    hueThumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueThumb.ZIndex = 14
    local htC = Instance.new("UICorner")
    htC.CornerRadius = UDim.new(1, 0)
    htC.Parent = hueThumb
    local htS = Instance.new("UIStroke")
    htS.Color = Color3.fromRGB(0, 0, 0)
    htS.Thickness = 1.2
    htS.Parent = hueThumb

    local hexInput = Instance.new("TextBox")
    hexInput.Parent = drawer
    hexInput.Position = UDim2.new(0, 10, 0, 144)
    hexInput.Size = UDim2.new(0, 84, 0, 24)
    hexInput.BackgroundColor3 = THEME.Card
    hexInput.BorderSizePixel = 0
    hexInput.Font = Enum.Font.GothamBold
    hexInput.Text = Color3ToHex(curColor)
    hexInput.TextColor3 = THEME.TextPrimary
    hexInput.TextSize = 10
    hexInput.ClearTextOnFocus = false
    hexInput.ZIndex = 14
    local hiC = Instance.new("UICorner")
    hiC.CornerRadius = UDim.new(0, 5)
    hiC.Parent = hexInput
    local hiS = Instance.new("UIStroke")
    hiS.Color = THEME.Border
    hiS.Thickness = 1
    hiS.Parent = hexInput

    local function syncColorVisuals(fireCb, shouldSave)
        curColor = Color3.fromHSV(h, s, v)
        definition.value = curColor
        local hex = Color3ToHex(curColor)
        svPad.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
        hueThumb.Position = UDim2.new(h, 0, 0.5, 0)
        previewSwatch.BackgroundColor3 = curColor
        pillHexLabel.Text = hex
        if UserInputService:GetFocusedTextBox() ~= hexInput then
            hexInput.Text = hex
        end

        if shouldSave and definition.save ~= false and type(definition.stateKey) == "string" then
            ConfigStore.colors[definition.stateKey] = hex
            ConfigStore.pendingColors[definition.stateKey] = nil
            if SaveSettings then SaveSettings() end
        end
        if fireCb and type(definition.onChange) == "function" then
            task.spawn(definition.onChange, curColor)
        end
    end

    definition._row = row
    definition._sync = function()
        if not row.Parent then return end
        local targetColor = definition.value or Color3.fromRGB(255, 255, 255)
        h, s, v = Color3.toHSV(targetColor)
        syncColorVisuals(false, false)
    end

    local presets = {
        Color3.fromRGB(255, 255, 255),
        Color3.fromRGB(248, 113, 113),
        Color3.fromRGB(251, 191, 36),
        Color3.fromRGB(74, 222, 128),
        Color3.fromRGB(56, 189, 248),
        Color3.fromRGB(168, 85, 247),
    }
    for idx, pCol in ipairs(presets) do
        local pBtn = Instance.new("TextButton")
        pBtn.Parent = drawer
        pBtn.AnchorPoint = Vector2.new(1, 0)
        pBtn.Position = UDim2.new(1, -10 - ((#presets - idx) * 24), 0, 147)
        pBtn.Size = UDim2.new(0, 18, 0, 18)
        pBtn.BackgroundColor3 = pCol
        pBtn.Text = ""
        pBtn.AutoButtonColor = false
        pBtn.ZIndex = 14
        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(1, 0)
        pc.Parent = pBtn
        local ps = Instance.new("UIStroke")
        ps.Color = THEME.BorderBright
        ps.Thickness = 1
        ps.Parent = pBtn
        pBtn.MouseButton1Click:Connect(function()
            h, s, v = Color3.toHSV(pCol)
            syncColorVisuals(true, true)
        end)
    end

    syncColorVisuals(false, false)

    local dragMode = nil
    local function handleDrag(pos)
        if dragMode == "sv" then
            local px = math.clamp((pos.X - svPad.AbsolutePosition.X) / math.max(svPad.AbsoluteSize.X, 1), 0, 1)
            local py = math.clamp((pos.Y - svPad.AbsolutePosition.Y) / math.max(svPad.AbsoluteSize.Y, 1), 0, 1)
            s = px
            v = 1 - py
            syncColorVisuals(true, false)
        elseif dragMode == "hue" then
            h = math.clamp((pos.X - hueBar.AbsolutePosition.X) / math.max(hueBar.AbsoluteSize.X, 1), 0, 1)
            syncColorVisuals(true, false)
        end
    end

    svPad.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragMode = "sv"
            handleDrag(input.Position)
        end
    end)

    hueBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragMode = "hue"
            handleDrag(input.Position)
        end
    end)

    local cMove = TrackRowConnection(UserInputService.InputChanged:Connect(function(input)
        if dragMode and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            handleDrag(input.Position)
        end
    end))

    local cEnd = TrackRowConnection(UserInputService.InputEnded:Connect(function(input)
        if dragMode and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragMode = nil
            syncColorVisuals(false, true)
        end
    end))

    row.AncestryChanged:Connect(function(_, parent)
        if not parent then
            pcall(function() cMove:Disconnect() end)
            pcall(function() cEnd:Disconnect() end)
        end
    end)

    hexInput.FocusLost:Connect(function()
        local parsed = HexToColor3(hexInput.Text)
        if parsed then
            h, s, v = Color3.toHSV(parsed)
            syncColorVisuals(true, true)
        else
            hexInput.Text = Color3ToHex(curColor)
        end
    end)

    pill.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        if isOpen then
            drawer.Visible = true
            drawer.Size = UDim2.new(1, -28, 0, 0)
            TweenService:Create(drawer, TWEEN_SMOOTH, {Size = UDim2.new(1, -28, 0, DRAWER_HEIGHT)}):Play()
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight + DRAWER_HEIGHT + 12)}):Play()
            TweenService:Create(pillStroke, TWEEN_FAST, {Color = THEME.Accent}):Play()
        else
            local closeTw = TweenService:Create(drawer, TWEEN_SMOOTH, {Size = UDim2.new(1, -28, 0, 0)})
            TweenService:Create(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)}):Play()
            TweenService:Create(pillStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
            closeTw:Play()
            closeTw.Completed:Connect(function()
                if not isOpen and drawer.Parent then
                    drawer.Visible = false
                end
            end)
        end
    end)
end

-- [ 6. SEGMENTED CONTROL RENDERER ]
function ControlRenderers.Segmented(row, definition)
    local options = definition.segmented
    local optionCount = math.max(#options, 1)
    local segWidth = 164

    local segHolder = Instance.new("Frame")
    segHolder.Name = "SegmentedControl"
    segHolder.Parent = row
    segHolder.BackgroundColor3 = THEME.Elevated
    segHolder.AnchorPoint = Vector2.new(1, 0.5)
    segHolder.Position = UDim2.new(1, -14, 0.5, 0)
    segHolder.Size = UDim2.new(0, segWidth, 0, 32)
    segHolder.ZIndex = 6

    local segCorner = Instance.new("UICorner")
    segCorner.CornerRadius = UDim.new(0, 8)
    segCorner.Parent = segHolder

    local segStroke = Instance.new("UIStroke")
    segStroke.Color = THEME.Border
    segStroke.Thickness = 1
    segStroke.Parent = segHolder

    local segPadding = Instance.new("UIPadding")
    segPadding.Parent = segHolder
    segPadding.PaddingTop = UDim.new(0, 3)
    segPadding.PaddingBottom = UDim.new(0, 3)
    segPadding.PaddingLeft = UDim.new(0, 3)
    segPadding.PaddingRight = UDim.new(0, 3)

    local segLayout = Instance.new("UIListLayout")
    segLayout.Parent = segHolder
    segLayout.FillDirection = Enum.FillDirection.Horizontal
    segLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    segLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    segLayout.Padding = UDim.new(0, 3)

    local selectedVal = (type(definition.getValue) == "function") and definition.getValue() or options[1].value
    local optionButtons = {}

    local function refreshSegmentedVisuals()
        for _, entry in ipairs(optionButtons) do
            local isActive = (entry.value == selectedVal)
            entry.button:SetAttribute("ActiveOption", isActive)
            TweenService:Create(entry.button, TWEEN_FAST, {
                BackgroundColor3 = THEME.Accent,
                BackgroundTransparency = isActive and 0 or 1,
            }):Play()
            TweenService:Create(entry.label, TWEEN_FAST, {
                TextColor3 = isActive and THEME.AccentInverse or THEME.TextSecondary,
            }):Play()
        end
    end

    local btnWidth = math.floor((segWidth - 6 - (optionCount - 1) * 3) / optionCount)

    for _, opt in ipairs(options) do
        local optBtn = Instance.new("TextButton")
        optBtn.Name = "Opt_" .. opt.label
        optBtn.Parent = segHolder
        optBtn.BackgroundColor3 = THEME.Accent
        optBtn.BackgroundTransparency = 1
        optBtn.BorderSizePixel = 0
        optBtn.Size = UDim2.new(0, btnWidth, 1, 0)
        optBtn.Text = ""
        optBtn.AutoButtonColor = false
        optBtn.ZIndex = 7

        local optCorner = Instance.new("UICorner")
        optCorner.CornerRadius = UDim.new(0, 6)
        optCorner.Parent = optBtn

        local swatch = Instance.new("Frame")
        swatch.Parent = optBtn
        swatch.BackgroundColor3 = opt.swatch or THEME.Accent
        swatch.AnchorPoint = Vector2.new(0, 0.5)
        swatch.Position = UDim2.new(0, 10, 0.5, 0)
        swatch.Size = UDim2.new(0, 10, 0, 10)
        swatch.ZIndex = 8

        local swatchCorner = Instance.new("UICorner")
        swatchCorner.CornerRadius = UDim.new(1, 0)
        swatchCorner.Parent = swatch

        local swatchStroke = Instance.new("UIStroke")
        swatchStroke.Color = THEME.BorderBright
        swatchStroke.Thickness = 1
        swatchStroke.Parent = swatch

        local optLabel = Instance.new("TextLabel")
        optLabel.Parent = optBtn
        optLabel.BackgroundTransparency = 1
        optLabel.Position = UDim2.new(0, 26, 0, 0)
        optLabel.Size = UDim2.new(1, -30, 1, 0)
        optLabel.Font = Enum.Font.GothamBold
        optLabel.Text = opt.label
        optLabel.TextColor3 = THEME.TextSecondary
        optLabel.TextSize = 11
        optLabel.TextXAlignment = Enum.TextXAlignment.Left
        optLabel.ZIndex = 8

        optBtn.MouseEnter:Connect(function()
            if not optBtn:GetAttribute("ActiveOption") then
                TweenService:Create(optLabel, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
            end
        end)

        optBtn.MouseLeave:Connect(function()
            if not optBtn:GetAttribute("ActiveOption") then
                TweenService:Create(optLabel, TWEEN_FAST, {TextColor3 = THEME.TextSecondary}):Play()
            end
        end)

        optBtn.MouseButton1Click:Connect(function()
            if selectedVal == opt.value then return end
            selectedVal = opt.value
            refreshSegmentedVisuals()
            if type(definition.onSelect) == "function" then
                task.spawn(definition.onSelect, opt.value)
            end
        end)

        table.insert(optionButtons, {
            value = opt.value,
            button = optBtn,
            label = optLabel,
        })
    end

    refreshSegmentedVisuals()
end

-- [ 7. TOGGLE RENDERER ]
function ControlRenderers.Toggle(row, definition)
    local track = Instance.new("Frame")
    track.Name = "ToggleTrack"
    track.Parent = row
    track.AnchorPoint = Vector2.new(1, 0.5)
    track.Position = UDim2.new(1, -16, 0.5, 0)
    track.Size = UDim2.new(0, 44, 0, 24)
    track.BackgroundColor3 = THEME.Elevated
    track.ZIndex = 6

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = track

    local trackStroke = Instance.new("UIStroke")
    trackStroke.Color = THEME.BorderBright
    trackStroke.Thickness = 1
    trackStroke.Parent = track

    local knob = Instance.new("Frame")
    knob.Name = "Knob"
    knob.Parent = track
    knob.AnchorPoint = Vector2.new(0, 0.5)
    knob.Position = UDim2.new(0, 3, 0.5, 0)
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.BackgroundColor3 = THEME.TextSecondary
    knob.ZIndex = 7

    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = knob

    local stateKey = definition.stateKey or ((activePage or "") .. ":" .. tostring(definition.title))

    local function syncToggleVisual(enabled, animated)
        local info = animated and TWEEN_TOGGLE or TweenInfo.new(0)
        TweenService:Create(track, info, {
            BackgroundColor3 = enabled and THEME.Accent or THEME.Elevated
        }):Play()
        TweenService:Create(trackStroke, info, {
            Color = enabled and THEME.Accent or THEME.BorderBright
        }):Play()
        TweenService:Create(knob, info, {
            Position = enabled and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
            BackgroundColor3 = enabled and THEME.AccentInverse or THEME.TextSecondary
        }):Play()
    end

    syncToggleVisual(toggleStates[stateKey] == true, false)

    definition._row = row
    definition._sync = function()
        if not row.Parent then return end
        syncToggleVisual(toggleStates[stateKey] == true, true)
    end

    row.MouseButton1Click:Connect(function()
        if definition.locked == true then return end
        local nextState = not (toggleStates[stateKey] == true)
        toggleStates[stateKey] = nextState
        if apiToggleKeys[stateKey] and SaveSettings then
            SaveSettings()
        end
        syncToggleVisual(nextState, true)
        if type(definition.onToggle) == "function" then
            task.spawn(definition.onToggle, nextState)
        end
    end)
end

-- [ 8. CUSTOM KEYBIND RENDERER (PRESS / TOGGLE / HOLD) ]
function ControlRenderers.CustomKeybind(row, definition)
    local kbEntry = definition.customKeybind
    local pill = Instance.new("Frame")
    pill.Parent = row
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -14, 0.5, 0)
    pill.Size = UDim2.new(0, 96, 0, 28)
    pill.BackgroundColor3 = THEME.Elevated
    pill.ZIndex = 6

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 6)
    pillCorner.Parent = pill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = pill

    local statusDot = Instance.new("Frame")
    statusDot.Parent = pill
    statusDot.AnchorPoint = Vector2.new(0, 0.5)
    statusDot.Position = UDim2.new(0, 8, 0.5, 0)
    statusDot.Size = UDim2.new(0, 6, 0, 6)
    statusDot.BackgroundColor3 = THEME.Success
    statusDot.Visible = false
    statusDot.ZIndex = 7
    local sdC = Instance.new("UICorner")
    sdC.CornerRadius = UDim.new(1, 0)
    sdC.Parent = statusDot

    local keyText = Instance.new("TextLabel")
    keyText.Parent = pill
    keyText.BackgroundTransparency = 1
    keyText.Position = UDim2.new(0, 8, 0, 0)
    keyText.Size = UDim2.new(1, -16, 1, 0)
    keyText.Font = Enum.Font.GothamBold
    keyText.Text = kbEntry.keyCode and kbEntry.keyCode.Name or "None"
    keyText.TextColor3 = THEME.TextPrimary
    keyText.TextSize = 11
    keyText.TextXAlignment = Enum.TextXAlignment.Center
    keyText.TextTruncate = Enum.TextTruncate.AtEnd
    keyText.ZIndex = 7

    local function syncVisual()
        if not pill.Parent then return end
        keyText.Text = kbEntry.keyCode and kbEntry.keyCode.Name or "None"
        local showActive = (kbEntry.mode == "Toggle" or kbEntry.mode == "Hold") and kbEntry.active == true
        statusDot.Visible = showActive
        pillStroke.Color = showActive and THEME.Success or THEME.Border
    end
    kbEntry.syncVisual = syncVisual
    syncVisual()

    row.MouseEnter:Connect(function()
        if definition.locked == true then return end
        TweenService:Create(pill, TWEEN_FAST, {BackgroundColor3 = THEME.Accent}):Play()
        TweenService:Create(keyText, TWEEN_FAST, {TextColor3 = THEME.AccentInverse}):Play()
    end)

    row.MouseLeave:Connect(function()
        TweenService:Create(pill, TWEEN_FAST, {BackgroundColor3 = THEME.Elevated}):Play()
        TweenService:Create(keyText, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
    end)

    row.MouseButton1Click:Connect(function()
        if definition.locked == true then return end
        isCapturingWindowToggleKey = false
        keyText.Text = "Press key..."
        pillStroke.Color = THEME.Accent
        ConfigStore.capturingKeybind = {
            onCaptured = function(newKey)
                kbEntry.keyCode = newKey
                if definition.save ~= false and type(kbEntry.stateKey) == "string" then
                    ConfigStore.keybinds[kbEntry.stateKey] = newKey and newKey.Name or "None"
                    ConfigStore.pendingKeybinds[kbEntry.stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                syncVisual()
                if type(kbEntry.onChanged) == "function" then
                    task.spawn(kbEntry.onChanged, newKey)
                end
                ShowNotification(
                    definition.title .. " bound to " .. (newKey and newKey.Name or "None") .. ".",
                    "Keybind",
                    newKey and THEME.Success or THEME.TextSecondary
                )
            end,
        }
        ShowNotification("Press any key (Esc/Backspace to clear).", definition.title, THEME.Accent)
    end)
end

-- [ 9. BUTTON / WINDOW TOGGLE KEYBIND RENDERER ]
function ControlRenderers.ButtonOrKeybind(row, definition, isKeybind)
    local btnLabelText = isKeybind and windowToggleKey.Name or (type(definition.buttonLabel) == "string" and definition.buttonLabel ~= "" and definition.buttonLabel or nil)
    local hasText = btnLabelText ~= nil
    local customIcon = (not isKeybind and type(definition.icon) == "string" and definition.icon ~= "") and definition.icon or nil
    local showIcon = (not isKeybind) and (customIcon ~= nil or not hasText)
    local iconToRender = customIcon or "refresh"
    local pillWidth = isKeybind and 88
        or (hasText and showIcon and math.clamp(#btnLabelText * 7 + 42, 74, 146))
        or (hasText and math.clamp(#btnLabelText * 7 + 24, 54, 128))
        or 36

    local actionPill = Instance.new("Frame")
    actionPill.Parent = row
    actionPill.AnchorPoint = Vector2.new(1, 0.5)
    actionPill.Position = UDim2.new(1, -14, 0.5, 0)
    actionPill.Size = UDim2.new(0, pillWidth, 0, 28)
    actionPill.BackgroundColor3 = THEME.Elevated
    actionPill.ZIndex = 6

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(0, 6)
    pillCorner.Parent = actionPill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = actionPill

    local actionIcon = showIcon and IconEngine.Create(iconToRender, actionPill, 14, hasText and THEME.TextPrimary or THEME.TextSecondary, 7) or nil
    if actionIcon then
        if hasText then
            actionIcon.AnchorPoint = Vector2.new(0, 0.5)
            actionIcon.Position = UDim2.new(0, 9, 0.5, 0)
        else
            actionIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            actionIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        end
    end

    local actionText = Instance.new("TextLabel")
    actionText.Parent = actionPill
    actionText.BackgroundTransparency = 1
    actionText.Position = UDim2.new(0, (hasText and showIcon) and 27 or 8, 0, 0)
    actionText.Size = UDim2.new(1, (hasText and showIcon) and -35 or -16, 1, 0)
    actionText.Font = Enum.Font.GothamBold
    actionText.Text = btnLabelText or ""
    actionText.TextColor3 = THEME.TextPrimary
    actionText.TextSize = 11
    actionText.TextXAlignment = (hasText and showIcon) and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    actionText.TextTruncate = Enum.TextTruncate.AtEnd
    actionText.Visible = hasText
    actionText.ZIndex = 7
    if isKeybind then
        keybindValueLabel = actionText
    end

    row.MouseEnter:Connect(function()
        if definition.locked == true then return end
        TweenService:Create(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Accent}):Play()
        if hasText then
            TweenService:Create(actionText, TWEEN_FAST, {TextColor3 = THEME.AccentInverse}):Play()
        end
        if actionIcon then
            IconEngine.SetColor(actionIcon, THEME.AccentInverse, true)
        end
    end)

    row.MouseLeave:Connect(function()
        TweenService:Create(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Elevated}):Play()
        if hasText then
            TweenService:Create(actionText, TWEEN_FAST, {TextColor3 = THEME.TextPrimary}):Play()
        end
        if actionIcon then
            IconEngine.SetColor(actionIcon, hasText and THEME.TextPrimary or THEME.TextSecondary, true)
        end
    end)

    row.MouseButton1Click:Connect(function()
        if definition.locked == true then return end
        if isKeybind then
            ConfigStore.capturingKeybind = nil
            isCapturingWindowToggleKey = true
            actionText.Text = "Press key..."
            ShowNotification("Press any keyboard key to set the GUI toggle shortcut.", "Settings", THEME.Accent, "key")
        elseif type(definition.onClick) == "function" then
            task.spawn(definition.onClick)
        end
    end)
end

local function CreateFeatureRow(definition, order)
    if definition.divider == true then
        local divWrap = Instance.new("Frame")
        divWrap.Name = "Divider_" .. tostring(order)
        divWrap.LayoutOrder = order
        divWrap.Parent = UI.PageScroll
        divWrap.BackgroundTransparency = 1
        divWrap.Size = UDim2.new(1, 0, 0, 10)
        divWrap.ZIndex = 5

        local line = Instance.new("Frame")
        line.Parent = divWrap
        line.AnchorPoint = Vector2.new(0, 0.5)
        line.Position = UDim2.new(0, 4, 0.5, 0)
        line.Size = UDim2.new(1, -8, 0, 1)
        line.BackgroundColor3 = THEME.Border
        line.BorderSizePixel = 0
        line.ZIndex = 5
        return
    end

    if definition.themeSelector == true then
        local themeNames = GetThemeNames()
        if #themeNames <= 2 then
            local segOpts = {}
            for _, tName in ipairs(themeNames) do
                local tData = THEMES[tName]
                local sw = (tName == "Black" and Color3.fromRGB(14, 14, 18))
                    or (tName == "White" and Color3.fromRGB(248, 248, 250))
                    or (tData and tData.Accent)
                    or THEME.Accent
                table.insert(segOpts, {
                    label = tName,
                    value = tName,
                    swatch = sw,
                })
            end
            definition.segmented = segOpts
            definition.dropdown = nil
        else
            local ddOpts = {}
            for _, tName in ipairs(themeNames) do
                table.insert(ddOpts, {
                    label = tName,
                    value = tName,
                })
            end
            definition.dropdown = ddOpts
            definition.selectedValue = currentThemeName
            definition.selectedLabel = currentThemeName
            definition.segmented = nil
        end
    end

    local isParagraph = definition.paragraph == true
    local isSlider = definition.slider == true
    local isInput = definition.input == true
    local isColorPicker = definition.colorPicker == true
    local isSegmented = type(definition.segmented) == "table"
    local isDropdown = type(definition.dropdown) == "table"
    local isCustomKeybind = type(definition.customKeybind) == "table"
    local isKeybind = definition.keybind == true
    local isCompact = definition.compact == true

    local rowHeight = isSlider and 78 or (isCompact and 46 or 66)
    local useFrameRoot = isParagraph or isSlider or isInput or isColorPicker or isSegmented or isDropdown

    local row = Instance.new(useFrameRoot and "Frame" or "TextButton")
    row.Name = "Row_" .. tostring(definition.title or order)
    row.LayoutOrder = order
    row.Parent = UI.PageScroll
    row.BackgroundColor3 = THEME.Card
    row.BackgroundTransparency = GetCardTransparency(false)
    row.BorderSizePixel = 0
    row.Size = UDim2.new(1, 0, 0, rowHeight)
    row.ZIndex = 5
    if row:IsA("TextButton") then
        row.Text = ""
        row.AutoButtonColor = false
    end

    local rowCorner = Instance.new("UICorner")
    rowCorner.CornerRadius = UDim.new(0, 9)
    rowCorner.Parent = row

    local rowStroke = Instance.new("UIStroke")
    rowStroke.Color = THEME.Border
    rowStroke.Thickness = 1
    rowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    rowStroke.Parent = row

    local titleLabelRef = nil
    local descLabelRef = nil

    local function syncLockVisual()
        if not row.Parent then return end
        local isLocked = definition.locked == true
        local overlay = row:FindFirstChild("LockOverlay")
        if isLocked then
            if not overlay then
                overlay = Instance.new("TextButton")
                overlay.Name = "LockOverlay"
                overlay.Parent = row
                overlay.Size = UDim2.new(1, 0, 1, 0)
                overlay.BackgroundColor3 = THEME.Canvas
                overlay.BackgroundTransparency = 0.45
                overlay.BorderSizePixel = 0
                overlay.Text = ""
                overlay.AutoButtonColor = false
                overlay.Active = true
                overlay.ZIndex = 30
                local oc = Instance.new("UICorner")
                oc.CornerRadius = UDim.new(0, 9)
                oc.Parent = overlay
            end
            overlay.BackgroundColor3 = THEME.Canvas
            overlay.Visible = true
            if titleLabelRef then
                titleLabelRef.TextTransparency = 0.45
            end
            if descLabelRef then
                local baseDesc = tostring(definition.description or "")
                local reasonText = definition.lockReason
                    or (baseDesc ~= "" and (baseDesc .. " • Locked") or "Locked")
                descLabelRef.Text = reasonText
                descLabelRef.Visible = true
                descLabelRef.TextTransparency = 0.35
            end
        else
            if overlay then
                overlay.Visible = false
            end
            if titleLabelRef then
                titleLabelRef.TextTransparency = 0
            end
            if descLabelRef then
                local baseDesc = tostring(definition.description or "")
                descLabelRef.Text = baseDesc
                if isParagraph then
                    descLabelRef.Visible = (baseDesc ~= "")
                end
                descLabelRef.TextTransparency = 0
            end
        end
    end

    definition._row = row
    definition._syncLock = syncLockVisual

    if isParagraph then
        ControlRenderers.Paragraph(row, definition)
        if definition._refs then
            titleLabelRef = definition._refs.titleLabel
            descLabelRef = definition._refs.bodyLabel
        end
        syncLockVisual()
        return
    end

    local rightReserve = (isSegmented or isKeybind or isDropdown or isInput) and 198
        or (isColorPicker or isCustomKeybind) and 126
        or isSlider and 104
        or 108

    local title = Instance.new("TextLabel")
    title.Parent = row
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 16, 0, isCompact and 0 or 12)
    title.Size = UDim2.new(1, -rightReserve, 0, isCompact and rowHeight or 20)
    title.Font = Enum.Font.GothamMedium
    title.Text = definition.title
    title.TextColor3 = THEME.TextPrimary
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.ZIndex = 6
    titleLabelRef = title

    if not isCompact then
        local desc = Instance.new("TextLabel")
        desc.Parent = row
        desc.BackgroundTransparency = 1
        desc.Position = UDim2.new(0, 16, 0, 32)
        desc.Size = UDim2.new(1, -rightReserve, 0, 18)
        desc.Font = Enum.Font.Gotham
        desc.Text = definition.description or ""
        desc.TextColor3 = THEME.TextSecondary
        desc.TextSize = 11
        desc.TextXAlignment = Enum.TextXAlignment.Left
        desc.TextTruncate = Enum.TextTruncate.AtEnd
        desc.ZIndex = 6
        descLabelRef = desc
    end

    row.MouseEnter:Connect(function()
        if definition.locked == true then return end
        TweenService:Create(row, TWEEN_FAST, {
            BackgroundColor3 = THEME.CardHover,
            BackgroundTransparency = GetCardTransparency(true)
        }):Play()
        TweenService:Create(rowStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
    end)

    row.MouseLeave:Connect(function()
        TweenService:Create(row, TWEEN_FAST, {
            BackgroundColor3 = THEME.Card,
            BackgroundTransparency = GetCardTransparency(false)
        }):Play()
        TweenService:Create(rowStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
    end)

    if isSlider then
        ControlRenderers.Slider(row, definition)
    elseif isInput then
        ControlRenderers.Input(row, definition)
    elseif isColorPicker then
        ControlRenderers.ColorPicker(row, definition, rowHeight)
    elseif isDropdown then
        ControlRenderers.Dropdown(row, definition, rowHeight)
    elseif isSegmented then
        ControlRenderers.Segmented(row, definition)
    elseif definition.toggle then
        ControlRenderers.Toggle(row, definition)
    elseif isCustomKeybind then
        ControlRenderers.CustomKeybind(row, definition)
    else
        ControlRenderers.ButtonOrKeybind(row, definition, isKeybind)
    end

    syncLockVisual()
end
