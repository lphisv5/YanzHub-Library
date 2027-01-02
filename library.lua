-- Yanz Hub - (v9.0 - Delta & PC Optimized)
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RawTweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalPlayer = Players.LocalPlayer

local BASE_RAW_URL = "https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/"
local BUILD_TAG = "20270102e"
local function ModUrl(fileName)
 return BASE_RAW_URL .. fileName .. "?v=" .. BUILD_TAG
end

local UIState = {
 themeName = "Dark",
 themeCategory = "Color Themes",
 transparentBg = false,
 notificationsDisabled = false,
 animationsDisabled = false,
 tabsPosition = "Left",
 tabsWidth = 212,
 expandedTabsWidth = 212,
 isSidebarCollapsed = false,
 capturingWindowKey = false,
 keybindLabel = nil,
 windowToggleKey = Enum.KeyCode.RightShift,
 floatingPillPosition = "Top Center",
 notificationPosition = "Bottom Right",
 isGuiVisible = true,
 isSearchOpen = false,
 activePage = "Races",
 currentSidebarTarget = "Races",
 isGamesPanelOpen = false,
 hidePlayerProfile = false,
 isMaximized = false,
 targetScale = 1.0,
 savedSize = nil,
 savedPos = nil,
 introDone = false,
 removeFog = false,
 fullBright = false,
 fpsBoost = false,
 blackScreen = false,
}

local TweenService = setmetatable({}, { __index = RawTweenService })
function TweenService:Create(instance, tweenInfo, goal)
 if not UIState.animationsDisabled then
 return RawTweenService:Create(instance, tweenInfo, goal)
 end
 local completedCallbacks, played, canceled = {}, false, false
 local proxy = { Instance = instance, TweenInfo = tweenInfo, PlaybackState = Enum.PlaybackState.Begin }
 proxy.Completed = {
 Connect = function(_, fn)
 if type(fn) == "function" then
  if played and not canceled then
  task.defer(function() if not canceled then fn(Enum.PlaybackState.Completed) end end)
  elseif not canceled then
  table.insert(completedCallbacks, fn)
  end
 end
 return {
  Connected = true,
  Disconnect = function(conn)
  conn.Connected = false
  for idx = #completedCallbacks, 1, -1 do
   if completedCallbacks[idx] == fn then table.remove(completedCallbacks, idx) end
  end
  end,
 }
 end,
 Once = function(sig, fn) return sig:Connect(fn) end,
 Wait = function() return Enum.PlaybackState.Completed end,
 }
 function proxy:Play()
 if canceled then return end
 played = true
 proxy.PlaybackState = Enum.PlaybackState.Completed
 if instance and type(goal) == "table" then
 for prop, val in pairs(goal) do
  pcall(function() instance[prop] = val end)
 end
 end
 if #completedCallbacks > 0 then
 local list = completedCallbacks
 completedCallbacks = {}
 for _, fn in ipairs(list) do
  task.defer(function() if not canceled then fn(Enum.PlaybackState.Completed) end end)
 end
 end
 end
 function proxy:Cancel() canceled = true; proxy.PlaybackState = Enum.PlaybackState.Cancelled; table.clear(completedCallbacks) end
 function proxy:Pause() proxy.PlaybackState = Enum.PlaybackState.Paused end
 return proxy
end

local function MkCorner(p, r)
 local c = Instance.new("UICorner")
 c.CornerRadius = UDim.new(0, r or 6)
 c.Parent = p
 return c
end
local function MkStroke(p, col, th, tr)
 local s = Instance.new("UIStroke")
 s.Color = col; s.Thickness = th or 1; s.Transparency = tr or 0
 s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = p
 return s
end

local function Anim(obj, info, props, onDone)
 if not obj or type(props) ~= "table" then return nil end
 if UIState.animationsDisabled then
  for k, v in pairs(props) do
   if v ~= nil then
    pcall(function() obj[k] = v end)
   end
  end
  if type(onDone) == "function" then task.defer(onDone) end
  return nil
 end
 local ok, tw = pcall(RawTweenService.Create, RawTweenService, obj, info, props)
 if not ok or not tw then
  for k, v in pairs(props) do
   if v ~= nil then
    pcall(function() obj[k] = v end)
   end
  end
  if type(onDone) == "function" then task.defer(onDone) end
  return nil
 end
 if type(onDone) == "function" then
  tw.Completed:Connect(function() onDone() end)
 end
 tw:Play()
 return tw
end

local function GetViewportSize()
 local cam = workspace.CurrentCamera
 if cam then
  return cam.ViewportSize
 end
 return Vector2.new(1280, 720)
end

-- [ PERSISTENT CONNECTION CLEANUP ]
local executionEnv = _G
pcall(function()
 if typeof(getgenv) == "function" then
  executionEnv = getgenv()
 end
end)

local persistentConnections = {}
local unloadCallbacks = {}
do
 local UNLOAD_KEY = "__YanzHubUIUnloadCallbacks"
 local prevUnloads = executionEnv[UNLOAD_KEY]
 if type(prevUnloads) == "table" then
  for _, fn in ipairs(prevUnloads) do
   if type(fn) == "function" then
    pcall(fn)
   end
  end
 end
 executionEnv[UNLOAD_KEY] = unloadCallbacks

 local CONNECTION_KEY = "__YanzHubUIConnections"
 local previousConnections = executionEnv[CONNECTION_KEY]
 if type(previousConnections) == "table" then
  for _, connection in ipairs(previousConnections) do
   pcall(function()
    connection:Disconnect()
   end)
  end
 end
 executionEnv[CONNECTION_KEY] = persistentConnections
end

local function TrackConnection(connection)
 table.insert(persistentConnections, connection)
 return connection
end

-- [ MAIN SCREEN GUI (DELTA / MOBILE) ]
local YanzHubUI = Instance.new("ScreenGui")
YanzHubUI.Name = "YanzHubUI"
YanzHubUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
YanzHubUI.ResetOnSpawn = false
YanzHubUI.IgnoreGuiInset = true

do
 local function destroyOldIn(container)
  if not container then return end
  pcall(function()
   local old = container:FindFirstChild("YanzHubUI")
   if old then old:Destroy() end
  end)
 end

 local hui = nil
 pcall(function()
  if type(gethui) == "function" then
   hui = gethui()
  end
 end)
 local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")

 destroyOldIn(CoreGui)
 destroyOldIn(hui)
 destroyOldIn(playerGui)

 local mounted = pcall(function()
  YanzHubUI.Parent = CoreGui
 end)
 if not mounted and hui then
  mounted = pcall(function()
   YanzHubUI.Parent = hui
  end)
 end
 if not mounted then
  pcall(function()
   YanzHubUI.Parent = playerGui or (LocalPlayer and LocalPlayer:WaitForChild("PlayerGui", 5))
  end)
 end
end

local SaveSettings
local RegisteredTabs = {}
local EmotesIntegration = {}

local Assets = (function()
 local API_GAMES_URL = "https://yanzhub.pages.dev/api/games"
 local HUB_LOGO_GIST_URL = "https://gist.githubusercontent.com/lphisv5/1570b5fded15f350fc3be812b129e138/raw/4ff16c23833da189d79b1f0fbe93a7251094f4f2/gistfile1.txt"
 local HUB_LOGO_FALLBACK_ASSET = "rbxassetid://129869506503221"

 local getcustomasset = getcustomasset or syn_getcustomasset or (ezAsset and ezAsset.getcustomasset) or (getsynasset and getsynasset)
 local makefolder = makefolder or make_folder
 local isfolder = isfolder or is_folder
 local isfile = isfile or is_file

 local function ResolveExecutorFunction(primary, legacy, primaryName, legacyName)
  if type(primary) == "function" then
   return primary
  end
  if type(legacy) == "function" then
   return legacy
  end

  local environments = {executionEnv, _G}
  for _, environment in ipairs(environments) do
   if type(environment) == "table" then
    local candidate = environment[primaryName]
    if type(candidate) == "function" then
     return candidate
    end
    candidate = environment[legacyName]
    if type(candidate) == "function" then
     return candidate
    end
   end
  end
  return nil
 end

 local writefile = ResolveExecutorFunction(writefile, write_file, "writefile", "write_file")
 local readfile = ResolveExecutorFunction(readfile, read_file, "readfile", "read_file")
 local SETTINGS_FILE = "YanzHub_Settings.json"
 local SETTINGS_CACHE_KEY = "__YanzHubSettingsCache"

 if makefolder and isfolder then
  pcall(function()
   if not isfolder("yanzhub_icons") then
    makefolder("yanzhub_icons")
   end
  end)
 end

 local function FetchAsync(url)
  local success, response = pcall(function()
   if game and typeof(game.HttpGet) == "function" then
    return game:HttpGet(url)
   elseif typeof(request) == "function" then
    local req = request({Url = url, Method = "GET"})
    return req.Body
   elseif typeof(http_request) == "function" then
    local req = http_request({Url = url, Method = "GET"})
    return req.Body
   elseif syn and typeof(syn.request) == "function" then
    local req = syn.request({Url = url, Method = "GET"})
    return req.Body
   end
   error("No HTTP request function available.")
  end)

  if success and response then
   return response
  end
  return nil
 end

 local productInfoCache = {}
 local universeIdCache = {}

 local function LoadGameIconToLabel(imageLabel, fallbackIcon, placeId, iconUrl)
  imageLabel.Image = ""
  imageLabel.ImageTransparency = 1
  if fallbackIcon then
   fallbackIcon.Visible = true
  end

  if not placeId or placeId == 0 then
   return
  end

  local function applyLoadedImage(assetId)
   if not imageLabel or not imageLabel.Parent then
    return
   end
   imageLabel.Image = assetId
   imageLabel.ImageTransparency = 0
   if fallbackIcon then
    fallbackIcon.Visible = false
   end
  end

  task.spawn(function()
   if not productInfoCache[placeId] then
    local ok, info = pcall(function()
     return MarketplaceService:GetProductInfo(placeId)
    end)
    if ok and info and info.IconImageAssetId and info.IconImageAssetId > 0 then
     productInfoCache[placeId] = "rbxassetid://" .. tostring(info.IconImageAssetId)
    end
   end

   if productInfoCache[placeId] then
    applyLoadedImage(productInfoCache[placeId])
    return
   end

   local filename = "yanzhub_icons/" .. tostring(placeId) .. ".png"
   if isfile and isfile(filename) and getcustomasset then
    local ok, asset = pcall(function()
     return getcustomasset(filename)
    end)
    if ok and asset then
     applyLoadedImage(asset)
     return
    end
   end

   if not universeIdCache[placeId] then
    local raw = FetchAsync("https://games.roblox.com/v1/games/multiget-place-details?placeIds=" .. tostring(placeId))
    if raw then
     local ok, parsed = pcall(function()
      return HttpService:JSONDecode(raw)
     end)
     if ok and parsed and parsed[1] and parsed[1].universeId then
      universeIdCache[placeId] = parsed[1].universeId
     end
    end
   end

   if universeIdCache[placeId] then
    applyLoadedImage("rbxthumb://type=GameIcon&id=" .. tostring(universeIdCache[placeId]) .. "&w=150&h=150")
    return
   end

   if writefile and getcustomasset then
    local cdnUrl = nil
    if iconUrl and iconUrl:find("http") then
     local rawThumb = FetchAsync(iconUrl)
     if rawThumb then
      local ok, parsed = pcall(function()
       return HttpService:JSONDecode(rawThumb)
      end)
      if ok and parsed and parsed.data and parsed.data[1] and parsed.data[1].imageUrl then
       cdnUrl = parsed.data[1].imageUrl
      end
     end
    end

    if not cdnUrl then
     cdnUrl = "https://assetgame.roblox.com/Game/Tools/ThumbnailAsset.ashx?aid=" .. tostring(placeId) .. "&fmt=png&wd=150&ht=150"
    end

    local imgData = FetchAsync(cdnUrl)
    if imgData and #imgData > 100 then
     pcall(function()
      writefile(filename, imgData)
      applyLoadedImage(getcustomasset(filename))
     end)
    end
   end
  end)
 end

 -- [ CUSTOM HUB LOGO ENGINE) ]
 local hubLogoCache = {}
 local hubLogoTargets = {}

 local function DecodeBase64(data)
  if type(data) ~= "string" or data == "" then
   return nil
  end

  local okNative, nativeDecoded = pcall(function()
   if crypt and type(crypt.base64decode) == "function" then
    return crypt.base64decode(data)
   elseif syn and syn.crypt and syn.crypt.base64 and type(syn.crypt.base64.decode) == "function" then
    return syn.crypt.base64.decode(data)
   elseif type(base64_decode) == "function" then
    return base64_decode(data)
   elseif type(base64decode) == "function" then
    return base64decode(data)
   end
   return nil
  end)
  if okNative and type(nativeDecoded) == "string" and #nativeDecoded > 0 then
   return nativeDecoded
  end

  local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local lookup = {}
  for i = 1, #alphabet do
   lookup[string.byte(alphabet, i)] = i - 1
  end

  local cleaned = string.gsub(data, "[^%w%+/=]", "")
  local out = {}
  local outIdx = 1
  local len = #cleaned
  local i = 1

  while i <= len do
   local b1 = lookup[string.byte(cleaned, i)] or 0
   local b2 = lookup[string.byte(cleaned, i + 1)] or 0
   local c3 = string.byte(cleaned, i + 2)
   local c4 = string.byte(cleaned, i + 3)
   local b3 = lookup[c3] or 0
   local b4 = lookup[c4] or 0

   local n = b1 * 262144 + b2 * 4096 + b3 * 64 + b4
   local byte1 = math.floor(n / 65536) % 256
   local byte2 = math.floor(n / 256) % 256
   local byte3 = n % 256

   if c3 == 61 then -- '='
    out[outIdx] = string.char(byte1)
    outIdx = outIdx + 1
   elseif c4 == 61 then -- '='
    out[outIdx] = string.char(byte1, byte2)
    outIdx = outIdx + 1
   else
    out[outIdx] = string.char(byte1, byte2, byte3)
    outIdx = outIdx + 1
   end

   i = i + 4
  end

  return table.concat(out)
 end

 local function DetectImageExtension(bytes)
  if type(bytes) ~= "string" or #bytes < 4 then
   return nil
  end
  local b1, b2, b3, b4 = string.byte(bytes, 1, 4)
  if b1 == 137 and b2 == 80 and b3 == 78 and b4 == 71 then
   return "png"
  elseif b1 == 255 and b2 == 216 and b3 == 255 then
   return "jpg"
  elseif b1 == 71 and b2 == 73 and b3 == 70 and b4 == 56 then
   return "gif"
  elseif b1 == 82 and b2 == 73 and b3 == 70 and b4 == 70 then
   return "webp"
  end
  return nil
 end

 local function SaveBytesToCustomAsset(bytes, cacheName)
  if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then
   return nil
  end
  local ext = DetectImageExtension(bytes) or "png"
  local filePath = "yanzhub_icons/" .. cacheName .. "." .. ext
  local writeOk = pcall(writefile, filePath, bytes)
  if not writeOk then
   return nil
  end
  local assetOk, asset = pcall(getcustomasset, filePath)
  if assetOk and type(asset) == "string" and asset ~= "" then
   return asset
  end
  return nil
 end

 local function ResolveLogoSource(source)
  if type(source) ~= "string" or source == "" then
   return HUB_LOGO_FALLBACK_ASSET
  end

  local trimmed = string.gsub(source, "^%s*(.-)%s*$", "%1")
  if hubLogoCache[trimmed] then
   return hubLogoCache[trimmed]
  end

  if string.match(trimmed, "^rbxassetid://%d+") or string.match(trimmed, "^rbxthumb://") then
   hubLogoCache[trimmed] = trimmed
   return trimmed
  end

  if string.match(trimmed, "^%d+$") then
   local asset = "rbxassetid://" .. trimmed
   hubLogoCache[trimmed] = asset
   return asset
  end

  if string.match(trimmed, "^https?://") then
   local raw = FetchAsync(trimmed)
   if type(raw) == "string" and #raw > 0 then
    if DetectImageExtension(raw) then
     local asset = SaveBytesToCustomAsset(raw, "hub_logo_custom")
     if asset then
      hubLogoCache[trimmed] = asset
      return asset
     end
    end

    local body = string.gsub(raw, "^%s*(.-)%s*$", "%1")

    local rbxAsset = string.match(body, "(rbxassetid://%d+)") or string.match(body, "(rbxthumb://%S+)")
    if rbxAsset then
     hubLogoCache[trimmed] = rbxAsset
     return rbxAsset
    end

    if string.match(body, "^%d+$") then
     local asset = "rbxassetid://" .. body
     hubLogoCache[trimmed] = asset
     return asset
    end

    local nestedUrl = string.match(body, "^(https?://%S+)$")
    if nestedUrl and nestedUrl ~= trimmed then
     local imgBytes = FetchAsync(nestedUrl)
     if type(imgBytes) == "string" and #imgBytes > 64 then
      local asset = SaveBytesToCustomAsset(imgBytes, "hub_logo_custom")
      if asset then
       hubLogoCache[trimmed] = asset
       return asset
      end
     end
    end

    local b64Payload = string.match(body, "^data:image/[%w%+%-]+;base64,(.+)$") or body
    b64Payload = string.gsub(b64Payload, "%s+", "")
    if #b64Payload > 64 then
     local decoded = DecodeBase64(b64Payload)
     if type(decoded) == "string" and DetectImageExtension(decoded) then
      local asset = SaveBytesToCustomAsset(decoded, "hub_logo_custom")
      if asset then
       hubLogoCache[trimmed] = asset
       return asset
      end
     end
    end
   end
  end

  return HUB_LOGO_FALLBACK_ASSET
 end

 local function ApplyHubLogo(imageLabel, sourceUrlOrAsset)
  if not imageLabel then return end
  imageLabel.Image = HUB_LOGO_FALLBACK_ASSET
  imageLabel.ImageTransparency = 0

  local src = sourceUrlOrAsset or HUB_LOGO_GIST_URL
  if hubLogoCache[src] then
   imageLabel.Image = hubLogoCache[src]
   return
  end

  task.spawn(function()
   local resolved = ResolveLogoSource(src)
   if imageLabel and imageLabel.Parent and type(resolved) == "string" and resolved ~= "" then
    imageLabel.Image = resolved
   end
  end)
 end

 local function SetAllHubLogos(sourceUrlOrAsset)
  for _, imgLabel in ipairs(hubLogoTargets) do
   if imgLabel and imgLabel.Parent then
    ApplyHubLogo(imgLabel, sourceUrlOrAsset)
   end
  end
 end

 return {
  CompileModule = function(url, tag)
   local source = FetchAsync(url)
   if type(source) ~= "string" or source == "" then
    task.wait(0.15)
    source = FetchAsync(url)
   end
   if type(source) ~= "string" or source == "" then
    warn("[YanzHub] Failed to download module (" .. tostring(tag or url) .. ")")
    return nil
   end
   local pok, chunk, parseErr = pcall(loadstring, source, tag or "@YanzHubMod")
   if not pok or type(chunk) ~= "function" then
    warn("[YanzHub] Failed to parse module (" .. tostring(tag or url) .. "): " .. tostring(parseErr or chunk))
    return nil
   end
   local rok, res = pcall(chunk)
   if rok then return res end
   warn("[YanzHub] Failed to run module (" .. tostring(tag or url) .. "): " .. tostring(res))
   return nil
  end,
  API_GAMES_URL = API_GAMES_URL,
  HUB_LOGO_GIST_URL = HUB_LOGO_GIST_URL,
  HUB_LOGO_FALLBACK_ASSET = HUB_LOGO_FALLBACK_ASSET,
  SETTINGS_FILE = SETTINGS_FILE,
  SETTINGS_CACHE_KEY = SETTINGS_CACHE_KEY,
  writefile = writefile,
  readfile = readfile,
  FetchAsync = FetchAsync,
  LoadGameIconToLabel = LoadGameIconToLabel,
  ApplyHubLogo = ApplyHubLogo,
  SetAllHubLogos = SetAllHubLogos,
  RegisterHubLogo = function(imgLabel)
   table.insert(hubLogoTargets, imgLabel)
   ApplyHubLogo(imgLabel, HUB_LOGO_GIST_URL)
  end,
 }
end)()

-- [ PARALLEL CORE MODULE PRELOADER & LAYOUT ]
local CFG = {
 RADIUS = 12, SIDEBAR_W = 212, COLLAPSED_W = 64, HORIZ_H = 44, HEADER_H = 54,
 DEF_W = 780, DEF_H = 540, MIN_W = 560, MIN_H = 380,
}
CFG.DEF_SIZE = UDim2.new(0, CFG.DEF_W, 0, CFG.DEF_H)

local preloadedSources = {}
do
 local specs = {
  { key = "themes", url = ModUrl("themes.lua"), tag = "@YanzHubThemes" },
  { key = "settings", url = ModUrl("settings.lua"), tag = "@YanzHubSettings" },
  { key = "icons", url = ModUrl("icons.lua"), tag = "@YanzHubIcons" },
  { key = "controls", url = ModUrl("controls.lua"), tag = "@YanzHubControls" },
  { key = "defaultTabs", url = ModUrl("default-tabs.lua"), tag = "@YanzHubDefaultTabs" },
 }
 local pending = #specs
 for _, spec in ipairs(specs) do
 task.spawn(function()
 preloadedSources[spec.key] = Assets.CompileModule(spec.url, spec.tag)
 pending = pending - 1
 end)
 end
 while pending > 0 do
 task.wait()
 end
end

local FALLBACK_THEMES = {
 Dark = {
 Void = Color3.fromRGB(9, 10, 10),
 TopBar = Color3.fromRGB(11, 12, 12),
 Sidebar = Color3.fromRGB(13, 14, 14),
 Canvas = Color3.fromRGB(13, 14, 14),
 Card = Color3.fromRGB(19, 20, 20),
 CardHover = Color3.fromRGB(27, 28, 29),
 Elevated = Color3.fromRGB(32, 33, 33),
 Border = Color3.fromRGB(38, 39, 41),
 BorderBright = Color3.fromRGB(74, 76, 80),
 TextPrimary = Color3.fromRGB(236, 236, 238),
 TextSecondary = Color3.fromRGB(148, 150, 156),
 TextMuted = Color3.fromRGB(94, 96, 102),
 Accent = Color3.fromRGB(236, 236, 238),
 AccentInverse = Color3.fromRGB(13, 14, 14),
 ActiveTab = Color3.fromRGB(26, 27, 28),
 Success = Color3.fromRGB(74, 222, 128),
 Warning = Color3.fromRGB(251, 191, 36),
 Danger = Color3.fromRGB(248, 113, 113),
 DangerSurface = Color3.fromRGB(44, 18, 22),
 SpecularAlpha = 0.84,
 IsLight = false,
 Category = "Dark Themes",
 Swatches = { Color3.fromRGB(13, 14, 14), Color3.fromRGB(19, 20, 20), Color3.fromRGB(13, 14, 14), Color3.fromRGB(236, 236, 238) },
 },
}
local ThemeBundle = preloadedSources.themes
local THEMES = (type(ThemeBundle) == "table" and type(ThemeBundle.Themes or ThemeBundle.THEMES) == "table") and (ThemeBundle.Themes or ThemeBundle.THEMES) or FALLBACK_THEMES
local THEME_ORDER = (type(ThemeBundle) == "table" and type(ThemeBundle.Order or ThemeBundle.THEME_ORDER) == "table") and (ThemeBundle.Order or ThemeBundle.THEME_ORDER) or { "Dark" }
local THEME_ALIASES = {}
do
 local rawAliases = (type(ThemeBundle) == "table" and type(ThemeBundle.Aliases or ThemeBundle.THEME_ALIASES) == "table") and (ThemeBundle.Aliases or ThemeBundle.THEME_ALIASES) or {}
 for k, v in pairs(rawAliases) do
  THEME_ALIASES[k] = v
  if type(k) == "string" then THEME_ALIASES[string.lower(k)] = v end
 end
end
local customThemesStore = {}

local function ResolveThemeName(name)
 if type(name) ~= "string" then return nil end
 if THEMES[name] then return name end
 local lower = string.lower(name)
 local aliased = THEME_ALIASES[name] or THEME_ALIASES[lower]
 if aliased and THEMES[aliased] then return aliased end
 for k in pairs(THEMES) do
 if string.lower(k) == lower then return k end
 end
 return nil
end

local function BuildCustomThemePalette(bgCol, surfCol, accCol, txtCol)
 local extBuilder = type(ThemeBundle) == "table" and (ThemeBundle.BuildCustomTheme or ThemeBundle.BuildCustomThemePalette)
 if type(extBuilder) == "function" then
 return extBuilder(bgCol, surfCol, accCol, txtCol)
 end
 local lum = 0.299 * bgCol.R + 0.587 * bgCol.G + 0.114 * bgCol.B
 local accLum = 0.299 * accCol.R + 0.587 * accCol.G + 0.114 * accCol.B
 local isLight = lum > 0.55
 return {
 Void = bgCol:Lerp(isLight and Color3.new(1,1,1) or Color3.new(0,0,0), 0.18),
 TopBar = bgCol:Lerp(surfCol, 0.25),
 Sidebar = bgCol:Lerp(surfCol, 0.4),
 Canvas = bgCol,
 Card = surfCol,
 CardHover = surfCol:Lerp(txtCol, 0.08),
 Elevated = surfCol:Lerp(txtCol, 0.14),
 Border = surfCol:Lerp(txtCol, isLight and 0.18 or 0.16),
 BorderBright = surfCol:Lerp(txtCol, isLight and 0.34 or 0.32),
 TextPrimary = txtCol,
 TextSecondary = txtCol:Lerp(bgCol, 0.34),
 TextMuted = txtCol:Lerp(bgCol, 0.55),
 Accent = accCol,
 AccentInverse = accLum > 0.58 and Color3.fromRGB(16, 17, 20) or Color3.fromRGB(255, 255, 255),
 ActiveTab = surfCol:Lerp(bgCol, 0.25),
 Success = Color3.fromRGB(82, 204, 134),
 Warning = Color3.fromRGB(251, 191, 36),
 Danger = Color3.fromRGB(224, 92, 102),
 DangerSurface = isLight and Color3.fromRGB(252, 232, 234) or Color3.fromRGB(48, 22, 26),
 SpecularAlpha = isLight and 0.80 or 0.72,
 IsLight = isLight,
 IsCustom = true,
 Category = "Custom Themes",
 Swatches = { bgCol, surfCol, accCol, txtCol },
 }
end

local THEME = {}
local function EnsureThemeIntegrity(pal)
 local fb = FALLBACK_THEMES.Dark
 for k, defVal in pairs(fb) do
  local v = (type(pal) == "table") and pal[k] or nil
  if typeof(fb[k]) == "Color3" then
   THEME[k] = (typeof(v) == "Color3") and v or defVal
  elseif v ~= nil then
   THEME[k] = v
  else
   THEME[k] = defVal
  end
 end
 if type(pal) == "table" then
  for k, v in pairs(pal) do
   if fb[k] == nil and v ~= nil then THEME[k] = v end
  end
 end
end
EnsureThemeIntegrity(THEMES.Dark or FALLBACK_THEMES.Dark)

