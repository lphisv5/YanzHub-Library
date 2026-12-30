return function(deps)
 deps = deps or {}
 local TweenService = deps.TweenService or game:GetService("TweenService")
 local HttpService = deps.HttpService or game:GetService("HttpService")
 local THEME = deps.THEME
 local UI = deps.UI
 local UIState = deps.UIState
 local Assets = deps.Assets
 local GetCardTransparency = deps.GetCardTransparency
 local GetIconEngine = deps.GetIconEngine
 local ShowNotification = deps.Notify or function() end
 local CloseSearchOverlay = deps.CloseSearchOverlay
 local SetSidebarSelection = deps.SetSidebarSelection
 local EmotesIntegration = deps.EmotesIntegration
 local GetContentBounds = deps.GetContentBounds
 local Anim = deps.Anim
 local TWEEN_FAST = deps.TWEEN_FAST
 local TWEEN_SMOOTH = deps.TWEEN_SMOOTH

UI.GamesPanel = Instance.new("Frame")
UI.GamesPanel.Name = "GamesPanel"
UI.GamesPanel.Parent = UI.MainFrame
UI.GamesPanel.BackgroundTransparency = 1
UI.GamesPanel.BorderSizePixel = 0
local openPos, openSize = GetContentBounds()
UI.GamesPanel.Position = UDim2.new(1, 16, openPos.Y.Scale, openPos.Y.Offset)
UI.GamesPanel.Size = openSize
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

UI.RefreshIcon = GetIconEngine().Create("refresh", UI.RefreshBtn, 14, THEME.TextSecondary, 18)
UI.RefreshIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.RefreshIcon.Position = UDim2.new(0.5, 0, 0.5, 0)

UI.RefreshBtn.MouseEnter:Connect(function()
  TweenService:Create(UI.RefreshBtn, TWEEN_FAST, {
    BackgroundColor3 = THEME.CardHover,
    BackgroundTransparency = GetCardTransparency(true)
  }):Play()
  TweenService:Create(UI.RefreshStroke, TWEEN_FAST, {Color = THEME.BorderBright}):Play()
  GetIconEngine().SetColor(UI.RefreshIcon, THEME.Accent, true)
end)
UI.RefreshBtn.MouseLeave:Connect(function()
  TweenService:Create(UI.RefreshBtn, TWEEN_FAST, {
    BackgroundColor3 = THEME.Card,
    BackgroundTransparency = GetCardTransparency(false)
  }):Play()
  TweenService:Create(UI.RefreshStroke, TWEEN_FAST, {Color = THEME.Border}):Play()
  GetIconEngine().SetColor(UI.RefreshIcon, THEME.TextSecondary, true)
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

      local fallbackGamepad = GetIconEngine().Create("games", iconWrap, 20, THEME.TextMuted, 19)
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
  if not UIState.animationsDisabled then
    TweenService:Create(UI.RefreshIcon, TWEEN_SMOOTH, {Rotation = UI.RefreshIcon.Rotation + 360}):Play()
  end
  LoadGamesFromAPI(true)
  ShowNotification("Refreshing supported games list...", "Directory")
end)

local function ToggleGamesPanel(forceState)
  local nextState = (forceState ~= nil) and forceState or (not UIState.isGamesPanelOpen)
  if nextState == UIState.isGamesPanelOpen then return end
  UIState.isGamesPanelOpen = nextState

  if UIState.isSearchOpen and CloseSearchOverlay then
    CloseSearchOverlay(false)
  end

  if UIState.isGamesPanelOpen then
    UI.PageHeaderBlock.Visible = false
    UI.PageScroll.Visible = false
    if EmotesIntegration.SetVisible then
      EmotesIntegration.SetVisible(false)
    end
    UI.GamesPanel.Visible = true
    SetSidebarSelection("Supported Games")
    LoadGamesFromAPI(false)
    local openPos, openSize = GetContentBounds()
    UI.GamesPanel.Size = openSize
    Anim(UI.GamesPanel, TWEEN_SMOOTH, { Position = openPos })
  else
    UI.PageHeaderBlock.Visible = true
    UI.PageScroll.Visible = (UIState.activePage ~= "Emotes")
    if UIState.activePage == "Emotes" and EmotesIntegration.SetVisible then
      EmotesIntegration.SetVisible(true)
    end
    local openPos = GetContentBounds()
    Anim(UI.GamesPanel, TWEEN_SMOOTH, {
      Position = UDim2.new(1, 16, openPos.Y.Scale, openPos.Y.Offset)
    }, function()
      if not UIState.isGamesPanelOpen then
        UI.GamesPanel.Visible = false
      end
    end)
  end
end

 return {
  RenderGameCards = RenderGameCards,
  LoadGamesFromAPI = LoadGamesFromAPI,
  Toggle = ToggleGamesPanel,
  IsLoaded = function() return apiLoaded end,
 }
end
