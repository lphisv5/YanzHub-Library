return function(deps)
 deps = deps or {}
 local TweenService = deps.TweenService or game:GetService("TweenService")
 local UserInputService = deps.UserInputService or game:GetService("UserInputService")
 local THEME = deps.THEME
 local TWEEN_FAST = deps.TWEEN_FAST
 local TWEEN_TOGGLE = deps.TWEEN_TOGGLE
 local UI = deps.UI
 local Assets = deps.Assets
 local ShowNotification = deps.Notify or function() end
 local GetCardTransparency = deps.GetCardTransparency
 local Color3ToHex = deps.Color3ToHex
 local HexToColor3 = deps.HexToColor3
 local EmotesIntegration = deps.EmotesIntegration or {}
 local EMOTES_SYSTEM_URL = deps.EMOTES_SYSTEM_URL
 local areAnimationsDisabled = deps.AreAnimationsDisabled or function() return false end
 local function animOff() return areAnimationsDisabled() == true end

local orderCounters = setmetatable({}, { __mode = "k" })
local function NextOrder(container)
  local n = (orderCounters[container] or 0) + 1
  orderCounters[container] = n
  return n
end

local function AddCorner(parent, radius)
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, radius or 8)
  c.Parent = parent
  return c
end

local function AddStroke(parent, color)
  local s = Instance.new("UIStroke")
  s.Color = color or THEME.Border
  s.Thickness = 1
  s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  s.Parent = parent
  return s
end