local SettingsModule = type(preloadedSources.settings) == "table" and preloadedSources.settings or nil
local function FallbackResolveKeyCodeByName(keyName)
 if type(keyName) ~= "string" or keyName == "" or keyName == "None" then return nil end
 local ok, ke = pcall(function() return Enum.KeyCode[keyName] end)
 return (ok and typeof(ke) == "EnumItem" and ke.EnumType == Enum.KeyCode and ke ~= Enum.KeyCode.Unknown) and ke or nil
end
local function FallbackColor3ToHex(col)
 if typeof(col) ~= "Color3" then return "#FFFFFF" end
 return string.format("#%02X%02X%02X", math.clamp(math.floor(col.R * 255 + 0.5), 0, 255), math.clamp(math.floor(col.G * 255 + 0.5), 0, 255), math.clamp(math.floor(col.B * 255 + 0.5), 0, 255))
end
local function FallbackHexToColor3(hex)
 if typeof(hex) == "Color3" then return hex end
 if type(hex) ~= "string" then return nil end
 local c = string.gsub(hex, "^#", "")
 if #c == 6 and string.match(c, "^%x%x%x%x%x%x$") then
 return Color3.fromRGB(tonumber(c:sub(1, 2), 16), tonumber(c:sub(3, 4), 16), tonumber(c:sub(5, 6), 16))
 end
 return nil
end
local ResolveKeyCodeByName = (SettingsModule and SettingsModule.ResolveKeyCodeByName) or FallbackResolveKeyCodeByName
local Color3ToHex = (SettingsModule and SettingsModule.Color3ToHex) or FallbackColor3ToHex
local HexToColor3 = (SettingsModule and SettingsModule.HexToColor3) or FallbackHexToColor3

local loadedSettings = { Version = 8, Toggles = {}, Dropdowns = {}, Sliders = {}, Inputs = {}, Keybinds = {}, Colors = {}, UI = {} }
local hasSavedToggleProfile = false
if SettingsModule and type(SettingsModule.Load) == "function" then
 local loaded, hasProfile = SettingsModule.Load({
 HttpService = HttpService,
 executionEnv = executionEnv,
 readfile = Assets.readfile,
 settingsFile = Assets.SETTINGS_FILE,
 cacheKey = Assets.SETTINGS_CACHE_KEY,
 ResolveThemeName = ResolveThemeName,
 OnCustomTheme = function(cName, serialized, bg, surf, acc, txt)
 customThemesStore[cName] = serialized
 THEMES[cName] = BuildCustomThemePalette(bg, surf, acc, txt)
 end,
 })
 if type(loaded) == "table" then
 loadedSettings = loaded
 hasSavedToggleProfile = (hasProfile == true)
 end
else
 warn("[YanzHub] Could not load settings.lua; using in-memory defaults.")
end

UIState.animationsDisabled = (type(loadedSettings.UI) == "table" and loadedSettings.UI.DisableAnimations == true)

local function GetCardTransparency(isHovered)
 if not UIState.transparentBg then return 0 end
 return isHovered and 0.14 or 0.28
end

local TW = {
 FAST = TweenInfo.new(0.16, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
 SMOOTH = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
 SPRING = TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
 TOGGLE = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
 FLUID = TweenInfo.new(0.34, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
}

-- [ CORNER-SAFE SURFACE HELPER (DYNAMIC 4-CORNER SWITCHING) ]
local function CreateCornerSafeSurface(parent, color, radius, roundedCorners, zIndex)
 local surface = Instance.new("Frame")
 surface.Name = "CornerSafeBg"
 surface.Parent = parent
 surface.BackgroundColor3 = color
 surface.BackgroundTransparency = 0
 surface.BorderSizePixel = 0
 surface.Size = UDim2.new(1, 0, 1, 0)
 surface.Active = false
 surface.Selectable = false
 surface.ZIndex = zIndex

 local corner = Instance.new("UICorner")
 corner.CornerRadius = UDim.new(0, radius)
 corner.Parent = surface

 local patchSize = radius + 1
 local function addPatch(name, anchor, pos, visible)
 local patch = Instance.new("Frame")
 patch.Name = name
 patch.Parent = surface
 patch.BackgroundColor3 = color
 patch.BackgroundTransparency = 0
 patch.BorderSizePixel = 0
 patch.AnchorPoint = anchor
 patch.Position = pos
 patch.Size = UDim2.new(0, patchSize, 0, patchSize)
 patch.Visible = visible
 patch.Active = false
 patch.Selectable = false
 patch.ZIndex = zIndex
 end

 addPatch("SquareTL", Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), not roundedCorners.TL)
 addPatch("SquareTR", Vector2.new(1, 0), UDim2.new(1, 0, 0, 0), not roundedCorners.TR)
 addPatch("SquareBL", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), not roundedCorners.BL)
 addPatch("SquareBR", Vector2.new(1, 1), UDim2.new(1, 0, 1, 0), not roundedCorners.BR)
 return surface
end

local function SetCornerSafeCorners(surface, corners)
 if not surface then return end
 for tag, name in pairs({ TL = "SquareTL", TR = "SquareTR", BL = "SquareBL", BR = "SquareBR" }) do
 local p = surface:FindFirstChild(name)
 if p then p.Visible = not (corners[tag] == true) end
 end
end

local function UpdateCornerSafeSurface(surface, newColor, animated, newTransparency)
 if not surface then return end
 local props = { BackgroundColor3 = newColor }
 if newTransparency ~= nil then props.BackgroundTransparency = newTransparency end
 if animated then
 Anim(surface, TW.SMOOTH, props)
 for _, child in ipairs(surface:GetChildren()) do
 if child:IsA("Frame") then Anim(child, TW.SMOOTH, props) end
 end
 else
 surface.BackgroundColor3 = newColor
 if newTransparency ~= nil then surface.BackgroundTransparency = newTransparency end
 for _, child in ipairs(surface:GetChildren()) do
 if child:IsA("Frame") then
  child.BackgroundColor3 = newColor
  if newTransparency ~= nil then child.BackgroundTransparency = newTransparency end
 end
 end
 end
end

-- [ VECTOR ICON ENGINE (loaded from icons.lua with safe fallback) ]
local IconEngine = (type(preloadedSources.icons) == "function") and preloadedSources.icons({
 TweenService = TweenService,
 THEME = THEME,
 TWEEN_FAST = TW.FAST,
}) or nil

if not IconEngine then
 IconEngine = {
 Create = function(iconName, parent, size, col, z)
 local f = Instance.new("Frame")
 f.Size = UDim2.new(0, size or 16, 0, size or 16)
 f.BackgroundTransparency = 1
 f.ZIndex = z or 5
 f.Parent = parent
 local d = Instance.new("Frame")
 d.AnchorPoint = Vector2.new(0.5, 0.5)
 d.Position = UDim2.new(0.5, 0, 0.5, 0)
 d.Size = UDim2.new(0.45, 0, 0.45, 0)
 d.BackgroundColor3 = col or THEME.TextPrimary
 d.BorderSizePixel = 0
 d.ZIndex = z or 5
 d.Parent = f
 d:SetAttribute("IconTintFill", true)
 local c = Instance.new("UICorner")
 c.CornerRadius = UDim.new(1, 0)
 c.Parent = d
 return f
 end,
 SetColor = function(h, col, animated)
 if not h then return end
 for _, d in ipairs(h:GetDescendants()) do
  if d:IsA("Frame") and d:GetAttribute("IconTintFill") then
  if animated then Anim(d, TW.FAST, { BackgroundColor3 = col }) else d.BackgroundColor3 = col end
  elseif d:IsA("UIStroke") and d:GetAttribute("IconTintStroke") then
  if animated then Anim(d, TW.FAST, { Color = col }) else d.Color = col end
  end
 end
 end,
 GetNames = function() return { "spark" } end,
 }
end

-- [ REFINED TOAST NOTIFICATION SYSTEM + SILENT BELL SHAKE VFX ]
local ShowNotification
local SetNotificationsDisabled
local SetNotificationPosition
do
 local ToastContainer = Instance.new("Frame")
 ToastContainer.Name = "ToastContainer"
 ToastContainer.Parent = YanzHubUI
 ToastContainer.BackgroundTransparency = 1
 ToastContainer.AnchorPoint = Vector2.new(1, 1)
 ToastContainer.Position = UDim2.new(1, -18, 1, -18)
 ToastContainer.Size = UDim2.new(0, 304, 0, 260)
 ToastContainer.ZIndex = 120

 local ToastLayout = Instance.new("UIListLayout")
 ToastLayout.Parent = ToastContainer
 ToastLayout.SortOrder = Enum.SortOrder.LayoutOrder
 ToastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
 ToastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
 ToastLayout.Padding = UDim.new(0, 8)

 local NOTIF_LAYOUTS = {
  ["Top Left"] = { ax = 0, ay = 0, px = 0, ox = 18, py = 0, top = true, va = Enum.VerticalAlignment.Top, ha = Enum.HorizontalAlignment.Left },
  ["Top Right"] = { ax = 1, ay = 0, px = 1, ox = -18, py = 0, top = true, va = Enum.VerticalAlignment.Top, ha = Enum.HorizontalAlignment.Right },
  ["Top Center"] = { ax = 0.5, ay = 0, px = 0.5, ox = 0, py = 0, top = true, va = Enum.VerticalAlignment.Top, ha = Enum.HorizontalAlignment.Center },
  ["Bottom Center"] = { ax = 0.5, ay = 1, px = 0.5, ox = 0, py = 1, oy = -18, va = Enum.VerticalAlignment.Bottom, ha = Enum.HorizontalAlignment.Center },
  ["Bottom Left"] = { ax = 0, ay = 1, px = 0, ox = 18, py = 1, oy = -18, va = Enum.VerticalAlignment.Bottom, ha = Enum.HorizontalAlignment.Left },
  ["Bottom Right"] = { ax = 1, ay = 1, px = 1, ox = -18, py = 1, oy = -18, va = Enum.VerticalAlignment.Bottom, ha = Enum.HorizontalAlignment.Right },
 }
 local function ApplyNotificationLayout()
  local cfg = NOTIF_LAYOUTS[UIState.notificationPosition] or NOTIF_LAYOUTS["Bottom Right"]
  local oy = cfg.oy or 18
  if cfg.top then
   local topInset = 0
   pcall(function() local i = GuiService:GetGuiInset(); if typeof(i) == "Vector2" then topInset = i.Y end end)
   oy = math.max(topInset + 10, 18)
  end
  ToastContainer.AnchorPoint = Vector2.new(cfg.ax, cfg.ay)
  ToastContainer.Position = UDim2.new(cfg.px, cfg.ox, cfg.py, oy)
  ToastLayout.VerticalAlignment = cfg.va
  ToastLayout.HorizontalAlignment = cfg.ha
 end
 ApplyNotificationLayout()

 local toastOrderCounter = 0

 local function ClearAllToasts()
 for _, child in ipairs(ToastContainer:GetChildren()) do
 if child:IsA("Frame") then child:Destroy() end
 end
 end

 local function PlayBellVFX(badge, iconFrame, accentCol)
 if UIState.animationsDisabled or not iconFrame or not iconFrame.Parent then return end
 task.spawn(function()
 for w = 1, 2 do
  task.delay((w - 1) * 0.14, function()
  if not badge or not badge.Parent then return end
  local ring = Instance.new("Frame")
  ring.Parent = badge
  ring.BackgroundTransparency = 1
  ring.AnchorPoint = Vector2.new(0.5, 0.5)
  ring.Position = UDim2.new(0.5, 0, 0.5, 0)
  ring.Size = UDim2.new(0, 14, 0, 14)
  ring.ZIndex = badge.ZIndex - 1
  local rc = Instance.new("UICorner")
  rc.CornerRadius = UDim.new(1, 0)
  rc.Parent = ring
  local rs = Instance.new("UIStroke")
  rs.Color = accentCol
  rs.Thickness = 1.4
  rs.Transparency = 0.25
  rs.Parent = ring
  local tw1 = RawTweenService:Create(ring, TweenInfo.new(0.46, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = UDim2.new(0, 38, 0, 38) })
  local tw2 = RawTweenService:Create(rs, TweenInfo.new(0.46, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 })
  tw1:Play(); tw2:Play()
  tw1.Completed:Connect(function() if ring.Parent then ring:Destroy() end end)
  end)
 end

 local swings = { { 18, 0.08 }, { -16, 0.10 }, { 12, 0.10 }, { -7, 0.10 }, { 3.5, 0.09 }, { 0, 0.08 } }
 for _, step in ipairs(swings) do
  if not iconFrame or not iconFrame.Parent or UIState.animationsDisabled then break end
  local tw = RawTweenService:Create(iconFrame, TweenInfo.new(step[2], Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Rotation = step[1] })
  tw:Play()
  tw.Completed:Wait()
 end
 if iconFrame and iconFrame.Parent then iconFrame.Rotation = 0 end
 end)
 end

 ShowNotification = function(message, titleText, accentColor, iconName)
 if UIState.notificationsDisabled then return end
 toastOrderCounter = toastOrderCounter + 1
 local accCol = (typeof(accentColor) == "Color3") and accentColor or (HexToColor3 and HexToColor3(accentColor)) or (typeof(THEME.Accent) == "Color3" and THEME.Accent) or Color3.fromRGB(0, 175, 255)

 local toast = Instance.new("Frame")
 toast.Name = "Toast_" .. toastOrderCounter
 toast.LayoutOrder = toastOrderCounter
 toast.Parent = ToastContainer
 toast.BackgroundColor3 = THEME.Sidebar
 toast.BackgroundTransparency = 1
 toast.Size = UDim2.new(1, 0, 0, 58)
 toast.ClipsDescendants = true
 toast.ZIndex = 121

 local tScale = Instance.new("UIScale")
 tScale.Scale = UIState.animationsDisabled and 1 or 0.94
 tScale.Parent = toast

 local corner = Instance.new("UICorner")
 corner.CornerRadius = UDim.new(0, 11)
 corner.Parent = toast

 local stroke = Instance.new("UIStroke")
 stroke.Color = THEME.BorderBright
 stroke.Thickness = 1
 stroke.Transparency = 1
 stroke.Parent = toast

 local badge = Instance.new("Frame")
 badge.Parent = toast
 badge.BackgroundColor3 = THEME.CardHover
 badge.BackgroundTransparency = UIState.transparentBg and 0.25 or 0.08
 badge.AnchorPoint = Vector2.new(0, 0.5)
 badge.Position = UDim2.new(0, 12, 0.5, -1)
 badge.Size = UDim2.new(0, 32, 0, 32)
 badge.ClipsDescendants = false
 badge.ZIndex = 123
 local bc = Instance.new("UICorner")
 bc.CornerRadius = UDim.new(0, 8)
 bc.Parent = badge

 local icon = IconEngine.Create(iconName or "bell", badge, 15, accCol, 124)
 icon.AnchorPoint = Vector2.new(0.5, 0.16)
 icon.Position = UDim2.new(0.5, 0, 0.34, 0)

 local dot = Instance.new("Frame")
 dot.Parent = toast
 dot.BackgroundColor3 = accCol
 dot.BorderSizePixel = 0
 dot.Position = UDim2.new(0, 54, 0, 15)
 dot.Size = UDim2.new(0, 5, 0, 5)
 dot.ZIndex = 122
 local dc = Instance.new("UICorner")
 dc.CornerRadius = UDim.new(1, 0)
 dc.Parent = dot

 local heading = Instance.new("TextLabel")
 heading.Parent = toast
 heading.BackgroundTransparency = 1
 heading.Position = UDim2.new(0, 64, 0, 10)
 heading.Size = UDim2.new(1, -76, 0, 15)
 heading.Font = Enum.Font.GothamBold
 heading.Text = titleText or "YANZ HUB"
 heading.TextColor3 = THEME.TextPrimary
 heading.TextSize = 12
 heading.TextXAlignment = Enum.TextXAlignment.Left
 heading.TextTruncate = Enum.TextTruncate.AtEnd
 heading.TextTransparency = 1
 heading.ZIndex = 122

 local body = Instance.new("TextLabel")
 body.Parent = toast
 body.BackgroundTransparency = 1
 body.Position = UDim2.new(0, 54, 0, 27)
 body.Size = UDim2.new(1, -66, 0, 20)
 body.Font = Enum.Font.Gotham
 body.Text = message or "Done."
 body.TextColor3 = THEME.TextSecondary
 body.TextSize = 11
 body.TextXAlignment = Enum.TextXAlignment.Left
 body.TextTruncate = Enum.TextTruncate.AtEnd
 body.TextTransparency = 1
 body.ZIndex = 122

 local progress = Instance.new("Frame")
 progress.Parent = toast
 progress.BackgroundColor3 = accCol
 progress.BackgroundTransparency = 0.55
 progress.BorderSizePixel = 0
 progress.Position = UDim2.new(0, 12, 1, -3)
 progress.Size = UDim2.new(1, -24, 0, 1.5)
 progress.ZIndex = 122
 local pc = Instance.new("UICorner")
 pc.CornerRadius = UDim.new(1, 0)
 pc.Parent = progress

 local targetBgAlpha = UIState.transparentBg and 0.16 or 0.03
 if UIState.animationsDisabled then
 toast.BackgroundTransparency = targetBgAlpha
 stroke.Transparency = 0.36
 heading.TextTransparency = 0
 body.TextTransparency = 0
 progress.Visible = false
 else
 Anim(tScale, TW.SPRING, { Scale = 1 })
 Anim(toast, TW.SMOOTH, { BackgroundTransparency = targetBgAlpha })
 Anim(stroke, TW.SMOOTH, { Transparency = 0.36 })
 Anim(heading, TW.SMOOTH, { TextTransparency = 0 })
 Anim(body, TW.SMOOTH, { TextTransparency = 0 })
 RawTweenService:Create(progress, TweenInfo.new(3.0, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 1.5) }):Play()
 PlayBellVFX(badge, icon, accCol)
 end

 task.delay(3.0, function()
 if not toast or not toast.Parent then return end
 if UIState.animationsDisabled then toast:Destroy(); return end
 Anim(tScale, TW.FAST, { Scale = 0.94 })
 Anim(stroke, TW.FAST, { Transparency = 1 })
 Anim(heading, TW.FAST, { TextTransparency = 1 })
 Anim(body, TW.FAST, { TextTransparency = 1 })
 Anim(toast, TW.SMOOTH, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) }, function()
  if toast and toast.Parent then toast:Destroy() end
 end)
 end)
 end

 SetNotificationsDisabled = function(disabled, silent)
 UIState.notificationsDisabled = (disabled == true)
 if UIState.notificationsDisabled then
 ToastContainer.Visible = false
 ClearAllToasts()
 else
 ToastContainer.Visible = true
 if not silent then ShowNotification("GUI notifications enabled.", "Settings", THEME.Success, "bell") end
 end
 if not silent and SaveSettings then SaveSettings() end
 end

 SetNotificationPosition = function(posName, silent)
  UIState.notificationPosition = NOTIF_LAYOUTS[posName] and posName or "Bottom Right"
  ApplyNotificationLayout()
  if not silent then
   ShowNotification("Notification position set to " .. UIState.notificationPosition .. ".", "Settings", THEME.Success, "bell")
   if SaveSettings then SaveSettings() end
  end
 end
end

local function SetAnimationsDisabled(disabled, silent)
 UIState.animationsDisabled = (disabled == true)
 if not silent then
 ShowNotification(
 UIState.animationsDisabled and "All GUI animations disabled." or "GUI animations enabled.",
 "Settings",
 UIState.animationsDisabled and THEME.TextSecondary or THEME.Success
 )
 if SaveSettings then SaveSettings() end
 end
end

-- [ LAZY GRAPHIC ENGINE LOADER ]
local GraphicEngine = nil
local function EnsureGraphic()
 if GraphicEngine then return GraphicEngine end
 local factory = Assets.CompileModule(ModUrl("graphic.lua"), "@YanzHubGraphic")
 if type(factory) == "function" then
  local ok, mod = pcall(factory, {
   Lighting = Lighting,
   RunService = RunService,
   THEME = THEME,
   YanzHubUI = YanzHubUI,
   TrackConnection = TrackConnection,
   Notify = ShowNotification,
   SaveSettings = function() if SaveSettings then SaveSettings() end end,
   OnStateChange = function(rf, fb, fps, bs)
    UIState.removeFog = rf
    UIState.fullBright = fb
    UIState.fpsBoost = fps
    UIState.blackScreen = bs
   end,
  })
  if ok and mod then
   GraphicEngine = mod
  elseif not ok then
   warn("[YANZ Loader] graphic init error: " .. tostring(mod))
  end
 end
 return GraphicEngine
end
local function SetRemoveFogEnabled(e, s) if not e and not GraphicEngine then UIState.removeFog = false; return end; local g = EnsureGraphic(); if g then g.SetRemoveFogEnabled(e, s) end end
local function SetFullBrightEnabled(e, s) if not e and not GraphicEngine then UIState.fullBright = false; return end; local g = EnsureGraphic(); if g then g.SetFullBrightEnabled(e, s) end end
local function SetFpsBoostEnabled(e, s) if not e and not GraphicEngine then UIState.fpsBoost = false; return end; local g = EnsureGraphic(); if g then g.SetFpsBoostEnabled(e, s) end end
local function SetBlackScreenEnabled(e, s) if not e and not GraphicEngine then UIState.blackScreen = false; return end; local g = EnsureGraphic(); if g then g.SetBlackScreenEnabled(e, s) end end
local function CleanupGraphicSystems() if GraphicEngine and GraphicEngine.Cleanup then GraphicEngine.Cleanup() end end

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
-- [ EMOTES SYSTEM (YANZHUB NATIVE INTEGRATION) ]
-- The core 7yd7 emotes system is loaded from this repository as a module.
-- No standalone 7yd7 GUI (Settings.lua / Notify.lua / ToggleSettings / DiscordButton /
-- NotificationSystem) is fetched or created; everything runs inside YanzHub.

local PERMANENT_SYSTEM_TABS = { Settings = true, Emotes = true }

local TabModules = {}

if type(preloadedSources.defaultTabs) == "function" then
 preloadedSources.defaultTabs(TabModules, THEME)
end
-- [ TAB 7: SETTINGS (loaded from settings.lua) ]
function TabModules.Settings(ctx)
 if SettingsModule and type(SettingsModule.BuildTab) == "function" then
 return SettingsModule.BuildTab(ctx)
 end
 return {
 Name = "Settings",
 Icon = "gear",
 Group = "System",
 Order = 12,
 Items = {
 { section = "Interface" },
 { title = "Transparent Background", toggle = true, onToggle = function(e) ctx.SetTransparentBackground(e) end },
 { title = "Disable Notifications", toggle = true, onToggle = function(e) ctx.SetNotificationsDisabled(e) end },
 { title = "Disable GUI animations", toggle = true, onToggle = function(e) ctx.SetAnimationsDisabled(e) end },
 {
  title = "Tabs Position",
  selectedValue = ctx.GetTabsPosition(),
  selectedLabel = ctx.GetTabsPosition(),
  dropdown = {
  { label = "Left", value = "Left" },
  { label = "Right", value = "Right" },
  { label = "Top", value = "Top" },
  { label = "Bottom", value = "Bottom" },
  },
  onSelect = function(v) ctx.SetTabsPosition(v) end,
 },
 {
  title = "Adjust Tabs Width",
  slider = true, min = 64, max = 260, increment = 1, suffix = "px",
  value = ctx.GetTabsWidth(), save = false,
  onChange = function(v) ctx.SetTabsWidth(v) end,
 },
 { section = "THEME" },
 { title = "Theme", description = "Overall colour scheme applied to the entire application", themeGrid = true },
 },
 }
end

-- [ TAB 8: EMOTES (PERMANENT SYSTEM TAB) ]
function TabModules.Emotes(ctx)
 return {
  Name = "Emotes",
  Icon = "emotes",
  Group = "System",
  Order = 13,
  Items = {
   {
    section = "Emotes System",
   },
   {
    title = "Emotes Wheel & Settings",
    description = "Integrated wheel, favorites, animations, themes, HUD editor and backups",
    buttonLabel = "Open",
    onClick = function()
     EmotesIntegration.SetVisible(true)
     EmotesIntegration.Load()
    end,
   },
  },
 }
end

local TAB_ORDER = {
 "General",
 "Raids",
 "Hogyoku",
 "Races",
 "Visuals",
 "Character",
 "Settings",
 "Emotes",
}

local DockEnum = {
 PILL = { ["Top Left"] = true, ["Top Center"] = true, ["Top Right"] = true, ["Bottom Left"] = true, ["Bottom Center"] = true, ["Bottom Right"] = true },
 GIFT = { ["Top Left"] = true, ["Top Right"] = true, ["Bottom Left"] = true, ["Bottom Right"] = true },
 TABS = { Left = true, Right = true, Top = true, Bottom = true },
 CENTERS = { Left = Vector2.new(0.08, 0.50), Right = Vector2.new(0.92, 0.50), Top = Vector2.new(0.50, 0.14), Bottom = Vector2.new(0.50, 0.92) },
}

local function ResolveFloatingPillPosition(p) return (type(p) == "string" and DockEnum.PILL[p]) and p or "Top Center" end
local function ResolveGiftBoxPosition(p) return (type(p) == "string" and DockEnum.GIFT[p]) and p or "Bottom Right" end
local function ResolveTabsPosition(p) return (type(p) == "string" and DockEnum.TABS[p]) and p or "Left" end
local function ResolveTabsWidth(w) return math.clamp(math.floor((tonumber(w) or 212) + 0.5), 64, 260) end

local initialGiftBoxCount, initialGiftBoxPosition = 3, "Bottom Right"
do
 local p = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}
 UIState.floatingPillPosition = ResolveFloatingPillPosition(p.FloatingPillPosition)
 SetNotificationPosition(p.NotificationPosition, true)
 initialGiftBoxCount = math.clamp(math.floor((tonumber(p.GiftBoxCount) or 3) + 0.5), 1, 3)
 initialGiftBoxPosition = ResolveGiftBoxPosition(p.GiftBoxPosition)
 UIState.tabsPosition = ResolveTabsPosition(p.TabsPosition)
 UIState.tabsWidth = ResolveTabsWidth(p.TabsWidth)
 UIState.isSidebarCollapsed = (p.SidebarCollapsed == true) or (UIState.tabsWidth <= 72)
 UIState.expandedTabsWidth = (UIState.tabsWidth > 72) and UIState.tabsWidth or 212
 if UIState.isSidebarCollapsed then UIState.tabsWidth = CFG.COLLAPSED_W end
end

local UI = {}
UIState.savedSize = CFG.DEF_SIZE
UIState.savedPos = UDim2.new(0.5, 0, 0.5, 0)
local UpdateResponsiveTopBar

UI.MainFrame = Instance.new("Frame")
UI.MainFrame.Name = "MainFrame"
UI.MainFrame.Parent = YanzHubUI
UI.MainFrame.BackgroundColor3 = THEME.Sidebar
UI.MainFrame.BackgroundTransparency = 0
UI.MainFrame.BorderSizePixel = 0
UI.MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
UI.MainFrame.Position = UIState.savedPos
UI.MainFrame.Size = CFG.DEF_SIZE
UI.MainFrame.ClipsDescendants = true
UI.MainFrame.Visible = false
UI.MainFrame.ZIndex = 1

