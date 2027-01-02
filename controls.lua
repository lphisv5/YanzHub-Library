return function(deps)
 deps = deps or {}
 local TweenService = deps.TweenService or game:GetService("TweenService")
 local UserInputService = deps.UserInputService or game:GetService("UserInputService")
 local THEME = deps.THEME
 local THEMES = deps.THEMES
 local THEME_ORDER = deps.THEME_ORDER
 local WINDOW_RADIUS = deps.WINDOW_RADIUS or 12
 local UI = deps.UI
 local UIState = deps.UIState
 local ConfigStore = deps.ConfigStore
 local dropdownStore = deps.dropdownStore
 local toggleStates = deps.toggleStates
 local apiToggleKeys = deps.apiToggleKeys
 local customThemesStore = deps.customThemesStore
 local SaveSettings = deps.SaveSettings
 local ShowNotification = deps.Notify or function() end
 local GetCardTransparency = deps.GetCardTransparency
 local BuildCustomThemePalette = deps.BuildCustomThemePalette
 local Color3ToHex = deps.Color3ToHex
 local HexToColor3 = deps.HexToColor3
 local ApplyTheme = deps.ApplyTheme
 local RenderCurrentPage = deps.RenderCurrentPage
 local GetIconEngine = deps.GetIconEngine
 local Anim = deps.Anim
 local TWEEN_FAST = deps.TWEEN_FAST
 local TWEEN_SMOOTH = deps.TWEEN_SMOOTH
 local TWEEN_SPRING = deps.TWEEN_SPRING
 local TWEEN_TOGGLE = deps.TWEEN_TOGGLE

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

  local resolvedAccentCol = (typeof(definition.accentColor) == "Color3") and definition.accentColor
    or (HexToColor3 and HexToColor3(definition.accentColor))
    or nil
  local resolvedTextCol = (typeof(definition.textColor) == "Color3") and definition.textColor
    or (HexToColor3 and HexToColor3(definition.textColor))
    or nil

  local pad = Instance.new("UIPadding")
  pad.PaddingTop = UDim.new(0, 12)
  pad.PaddingBottom = UDim.new(0, 12)
  pad.PaddingLeft = UDim.new(0, resolvedAccentCol and 20 or 16)
  pad.PaddingRight = UDim.new(0, 16)
  pad.Parent = row

  if resolvedAccentCol then
    local accentBar = Instance.new("Frame")
    accentBar.Name = "AccentBar"
    accentBar.Parent = row
    accentBar.BackgroundColor3 = resolvedAccentCol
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
  titleLbl.Text = tostring(definition.title or "")
  titleLbl.TextColor3 = resolvedTextCol or THEME.TextPrimary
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
    local clamped = math.clamp(rawVal, minVal, maxVal)
    if step > 0 then
      clamped = minVal + math.floor(((clamped - minVal) / step) + 0.5) * step
      clamped = math.clamp(clamped, minVal, maxVal)
      clamped = tonumber(FormatSliderNumber(clamped, step)) or clamped
    end
    return clamped
  end

  local function renderValue(val, animated)
    curVal = val
    local span = math.max(maxVal - minVal, 0.0001)
    local pct = math.clamp((val - minVal) / span, 0, 1)
    valueBox.Text = FormatSliderNumber(val, step) .. suffix
    if animated then
      Anim(fill, TWEEN_FAST, {Size = UDim2.new(pct, 0, 1, 0)})
      Anim(thumb, TWEEN_FAST, {Position = UDim2.new(pct, 0, 0.5, 0)})
    else
      fill.Size = UDim2.new(pct, 0, 1, 0)
      thumb.Position = UDim2.new(pct, 0, 0.5, 0)
    end
  end

  renderValue(snapValue(curVal), false)
  definition._renderLive = function(v) renderValue(snapValue(v), false) end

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
    local absPos = trackBg.AbsolutePosition.X
    local absWidth = math.max(trackBg.AbsoluteSize.X, 1)
    local pct = math.clamp((screenX - absPos) / absWidth, 0, 1)
    local raw = minVal + (maxVal - minVal) * pct
    commitValue(raw, definition.live ~= false, false)
  end

  trackHit.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      dragging = true
      Anim(thumb, TWEEN_FAST, {Size = UDim2.new(0, 16, 0, 16)})
      updateFromScreenX(input.Position.X)
    end
  end)

  local moveConn = UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
      updateFromScreenX(input.Position.X)
    end
  end)

  local endConn = UserInputService.InputEnded:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
      dragging = false
      Anim(thumb, TWEEN_FAST, {Size = UDim2.new(0, 14, 0, 14)})
      if definition.live == false and type(definition.onChange) == "function" then
        task.spawn(definition.onChange, definition.value)
      end
      if definition.save ~= false and type(definition.stateKey) == "string" then
        ConfigStore.sliders[definition.stateKey] = definition.value
        ConfigStore.pendingSliders[definition.stateKey] = nil
        if SaveSettings then SaveSettings() end
      end
    end
  end)

  row.AncestryChanged:Connect(function(_, parent)
    if not parent then
      pcall(function() moveConn:Disconnect() end)
      pcall(function() endConn:Disconnect() end)
    end
  end)

  valueBox.Focused:Connect(function()
    valueBox.Text = FormatSliderNumber(definition.value or curVal, step)
    Anim(vbStroke, TWEEN_FAST, {Color = THEME.Accent})
  end)

  valueBox.FocusLost:Connect(function()
    Anim(vbStroke, TWEEN_FAST, {Color = THEME.Border})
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
    Anim(stroke, TWEEN_FAST, {Color = THEME.Accent})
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
    Anim(stroke, TWEEN_FAST, {Color = THEME.Border})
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

  local arrow = GetIconEngine().Create("chevron", selector, 11, THEME.TextSecondary, 8)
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
        Anim(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)})
        Anim(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, 0)}, function()
          if not isOpen and optionList.Parent then
            optionList.Visible = false
          end
        end)
        Anim(selectorStroke, TWEEN_FAST, {Color = THEME.Border})
        Anim(arrow, TWEEN_SMOOTH, {Rotation = 0})
        GetIconEngine().SetColor(arrow, THEME.TextSecondary, true)
        if type(definition.onSelect) == "function" then
          task.spawn(definition.onSelect, option.value, index)
        end
      end
    end)
  end

  refreshOptionVisuals()

  selector.MouseButton1Click:Connect(function()
    isOpen = not isOpen
    local visibleCount = math.min(#options, 5)
    local listHeight = visibleCount * 29 + 7

    if isOpen then
      optionList.Visible = true
      optionList.Size = UDim2.new(1, -24, 0, 0)
      Anim(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, listHeight)})
      Anim(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight + listHeight + 8)})
    else
      Anim(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)})
      Anim(optionList, TWEEN_SMOOTH, {Size = UDim2.new(1, -24, 0, 0)}, function()
        if not isOpen and optionList.Parent then
          optionList.Visible = false
        end
      end)
    end

    Anim(selectorStroke, TWEEN_FAST, {Color = isOpen and THEME.Accent or THEME.Border})
    Anim(arrow, TWEEN_SMOOTH, {Rotation = isOpen and 180 or 0})
    GetIconEngine().SetColor(arrow, isOpen and THEME.Accent or THEME.TextSecondary, true)
  end)