function EmotesIntegration.BuildAdapter()
  if EmotesIntegration.adapter then
    return EmotesIntegration.adapter
  end

  local panel = Instance.new("Frame")
  panel.Name = "EmotesPanel"
  panel.Parent = UI.ContentFrame
  panel.BackgroundTransparency = 1
  panel.BorderSizePixel = 0
  panel.Position = UDim2.new(0, 22, 0, 54)
  panel.Size = UDim2.new(1, -34, 1, -68)
  panel.Visible = false
  panel.ZIndex = 5
  EmotesIntegration.panel = panel

  local overlayHost = Instance.new("Frame")
  overlayHost.Name = "EmotesOverlayHost"
  overlayHost.Parent = UI.MainFrame
  overlayHost.BackgroundTransparency = 1
  overlayHost.BorderSizePixel = 0
  overlayHost.Size = UDim2.new(1, 0, 1, 0)
  overlayHost.ZIndex = 80
  overlayHost.Active = false
  EmotesIntegration.overlayHost = overlayHost

  local tabBar = Instance.new("ScrollingFrame")
  tabBar.Name = "EmotesSubTabBar"
  tabBar.Parent = panel
  tabBar.BackgroundTransparency = 1
  tabBar.BorderSizePixel = 0
  tabBar.Size = UDim2.new(1, 0, 0, 36)
  tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
  tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
  tabBar.ScrollingDirection = Enum.ScrollingDirection.X
  tabBar.ScrollBarThickness = 2
  tabBar.ScrollBarImageColor3 = THEME.BorderBright
  tabBar.ClipsDescendants = true
  tabBar.ZIndex = 6

  local tabLayout = Instance.new("UIListLayout")
  tabLayout.FillDirection = Enum.FillDirection.Horizontal
  tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
  tabLayout.Padding = UDim.new(0, 6)
  tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
  tabLayout.Parent = tabBar

  local tabPad = Instance.new("UIPadding")
  tabPad.PaddingRight = UDim.new(0, 8)
  tabPad.Parent = tabBar

  local content = Instance.new("Frame")
  content.Name = "EmotesSubTabContent"
  content.Parent = panel
  content.BackgroundTransparency = 1
  content.BorderSizePixel = 0
  content.Position = UDim2.new(0, 0, 0, 42)
  content.Size = UDim2.new(1, 0, 1, -42)
  content.ZIndex = 6

  local subTabs = {}
  EmotesIntegration.subTabs = subTabs
  local activeDropdowns = {}
  local pickerClose = nil

  local function CloseAllDropdowns()
    for _, fn in ipairs(activeDropdowns) do
      pcall(fn)
    end
    activeDropdowns = {}
  end

  local function ActivateSubTab(name)
    CloseAllDropdowns()
    local changed = (EmotesIntegration.activeSubTab ~= name)
    EmotesIntegration.activeSubTab = name
    for n, t in pairs(subTabs) do
      local active = (n == name)
      t.Scroll.Visible = active
      t.Button.TextColor3 = active and THEME.TextPrimary or THEME.TextSecondary
      TweenService:Create(t.Button, TWEEN_FAST, {
        BackgroundColor3 = active and THEME.CardHover or THEME.Card
      }):Play()
      if active then
        t.Indicator.Visible = true
        if changed then
          t.Indicator.Size = UDim2.new(0, 0, 0, 2)
          t.Indicator.Position = UDim2.new(0.5, 0, 1, -3)
          TweenService:Create(t.Indicator, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, -20, 0, 2),
            Position = UDim2.new(0, 10, 1, -3),
          }):Play()
        end
      else
        t.Indicator.Visible = false
      end
    end
    if changed and content and content.Parent then
      content.Position = UDim2.new(0, 0, 0, 50)
      TweenService:Create(content, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Position = UDim2.new(0, 0, 0, 42)
      }):Play()
    end
  end

  local function CreateSubTab(name, order)
    if subTabs[name] then
      return subTabs[name].Scroll
    end
    local btn = Instance.new("TextButton")
    btn.Name = "SubTab_" .. tostring(name)
    btn.Parent = tabBar
    btn.LayoutOrder = order or (NextOrder(tabBar) + 100)
    btn.BackgroundColor3 = THEME.Card
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.AutomaticSize = Enum.AutomaticSize.X
    btn.Size = UDim2.new(0, 0, 0, 30)
    btn.Font = Enum.Font.GothamMedium
    btn.Text = tostring(name)
    btn.TextColor3 = THEME.TextSecondary
    btn.TextSize = 12
    btn.ZIndex = 7
    AddCorner(btn, 7)
    local btnPad = Instance.new("UIPadding")
    btnPad.PaddingLeft = UDim.new(0, 14)
    btnPad.PaddingRight = UDim.new(0, 14)
    btnPad.Parent = btn
    AddStroke(btn, THEME.Border)

    local indicator = Instance.new("Frame")
    indicator.Parent = btn
    indicator.BackgroundColor3 = THEME.Accent
    indicator.BorderSizePixel = 0
    indicator.Position = UDim2.new(0, 10, 1, -3)
    indicator.Size = UDim2.new(1, -20, 0, 2)
    indicator.Visible = false
    indicator.ZIndex = 8
    AddCorner(indicator, 1)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = tostring(name) .. "Page"
    scroll.Parent = content
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = THEME.BorderBright
    scroll.ZIndex = 7
    scroll.Visible = false

    local list = Instance.new("UIListLayout")
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 8)
    list.HorizontalAlignment = Enum.HorizontalAlignment.Center
    list.Parent = scroll

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 2)
    pad.PaddingBottom = UDim.new(0, 18)
    pad.Parent = scroll

    btn.MouseButton1Click:Connect(function()
      ActivateSubTab(name)
    end)

    subTabs[name] = { Button = btn, Scroll = scroll, Indicator = indicator }
    if not EmotesIntegration.activeSubTab then
      ActivateSubTab(name)
    end
    return scroll
  end

  local function MakeRow(container, title, description, height, order)
    local row = Instance.new("Frame")
    row.Name = "EmotesRow_" .. tostring(title or "Item")
    row.Parent = container
    row.LayoutOrder = order or NextOrder(container)
    row.BackgroundColor3 = THEME.Card
    row.BackgroundTransparency = GetCardTransparency(false)
    row.BorderSizePixel = 0
    row.Size = UDim2.new(0.95, 0, 0, height or 60)
    row.ZIndex = 8
    row:SetAttribute("YanzCard", true)
    row:SetAttribute("SearchText", string.lower(tostring(title or "") .. " " .. tostring(description or "")))
    AddCorner(row, 9)
    local stroke = AddStroke(row, THEME.Border)
    row:SetAttribute("YanzStroke", true)

    local hasDesc = description and description ~= ""
    local titleLbl = Instance.new("TextLabel")
    titleLbl.Name = "Title"
    titleLbl.Parent = row
    titleLbl.BackgroundTransparency = 1
    titleLbl.Position = UDim2.new(0, 12, 0, hasDesc and 10 or 0)
    titleLbl.Size = UDim2.new(0.56, 0, 0, hasDesc and 18 or (height or 46))
    titleLbl.Font = Enum.Font.GothamMedium
    titleLbl.Text = tostring(title or "")
    titleLbl.TextColor3 = THEME.TextPrimary
    titleLbl.TextSize = 13
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
    titleLbl.ZIndex = 9
    titleLbl:SetAttribute("YanzTitle", true)

    if hasDesc then
      local descLbl = Instance.new("TextLabel")
      descLbl.Name = "Desc"
      descLbl.Parent = row
      descLbl.BackgroundTransparency = 1
      descLbl.Position = UDim2.new(0, 12, 0, 31)
      descLbl.Size = UDim2.new(0.56, 0, 0, 18)
      descLbl.Font = Enum.Font.Gotham
      descLbl.Text = tostring(description)
      descLbl.TextColor3 = THEME.TextSecondary
      descLbl.TextSize = 11
      descLbl.TextXAlignment = Enum.TextXAlignment.Left
      descLbl.TextTruncate = Enum.TextTruncate.AtEnd
      descLbl.ZIndex = 9
      descLbl:SetAttribute("YanzDesc", true)
    end

    row.MouseEnter:Connect(function()
      TweenService:Create(row, TWEEN_FAST, {
        BackgroundColor3 = THEME.CardHover,
        BackgroundTransparency = GetCardTransparency(true)
      }):Play()
      TweenService:Create(stroke, TWEEN_FAST, { Color = THEME.BorderBright }):Play()
    end)
    row.MouseLeave:Connect(function()
      TweenService:Create(row, TWEEN_FAST, {
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = GetCardTransparency(false)
      }):Play()
      TweenService:Create(stroke, TWEEN_FAST, { Color = THEME.Border }):Play()
    end)
    return row
  end

  local function MakeWrapper(row)
    local wrap = Instance.new("Frame")
    wrap.Name = "ControlWrap"
    wrap.Parent = row
    wrap.BackgroundTransparency = 1
    wrap.BorderSizePixel = 0
    wrap.Size = UDim2.new(1, 0, 1, 0)
    wrap.ZIndex = 9
    return wrap
  end

  local function StyleControl(obj, radius)
    obj.BackgroundColor3 = THEME.Elevated
    obj.BorderSizePixel = 0
    obj.ZIndex = 10
    AddCorner(obj, radius or 7)
    AddStroke(obj, THEME.Border)
    obj:SetAttribute("YanzControl", true)
    return obj
  end

  local function OpenPicker(default, callback, includeAlpha)
    if pickerClose then
      pcall(pickerClose)
      pickerClose = nil
    end
    local existing = overlayHost:FindFirstChild("EmotesColorPicker")
    if existing then existing:Destroy() end

    local color = (typeof(default) == "Color3") and default or Color3.new(1, 1, 1)
    local h, s, v = Color3.toHSV(color)

    local dim = Instance.new("TextButton")
    dim.Name = "EmotesColorPicker"
    dim.Parent = overlayHost
    dim.BackgroundColor3 = Color3.new(0, 0, 0)
    dim.BackgroundTransparency = 0.35
    dim.BorderSizePixel = 0
    dim.Size = UDim2.fromScale(1, 1)
    dim.Text = ""
    dim.AutoButtonColor = false
    dim.ZIndex = 130
    dim.Active = true

    local card = Instance.new("Frame")
    card.Parent = dim
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.fromOffset(300, 238)
    card.BackgroundColor3 = THEME.Sidebar
    card.BorderSizePixel = 0
    card.ZIndex = 131
    AddCorner(card, 11)
    AddStroke(card, THEME.BorderBright)

    local heading = Instance.new("TextLabel")
    heading.Parent = card
    heading.BackgroundTransparency = 1
    heading.Position = UDim2.new(0, 12, 0, 10)
    heading.Size = UDim2.new(1, -24, 0, 20)
    heading.Font = Enum.Font.GothamBold
    heading.Text = "PICK COLOR"
    heading.TextColor3 = THEME.TextPrimary
    heading.TextSize = 12
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.ZIndex = 132

    local sv = Instance.new("TextButton")
    sv.Parent = card
    sv.Position = UDim2.new(0, 12, 0, 36)
    sv.Size = UDim2.new(0, 276, 0, 106)
    sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
    sv.BorderSizePixel = 0
    sv.Text = ""
    sv.AutoButtonColor = false
    sv.ClipsDescendants = true
    sv.ZIndex = 132
    AddCorner(sv, 7)

    local whiteGrad = Instance.new("Frame")
    whiteGrad.Parent = sv
    whiteGrad.Size = UDim2.fromScale(1, 1)
    whiteGrad.BackgroundColor3 = Color3.new(1, 1, 1)
    whiteGrad.BorderSizePixel = 0
    whiteGrad.ZIndex = 133
    local wg = Instance.new("UIGradient")
    wg.Transparency = NumberSequence.new(0, 1)
    wg.Parent = whiteGrad

    local blackGrad = Instance.new("Frame")
    blackGrad.Parent = sv
    blackGrad.Size = UDim2.fromScale(1, 1)
    blackGrad.BackgroundColor3 = Color3.new(0, 0, 0)
    blackGrad.BorderSizePixel = 0
    blackGrad.ZIndex = 134
    local bg = Instance.new("UIGradient")
    bg.Rotation = 90
    bg.Transparency = NumberSequence.new(1, 0)
    bg.Parent = blackGrad

    local cursor = Instance.new("Frame")
    cursor.Parent = sv
    cursor.AnchorPoint = Vector2.new(0.5, 0.5)
    cursor.Size = UDim2.fromOffset(12, 12)
    cursor.BackgroundTransparency = 0.2
    cursor.BorderSizePixel = 0
    cursor.ZIndex = 135
    AddCorner(cursor, 12)
    AddStroke(cursor, Color3.new(0, 0, 0))

    local hue = Instance.new("TextButton")
    hue.Parent = card
    hue.Position = UDim2.new(0, 12, 0, 150)
    hue.Size = UDim2.new(0, 276, 0, 14)
    hue.BackgroundColor3 = Color3.new(1, 1, 1)
    hue.BorderSizePixel = 0
    hue.Text = ""
    hue.AutoButtonColor = false
    hue.ZIndex = 132
    AddCorner(hue, 7)
    local hg = Instance.new("UIGradient")
    hg.Color = ColorSequence.new({
      ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
      ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
      ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
      ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
      ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
      ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
      ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
    })
    hg.Parent = hue

    local hueThumb = Instance.new("Frame")
    hueThumb.Parent = hue
    hueThumb.AnchorPoint = Vector2.new(0.5, 0.5)
    hueThumb.Size = UDim2.new(0, 8, 1, 4)
    hueThumb.BackgroundColor3 = Color3.new(1, 1, 1)
    hueThumb.BorderSizePixel = 0
    hueThumb.ZIndex = 133
    AddCorner(hueThumb, 4)
    AddStroke(hueThumb, Color3.new(0, 0, 0))

    local hexBox = Instance.new("TextBox")
    hexBox.Parent = card
    hexBox.Position = UDim2.new(0, 12, 0, 176)
    hexBox.Size = UDim2.new(0, 94, 0, 28)
    hexBox.BackgroundColor3 = THEME.Card
    hexBox.BorderSizePixel = 0
    hexBox.Font = Enum.Font.GothamBold
    hexBox.TextSize = 11
    hexBox.TextColor3 = THEME.TextPrimary
    hexBox.ClearTextOnFocus = false
    hexBox.ZIndex = 132
    AddCorner(hexBox, 6)
    AddStroke(hexBox, THEME.Border)

    local applyBtn = Instance.new("TextButton")
    applyBtn.Parent = card
    applyBtn.Position = UDim2.new(1, -100, 0, 176)
    applyBtn.Size = UDim2.new(0, 88, 0, 28)
    applyBtn.BackgroundColor3 = THEME.Accent
    applyBtn.BorderSizePixel = 0
    applyBtn.Font = Enum.Font.GothamBold
    applyBtn.Text = "APPLY"
    applyBtn.TextColor3 = THEME.AccentInverse
    applyBtn.TextSize = 11
    applyBtn.ZIndex = 132
    AddCorner(applyBtn, 6)

    local function sync(fireCallback)
      color = Color3.fromHSV(h, s, v)
      local hex = Color3ToHex(color)
      sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
      cursor.Position = UDim2.new(s, 0, 1 - v, 0)
      hueThumb.Position = UDim2.new(h, 0, 0.5, 0)
      hexBox.Text = hex
      if fireCallback and type(callback) == "function" then
        task.spawn(callback, color)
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
      local pb = Instance.new("TextButton")
      pb.Parent = card
      pb.AnchorPoint = Vector2.new(0, 0)
      pb.Position = UDim2.new(0, 114 + ((idx - 1) * 27), 0, 181)
      pb.Size = UDim2.fromOffset(22, 18)
      pb.BackgroundColor3 = pCol
      pb.BorderSizePixel = 0
      pb.Text = ""
      pb.AutoButtonColor = false
      pb.ZIndex = 132
      AddCorner(pb, 5)
      AddStroke(pb, THEME.BorderBright)
      pb.MouseButton1Click:Connect(function()
        h, s, v = Color3.toHSV(pCol)
        sync(true)
      end)
    end

    local dragMode = nil
    local function handleDrag(pos)
      if dragMode == "sv" then
        s = math.clamp((pos.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1), 0, 1)
        v = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y) / math.max(sv.AbsoluteSize.Y, 1), 0, 1)
        sync(true)
      elseif dragMode == "hue" then
        h = math.clamp((pos.X - hue.AbsolutePosition.X) / math.max(hue.AbsoluteSize.X, 1), 0, 1)
        sync(true)
      end
    end

    sv.InputBegan:Connect(function(input)
      if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragMode = "sv"
        handleDrag(input.Position)
      end
    end)
    hue.InputBegan:Connect(function(input)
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
      end
    end)

    hexBox.FocusLost:Connect(function()
      local parsed = HexToColor3(hexBox.Text)
      if parsed then
        h, s, v = Color3.toHSV(parsed)
        sync(true)
      else
        sync(false)
      end
    end)

    local function closePicker()
      pcall(function() cMove:Disconnect() end)
      pcall(function() cEnd:Disconnect() end)
      dim:Destroy()
      if pickerClose == closePicker then pickerClose = nil end
    end
    pickerClose = closePicker
    applyBtn.MouseButton1Click:Connect(closePicker)
    dim.MouseButton1Click:Connect(closePicker)

    sync(false)
    if type(includeAlpha) == "boolean" then
      -- Alpha is ignored by YanzHub's color picker; kept for API compatibility.
    end
    return { SetValue = function(c) h, s, v = Color3.toHSV(c or color); sync(false) end }
  end

  local Widgets = {}
  local Adapter = { UI = overlayHost, IsYanzHubNative = true, OpenPicker = OpenPicker }

  function Widgets.AddItem(container, title, description)
    local hasDesc = description and description ~= ""
    return MakeRow(container, title, description, hasDesc and 60 or 46)
  end

  function Widgets.AddToggle(container, title, description, default, callback)
    local hasDesc = description and description ~= ""
    local row = MakeRow(container, title, description, hasDesc and 60 or 46)
    local wrap = MakeWrapper(row)
    local state = default == true
    local track = Instance.new("TextButton")
    track.Parent = wrap
    track.AnchorPoint = Vector2.new(1, 0.5)
    track.Position = UDim2.new(1, -14, 0.5, 0)
    track.Size = UDim2.new(0, 44, 0, 24)
    track.AutoButtonColor = false
    track.Text = ""
    StyleControl(track, 12)
    local stroke = track:FindFirstChildOfClass("UIStroke")
    local knob = Instance.new("Frame")
    knob.Parent = track
    knob.AnchorPoint = Vector2.new(0, 0.5)
    knob.Size = UDim2.fromOffset(18, 18)
    knob.BorderSizePixel = 0
    knob.ZIndex = 11
    AddCorner(knob, 12)

    local function apply(v, animated)
      state = v == true
      local info = animated and TWEEN_TOGGLE or TweenInfo.new(0)
      TweenService:Create(track, info, {
        BackgroundColor3 = state and THEME.Accent or THEME.Elevated
      }):Play()
      if stroke then
        TweenService:Create(stroke, info, {
          Color = state and THEME.Accent or THEME.BorderBright
        }):Play()
      end
      TweenService:Create(knob, info, {
        Position = state and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        BackgroundColor3 = state and THEME.AccentInverse or THEME.TextSecondary
      }):Play()
    end
    track.MouseButton1Click:Connect(function()
      apply(not state, true)
      if type(callback) == "function" then task.spawn(callback, state) end
    end)
    apply(state, false)
    return { SetState = function(v) apply(v, true) end, Button = track, Item = row }
  end

  function Widgets.AddDropdown(container, title, options, default, callback)
    local row = MakeRow(container, title, nil, 62)
    local wrap = MakeWrapper(row)
    local selected = default or (options and options[1])
    local list = nil
    local listOpen = false

    local selector = Instance.new("TextButton")
    selector.Parent = wrap
    selector.AnchorPoint = Vector2.new(1, 0.5)
    selector.Position = UDim2.new(1, -14, 0.5, 0)
    selector.Size = UDim2.new(0, 158, 0, 30)
    selector.AutoButtonColor = false
    selector.Font = Enum.Font.GothamMedium
    selector.TextColor3 = THEME.TextPrimary
    selector.TextSize = 11
    selector.TextTruncate = Enum.TextTruncate.AtEnd
    StyleControl(selector, 7)

    local function CloseList()
      listOpen = false
      if list then list:Destroy() list = nil end
    end
    table.insert(activeDropdowns, CloseList)

    local function RebuildList()
      if not list then return end
      for _, child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
      end
      local opts = options or {}
      for idx, opt in ipairs(opts) do
        local ob = Instance.new("TextButton")
        ob.Parent = list
        ob.LayoutOrder = idx
        ob.Size = UDim2.new(1, 0, 0, 28)
        ob.BackgroundColor3 = (tostring(opt) == tostring(selected)) and THEME.CardHover or THEME.Elevated
        ob.BorderSizePixel = 0
        ob.AutoButtonColor = false
        ob.Font = Enum.Font.GothamMedium
        ob.Text = tostring(opt)
        ob.TextColor3 = (tostring(opt) == tostring(selected)) and THEME.Accent or THEME.TextPrimary
        ob.TextSize = 11
        ob.TextXAlignment = Enum.TextXAlignment.Left
        ob.ZIndex = 122
        local op = Instance.new("UIPadding")
        op.PaddingLeft = UDim.new(0, 10)
        op.Parent = ob
        ob.MouseButton1Click:Connect(function()
          selected = opt
          selector.Text = tostring(selected) .. "  ▼"
          CloseList()
          if type(callback) == "function" then task.spawn(callback, selected) end
        end)
      end
      list.Size = UDim2.fromOffset(158, math.min(#opts * 28 + 8, 224))
    end

    local function OpenList()
      CloseAllDropdowns()
      listOpen = true
      list = Instance.new("ScrollingFrame")
      list.Name = "EmotesDropdownList"
      list.Parent = overlayHost
      list.BackgroundColor3 = THEME.Sidebar
      list.BorderSizePixel = 0
      list.ScrollBarThickness = 3
      list.ScrollBarImageColor3 = THEME.BorderBright
      list.CanvasSize = UDim2.new(0, 0, 0, 0)
      list.AutomaticCanvasSize = Enum.AutomaticSize.Y
      list.ZIndex = 121
      AddCorner(list, 8)
      AddStroke(list, THEME.BorderBright)
      local llist = Instance.new("UIListLayout")
      llist.SortOrder = Enum.SortOrder.LayoutOrder
      llist.Padding = UDim.new(0, 1)
      llist.Parent = list
      local abs = selector.AbsolutePosition
      local absSize = selector.AbsoluteSize
      local hostSize = overlayHost.AbsoluteSize
      list.Position = UDim2.fromOffset(
        math.clamp(abs.X + absSize.X - 158, 8, math.max(hostSize.X - 166, 8)),
        math.clamp(abs.Y + absSize.Y + 4, 8, math.max(hostSize.Y - 230, 8))
      )
      RebuildList()
      table.insert(activeDropdowns, CloseList)
    end

    selector.MouseButton1Click:Connect(function()
      if listOpen then CloseList() else OpenList() end
    end)
    selector.Text = tostring(selected or "Select...") .. "  ▼"

    return {
      Button = selector,
      Item = row,
      Refresh = function(newOptions)
        options = newOptions or {}
        if list then RebuildList() end
      end,
      SetValue = function(v)
        selected = v
        selector.Text = tostring(selected or "Select...") .. "  ▼"
      end,
    }
  end

  function Widgets.AddColorPicker(container, title, default, callback)
    local row = MakeRow(container, title, nil, 46)
    local wrap = MakeWrapper(row)
    local color = (typeof(default) == "Color3") and default or Color3.new(1, 1, 1)
    local swatch = Instance.new("TextButton")
    swatch.Parent = wrap
    swatch.AnchorPoint = Vector2.new(1, 0.5)
    swatch.Position = UDim2.new(1, -14, 0.5, 0)
    swatch.Size = UDim2.new(0, 56, 0, 26)
    swatch.AutoButtonColor = false
    swatch.Text = Color3ToHex(color)
    swatch.Font = Enum.Font.GothamBold
    swatch.TextSize = 10
    swatch.TextColor3 = Color3.new(1, 1, 1)
    StyleControl(swatch, 6)
    swatch:SetAttribute("YanzColorOverride", true)
    swatch.BackgroundColor3 = color
    swatch.MouseButton1Click:Connect(function()
      OpenPicker(color, function(c)
        if typeof(c) ~= "Color3" then return end
        color = c
        swatch.BackgroundColor3 = c
        swatch.Text = Color3ToHex(c)
        if type(callback) == "function" then task.spawn(callback, c) end
      end)
    end)
    return {
      Button = swatch,
      Item = row,
      SetValue = function(c)
        color = (typeof(c) == "Color3") and c or color
        swatch.BackgroundColor3 = color
        swatch.Text = Color3ToHex(color)
      end,
    }
  end

  function Widgets.AddInput(container, title, placeholder, default, callback)
    local row = MakeRow(container, title, nil, 62)
    local wrap = MakeWrapper(row)
    local box = Instance.new("TextBox")
    box.Parent = wrap
    box.AnchorPoint = Vector2.new(1, 0.5)
    box.Position = UDim2.new(1, -14, 0.5, 0)
    box.Size = UDim2.new(0, 168, 0, 30)
    box.BackgroundColor3 = THEME.Elevated
    box.BorderSizePixel = 0
    box.Font = Enum.Font.GothamMedium
    box.PlaceholderText = placeholder or "Type here..."
    box.PlaceholderColor3 = THEME.TextMuted
    box.Text = tostring(default or "")
    box.TextColor3 = THEME.TextPrimary
    box.TextSize = 11
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.ZIndex = 10
    AddCorner(box, 7)
    AddStroke(box, THEME.Border)
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 9)
    padding.PaddingRight = UDim.new(0, 9)
    padding.Parent = box
    box.FocusLost:Connect(function()
      if type(callback) == "function" then task.spawn(callback, box.Text) end
    end)
    return {
      Item = row,
      Box = box,
      SetValue = function(v) box.Text = tostring(v or "") end,
    }
  end

  function Widgets.AddTextArea(container, title, placeholder, default, callback)
    local row = MakeRow(container, title, nil, 108)
    local box = Instance.new("TextBox")
    box.Parent = row
    box.Position = UDim2.new(0, 12, 0, 30)
    box.Size = UDim2.new(1, -24, 0, 66)
    box.BackgroundColor3 = THEME.Elevated
    box.BorderSizePixel = 0
    box.Font = Enum.Font.Gotham
    box.PlaceholderText = placeholder or "..."
    box.PlaceholderColor3 = THEME.TextMuted
    box.Text = tostring(default or "")
    box.TextColor3 = THEME.TextPrimary
    box.TextSize = 11
    box.TextWrapped = true
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.TextYAlignment = Enum.TextYAlignment.Top
    box.ClearTextOnFocus = false
    box.ZIndex = 10
    AddCorner(box, 7)
    AddStroke(box, THEME.Border)
    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 6)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.Parent = box
    box.FocusLost:Connect(function()
      if type(callback) == "function" then task.spawn(callback, box.Text) end
    end)
    return { Item = row, Box = box, SetValue = function(v) box.Text = tostring(v or "") end }
  end

  function Widgets.AddButton(container, title, callback)
    local row = MakeRow(container, title, nil, 46)
    local wrap = MakeWrapper(row)
    local btn = Instance.new("TextButton")
    btn.Parent = wrap
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -14, 0.5, 0)
    btn.Size = UDim2.new(0, 96, 0, 28)
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = THEME.Accent
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.Text = "OPEN"
    btn.TextColor3 = THEME.AccentInverse
    btn.TextSize = 10
    btn.ZIndex = 10
    AddCorner(btn, 7)
    btn.MouseButton1Click:Connect(function()
      if type(callback) == "function" then task.spawn(callback) end
    end)
    return { Item = row, Button = btn }
  end

  function Widgets.AddSection(container, title)
    local wrap = Instance.new("Frame")
    wrap.Name = "Section_" .. tostring(title)
    wrap.Parent = container
    wrap.LayoutOrder = NextOrder(container)
    wrap.BackgroundTransparency = 1
    wrap.Size = UDim2.new(0.95, 0, 0, 26)
    wrap.ZIndex = 8
    local lbl = Instance.new("TextLabel")
    lbl.Parent = wrap
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 2, 0, 6)
    lbl.Size = UDim2.new(1, -4, 0, 16)
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = string.upper(tostring(title))
    lbl.TextColor3 = THEME.TextMuted
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 9
    local line = Instance.new("Frame")
    line.Parent = wrap
    line.BackgroundColor3 = THEME.Border
    line.BorderSizePixel = 0
    line.Position = UDim2.new(0, 0, 1, -1)
    line.Size = UDim2.new(1, 0, 0, 1)
    line.ZIndex = 9
    return wrap
  end

  function Widgets.AddIconButton(container, imageId, callback)
    local holder = Instance.new("TextButton")
    holder.Parent = container
    holder.BackgroundColor3 = THEME.Card
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.Size = UDim2.fromOffset(38, 38)
    holder.Text = ""
    holder.AutoButtonColor = false
    holder.ZIndex = 9
    AddCorner(holder, 9)
    local icon = Instance.new("ImageLabel")
    icon.Parent = holder
    icon.BackgroundTransparency = 1
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    icon.Size = UDim2.fromOffset(22, 22)
    icon.Image = "rbxassetid://" .. tostring(imageId):gsub("rbxassetid://", "")
    icon.ImageColor3 = THEME.TextSecondary
    icon.ScaleType = Enum.ScaleType.Fit
    icon.Active = false
    icon.ZIndex = 10
    holder.MouseEnter:Connect(function()
      TweenService:Create(holder, TWEEN_FAST, { BackgroundTransparency = 0, BackgroundColor3 = THEME.Accent }):Play()
      TweenService:Create(icon, TWEEN_FAST, { ImageColor3 = THEME.AccentInverse }):Play()
    end)
    holder.MouseLeave:Connect(function()
      TweenService:Create(holder, TWEEN_FAST, { BackgroundTransparency = 1 }):Play()
      TweenService:Create(icon, TWEEN_FAST, { ImageColor3 = THEME.TextSecondary }):Play()
    end)
    holder.MouseButton1Click:Connect(function()
      if type(callback) == "function" then task.spawn(callback) end
    end)
    return holder
  end

  function Widgets.AddFolder(container, title)
    local folder = Instance.new("Frame")
    folder.Name = tostring(title) .. "_Folder"
    folder.Parent = container
    folder.LayoutOrder = NextOrder(container)
    folder.BackgroundTransparency = 1
    folder.Size = UDim2.new(0.95, 0, 0, 35)
    folder.AutomaticSize = Enum.AutomaticSize.Y
    folder.ZIndex = 8
    local fl = Instance.new("UIListLayout")
    fl.SortOrder = Enum.SortOrder.LayoutOrder
    fl.Padding = UDim.new(0, 0)
    fl.Parent = folder

    local toggle = Instance.new("TextButton")
    toggle.Parent = folder
    toggle.LayoutOrder = 0
    toggle.BackgroundColor3 = THEME.Card
    toggle.BorderSizePixel = 0
    toggle.Size = UDim2.new(1, 0, 0, 35)
    toggle.Font = Enum.Font.GothamBold
    toggle.Text = "  ▶  " .. tostring(title)
    toggle.TextColor3 = THEME.TextPrimary
    toggle.TextSize = 12
    toggle.TextXAlignment = Enum.TextXAlignment.Left
    toggle.ZIndex = 9
    AddCorner(toggle, 9)
    AddStroke(toggle, THEME.Border)

    local inner = Instance.new("Frame")
    inner.Parent = folder
    inner.LayoutOrder = 1
    inner.BackgroundTransparency = 1
    inner.Size = UDim2.new(1, 0, 0, 0)
    inner.AutomaticSize = Enum.AutomaticSize.Y
    inner.Visible = false
    inner.ClipsDescendants = true
    inner.ZIndex = 8
    local il = Instance.new("UIListLayout")
    il.SortOrder = Enum.SortOrder.LayoutOrder
    il.Padding = UDim.new(0, 8)
    il.HorizontalAlignment = Enum.HorizontalAlignment.Center
    il.Parent = inner
    local ip = Instance.new("UIPadding")
    ip.PaddingTop = UDim.new(0, 8)
    ip.Parent = inner

    local open = false
    toggle.MouseButton1Click:Connect(function()
      open = not open
      toggle.Text = (open and "  ▼  " or "  ▶  ") .. tostring(title)
      inner.Visible = open
    end)
    return inner
  end

  function Widgets.AddInputWithColor(container, title, placeholder, defaultText, defaultColor, callback)
    local row = MakeRow(container, title, nil, 62)
    local wrap = MakeWrapper(row)
    local text = tostring(defaultText or "")
    local color = (typeof(defaultColor) == "Color3") and defaultColor or Color3.new(1, 1, 1)

    local box = Instance.new("TextBox")
    box.Parent = wrap
    box.AnchorPoint = Vector2.new(1, 0.5)
    box.Position = UDim2.new(1, -104, 0.5, 0)
    box.Size = UDim2.new(0, 116, 0, 28)
    box.BackgroundColor3 = THEME.Elevated
    box.BorderSizePixel = 0
    box.Font = Enum.Font.GothamMedium
    box.PlaceholderText = placeholder or "Asset ID..."
    box.PlaceholderColor3 = THEME.TextMuted
    box.Text = text
    box.TextColor3 = THEME.TextPrimary
    box.TextSize = 11
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.ZIndex = 10
    AddCorner(box, 6)
    AddStroke(box, THEME.Border)
    local bp = Instance.new("UIPadding")
    bp.PaddingLeft = UDim.new(0, 7)
    bp.Parent = box

    local swatch = Instance.new("TextButton")
    swatch.Parent = wrap
    swatch.AnchorPoint = Vector2.new(1, 0.5)
    swatch.Position = UDim2.new(1, -14, 0.5, 0)
    swatch.Size = UDim2.fromOffset(26, 26)
    swatch.BackgroundColor3 = color
    swatch.BorderSizePixel = 0
    swatch.Text = ""
    swatch.AutoButtonColor = false
    swatch.ZIndex = 10
    AddCorner(swatch, 6)
    AddStroke(swatch, THEME.BorderBright)

    local reset = Instance.new("ImageButton")
    reset.Parent = wrap
    reset.AnchorPoint = Vector2.new(1, 0.5)
    reset.Position = UDim2.new(1, -48, 0.5, 0)
    reset.Size = UDim2.fromOffset(20, 20)
    reset.BackgroundTransparency = 1
    reset.Image = "rbxassetid://127493377027615"
    reset.ScaleType = Enum.ScaleType.Fit
    reset.ZIndex = 10

    local function fire()
      if type(callback) == "function" then task.spawn(callback, text, color) end
    end
    box.FocusLost:Connect(function()
      text = box.Text
      fire()
    end)
    swatch.MouseButton1Click:Connect(function()
      OpenPicker(color, function(c)
        if typeof(c) ~= "Color3" then return end
        color = c
        swatch.BackgroundColor3 = c
        fire()
      end)
    end)
    reset.MouseButton1Click:Connect(function()
      text = ""
      color = Color3.new(1, 1, 1)
      box.Text = text
      swatch.BackgroundColor3 = color
      fire()
    end)
    return {
      Item = row,
      Button = swatch,
      SetValue = function(t, c)
        text = tostring(t or "")
        color = (typeof(c) == "Color3") and c or color
        box.Text = text
        swatch.BackgroundColor3 = color
      end,
    }
  end

  Widgets.AddAssetColor = function(container, title, placeholder, defaultText, defaultColor, callback)
    return Widgets.AddInputWithColor(container, title, placeholder, defaultText, defaultColor, callback)
  end

  function Adapter.Create(a, b, c, d)
    local className, properties, children
    if a == Adapter then
      className, properties, children = b, c, d
    else
      className, properties, children = a, b, c
    end
    local obj = Instance.new(className)
    if type(properties) == "table" then
      for k, v in pairs(properties) do
        pcall(function() obj[k] = v end)
      end
    end
    if type(children) == "table" then
      for _, child in pairs(children) do
        if typeof(child) == "Instance" then
          child.Parent = obj
        end
      end
    end
    return obj
  end

  -- ---------------------------------------------------------
  -- [ NATIVE IN-GUI EMOTES BROWSER ("Browse" sub-tab) ]
  -- Lets users search, filter, favorite, and play emotes/anims
  -- directly inside YanzHub without a separate floating wheel.
  -- ---------------------------------------------------------
  local browseScroll = CreateSubTab("Browse", 0)
  browseScroll.ScrollBarThickness = 3
  ActivateSubTab("Browse")

  local browserState = {
    mode = "All", -- All | Favs | Owned | Anims
    query = "",
    page = 1,
    perPage = 12,
    filtered = {},
    playingId = nil,
  }
  EmotesIntegration.browserState = browserState

  local topControls = Instance.new("Frame")
  topControls.Name = "EmoteBrowserControls"
  topControls.Parent = browseScroll
  topControls.LayoutOrder = 1
  topControls.BackgroundColor3 = THEME.Card
  topControls.BackgroundTransparency = GetCardTransparency(false)
  topControls.BorderSizePixel = 0
  topControls.Size = UDim2.new(0.95, 0, 0, 0)
  topControls.AutomaticSize = Enum.AutomaticSize.Y
  topControls.ZIndex = 8
  topControls:SetAttribute("YanzCard", true)
  AddCorner(topControls, 10)
  AddStroke(topControls, THEME.Border)

  local controlsPad = Instance.new("UIPadding")
  controlsPad.PaddingTop = UDim.new(0, 8)
  controlsPad.PaddingBottom = UDim.new(0, 8)
  controlsPad.PaddingLeft = UDim.new(0, 10)
  controlsPad.PaddingRight = UDim.new(0, 10)
  controlsPad.Parent = topControls

  local controlsLayout = Instance.new("UIListLayout")
  controlsLayout.SortOrder = Enum.SortOrder.LayoutOrder
  controlsLayout.Padding = UDim.new(0, 7)
  controlsLayout.Parent = topControls

  -- Row 1: Search / Asset ID + Play ID
  local searchRow = Instance.new("Frame")
  searchRow.Parent = topControls
  searchRow.LayoutOrder = 1
  searchRow.BackgroundTransparency = 1
  searchRow.Size = UDim2.new(1, 0, 0, 28)
  searchRow.ZIndex = 9

  local searchBox = Instance.new("TextBox")
  searchBox.Name = "EmoteSearchBox"
  searchBox.Parent = searchRow
  searchBox.Position = UDim2.new(0, 0, 0, 0)
  searchBox.Size = UDim2.new(1, -74, 1, 0)
  searchBox.Font = Enum.Font.GothamMedium
  searchBox.PlaceholderText = "Search emote name or enter Asset ID..."
  searchBox.PlaceholderColor3 = THEME.TextMuted
  searchBox.Text = ""
  searchBox.TextColor3 = THEME.TextPrimary
  searchBox.TextSize = 11
  searchBox.TextXAlignment = Enum.TextXAlignment.Left
  searchBox.ClearTextOnFocus = false
  StyleControl(searchBox, 7)
  local sbPad = Instance.new("UIPadding")
  sbPad.PaddingLeft = UDim.new(0, 9)
  sbPad.PaddingRight = UDim.new(0, 9)
  sbPad.Parent = searchBox

  local playIdBtn = Instance.new("TextButton")
  playIdBtn.Parent = searchRow
  playIdBtn.AnchorPoint = Vector2.new(1, 0)
  playIdBtn.Position = UDim2.new(1, 0, 0, 0)
  playIdBtn.Size = UDim2.new(0, 66, 1, 0)
  playIdBtn.BackgroundColor3 = THEME.Accent
  playIdBtn.BorderSizePixel = 0
  playIdBtn.AutoButtonColor = false
  playIdBtn.Font = Enum.Font.GothamBold
  playIdBtn.Text = "PLAY ID"
  playIdBtn.TextColor3 = THEME.AccentInverse
  playIdBtn.TextSize = 10
  playIdBtn.ZIndex = 10
  AddCorner(playIdBtn, 7)

  -- Row 2: Mode pills (All | Favs | Owned | Anims) — auto-wraps 4 → 2 cols
  local modeRow = Instance.new("Frame")
  modeRow.Parent = topControls
  modeRow.LayoutOrder = 2
  modeRow.BackgroundTransparency = 1
  modeRow.Size = UDim2.new(1, 0, 0, 0)
  modeRow.AutomaticSize = Enum.AutomaticSize.Y
  modeRow.ZIndex = 9

  local modeLayout = Instance.new("UIGridLayout")
  modeLayout.CellSize = UDim2.new(0.238, 0, 0, 26)
  modeLayout.CellPadding = UDim2.new(0.016, 0, 0, 6)
  modeLayout.SortOrder = Enum.SortOrder.LayoutOrder
  modeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
  modeLayout.Parent = modeRow

  local modeButtons = {}
  local modeDefs = {
    { id = "All", label = "All Emotes" },
    { id = "Favs", label = "★ Favorites" },
    { id = "Owned", label = "Owned" },
    { id = "Anims", label = "Animations" },
  }

  local function StyleModeButtons()
    for id, b in pairs(modeButtons) do
      local active = (browserState.mode == id)
      TweenService:Create(b, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundColor3 = active and THEME.Accent or THEME.Elevated,
        TextColor3 = active and THEME.AccentInverse or THEME.TextSecondary,
      }):Play()
    end
  end

  -- Row 3: Quick action strip — auto-wraps cleanly so AutoReload is NEVER clipped!
  local actionRow = Instance.new("Frame")
  actionRow.Parent = topControls
  actionRow.LayoutOrder = 3
  actionRow.BackgroundTransparency = 1
  actionRow.BorderSizePixel = 0
  actionRow.Size = UDim2.new(1, 0, 0, 0)
  actionRow.AutomaticSize = Enum.AutomaticSize.Y
  actionRow.ZIndex = 9

  local actionLayout = Instance.new("UIGridLayout")
  actionLayout.CellSize = UDim2.new(0.238, 0, 0, 24)
  actionLayout.CellPadding = UDim2.new(0.016, 0, 0, 5)
  actionLayout.SortOrder = Enum.SortOrder.LayoutOrder
  actionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
  actionLayout.Parent = actionRow

  local function BindButtonMicroAnim(btn)
    local scale = Instance.new("UIScale")
    scale.Scale = 1
    scale.Parent = btn
    btn.MouseEnter:Connect(function()
      if not animOff() and btn.Parent then
        TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.035 }):Play()
      end
    end)
    btn.MouseLeave:Connect(function()
      if btn.Parent then
        if animOff() then
          scale.Scale = 1
        else
          TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        end
      end
    end)
    btn.MouseButton1Down:Connect(function()
      if not animOff() and btn.Parent then
        TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.94 }):Play()
      end
    end)
    btn.MouseButton1Up:Connect(function()
      if not animOff() and btn.Parent then
        TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.035 }):Play()
      end
    end)
  end
  BindButtonMicroAnim(playIdBtn)

  local function MakeMiniBtn(label, order)
    local b = Instance.new("TextButton")
    b.Parent = actionRow
    b.LayoutOrder = order
    b.Size = UDim2.new(0, 64, 0, 24)
    b.AutoButtonColor = false
    b.Font = Enum.Font.GothamBold
    b.Text = label
    b.TextColor3 = THEME.TextPrimary
    b.TextSize = 10
    b.TextTruncate = Enum.TextTruncate.AtEnd
    StyleControl(b, 6)
    BindButtonMicroAnim(b)
    return b
  end

  local stopBtn = MakeMiniBtn("■ Stop", 1)
  local walkBtn = MakeMiniBtn("Walk: OFF", 2)
  local speedToggleBtn = MakeMiniBtn("Speed: OFF", 3)

  local speedInput = Instance.new("TextBox")
  speedInput.Parent = actionRow
  speedInput.LayoutOrder = 4
  speedInput.Size = UDim2.new(0, 48, 0, 24)
  speedInput.Font = Enum.Font.GothamBold
  speedInput.Text = "1"
  speedInput.PlaceholderText = "Speed 1.0"
  speedInput.PlaceholderColor3 = THEME.TextMuted
  speedInput.TextColor3 = THEME.TextPrimary
  speedInput.TextSize = 10
  speedInput.ClearTextOnFocus = false
  StyleControl(speedInput, 6)

  local randomBtn = MakeMiniBtn("Random", 5)
  local reloadBtn = MakeMiniBtn("Reload", 6)
  local wheelBtn = MakeMiniBtn("Wheel", 7)
  local autoReloadBtn = MakeMiniBtn("AutoReload: OFF", 8)

  local statusLabel = Instance.new("TextLabel")
  statusLabel.Name = "EmoteBrowserStatus"
  statusLabel.Parent = browseScroll
  statusLabel.LayoutOrder = 2
  statusLabel.BackgroundTransparency = 1
  statusLabel.Size = UDim2.new(0.95, 0, 0, 18)
  statusLabel.Font = Enum.Font.GothamMedium
  statusLabel.Text = "Loading emotes catalog..."
  statusLabel.TextColor3 = THEME.TextSecondary
  statusLabel.TextSize = 11
  statusLabel.TextXAlignment = Enum.TextXAlignment.Left
  statusLabel.ZIndex = 8
  statusLabel:SetAttribute("YanzDesc", true)

  -- Card Grid Container
  local gridFrame = Instance.new("Frame")
  gridFrame.Name = "EmoteBrowserGrid"
  gridFrame.Parent = browseScroll
  gridFrame.LayoutOrder = 3
  gridFrame.BackgroundTransparency = 1
  gridFrame.BorderSizePixel = 0
  gridFrame.Size = UDim2.new(0.95, 0, 0, 0)
  gridFrame.AutomaticSize = Enum.AutomaticSize.Y
  gridFrame.ZIndex = 8

  local gridLayout = Instance.new("UIGridLayout")
  gridLayout.CellSize = UDim2.new(0.315, 0, 0, 108)
  gridLayout.CellPadding = UDim2.new(0.025, 0, 0, 8)
  gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
  gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
  gridLayout.Parent = gridFrame

  -- Responsive auto-layout updater (runs immediately + on every window resize)
  local function ApplyResponsiveLayout()
    local w = panel.AbsoluteSize.X
    if w <= 0 then return end

    -- Compact sub-tab bar padding when window gets narrow
    local compactTabs = (w < 540)
    for _, t in pairs(subTabs) do
      if t.Button and t.Button.Parent then
        t.Button.TextSize = compactTabs and 11 or 12
        local pad = t.Button:FindFirstChildOfClass("UIPadding")
        if pad then
          local px = compactTabs and 9 or 14
          pad.PaddingLeft = UDim.new(0, px)
          pad.PaddingRight = UDim.new(0, px)
        end
      end
    end

    -- Mode pills: 4 cols wide, 2×2 narrow
    if w >= 380 then
      modeLayout.CellSize = UDim2.new(0.238, 0, 0, 26)
      modeLayout.CellPadding = UDim2.new(0.016, 0, 0, 6)
    else
      modeLayout.CellSize = UDim2.new(0.485, 0, 0, 26)
      modeLayout.CellPadding = UDim2.new(0.03, 0, 0, 6)
    end

    -- Quick action buttons: 8 cols on huge, 4 cols (2 neat rows) on normal, 2 cols on tiny
    if w >= 720 then
      actionLayout.CellSize = UDim2.new(0.116, 0, 0, 24)
      actionLayout.CellPadding = UDim2.new(0.01, 0, 0, 5)
    elseif w >= 380 then
      actionLayout.CellSize = UDim2.new(0.238, 0, 0, 24)
      actionLayout.CellPadding = UDim2.new(0.016, 0, 0, 5)
    else
      actionLayout.CellSize = UDim2.new(0.485, 0, 0, 24)
      actionLayout.CellPadding = UDim2.new(0.03, 0, 0, 5)
    end

    -- Emote cards grid: auto 4 / 3 / 2 / 1 columns based on panel width
    local innerW = w * 0.95
    if innerW >= 620 then
      gridLayout.CellSize = UDim2.new(0.235, 0, 0, 110)
      gridLayout.CellPadding = UDim2.new(0.02, 0, 0, 8)
    elseif innerW >= 370 then
      gridLayout.CellSize = UDim2.new(0.315, 0, 0, 108)
      gridLayout.CellPadding = UDim2.new(0.025, 0, 0, 8)
    elseif innerW >= 230 then
      gridLayout.CellSize = UDim2.new(0.48, 0, 0, 106)
      gridLayout.CellPadding = UDim2.new(0.04, 0, 0, 8)
    else
      gridLayout.CellSize = UDim2.new(1, 0, 0, 104)
      gridLayout.CellPadding = UDim2.new(0, 0, 0, 8)
    end
  end

  panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(ApplyResponsiveLayout)
  task.defer(ApplyResponsiveLayout)

  -- Pagination Bar
  local pageBar = Instance.new("Frame")
  pageBar.Name = "EmoteBrowserPageBar"
  pageBar.Parent = browseScroll
  pageBar.LayoutOrder = 4
  pageBar.BackgroundColor3 = THEME.Card
  pageBar.BackgroundTransparency = GetCardTransparency(false)
  pageBar.BorderSizePixel = 0
  pageBar.Size = UDim2.new(0.95, 0, 0, 36)
  pageBar.ZIndex = 8
  pageBar:SetAttribute("YanzCard", true)
  AddCorner(pageBar, 9)
  AddStroke(pageBar, THEME.Border)

  local prevBtn = Instance.new("TextButton")
  prevBtn.Parent = pageBar
  prevBtn.AnchorPoint = Vector2.new(0, 0.5)
  prevBtn.Position = UDim2.new(0, 8, 0.5, 0)
  prevBtn.Size = UDim2.new(0, 62, 0, 24)
  prevBtn.AutoButtonColor = false
  prevBtn.Font = Enum.Font.GothamBold
  prevBtn.Text = "◀ Prev"
  prevBtn.TextColor3 = THEME.TextPrimary
  prevBtn.TextSize = 10
  StyleControl(prevBtn, 6)

  local pageInfo = Instance.new("TextLabel")
  pageInfo.Parent = pageBar
  pageInfo.AnchorPoint = Vector2.new(0.5, 0.5)
  pageInfo.Position = UDim2.fromScale(0.5, 0.5)
  pageInfo.Size = UDim2.new(1, -150, 1, 0)
  pageInfo.BackgroundTransparency = 1
  pageInfo.Font = Enum.Font.GothamBold
  pageInfo.Text = "Page 1 / 1"
  pageInfo.TextColor3 = THEME.TextPrimary
  pageInfo.TextSize = 11
  pageInfo.ZIndex = 9
  pageInfo:SetAttribute("YanzTitle", true)

  local nextBtn = Instance.new("TextButton")
  nextBtn.Parent = pageBar
  nextBtn.AnchorPoint = Vector2.new(1, 0.5)
  nextBtn.Position = UDim2.new(1, -8, 0.5, 0)
  nextBtn.Size = UDim2.new(0, 62, 0, 24)
  nextBtn.AutoButtonColor = false
  nextBtn.Font = Enum.Font.GothamBold
  nextBtn.Text = "Next ▶"
  nextBtn.TextColor3 = THEME.TextPrimary
  nextBtn.TextSize = 10
  StyleControl(nextBtn, 6)

  local function SyncQuickToggles()
    local sys = EmotesIntegration.system
    if not sys then return end
    local walkOn = sys.GetWalk and sys.GetWalk() or false
    local speedOn = sys.GetSpeedEnabled and sys.GetSpeedEnabled() or false
    local speedVal = sys.GetSpeed and sys.GetSpeed() or 1
    walkBtn.Text = walkOn and "Walk: ON" or "Walk: OFF"
    walkBtn.BackgroundColor3 = walkOn and THEME.Accent or THEME.Elevated
    walkBtn.TextColor3 = walkOn and THEME.AccentInverse or THEME.TextPrimary
    speedToggleBtn.Text = speedOn and "Speed: ON" or "Speed: OFF"
    speedToggleBtn.BackgroundColor3 = speedOn and THEME.Accent or THEME.Elevated
    speedToggleBtn.TextColor3 = speedOn and THEME.AccentInverse or THEME.TextPrimary
    local autoReloadOn = sys.GetAutoReload and sys.GetAutoReload() or false
    autoReloadBtn.Text = autoReloadOn and "AutoReload: ON" or "AutoReload: OFF"
    autoReloadBtn.BackgroundColor3 = autoReloadOn and THEME.Accent or THEME.Elevated
    autoReloadBtn.TextColor3 = autoReloadOn and THEME.AccentInverse or THEME.TextPrimary
    if not speedInput:IsFocused() then
      speedInput.Text = tostring(speedVal)
    end
  end

  local function GetSourceList()
    local sys = EmotesIntegration.system
    if not sys then return {} end
    if browserState.mode == "Favs" then
      local merged = {}
      for _, e in ipairs(sys.GetFavoriteEmotes and sys.GetFavoriteEmotes() or {}) do
        table.insert(merged, { id = e.id, name = e.name, isAnim = false, raw = e })
      end
      for _, a in ipairs(sys.GetFavoriteAnimations and sys.GetFavoriteAnimations() or {}) do
        table.insert(merged, { id = a.id, name = a.name, isAnim = true, raw = a })
      end
      return merged
    elseif browserState.mode == "Owned" then
      local list = {}
      for _, e in ipairs(sys.GetOwnedEmotes and sys.GetOwnedEmotes() or {}) do
        table.insert(list, { id = e.id, name = e.name, isAnim = false, raw = e })
      end
      return list
    elseif browserState.mode == "Anims" then
      local list = {}
      for _, a in ipairs(sys.GetAnimations and sys.GetAnimations() or {}) do
        table.insert(list, { id = a.id, name = a.name, isAnim = true, raw = a })
      end
      return list
    else
      local list = {}
      for _, e in ipairs(sys.GetEmotes and sys.GetEmotes() or {}) do
        table.insert(list, { id = e.id, name = e.name, isAnim = false, raw = e })
      end
      return list
    end
  end

  local function RenderBrowserPage()
    for _, child in ipairs(gridFrame:GetChildren()) do
      if child:IsA("GuiObject") then child:Destroy() end
    end

    local sys = EmotesIntegration.system
    if not sys then
      if EmotesIntegration.loading then
        statusLabel.Text = "Loading emotes catalog..."
      elseif type(EmotesIntegration.lastError) == "string" and EmotesIntegration.lastError ~= "" then
        statusLabel.Text = "Emotes error: " .. EmotesIntegration.lastError .. " (click Reload)"
      else
        statusLabel.Text = "Waiting for Emotes module..."
      end
      pageInfo.Text = "Page 0 / 0"
      return
    end

    SyncQuickToggles()
    local source = GetSourceList()
    local q = string.lower(tostring(browserState.query or ""):gsub("^%s+", ""):gsub("%s+$", ""))
    local filtered = {}
    if q == "" then
      filtered = source
    else
      for _, item in ipairs(source) do
        local n = string.lower(tostring(item.name or ""))
        local idStr = tostring(item.id or "")
        if string.find(n, q, 1, true) or string.find(idStr, q, 1, true) then
          table.insert(filtered, item)
        end
      end
    end
    browserState.filtered = filtered

    local total = #filtered
    local totalPages = math.max(1, math.ceil(total / browserState.perPage))
    browserState.page = math.clamp(browserState.page, 1, totalPages)
    local startIdx = (browserState.page - 1) * browserState.perPage + 1
    local endIdx = math.min(total, startIdx + browserState.perPage - 1)

    if total == 0 then
      if browserState.mode == "Anims" and sys.IsLoadingAnimations and sys.IsLoadingAnimations() then
        statusLabel.Text = "Loading animations catalog..."
      elseif browserState.mode == "All" and sys.IsLoadingEmotes and sys.IsLoadingEmotes() then
        statusLabel.Text = "Loading emotes catalog..."
      else
        statusLabel.Text = (browserState.mode == "Favs") and "No favorites yet. Click ★ on any emote to save it."
          or (q ~= "" and ("No matches for \"" .. q .. "\".") or "Catalog empty — click Reload.")
      end
    else
      statusLabel.Text = string.format("Showing %d–%d of %d %s", startIdx, endIdx, total, browserState.mode == "Anims" and "animations" or "items")
    end
    pageInfo.Text = string.format("Page %d / %d", browserState.page, totalPages)

    for i = startIdx, endIdx do
      local item = filtered[i]
      if item then
        local idStr = tostring(item.id or "")
        local displayName = tostring(item.name or ("Item " .. idStr)):gsub("%s*%-%s*⭐$", "")
        local isFav = item.isAnim
          and (sys.IsFavoriteAnimation and sys.IsFavoriteAnimation(item.raw))
          or (sys.IsFavoriteEmote and sys.IsFavoriteEmote(item.id))
        local isPlaying = (browserState.playingId ~= nil and tostring(browserState.playingId) == idStr)

        local card = Instance.new("TextButton")
        card.Name = "EmoteCard_" .. idStr
        card.Parent = gridFrame
        card.LayoutOrder = i - startIdx + 1
        card.BackgroundColor3 = isPlaying and THEME.CardHover or THEME.Card
        card.BackgroundTransparency = GetCardTransparency(isPlaying)
        card.BorderSizePixel = 0
        card.AutoButtonColor = false
        card.Text = ""
        card.ClipsDescendants = true
        card.ZIndex = 9
        card:SetAttribute("YanzCard", true)
        AddCorner(card, 9)
        local cardStroke = AddStroke(card, isPlaying and THEME.Accent or THEME.Border)

        local thumbUrl = ""
        if sys.GetThumbnail then
          thumbUrl = tostring(sys.GetThumbnail(item.raw, item.isAnim) or "")
        end
        if thumbUrl == "" and tonumber(item.id) and tonumber(item.id) > 0 then
          thumbUrl = item.isAnim
            and ("rbxthumb://type=BundleThumbnail&id=" .. idStr .. "&w=150&h=150")
            or ("rbxthumb://type=Asset&id=" .. idStr .. "&w=150&h=150")
        end

        local thumb = Instance.new("ImageLabel")
        thumb.Parent = card
        thumb.BackgroundColor3 = THEME.Elevated
        thumb.BackgroundTransparency = 0.25
        thumb.BorderSizePixel = 0
        thumb.Position = UDim2.new(0, 6, 0, 6)
        thumb.Size = UDim2.new(1, -12, 0, 58)
        thumb.ScaleType = Enum.ScaleType.Fit
        thumb.Image = thumbUrl
        thumb.ZIndex = 10
        AddCorner(thumb, 7)

        local favBtn = Instance.new("TextButton")
        favBtn.Parent = card
        favBtn.AnchorPoint = Vector2.new(1, 0)
        favBtn.Position = UDim2.new(1, -8, 0, 8)
        favBtn.Size = UDim2.fromOffset(22, 22)
        favBtn.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
        favBtn.BackgroundTransparency = 0.25
        favBtn.BorderSizePixel = 0
        favBtn.Font = Enum.Font.GothamBold
        favBtn.Text = isFav and "★" or "☆"
        favBtn.TextColor3 = isFav and Color3.fromRGB(255, 205, 65) or THEME.TextSecondary
        favBtn.TextSize = 13
        favBtn.ZIndex = 12
        AddCorner(favBtn, 11)

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Parent = card
        nameLbl.BackgroundTransparency = 1
        nameLbl.Position = UDim2.new(0, 7, 0, 68)
        nameLbl.Size = UDim2.new(1, -14, 0, 18)
        nameLbl.Font = Enum.Font.GothamMedium
        nameLbl.Text = displayName
        nameLbl.TextColor3 = isPlaying and THEME.Accent or THEME.TextPrimary
        nameLbl.TextSize = 10
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
        nameLbl.ZIndex = 10
        nameLbl:SetAttribute("YanzTitle", true)

        local metaLbl = Instance.new("TextLabel")
        metaLbl.Parent = card
        metaLbl.BackgroundTransparency = 1
        metaLbl.Position = UDim2.new(0, 7, 0, 86)
        metaLbl.Size = UDim2.new(1, -14, 0, 14)
        metaLbl.Font = Enum.Font.Gotham
        metaLbl.Text = (item.isAnim and "ANIM • " or "ID ") .. idStr
        metaLbl.TextColor3 = THEME.TextMuted
        metaLbl.TextSize = 9
        metaLbl.TextXAlignment = Enum.TextXAlignment.Left
        metaLbl.TextTruncate = Enum.TextTruncate.AtEnd
        metaLbl.ZIndex = 10

        local cardScale = Instance.new("UIScale")
        cardScale.Scale = animOff() and 1 or 0.88
        cardScale.Parent = card
        if not animOff() then
          local staggerDelay = math.min((i - startIdx) * 0.018, 0.18)
          task.delay(staggerDelay, function()
            if card and card.Parent and cardScale and cardScale.Parent then
              TweenService:Create(cardScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Scale = 1
              }):Play()
            end
          end)
        end

        local favScale = Instance.new("UIScale")
        favScale.Scale = 1
        favScale.Parent = favBtn

        card.MouseEnter:Connect(function()
          if not animOff() and card.Parent and cardScale.Parent then
            TweenService:Create(cardScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.035 }):Play()
          end
          if tostring(browserState.playingId) ~= idStr then
            TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = THEME.CardHover }):Play()
            TweenService:Create(cardStroke, TWEEN_FAST, { Color = THEME.BorderBright }):Play()
          end
        end)
        card.MouseLeave:Connect(function()
          if card.Parent and cardScale.Parent then
            if animOff() then
              cardScale.Scale = 1
            else
              TweenService:Create(cardScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            end
          end
          local activeNow = tostring(browserState.playingId) == idStr
          TweenService:Create(card, TWEEN_FAST, { BackgroundColor3 = activeNow and THEME.CardHover or THEME.Card }):Play()
          TweenService:Create(cardStroke, TWEEN_FAST, { Color = activeNow and THEME.Accent or THEME.Border }):Play()
        end)
        card.MouseButton1Down:Connect(function()
          if not animOff() and card.Parent and cardScale.Parent then
            TweenService:Create(cardScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.94 }):Play()
          end
        end)

        card.MouseButton1Click:Connect(function()
          if item.isAnim then
            if sys.PlayAnimation then
              local ok, err = sys.PlayAnimation(item.raw)
              if ok then
                browserState.playingId = item.id
                ShowNotification("Applied animation: " .. displayName, "Emotes", THEME.Success, "emotes")
              else
                ShowNotification(tostring(err or ("Failed to apply animation: " .. displayName)), "Emotes", THEME.Danger, "warning")
              end
            end
          else
            if sys.PlayEmote then
              local ok, err = sys.PlayEmote(item.id, displayName)
              if ok then
                browserState.playingId = item.id
                ShowNotification("Playing: " .. displayName, "Emotes", THEME.Success, "emotes")
              else
                ShowNotification(tostring(err or "Could not play emote"), "Emotes", THEME.Danger, "warning")
              end
            end
          end
          RenderBrowserPage()
        end)

        favBtn.MouseButton1Click:Connect(function()
          if not animOff() and favScale and favScale.Parent then
            favScale.Scale = 1.32
            TweenService:Create(favScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
          end
          if item.isAnim then
            if sys.ToggleFavoriteAnimation then sys.ToggleFavoriteAnimation(item.raw) end
          else
            if sys.ToggleFavoriteEmote then sys.ToggleFavoriteEmote(item.id, displayName) end
          end
          RenderBrowserPage()
        end)
      end
    end
  end

  BindButtonMicroAnim(prevBtn)
  BindButtonMicroAnim(nextBtn)

  for idx, def in ipairs(modeDefs) do
    local mb = Instance.new("TextButton")
    mb.Parent = modeRow
    mb.LayoutOrder = idx
    mb.Size = UDim2.new(0.238, 0, 0, 26)
    mb.BackgroundColor3 = (def.id == browserState.mode) and THEME.Accent or THEME.Elevated
    mb.BorderSizePixel = 0
    mb.AutoButtonColor = false
    mb.Font = Enum.Font.GothamBold
    mb.Text = def.label
    mb.TextColor3 = (def.id == browserState.mode) and THEME.AccentInverse or THEME.TextSecondary
    mb.TextSize = 10
    mb.TextTruncate = Enum.TextTruncate.AtEnd
    mb.ZIndex = 10
    AddCorner(mb, 6)
    AddStroke(mb, THEME.Border)
    BindButtonMicroAnim(mb)
    modeButtons[def.id] = mb
    mb.MouseButton1Click:Connect(function()
      browserState.mode = def.id
      browserState.page = 1
      StyleModeButtons()
      RenderBrowserPage()
    end)
  end

  searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    browserState.query = searchBox.Text
    browserState.page = 1
    RenderBrowserPage()
  end)

  playIdBtn.MouseButton1Click:Connect(function()
    local idNum = tonumber(searchBox.Text:match("%d+"))
    local sys = EmotesIntegration.system
    if not idNum then
      ShowNotification("Enter a valid numeric Asset ID first.", "Emotes", THEME.Warning or THEME.Accent, "emotes")
      return
    end
    if sys and sys.PlayEmote then
      local ok, err = sys.PlayEmote(idNum, "Emote " .. tostring(idNum))
      if ok then
        browserState.playingId = idNum
        ShowNotification("Playing ID: " .. tostring(idNum), "Emotes", THEME.Success, "emotes")
        RenderBrowserPage()
      else
        ShowNotification(tostring(err or "Could not play ID"), "Emotes", THEME.Danger, "warning")
      end
    end
  end)

  stopBtn.MouseButton1Click:Connect(function()
    local sys = EmotesIntegration.system
    if sys and sys.StopEmote then sys.StopEmote() end
    browserState.playingId = nil
    RenderBrowserPage()
  end)

  walkBtn.MouseButton1Click:Connect(function()
    local sys = EmotesIntegration.system
    if sys and sys.SetWalk and sys.GetWalk then
      sys.SetWalk(not sys.GetWalk())
      SyncQuickToggles()
    end
  end)

  speedToggleBtn.MouseButton1Click:Connect(function()
    local sys = EmotesIntegration.system
    if sys and sys.SetSpeedEnabled and sys.GetSpeedEnabled then
      sys.SetSpeedEnabled(not sys.GetSpeedEnabled())
      SyncQuickToggles()
    end
  end)

  speedInput.FocusLost:Connect(function()
    local sys = EmotesIntegration.system
    local val = tonumber(speedInput.Text)
    if val and val > 0 and sys and sys.SetSpeed then
      sys.SetSpeed(val)
      if sys.SetSpeedEnabled and not sys.GetSpeedEnabled() then
        sys.SetSpeedEnabled(true)
      end
    end
    SyncQuickToggles()
  end)

  randomBtn.MouseButton1Click:Connect(function()
    local sys = EmotesIntegration.system
    if sys and sys.PlayRandom then
      local ok = sys.PlayRandom()
      if ok then
        browserState.playingId = sys.State and sys.State.lastPlayedEmoteId or nil
        ShowNotification("Playing random emote!", "Emotes", THEME.Success, "emotes")
        RenderBrowserPage()
      end
    end
  end)

  reloadBtn.MouseButton1Click:Connect(function()
    local sys = EmotesIntegration.system
    if sys and sys.ReloadCatalog then
      statusLabel.Text = "Reloading emotes catalog..."
      sys.ReloadCatalog()
    elseif EmotesIntegration.Load and not EmotesIntegration.loading then
      statusLabel.Text = "Retrying Emotes module download..."
      EmotesIntegration.Load()
    end
  end)

  wheelBtn.MouseButton1Click:Connect(function()
    local sys = EmotesIntegration.system
    if sys and sys.ToggleWheelOverlay then
      sys.ToggleWheelOverlay()
    end
  end)

  autoReloadBtn.MouseButton1Click:Connect(function()
    local sys = EmotesIntegration.system
    if sys and sys.ToggleAutoReload then
      sys.ToggleAutoReload()
      SyncQuickToggles()
    elseif sys and sys.SetAutoReload and sys.GetAutoReload then
      local nextVal = not sys.GetAutoReload()
      sys.SetAutoReload(nextVal)
      SyncQuickToggles()
      ShowNotification("Auto Reload Animation " .. (nextVal and "ON" or "OFF"), "Emotes", nextVal and THEME.Success or THEME.TextSecondary, "emotes")
    end
  end)

  prevBtn.MouseButton1Click:Connect(function()
    if browserState.page > 1 then
      browserState.page = browserState.page - 1
      RenderBrowserPage()
    end
  end)

  nextBtn.MouseButton1Click:Connect(function()
    local totalPages = math.max(1, math.ceil(#browserState.filtered / browserState.perPage))
    if browserState.page < totalPages then
      browserState.page = browserState.page + 1
      RenderBrowserPage()
    end
  end)

  EmotesIntegration.RefreshBrowser = function()
    ApplyResponsiveLayout()
    StyleModeButtons()
    RenderBrowserPage()
  end
  EmotesIntegration.SetBrowserQuery = function(q)
    if searchBox.Text ~= tostring(q or "") then
      searchBox.Text = tostring(q or "")
    end
  end

  Adapter.CreateTab = CreateSubTab
  Adapter.AddToggle = function(...) return Widgets.AddToggle(...) end
  Adapter.AddDropdown = function(...) return Widgets.AddDropdown(...) end
  Adapter.AddColorPicker = function(...) return Widgets.AddColorPicker(...) end
  Adapter.AddButton = function(...) return Widgets.AddButton(...) end
  Adapter.AddInput = function(...) return Widgets.AddInput(...) end
  Adapter.AddTextArea = function(...) return Widgets.AddTextArea(...) end
  Adapter.AddSection = function(...) return Widgets.AddSection(...) end
  Adapter.AddIconButton = function(...) return Widgets.AddIconButton(...) end
  Adapter.AddFolder = function(...) return Widgets.AddFolder(...) end
  Adapter.AddItem = function(...) return Widgets.AddItem(...) end
  Adapter.AddInputWithColor = function(...) return Widgets.AddInputWithColor(...) end
  Adapter.AddAssetColor = function(...) return Widgets.AddAssetColor(...) end

  EmotesIntegration.adapter = Adapter
  return Adapter
end

function EmotesIntegration.SetVisible(visible)
  local show = visible == true
  if EmotesIntegration.panel then
    EmotesIntegration.panel.Visible = show
  end
  if EmotesIntegration.overlayHost then
    EmotesIntegration.overlayHost.Visible = show
  end
  if show and EmotesIntegration.RefreshBrowser then
    task.defer(EmotesIntegration.RefreshBrowser)
  end
  if not show and EmotesIntegration.overlayHost then
    local list = EmotesIntegration.overlayHost:FindFirstChild("EmotesDropdownList")
    if list then list:Destroy() end
  end
end

function EmotesIntegration.SetFilter(query)
  local panel = EmotesIntegration.panel
  if not panel then return end
  local q = string.lower(tostring(query or ""))
  if EmotesIntegration.activeSubTab == "Browse" and EmotesIntegration.SetBrowserQuery then
    EmotesIntegration.SetBrowserQuery(query)
    return
  end
  for _, obj in ipairs(panel:GetDescendants()) do
    if obj:IsA("Frame") and obj:GetAttribute("SearchText") then
      local text = tostring(obj:GetAttribute("SearchText"))
      obj.Visible = (q == "" or string.find(text, q, 1, true) ~= nil)
    end
  end
end

function EmotesIntegration.RefreshTheme()
  local panel = EmotesIntegration.panel
  if not panel then return end
  local alpha = GetCardTransparency(false)
  for _, obj in ipairs(panel:GetDescendants()) do
    if obj:GetAttribute("YanzCard") then
      obj.BackgroundColor3 = THEME.Card
      obj.BackgroundTransparency = alpha
    elseif obj:GetAttribute("YanzTitle") then
      obj.TextColor3 = THEME.TextPrimary
    elseif obj:GetAttribute("YanzDesc") then
      obj.TextColor3 = THEME.TextSecondary
    elseif obj:GetAttribute("YanzControl") then
      if not obj:GetAttribute("YanzColorOverride") then
        obj.BackgroundColor3 = THEME.Elevated
      end
      local stroke = obj:FindFirstChildOfClass("UIStroke")
      if stroke then stroke.Color = THEME.Border end
    end
  end
  for _, t in pairs(EmotesIntegration.subTabs or {}) do
    t.Scroll.ScrollBarImageColor3 = THEME.BorderBright
    t.Indicator.BackgroundColor3 = THEME.Accent
    local stroke = t.Button:FindFirstChildOfClass("UIStroke")
    if stroke then stroke.Color = THEME.Border end
  end
  if EmotesIntegration.RefreshBrowser then
    EmotesIntegration.RefreshBrowser()
  end
end

function EmotesIntegration.Load()
  if EmotesIntegration.loading then
    return false
  end
  if EmotesIntegration.loaded and EmotesIntegration.system then
    if EmotesIntegration.RefreshBrowser then EmotesIntegration.RefreshBrowser() end
    return true
  end
  if _G.YanzHubEmotesActive and not EmotesIntegration.system then
    ShowNotification("Emotes system is already running.", "Emotes", THEME.TextSecondary, "emotes")
    return true
  end

  EmotesIntegration.lastError = nil
  EmotesIntegration.loading = true
  local adapter = EmotesIntegration.BuildAdapter()
  EmotesIntegration.SetVisible(true)
  local bridge = {
    SettingsLib = adapter,
    IsActive = function() return _G.YanzHubEmotesActive == true end,
    GetSystem = function() return EmotesIntegration.system end,
    OnCatalogUpdated = function()
      if EmotesIntegration.RefreshBrowser then
        task.defer(EmotesIntegration.RefreshBrowser)
      end
    end,
    Notify = function(content, title)
      ShowNotification(tostring(content or ""), tostring(title or "Emotes"), THEME.Accent, "emotes")
    end,
  }
  _G.YanzHubEmotesBridge = bridge
  if type(getgenv) == "function" then
    pcall(function() getgenv().YanzHubEmotesBridge = bridge end)
  end

  task.spawn(function()
    local source = Assets.FetchAsync(EMOTES_SYSTEM_URL)
    if (type(source) ~= "string" or source == "") and Assets.FetchAsync then
      task.wait(0.2)
      source = Assets.FetchAsync(EMOTES_SYSTEM_URL)
    end
    if type(source) ~= "string" or source == "" then
      EmotesIntegration.loading = false
      EmotesIntegration.lastError = "Download failed (HTTP/CDN unavailable)"
      if EmotesIntegration.RefreshBrowser then task.defer(EmotesIntegration.RefreshBrowser) end
      ShowNotification("Could not download the Emotes system module.", "Emotes", THEME.Danger, "warning")
      return
    end

    local loadOk, chunk, parseErr = pcall(loadstring, source, "@YanzHubEmotesSystem")
    if not loadOk or not chunk then
      EmotesIntegration.loading = false
      EmotesIntegration.lastError = "Parse error: " .. tostring(parseErr or chunk)
      if EmotesIntegration.RefreshBrowser then task.defer(EmotesIntegration.RefreshBrowser) end
      ShowNotification("Emotes system failed to parse: " .. tostring(parseErr or chunk), "Emotes", THEME.Danger, "warning")
      return
    end

    local ok, system = pcall(chunk)
    EmotesIntegration.loading = false
    if not ok or type(system) ~= "table" then
      EmotesIntegration.lastError = tostring(system or "Initialization returned nil")
      warn("[YanzHub Emotes] " .. EmotesIntegration.lastError)
      if EmotesIntegration.RefreshBrowser then task.defer(EmotesIntegration.RefreshBrowser) end
      ShowNotification(EmotesIntegration.lastError, "Emotes failed to start", THEME.Danger, "warning")
      return
    end

    EmotesIntegration.lastError = nil
    _G.YanzHubEmotesActive = true
    _G.EmotesGUIRunning = true
    EmotesIntegration.system = system
    EmotesIntegration.loaded = true
    if EmotesIntegration.RefreshBrowser then
      task.defer(EmotesIntegration.RefreshBrowser)
    end
    ShowNotification("Emotes browser ready inside YanzHub!", "Emotes", THEME.Success, "emotes")
  end)
  return true
end

 return EmotesIntegration
end