do
 local MainCorner = Instance.new("UICorner")
 MainCorner.CornerRadius = UDim.new(0, CFG.RADIUS)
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
UI.TopSpecular.Position = UDim2.new(0, CFG.RADIUS + 18, 0, 0)
UI.TopSpecular.Size = UDim2.new(1, -(CFG.RADIUS + 18) * 2, 0, 1)
UI.TopSpecular.ZIndex = 25
do
 local g = Instance.new("UIGradient")
 g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
 g.Parent = UI.TopSpecular
end

UI.UIScale = Instance.new("UIScale")
UI.UIScale.Parent = UI.MainFrame

local function UpdateAutoScaler()
 if UIState.isMaximized then
 UI.UIScale.Scale = 1
 if UpdateResponsiveTopBar then UpdateResponsiveTopBar() end
 return
 end
 local vp = GetViewportSize()
 local avW, avH = math.max(vp.X - 28, 1), math.max(vp.Y - 36, 1)
 local rW = math.max(UIState.savedSize.X.Offset, CFG.MIN_W)
 local rH = math.max(UIState.savedSize.Y.Offset, CFG.MIN_H)
 UIState.targetScale = math.clamp(math.min(avW / rW, avH / rH), 0.38, 1)
 UI.UIScale.Scale = UIState.targetScale
 if UpdateResponsiveTopBar then UpdateResponsiveTopBar() end
end

do
 local camConn = nil
 local function bindCam(cam)
 if camConn then pcall(function() camConn:Disconnect() end); camConn = nil end
 if cam then camConn = TrackConnection(cam:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateAutoScaler)) end
 UpdateAutoScaler()
 end
 bindCam(workspace.CurrentCamera)
 TrackConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() bindCam(workspace.CurrentCamera) end))
end
UpdateAutoScaler()

-- [ FLOATING MINIMIZED PILL BUTTON ]
UI.FloatingPill = Instance.new("TextButton")
UI.FloatingPill.Name = "FloatingPill"
UI.FloatingPill.Parent = YanzHubUI
UI.FloatingPill.BackgroundColor3 = THEME.Void
UI.FloatingPill.AnchorPoint = Vector2.new(0.5, 0)
UI.FloatingPill.Position = UDim2.new(0.5, 0, 0, 16)
UI.FloatingPill.Size = UDim2.new(0, 126, 0, 36)
UI.FloatingPill.Text = ""
UI.FloatingPill.AutoButtonColor = false
UI.FloatingPill.Visible = false
UI.FloatingPill.ZIndex = 100

UI.PillScale = Instance.new("UIScale")
UI.PillScale.Scale = 1
UI.PillScale.Parent = UI.FloatingPill
do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = UI.FloatingPill end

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
do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = UI.PillIcon end
Assets.RegisterHubLogo(UI.PillIcon)

UI.PillText = Instance.new("TextLabel")
UI.PillText.Parent = UI.FloatingPill
UI.PillText.BackgroundTransparency = 1
UI.PillText.Position = UDim2.new(0, 36, 0, 0)
UI.PillText.Size = UDim2.new(1, -46, 1, 0)
UI.PillText.Font = Enum.Font.GothamBlack
UI.PillText.Text = "YANZ HUB"
UI.PillText.TextColor3 = THEME.TextPrimary
UI.PillText.TextSize = 13
UI.PillText.TextXAlignment = Enum.TextXAlignment.Left
UI.PillText.ZIndex = 101

local function UpdateFloatingPillSize()
 if not (UI.FloatingPill and UI.PillText) then return end
 UI.FloatingPill.Size = UDim2.new(0, math.clamp(math.ceil(UI.PillText.TextBounds.X) + 52, 114, 240), 0, 36)
end
UpdateFloatingPillSize()
TrackConnection(UI.PillText:GetPropertyChangedSignal("TextBounds"):Connect(UpdateFloatingPillSize))
TrackConnection(UI.PillText:GetPropertyChangedSignal("Text"):Connect(function() task.defer(UpdateFloatingPillSize) end))

local function GetFloatingPillLayout(posName)
 local r = ResolveFloatingPillPosition(posName or UIState.floatingPillPosition)
 local topInset = 0
 pcall(function() local i = GuiService:GetGuiInset(); if typeof(i) == "Vector2" then topInset = i.Y end end)
 local sideTopY = math.max(topInset + 8, 16)
 if r == "Top Left" then return Vector2.new(0, 0), UDim2.new(0, 16, 0, sideTopY), -16
 elseif r == "Top Right" then return Vector2.new(1, 0), UDim2.new(1, -16, 0, sideTopY), -16
 elseif r == "Bottom Left" then return Vector2.new(0, 1), UDim2.new(0, 16, 1, -16), 16
 elseif r == "Bottom Center" then return Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), 16
 elseif r == "Bottom Right" then return Vector2.new(1, 1), UDim2.new(1, -16, 1, -16), 16 end
 return Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 16), -16
end

local AnimState = { pillSeq = 0, pillTweens = {}, mainScaleTw = nil, searchSeq = 0, searchBlur = nil, maxTweens = {}, maxSeq = 0, tabsWidthSeq = 0 }
local function CancelPillTweens()
 for _, tw in ipairs(AnimState.pillTweens) do pcall(function() tw:Cancel() end) end
 table.clear(AnimState.pillTweens)
end
local function ApplyFloatingPillLayout(animated)
 local anchor, pos = GetFloatingPillLayout(UIState.floatingPillPosition)
 UI.FloatingPill.AnchorPoint = anchor
 if animated and UI.FloatingPill.Visible then
 CancelPillTweens()
 local tw = Anim(UI.FloatingPill, TW.SMOOTH, { Position = pos })
 if tw then table.insert(AnimState.pillTweens, tw) end
 else
 UI.FloatingPill.Position = pos
 end
end
ApplyFloatingPillLayout(false)

local CloseSearchOverlay
local Winter3D

local function ShowFloatingPillAnimated()
 AnimState.pillSeq = AnimState.pillSeq + 1
 local mySeq = AnimState.pillSeq
 CancelPillTweens()
 UpdateFloatingPillSize()
 local anchor, pos, dy = GetFloatingPillLayout(UIState.floatingPillPosition)
 local bgA = UIState.transparentBg and 0.22 or 0
 UI.FloatingPill.AnchorPoint = anchor
 if UIState.animationsDisabled then
 UI.FloatingPill.Position = pos; UI.PillScale.Scale = 1
 UI.FloatingPill.BackgroundTransparency = bgA; UI.PillStroke.Transparency = 0
 UI.PillIcon.ImageTransparency = 0; UI.PillText.TextTransparency = 0
 UI.FloatingPill.Visible = true
 return mySeq
 end
 UI.FloatingPill.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + dy)
 UI.PillScale.Scale = 0.72; UI.FloatingPill.BackgroundTransparency = 1
 UI.PillStroke.Transparency = 1; UI.PillIcon.ImageTransparency = 1; UI.PillText.TextTransparency = 1
 UI.FloatingPill.Visible = true
 for _, t in ipairs({
 Anim(UI.PillScale, TW.SPRING, { Scale = 1 }),
 Anim(UI.FloatingPill, TW.SMOOTH, { Position = pos, BackgroundTransparency = bgA }),
 Anim(UI.PillStroke, TW.SMOOTH, { Transparency = 0 }),
 Anim(UI.PillIcon, TW.SMOOTH, { ImageTransparency = 0 }),
 Anim(UI.PillText, TW.SMOOTH, { TextTransparency = 0 }),
 }) do if t then table.insert(AnimState.pillTweens, t) end end
 return mySeq
end

local function HideFloatingPillAnimated(instant)
 AnimState.pillSeq = AnimState.pillSeq + 1
 local mySeq = AnimState.pillSeq
 CancelPillTweens()
 if instant or UIState.animationsDisabled or not UI.FloatingPill.Visible then
 UI.FloatingPill.Visible = false; UI.PillScale.Scale = 1
 UI.FloatingPill.BackgroundTransparency = UIState.transparentBg and 0.22 or 0
 UI.PillStroke.Transparency = 0; UI.PillIcon.ImageTransparency = 0; UI.PillText.TextTransparency = 0
 return
 end
 local _, pos, dy = GetFloatingPillLayout(UIState.floatingPillPosition)
 local outPos = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + dy * 0.6)
 local outInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
 local twMain = Anim(UI.FloatingPill, outInfo, { Position = outPos, BackgroundTransparency = 1 }, function()
 if mySeq == AnimState.pillSeq and UI.FloatingPill and UI.FloatingPill.Parent then
 UI.FloatingPill.Visible = false; UI.FloatingPill.Position = pos; UI.PillScale.Scale = 1
 end
 end)
 for _, t in ipairs({
 Anim(UI.PillScale, outInfo, { Scale = 0.78 }),
 twMain,
 Anim(UI.PillStroke, outInfo, { Transparency = 1 }),
 Anim(UI.PillIcon, outInfo, { ImageTransparency = 1 }),
 Anim(UI.PillText, outInfo, { TextTransparency = 1 }),
 }) do if t then table.insert(AnimState.pillTweens, t) end end
end

UI.FloatingPill.MouseEnter:Connect(function()
 Anim(UI.FloatingPill, TW.FAST, { BackgroundColor3 = THEME.Card, BackgroundTransparency = UIState.transparentBg and 0.12 or 0 })
 Anim(UI.PillStroke, TW.FAST, { Color = THEME.Accent })
end)
UI.FloatingPill.MouseLeave:Connect(function()
 Anim(UI.FloatingPill, TW.FAST, { BackgroundColor3 = THEME.Void, BackgroundTransparency = UIState.transparentBg and 0.22 or 0 })
 Anim(UI.PillStroke, TW.FAST, { Color = THEME.BorderBright })
end)

local ConfigStore = {
 sliders = {}, pendingSliders = {}, inputs = {}, pendingInputs = {},
 keybinds = {}, pendingKeybinds = {}, colors = {}, pendingColors = {},
 customKeybinds = {}, capturingKeybind = nil, flags = {},
}

local CancelStartupIntro
local function ToggleGuiState()
 UIState.isGuiVisible = not UIState.isGuiVisible
 if not UIState.introDone and CancelStartupIntro then
 CancelStartupIntro()
 end
 if AnimState.mainScaleTw then pcall(function() AnimState.mainScaleTw:Cancel() end); AnimState.mainScaleTw = nil end
 if UIState.isGuiVisible then
 HideFloatingPillAnimated(UIState.animationsDisabled)
 UI.MainFrame.Visible = true
 local goalScale = UIState.isMaximized and 1 or UIState.targetScale
 if UIState.animationsDisabled then
 UI.UIScale.Scale = goalScale
 else
 AnimState.mainScaleTw = Anim(UI.UIScale, TW.SPRING, { Scale = goalScale })
 end
 if Winter3D and Winter3D.SyncGiftVisibility then Winter3D.SyncGiftVisibility() end
 else
 if UIState.isSearchOpen and CloseSearchOverlay then CloseSearchOverlay(true) end
 if Winter3D and Winter3D.SyncGiftVisibility then Winter3D.SyncGiftVisibility() end
 if UIState.animationsDisabled then
 UI.UIScale.Scale = UIState.isMaximized and 1 or UIState.targetScale
 UI.MainFrame.Visible = false
 ShowFloatingPillAnimated()
 else
 AnimState.mainScaleTw = Anim(UI.UIScale, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Scale = 0.01 }, function()
  if not UIState.isGuiVisible then
  UI.MainFrame.Visible = false
  ShowFloatingPillAnimated()
  end
 end)
 end
 end
end
UI.FloatingPill.MouseButton1Click:Connect(ToggleGuiState)

TrackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
 if UIState.capturingWindowKey then
  if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
   UIState.windowToggleKey = input.KeyCode
   if UI.KeybindHintLabel then
    UI.KeybindHintLabel.Text = UIState.windowToggleKey.Name
   end
   if UIState.keybindLabel and UIState.keybindLabel.Parent then
    UIState.keybindLabel.Text = UIState.windowToggleKey.Name
   end
   UIState.capturingWindowKey = false
   if SaveSettings then
    SaveSettings()
   end
   ShowNotification("GUI toggle key changed to " .. UIState.windowToggleKey.Name .. ".", "Settings", THEME.Success)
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

 if UIState.isSearchOpen and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
  if CloseSearchOverlay then
   CloseSearchOverlay(false)
  end
  return
 end

 if gameProcessed then return end

 if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == UIState.windowToggleKey then
  ToggleGuiState()
  return
 end

 if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
  for _, kb in ipairs(ConfigStore.customKeybinds) do
   if kb.keyCode and kb.keyCode == input.KeyCode then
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

-- [ MOVABLE DOCKABLE TABS / SIDEBAR CONTAINER ]
UI.Sidebar = Instance.new("Frame")
UI.Sidebar.Name = "Sidebar"
UI.Sidebar.Parent = UI.MainFrame
UI.Sidebar.BackgroundTransparency = 1
UI.Sidebar.BorderSizePixel = 0
UI.Sidebar.Position = UDim2.new(0, 0, 0, 0)
UI.Sidebar.Size = UDim2.new(0, CFG.SIDEBAR_W, 1, 0)
UI.Sidebar.ZIndex = 4

UI.SidebarBg = CreateCornerSafeSurface(UI.Sidebar, THEME.Sidebar, CFG.RADIUS, { TL = true, TR = false, BL = true, BR = false }, 2)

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
UI.LogoBox.BackgroundTransparency = 1
UI.LogoBox.BorderSizePixel = 0
UI.LogoBox.Position = UDim2.new(0, 16, 0.5, -16)
UI.LogoBox.Size = UDim2.new(0, 32, 0, 32)
UI.LogoBox.ZIndex = 6
MkCorner(UI.LogoBox, 8)
UI.LogoBoxStroke = Instance.new("UIStroke")
UI.LogoBoxStroke.Color = THEME.BorderBright; UI.LogoBoxStroke.Thickness = 0; UI.LogoBoxStroke.Transparency = 1; UI.LogoBoxStroke.Parent = UI.LogoBox

UI.BrandIcon = Instance.new("ImageLabel")
UI.BrandIcon.Name = "BrandLogo"; UI.BrandIcon.Parent = UI.LogoBox; UI.BrandIcon.BackgroundTransparency = 1
UI.BrandIcon.BorderSizePixel = 0; UI.BrandIcon.AnchorPoint = Vector2.new(0.5, 0.5)
UI.BrandIcon.Position = UDim2.new(0.5, 0, 0.5, 0); UI.BrandIcon.Size = UDim2.new(1, 0, 1, 0)
UI.BrandIcon.ScaleType = Enum.ScaleType.Fit; UI.BrandIcon.ImageColor3 = Color3.fromRGB(255, 255, 255); UI.BrandIcon.ZIndex = 7
MkCorner(UI.BrandIcon, 6)
Assets.RegisterHubLogo(UI.BrandIcon)

UI.BrandTitle = Instance.new("TextLabel")
UI.BrandTitle.Parent = UI.BrandHeader
UI.BrandTitle.BackgroundTransparency = 1
UI.BrandTitle.Position = UDim2.new(0, 56, 0, 14)
UI.BrandTitle.Size = UDim2.new(1, -64, 0, 18)
UI.BrandTitle.Font = Enum.Font.GothamBlack
UI.BrandTitle.Text = "YANZ HUB"
UI.BrandTitle.TextColor3 = THEME.TextPrimary
UI.BrandTitle.TextSize = 15
UI.BrandTitle.TextXAlignment = Enum.TextXAlignment.Left
UI.BrandTitle.TextTruncate = Enum.TextTruncate.AtEnd
UI.BrandTitle.ZIndex = 6

UI.BrandAuthor = Instance.new("TextLabel")
UI.BrandAuthor.Parent = UI.BrandHeader
UI.BrandAuthor.BackgroundTransparency = 1
UI.BrandAuthor.Position = UDim2.new(0, 56, 0, 34)
UI.BrandAuthor.Size = UDim2.new(1, -64, 0, 14)
UI.BrandAuthor.Font = Enum.Font.GothamMedium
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
UI.NavScroll.Size = UDim2.new(1, -1, 1, -176)
UI.NavScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
UI.NavScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.NavScroll.ClipsDescendants = true
UI.NavScroll.ScrollBarThickness = 2
UI.NavScroll.ScrollBarImageColor3 = THEME.BorderBright
UI.NavScroll.ZIndex = 5

local NavLayout = Instance.new("UIListLayout")
NavLayout.Parent = UI.NavScroll
NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
NavLayout.Padding = UDim.new(0, 3)

local NavPadding = Instance.new("UIPadding")
NavPadding.Parent = UI.NavScroll
NavPadding.PaddingLeft = UDim.new(0, 10)
NavPadding.PaddingRight = UDim.new(0, 10)
NavPadding.PaddingBottom = UDim.new(0, 10)

local navSectionLabels = {}
local function CreateNavSectionTitle(text, order)
 local lbl = Instance.new("TextLabel")
 lbl.Name = "NavGroup_" .. text; lbl.LayoutOrder = order; lbl.Parent = UI.NavScroll
 lbl.BackgroundTransparency = 1; lbl.Size = UDim2.new(1, 0, 0, 22)
 lbl.Font = Enum.Font.GothamBold; lbl.Text = "  " .. string.upper(text)
 lbl.TextColor3 = THEME.TextMuted; lbl.TextSize = 9
 lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextYAlignment = Enum.TextYAlignment.Bottom; lbl.ZIndex = 6
 lbl:SetAttribute("HiddenByClearDefault", false)
 if UIState.isSidebarCollapsed then lbl.Visible = false end
 table.insert(navSectionLabels, lbl)
 return lbl
end

local function CreateNavItem(name, iconName, order)
 local btn = Instance.new("TextButton")
 btn.Name = "Nav_" .. name; btn.LayoutOrder = order; btn.Parent = UI.NavScroll
 btn.BackgroundColor3 = THEME.ActiveTab; btn.BackgroundTransparency = 1
 btn.BorderSizePixel = 0; btn.Size = UDim2.new(1, 0, 0, 34); btn.Text = ""; btn.AutoButtonColor = false; btn.ZIndex = 6
 MkCorner(btn, 7)

 local stroke = Instance.new("UIStroke")
 stroke.Name = "Stroke"; stroke.Color = THEME.Border; stroke.Thickness = 1; stroke.Transparency = 1
 stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = btn

 local pill = Instance.new("Frame")
 pill.Name = "ActiveBar"; pill.Parent = btn; pill.BackgroundColor3 = THEME.Accent; pill.BorderSizePixel = 0
 pill.AnchorPoint = Vector2.new(0, 0.5); pill.Position = UDim2.new(0, 0, 0.5, 0); pill.Size = UDim2.new(0, 3, 0, 0); pill.ZIndex = 7
 do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = pill end

 local isImageIcon, resolvedIconAsset = false, nil
 if type(iconName) == "string" then
 if string.match(iconName, "^rbxassetid://") or string.match(iconName, "^rbxthumb://") then isImageIcon, resolvedIconAsset = true, iconName
 elseif string.match(iconName, "^%d+$") then isImageIcon, resolvedIconAsset = true, "rbxassetid://" .. iconName end
 end

 local defaultIconX = isImageIcon and 11 or 12
 local icon
 if isImageIcon then
 icon = Instance.new("ImageLabel")
 icon.Name = "TabImageIcon"; icon.Parent = btn; icon.BackgroundTransparency = 1; icon.BorderSizePixel = 0
 icon.Size = UDim2.new(0, 16, 0, 16); icon.Image = resolvedIconAsset; icon.ImageColor3 = THEME.TextSecondary
 icon.ScaleType = Enum.ScaleType.Fit; icon.ZIndex = 7
 else
 icon = IconEngine.Create(iconName, btn, 15, THEME.TextSecondary, 7)
 end

 if UIState.isSidebarCollapsed then
 icon.AnchorPoint = Vector2.new(0.5, 0.5); icon.Position = UDim2.new(0.5, 0, 0.5, 0)
 else
 icon.AnchorPoint = Vector2.new(0, 0.5); icon.Position = UDim2.new(0, defaultIconX, 0.5, 0)
 end

 local label = Instance.new("TextLabel")
 label.Name = "Label"; label.Parent = btn; label.BackgroundTransparency = 1
 label.Position = UDim2.new(0, 36, 0, 0); label.Size = UDim2.new(1, -46, 1, 0)
 label.Font = Enum.Font.GothamMedium; label.Text = name; label.TextColor3 = THEME.TextSecondary; label.TextSize = 12
 label.TextXAlignment = Enum.TextXAlignment.Left; label.TextTruncate = Enum.TextTruncate.AtEnd
 label.Visible = not UIState.isSidebarCollapsed; label.ZIndex = 7

 btn:SetAttribute("Selected", false)

 local function tintNavIcon(col, animated)
 if isImageIcon then
 if animated then Anim(icon, TW.FAST, { ImageColor3 = col }) else icon.ImageColor3 = col end
 else
 IconEngine.SetColor(icon, col, animated)
 end
 end

 btn.MouseEnter:Connect(function()
 if not btn:GetAttribute("Selected") then
 Anim(btn, TW.FAST, { BackgroundTransparency = 0.45, BackgroundColor3 = THEME.Card })
 Anim(label, TW.FAST, { TextColor3 = THEME.TextPrimary })
 tintNavIcon(THEME.TextPrimary, true)
 end
 end)
 btn.MouseLeave:Connect(function()
 if not btn:GetAttribute("Selected") then
 Anim(btn, TW.FAST, { BackgroundTransparency = 1 })
 Anim(label, TW.FAST, { TextColor3 = THEME.TextSecondary })
 tintNavIcon(THEME.TextSecondary, true)
 end
 end)

 return {
 Button = btn, Name = name, Icon = icon, IsImageIcon = isImageIcon,
 DefaultIconX = defaultIconX, TintIcon = tintNavIcon, Label = label, ActiveBar = pill, Stroke = stroke,
 }
end

UI.SidebarToggleBtn = Instance.new("TextButton")
UI.SidebarToggleBtn.Name = "SidebarToggleBtn"; UI.SidebarToggleBtn.Parent = UI.Sidebar
UI.SidebarToggleBtn.BackgroundColor3 = THEME.Card; UI.SidebarToggleBtn.BackgroundTransparency = GetCardTransparency(false)
UI.SidebarToggleBtn.BorderSizePixel = 0; UI.SidebarToggleBtn.Position = UDim2.new(0, 10, 1, -98)
UI.SidebarToggleBtn.Size = UDim2.new(1, -21, 0, 30); UI.SidebarToggleBtn.Text = ""; UI.SidebarToggleBtn.AutoButtonColor = false; UI.SidebarToggleBtn.ZIndex = 6
MkCorner(UI.SidebarToggleBtn, 8)
UI.SidebarToggleStroke = Instance.new("UIStroke")
UI.SidebarToggleStroke.Color = THEME.Border; UI.SidebarToggleStroke.Thickness = 1; UI.SidebarToggleStroke.Parent = UI.SidebarToggleBtn
UI.SidebarToggleIcon = IconEngine.Create("sidebar", UI.SidebarToggleBtn, 14, THEME.TextSecondary, 7)
UI.SidebarToggleIcon.AnchorPoint = Vector2.new(0, 0.5); UI.SidebarToggleIcon.Position = UDim2.new(0, 12, 0.5, 0)
UI.SidebarToggleLabel = Instance.new("TextLabel")
UI.SidebarToggleLabel.Name = "Label"; UI.SidebarToggleLabel.Parent = UI.SidebarToggleBtn; UI.SidebarToggleLabel.BackgroundTransparency = 1
UI.SidebarToggleLabel.Position = UDim2.new(0, 34, 0, 0); UI.SidebarToggleLabel.Size = UDim2.new(1, -56, 1, 0)
UI.SidebarToggleLabel.Font = Enum.Font.GothamMedium; UI.SidebarToggleLabel.Text = "Sidebar"
UI.SidebarToggleLabel.TextColor3 = THEME.TextSecondary; UI.SidebarToggleLabel.TextSize = 11; UI.SidebarToggleLabel.TextXAlignment = Enum.TextXAlignment.Left; UI.SidebarToggleLabel.ZIndex = 7
UI.SidebarToggleArrow = IconEngine.Create("chevron", UI.SidebarToggleBtn, 10, THEME.TextMuted, 7)
UI.SidebarToggleArrow.AnchorPoint = Vector2.new(1, 0.5); UI.SidebarToggleArrow.Position = UDim2.new(1, -10, 0.5, 0); UI.SidebarToggleArrow.Rotation = 180

UI.SidebarToggleBtn.MouseEnter:Connect(function()
 Anim(UI.SidebarToggleBtn, TW.FAST, { BackgroundColor3 = THEME.CardHover, BackgroundTransparency = GetCardTransparency(true) })
 Anim(UI.SidebarToggleStroke, TW.FAST, { Color = THEME.BorderBright })
 Anim(UI.SidebarToggleLabel, TW.FAST, { TextColor3 = THEME.TextPrimary })
 IconEngine.SetColor(UI.SidebarToggleIcon, THEME.Accent, true)
 IconEngine.SetColor(UI.SidebarToggleArrow, THEME.TextPrimary, true)
end)
UI.SidebarToggleBtn.MouseLeave:Connect(function()
 Anim(UI.SidebarToggleBtn, TW.FAST, { BackgroundColor3 = THEME.Card, BackgroundTransparency = GetCardTransparency(false) })
 Anim(UI.SidebarToggleStroke, TW.FAST, { Color = THEME.Border })
 Anim(UI.SidebarToggleLabel, TW.FAST, { TextColor3 = THEME.TextSecondary })
 IconEngine.SetColor(UI.SidebarToggleIcon, UIState.isSidebarCollapsed and THEME.Accent or THEME.TextSecondary, true)
 IconEngine.SetColor(UI.SidebarToggleArrow, THEME.TextMuted, true)
end)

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
UI.TopBar.Name = "TopBar"; UI.TopBar.Parent = UI.MainFrame; UI.TopBar.BackgroundTransparency = 1; UI.TopBar.BorderSizePixel = 0
UI.TopBar.Position = UDim2.new(0, CFG.SIDEBAR_W, 0, 0); UI.TopBar.Size = UDim2.new(1, -CFG.SIDEBAR_W, 0, CFG.HEADER_H); UI.TopBar.Active = true; UI.TopBar.ZIndex = 5
UI.TopBarBg = CreateCornerSafeSurface(UI.TopBar, THEME.TopBar, CFG.RADIUS, { TL = false, TR = true, BL = false, BR = false }, 2)
UI.TopBarDivider = Instance.new("Frame"); UI.TopBarDivider.Parent = UI.TopBar; UI.TopBarDivider.BackgroundColor3 = THEME.Border
UI.TopBarDivider.BorderSizePixel = 0; UI.TopBarDivider.Position = UDim2.new(0, 0, 1, -1); UI.TopBarDivider.Size = UDim2.new(1, 0, 0, 1); UI.TopBarDivider.ZIndex = 6