end

-- [ 5. COLOR PICKER RENDERER ]
function ControlRenderers.ColorPicker(row, definition, rowHeight)
  local curColor = (typeof(definition.value) == "Color3") and definition.value
    or (HexToColor3 and HexToColor3(definition.value))
    or Color3.fromRGB(255, 255, 255)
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
    hexInput.Text = hex

    if shouldSave and definition.save ~= false and type(definition.stateKey) == "string" then
      ConfigStore.colors[definition.stateKey] = hex
      ConfigStore.pendingColors[definition.stateKey] = nil
      if SaveSettings then SaveSettings() end
    end
    if fireCb and type(definition.onChange) == "function" then
      task.spawn(definition.onChange, curColor)
    end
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

  local cMove = UserInputService.InputChanged:Connect(function(input)
    if dragMode and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
      handleDrag(input.Position)
    end
  end)

  local cEnd = UserInputService.InputEnded:Connect(function(input)
    if dragMode and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
      dragMode = nil
      syncColorVisuals(false, true)
    end
  end)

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
      Anim(drawer, TWEEN_SMOOTH, {Size = UDim2.new(1, -28, 0, DRAWER_HEIGHT)})
      Anim(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight + DRAWER_HEIGHT + 12)})
      Anim(pillStroke, TWEEN_FAST, {Color = THEME.Accent})
    else
      Anim(row, TWEEN_SMOOTH, {Size = UDim2.new(1, 0, 0, rowHeight)})
      Anim(pillStroke, TWEEN_FAST, {Color = THEME.Border})
      Anim(drawer, TWEEN_SMOOTH, {Size = UDim2.new(1, -28, 0, 0)}, function()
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
      Anim(entry.button, TWEEN_FAST, {
        BackgroundColor3 = THEME.Accent,
        BackgroundTransparency = isActive and 0 or 1,
      })
      Anim(entry.label, TWEEN_FAST, {
        TextColor3 = isActive and THEME.AccentInverse or THEME.TextSecondary,
      })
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
    swatch.BackgroundColor3 = (typeof(opt.swatch) == "Color3") and opt.swatch or THEME.Accent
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
        Anim(optLabel, TWEEN_FAST, {TextColor3 = THEME.TextPrimary})
      end
    end)

    optBtn.MouseLeave:Connect(function()
      if not optBtn:GetAttribute("ActiveOption") then
        Anim(optLabel, TWEEN_FAST, {TextColor3 = THEME.TextSecondary})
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

  local stateKey = UIState.activePage .. ":" .. definition.title

  local function applyState(enabled, animated)
    toggleStates[stateKey] = enabled
    if animated and apiToggleKeys[stateKey] and SaveSettings then
      SaveSettings()
    end
    local info = (animated and not UIState.animationsDisabled) and TWEEN_TOGGLE or TweenInfo.new(0)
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

  applyState(toggleStates[stateKey] == true, false)

  row.MouseButton1Click:Connect(function()
    local nextState = not toggleStates[stateKey]
    applyState(nextState, true)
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
    Anim(pill, TWEEN_FAST, {BackgroundColor3 = THEME.Accent})
    Anim(keyText, TWEEN_FAST, {TextColor3 = THEME.AccentInverse})
  end)

  row.MouseLeave:Connect(function()
    Anim(pill, TWEEN_FAST, {BackgroundColor3 = THEME.Elevated})
    Anim(keyText, TWEEN_FAST, {TextColor3 = THEME.TextPrimary})
  end)

  row.MouseButton1Click:Connect(function()
    UIState.capturingWindowKey = false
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
  local rawBtnLabel = (not isKeybind and type(definition.buttonLabel) == "string")
    and string.match(definition.buttonLabel, "^%s*(.-)%s*$")
    or nil
  local btnLabelText = isKeybind and UIState.windowToggleKey.Name or ((rawBtnLabel and rawBtnLabel ~= "") and rawBtnLabel or nil)
  local hasText = btnLabelText ~= nil
  local customIcon = (not isKeybind and type(definition.icon) == "string" and definition.icon ~= "") and definition.icon or nil
  local showIcon = (not isKeybind) and (customIcon ~= nil or not hasText)
  local isIconOnly = (not isKeybind) and (not hasText)
  local iconToRender = customIcon or "click"
  local pillWidth = isKeybind and 88
    or (hasText and showIcon and math.clamp(#btnLabelText * 7 + 42, 74, 146))
    or (hasText and math.clamp(#btnLabelText * 7 + 24, 54, 128))
    or 28

  local actionPill = Instance.new("Frame")
  actionPill.Parent = row
  actionPill.AnchorPoint = Vector2.new(1, 0.5)
  actionPill.Position = UDim2.new(1, -14, 0.5, 0)
  actionPill.Size = UDim2.new(0, pillWidth, 0, 28)
  actionPill.BackgroundColor3 = THEME.Elevated
  actionPill.BackgroundTransparency = isIconOnly and 1 or 0
  actionPill.BorderSizePixel = 0
  actionPill.ZIndex = 6

  local pillCorner = Instance.new("UICorner")
  pillCorner.CornerRadius = UDim.new(0, 6)
  pillCorner.Parent = actionPill

  if not isIconOnly then
    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = THEME.Border
    pillStroke.Thickness = 1
    pillStroke.Parent = actionPill
  end

  local actionIcon = showIcon and GetIconEngine().Create(iconToRender, actionPill, isIconOnly and 16 or 14, hasText and THEME.TextPrimary or THEME.TextSecondary, 7) or nil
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
    UIState.keybindLabel = actionText
  end

  row.MouseEnter:Connect(function()
    if not isIconOnly then
      Anim(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Accent})
    end
    if hasText then
      Anim(actionText, TWEEN_FAST, {TextColor3 = THEME.AccentInverse})
    end
    if actionIcon then
      GetIconEngine().SetColor(actionIcon, isIconOnly and THEME.Accent or THEME.AccentInverse, true)
    end
  end)

  row.MouseLeave:Connect(function()
    if not isIconOnly then
      Anim(actionPill, TWEEN_FAST, {BackgroundColor3 = THEME.Elevated})
    end
    if hasText then
      Anim(actionText, TWEEN_FAST, {TextColor3 = THEME.TextPrimary})
    end
    if actionIcon then
      GetIconEngine().SetColor(actionIcon, hasText and THEME.TextPrimary or THEME.TextSecondary, true)
    end
  end)

  row.MouseButton1Click:Connect(function()
    if isKeybind then
      ConfigStore.capturingKeybind = nil
      UIState.capturingWindowKey = true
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

  local isParagraph = definition.paragraph == true
  local isSlider = definition.slider == true
  local isInput = definition.input == true
  local isColorPicker = definition.colorPicker == true
  local isSegmented = type(definition.segmented) == "table"
  local isDropdown = type(definition.dropdown) == "table"
  local isCustomKeybind = type(definition.customKeybind) == "table"
  local isKeybind = definition.keybind == true
  local hasDescription = type(definition.description) == "string" and string.match(definition.description, "%S") ~= nil
  local isCompact = (definition.compact == true) or (not isSlider and not hasDescription)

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

  if isParagraph then
    ControlRenderers.Paragraph(row, definition)
    return
  end

  local rightReserve = (isSegmented or isKeybind or isDropdown or isInput) and 198
    or (isColorPicker or isCustomKeybind) and 126
    or isSlider and 104
    or 108

  local centerTitle = isCompact and not isSlider
  local title = Instance.new("TextLabel")
  title.Parent = row
  title.BackgroundTransparency = 1
  title.Position = UDim2.new(0, 16, 0, centerTitle and 0 or 12)
  title.Size = UDim2.new(1, -rightReserve, 0, centerTitle and rowHeight or 20)
  title.Font = Enum.Font.GothamMedium
  title.Text = tostring(definition.title or "")
  title.TextColor3 = THEME.TextPrimary
  title.TextSize = 13
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.TextTruncate = Enum.TextTruncate.AtEnd
  title.ZIndex = 6

  if not centerTitle and hasDescription then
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
  end

  row.MouseEnter:Connect(function()
    Anim(row, TWEEN_FAST, {
      BackgroundColor3 = THEME.CardHover,
      BackgroundTransparency = GetCardTransparency(true)
    })
    Anim(rowStroke, TWEEN_FAST, {Color = THEME.BorderBright})
  end)

  row.MouseLeave:Connect(function()
    Anim(row, TWEEN_FAST, {
      BackgroundColor3 = THEME.Card,
      BackgroundTransparency = GetCardTransparency(false)
    })
    Anim(rowStroke, TWEEN_FAST, {Color = THEME.Border})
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
end

local function OpenCustomThemeModal()
  local existing = UI.MainFrame:FindFirstChild("YanzCustomThemeModal")
  if existing then existing:Destroy() end

  local overlay = Instance.new("TextButton")
  overlay.Name = "YanzCustomThemeModal"
  overlay.Parent = UI.MainFrame
  overlay.Size = UDim2.new(1, 0, 1, 0)
  overlay.BackgroundColor3 = Color3.new(0, 0, 0)
  overlay.BackgroundTransparency = 0.45
  overlay.BorderSizePixel = 0
  overlay.Text = ""
  overlay.AutoButtonColor = false
  overlay.Active = true
  overlay.ZIndex = 160

  local modal = Instance.new("Frame")
  modal.Parent = overlay
  modal.AnchorPoint = Vector2.new(0.5, 0.5)
  modal.Position = UDim2.fromScale(0.5, 0.5)
  modal.Size = UDim2.fromOffset(360, 344)
  modal.BackgroundColor3 = THEME.Sidebar
  modal.BorderSizePixel = 0
  modal.Active = true
  modal.ZIndex = 161
  local mCorner = Instance.new("UICorner")
  mCorner.CornerRadius = UDim.new(0, 12)
  mCorner.Parent = modal
  local mStroke = Instance.new("UIStroke")
  mStroke.Color = THEME.BorderBright
  mStroke.Thickness = 1
  mStroke.Parent = modal

  local mScale = Instance.new("UIScale")
  mScale.Scale = 0.92
  mScale.Parent = modal
  Anim(mScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })

  local mPad = Instance.new("UIPadding")
  mPad.PaddingTop = UDim.new(0, 16)
  mPad.PaddingBottom = UDim.new(0, 16)
  mPad.PaddingLeft = UDim.new(0, 16)
  mPad.PaddingRight = UDim.new(0, 16)
  mPad.Parent = modal

  local mTitle = Instance.new("TextLabel")
  mTitle.Parent = modal
  mTitle.BackgroundTransparency = 1
  mTitle.Size = UDim2.new(1, -28, 0, 20)
  mTitle.Font = Enum.Font.GothamBold
  mTitle.Text = "Add Custom Theme"
  mTitle.TextColor3 = THEME.TextPrimary
  mTitle.TextSize = 15
  mTitle.TextXAlignment = Enum.TextXAlignment.Left
  mTitle.ZIndex = 162

  local mSub = Instance.new("TextLabel")
  mSub.Parent = modal
  mSub.BackgroundTransparency = 1
  mSub.Position = UDim2.new(0, 0, 0, 22)
  mSub.Size = UDim2.new(1, 0, 0, 16)
  mSub.Font = Enum.Font.Gotham
  mSub.Text = "Enter 4 hex colors to create and save your theme"
  mSub.TextColor3 = THEME.TextSecondary
  mSub.TextSize = 11
  mSub.TextXAlignment = Enum.TextXAlignment.Left
  mSub.ZIndex = 162

  local closeBtn = Instance.new("TextButton")
  closeBtn.Parent = modal
  closeBtn.AnchorPoint = Vector2.new(1, 0)
  closeBtn.Position = UDim2.new(1, 0, 0, 0)
  closeBtn.Size = UDim2.fromOffset(24, 24)
  closeBtn.BackgroundColor3 = THEME.Elevated
  closeBtn.BorderSizePixel = 0
  closeBtn.AutoButtonColor = false
  closeBtn.Font = Enum.Font.GothamBold
  closeBtn.Text = "X"
  closeBtn.TextColor3 = THEME.TextSecondary
  closeBtn.TextSize = 11
  closeBtn.ZIndex = 163
  local cc = Instance.new("UICorner")
  cc.CornerRadius = UDim.new(0, 6)
  cc.Parent = closeBtn

  local function dismiss()
    if overlay and overlay.Parent then overlay:Destroy() end
  end
  closeBtn.MouseButton1Click:Connect(dismiss)
  overlay.MouseButton1Click:Connect(function()
    dismiss()
  end)

  -- Live 4-swatch preview bar
  local previewFrame = Instance.new("Frame")
  previewFrame.Parent = modal
  previewFrame.Position = UDim2.new(0, 0, 0, 46)
  previewFrame.Size = UDim2.new(1, 0, 0, 30)
  previewFrame.BackgroundTransparency = 1
  previewFrame.ClipsDescendants = true
  previewFrame.ZIndex = 162
  local pvCorner = Instance.new("UICorner")
  pvCorner.CornerRadius = UDim.new(0, 6)
  pvCorner.Parent = previewFrame
  local pvStroke = Instance.new("UIStroke")
  pvStroke.Color = THEME.BorderBright
  pvStroke.Thickness = 1
  pvStroke.Parent = previewFrame

  local previewSwatches = {}
  for i = 1, 4 do
    local seg = Instance.new("Frame")
    seg.Parent = previewFrame
    seg.BorderSizePixel = 0
    seg.Position = UDim2.new((i - 1) * 0.25, 0, 0, 0)
    seg.Size = UDim2.new(0.251, 0, 1, 0)
    seg.ZIndex = 162
    previewSwatches[i] = seg
  end

  -- Name input
  local nameLbl = Instance.new("TextLabel")
  nameLbl.Parent = modal
  nameLbl.BackgroundTransparency = 1
  nameLbl.Position = UDim2.new(0, 0, 0, 86)
  nameLbl.Size = UDim2.new(0, 96, 0, 28)
  nameLbl.Font = Enum.Font.GothamMedium
  nameLbl.Text = "Theme Name"
  nameLbl.TextColor3 = THEME.TextPrimary
  nameLbl.TextSize = 11
  nameLbl.TextXAlignment = Enum.TextXAlignment.Left
  nameLbl.ZIndex = 162

  local nameBox = Instance.new("TextBox")
  nameBox.Parent = modal
  nameBox.Position = UDim2.new(0, 102, 0, 86)
  nameBox.Size = UDim2.new(1, -102, 0, 28)
  nameBox.BackgroundColor3 = THEME.Card
  nameBox.BorderSizePixel = 0
  nameBox.Font = Enum.Font.GothamMedium
  nameBox.PlaceholderText = "e.g. Midnight Rose"
  nameBox.PlaceholderColor3 = THEME.TextMuted
  nameBox.Text = ""
  nameBox.TextColor3 = THEME.TextPrimary
  nameBox.TextSize = 11
  nameBox.TextXAlignment = Enum.TextXAlignment.Left
  nameBox.ClearTextOnFocus = false
  nameBox.ZIndex = 162
  local nbCorner = Instance.new("UICorner")
  nbCorner.CornerRadius = UDim.new(0, 7)
  nbCorner.Parent = nameBox
  local nbStroke = Instance.new("UIStroke")
  nbStroke.Color = THEME.Border
  nbStroke.Thickness = 1
  nbStroke.Parent = nameBox
  local nbPad = Instance.new("UIPadding")
  nbPad.PaddingLeft = UDim.new(0, 9)
  nbPad.PaddingRight = UDim.new(0, 9)
  nbPad.Parent = nameBox

  local defaults = {
    { label = "Background", hex = Color3ToHex(THEME.Canvas) },
    { label = "Surface", hex = Color3ToHex(THEME.Elevated) },
    { label = "Accent", hex = Color3ToHex(THEME.Accent) },
    { label = "Text", hex = Color3ToHex(THEME.TextPrimary) },
  }
  local colorBoxes = {}
  local colorChips = {}

  local function syncPreview()
    for i = 1, 4 do
      local col = HexToColor3(colorBoxes[i].Text)
      if col then
        previewSwatches[i].BackgroundColor3 = col
        colorChips[i].BackgroundColor3 = col
      end
    end
  end

  for i, item in ipairs(defaults) do
    local yPos = 122 + (i - 1) * 35

    local lbl = Instance.new("TextLabel")
    lbl.Parent = modal
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 0, 0, yPos)
    lbl.Size = UDim2.new(0, 96, 0, 28)
    lbl.Font = Enum.Font.GothamMedium
    lbl.Text = item.label
    lbl.TextColor3 = THEME.TextSecondary
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 162

    local chip = Instance.new("Frame")
    chip.Parent = modal
    chip.Position = UDim2.new(0, 102, 0, yPos + 2)
    chip.Size = UDim2.fromOffset(24, 24)
    chip.BackgroundColor3 = HexToColor3(item.hex) or Color3.new(1, 1, 1)
    chip.BorderSizePixel = 0
    chip.ZIndex = 162
    local chCorner = Instance.new("UICorner")
    chCorner.CornerRadius = UDim.new(0, 6)
    chCorner.Parent = chip
    local chStroke = Instance.new("UIStroke")
    chStroke.Color = THEME.BorderBright
    chStroke.Thickness = 1
    chStroke.Parent = chip
    colorChips[i] = chip

    local box = Instance.new("TextBox")
    box.Parent = modal
    box.Position = UDim2.new(0, 134, 0, yPos)
    box.Size = UDim2.new(1, -134, 0, 28)
    box.BackgroundColor3 = THEME.Card
    box.BorderSizePixel = 0
    box.Font = Enum.Font.GothamBold
    box.PlaceholderText = "#RRGGBB"
    box.PlaceholderColor3 = THEME.TextMuted
    box.Text = item.hex
    box.TextColor3 = THEME.TextPrimary
    box.TextSize = 11
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.ZIndex = 162
    local bxCorner = Instance.new("UICorner")
    bxCorner.CornerRadius = UDim.new(0, 7)
    bxCorner.Parent = box
    local bxStroke = Instance.new("UIStroke")
    bxStroke.Color = THEME.Border
    bxStroke.Thickness = 1
    bxStroke.Parent = box
    local bxPad = Instance.new("UIPadding")
    bxPad.PaddingLeft = UDim.new(0, 9)
    bxPad.Parent = box
    colorBoxes[i] = box

    box:GetPropertyChangedSignal("Text"):Connect(syncPreview)
  end
  syncPreview()

  local btnRow = Instance.new("Frame")
  btnRow.Parent = modal
  btnRow.AnchorPoint = Vector2.new(0, 1)
  btnRow.Position = UDim2.new(0, 0, 1, 0)
  btnRow.Size = UDim2.new(1, 0, 0, 34)
  btnRow.BackgroundTransparency = 1
  btnRow.ZIndex = 162

  local cancelBtn = Instance.new("TextButton")
  cancelBtn.Parent = btnRow
  cancelBtn.Size = UDim2.new(0.48, 0, 1, 0)
  cancelBtn.BackgroundColor3 = THEME.Elevated
  cancelBtn.BorderSizePixel = 0
  cancelBtn.AutoButtonColor = false
  cancelBtn.Font = Enum.Font.GothamBold
  cancelBtn.Text = "Cancel"
  cancelBtn.TextColor3 = THEME.TextPrimary
  cancelBtn.TextSize = 12
  cancelBtn.ZIndex = 163
  local cbC = Instance.new("UICorner")
  cbC.CornerRadius = UDim.new(0, 8)
  cbC.Parent = cancelBtn
  local cbS = Instance.new("UIStroke")
  cbS.Color = THEME.Border
  cbS.Thickness = 1
  cbS.Parent = cancelBtn
  cancelBtn.MouseButton1Click:Connect(dismiss)

  local createBtn = Instance.new("TextButton")
  createBtn.Parent = btnRow
  createBtn.AnchorPoint = Vector2.new(1, 0)
  createBtn.Position = UDim2.new(1, 0, 0, 0)
  createBtn.Size = UDim2.new(0.48, 0, 1, 0)
  createBtn.BackgroundColor3 = THEME.Accent
  createBtn.BorderSizePixel = 0
  createBtn.AutoButtonColor = false
  createBtn.Font = Enum.Font.GothamBold
  createBtn.Text = "Create & Apply"
  createBtn.TextColor3 = THEME.AccentInverse
  createBtn.TextSize = 12
  createBtn.ZIndex = 163
  local crC = Instance.new("UICorner")
  crC.CornerRadius = UDim.new(0, 8)
  crC.Parent = createBtn

  createBtn.MouseButton1Click:Connect(function()
    local rawName = tostring(nameBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if rawName == "" then
      ShowNotification("Please enter a theme name.", "Theme", THEME.Danger)
      return
    end
    local bg = HexToColor3(colorBoxes[1].Text)
    local surf = HexToColor3(colorBoxes[2].Text)
    local acc = HexToColor3(colorBoxes[3].Text)
    local txt = HexToColor3(colorBoxes[4].Text)
    if not (bg and surf and acc and txt) then
      ShowNotification("Please enter valid #RRGGBB hex colors.", "Theme", THEME.Danger)
      return
    end
    if THEMES[rawName] and not THEMES[rawName].IsCustom then
      ShowNotification("Cannot overwrite built-in theme \"" .. rawName .. "\".", "Theme", THEME.Danger)
      return
    end
    customThemesStore[rawName] = {
      Bg = Color3ToHex(bg),
      Surface = Color3ToHex(surf),
      Accent = Color3ToHex(acc),
      Text = Color3ToHex(txt),
    }
    THEMES[rawName] = BuildCustomThemePalette(bg, surf, acc, txt)
    dismiss()
    ApplyTheme(rawName, true)
  end)
end

local function CreateThemeAppearanceCard(definition, order)
  local card = Instance.new("Frame")
  card.Name = "Row_AppearanceThemeGrid"
  card.LayoutOrder = order
  card.Parent = UI.PageScroll
  card.BackgroundColor3 = THEME.Card
  card.BackgroundTransparency = GetCardTransparency(false)
  card.BorderSizePixel = 0
  card.Size = UDim2.new(1, 0, 0, 0)
  card.AutomaticSize = Enum.AutomaticSize.Y
  card.ZIndex = 5

  local cardCorner = Instance.new("UICorner")
  cardCorner.CornerRadius = UDim.new(0, 12)
  cardCorner.Parent = card

  local cardStroke = Instance.new("UIStroke")
  cardStroke.Color = THEME.Border
  cardStroke.Thickness = 1
  cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  cardStroke.Parent = card

  local cardPad = Instance.new("UIPadding")
  cardPad.PaddingTop = UDim.new(0, 14)
  cardPad.PaddingBottom = UDim.new(0, 16)
  cardPad.PaddingLeft = UDim.new(0, 16)
  cardPad.PaddingRight = UDim.new(0, 16)
  cardPad.Parent = card

  local cardLayout = Instance.new("UIListLayout")
  cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
  cardLayout.Padding = UDim.new(0, 14)
  cardLayout.Parent = card

  -- Header row: palette icon + Theme title/subtitle + Category dropdown
  local header = Instance.new("Frame")
  header.Name = "AppearanceHeader"
  header.LayoutOrder = 1
  header.Parent = card
  header.BackgroundTransparency = 1
  header.Size = UDim2.new(1, 0, 0, 38)
  header.ZIndex = 6

  local iconHolder = Instance.new("Frame")
  iconHolder.Parent = header
  iconHolder.BackgroundTransparency = 1
  iconHolder.AnchorPoint = Vector2.new(0, 0.5)
  iconHolder.Position = UDim2.new(0, 0, 0.5, 0)
  iconHolder.Size = UDim2.fromOffset(24, 24)
  iconHolder.ZIndex = 7
  local palIcon = GetIconEngine().Create("palette", iconHolder, 18, THEME.TextPrimary, 7)
  if palIcon then
    palIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    palIcon.Position = UDim2.fromScale(0.5, 0.5)
  end

  local heading = Instance.new("TextLabel")
  heading.Parent = header
  heading.BackgroundTransparency = 1
  heading.Position = UDim2.new(0, 34, 0, 1)
  heading.Size = UDim2.new(1, -34, 0, 19)
  heading.Font = Enum.Font.GothamBold
  heading.Text = definition.title or "Theme"
  heading.TextColor3 = THEME.TextPrimary
  heading.TextSize = 14
  heading.TextXAlignment = Enum.TextXAlignment.Left
  heading.TextTruncate = Enum.TextTruncate.AtEnd
  heading.ZIndex = 7

  local subtitle = Instance.new("TextLabel")
  subtitle.Parent = header
  subtitle.BackgroundTransparency = 1
  subtitle.Position = UDim2.new(0, 34, 0, 20)
  subtitle.Size = UDim2.new(1, -34, 0, 16)
  subtitle.Font = Enum.Font.Gotham
  subtitle.Text = definition.description or "Overall colour scheme applied to the entire application"
  subtitle.TextColor3 = THEME.TextSecondary
  subtitle.TextSize = 11
  subtitle.TextXAlignment = Enum.TextXAlignment.Left
  subtitle.TextTruncate = Enum.TextTruncate.AtEnd
  subtitle.ZIndex = 7

  -- 3-Column responsive theme grid
  local grid = Instance.new("Frame")
  grid.Name = "ThemeSwatchGrid"
  grid.LayoutOrder = 2
  grid.Parent = card
  grid.BackgroundTransparency = 1
  grid.Size = UDim2.new(1, 0, 0, 0)
  grid.AutomaticSize = Enum.AutomaticSize.Y
  grid.ZIndex = 6

  local gridLayout = Instance.new("UIGridLayout")
  gridLayout.CellSize = UDim2.new(0.32, 0, 0, 68)
  gridLayout.CellPadding = UDim2.new(0.02, 0, 0, 10)
  gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
  gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
  gridLayout.Parent = grid

  local function syncGridCols()
    if not grid.Parent then return end
    local w = grid.AbsoluteSize.X
    if w > 0 and w < 420 then
      gridLayout.CellSize = UDim2.new(0.485, 0, 0, 68)
      gridLayout.CellPadding = UDim2.new(0.03, 0, 0, 10)
    else
      gridLayout.CellSize = UDim2.new(0.32, 0, 0, 68)
      gridLayout.CellPadding = UDim2.new(0.02, 0, 0, 10)
    end
  end
  grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncGridCols)
  task.defer(syncGridCols)

  local tileOrder = 0
  local function attachTileHover(btn, stroke, isSelected)
    local sc = Instance.new("UIScale")
    sc.Scale = 1
    sc.Parent = btn
    btn.MouseEnter:Connect(function()
      if btn.Parent then
        if not UIState.animationsDisabled then
          Anim(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.022 })
        end
        if not isSelected then
          Anim(stroke, TWEEN_FAST, { Color = THEME.BorderBright })
        end
      end
    end)
    btn.MouseLeave:Connect(function()
      if btn.Parent then
        if UIState.animationsDisabled then
          sc.Scale = 1
        else
          Anim(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
        end
        if not isSelected then
          Anim(stroke, TWEEN_FAST, { Color = THEME.Border })
        end
      end
    end)
    btn.MouseButton1Down:Connect(function()
      if not UIState.animationsDisabled and btn.Parent then
        Anim(sc, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.96 })
      end
    end)
    btn.MouseButton1Up:Connect(function()
      if not UIState.animationsDisabled and btn.Parent then
        Anim(sc, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.022 })
      end
    end)
  end

  -- Slot 1: "Add Custom Theme" card
  do
    tileOrder = tileOrder + 1
    local addBtn = Instance.new("TextButton")
    addBtn.Name = "ThemeTile_AddCustom"
    addBtn.LayoutOrder = tileOrder
    addBtn.Parent = grid
    addBtn.BackgroundColor3 = THEME.IsLight and THEME.Elevated or Color3.fromRGB(22, 23, 24)
    addBtn.BorderSizePixel = 0
    addBtn.AutoButtonColor = false
    addBtn.Text = ""
    addBtn.ZIndex = 7
    local ac = Instance.new("UICorner")
    ac.CornerRadius = UDim.new(0, 9)
    ac.Parent = addBtn
    local as = Instance.new("UIStroke")
    as.Color = THEME.Border
    as.Thickness = 1
    as.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    as.Parent = addBtn

    local plusBar = Instance.new("Frame")
    plusBar.Parent = addBtn
    plusBar.Position = UDim2.new(0, 10, 0, 10)
    plusBar.Size = UDim2.new(1, -20, 0, 24)
    plusBar.BackgroundColor3 = THEME.IsLight and THEME.CardHover or Color3.fromRGB(32, 33, 35)
    plusBar.BorderSizePixel = 0
    plusBar.ZIndex = 8
    local pbc = Instance.new("UICorner")
    pbc.CornerRadius = UDim.new(0, 4)
    pbc.Parent = plusBar
    local plusIcon = GetIconEngine().Create("plus", plusBar, 13, THEME.TextSecondary, 9)
    if plusIcon then
      plusIcon.AnchorPoint = Vector2.new(0.5, 0.5)
      plusIcon.Position = UDim2.fromScale(0.5, 0.5)
    end

    local addLbl = Instance.new("TextLabel")
    addLbl.Parent = addBtn
    addLbl.BackgroundTransparency = 1
    addLbl.Position = UDim2.new(0, 10, 1, -25)
    addLbl.Size = UDim2.new(1, -20, 0, 18)
    addLbl.Font = Enum.Font.GothamBold
    addLbl.Text = "Add Custom Theme"
    addLbl.TextColor3 = THEME.TextPrimary
    addLbl.TextSize = 11
    addLbl.TextXAlignment = Enum.TextXAlignment.Left
    addLbl.TextTruncate = Enum.TextTruncate.AtEnd
    addLbl.ZIndex = 8

    attachTileHover(addBtn, as, false)
    addBtn.MouseButton1Click:Connect(function()
      OpenCustomThemeModal()
    end)
  end

  -- Ordered list of built-in themes + custom themes
  local displayList = {}
  local seen = {}
  for _, nm in ipairs(THEME_ORDER) do
    if THEMES[nm] and not seen[nm] then
      seen[nm] = true
      table.insert(displayList, nm)
    end
  end
  local customNames = {}
  for nm, pal in pairs(THEMES) do
    if not seen[nm] and pal and pal.IsCustom then
      table.insert(customNames, nm)
    end
  end
  table.sort(customNames)
  for _, nm in ipairs(customNames) do
    table.insert(displayList, nm)
  end

  for _, tName in ipairs(displayList) do
    local pal = THEMES[tName]
    local match = (pal ~= nil)
    if match then
      tileOrder = tileOrder + 1
      local isSelected = (UIState.themeName == tName)
      local tile = Instance.new("TextButton")
      tile.Name = "ThemeTile_" .. tName
      tile.LayoutOrder = tileOrder
      tile.Parent = grid
      tile.BackgroundColor3 = isSelected and THEME.CardHover or (THEME.IsLight and THEME.Elevated or Color3.fromRGB(21, 22, 23))
      tile.BorderSizePixel = 0
      tile.AutoButtonColor = false
      tile.Text = ""
      tile.ZIndex = 7
      local tc = Instance.new("UICorner")
      tc.CornerRadius = UDim.new(0, 9)
      tc.Parent = tile
      local ts = Instance.new("UIStroke")
      ts.Color = isSelected and THEME.TextPrimary or THEME.Border
      ts.Thickness = isSelected and 1.5 or 1
      ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
      ts.Parent = tile

      -- 4-swatch horizontal preview bar (exact match to screenshot)
      local swBar = Instance.new("Frame")
      swBar.Parent = tile
      swBar.Position = UDim2.new(0, 10, 0, 10)
      swBar.Size = UDim2.new(1, -20, 0, 24)
      swBar.BackgroundTransparency = 1
      swBar.ClipsDescendants = true
      swBar.ZIndex = 8
      local swc = Instance.new("UICorner")
      swc.CornerRadius = UDim.new(0, 4)
      swc.Parent = swBar
      local sws = Instance.new("UIStroke")
      sws.Color = THEME.Border
      sws.Thickness = 1
      sws.Transparency = 0.45
      sws.Parent = swBar

      local swatches = pal.Swatches or { pal.Canvas or THEME.Canvas, pal.Elevated or THEME.Elevated, pal.Accent or THEME.Accent, pal.TextPrimary or THEME.TextPrimary }
      for si = 1, 4 do
        local seg = Instance.new("Frame")
        seg.Parent = swBar
        seg.BorderSizePixel = 0
        local swCol = swatches[si] or pal.Card or THEME.Card
        seg.BackgroundColor3 = (typeof(swCol) == "Color3") and swCol or THEME.Card
        seg.Position = UDim2.new((si - 1) * 0.25, 0, 0, 0)
        seg.Size = UDim2.new(0.255, 0, 1, 0)
        seg.ZIndex = 8
      end

      local lbl = Instance.new("TextLabel")
      lbl.Parent = tile
      lbl.BackgroundTransparency = 1
      lbl.Position = UDim2.new(0, 10, 1, -25)
      lbl.Size = UDim2.new(1, isSelected and -36 or -20, 0, 18)
      lbl.Font = Enum.Font.GothamBold
      lbl.Text = tName
      lbl.TextColor3 = THEME.TextPrimary
      lbl.TextSize = 11
      lbl.TextXAlignment = Enum.TextXAlignment.Left
      lbl.TextTruncate = Enum.TextTruncate.AtEnd
      lbl.ZIndex = 8

      if isSelected then
        local chk = GetIconEngine().Create("check", tile, 12, THEME.TextPrimary, 9)
        if chk then
          chk.AnchorPoint = Vector2.new(1, 1)
          chk.Position = UDim2.new(1, -10, 1, -10)
        end
      end

      if pal.IsCustom then
        local delBtn = Instance.new("TextButton")
        delBtn.Parent = tile
        delBtn.AnchorPoint = Vector2.new(1, 0)
        delBtn.Position = UDim2.new(1, -4, 0, 4)
        delBtn.Size = UDim2.fromOffset(18, 18)
        delBtn.BackgroundColor3 = THEME.DangerSurface
        delBtn.BorderSizePixel = 0
        delBtn.AutoButtonColor = false
        delBtn.Font = Enum.Font.GothamBold
        delBtn.Text = "x"
        delBtn.TextColor3 = THEME.Danger
        delBtn.TextSize = 10
        delBtn.ZIndex = 11
        local dc = Instance.new("UICorner")
        dc.CornerRadius = UDim.new(1, 0)
        dc.Parent = delBtn
        delBtn.MouseButton1Click:Connect(function()
          customThemesStore[tName] = nil
          THEMES[tName] = nil
          if UIState.themeName == tName then
            ApplyTheme("Dark", false)
          else
            SaveSettings()
            RenderCurrentPage(UI.SearchInput.Text)
          end
          ShowNotification("Removed custom theme \"" .. tName .. "\".", "Theme", THEME.TextSecondary)
        end)
      end

      attachTileHover(tile, ts, isSelected)
      tile.MouseButton1Click:Connect(function()
        if UIState.themeName ~= tName then
          ApplyTheme(tName, true)
        end
      end)
    end
  end
end

local function CreateIconGridCard(definition, order, filterQuery)
  local iconEngine = GetIconEngine()
  local sourceIcons = (type(definition.icons) == "table" and definition.icons) or iconEngine.GetNames()
  local q = string.lower(tostring(filterQuery or ""))

  local matches = {}
  for _, name in ipairs(sourceIcons) do
    local s = tostring(name)
    if q == "" or string.find(string.lower(s), q, 1, true) then
      table.insert(matches, s)
    end
  end

  local wrap = Instance.new("Frame")
  wrap.Name = "Row_IconGrid"
  wrap.LayoutOrder = order
  wrap.Parent = UI.PageScroll
  wrap.BackgroundTransparency = 1
  wrap.BorderSizePixel = 0
  wrap.Size = UDim2.new(1, 0, 0, 0)
  wrap.AutomaticSize = Enum.AutomaticSize.Y
  wrap.ZIndex = 5

  local wrapLayout = Instance.new("UIListLayout")
  wrapLayout.SortOrder = Enum.SortOrder.LayoutOrder
  wrapLayout.Padding = UDim.new(0, 10)
  wrapLayout.Parent = wrap

  local meta = Instance.new("TextLabel")
  meta.LayoutOrder = 1
  meta.Parent = wrap
  meta.BackgroundTransparency = 1
  meta.Size = UDim2.new(1, 0, 0, 18)
  meta.Font = Enum.Font.Gotham
  meta.Text = (q ~= "")
    and string.format('Found %d icon(s) matching "%s" • Click card to copy', #matches, filterQuery)
    or string.format("%d icons (icons.lua) • Click any card to copy", #matches)
  meta.TextColor3 = THEME.TextSecondary
  meta.TextSize = 11
  meta.TextXAlignment = Enum.TextXAlignment.Left
  meta.TextTruncate = Enum.TextTruncate.AtEnd
  meta.ZIndex = 6

  if #matches == 0 then
    local empty = Instance.new("TextLabel")
    empty.LayoutOrder = 2
    empty.Parent = wrap
    empty.BackgroundTransparency = 1
    empty.Size = UDim2.new(1, 0, 0, 64)
    empty.Font = Enum.Font.GothamMedium
    empty.Text = 'No icons matching "' .. tostring(filterQuery or "") .. '"'
    empty.TextColor3 = THEME.TextMuted
    empty.TextSize = 12
    empty.ZIndex = 6
    return
  end

  local grid = Instance.new("Frame")
  grid.Name = "IconGridContainer"
  grid.LayoutOrder = 2
  grid.Parent = wrap
  grid.BackgroundTransparency = 1
  grid.Size = UDim2.new(1, 0, 0, 0)
  grid.AutomaticSize = Enum.AutomaticSize.Y
  grid.ZIndex = 5

  local gridLayout = Instance.new("UIGridLayout")
  gridLayout.CellSize = UDim2.new(0.188, 0, 0, 84)
  gridLayout.CellPadding = UDim2.new(0.015, 0, 0, 10)
  gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
  gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
  gridLayout.Parent = grid

  local function syncGridCols()
    if not grid.Parent then return end
    local w = grid.AbsoluteSize.X
    if w <= 0 then return end
    if w >= 620 then
      gridLayout.CellSize = UDim2.new(0.155, 0, 0, 84)
      gridLayout.CellPadding = UDim2.new(0.014, 0, 0, 10)
    elseif w >= 440 then
      gridLayout.CellSize = UDim2.new(0.188, 0, 0, 84)
      gridLayout.CellPadding = UDim2.new(0.015, 0, 0, 10)
    elseif w >= 310 then
      gridLayout.CellSize = UDim2.new(0.235, 0, 0, 82)
      gridLayout.CellPadding = UDim2.new(0.02, 0, 0, 8)
    else
      gridLayout.CellSize = UDim2.new(0.316, 0, 0, 78)
      gridLayout.CellPadding = UDim2.new(0.026, 0, 0, 8)
    end
  end
  grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncGridCols)
  task.defer(syncGridCols)

  local function makeTile(idx, iconName)
    local tile = Instance.new("TextButton")
    tile.Name = "IconTile_" .. iconName
    tile.LayoutOrder = idx
    tile.Parent = grid
    tile.BackgroundColor3 = THEME.Card
    tile.BackgroundTransparency = GetCardTransparency(false)
    tile.BorderSizePixel = 0
    tile.AutoButtonColor = false
    tile.Text = ""
    tile.ZIndex = 6

    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(0, 10)
    tc.Parent = tile

    local ts = Instance.new("UIStroke")
    ts.Color = THEME.Border
    ts.Thickness = 1
    ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    ts.Parent = tile

    local sc = Instance.new("UIScale")
    sc.Scale = 1
    sc.Parent = tile

    local glyph = iconEngine.Create(iconName, tile, 24, THEME.TextPrimary, 7)
    if glyph then
      glyph.AnchorPoint = Vector2.new(0.5, 0.5)
      glyph.Position = UDim2.new(0.5, 0, 0.37, 0)
    end

    local lbl = Instance.new("TextLabel")
    lbl.Parent = tile
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 6, 0.62, 0)
    lbl.Size = UDim2.new(1, -12, 0, 22)
    lbl.Font = Enum.Font.GothamMedium
    lbl.Text = iconName
    lbl.TextColor3 = THEME.TextSecondary
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Center
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.ZIndex = 7

    local copySeq = 0
    local isCopied = false
    local hovered = false

    tile.MouseEnter:Connect(function()
      hovered = true
      if not tile.Parent then return end
      if not UIState.animationsDisabled then
        Anim(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.03 })
      end
      Anim(tile, TWEEN_FAST, { BackgroundColor3 = THEME.CardHover, BackgroundTransparency = GetCardTransparency(true) })
      if not isCopied then
        Anim(ts, TWEEN_FAST, { Color = THEME.Accent })
        Anim(lbl, TWEEN_FAST, { TextColor3 = THEME.TextPrimary })
        if glyph then iconEngine.SetColor(glyph, THEME.Accent, true) end
      end
    end)

    tile.MouseLeave:Connect(function()
      hovered = false
      if not tile.Parent then return end
      if UIState.animationsDisabled then
        sc.Scale = 1
      else
        Anim(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
      end
      Anim(tile, TWEEN_FAST, { BackgroundColor3 = THEME.Card, BackgroundTransparency = GetCardTransparency(false) })
      if not isCopied then
        Anim(ts, TWEEN_FAST, { Color = THEME.Border })
        Anim(lbl, TWEEN_FAST, { TextColor3 = THEME.TextSecondary })
        if glyph then iconEngine.SetColor(glyph, THEME.TextPrimary, true) end
      end
    end)

    tile.MouseButton1Down:Connect(function()
      if not UIState.animationsDisabled and tile.Parent then
        Anim(sc, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.95 })
      end
    end)

    tile.MouseButton1Up:Connect(function()
      if not UIState.animationsDisabled and tile.Parent then
        Anim(sc, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hovered and 1.03 or 1 })
      end
    end)

    tile.MouseButton1Click:Connect(function()
      if type(definition.onClick) == "function" then
        task.spawn(definition.onClick, iconName)
      end
      copySeq = copySeq + 1
      local mySeq = copySeq
      isCopied = true
      lbl.Text = "Copied!"
      lbl.TextColor3 = THEME.Success
      Anim(ts, TWEEN_FAST, { Color = THEME.Success })
      if glyph then iconEngine.SetColor(glyph, THEME.Success, true) end
      task.delay(0.9, function()
        if mySeq == copySeq and tile.Parent then
          isCopied = false
          lbl.Text = iconName
          Anim(ts, TWEEN_FAST, { Color = hovered and THEME.Accent or THEME.Border })
          Anim(lbl, TWEEN_FAST, { TextColor3 = hovered and THEME.TextPrimary or THEME.TextSecondary })
          if glyph then iconEngine.SetColor(glyph, hovered and THEME.Accent or THEME.TextPrimary, true) end
        end
      end)
    end)
  end

  local initialCount = math.min(#matches, 48)
  for i = 1, initialCount do
    makeTile(i, matches[i])
  end

  if #matches > initialCount then
    task.spawn(function()
      local idx = initialCount + 1
      while idx <= #matches do
        task.wait()
        if not wrap.Parent or not grid.Parent then return end
        local batchEnd = math.min(idx + 35, #matches)
        for i = idx, batchEnd do
          makeTile(i, matches[i])
        end
        idx = batchEnd + 1
      end
    end)
  end
end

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
    Anim(modalScale, TWEEN_FAST, {Scale = 0.90})
    Anim(overlay, TWEEN_FAST, {BackgroundTransparency = 1}, function()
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

    btn.MouseButton1Click:Connect(function()
      closeDialog()
      local cb = bDef.Callback or bDef.callback
      if type(cb) == "function" then
        task.spawn(cb)
      end
    end)
  end

  if options.DismissOnBackdrop == true then
    overlay.MouseButton1Click:Connect(closeDialog)
  end

  Anim(overlay, TWEEN_SMOOTH, {BackgroundTransparency = 0.42})
  Anim(modalScale, TWEEN_SPRING, {Scale = 1})

  return {
    Close = closeDialog,
  }
end

 return {
  ControlRenderers = ControlRenderers,
  CreateFeatureRow = CreateFeatureRow,
  CreateThemeAppearanceCard = CreateThemeAppearanceCard,
  CreateIconGridCard = CreateIconGridCard,
  OpenCustomThemeModal = OpenCustomThemeModal,
  ShowModalDialog = ShowModalDialog,
 }
end