UI.TopBarBrand = Instance.new("Frame")
UI.TopBarBrand.Name = "TopBarBrand"; UI.TopBarBrand.Parent = UI.TopBar; UI.TopBarBrand.BackgroundTransparency = 1
UI.TopBarBrand.Position = UDim2.new(0, 14, 0, 0); UI.TopBarBrand.Size = UDim2.new(1, -276, 1, 0); UI.TopBarBrand.Visible = false; UI.TopBarBrand.ZIndex = 7

UI.TopBarLogo = Instance.new("ImageLabel")
UI.TopBarLogo.Name = "TopBarLogo"; UI.TopBarLogo.Parent = UI.TopBarBrand; UI.TopBarLogo.BackgroundTransparency = 1
UI.TopBarLogo.AnchorPoint = Vector2.new(0, 0.5); UI.TopBarLogo.Position = UDim2.new(0, 0, 0.5, 0); UI.TopBarLogo.Size = UDim2.new(0, 26, 0, 26)
UI.TopBarLogo.ScaleType = Enum.ScaleType.Fit; UI.TopBarLogo.ZIndex = 8
MkCorner(UI.TopBarLogo, 6)
Assets.RegisterHubLogo(UI.TopBarLogo)

UI.TopBarBrandTitle = Instance.new("TextLabel")
UI.TopBarBrandTitle.Parent = UI.TopBarBrand; UI.TopBarBrandTitle.BackgroundTransparency = 1
UI.TopBarBrandTitle.Position = UDim2.new(0, 34, 0, 10); UI.TopBarBrandTitle.Size = UDim2.new(1, -38, 0, 18)
UI.TopBarBrandTitle.Font = Enum.Font.GothamBlack; UI.TopBarBrandTitle.Text = "YANZ HUB"; UI.TopBarBrandTitle.TextColor3 = THEME.TextPrimary
UI.TopBarBrandTitle.TextSize = 14; UI.TopBarBrandTitle.TextXAlignment = Enum.TextXAlignment.Left; UI.TopBarBrandTitle.TextTruncate = Enum.TextTruncate.AtEnd; UI.TopBarBrandTitle.ZIndex = 8

UI.TopBarBrandSub = Instance.new("TextLabel")
UI.TopBarBrandSub.Parent = UI.TopBarBrand; UI.TopBarBrandSub.BackgroundTransparency = 1
UI.TopBarBrandSub.Position = UDim2.new(0, 34, 0, 29); UI.TopBarBrandSub.Size = UDim2.new(1, -38, 0, 13)
UI.TopBarBrandSub.Font = Enum.Font.GothamMedium; UI.TopBarBrandSub.Text = "By _lphisv5 • ! YANZ"; UI.TopBarBrandSub.TextColor3 = THEME.TextMuted
UI.TopBarBrandSub.TextSize = 9; UI.TopBarBrandSub.TextXAlignment = Enum.TextXAlignment.Left; UI.TopBarBrandSub.TextTruncate = Enum.TextTruncate.AtEnd; UI.TopBarBrandSub.ZIndex = 8

local topBarSystemItems, topBarTooltips = {}, {}
local SyncSearchButtonState

local function CreateTopBarDivider(name, rightOffset)
 local sep = Instance.new("Frame")
 sep.Name = name; sep.Parent = UI.TopBar; sep.BackgroundColor3 = THEME.Border; sep.BorderSizePixel = 0
 sep.AnchorPoint = Vector2.new(1, 0.5); sep.Position = UDim2.new(1, -rightOffset, 0.5, 0); sep.Size = UDim2.new(0, 1, 0, 16); sep.ZIndex = 6
 return sep
end

local function AttachTopBarTooltip(btn, text)
 if type(text) ~= "string" or text == "" then return nil end
 local f = Instance.new("Frame")
 f.Name = "Tooltip"; f.Parent = btn; f.BackgroundColor3 = THEME.Void; f.BorderSizePixel = 0
 f.AnchorPoint = Vector2.new(0.5, 0); f.Position = UDim2.new(0.5, 0, 1, 6); f.Size = UDim2.new(0, 0, 0, 20)
 f.AutomaticSize = Enum.AutomaticSize.X; f.Visible = false; f.ZIndex = 45
 MkCorner(f, 5)
 local st = Instance.new("UIStroke"); st.Color = THEME.BorderBright; st.Thickness = 1; st.Transparency = 0.25; st.Parent = f
 local pd = Instance.new("UIPadding"); pd.PaddingLeft = UDim.new(0, 7); pd.PaddingRight = UDim.new(0, 7); pd.Parent = f
 local lb = Instance.new("TextLabel"); lb.Parent = f; lb.BackgroundTransparency = 1; lb.Size = UDim2.new(0, 0, 1, 0); lb.AutomaticSize = Enum.AutomaticSize.X
 lb.Font = Enum.Font.GothamMedium; lb.Text = text; lb.TextColor3 = THEME.TextPrimary; lb.TextSize = 10; lb.ZIndex = 46
 table.insert(topBarTooltips, { Frame = f, Stroke = st, Label = lb })
 return f
end

local function CreateTopBarSystemButton(name, targetName, iconName, rightOffset, tooltipText)
 local btn = Instance.new("TextButton")
 btn.Name = name; btn.Parent = UI.TopBar; btn.BackgroundColor3 = THEME.CardHover; btn.BackgroundTransparency = 1
 btn.AnchorPoint = Vector2.new(1, 0.5); btn.Position = UDim2.new(1, -rightOffset, 0.5, 0); btn.Size = UDim2.new(0, 28, 0, 28)
 btn.Text = ""; btn.AutoButtonColor = false; btn.ZIndex = 7; btn:SetAttribute("Selected", false)
 MkCorner(btn, 6)
 local stroke = Instance.new("UIStroke"); stroke.Color = THEME.BorderBright; stroke.Thickness = 1; stroke.Transparency = 1; stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = btn
 local bar = Instance.new("Frame"); bar.Name = "ActiveBar"; bar.Parent = btn; bar.BackgroundColor3 = THEME.Accent; bar.BorderSizePixel = 0
 bar.AnchorPoint = Vector2.new(0.5, 1); bar.Position = UDim2.new(0.5, 0, 1, -2); bar.Size = UDim2.new(0, 0, 0, 2); bar.ZIndex = 8
 do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = bar end
 local icon = IconEngine.Create(iconName, btn, 13, THEME.TextSecondary, 8); icon.AnchorPoint = Vector2.new(0.5, 0.5); icon.Position = UDim2.new(0.5, 0, 0.5, 0)
 local tip = AttachTopBarTooltip(btn, tooltipText)
 btn.MouseEnter:Connect(function()
 if tip then tip.Visible = true end
 if not btn:GetAttribute("Selected") then
 Anim(btn, TW.FAST, { BackgroundTransparency = 0, BackgroundColor3 = THEME.CardHover })
 Anim(stroke, TW.FAST, { Color = THEME.BorderBright, Transparency = 0.5 })
 IconEngine.SetColor(icon, THEME.TextPrimary, true)
 end
 end)
 btn.MouseLeave:Connect(function()
 if tip then tip.Visible = false end
 if not btn:GetAttribute("Selected") then
 Anim(btn, TW.FAST, { BackgroundTransparency = 1 })
 Anim(stroke, TW.FAST, { Transparency = 1 })
 IconEngine.SetColor(icon, THEME.TextSecondary, true)
 end
 end)
 btn.MouseButton1Click:Connect(function() if tip then tip.Visible = false end end)
 table.insert(topBarSystemItems, { Name = targetName, Button = btn, Icon = icon, Stroke = stroke, ActiveBar = bar, Tooltip = tip })
 return btn, icon, stroke, bar
end

-- [ SEARCH BUTTON + CENTER EXPANDING OVERLAY WITH 50% ANIMATED BLUR ]
UI.SearchBtn = Instance.new("TextButton")
UI.SearchBtn.Name = "SearchBtn"; UI.SearchBtn.Parent = UI.TopBar; UI.SearchBtn.BackgroundColor3 = THEME.CardHover; UI.SearchBtn.BackgroundTransparency = 1
UI.SearchBtn.AnchorPoint = Vector2.new(1, 0.5); UI.SearchBtn.Position = UDim2.new(1, -224, 0.5, 0); UI.SearchBtn.Size = UDim2.new(0, 28, 0, 28)
UI.SearchBtn.Text = ""; UI.SearchBtn.AutoButtonColor = false; UI.SearchBtn.ZIndex = 7; UI.SearchBtn:SetAttribute("Selected", false)
MkCorner(UI.SearchBtn, 6)
UI.SearchBtnStroke = Instance.new("UIStroke"); UI.SearchBtnStroke.Color = THEME.BorderBright; UI.SearchBtnStroke.Thickness = 1; UI.SearchBtnStroke.Transparency = 1; UI.SearchBtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; UI.SearchBtnStroke.Parent = UI.SearchBtn
UI.SearchBtnIcon = IconEngine.Create("search", UI.SearchBtn, 13, THEME.TextSecondary, 8); UI.SearchBtnIcon.AnchorPoint = Vector2.new(0.5, 0.5); UI.SearchBtnIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
UI.SearchActiveDot = Instance.new("Frame"); UI.SearchActiveDot.Parent = UI.SearchBtn; UI.SearchActiveDot.BackgroundColor3 = THEME.Accent; UI.SearchActiveDot.BorderSizePixel = 0
UI.SearchActiveDot.AnchorPoint = Vector2.new(1, 0); UI.SearchActiveDot.Position = UDim2.new(1, -4, 0, 4); UI.SearchActiveDot.Size = UDim2.new(0, 5, 0, 5); UI.SearchActiveDot.Visible = false; UI.SearchActiveDot.ZIndex = 9
do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = UI.SearchActiveDot end
local searchBtnTooltip = AttachTopBarTooltip(UI.SearchBtn, "Search")

UI.SearchOverlay = Instance.new("Frame")
UI.SearchOverlay.Name = "SearchOverlay"; UI.SearchOverlay.Parent = UI.MainFrame; UI.SearchOverlay.BackgroundTransparency = 1; UI.SearchOverlay.BorderSizePixel = 0
UI.SearchOverlay.Size = UDim2.new(1, 0, 1, 0); UI.SearchOverlay.Visible = false; UI.SearchOverlay.ZIndex = 80

UI.SearchBackdrop = Instance.new("TextButton")
UI.SearchBackdrop.Name = "SearchBackdrop"; UI.SearchBackdrop.Parent = UI.SearchOverlay; UI.SearchBackdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
UI.SearchBackdrop.BackgroundTransparency = 1; UI.SearchBackdrop.BorderSizePixel = 0; UI.SearchBackdrop.Size = UDim2.new(1, 0, 1, 0)
UI.SearchBackdrop.Text = ""; UI.SearchBackdrop.AutoButtonColor = false; UI.SearchBackdrop.Active = true; UI.SearchBackdrop.ZIndex = 80
MkCorner(UI.SearchBackdrop, CFG.RADIUS)

UI.SearchBoxFrame = Instance.new("Frame")
UI.SearchBoxFrame.Name = "SearchBoxFrame"; UI.SearchBoxFrame.Parent = UI.SearchOverlay; UI.SearchBoxFrame.BackgroundColor3 = THEME.Sidebar; UI.SearchBoxFrame.BackgroundTransparency = 0
UI.SearchBoxFrame.BorderSizePixel = 0; UI.SearchBoxFrame.AnchorPoint = Vector2.new(0.5, 0.5); UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
UI.SearchBoxFrame.Size = UDim2.new(0.64, 0, 0, 48); UI.SearchBoxFrame.Active = true; UI.SearchBoxFrame.ZIndex = 82
do
 local l = Instance.new("UISizeConstraint"); l.MinSize = Vector2.new(260, 48); l.MaxSize = Vector2.new(440, 48); l.Parent = UI.SearchBoxFrame
 local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = UI.SearchBoxFrame
end
UI.SearchScale = Instance.new("UIScale"); UI.SearchScale.Scale = 1; UI.SearchScale.Parent = UI.SearchBoxFrame
UI.SearchStroke = Instance.new("UIStroke"); UI.SearchStroke.Color = THEME.Accent; UI.SearchStroke.Thickness = 1.2; UI.SearchStroke.Transparency = 0.2; UI.SearchStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; UI.SearchStroke.Parent = UI.SearchBoxFrame
UI.SearchIcon = IconEngine.Create("search", UI.SearchBoxFrame, 15, THEME.Accent, 83); UI.SearchIcon.AnchorPoint = Vector2.new(0, 0.5); UI.SearchIcon.Position = UDim2.new(0, 16, 0.5, 0)

UI.SearchInput = Instance.new("TextBox")
UI.SearchInput.Name = "SearchInput"; UI.SearchInput.Parent = UI.SearchBoxFrame; UI.SearchInput.BackgroundTransparency = 1
UI.SearchInput.Position = UDim2.new(0, 40, 0, 0); UI.SearchInput.Size = UDim2.new(1, -84, 1, 0)
UI.SearchInput.Font = Enum.Font.GothamMedium; UI.SearchInput.PlaceholderText = "Search features, games, emotes..."
UI.SearchInput.PlaceholderColor3 = THEME.TextMuted; UI.SearchInput.Text = ""; UI.SearchInput.TextColor3 = THEME.TextPrimary
UI.SearchInput.TextSize = 13; UI.SearchInput.TextXAlignment = Enum.TextXAlignment.Left; UI.SearchInput.ClearTextOnFocus = false; UI.SearchInput.ZIndex = 83

UI.SearchClearBtn = Instance.new("TextButton")
UI.SearchClearBtn.Name = "SearchClearBtn"; UI.SearchClearBtn.Parent = UI.SearchBoxFrame; UI.SearchClearBtn.BackgroundColor3 = THEME.Elevated
UI.SearchClearBtn.BorderSizePixel = 0; UI.SearchClearBtn.AnchorPoint = Vector2.new(1, 0.5); UI.SearchClearBtn.Position = UDim2.new(1, -42, 0.5, 0); UI.SearchClearBtn.Size = UDim2.new(0, 40, 0, 24)
UI.SearchClearBtn.Font = Enum.Font.GothamBold; UI.SearchClearBtn.Text = "Clear"; UI.SearchClearBtn.TextColor3 = THEME.TextSecondary; UI.SearchClearBtn.TextSize = 10
UI.SearchClearBtn.AutoButtonColor = false; UI.SearchClearBtn.Visible = false; UI.SearchClearBtn.ZIndex = 83
MkCorner(UI.SearchClearBtn, 6)

UI.SearchCloseBtn = Instance.new("TextButton")
UI.SearchCloseBtn.Name = "SearchCloseBtn"; UI.SearchCloseBtn.Parent = UI.SearchBoxFrame; UI.SearchCloseBtn.BackgroundColor3 = THEME.CardHover; UI.SearchCloseBtn.BackgroundTransparency = 1
UI.SearchCloseBtn.BorderSizePixel = 0; UI.SearchCloseBtn.AnchorPoint = Vector2.new(1, 0.5); UI.SearchCloseBtn.Position = UDim2.new(1, -10, 0.5, 0)
UI.SearchCloseBtn.Size = UDim2.new(0, 26, 0, 26); UI.SearchCloseBtn.Text = ""; UI.SearchCloseBtn.AutoButtonColor = false; UI.SearchCloseBtn.ZIndex = 83
MkCorner(UI.SearchCloseBtn, 6)
UI.SearchCloseIcon = IconEngine.Create("close", UI.SearchCloseBtn, 11, THEME.TextSecondary, 84); UI.SearchCloseIcon.AnchorPoint = Vector2.new(0.5, 0.5); UI.SearchCloseIcon.Position = UDim2.new(0.5, 0, 0.5, 0)


local function EnsureSearchBlur()
 if AnimState.searchBlur and AnimState.searchBlur.Parent then return AnimState.searchBlur end
 local existing = Lighting:FindFirstChild("YanzHubSearchBlur")
 if existing and existing:IsA("BlurEffect") then
 AnimState.searchBlur = existing
 return existing
 end
 local b = Instance.new("BlurEffect")
 b.Name = "YanzHubSearchBlur"
 b.Size = 0
 b.Enabled = false
 b.Parent = Lighting
 AnimState.searchBlur = b
 return b
end

SyncSearchButtonState = function(animated)
 local hasQuery = (UI.SearchInput and UI.SearchInput.Text ~= "")
 if UI.SearchActiveDot then
 UI.SearchActiveDot.Visible = hasQuery and not UIState.isSearchOpen
 UI.SearchActiveDot.BackgroundColor3 = THEME.Accent
 end
 if UI.SearchClearBtn then UI.SearchClearBtn.Visible = hasQuery end
 if UI.SearchInput then UI.SearchInput.Size = UDim2.new(1, hasQuery and -130 or -84, 1, 0) end
 if UI.SearchBtn then
 UI.SearchBtn:SetAttribute("Selected", UIState.isSearchOpen)
 local active = UIState.isSearchOpen or hasQuery
 local bgProps = {
 BackgroundTransparency = UIState.isSearchOpen and (UIState.transparentBg and 0.24 or 0) or 1,
 BackgroundColor3 = UIState.isSearchOpen and THEME.ActiveTab or THEME.CardHover,
 }
 local stProps = {
 Color = UIState.isSearchOpen and THEME.Accent or THEME.BorderBright,
 Transparency = UIState.isSearchOpen and 0.25 or 1,
 }
 if animated and not UIState.animationsDisabled then
 Anim(UI.SearchBtn, TW.FAST, bgProps)
 Anim(UI.SearchBtnStroke, TW.FAST, stProps)
 else
 UI.SearchBtn.BackgroundTransparency = bgProps.BackgroundTransparency; UI.SearchBtn.BackgroundColor3 = bgProps.BackgroundColor3
 UI.SearchBtnStroke.Color = stProps.Color; UI.SearchBtnStroke.Transparency = stProps.Transparency
 end
 IconEngine.SetColor(UI.SearchBtnIcon, active and THEME.Accent or THEME.TextSecondary, animated)
 end
end

local function OpenSearchOverlay()
 if UIState.isSearchOpen then
 if UI.SearchInput and UI.SearchInput.Parent then UI.SearchInput:CaptureFocus() end
 return
 end
 UIState.isSearchOpen = true
 AnimState.searchSeq = AnimState.searchSeq + 1
 if searchBtnTooltip then searchBtnTooltip.Visible = false end
 UI.SearchBoxFrame.BackgroundColor3 = THEME.Sidebar
 UI.SearchBoxFrame.BackgroundTransparency = UIState.transparentBg and 0.08 or 0
 UI.SearchStroke.Color = THEME.Accent
 IconEngine.SetColor(UI.SearchIcon, THEME.Accent, false)
 UI.SearchOverlay.Visible = true
 SyncSearchButtonState(true)

 local blur = EnsureSearchBlur()
 blur.Enabled = true
 if UIState.animationsDisabled then
 UI.SearchBackdrop.BackgroundTransparency = 0.50
 blur.Size = 12
 UI.SearchScale.Scale = 1
 UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
 else
 UI.SearchBackdrop.BackgroundTransparency = 1
 blur.Size = 0
 UI.SearchScale.Scale = 0.82
 UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, -14)
 Anim(UI.SearchBackdrop, TW.SMOOTH, { BackgroundTransparency = 0.50 })
 Anim(blur, TW.SMOOTH, { Size = 12 })
 Anim(UI.SearchScale, TW.SPRING, { Scale = 1 })
 Anim(UI.SearchBoxFrame, TW.SMOOTH, { Position = UDim2.new(0.5, 0, 0.5, 0) })
 end
 task.defer(function()
 if UIState.isSearchOpen and UI.SearchInput and UI.SearchInput.Parent then UI.SearchInput:CaptureFocus() end
 end)
end

CloseSearchOverlay = function(instant)
 if not UIState.isSearchOpen then return end
 UIState.isSearchOpen = false
 AnimState.searchSeq = AnimState.searchSeq + 1
 local mySeq = AnimState.searchSeq
 if UI.SearchInput and UI.SearchInput:IsFocused() then UI.SearchInput:ReleaseFocus() end
 SyncSearchButtonState(not instant)
 local blur = AnimState.searchBlur

 if instant or UIState.animationsDisabled then
 UI.SearchOverlay.Visible = false
 UI.SearchBackdrop.BackgroundTransparency = 1
 if blur then blur.Size = 0; blur.Enabled = false end
 UI.SearchScale.Scale = 1
 UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
 return
 end

 if blur then Anim(blur, TW.FAST, { Size = 0 }) end
 Anim(UI.SearchScale, TW.FAST, { Scale = 0.88 })
 Anim(UI.SearchBoxFrame, TW.FAST, { Position = UDim2.new(0.5, 0, 0.5, -10) })
 Anim(UI.SearchBackdrop, TW.FAST, { BackgroundTransparency = 1 }, function()
 if mySeq == AnimState.searchSeq and not UIState.isSearchOpen then
 if UI.SearchOverlay then UI.SearchOverlay.Visible = false end
 if blur then blur.Size = 0; blur.Enabled = false end
 UI.SearchScale.Scale = 1
 UI.SearchBoxFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
 end
 end)
end

UI.SearchBtn.MouseEnter:Connect(function()
 if searchBtnTooltip and not UIState.isSearchOpen then searchBtnTooltip.Visible = true end
 if not UIState.isSearchOpen then
 Anim(UI.SearchBtn, TW.FAST, { BackgroundTransparency = 0, BackgroundColor3 = THEME.CardHover })
 Anim(UI.SearchBtnStroke, TW.FAST, { Color = THEME.BorderBright, Transparency = 0.5 })
 IconEngine.SetColor(UI.SearchBtnIcon, THEME.TextPrimary, true)
 end
end)
UI.SearchBtn.MouseLeave:Connect(function()
 if searchBtnTooltip then searchBtnTooltip.Visible = false end
 if not UIState.isSearchOpen then SyncSearchButtonState(true) end
end)
UI.SearchBtn.MouseButton1Click:Connect(function() if UIState.isSearchOpen then CloseSearchOverlay(false) else OpenSearchOverlay() end end)
UI.SearchBackdrop.MouseButton1Click:Connect(function() CloseSearchOverlay(false) end)
UI.SearchCloseBtn.MouseEnter:Connect(function()
 Anim(UI.SearchCloseBtn, TW.FAST, { BackgroundTransparency = 0, BackgroundColor3 = THEME.CardHover })
 IconEngine.SetColor(UI.SearchCloseIcon, THEME.TextPrimary, true)
end)
UI.SearchCloseBtn.MouseLeave:Connect(function()
 Anim(UI.SearchCloseBtn, TW.FAST, { BackgroundTransparency = 1 })
 IconEngine.SetColor(UI.SearchCloseIcon, THEME.TextSecondary, true)
end)
UI.SearchCloseBtn.MouseButton1Click:Connect(function() CloseSearchOverlay(false) end)
UI.SearchClearBtn.MouseEnter:Connect(function() Anim(UI.SearchClearBtn, TW.FAST, { BackgroundColor3 = THEME.CardHover, TextColor3 = THEME.TextPrimary }) end)
UI.SearchClearBtn.MouseLeave:Connect(function() Anim(UI.SearchClearBtn, TW.FAST, { BackgroundColor3 = THEME.Elevated, TextColor3 = THEME.TextSecondary }) end)
UI.SearchClearBtn.MouseButton1Click:Connect(function()
 UI.SearchInput.Text = ""; SyncSearchButtonState(true)
 if UIState.isSearchOpen and UI.SearchInput and UI.SearchInput.Parent then UI.SearchInput:CaptureFocus() end
end)
UI.SearchInput.Focused:Connect(function()
 Anim(UI.SearchStroke, TW.FAST, { Color = THEME.Accent, Transparency = 0.1 })
 IconEngine.SetColor(UI.SearchIcon, THEME.Accent, true)
end)
UI.SearchInput.FocusLost:Connect(function(enterPressed)
 Anim(UI.SearchStroke, TW.FAST, { Color = THEME.BorderBright, Transparency = 0.25 })
 if enterPressed and UIState.isSearchOpen then CloseSearchOverlay(false) end
end)

UI.TopBarSearchSep = CreateTopBarDivider("TopBarSearchSep", 216)
UI.TopBarGamesBtn, UI.TopBarGamesIcon, UI.TopBarGamesStroke = CreateTopBarSystemButton("TopBarGamesBtn", "Supported Games", "games", 182, "Supported Games")
UI.TopBarEmotesBtn, UI.TopBarEmotesIcon, UI.TopBarEmotesStroke = CreateTopBarSystemButton("TopBarEmotesBtn", "Emotes", "emotes", 150, "Emotes")
UI.TopBarSettingsBtn, UI.TopBarSettingsIcon, UI.TopBarSettingsStroke = CreateTopBarSystemButton("TopBarSettingsBtn", "Settings", "gear", 118, "Settings")
UI.TopBarControlSep = CreateTopBarDivider("TopBarControlSep", 110)

local function CreateWindowControl(name, iconName, rightOffset, isDanger)
 local btn = Instance.new("TextButton")
 btn.Name = name; btn.Parent = UI.TopBar; btn.BackgroundColor3 = THEME.Card; btn.BackgroundTransparency = 1
 btn.AnchorPoint = Vector2.new(1, 0.5); btn.Position = UDim2.new(1, -rightOffset, 0.5, 0); btn.Size = UDim2.new(0, 28, 0, 28)
 btn.Text = ""; btn.AutoButtonColor = false; btn.ZIndex = 7
 MkCorner(btn, 6)
 local st = Instance.new("UIStroke"); st.Color = isDanger and THEME.Danger or THEME.BorderBright; st.Thickness = 1; st.Transparency = 1; st.Parent = btn
 local ic = IconEngine.Create(iconName, btn, 12, THEME.TextSecondary, 8); ic.AnchorPoint = Vector2.new(0.5, 0.5); ic.Position = UDim2.new(0.5, 0, 0.5, 0)
 btn.MouseEnter:Connect(function()
 Anim(btn, TW.FAST, { BackgroundTransparency = 0, BackgroundColor3 = isDanger and THEME.DangerSurface or THEME.CardHover })
 Anim(st, TW.FAST, { Transparency = isDanger and 0.25 or 0.5 })
 IconEngine.SetColor(ic, isDanger and THEME.Danger or THEME.TextPrimary, true)
 end)
 btn.MouseLeave:Connect(function()
 Anim(btn, TW.FAST, { BackgroundTransparency = 1 })
 Anim(st, TW.FAST, { Transparency = 1 })
 IconEngine.SetColor(ic, THEME.TextSecondary, true)
 end)
 return btn, ic, st
end

UI.MinimizeBtn, UI.MinimizeIcon, UI.MinimizeStroke = CreateWindowControl("MinimizeBtn", "minimize", 76, false)
UI.MaximizeBtn, UI.MaximizeIcon, UI.MaximizeStroke = CreateWindowControl("MaximizeBtn", "maximize", 44, false)
UI.CloseBtn, UI.CloseIcon, UI.CloseStroke = CreateWindowControl("CloseBtn", "close", 12, true)
UI.MinimizeBtn.MouseButton1Click:Connect(ToggleGuiState)
UI.CloseBtn.MouseButton1Click:Connect(ToggleGuiState)
UpdateResponsiveTopBar = function()
 if UI.TopBarBrand then
 local topW = UI.TopBar.AbsoluteSize.X
 UI.TopBarBrand.Size = UDim2.new(1, -276, 1, 0)
 if UI.TopBarBrandSub then UI.TopBarBrandSub.Visible = (topW >= 420) end
 end
end

local TWEEN_MAXIMIZE = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local function computeNormalTargetScale()
 local vp = GetViewportSize()
 local avW, avH = math.max(vp.X - 28, 1), math.max(vp.Y - 36, 1)
 local rW = math.max(UIState.savedSize.X.Offset, CFG.MIN_W)
 local rH = math.max(UIState.savedSize.Y.Offset, CFG.MIN_H)
 return math.clamp(math.min(avW / rW, avH / rH), 0.38, 1)
end
local function animateMaximizeIcon(iconName, rotFrom)
 AnimState.maxSeq = AnimState.maxSeq + 1
 local mySeq = AnimState.maxSeq
 local old = UI.MaximizeIcon
 if UIState.animationsDisabled then
 if old and old.Parent then old:Destroy() end
 local ni = IconEngine.Create(iconName, UI.MaximizeBtn, 12, THEME.TextPrimary, 8)
 ni.AnchorPoint = Vector2.new(0.5, 0.5); ni.Position = UDim2.new(0.5, 0, 0.5, 0)
 UI.MaximizeIcon = ni
 return
 end
 if old and old.Parent then
 local sc = old:FindFirstChildWhichIsA("UIScale") or Instance.new("UIScale", old)
 Anim(sc, TW.FAST, { Scale = 0.55 })
 Anim(old, TW.FAST, { Rotation = -rotFrom * 0.6 })
 task.delay(0.11, function() if old and old.Parent then old:Destroy() end end)
 end
 local ni = IconEngine.Create(iconName, UI.MaximizeBtn, 12, THEME.TextPrimary, 8)
 ni.AnchorPoint = Vector2.new(0.5, 0.5); ni.Position = UDim2.new(0.5, 0, 0.5, 0); ni.Rotation = rotFrom
 local ns = Instance.new("UIScale"); ns.Scale = 0.6; ns.Parent = ni; UI.MaximizeIcon = ni
 task.delay(old and 0.04 or 0, function()
 if mySeq ~= AnimState.maxSeq or not ni.Parent then return end
 Anim(ns, TW.SPRING, { Scale = 1 }); Anim(ni, TW.SMOOTH, { Rotation = 0 })
 end)
end

UI.MaximizeBtn.MouseButton1Click:Connect(function()
 for _, tw in ipairs(AnimState.maxTweens) do pcall(function() tw:Cancel() end) end
 table.clear(AnimState.maxTweens)
 local gSize, gPos, gScale, nextIc, rotDir
 if UIState.isMaximized then
 UIState.isMaximized = false
 gSize, gPos = UIState.savedSize, UIState.savedPos
 UIState.targetScale = computeNormalTargetScale()
 gScale, nextIc, rotDir = UIState.targetScale, "maximize", -90
 else
 UIState.isMaximized = true
 local vp = GetViewportSize()
 gSize = UDim2.new(0, math.max(vp.X - 24, CFG.MIN_W), 0, math.max(vp.Y - 24, CFG.MIN_H))
 gPos, gScale, nextIc, rotDir = UDim2.new(0.5, 0, 0.5, 0), 1, "restore", 90
 end
 animateMaximizeIcon(nextIc, rotDir)
 if UIState.animationsDisabled then
 UI.MainFrame.Size = gSize; UI.MainFrame.Position = gPos; UI.UIScale.Scale = gScale
 if Winter3D and Winter3D.UpdateGiftLayout then Winter3D.UpdateGiftLayout() end
 UpdateResponsiveTopBar()
 return
 end
 local t1 = RawTweenService:Create(UI.MainFrame, TWEEN_MAXIMIZE, { Size = gSize, Position = gPos })
 local t2 = RawTweenService:Create(UI.UIScale, TWEEN_MAXIMIZE, { Scale = gScale })
 table.insert(AnimState.maxTweens, t1); table.insert(AnimState.maxTweens, t2)
 t1:Play(); t2:Play()
 t1.Completed:Connect(function()
 if Winter3D and Winter3D.UpdateGiftLayout then Winter3D.UpdateGiftLayout() end
 UpdateResponsiveTopBar()
 end)
end)

-- [ MAIN PAGE CONTENT AREA ]
UI.ContentFrame = Instance.new("Frame")
UI.ContentFrame.Name = "ContentFrame"; UI.ContentFrame.Parent = UI.MainFrame; UI.ContentFrame.BackgroundTransparency = 1
UI.ContentFrame.BorderSizePixel = 0; UI.ContentFrame.Position = UDim2.new(0, CFG.SIDEBAR_W, 0, CFG.HEADER_H)
UI.ContentFrame.Size = UDim2.new(1, -CFG.SIDEBAR_W, 1, -CFG.HEADER_H); UI.ContentFrame.ZIndex = 3
UI.ContentBg = CreateCornerSafeSurface(UI.ContentFrame, THEME.Canvas, CFG.RADIUS, { TL = false, TR = false, BL = false, BR = true }, 2)

UI.PageHeaderBlock = Instance.new("Frame"); UI.PageHeaderBlock.Parent = UI.ContentFrame; UI.PageHeaderBlock.BackgroundTransparency = 1
UI.PageHeaderBlock.Position = UDim2.new(0, 22, 0, 16); UI.PageHeaderBlock.Size = UDim2.new(1, -44, 0, 26); UI.PageHeaderBlock.ZIndex = 4
UI.PageTitleLabel = Instance.new("TextLabel"); UI.PageTitleLabel.Name = "PageTitleLabel"; UI.PageTitleLabel.Parent = UI.PageHeaderBlock
UI.PageTitleLabel.BackgroundTransparency = 1; UI.PageTitleLabel.Position = UDim2.new(0, 0, 0, 0); UI.PageTitleLabel.Size = UDim2.new(1, 0, 0, 26)
UI.PageTitleLabel.Font = Enum.Font.GothamBold; UI.PageTitleLabel.Text = "Races"; UI.PageTitleLabel.TextColor3 = THEME.TextPrimary
UI.PageTitleLabel.TextSize = 21; UI.PageTitleLabel.TextXAlignment = Enum.TextXAlignment.Left; UI.PageTitleLabel.ZIndex = 5

UI.PageScroll = Instance.new("ScrollingFrame"); UI.PageScroll.Name = "PageScroll"; UI.PageScroll.Parent = UI.ContentFrame
UI.PageScroll.BackgroundTransparency = 1; UI.PageScroll.BorderSizePixel = 0; UI.PageScroll.Position = UDim2.new(0, 22, 0, 54)
UI.PageScroll.Size = UDim2.new(1, -34, 1, -68); UI.PageScroll.CanvasSize = UDim2.new(0, 0, 0, 0); UI.PageScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.PageScroll.ScrollBarThickness = 3; UI.PageScroll.ScrollBarImageColor3 = THEME.BorderBright; UI.PageScroll.ZIndex = 4
do
 local l = Instance.new("UIListLayout"); l.Parent = UI.PageScroll; l.SortOrder = Enum.SortOrder.LayoutOrder; l.Padding = UDim.new(0, 8)
 local p = Instance.new("UIPadding"); p.Parent = UI.PageScroll; p.PaddingTop = UDim.new(0, 2); p.PaddingBottom = UDim.new(0, 14); p.PaddingRight = UDim.new(0, 10)
end

-- [ TAB REGISTRY & DOCK/LAYOUT ENGINE ]
local toggleStates, apiToggleKeys, pendingSavedToggleStates = {}, {}, {}
local dropdownStore = { values = {}, pending = {} }
for k, en in pairs(type(loadedSettings.Toggles) == "table" and loadedSettings.Toggles or {}) do
 if type(k) == "string" and en == true then toggleStates[k] = true; pendingSavedToggleStates[k] = true end
end
for k, v in pairs(type(loadedSettings.Dropdowns) == "table" and loadedSettings.Dropdowns or {}) do
 local vt = type(v); if type(k) == "string" and (vt == "string" or vt == "number" or vt == "boolean" or vt == "table") then dropdownStore.pending[k] = v end
end
for k, v in pairs(type(loadedSettings.Sliders) == "table" and loadedSettings.Sliders or {}) do if type(k) == "string" and type(v) == "number" then ConfigStore.pendingSliders[k] = v end end
for k, v in pairs(type(loadedSettings.Inputs) == "table" and loadedSettings.Inputs or {}) do if type(k) == "string" and type(v) == "string" then ConfigStore.pendingInputs[k] = v end end
for k, v in pairs(type(loadedSettings.Keybinds) == "table" and loadedSettings.Keybinds or {}) do if type(k) == "string" and type(v) == "string" then ConfigStore.pendingKeybinds[k] = v end end
for k, v in pairs(type(loadedSettings.Colors) == "table" and loadedSettings.Colors or {}) do if type(k) == "string" and type(v) == "string" then ConfigStore.pendingColors[k] = v end end

local navItems = {}
local GamesEngine = nil
local ShowPage, ApplyTheme, SetTransparentBackground, ApplyTabsLayout, SetTabsPosition, SetTabsWidth, ToggleGamesPanel

local function GetContentBounds()
 local pos = UIState.tabsPosition
 if pos == "Right" then
 local w = UIState.tabsWidth
 return UDim2.new(0, 0, 0, CFG.HEADER_H), UDim2.new(1, -w, 1, -CFG.HEADER_H)
 elseif pos == "Top" then
 return UDim2.new(0, 0, 0, CFG.HEADER_H + CFG.HORIZ_H), UDim2.new(1, 0, 1, -(CFG.HEADER_H + CFG.HORIZ_H))
 elseif pos == "Bottom" then
 return UDim2.new(0, 0, 0, CFG.HEADER_H), UDim2.new(1, 0, 1, -(CFG.HEADER_H + CFG.HORIZ_H))
 end
 local w = UIState.tabsWidth
 return UDim2.new(0, w, 0, CFG.HEADER_H), UDim2.new(1, -w, 1, -CFG.HEADER_H)
end

local function SetFloatingPillPosition(posName, silent)
 UIState.floatingPillPosition = ResolveFloatingPillPosition(posName)
 ApplyFloatingPillLayout(true)
 if not silent then
 ShowNotification("Toggle button moved to " .. UIState.floatingPillPosition .. ".", "Settings", THEME.Success, "bell")
 if SaveSettings then SaveSettings() end
 end
end

local saveWarningShown = false
SaveSettings = function()
 if not (SettingsModule and type(SettingsModule.Save) == "function") then
 if not saveWarningShown then saveWarningShown = true; warn("[YanzHub] settings.lua unavailable.") end
 return false
 end
 local winterState = (Winter3D and type(Winter3D.GetState) == "function") and Winter3D.GetState() or {
 GiftBoxCount = initialGiftBoxCount, GiftBoxPosition = initialGiftBoxPosition,
 }
 return SettingsModule.Save({
 HttpService = HttpService, executionEnv = executionEnv,
 writefile = Assets.writefile, readfile = Assets.readfile,
 settingsFile = Assets.SETTINGS_FILE, cacheKey = Assets.SETTINGS_CACHE_KEY,
 pendingSavedToggleStates = pendingSavedToggleStates, apiToggleKeys = apiToggleKeys, toggleStates = toggleStates,
 pendingDropdowns = dropdownStore.pending, dropdownValues = dropdownStore.values,
 pendingSliders = ConfigStore.pendingSliders, sliders = ConfigStore.sliders,
 pendingInputs = ConfigStore.pendingInputs, inputs = ConfigStore.inputs,
 pendingKeybinds = ConfigStore.pendingKeybinds, keybinds = ConfigStore.keybinds,
 pendingColors = ConfigStore.pendingColors, colors = ConfigStore.colors,
 customThemesStore = customThemesStore, currentThemeName = UIState.themeName,
 transparentBgEnabled = UIState.transparentBg, notificationsDisabled = UIState.notificationsDisabled, animationsDisabled = UIState.animationsDisabled,
 removeFogEnabled = UIState.removeFog, fullBrightEnabled = UIState.fullBright, fpsBoostEnabled = UIState.fpsBoost, blackScreenEnabled = UIState.blackScreen,
 windowToggleKey = UIState.windowToggleKey, floatingPillPosition = UIState.floatingPillPosition,
 notificationPosition = UIState.notificationPosition,
 tabsPosition = UIState.tabsPosition, tabsWidth = UIState.tabsWidth, isSidebarCollapsed = UIState.isSidebarCollapsed,
 winterState = winterState,
 })
end

local function EnsureWinter3D()
 if Winter3D then return Winter3D end
 local factory = Assets.CompileModule(ModUrl("winter3d.lua"), "@YanzHubWinter3D")
 if type(factory) == "function" then
  local ok, mod = pcall(factory, {
   RunService = RunService, THEME = THEME, THEMES = THEMES,
   WINDOW_RADIUS = CFG.RADIUS, DEFAULT_WIDTH = CFG.DEF_W, DEFAULT_HEIGHT = CFG.DEF_H,
   UI = UI, YanzHubUI = YanzHubUI, Notify = ShowNotification,
   SaveSettings = function() if SaveSettings then SaveSettings() end end,
   TrackConnection = TrackConnection, GetViewportSize = GetViewportSize,
   ResolveThemeName = ResolveThemeName, ResolveGiftBoxPosition = ResolveGiftBoxPosition,
   GetCurrentThemeName = function() return UIState.themeName end,
   IsGuiVisible = function() return UIState.isGuiVisible and UI.MainFrame.Visible end,
   InitialGiftBoxCount = initialGiftBoxCount, InitialGiftBoxPosition = initialGiftBoxPosition,
  })
  if ok and mod then
   Winter3D = mod
  elseif not ok then
   warn("[YANZ Loader] winter3d init error: " .. tostring(mod))
  end
 end
 return Winter3D
end

local tabContext = {
 Notify = ShowNotification,
 OpenTab = function(t) if ShowPage then ShowPage(t) end end,
 OpenGames = function() if ToggleGamesPanel then ToggleGamesPanel(true) end end,
 GetToggle = function(tab, item) return toggleStates[tab .. ":" .. item] == true end,
 GetTheme = function() return UIState.themeName end,
 SetTheme = function(t) if ApplyTheme then ApplyTheme(t, true) end end,
 SetTransparentBackground = function(e) if SetTransparentBackground then SetTransparentBackground(e) end end,
 AreNotificationsDisabled = function() return UIState.notificationsDisabled end,
 SetNotificationsDisabled = function(d) SetNotificationsDisabled(d) end,
 AreAnimationsDisabled = function() return UIState.animationsDisabled end,
 SetAnimationsDisabled = function(d) SetAnimationsDisabled(d) end,
 SetRemoveFogEnabled = function(e) SetRemoveFogEnabled(e) end,
 SetFullBrightEnabled = function(e) SetFullBrightEnabled(e) end,
 SetFpsBoostEnabled = function(e) SetFpsBoostEnabled(e) end,
 SetBlackScreenEnabled = function(e) SetBlackScreenEnabled(e) end,
 GetTabsPosition = function() return UIState.tabsPosition end,
 SetTabsPosition = function(p) if SetTabsPosition then SetTabsPosition(p, false) end end,
 GetTabsWidth = function() return UIState.tabsWidth end,
 SetTabsWidth = function(w) if SetTabsWidth then SetTabsWidth(w, false) end end,
 GetFloatingPillPosition = function() return UIState.floatingPillPosition end,
 SetFloatingPillPosition = function(p) SetFloatingPillPosition(p, false) end,
 GetNotificationPosition = function() return UIState.notificationPosition end,
 SetNotificationPosition = function(p) SetNotificationPosition(p, false) end,
 SetSnowBankEnabled = function(e) if e or Winter3D then local w = EnsureWinter3D(); if w then w.SetSnowBankEnabled(e) end end end,
 SetSnowfallEnabled = function(e) if e or Winter3D then local w = EnsureWinter3D(); if w then w.SetSnowfallEnabled(e) end end end,
 SetSnowmanEnabled = function(e) if e or Winter3D then local w = EnsureWinter3D(); if w then w.SetSnowmanEnabled(e) end end end,
 SetSnowBorderEnabled = function(e) if e or Winter3D then local w = EnsureWinter3D(); if w then w.SetSnowBorderEnabled(e) end end end,
 SetGiftBoxesEnabled = function(e) if e or Winter3D then local w = EnsureWinter3D(); if w then w.SetGiftBoxesEnabled(e) end end end,
 GetGiftBoxCount = function() return (Winter3D and Winter3D.GetGiftBoxCount and Winter3D.GetGiftBoxCount()) or initialGiftBoxCount end,
 SetGiftBoxCount = function(c) initialGiftBoxCount = math.clamp(math.floor((tonumber(c) or 3) + 0.5), 1, 3); if Winter3D then Winter3D.SetGiftBoxCount(c) elseif SaveSettings then SaveSettings() end end,
 GetGiftBoxPosition = function() return (Winter3D and Winter3D.GetGiftBoxPosition and Winter3D.GetGiftBoxPosition()) or initialGiftBoxPosition end,
 SetGiftBoxPosition = function(p) initialGiftBoxPosition = ResolveGiftBoxPosition(p); if Winter3D then Winter3D.SetGiftBoxPosition(p) elseif SaveSettings then SaveSettings() end end,
}

CreateNavSectionTitle("Modules", 1)
do
 for _, tabKey in ipairs(TAB_ORDER) do
  local builder = TabModules[tabKey]
  if type(builder) == "function" then
   local tc = builder(tabContext)
   RegisteredTabs[tc.Name] = tc
   if tc.Group ~= "System" and not PERMANENT_SYSTEM_TABS[tc.Name] then
    table.insert(navItems, CreateNavItem(tc.Name, tc.Icon, tc.Order))
   end
  end
 end
 for tabName, tc in pairs(RegisteredTabs) do
  for _, item in ipairs(tc.Items or {}) do
   if item.toggle == true and type(item.title) == "string" then
    local k = tabName .. ":" .. item.title
    toggleStates[k] = nil; pendingSavedToggleStates[k] = nil
   end
  end
 end
end

local function ClearPageRows()
 for _, child in ipairs(UI.PageScroll:GetChildren()) do
 if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("TextButton") then child:Destroy() end
 end
 UIState.keybindLabel = nil
end

local function CreateSectionHeader(text, order)
 local wrap = Instance.new("Frame"); wrap.Name = "Section_" .. text; wrap.LayoutOrder = order; wrap.Parent = UI.PageScroll
 wrap.BackgroundTransparency = 1; wrap.Size = UDim2.new(1, 0, 0, 26); wrap.ZIndex = 5
 local lbl = Instance.new("TextLabel"); lbl.Parent = wrap; lbl.BackgroundTransparency = 1; lbl.Position = UDim2.new(0, 2, 0, 6)
 lbl.Size = UDim2.new(0, 200, 0, 16); lbl.Font = Enum.Font.GothamBold; lbl.Text = string.upper(text)
 lbl.TextColor3 = THEME.TextMuted; lbl.TextSize = 10; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 6
 local line = Instance.new("Frame"); line.Parent = wrap; line.BackgroundColor3 = THEME.Border; line.BorderSizePixel = 0
 line.Position = UDim2.new(0, 0, 1, -1); line.Size = UDim2.new(1, 0, 0, 1); line.ZIndex = 5
end

local RenderCurrentPage
local ControlsLib = {}
do
 local ctrlFactory = preloadedSources.controls
 if type(ctrlFactory) ~= "function" then
  ctrlFactory = Assets.CompileModule(ModUrl("controls.lua"), "@YanzHubControls")
  preloadedSources.controls = ctrlFactory
 end
 if type(ctrlFactory) == "function" then
  local ok, built = pcall(ctrlFactory, {
   TweenService = TweenService, UserInputService = UserInputService, THEME = THEME, THEMES = THEMES, THEME_ORDER = THEME_ORDER,
   WINDOW_RADIUS = CFG.RADIUS, UI = UI, UIState = UIState, ConfigStore = ConfigStore,
   dropdownStore = dropdownStore, toggleStates = toggleStates, apiToggleKeys = apiToggleKeys, customThemesStore = customThemesStore,
   SaveSettings = function() if SaveSettings then SaveSettings() end end, Notify = ShowNotification,
   GetCardTransparency = GetCardTransparency, BuildCustomThemePalette = BuildCustomThemePalette,
   Color3ToHex = Color3ToHex, HexToColor3 = HexToColor3,
   ApplyTheme = function(n, notify, skip) if ApplyTheme then ApplyTheme(n, notify, skip) end end,
   RenderCurrentPage = function(q) if RenderCurrentPage then RenderCurrentPage(q) end end,
   GetIconEngine = function() return IconEngine end, Anim = Anim,
   TWEEN_FAST = TW.FAST, TWEEN_SMOOTH = TW.SMOOTH, TWEEN_SPRING = TW.SPRING, TWEEN_TOGGLE = TW.TOGGLE,
  })
  if ok and type(built) == "table" then
   ControlsLib = built
  else
   warn("[YanzHub] controls.lua init failed: " .. tostring(built))
  end
 else
  warn("[YanzHub] controls.lua unavailable; controls cannot render.")
 end
end

RenderCurrentPage = function(filterQuery)
 ClearPageRows()
 UI.PageScroll.CanvasPosition = Vector2.new(0, 0)
 local q = string.lower(filterQuery or "")
 local tc = RegisteredTabs[UIState.activePage]
 local defs = (tc and tc.Items) or {}
 if #defs > 0 and type(ControlsLib.CreateFeatureRow) ~= "function" then
  local errLbl = Instance.new("TextLabel"); errLbl.Parent = UI.PageScroll; errLbl.BackgroundTransparency = 1; errLbl.Size = UDim2.new(1, 0, 0, 64)
  errLbl.Font = Enum.Font.GothamMedium; errLbl.TextWrapped = true
  errLbl.Text = "Controls module unavailable — please re-execute script."
  errLbl.TextColor3 = THEME.Warning or THEME.TextMuted; errLbl.TextSize = 12; errLbl.ZIndex = 5
  return
 end
 local shown = 0
 for order, def in ipairs(defs) do
 if def.section then
 if q == "" then CreateSectionHeader(def.section, order) end
 elseif def.themeGrid then
 if q == "" or string.find(string.lower(def.title or ""), q, 1, true) or string.find(string.lower(def.description or ""), q, 1, true) then
  if ControlsLib.CreateThemeAppearanceCard then ControlsLib.CreateThemeAppearanceCard(def, order) end
  shown = shown + 1
 end
 elseif def.iconGrid then
  if ControlsLib.CreateIconGridCard then ControlsLib.CreateIconGridCard(def, order, filterQuery) end
  shown = shown + 1
 elseif def.divider then
 if q == "" and ControlsLib.CreateFeatureRow then ControlsLib.CreateFeatureRow(def, order) end
 else
 if q == "" or string.find(string.lower(def.title or ""), q, 1, true) or string.find(string.lower(def.description or ""), q, 1, true) then
  if ControlsLib.CreateFeatureRow then ControlsLib.CreateFeatureRow(def, order) end
  shown = shown + 1
 end
 end
 end
 if shown == 0 and q ~= "" then
 local empty = Instance.new("TextLabel"); empty.Parent = UI.PageScroll; empty.BackgroundTransparency = 1; empty.Size = UDim2.new(1, 0, 0, 64)
 empty.Font = Enum.Font.GothamMedium; empty.Text = 'No features matching "' .. filterQuery .. '"'
 empty.TextColor3 = THEME.TextMuted; empty.TextSize = 12; empty.ZIndex = 5
 end
end

local function SetSidebarSelection(targetName)
 UIState.currentSidebarTarget = targetName
 local pos = UIState.tabsPosition
 local isHoriz = (pos == "Top" or pos == "Bottom")
 for _, item in ipairs(navItems) do
 local selected = (item.Name == targetName)
 item.Button:SetAttribute("Selected", selected)
 Anim(item.Button, TW.FAST, {
 BackgroundTransparency = selected and (UIState.transparentBg and 0.24 or 0) or 1,
 BackgroundColor3 = selected and THEME.ActiveTab or THEME.Sidebar,
 })
 Anim(item.Stroke, TW.FAST, { Color = THEME.Border, Transparency = selected and 0.15 or 1 })
 if isHoriz then
 Anim(item.ActiveBar, TW.SMOOTH, {
  BackgroundColor3 = THEME.Accent,
  Size = selected and UDim2.new(0, 18, 0, 2) or UDim2.new(0, 0, 0, 2),
 })
 else
 Anim(item.ActiveBar, TW.SMOOTH, {
  BackgroundColor3 = THEME.Accent,
  Size = selected and UDim2.new(0, 3, 0, 16) or UDim2.new(0, 3, 0, 0),
 })
 end
 Anim(item.Label, TW.FAST, { TextColor3 = selected and THEME.TextPrimary or THEME.TextSecondary })
 if type(item.TintIcon) == "function" then item.TintIcon(selected and THEME.Accent or THEME.TextSecondary, true) end
 end
 for _, item in ipairs(topBarSystemItems) do
 local selected = (item.Name == targetName)
 item.Button:SetAttribute("Selected", selected)
 Anim(item.Button, TW.FAST, {
 BackgroundTransparency = selected and (UIState.transparentBg and 0.24 or 0) or 1,
 BackgroundColor3 = selected and THEME.ActiveTab or THEME.CardHover,
 })
 Anim(item.Stroke, TW.FAST, { Color = selected and THEME.Accent or THEME.BorderBright, Transparency = selected and 0.25 or 1 })
 if item.ActiveBar then
 Anim(item.ActiveBar, TW.SMOOTH, { BackgroundColor3 = THEME.Accent, Size = selected and UDim2.new(0, 14, 0, 2) or UDim2.new(0, 0, 0, 2) })
 end
 IconEngine.SetColor(item.Icon, selected and THEME.Accent or THEME.TextSecondary, true)
 end
end

-- [ LAZY MODULES FOR SUPPORTED GAMES & EMOTES ]
local function EnsureGames()
 if GamesEngine then return GamesEngine end
 local factory = Assets.CompileModule(ModUrl("games.lua"), "@YanzHubGames")
 if type(factory) == "function" then
 local ok, res = pcall(factory, {
 TweenService = TweenService, HttpService = HttpService, THEME = THEME, UI = UI, UIState = UIState,
 Assets = Assets, GetCardTransparency = GetCardTransparency, GetIconEngine = function() return IconEngine end,
 Notify = ShowNotification, CloseSearchOverlay = CloseSearchOverlay, SetSidebarSelection = SetSidebarSelection,
 EmotesIntegration = EmotesIntegration, GetContentBounds = GetContentBounds, Anim = Anim,
 TWEEN_FAST = TW.FAST, TWEEN_SMOOTH = TW.SMOOTH,
 })
 if ok and type(res) == "table" then GamesEngine = res else warn("[YanzHub] games.lua init failed: " .. tostring(res)) end
 end
 return GamesEngine
end

ToggleGamesPanel = function(forceState)
 if not GamesEngine and forceState == false then UIState.isGamesPanelOpen = false; return end
 local g = EnsureGames()
 if g and g.Toggle then g.Toggle(forceState) end
end

local emotesUiLoaded = false
local function EnsureEmotesIntegration()
 if emotesUiLoaded then return EmotesIntegration end
 local factory = Assets.CompileModule(ModUrl("emotes-ui.lua"), "@YanzHubEmotesUI")
 if type(factory) == "function" then
 local ok, err = pcall(factory, {
 TweenService = TweenService, UserInputService = UserInputService, THEME = THEME,
 TWEEN_FAST = TW.FAST, TWEEN_TOGGLE = TW.TOGGLE, UI = UI, Assets = Assets,
 Notify = ShowNotification, GetCardTransparency = GetCardTransparency,
 Color3ToHex = Color3ToHex, HexToColor3 = HexToColor3,
 EmotesIntegration = EmotesIntegration, EMOTES_SYSTEM_URL = ModUrl("emotes-system.lua"),
 AreAnimationsDisabled = function() return UIState.animationsDisabled end,
 })
 if ok then emotesUiLoaded = true else warn("[YanzHub] emotes-ui.lua init failed: " .. tostring(err)) end
 end
 return EmotesIntegration
end

ShowPage = function(pageName)
 local tc = RegisteredTabs[pageName]
 if not tc then return end
 if UIState.isSearchOpen and CloseSearchOverlay then CloseSearchOverlay(false) end
 UIState.activePage = pageName
 if UIState.isGamesPanelOpen and ToggleGamesPanel then ToggleGamesPanel(false) end
 UI.PageTitleLabel.Text = tc.Name
 SetSidebarSelection(pageName)
 UI.PageScroll.Visible = (pageName ~= "Emotes")
 if pageName == "Emotes" then EnsureEmotesIntegration() end
 if EmotesIntegration.SetVisible then EmotesIntegration.SetVisible(pageName == "Emotes") end
 RenderCurrentPage(UI.SearchInput.Text)

 local targetPos = UDim2.new(0, 22, 0, 54)
 if UIState.animationsDisabled then
 UI.PageScroll.Position = targetPos
 else
 UI.PageScroll.Position = UDim2.new(0, 22, 0, 64)
 Anim(UI.PageScroll, TW.SMOOTH, { Position = targetPos })
 end
 if pageName == "Emotes" and EmotesIntegration.Load and not _G.YanzHubEmotesActive then
 EmotesIntegration.Load()
 end
end

for _, item in ipairs(navItems) do
 local name = item.Name
 item.Button.MouseButton1Click:Connect(function() ShowPage(name) end)
end

UI.TopBarGamesBtn.MouseButton1Click:Connect(function()
 if UIState.isGamesPanelOpen and UIState.activePage and RegisteredTabs[UIState.activePage] then
 ShowPage(UIState.activePage)
 else
 ToggleGamesPanel(true)
 end
end)
UI.TopBarEmotesBtn.MouseButton1Click:Connect(function() ShowPage("Emotes") end)
UI.TopBarSettingsBtn.MouseButton1Click:Connect(function() ShowPage("Settings") end)

-- [ WATER RIPPLE WAVE ANIMATION + 4-SIDE TABS DOCKING ENGINE ]


local function PlayTabsWaterRipple(fromPos, toPos)
 if UIState.animationsDisabled or not UI.MainFrame or not UI.MainFrame.Parent then return end
 local prevOld = UI.MainFrame:FindFirstChild("TabsWaterRippleOverlay")
 if prevOld then prevOld:Destroy() end

 local ov = Instance.new("Frame")
 ov.Name = "TabsWaterRippleOverlay"
 ov.Parent = UI.MainFrame
 ov.BackgroundTransparency = 1
 ov.BorderSizePixel = 0
 ov.Size = UDim2.new(1, 0, 1, 0)
 ov.ClipsDescendants = true
 ov.ZIndex = 75
 MkCorner(ov, CFG.RADIUS)

 local sP = DockEnum.CENTERS[fromPos] or Vector2.new(0.5, 0.5)
 local eP = DockEnum.CENTERS[toPos] or Vector2.new(0.5, 0.5)
 local mw = math.max(UI.MainFrame.AbsoluteSize.X, CFG.DEF_W)
 local mh = math.max(UI.MainFrame.AbsoluteSize.Y, CFG.DEF_H)
 local angle = math.deg(math.atan2((eP.Y - sP.Y) * mh, (eP.X - sP.X) * mw))

 local wave = Instance.new("Frame")
 wave.Parent = ov
 wave.BackgroundColor3 = THEME.Accent
 wave.BackgroundTransparency = 0.78
 wave.BorderSizePixel = 0
 wave.AnchorPoint = Vector2.new(0.5, 0.5)
 wave.Position = UDim2.fromScale(sP.X, sP.Y)
 wave.Size = UDim2.new(0, 74, 0, math.max(mw, mh) * 1.15)
 wave.Rotation = angle
 wave.ZIndex = 76
 local wg = Instance.new("UIGradient")
 wg.Transparency = NumberSequence.new({
 NumberSequenceKeypoint.new(0, 1),
 NumberSequenceKeypoint.new(0.5, 0.15),
 NumberSequenceKeypoint.new(1, 1),
 })
 wg.Parent = wave

 RawTweenService:Create(wave, TweenInfo.new(0.40, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
 Position = UDim2.fromScale(eP.X, eP.Y),
 BackgroundTransparency = 1,
 }):Play()

 for i = 1, 3 do
 task.delay((i - 1) * 0.07, function()
 if not ov or not ov.Parent then return end
 local ring = Instance.new("Frame")
 ring.Parent = ov
 ring.BackgroundTransparency = 1
 ring.AnchorPoint = Vector2.new(0.5, 0.5)
 ring.Position = UDim2.fromScale(eP.X, eP.Y)
 ring.Size = UDim2.new(0, 22, 0, 22)
 ring.ZIndex = 77
 local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = ring
 local rs = Instance.new("UIStroke")
 rs.Color = THEME.Accent
 rs.Thickness = i == 1 and 2.2 or 1.4
 rs.Transparency = 0.34
 rs.Parent = ring
 local maxD = 260 + i * 110
 local dur = 0.44 + i * 0.08
 RawTweenService:Create(ring, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = UDim2.new(0, maxD, 0, maxD) }):Play()
 RawTweenService:Create(rs, TweenInfo.new(dur, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Transparency = 1 }):Play()
 end)
 end

 local wash = Instance.new("Frame")
 wash.Parent = UI.Sidebar
 wash.BackgroundColor3 = THEME.Accent
 wash.BackgroundTransparency = 0.85
 wash.BorderSizePixel = 0
 wash.Size = UDim2.new(1, 0, 1, 0)
 wash.ZIndex = 9
 RawTweenService:Create(wash, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()

 task.delay(0.75, function()
 if wash and wash.Parent then wash:Destroy() end
 if ov and ov.Parent then ov:Destroy() end
 end)
end

local function SyncSettingsControlState(itemTitle, newVal)
 local st = RegisteredTabs["Settings"]
 if st and type(st.Items) == "table" then
 for _, item in ipairs(st.Items) do
 if item.title == itemTitle then
  if item.dropdown then item.selectedValue = newVal; item.selectedLabel = tostring(newVal)
  elseif item.slider then item.value = newVal; if type(item._renderLive) == "function" then item._renderLive(newVal) end end
 end
 end
 end
end

ApplyTabsLayout = function(animated, playRipple, fromPos)
 local pos = UIState.tabsPosition
 local isHoriz = (pos == "Top" or pos == "Bottom")
 local sideW = isHoriz and 0 or UIState.tabsWidth
 local isIconOnly = (not isHoriz) and (UIState.isSidebarCollapsed or sideW <= 72)
 local doAnim = (animated == true) and (not UIState.animationsDisabled)
 local moveTween = doAnim and TW.FLUID or TweenInfo.new(0)
 local function setP(obj, props)
 if doAnim then RawTweenService:Create(obj, moveTween, props):Play() else for k, v in pairs(props) do obj[k] = v end end
 end

 if playRipple and fromPos and fromPos ~= pos then
 PlayTabsWaterRipple(fromPos, pos)
 end

 if pos == "Left" then
 SetCornerSafeCorners(UI.SidebarBg, { TL = true, TR = false, BL = true, BR = false })
 SetCornerSafeCorners(UI.TopBarBg, { TL = false, TR = true, BL = false, BR = false })
 SetCornerSafeCorners(UI.ContentBg, { TL = false, TR = false, BL = false, BR = true })
 setP(UI.Sidebar, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, sideW, 1, 0) })
 UI.SidebarDivider.Position = UDim2.new(1, -1, 0, 0); UI.SidebarDivider.Size = UDim2.new(0, 1, 1, 0)
 setP(UI.TopBar, { Position = UDim2.new(0, sideW, 0, 0), Size = UDim2.new(1, -sideW, 0, CFG.HEADER_H) })
 elseif pos == "Right" then
 SetCornerSafeCorners(UI.SidebarBg, { TL = false, TR = true, BL = false, BR = true })
 SetCornerSafeCorners(UI.TopBarBg, { TL = true, TR = false, BL = false, BR = false })
 SetCornerSafeCorners(UI.ContentBg, { TL = false, TR = false, BL = true, BR = false })
 setP(UI.Sidebar, { Position = UDim2.new(1, -sideW, 0, 0), Size = UDim2.new(0, sideW, 1, 0) })
 UI.SidebarDivider.Position = UDim2.new(0, 0, 0, 0); UI.SidebarDivider.Size = UDim2.new(0, 1, 1, 0)
 setP(UI.TopBar, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, -sideW, 0, CFG.HEADER_H) })
 elseif pos == "Top" then
 SetCornerSafeCorners(UI.TopBarBg, { TL = true, TR = true, BL = false, BR = false })
 SetCornerSafeCorners(UI.SidebarBg, { TL = false, TR = false, BL = false, BR = false })
 SetCornerSafeCorners(UI.ContentBg, { TL = false, TR = false, BL = true, BR = true })
 setP(UI.TopBar, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, CFG.HEADER_H) })
 setP(UI.Sidebar, { Position = UDim2.new(0, 0, 0, CFG.HEADER_H), Size = UDim2.new(1, 0, 0, CFG.HORIZ_H) })
 UI.SidebarDivider.Position = UDim2.new(0, 0, 1, -1); UI.SidebarDivider.Size = UDim2.new(1, 0, 0, 1)
 else
 SetCornerSafeCorners(UI.TopBarBg, { TL = true, TR = true, BL = false, BR = false })
 SetCornerSafeCorners(UI.ContentBg, { TL = false, TR = false, BL = false, BR = false })
 SetCornerSafeCorners(UI.SidebarBg, { TL = false, TR = false, BL = true, BR = true })
 setP(UI.TopBar, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, CFG.HEADER_H) })
 setP(UI.Sidebar, { Position = UDim2.new(0, 0, 1, -CFG.HORIZ_H), Size = UDim2.new(1, 0, 0, CFG.HORIZ_H) })
 UI.SidebarDivider.Position = UDim2.new(0, 0, 0, 0); UI.SidebarDivider.Size = UDim2.new(1, 0, 0, 1)
 end

 local cPos, cSize = GetContentBounds()
 setP(UI.ContentFrame, { Position = cPos, Size = cSize })
 if UI.GamesPanel then
 setP(UI.GamesPanel, { Size = cSize })
 if UIState.isGamesPanelOpen then setP(UI.GamesPanel, { Position = cPos }) end
 end
 UpdateResponsiveTopBar()

 local showVerticalControls = not isHoriz
 local showProfile = showVerticalControls and (not UIState.hidePlayerProfile)
 UI.BrandHeader.Visible = showVerticalControls
 UI.TopBarBrand.Visible = isHoriz
 UI.SidebarToggleBtn.Visible = showVerticalControls
 UI.ProfileCard.Visible = showProfile

 if isHoriz then
 NavLayout.FillDirection = Enum.FillDirection.Horizontal
 NavLayout.VerticalAlignment = Enum.VerticalAlignment.Center
 NavLayout.Padding = UDim.new(0, 6)
 NavPadding.PaddingLeft = UDim.new(0, 10); NavPadding.PaddingRight = UDim.new(0, 10); NavPadding.PaddingBottom = UDim.new(0, 0)
 UI.NavScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
 UI.NavScroll.ScrollingDirection = Enum.ScrollingDirection.X
 UI.NavScroll.Position = UDim2.new(0, 0, 0, 0)
 UI.NavScroll.Size = UDim2.new(1, pos == "Bottom" and -26 or 0, 1, 0)
 for _, lbl in ipairs(navSectionLabels) do lbl.Visible = false end
 else
 NavLayout.FillDirection = Enum.FillDirection.Vertical
 NavLayout.VerticalAlignment = Enum.VerticalAlignment.Top
 NavLayout.Padding = UDim.new(0, 3)
 NavPadding.PaddingLeft = UDim.new(0, 10); NavPadding.PaddingRight = UDim.new(0, 10); NavPadding.PaddingBottom = UDim.new(0, 10)
 UI.NavScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
 UI.NavScroll.ScrollingDirection = Enum.ScrollingDirection.Y
 UI.NavScroll.Position = UDim2.new(0, 0, 0, 72)
 UI.NavScroll.Size = showProfile and UDim2.new(1, -1, 1, -176) or UDim2.new(1, -1, 1, -124)

 UI.BrandTitle.Visible = not isIconOnly
 UI.BrandAuthor.Visible = not isIconOnly
 setP(UI.LogoBox, { Position = isIconOnly and UDim2.new(0.5, -16, 0.5, -16) or UDim2.new(0, 16, 0.5, -16) })
 for _, lbl in ipairs(navSectionLabels) do
 lbl.Visible = (not isIconOnly) and (lbl:GetAttribute("HiddenByClearDefault") ~= true)
 end

 UI.SidebarToggleLabel.Visible = not isIconOnly
 UI.SidebarToggleArrow.Visible = not isIconOnly
 if isIconOnly then
 UI.SidebarToggleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
 setP(UI.SidebarToggleIcon, { Position = UDim2.new(0.5, 0, 0.5, 0) })
 IconEngine.SetColor(UI.SidebarToggleIcon, THEME.Accent, doAnim)
 UI.SidebarToggleArrow.Rotation = 0
 else
 UI.SidebarToggleIcon.AnchorPoint = Vector2.new(0, 0.5)
 setP(UI.SidebarToggleIcon, { Position = UDim2.new(0, 12, 0.5, 0) })
 IconEngine.SetColor(UI.SidebarToggleIcon, THEME.TextSecondary, doAnim)
 UI.SidebarToggleArrow.Rotation = 180
 end
 setP(UI.SidebarToggleBtn, { Position = showProfile and UDim2.new(0, 10, 1, -98) or UDim2.new(0, 10, 1, -44), Size = UDim2.new(1, -21, 0, 30) })
 UI.PlayerNameLabel.Visible = not isIconOnly
 UI.KeybindHintLabel.Visible = not isIconOnly
 setP(UI.AvatarFrame, { Position = isIconOnly and UDim2.new(0.5, -15, 0.5, -15) or UDim2.new(0, 8, 0.5, -15) })
 end

 for _, item in ipairs(navItems) do
 if item and item.Button and item.Icon then
 if isHoriz then
  local txtW = math.ceil(item.Label.TextBounds.X)
  local btnW = math.clamp(txtW + 46, 86, 168)
  item.Button.Size = UDim2.new(0, btnW, 0, 30)
  item.Label.Visible = true
  item.Label.Position = UDim2.new(0, 32, 0, 0)
  item.Label.Size = UDim2.new(1, -40, 1, 0)
  item.Icon.AnchorPoint = Vector2.new(0, 0.5)
  item.Icon.Position = UDim2.new(0, 10, 0.5, 0)
  item.ActiveBar.AnchorPoint = Vector2.new(0.5, 1)
  item.ActiveBar.Position = UDim2.new(0.5, 0, 1, -1)
 else
  item.Button.Size = UDim2.new(1, 0, 0, 34)
  item.Label.Visible = not isIconOnly
  item.Label.Position = UDim2.new(0, 36, 0, 0)
  item.Label.Size = UDim2.new(1, -46, 1, 0)
  if isIconOnly then
  item.Icon.AnchorPoint = Vector2.new(0.5, 0.5)
  setP(item.Icon, { Position = UDim2.new(0.5, 0, 0.5, 0) })
  else
  item.Icon.AnchorPoint = Vector2.new(0, 0.5)
  setP(item.Icon, { Position = UDim2.new(0, item.DefaultIconX or 12, 0.5, 0) })
  end
  if pos == "Right" then
  item.ActiveBar.AnchorPoint = Vector2.new(1, 0.5); item.ActiveBar.Position = UDim2.new(1, 0, 0.5, 0)
  else
  item.ActiveBar.AnchorPoint = Vector2.new(0, 0.5); item.ActiveBar.Position = UDim2.new(0, 0, 0.5, 0)
  end
 end
 end
 end

 SetSidebarSelection(UIState.currentSidebarTarget)

 if UIState.activePage == "Emotes" and EmotesIntegration.RefreshBrowser then
 if doAnim then
 task.delay(0.28, function()
  if UIState.activePage == "Emotes" and EmotesIntegration.RefreshBrowser then EmotesIntegration.RefreshBrowser() end
 end)
 else
 EmotesIntegration.RefreshBrowser()
 end
 end
end

SetTabsPosition = function(posName, silent)
 local prev = UIState.tabsPosition
 local resolved = ResolveTabsPosition(posName)
 if resolved == prev and not silent then return end
 UIState.tabsPosition = resolved
 SyncSettingsControlState("Tabs Position", resolved)
 ApplyTabsLayout(not silent, not silent, prev)
 if not silent then
 ShowNotification("Tabs moved to " .. resolved .. ".", "Interface", THEME.Accent, "bell")
 if SaveSettings then SaveSettings() end
 end
end


SetTabsWidth = function(widthVal, silent)
 local w = ResolveTabsWidth(widthVal)
 UIState.tabsWidth = w
 UIState.isSidebarCollapsed = (w <= 72)
 if w > 72 then UIState.expandedTabsWidth = w end
 SyncSettingsControlState("Adjust Tabs Width", w)
 if UIState.tabsPosition == "Left" or UIState.tabsPosition == "Right" then
 ApplyTabsLayout(false, false, nil)
 end
 if not silent and SaveSettings then
 AnimState.tabsWidthSeq = AnimState.tabsWidthSeq + 1
 local mySeq = AnimState.tabsWidthSeq
 task.delay(0.32, function()
 if mySeq == AnimState.tabsWidthSeq and SaveSettings then SaveSettings() end
 end)
 end
end

UI.SidebarToggleBtn.MouseButton1Click:Connect(function()
 if UIState.tabsPosition == "Top" or UIState.tabsPosition == "Bottom" then return end
 UIState.isSidebarCollapsed = not UIState.isSidebarCollapsed
 UIState.tabsWidth = UIState.isSidebarCollapsed and CFG.COLLAPSED_W or math.max(UIState.expandedTabsWidth, 120)
 SyncSettingsControlState("Adjust Tabs Width", UIState.tabsWidth)
 ApplyTabsLayout(true, false, nil)
 if SaveSettings then SaveSettings() end
end)

TrackConnection(UI.SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
 if SyncSearchButtonState then SyncSearchButtonState(true) end
 if UIState.isGamesPanelOpen and GamesEngine then GamesEngine.RenderGameCards(UI.SearchInput.Text)
 elseif UIState.activePage == "Emotes" and EmotesIntegration.SetFilter then EmotesIntegration.SetFilter(UI.SearchInput.Text)
 else RenderCurrentPage(UI.SearchInput.Text) end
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
 local resizeStartSize = Vector2.new(CFG.DEF_W, CFG.DEF_H)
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
 ResizeHandleCorner.CornerRadius = UDim.new(0, math.max(CFG.RADIUS - 3, 4))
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
 UI.ResizeSizePill.Text = tostring(CFG.DEF_W) .. " × " .. tostring(CFG.DEF_H)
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
  TweenService:Create(UI.ResizeHandle, TW.FAST, {
   BackgroundColor3 = THEME.CardHover,
   BackgroundTransparency = 0.35
  }):Play()
  IconEngine.SetColor(UI.ResizeGripIcon, THEME.Accent, true)
 end)

 UI.ResizeHandle.MouseLeave:Connect(function()
  if not isResizing then
   TweenService:Create(UI.ResizeHandle, TW.FAST, {BackgroundTransparency = 1}):Play()
   IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, true)
  end
 end)

 local function BeginResize(input)
  if UIState.isMaximized or isDragging then return end
  if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
   isResizing = true
   resizeMoved = false
   resizeStartMouse = Vector2.new(input.Position.X, input.Position.Y)
   resizeStartSize = Vector2.new(UI.MainFrame.Size.X.Offset, UI.MainFrame.Size.Y.Offset)
   resizeStartPos = UI.MainFrame.Position

   TweenService:Create(UI.MainStroke, TW.FAST, {Color = THEME.Accent}):Play()
   TweenService:Create(UI.ResizeHandle, TW.FAST, {
    BackgroundColor3 = THEME.CardHover,
    BackgroundTransparency = 0.15
   }):Play()
   IconEngine.SetColor(UI.ResizeGripIcon, THEME.Accent, true)

   UI.ResizeSizePill.Text = tostring(math.floor(resizeStartSize.X + 0.5)) .. " × " .. tostring(math.floor(resizeStartSize.Y + 0.5))
   UI.ResizeSizePill.Visible = true
   TweenService:Create(UI.ResizeSizePill, TW.FAST, {BackgroundTransparency = 0.08, TextTransparency = 0}):Play()
   TweenService:Create(UI.ResizePillStroke, TW.FAST, {Transparency = 0.2}):Play()
  end
 end

 TrackConnection(UI.ResizeHandle.InputBegan:Connect(BeginResize))

 local dragPending = false

 local function BeginDrag(input)
  if UIState.isMaximized or isResizing then return end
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
   local maxW = math.max(math.floor((viewport.X - 24) / currentScale), CFG.MIN_W)
   local maxH = math.max(math.floor((viewport.Y - 28) / currentScale), CFG.MIN_H)

   local newW = math.clamp(math.floor(resizeStartSize.X + (delta.X / currentScale) + 0.5), CFG.MIN_W, maxW)
   local newH = math.clamp(math.floor(resizeStartSize.Y + (delta.Y / currentScale) + 0.5), CFG.MIN_H, maxH)

   local appliedDx = newW - resizeStartSize.X
   local appliedDy = newH - resizeStartSize.Y

   UIState.savedSize = UDim2.new(0, newW, 0, newH)
   UIState.savedPos = UDim2.new(
    resizeStartPos.X.Scale,
    resizeStartPos.X.Offset + (appliedDx * 0.5),
    resizeStartPos.Y.Scale,
    resizeStartPos.Y.Offset + (appliedDy * 0.5)
   )

   if UIState.isGuiVisible then
    UI.MainFrame.Size = UIState.savedSize
    UI.MainFrame.Position = UIState.savedPos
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
    TweenService:Create(UI.MainStroke, TW.FAST, {Color = THEME.BorderBright}):Play()
   end

   local currentScale = math.max(UI.UIScale.Scale, 0.01)

   if UIState.isGuiVisible then
    UIState.savedPos = UDim2.new(
     dragStartFramePos.X.Scale,
     dragStartFramePos.X.Offset + (delta.X / currentScale),
     dragStartFramePos.Y.Scale,
     dragStartFramePos.Y.Offset + (delta.Y / currentScale)
    )
    UI.MainFrame.Position = UIState.savedPos
   end
  end
 end))

 TrackConnection(UserInputService.InputEnded:Connect(function(input)
  if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
   return
  end

  if isResizing then
   isResizing = false
   TweenService:Create(UI.MainStroke, TW.FAST, {Color = THEME.Border}):Play()
   TweenService:Create(UI.ResizeHandle, TW.FAST, {BackgroundTransparency = 1}):Play()
   IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, true)

   local fadePill = TweenService:Create(UI.ResizeSizePill, TW.FAST, {BackgroundTransparency = 1, TextTransparency = 1})
   TweenService:Create(UI.ResizePillStroke, TW.FAST, {Transparency = 1}):Play()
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
     UIState.savedSize = CFG.DEF_SIZE
     UIState.savedPos = UDim2.new(0.5, 0, 0.5, 0)
     TweenService:Create(UI.MainFrame, TW.SMOOTH, {
      Size = UIState.savedSize,
      Position = UIState.savedPos
     }):Play()
     UpdateAutoScaler()
     ShowNotification("Window size reset to " .. tostring(CFG.DEF_W) .. " × " .. tostring(CFG.DEF_H) .. ".", "Display")
    else
     lastResizeClickTime = now
    end
   end
  elseif isDragging or dragPending then
   dragPending = false
   if isDragging then
    isDragging = false
    TweenService:Create(UI.MainStroke, TW.FAST, {Color = THEME.Border}):Play()
   end
  end
 end))
end

-- [ LIVE THEME & TRANSPARENT BACKGROUND ENGINE ]
local function SyncWindowSurfaces(animated)
 local isGlass = UIState.transparentBg
 local cardAlpha = GetCardTransparency(false)
 local surfAlpha = isGlass and 1 or 0
 local mainAlpha = isGlass and 0.28 or 0
 local mainColor = isGlass and THEME.Canvas or THEME.Sidebar
 local function applyP(obj, props)
 if animated then Anim(obj, TW.SMOOTH, props) else for k, v in pairs(props) do obj[k] = v end end
 end

 applyP(UI.MainFrame, { BackgroundColor3 = mainColor, BackgroundTransparency = mainAlpha })
 applyP(UI.MainStroke, { Color = THEME.Border })
 applyP(UI.TopSpecular, { BackgroundColor3 = THEME.Accent, BackgroundTransparency = THEME.SpecularAlpha })

 UpdateCornerSafeSurface(UI.SidebarBg, THEME.Sidebar, animated, surfAlpha)
 UpdateCornerSafeSurface(UI.TopBarBg, THEME.TopBar, animated, surfAlpha)
 UpdateCornerSafeSurface(UI.ContentBg, THEME.Canvas, animated, surfAlpha)

 applyP(UI.FloatingPill, { BackgroundColor3 = THEME.Void, BackgroundTransparency = isGlass and 0.22 or 0 })
 applyP(UI.PillStroke, { Color = THEME.BorderBright })
 applyP(UI.PillText, { TextColor3 = THEME.TextPrimary })

 applyP(UI.SidebarDivider, { BackgroundColor3 = THEME.Border })
 applyP(UI.BrandTitle, { TextColor3 = THEME.TextPrimary })
 applyP(UI.BrandAuthor, { TextColor3 = THEME.TextMuted })
 applyP(UI.BrandBottomLine, { BackgroundColor3 = THEME.Border })
 if UI.TopBarBrandTitle then applyP(UI.TopBarBrandTitle, { TextColor3 = THEME.TextPrimary }) end
 if UI.TopBarBrandSub then applyP(UI.TopBarBrandSub, { TextColor3 = THEME.TextMuted }) end
 UI.NavScroll.ScrollBarImageColor3 = THEME.BorderBright
 for _, lbl in ipairs(navSectionLabels) do applyP(lbl, { TextColor3 = THEME.TextMuted }) end

 applyP(UI.SidebarToggleBtn, { BackgroundColor3 = THEME.Card, BackgroundTransparency = cardAlpha })
 applyP(UI.SidebarToggleStroke, { Color = THEME.Border })
 applyP(UI.SidebarToggleLabel, { TextColor3 = THEME.TextSecondary })
 IconEngine.SetColor(UI.SidebarToggleIcon, UIState.isSidebarCollapsed and THEME.Accent or THEME.TextSecondary, animated)
 IconEngine.SetColor(UI.SidebarToggleArrow, THEME.TextMuted, animated)

 applyP(UI.ProfileCard, { BackgroundColor3 = THEME.Card, BackgroundTransparency = cardAlpha })
 applyP(UI.ProfileStroke, { Color = THEME.Border })
 applyP(UI.AvatarFrame, { BackgroundColor3 = THEME.Elevated })
 applyP(UI.OnlineDot, { BackgroundColor3 = THEME.Success })
 applyP(UI.OnlineDotStroke, { Color = THEME.Card })
 applyP(UI.PlayerNameLabel, { TextColor3 = THEME.TextPrimary })
 applyP(UI.KeybindHintLabel, { TextColor3 = THEME.TextMuted })

 applyP(UI.TopBarDivider, { BackgroundColor3 = THEME.Border })
 if UI.TopBarControlSep then applyP(UI.TopBarControlSep, { BackgroundColor3 = THEME.Border }) end
 if UI.TopBarSearchSep then applyP(UI.TopBarSearchSep, { BackgroundColor3 = THEME.Border }) end
 applyP(UI.SearchBoxFrame, { BackgroundColor3 = THEME.Sidebar, BackgroundTransparency = isGlass and 0.08 or 0 })
 applyP(UI.SearchStroke, { Color = UIState.isSearchOpen and THEME.Accent or THEME.BorderBright })
 IconEngine.SetColor(UI.SearchIcon, THEME.Accent, animated)
 UI.SearchInput.PlaceholderColor3 = THEME.TextMuted
 applyP(UI.SearchInput, { TextColor3 = THEME.TextPrimary })
 if UI.SearchClearBtn then applyP(UI.SearchClearBtn, { BackgroundColor3 = THEME.Elevated, TextColor3 = THEME.TextSecondary }) end
 if UI.SearchCloseIcon then IconEngine.SetColor(UI.SearchCloseIcon, THEME.TextSecondary, animated) end
 if SyncSearchButtonState then SyncSearchButtonState(animated) end
 for _, tip in ipairs(topBarTooltips) do
 if tip and tip.Frame and tip.Label then
 tip.Frame.BackgroundColor3 = THEME.Void; tip.Label.TextColor3 = THEME.TextPrimary
 if tip.Stroke then tip.Stroke.Color = THEME.BorderBright end
 end
 end

 IconEngine.SetColor(UI.MinimizeIcon, THEME.TextSecondary, animated)
 IconEngine.SetColor(UI.MaximizeIcon, THEME.TextSecondary, animated)
 IconEngine.SetColor(UI.CloseIcon, THEME.TextSecondary, animated)
 UI.MinimizeStroke.Color = THEME.BorderBright; UI.MaximizeStroke.Color = THEME.BorderBright; UI.CloseStroke.Color = THEME.Danger
 applyP(UI.PageTitleLabel, { TextColor3 = THEME.TextPrimary })
 UI.PageScroll.ScrollBarImageColor3 = THEME.BorderBright

 if UI.GamesTitle then applyP(UI.GamesTitle, { TextColor3 = THEME.TextPrimary }) end
 if UI.RefreshBtn then applyP(UI.RefreshBtn, { BackgroundColor3 = THEME.Card, BackgroundTransparency = cardAlpha }) end
 if UI.RefreshStroke then applyP(UI.RefreshStroke, { Color = THEME.Border }) end
 if UI.RefreshIcon then IconEngine.SetColor(UI.RefreshIcon, THEME.TextSecondary, animated) end
 if UI.GamesScroll then UI.GamesScroll.ScrollBarImageColor3 = THEME.BorderBright end
 if UI.GamesStatusLabel then UI.GamesStatusLabel.TextColor3 = THEME.TextSecondary end

 UI.ResizeHandle.BackgroundColor3 = THEME.CardHover; IconEngine.SetColor(UI.ResizeGripIcon, THEME.TextMuted, animated)
 UI.ResizeSizePill.BackgroundColor3 = THEME.Void; UI.ResizeSizePill.TextColor3 = THEME.TextPrimary; UI.ResizePillStroke.Color = THEME.BorderBright

 for _, ch in ipairs(UI.PageScroll:GetChildren()) do
 if (ch:IsA("TextButton") or ch:IsA("Frame")) and ch.Name:sub(1, 4) == "Row_" then
 applyP(ch, { BackgroundColor3 = THEME.Card, BackgroundTransparency = cardAlpha })
 end
 end
 if UI.GamesScroll then
 for _, ch in ipairs(UI.GamesScroll:GetChildren()) do
 if ch:IsA("Frame") and ch.Name:find("GameCard_") then
  applyP(ch, { BackgroundColor3 = THEME.Card, BackgroundTransparency = cardAlpha })
 end
 end
 end

 SetSidebarSelection(UIState.currentSidebarTarget)
 if EmotesIntegration.RefreshTheme then EmotesIntegration.RefreshTheme() end
end

SetTransparentBackground = function(enabled, silent)
 UIState.transparentBg = (enabled == true)
 SyncWindowSurfaces(not silent)
 if not silent then
 ShowNotification(UIState.transparentBg and "Transparent glass background enabled." or "Solid background restored.", "Settings", UIState.transparentBg and THEME.Success or THEME.TextSecondary)
 if SaveSettings then SaveSettings() end
 end
end

ApplyTheme = function(themeName, notifyUser, skipSave)
 local resolved = ResolveThemeName(themeName)
 local pal = resolved and THEMES[resolved] or nil
 if not pal then return end
 UIState.themeName = resolved
 EnsureThemeIntegrity(pal)
 SyncWindowSurfaces(not skipSave)
 if Winter3D then Winter3D.UpdateTheme(resolved) end
 if UIState.isGamesPanelOpen and GamesEngine then
 if GamesEngine.IsLoaded and GamesEngine.IsLoaded() then GamesEngine.RenderGameCards(UI.SearchInput.Text) end
 else
 local prevScroll = UI.PageScroll.CanvasPosition
 RenderCurrentPage(UI.SearchInput.Text)
 task.defer(function()
 if UI.PageScroll and UI.PageScroll.Parent then UI.PageScroll.CanvasPosition = prevScroll end
 end)
 end
 if not skipSave and SaveSettings then SaveSettings() end
 if notifyUser then ShowNotification("Switched to " .. resolved .. " theme.", "Settings", THEME.Accent) end
end

-- [ RESTORE SAVED UI PREFERENCES ]
do
 local ui = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}
 if type(ui.ToggleKey) == "string" then
 local k = ResolveKeyCodeByName(ui.ToggleKey)
 if k then UIState.windowToggleKey = k; if UI.KeybindHintLabel then UI.KeybindHintLabel.Text = k.Name end end
 end
 if type(ui.FloatingPillPosition) == "string" then SetFloatingPillPosition(ui.FloatingPillPosition, true) end
 if type(ui.NotificationPosition) == "string" then SetNotificationPosition(ui.NotificationPosition, true) end
 local savedTheme = ResolveThemeName(ui.Theme)
 if savedTheme then ApplyTheme(savedTheme, false, true) end
 if ui.TransparentBackground == true then toggleStates["Settings:Transparent Background"] = true; SetTransparentBackground(true, true) end
 if ui.DisableNotifications == true then toggleStates["Settings:Disable Notifications"] = true; SetNotificationsDisabled(true, true) end
 if ui.DisableAnimations == true then toggleStates["Settings:Disable GUI animations"] = true; SetAnimationsDisabled(true, true) end

 if ui.SnowBank == true or ui.FallingSnow == true or ui.Snowman == true or ui.SnowBorder == true or ui.GiftBoxes == true then
 local w = EnsureWinter3D()
 if w then
 if ui.SnowBank == true then toggleStates["Settings:3D Snow Bank"] = true; w.SetSnowBankEnabled(true, true) end
 if ui.FallingSnow == true then toggleStates["Settings:3D Falling Snow"] = true; w.SetSnowfallEnabled(true, true) end
 if ui.Snowman == true then toggleStates["Settings:3D Snowman"] = true; w.SetSnowmanEnabled(true, true) end
 if ui.SnowBorder == true then toggleStates["Settings:3D Snow Border"] = true; w.SetSnowBorderEnabled(true, true) end
 if type(ui.GiftBoxCount) == "number" then w.SetGiftBoxCount(ui.GiftBoxCount, true) end
 if type(ui.GiftBoxPosition) == "string" then w.SetGiftBoxPosition(ui.GiftBoxPosition, true) end
 if ui.GiftBoxes == true then toggleStates["Settings:3D Gift Boxes"] = true; w.SetGiftBoxesEnabled(true, true) end
 end
 end

 if ui.RemoveFog == true then toggleStates["Settings:Remove Fog"] = true; SetRemoveFogEnabled(true, true) end
 if ui.FullBright == true then toggleStates["Settings:Full Bright"] = true; SetFullBrightEnabled(true, true) end
 if ui.FpsBoost == true then toggleStates["Settings:FPS Boost"] = true; SetFpsBoostEnabled(true, true) end
 if ui.BlackScreen == true then toggleStates["Settings:Black Screen"] = true; SetBlackScreenEnabled(true, true) end

 ApplyTabsLayout(false, false, nil)
end

do
 local initialPage = RegisteredTabs["Races"] and "Races" or (navItems[1] and navItems[1].Name) or (RegisteredTabs["Settings"] and "Settings")
 if initialPage then ShowPage(initialPage) end
end

-- [ CINEMATIC NON-BLOCKING STARTUP INTRO -> SLIDE-UP REVEAL ]
do
 local introStage = nil
 local introCanceled = false
 CancelStartupIntro = function()
 introCanceled = true
 UIState.introDone = true
 if introStage and introStage.Parent then introStage:Destroy() end
 introStage = nil
 end
 table.insert(unloadCallbacks, function() CancelStartupIntro() end)

 task.spawn(function()
 task.wait()
 if introCanceled or not YanzHubUI or not YanzHubUI.Parent then return end

 local hubTitle = (UI.BrandTitle and UI.BrandTitle.Text ~= "" and UI.BrandTitle.Text) or "YANZ HUB"
 introStage = Instance.new("Frame")
 introStage.Name = "YanzStartupIntro"
 introStage.Parent = YanzHubUI
 introStage.BackgroundTransparency = 1
 introStage.BorderSizePixel = 0
 introStage.AnchorPoint = Vector2.new(0.5, 0.5)
 introStage.Position = UDim2.new(0.5, 0, 0.5, 0)
 introStage.Size = UDim2.new(0, 360, 0, 110)
 introStage.ZIndex = 200

 local halo = Instance.new("Frame")
 halo.Parent = introStage
 halo.BackgroundColor3 = THEME.Accent
 halo.BackgroundTransparency = 1
 halo.BorderSizePixel = 0
 halo.AnchorPoint = Vector2.new(0.5, 0.5)
 halo.Position = UDim2.new(0.5, 0, 0.5, 0)
 halo.Size = UDim2.new(0, 72, 0, 72)
 halo.ZIndex = 201
 do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = halo end

 local logo = Instance.new("ImageLabel")
 logo.Name = "IntroLogo"
 logo.Parent = introStage
 logo.BackgroundTransparency = 1
 logo.BorderSizePixel = 0
 logo.AnchorPoint = Vector2.new(0.5, 0.5)
 logo.Position = UDim2.new(0.5, 0, 0.5, 0)
 logo.Size = UDim2.new(0, 62, 0, 62)
 logo.ScaleType = Enum.ScaleType.Fit
 logo.ImageTransparency = 1
 logo.ZIndex = 203
 MkCorner(logo, 14)
 Assets.RegisterHubLogo(logo)

 local logoScale = Instance.new("UIScale")
 logoScale.Scale = 0.22
 logoScale.Parent = logo

 local textClip = Instance.new("Frame")
 textClip.Parent = introStage
 textClip.BackgroundTransparency = 1
 textClip.BorderSizePixel = 0
 textClip.AnchorPoint = Vector2.new(0, 0.5)
 textClip.Position = UDim2.new(0.5, -52, 0.5, 0)
 textClip.Size = UDim2.new(0, 0, 0, 56)
 textClip.ClipsDescendants = true
 textClip.ZIndex = 202

 local textLbl = Instance.new("TextLabel")
 textLbl.Parent = textClip
 textLbl.BackgroundTransparency = 1
 textLbl.Position = UDim2.new(0, -18, 0, 4)
 textLbl.Size = UDim2.new(0, 224, 0, 36)
 textLbl.Font = Enum.Font.GothamBlack
 textLbl.Text = string.upper(hubTitle)
 textLbl.TextColor3 = THEME.TextPrimary
 textLbl.TextSize = 26
 textLbl.TextXAlignment = Enum.TextXAlignment.Left
 textLbl.TextTruncate = Enum.TextTruncate.AtEnd
 textLbl.TextTransparency = 1
 textLbl.ZIndex = 203

 local underline = Instance.new("Frame")
 underline.Parent = textClip
 underline.BackgroundColor3 = THEME.Accent
 underline.BackgroundTransparency = 0.15
 underline.BorderSizePixel = 0
 underline.Position = UDim2.new(0, 2, 0, 43)
 underline.Size = UDim2.new(0, 0, 0, 2.5)
 underline.ZIndex = 203
 do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = underline end

 RawTweenService:Create(logo, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 }):Play()
 RawTweenService:Create(logoScale, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.14 }):Play()
 RawTweenService:Create(halo, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.86, Size = UDim2.new(0, 88, 0, 88) }):Play()
 task.wait(0.34)
 if introCanceled or not introStage then return end

 RawTweenService:Create(logoScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
 RawTweenService:Create(halo, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1, Size = UDim2.new(0, 118, 0, 118) }):Play()

 RawTweenService:Create(logo, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
 Position = UDim2.new(0.5, -104, 0.5, 0),
 Size = UDim2.new(0, 54, 0, 54),
 }):Play()
 task.delay(0.06, function()
 if introCanceled or not introStage then return end
 RawTweenService:Create(textClip, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.new(0, 224, 0, 56) }):Play()
 RawTweenService:Create(textLbl, TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
  Position = UDim2.new(0, 0, 0, 4),
  TextTransparency = 0,
 }):Play()
 RawTweenService:Create(underline, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.new(0, 148, 0, 2.5) }):Play()
 end)
 task.wait(0.68)
 if introCanceled or not introStage then return end

 RawTweenService:Create(textLbl, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
 Position = UDim2.new(0, -18, 0, 4),
 TextTransparency = 1,
 }):Play()
 RawTweenService:Create(underline, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Size = UDim2.new(0, 0, 0, 2.5) }):Play()
 RawTweenService:Create(textClip, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Size = UDim2.new(0, 0, 0, 56) }):Play()
 task.delay(0.06, function()
 if introCanceled or not introStage then return end
 RawTweenService:Create(logo, TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut), {
  Position = UDim2.new(0.5, 0, 0.5, 0),
  Size = UDim2.new(0, 62, 0, 62),
 }):Play()
 end)
 task.wait(0.32)
 if introCanceled or not introStage then return end

 RawTweenService:Create(logoScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.14 }):Play()
 RawTweenService:Create(logo, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
 task.wait(0.24)
 if introCanceled then return end

 if introStage and introStage.Parent then introStage:Destroy() end
 introStage = nil
 UIState.introDone = true

 if UIState.isGuiVisible and UI.MainFrame and UI.MainFrame.Parent then
 local targetP = UIState.isMaximized and UDim2.new(0.5, 0, 0.5, 0) or UIState.savedPos
 local targetS = UIState.isMaximized and 1 or UIState.targetScale
 UI.MainFrame.Position = UDim2.new(targetP.X.Scale, targetP.X.Offset, targetP.Y.Scale, targetP.Y.Offset + 190)
 UI.UIScale.Scale = math.max(targetS * 0.93, 0.35)
 UI.MainFrame.Visible = true
 local enterPos = RawTweenService:Create(UI.MainFrame, TweenInfo.new(0.46, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = targetP })
 local enterSc = RawTweenService:Create(UI.UIScale, TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = targetS })
 enterPos:Play(); enterSc:Play()
 if Winter3D and Winter3D.SyncGiftVisibility then Winter3D.SyncGiftVisibility() end
 ShowNotification("Loaded cleanly. Press " .. UIState.windowToggleKey.Name .. " to toggle.", hubTitle, THEME.Accent, "bell")
 end
 end)
end

local YanzHubLibrary = {
 Version = "3.0.0",
 Name = "Yanz Hub UI Library",
 Flags = ConfigStore.flags,
}

function YanzHubLibrary:GetFlag(flagName)
 return ConfigStore.flags[flagName]
end

function YanzHubLibrary:GetIcons()
 return IconEngine.GetNames()
end

function YanzHubLibrary:SaveSettings()
 return SaveSettings and SaveSettings() == true or false
end

function YanzHubLibrary:ResetSettings()
 table.clear(toggleStates)
 table.clear(pendingSavedToggleStates)
 table.clear(dropdownStore.values)
 table.clear(dropdownStore.pending)
 table.clear(ConfigStore.sliders)
 table.clear(ConfigStore.pendingSliders)
 table.clear(ConfigStore.inputs)
 table.clear(ConfigStore.pendingInputs)
 table.clear(ConfigStore.keybinds)
 table.clear(ConfigStore.pendingKeybinds)
 table.clear(ConfigStore.colors)
 table.clear(ConfigStore.pendingColors)

 UIState.windowToggleKey = Enum.KeyCode.RightShift
 if UI.KeybindHintLabel then UI.KeybindHintLabel.Text = UIState.windowToggleKey.Name end
 SetFloatingPillPosition("Top Center", true)
 SetNotificationPosition("Bottom Right", true)
 UIState.tabsPosition = "Left"
 UIState.tabsWidth = 212
 UIState.expandedTabsWidth = 212
 UIState.isSidebarCollapsed = false
 ApplyTabsLayout(false, false, nil)
 SetTransparentBackground(false, true)
 SetNotificationsDisabled(false, true)
 SetAnimationsDisabled(false, true)
 if SetRemoveFogEnabled then SetRemoveFogEnabled(false, true) end
 if SetFullBrightEnabled then SetFullBrightEnabled(false, true) end
 if SetFpsBoostEnabled then SetFpsBoostEnabled(false, true) end
 if SetBlackScreenEnabled then SetBlackScreenEnabled(false, true) end
 if Winter3D then
  Winter3D.SetSnowBankEnabled(false, true)
  Winter3D.SetSnowfallEnabled(false, true)
  Winter3D.SetSnowmanEnabled(false, true)
  Winter3D.SetSnowBorderEnabled(false, true)
  if Winter3D.SetGiftBoxesEnabled then Winter3D.SetGiftBoxesEnabled(false, true) end
  if Winter3D.SetGiftBoxCount then Winter3D.SetGiftBoxCount(3, true) end
  if Winter3D.SetGiftBoxPosition then Winter3D.SetGiftBoxPosition("Bottom Right", true) end
 end
 local settingsTab = RegisteredTabs["Settings"]
 if settingsTab and type(settingsTab.Items) == "table" then
  for _, item in ipairs(settingsTab.Items) do
   if item.title == "Toggle Button Position" then
    item.selectedValue = "Top Center"
    item.selectedLabel = "Top Center"
   elseif item.title == "Notification Position" then
    item.selectedValue = "Bottom Right"
    item.selectedLabel = "Bottom Right"
   elseif item.title == "Tabs Position" then
    item.selectedValue = "Left"
    item.selectedLabel = "Left"
   elseif item.title == "Adjust Tabs Width" then
    item.value = 212
   elseif item.title == "3D Gift Box Count" then
    item.value = 3
   elseif item.title == "3D Gift Box Position" then
    item.selectedValue = "Bottom Right"
    item.selectedLabel = "Bottom Right"
   end
  end
 end
 ApplyTheme("Black", false, true)
 if SaveSettings then SaveSettings() end
 ShowNotification("All saved settings have been reset to defaults.", "Settings", THEME.Success)
 return true
end

function YanzHubLibrary:GetSettingsStatus()
 return {
  Version = 8,
  File = Assets.SETTINGS_FILE,
  CanRead = type(Assets.readfile) == "function",
  CanWrite = type(Assets.writefile) == "function",
  SessionCacheAvailable = type(executionEnv) == "table",
  Theme = UIState.themeName,
  ToggleKey = UIState.windowToggleKey.Name,
  FloatingPillPosition = UIState.floatingPillPosition,
  NotificationPosition = UIState.notificationPosition,
  TabsPosition = UIState.tabsPosition,
  TabsWidth = UIState.tabsWidth,
  SidebarCollapsed = UIState.isSidebarCollapsed,
  DisableAnimations = UIState.animationsDisabled,
  RemoveFog = UIState.removeFog,
  FullBright = UIState.fullBright,
  FpsBoost = UIState.fpsBoost,
  BlackScreen = UIState.blackScreen,
 }
end

local apiWindow = nil

local function refreshApiTab(tabName)
 if UIState.activePage == tabName then
  RenderCurrentPage(UI.SearchInput.Text)
 end
end

function YanzHubLibrary:CreateWindow(options)
 options = type(options) == "table" and options or {}

 if apiWindow then
  return apiWindow
 end

 local clearDefaultTabs = options.ClearDefaultTabs ~= false

 if clearDefaultTabs then
  for index = #navItems, 1, -1 do
   local navItem = navItems[index]
   if navItem and navItem.Button then
    pcall(function()
     navItem.Button:Destroy()
    end)
   end
   navItems[index] = nil
  end

  for tabName in pairs(RegisteredTabs) do
   if not PERMANENT_SYSTEM_TABS[tabName] then
    RegisteredTabs[tabName] = nil
   end
  end

  for _, sectionLabel in ipairs(navSectionLabels) do
   if sectionLabel.Name == "NavGroup_Modules" then
    sectionLabel:SetAttribute("HiddenByClearDefault", true)
    sectionLabel.Visible = false
   end
  end

  ClearPageRows()
  UIState.activePage = nil
  UIState.currentSidebarTarget = nil
  UI.PageTitleLabel.Text = "Welcome"
 end

 -- Supported Games, Settings and Emotes are permanent TopBar system entries; caller options cannot hide them.
 if type(topBarSystemItems) == "table" then
  for _, sysItem in ipairs(topBarSystemItems) do
   if sysItem and sysItem.Button then
    sysItem.Button.Visible = true
   end
  end
 end

 if type(options.Name) == "string" and options.Name ~= "" then
  UI.BrandTitle.Text = options.Name
  UI.PillText.Text = options.Name
  if UI.TopBarBrandTitle then UI.TopBarBrandTitle.Text = options.Name end
 end

 if type(options.Logo) == "string" and options.Logo ~= "" then
  Assets.SetAllHubLogos(options.Logo)
 end

 local subTxt = type(options.Author) == "string" and options.Author or (type(options.Subtitle) == "string" and options.Subtitle or nil)
 if subTxt then
  UI.BrandAuthor.Text = subTxt
  if UI.TopBarBrandSub then UI.TopBarBrandSub.Text = subTxt end
 end

 if typeof(options.Size) == "UDim2" then
  UIState.savedSize = options.Size
  UI.MainFrame.Size = options.Size
  UpdateAutoScaler()
  if Winter3D and Winter3D.UpdateGiftLayout then
   Winter3D.UpdateGiftLayout()
  end
 end

 local savedUIPrefs = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}

 if savedUIPrefs.ToggleKey == nil and typeof(options.Keybind) == "EnumItem" and options.Keybind.EnumType == Enum.KeyCode then
  UIState.windowToggleKey = options.Keybind
  UI.KeybindHintLabel.Text = options.Keybind.Name
 end

 if savedUIPrefs.Theme == nil and type(options.Theme) == "string" then
  local initTheme = ResolveThemeName(options.Theme)
  if initTheme then
   ApplyTheme(initTheme, false, true)
  end
 end

 if options.HidePlayerProfile ~= nil then
  UIState.hidePlayerProfile = (options.HidePlayerProfile == true)
 end
 if clearDefaultTabs or options.HidePlayerProfile ~= nil then
  ApplyTabsLayout(false, false, nil)
 end

 local window = {
  Name = options.Name or "My Hub",
 }

 function window:SetTitle(title)
  assert(type(title) == "string" and title ~= "", "SetTitle expects a non-empty string")
  self.Name = title
  UI.BrandTitle.Text = title
  UI.PillText.Text = title
  if UI.TopBarBrandTitle then UI.TopBarBrandTitle.Text = title end
 end

 function window:SetLogo(assetOrUrl)
  assert(type(assetOrUrl) == "string" and assetOrUrl ~= "", "SetLogo expects a non-empty asset ID or URL")
  Assets.SetAllHubLogos(assetOrUrl)
 end

 function window:SetSubtitle(subtitle)
  assert(type(subtitle) == "string", "SetSubtitle expects a string")
  UI.BrandAuthor.Text = subtitle
  if UI.TopBarBrandSub then UI.TopBarBrandSub.Text = subtitle end
 end

 function window:SetTheme(themeName)
  local resolved = ResolveThemeName(themeName)
  assert(resolved, "Unknown theme: " .. tostring(themeName))
  ApplyTheme(resolved, true)
 end

 function window:GetThemes()
  local list = {}
  local seen = {}
  for _, nm in ipairs(THEME_ORDER) do
   if THEMES[nm] and not seen[nm] then
    seen[nm] = true
    table.insert(list, nm)
   end
  end
  for nm in pairs(THEMES) do
   if not seen[nm] then
    table.insert(list, nm)
   end
  end
  return list
 end

 function window:AddCustomTheme(themeName, colors)
  assert(type(themeName) == "string" and themeName ~= "", "AddCustomTheme expects a theme name")
  assert(type(colors) == "table", "AddCustomTheme expects a table with Bg, Surface, Accent, Text")
  local bg = HexToColor3(colors.Bg or colors.Background)
  local surf = HexToColor3(colors.Surface or colors.Card)
  local acc = HexToColor3(colors.Accent)
  local txt = HexToColor3(colors.Text or colors.TextPrimary)
  assert(bg and surf and acc and txt, "AddCustomTheme requires valid Color3 or #RRGGBB values")
  customThemesStore[themeName] = {
   Bg = Color3ToHex(bg),
   Surface = Color3ToHex(surf),
   Accent = Color3ToHex(acc),
   Text = Color3ToHex(txt),
  }
  THEMES[themeName] = BuildCustomThemePalette(bg, surf, acc, txt)
  ApplyTheme(themeName, true)
 end

 function window:Notify(message, title, accentColor, iconName)
  if type(message) == "table" then
   local opts = message
   ShowNotification(
    tostring(opts.Message or opts.Content or opts.Description or ""),
    opts.Title or self.Name,
    opts.Color or opts.AccentColor or THEME.Accent,
    opts.Icon
   )
   return
  end
  ShowNotification(
   tostring(message or ""),
   title or self.Name,
   accentColor or THEME.Accent,
   iconName
  )
 end

 function window:Dialog(dialogOptions)
  return (ControlsLib.ShowModalDialog and ControlsLib.ShowModalDialog(dialogOptions))
 end

 function window:OnUnload(callback)
  assert(type(callback) == "function", "OnUnload expects a function")
  table.insert(unloadCallbacks, callback)
  return self
 end

 function window:SelectTab(tabName)
  assert(RegisteredTabs[tabName], "Unknown tab: " .. tostring(tabName))
  ShowPage(tabName)
 end

 function window:GetTab(tabName)
  return self.Tabs and self.Tabs[tabName] or nil
 end

 function window:CreateTab(tabName, tabOptions)
  assert(type(tabName) == "string" and tabName ~= "", "CreateTab expects a tab name")
  assert(not RegisteredTabs[tabName], "Tab already exists: " .. tabName)

  tabOptions = type(tabOptions) == "table" and tabOptions or {}

  local tabConfig = {
   Name = tabName,
   Icon = tabOptions.Icon or "general",
   Group = "Modules",
   Order = tonumber(tabOptions.Order) or (#navItems + 2),
   Items = {},
  }

  RegisteredTabs[tabName] = tabConfig

  for _, sectionLabel in ipairs(navSectionLabels) do
   if sectionLabel.Name == "NavGroup_Modules" then
    sectionLabel:SetAttribute("HiddenByClearDefault", false)
   end
  end

  local navItem = CreateNavItem(tabName, tabConfig.Icon, tabConfig.Order)
  table.insert(navItems, navItem)
  ApplyTabsLayout(false, false, nil)

  navItem.Button.MouseButton1Click:Connect(function()
   ShowPage(tabName)
  end)

  local tab = {
   Name = tabName,
   Items = tabConfig.Items,
  }

  function tab:CreateSection(sectionName)
   assert(type(sectionName) == "string" and sectionName ~= "", "CreateSection expects a title")
   table.insert(tabConfig.Items, {
    section = sectionName,
   })
   refreshApiTab(tabName)
   return self
  end

  function tab:CreateDivider()
   table.insert(tabConfig.Items, {
    divider = true,
   })
   refreshApiTab(tabName)
   return self
  end

  function tab:CreateButton(controlOptions)
   assert(type(controlOptions) == "table", "CreateButton expects an options table")

   local title = controlOptions.Name or controlOptions.Title
   assert(type(title) == "string" and title ~= "", "Button Name is required")

   local callback = controlOptions.Callback or controlOptions.callback
   assert(callback == nil or type(callback) == "function", "Button Callback must be a function")

   local item = {
    title = title,
    description = controlOptions.Description or "",
    buttonLabel = controlOptions.ButtonText or controlOptions.Label,
    icon = controlOptions.Icon or controlOptions.icon,
    compact = controlOptions.Compact == true,
    onClick = function()
     if callback then
      callback()
     end
    end,
   }

   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)
   return item
  end

  function tab:CreateIconGrid(controlOptions)
   controlOptions = type(controlOptions) == "table" and controlOptions or {}
   local item = {
    iconGrid = true,
    icons = type(controlOptions.Icons) == "table" and controlOptions.Icons or nil,
    onClick = controlOptions.OnClick or controlOptions.Callback or controlOptions.callback,
   }
   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)
   return item
  end

  function tab:CreateDropdown(controlOptions)
   assert(type(controlOptions) == "table", "CreateDropdown expects an options table")

   local title = controlOptions.Name or controlOptions.Title
   assert(type(title) == "string" and title ~= "", "Dropdown Name is required")

   local sourceOptions = controlOptions.Options or controlOptions.options
   assert(type(sourceOptions) == "table" and #sourceOptions > 0, "Dropdown Options must be a non-empty array")

   local callback = controlOptions.Callback or controlOptions.callback
   assert(callback == nil or type(callback) == "function", "Dropdown Callback must be a function")

   local isMulti = controlOptions.Multi == true
   local stateKey = tabName .. ":" .. title
   local savedDropdownVal = dropdownStore.pending[stateKey]
   if savedDropdownVal == nil then
    savedDropdownVal = dropdownStore.values[stateKey]
   end

   local function parseOptions(srcList)
    local list = {}
    for index, option in ipairs(srcList) do
     local entry
     if type(option) == "table" then
      entry = {
       label = tostring(option.Name or option.Label or option.label or option.Value or option.value or ""),
       value = option.Value ~= nil and option.Value or (option.value ~= nil and option.value or option.Name or option.Label or option.label),
      }
     else
      entry = {label = tostring(option), value = option}
     end
     assert(entry.value ~= nil, "Dropdown option values cannot be nil")
     list[index] = entry
    end
    return list
   end

   local options = parseOptions(sourceOptions)
   local item
   local restoredFromSave = false

   if isMulti then
    local selectedMap = {}
    local function applyMultiSource(src)
     table.clear(selectedMap)
     if type(src) ~= "table" then return end
     local lookup = {}
     for k, v in pairs(src) do
      if type(k) == "number" then
       lookup[v] = true
      elseif v == true then
       lookup[k] = true
      end
     end
     for _, entry in ipairs(options) do
      if lookup[entry.value] or lookup[entry.label] then
       selectedMap[entry.value] = true
      end
     end
    end

    if type(savedDropdownVal) == "table" then
     applyMultiSource(savedDropdownVal)
     restoredFromSave = true
    elseif type(controlOptions.Default) == "table" then
     applyMultiSource(controlOptions.Default)
    end

    local function getSelectedList()
     local arr = {}
     for _, entry in ipairs(options) do
      if selectedMap[entry.value] then
       table.insert(arr, entry.value)
      end
     end
     return arr
    end

    local function recordMulti()
     local saveArr = {}
     for _, entry in ipairs(options) do
      if selectedMap[entry.value] then
       local vt = type(entry.value)
       table.insert(saveArr, (vt == "string" or vt == "number" or vt == "boolean") and entry.value or entry.label)
      end
     end
     dropdownStore.values[stateKey] = saveArr
     dropdownStore.pending[stateKey] = nil
    end

    recordMulti()
    item = {
     title = title,
     description = controlOptions.Description or "",
     dropdown = options,
     multi = true,
     selectedMap = selectedMap,
     stateKey = stateKey,
     onSelect = callback,
    }
    table.insert(tabConfig.Items, item)
    refreshApiTab(tabName)
    if restoredFromSave and callback then
     task.defer(callback, selectedMap, getSelectedList())
    end

    local flag = controlOptions.Flag
    local control = {Name = title, Flag = flag}
    if type(flag) == "string" and flag ~= "" then
     ConfigStore.flags[flag] = control
    end
    function control:GetValue()
     return item.selectedMap
    end
    function control:GetSelectedList()
     return getSelectedList()
    end
    function control:SetValue(valuesTable, silent)
     applyMultiSource(valuesTable)
     recordMulti()
     if SaveSettings then SaveSettings() end
     refreshApiTab(tabName)
     if not silent and callback then
      task.spawn(callback, item.selectedMap, getSelectedList())
     end
     return true
    end
    function control:SetOptions(newOptions, preserveValue)
     assert(type(newOptions) == "table" and #newOptions > 0, "SetOptions expects a non-empty array")
     local prev = {}
     if preserveValue ~= false then
      for k, v in pairs(item.selectedMap) do prev[k] = v end
     end
     options = parseOptions(newOptions)
     item.dropdown = options
     applyMultiSource(prev)
     recordMulti()
     if SaveSettings then SaveSettings() end
     refreshApiTab(tabName)
    end
    return control
   else
    local selectedValue = controlOptions.Default
    local selectedLabel = nil

    if savedDropdownVal ~= nil and type(savedDropdownVal) ~= "table" then
     for _, entry in ipairs(options) do
      if entry.value == savedDropdownVal or entry.label == savedDropdownVal then
       selectedValue = entry.value
       selectedLabel = entry.label
       restoredFromSave = true
       break
      end
     end
    end

    if selectedLabel == nil then
     for _, entry in ipairs(options) do
      if selectedValue ~= nil and entry.value == selectedValue then
       selectedLabel = entry.label
       break
      end
     end
    end

    if selectedLabel == nil then
     selectedValue = options[1].value
     selectedLabel = options[1].label
    end

    local function recordDropdownState(val, lbl)
     local vt = type(val)
     dropdownStore.values[stateKey] = (vt == "string" or vt == "number" or vt == "boolean") and val or lbl
     dropdownStore.pending[stateKey] = nil
    end

    recordDropdownState(selectedValue, selectedLabel)

    item = {
     title = title,
     description = controlOptions.Description or "",
     dropdown = options,
     selectedValue = selectedValue,
     selectedLabel = selectedLabel,
     stateKey = stateKey,
     onSelect = callback,
    }

    table.insert(tabConfig.Items, item)
    refreshApiTab(tabName)
    if restoredFromSave and callback then
     task.defer(callback, selectedValue)
    end

    local flag = controlOptions.Flag
    local control = {Name = title, Flag = flag}
    if type(flag) == "string" and flag ~= "" then
     ConfigStore.flags[flag] = control
    end
    function control:GetValue()
     return item.selectedValue
    end
    function control:SetValue(value, silent)
     for _, option in ipairs(item.dropdown) do
      if option.value == value then
       item.selectedValue = option.value
       item.selectedLabel = option.label
       recordDropdownState(option.value, option.label)
       if SaveSettings then SaveSettings() end
       refreshApiTab(tabName)
       if not silent and callback then
        task.spawn(callback, option.value)
       end
       return true
      end
     end
     return false
    end
    function control:SetOptions(newOptions, preserveValue)
     assert(type(newOptions) == "table" and #newOptions > 0, "SetOptions expects a non-empty array")
     local previousValue = item.selectedValue
     local rebuilt = parseOptions(newOptions)
     item.dropdown = rebuilt
     local keep = false
     if preserveValue ~= false then
      for _, option in ipairs(rebuilt) do
       if option.value == previousValue then
        keep = true
        item.selectedValue = option.value
        item.selectedLabel = option.label
        break
       end
      end
     end
     if not keep then
      item.selectedValue = rebuilt[1].value
      item.selectedLabel = rebuilt[1].label
      recordDropdownState(item.selectedValue, item.selectedLabel)
      if SaveSettings then SaveSettings() end
     end
     refreshApiTab(tabName)
    end
    return control
   end
  end

  function tab:CreateSlider(controlOptions)
   assert(type(controlOptions) == "table", "CreateSlider expects an options table")
   local title = controlOptions.Name or controlOptions.Title
   assert(type(title) == "string" and title ~= "", "Slider Name is required")

   local minVal = tonumber(controlOptions.Min) or 0
   local maxVal = tonumber(controlOptions.Max) or 100
   if maxVal <= minVal then maxVal = minVal + 1 end
   local step = tonumber(controlOptions.Increment or controlOptions.Step) or 1
   if step <= 0 then step = 1 end

   local callback = controlOptions.Callback or controlOptions.callback
   assert(callback == nil or type(callback) == "function", "Slider Callback must be a function")

   local stateKey = tabName .. ":" .. title
   local savedVal = ConfigStore.pendingSliders[stateKey]
   if savedVal == nil then savedVal = ConfigStore.sliders[stateKey] end

   local initialVal = tonumber(controlOptions.Default) or minVal
   local restored = false
   if controlOptions.Save ~= false and type(savedVal) == "number" then
    initialVal = savedVal
    restored = true
   end
   initialVal = math.clamp(initialVal, minVal, maxVal)

   if controlOptions.Save ~= false then
    ConfigStore.sliders[stateKey] = initialVal
    ConfigStore.pendingSliders[stateKey] = nil
   end

   local item = {
    title = title,
    description = controlOptions.Description or "",
    slider = true,
    min = minVal,
    max = maxVal,
    increment = step,
    suffix = tostring(controlOptions.Suffix or ""),
    live = controlOptions.Live ~= false,
    save = controlOptions.Save ~= false,
    value = initialVal,
    stateKey = stateKey,
    onChange = callback,
   }

   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)
   if restored and callback then
    task.defer(callback, initialVal)
   end

   local flag = controlOptions.Flag
   local control = {Name = title, Flag = flag}
   if type(flag) == "string" and flag ~= "" then
    ConfigStore.flags[flag] = control
   end
   function control:GetValue()
    return item.value
   end
   function control:SetValue(newVal, silent)
    local num = tonumber(newVal)
    if not num then return false end
    num = math.clamp(num, item.min, item.max)
    item.value = num
    if item.save then
     ConfigStore.sliders[stateKey] = num
     ConfigStore.pendingSliders[stateKey] = nil
     if SaveSettings then SaveSettings() end
    end
    refreshApiTab(tabName)
    if not silent and callback then
     task.spawn(callback, num)
    end
    return true
   end
   function control:SetRange(newMin, newMax)
    assert(type(newMin) == "number" and type(newMax) == "number" and newMax > newMin, "Invalid slider range")
    item.min = newMin
    item.max = newMax
    item.value = math.clamp(item.value, newMin, newMax)
    refreshApiTab(tabName)
   end
   return control
  end

  function tab:CreateInput(controlOptions)
   assert(type(controlOptions) == "table", "CreateInput expects an options table")
   local title = controlOptions.Name or controlOptions.Title
   assert(type(title) == "string" and title ~= "", "Input Name is required")

   local callback = controlOptions.Callback or controlOptions.callback
   assert(callback == nil or type(callback) == "function", "Input Callback must be a function")

   local stateKey = tabName .. ":" .. title
   local savedVal = ConfigStore.pendingInputs[stateKey]
   if savedVal == nil then savedVal = ConfigStore.inputs[stateKey] end

   local initialVal = tostring(controlOptions.Default or "")
   local restored = false
   if controlOptions.Save ~= false and type(savedVal) == "string" then
    initialVal = savedVal
    restored = true
   end

   if controlOptions.Save ~= false then
    ConfigStore.inputs[stateKey] = initialVal
    ConfigStore.pendingInputs[stateKey] = nil
   end

   local item = {
    title = title,
    description = controlOptions.Description or "",
    input = true,
    placeholder = controlOptions.Placeholder or "Type here...",
    numeric = controlOptions.Numeric == true,
    clearOnFocus = controlOptions.ClearOnFocus == true,
    triggerOnChanged = controlOptions.TriggerOnChanged == true,
    save = controlOptions.Save ~= false,
    value = initialVal,
    stateKey = stateKey,
    onChange = callback,
   }

   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)
   if restored and initialVal ~= "" and callback then
    task.defer(callback, initialVal, false)
   end

   local flag = controlOptions.Flag
   local control = {Name = title, Flag = flag}
   if type(flag) == "string" and flag ~= "" then
    ConfigStore.flags[flag] = control
   end
   function control:GetValue()
    return item.value
   end
   function control:SetValue(text, silent)
    local val = tostring(text or "")
    item.value = val
    if item.save then
     ConfigStore.inputs[stateKey] = val
     ConfigStore.pendingInputs[stateKey] = nil
     if SaveSettings then SaveSettings() end
    end
    refreshApiTab(tabName)
    if not silent and callback then
     task.spawn(callback, val, false)
    end
   end
   function control:SetPlaceholder(placeholder)
    item.placeholder = tostring(placeholder or "")
    refreshApiTab(tabName)
   end
   return control
  end

  function tab:CreateKeybind(controlOptions)
   assert(type(controlOptions) == "table", "CreateKeybind expects an options table")
   local title = controlOptions.Name or controlOptions.Title
   assert(type(title) == "string" and title ~= "", "Keybind Name is required")

   local callback = controlOptions.Callback or controlOptions.callback
   local onChanged = controlOptions.OnChanged or controlOptions.onChanged
   assert(callback == nil or type(callback) == "function", "Keybind Callback must be a function")
   assert(onChanged == nil or type(onChanged) == "function", "Keybind OnChanged must be a function")

   local stateKey = tabName .. ":" .. title
   local savedKeyName = ConfigStore.pendingKeybinds[stateKey]
   if savedKeyName == nil then savedKeyName = ConfigStore.keybinds[stateKey] end

   local resolvedKey = nil
   if typeof(controlOptions.Default) == "EnumItem" and controlOptions.Default.EnumType == Enum.KeyCode then
    resolvedKey = controlOptions.Default
   elseif type(controlOptions.Default) == "string" then
    resolvedKey = ResolveKeyCodeByName(controlOptions.Default)
   end

   if controlOptions.Save ~= false and type(savedKeyName) == "string" then
    resolvedKey = (savedKeyName == "None") and nil or ResolveKeyCodeByName(savedKeyName)
   end

   if controlOptions.Save ~= false then
    ConfigStore.keybinds[stateKey] = resolvedKey and resolvedKey.Name or "None"
    ConfigStore.pendingKeybinds[stateKey] = nil
   end

   local mode = controlOptions.Mode or "Press"
   local kbEntry = {
    stateKey = stateKey,
    keyCode = resolvedKey,
    mode = mode,
    active = false,
    onTrigger = callback,
    onChanged = onChanged,
    syncVisual = nil,
   }
   table.insert(ConfigStore.customKeybinds, kbEntry)

   local item = {
    title = title,
    description = controlOptions.Description or ("Mode: " .. mode .. " • Click to rebind"),
    customKeybind = kbEntry,
    save = controlOptions.Save ~= false,
   }

   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)

   local flag = controlOptions.Flag
   local control = {Name = title, Flag = flag}
   if type(flag) == "string" and flag ~= "" then
    ConfigStore.flags[flag] = control
   end
   function control:GetKey()
    return kbEntry.keyCode
   end
   function control:GetState()
    return kbEntry.active == true
   end
   function control:SetKey(keyOrName, silent)
    local newKey = nil
    if typeof(keyOrName) == "EnumItem" and keyOrName.EnumType == Enum.KeyCode then
     newKey = keyOrName
    elseif type(keyOrName) == "string" then
     newKey = ResolveKeyCodeByName(keyOrName)
    end
    kbEntry.keyCode = newKey
    if item.save then
     ConfigStore.keybinds[stateKey] = newKey and newKey.Name or "None"
     ConfigStore.pendingKeybinds[stateKey] = nil
     if SaveSettings then SaveSettings() end
    end
    if type(kbEntry.syncVisual) == "function" then
     kbEntry.syncVisual()
    else
     refreshApiTab(tabName)
    end
    if not silent and onChanged then
     task.spawn(onChanged, newKey)
    end
   end
   return control
  end

  function tab:CreateColorPicker(controlOptions)
   assert(type(controlOptions) == "table", "CreateColorPicker expects an options table")
   local title = controlOptions.Name or controlOptions.Title
   assert(type(title) == "string" and title ~= "", "ColorPicker Name is required")

   local callback = controlOptions.Callback or controlOptions.callback
   assert(callback == nil or type(callback) == "function", "ColorPicker Callback must be a function")

   local stateKey = tabName .. ":" .. title
   local savedHex = ConfigStore.pendingColors[stateKey]
   if savedHex == nil then savedHex = ConfigStore.colors[stateKey] end

   local initialColor = (typeof(controlOptions.Default) == "Color3") and controlOptions.Default
    or HexToColor3(controlOptions.Default)
    or Color3.fromRGB(255, 255, 255)
   local restored = false

   if controlOptions.Save ~= false and type(savedHex) == "string" then
    local parsed = HexToColor3(savedHex)
    if parsed then
     initialColor = parsed
     restored = true
    end
   end

   if controlOptions.Save ~= false then
    ConfigStore.colors[stateKey] = Color3ToHex(initialColor)
    ConfigStore.pendingColors[stateKey] = nil
   end

   local item = {
    title = title,
    description = controlOptions.Description or "",
    colorPicker = true,
    save = controlOptions.Save ~= false,
    value = initialColor,
    stateKey = stateKey,
    onChange = callback,
   }

   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)
   if restored and callback then
    task.defer(callback, initialColor)
   end

   local flag = controlOptions.Flag
   local control = {Name = title, Flag = flag}
   if type(flag) == "string" and flag ~= "" then
    ConfigStore.flags[flag] = control
   end
   function control:GetValue()
    return item.value
   end
   function control:GetHex()
    return Color3ToHex(item.value)
   end
   function control:SetValue(colorOrHex, silent)
    local col = (typeof(colorOrHex) == "Color3") and colorOrHex or HexToColor3(colorOrHex)
    if not col then return false end
    item.value = col
    if item.save then
     ConfigStore.colors[stateKey] = Color3ToHex(col)
     ConfigStore.pendingColors[stateKey] = nil
     if SaveSettings then SaveSettings() end
    end
    refreshApiTab(tabName)
    if not silent and callback then
     task.spawn(callback, col)
    end
    return true
   end
   return control
  end

  function tab:CreateParagraph(controlOptions)
   assert(type(controlOptions) == "table", "CreateParagraph expects an options table")
   local title = controlOptions.Title or controlOptions.Name or ""
   local content = controlOptions.Content or controlOptions.Description or ""

   local item = {
    title = tostring(title),
    description = tostring(content),
    paragraph = true,
    accentColor = (typeof(controlOptions.AccentColor) == "Color3") and controlOptions.AccentColor or HexToColor3(controlOptions.AccentColor),
    textColor = (typeof(controlOptions.Color) == "Color3") and controlOptions.Color or HexToColor3(controlOptions.Color),
    _refs = nil,
   }

   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)

   local control = {Name = item.title}
   local function syncLiveRefs()
    local refs = item._refs
    if refs and refs.row and refs.row.Parent then
     refs.titleLabel.Text = item.title
     refs.titleLabel.Visible = (item.title ~= "")
     refs.titleLabel.TextColor3 = (typeof(item.textColor) == "Color3") and item.textColor or THEME.TextPrimary
     refs.bodyLabel.Text = item.description
     refs.bodyLabel.Visible = (item.description ~= "")
    end
   end

   function control:SetTitle(newTitle)
    item.title = tostring(newTitle or "")
    syncLiveRefs()
   end
   function control:SetDescription(newContent)
    item.description = tostring(newContent or "")
    syncLiveRefs()
   end
   function control:SetText(newContent, newTitle)
    if newTitle ~= nil then
     item.title = tostring(newTitle)
    end
    item.description = tostring(newContent or "")
    syncLiveRefs()
   end
   function control:SetColor(newColor)
    item.textColor = (typeof(newColor) == "Color3") and newColor or HexToColor3(newColor)
    syncLiveRefs()
   end
   return control
  end

  function tab:CreateLabel(controlOptions)
   if type(controlOptions) == "string" then
    controlOptions = {Title = controlOptions}
   end
   assert(type(controlOptions) == "table", "CreateLabel expects a string or options table")
   local title = controlOptions.Text or controlOptions.Title or controlOptions.Name or ""
   local desc = controlOptions.Description or controlOptions.Content or ""

   local item = {
    title = tostring(title),
    description = tostring(desc),
    paragraph = true,
    isLabel = true,
    accentColor = (typeof(controlOptions.AccentColor) == "Color3") and controlOptions.AccentColor or HexToColor3(controlOptions.AccentColor),
    textColor = (typeof(controlOptions.Color) == "Color3") and controlOptions.Color or HexToColor3(controlOptions.Color),
    _refs = nil,
   }

   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)

   local control = {Name = item.title}
   local function syncLiveRefs()
    local refs = item._refs
    if refs and refs.row and refs.row.Parent then
     refs.titleLabel.Text = item.title
     refs.titleLabel.Visible = (item.title ~= "")
     refs.titleLabel.TextColor3 = (typeof(item.textColor) == "Color3") and item.textColor or THEME.TextPrimary
     refs.bodyLabel.Text = item.description
     refs.bodyLabel.Visible = (item.description ~= "")
    end
   end

   function control:SetText(newText, newDesc)
    item.title = tostring(newText or "")
    if newDesc ~= nil then
     item.description = tostring(newDesc)
    end
    syncLiveRefs()
   end
   function control:SetColor(newColor)
    item.textColor = (typeof(newColor) == "Color3") and newColor or HexToColor3(newColor)
    syncLiveRefs()
   end
   return control
  end

  function tab:CreateToggle(controlOptions)
   assert(type(controlOptions) == "table", "CreateToggle expects an options table")

   local title = controlOptions.Name or controlOptions.Title
   assert(type(title) == "string" and title ~= "", "Toggle Name is required")

   local callback = controlOptions.Callback or controlOptions.callback
   assert(callback == nil or type(callback) == "function", "Toggle Callback must be a function")

   local stateKey = tabName .. ":" .. title
   if hasSavedToggleProfile then
    toggleStates[stateKey] = toggleStates[stateKey] == true
   elseif toggleStates[stateKey] == nil then
    toggleStates[stateKey] = controlOptions.Default == true
   end

   apiToggleKeys[stateKey] = true
   pendingSavedToggleStates[stateKey] = nil

   local item = {
    title = title,
    description = controlOptions.Description or "",
    toggle = true,
    onToggle = function(enabled)
     if callback then
      callback(enabled)
     end
    end,
   }

   table.insert(tabConfig.Items, item)
   refreshApiTab(tabName)
   if SaveSettings then SaveSettings() end
   if toggleStates[stateKey] == true and callback then
    task.defer(callback, true)
   end

   local flag = controlOptions.Flag
   local control = {
    Name = title,
    Flag = flag,
   }
   if type(flag) == "string" and flag ~= "" then
    ConfigStore.flags[flag] = control
   end

   function control:GetValue()
    return toggleStates[stateKey] == true
   end

   function control:SetValue(enabled, silent)
    enabled = enabled == true
    toggleStates[stateKey] = enabled
    if SaveSettings then SaveSettings() end
    refreshApiTab(tabName)

    if not silent and callback then
     task.spawn(callback, enabled)
    end
   end

   return control
  end

  function tab:GetToggle(toggleName)
   return toggleStates[tabName .. ":" .. toggleName] == true
  end

  local isFirstApiTab = next(self.Tabs or {}) == nil
  local shouldSelectTab = tabOptions.Select == true
   or isFirstApiTab
   or not RegisteredTabs[UIState.activePage]

  if shouldSelectTab then
   ShowPage(tabName)
  end

  self.Tabs = self.Tabs or {}
  self.Tabs[tabName] = tab
  return tab
 end

 function window:Destroy()
  for _, fn in ipairs(unloadCallbacks) do
   if type(fn) == "function" then
    pcall(fn)
   end
  end
  table.clear(unloadCallbacks)
  table.clear(ConfigStore.customKeybinds)
  table.clear(ConfigStore.flags)

  for _, connection in ipairs(persistentConnections) do
   pcall(function()
    connection:Disconnect()
   end)
  end

  YanzHubUI:Destroy()
  apiWindow = nil
 end

 window.Tabs = {}
 apiWindow = window

 return window
end

table.insert(unloadCallbacks, function()
 if CleanupGraphicSystems then
  CleanupGraphicSystems()
 end
 if AnimState.searchBlur and AnimState.searchBlur.Parent then
  pcall(function() AnimState.searchBlur:Destroy() end)
  AnimState.searchBlur = nil
 end
 _G.YanzHubEmotesActive = false
 _G.EmotesGUIRunning = false
 EmotesIntegration.loading = false
 EmotesIntegration.loaded = false
 EmotesIntegration.system = nil
 EmotesIntegration.adapter = nil
 EmotesIntegration.panel = nil
 EmotesIntegration.overlayHost = nil
 EmotesIntegration.subTabs = nil
 EmotesIntegration.activeSubTab = nil
 EmotesIntegration.browserState = nil
 EmotesIntegration.RefreshBrowser = nil
 EmotesIntegration.SetBrowserQuery = nil
end)

return YanzHubLibrary
