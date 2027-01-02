return function(deps)
 deps = deps or {}
 local TweenService = deps.TweenService or game:GetService("TweenService")
 local THEME = deps.THEME
 local TWEEN_FAST = deps.TWEEN_FAST or TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local IconEngine = {}

local function AddPart(parent, props)
  local part = Instance.new("Frame")
  part.Name = props.Name or "V"
  part.BorderSizePixel = 0
  part.BackgroundColor3 = props.Color or THEME.TextPrimary
  part.BackgroundTransparency = props.Fill and 0 or 1
  part.AnchorPoint = props.Anchor or Vector2.new(0.5, 0.5)
  part.Position = props.Pos or UDim2.new(0.5, 0, 0.5, 0)
  part.Size = props.Size or UDim2.new(0, 4, 0, 4)
  part.Rotation = props.Rot or 0
  part.ZIndex = props.ZIndex or parent.ZIndex
  part.Active = false
  part.Selectable = false
  part.Parent = parent

  if props.Fill then
    part:SetAttribute("IconTintFill", true)
  end

  if props.Radius then
    local corner = Instance.new("UICorner")
    corner.CornerRadius = props.Radius
    corner.Parent = part
  end

  if props.Stroke then
    local stroke = Instance.new("UIStroke")
    stroke.Color = props.Color or THEME.TextPrimary
    stroke.Thickness = props.Stroke
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = part
    stroke:SetAttribute("IconTintStroke", true)
  end

  return part
end

local IconAliases = {
  sliders = "settings",
  notification = "bell",
  notify = "bell",
  cash = "money",
  coin = "money",
  dollar = "money",
  fight = "combat",
  pvp = "combat",
  weapon = "sword",
  tp = "teleport",
  warp = "teleport",
  world = "globe",
  network = "globe",
  store = "shop",
  cart = "shop",
  bag = "shop",
  tool = "wrench",
  tools = "wrench",
  alert = "warning",
  warn = "warning",
  safe = "shield",
  security = "shield",
  disk = "save",
  dir = "folder",
  config = "folder",
  delete = "trash",
  remove = "trash",
  clipboard = "copy",
  url = "link",
  chain = "link",
  community = "discord",
  chat = "discord",
  run = "play",
  start = "play",
  view = "eye",
  exit = "power",
  shutdown = "power",
  off = "power",
  leave = "logout",
  signout = "logout",
  sign = "logout",
  script = "code",
  dev = "code",
  developer = "code",
  bug = "code",
  console = "terminal",
  cmd = "terminal",
  shell = "terminal",
  love = "heart",
  hp = "heart",
  health = "heart",
  bolt = "zap",
  lightning = "zap",
  energy = "zap",
  speed = "zap",
  banner = "flag",
  report = "flag",
  king = "crown",
  queen = "crown",
  rank = "crown",
  vip = "crown",
  diamond = "gem",
  crystal = "gem",
  present = "gift",
  reward = "gift",
  daily = "gift",
  time = "timer",
  stopwatch = "timer",
  notif = "bell",
  notification = "bell",
  alarm = "bell",
  import = "download",
  export = "upload",
  share = "upload",
  write = "edit",
  pencil = "edit",
  rename = "edit",
  add = "plus",
  create = "plus",
  new = "plus",
  subtract = "minus",
  account = "user",
  profile = "user",
  person = "user",
  people = "users",
  team = "users",
  friends = "users",
  aim = "target",
  focus = "target",
  scope = "crosshair",
  dead = "skull",
  death = "skull",
  flame = "fire",
  hot = "fire",
  day = "sun",
  light = "sun",
  night = "moon",
  dark = "moon",
  weather = "cloud",
  cold = "snowflake",
  freeze = "snowflake",
  winter = "snowflake",
  block = "ban",
  mute = "ban",
  help = "question",
  faq = "question",
  guide = "book",
  docs = "book",
  wiki = "book",
  stats = "chart",
  graph = "chart",
  analytics = "chart",
  win = "trophy",
  champion = "trophy",
  award = "medal",
  fly = "rocket",
  launch = "rocket",
  more = "grid",
  tiles = "grid",
  menu = "list",
  rows = "list",
  funnel = "filter",
  location = "pin",
  marker = "pin",
  photo = "image",
  picture = "image",
  gallery = "image",
  song = "music",
  note = "music",
  audio = "music",
  sound = "volume",
  speaker = "volume",
  voice = "volume",
  pointer = "click",
  cursor = "click",
  tap = "click",
  button = "click",
  press = "click",
}

local IconBuilders = {}

-- Vector helpers (coordinates are 0-1 inside the square icon holder)
function IconEngine.Path(h, c, z, points, closed, thickness)
  local t = thickness or 1.5
  local count = closed and #points or (#points - 1)
  for i = 1, count do
    local a, b = points[i], points[(i % #points) + 1]
    local dx, dy = b[1] - a[1], b[2] - a[2]
    AddPart(h, {Pos = UDim2.new((a[1] + b[1]) / 2, 0, (a[2] + b[2]) / 2, 0), Size = UDim2.new(math.sqrt(dx * dx + dy * dy), t, 0, t), Rot = math.deg(math.atan2(dy, dx)), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  end
end

function IconEngine.Dot(h, c, z, x, y, d)
  AddPart(h, {Pos = UDim2.new(x, 0, y, 0), Size = UDim2.new(d, 0, d, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

function IconEngine.Ring(h, c, z, x, y, d)
  AddPart(h, {Pos = UDim2.new(x, 0, y, 0), Size = UDim2.new(d, 0, d, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
end

-- [ ICONS ]
IconBuilders.hub_logo = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.68, 0, 0.68, 0), Rot = 45, Color = c, Stroke = 1.6, Radius = UDim.new(0, 3), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Rot = 45, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.general = function(h, c, z)
  local positions = {
    UDim2.new(0.27, 0, 0.27, 0),
    UDim2.new(0.73, 0, 0.27, 0),
    UDim2.new(0.27, 0, 0.73, 0),
    UDim2.new(0.73, 0, 0.73, 0),
  }
  for i, pos in ipairs(positions) do
    AddPart(h, {Pos = pos, Size = UDim2.new(0.32, 0, 0.32, 0), Color = c, Fill = (i == 1), Stroke = (i ~= 1) and 1.3 or nil, Radius = UDim.new(0, 2), ZIndex = z})
  end
end

IconBuilders.raids = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.68, 0, 0.68, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.1, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.9, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.1, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.9, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.hogyoku = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.64, 0, 0.64, 0), Rot = 45, Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.26, 0, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.races = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.48, 0), Size = UDim2.new(0.68, 0, 0.72, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 4), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.48, 0), Size = UDim2.new(0, 1.5, 0.44, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.new(0.42, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.visuals = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.88, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.character = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.28, 0), Size = UDim2.new(0.36, 0, 0.36, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.76, 0), Size = UDim2.new(0.74, 0, 0.34, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.settings = function(h, c, z)
  local rows = {
    {y = 0.24, knobX = 0.32},
    {y = 0.50, knobX = 0.70},
    {y = 0.76, knobX = 0.42},
  }
  for _, r in ipairs(rows) do
    AddPart(h, {Pos = UDim2.new(0.5, 0, r.y, 0), Size = UDim2.new(0.84, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(r.knobX, 0, r.y, 0), Size = UDim2.new(0, 5, 0, 5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  end
end

IconBuilders.gear = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.58, 0, 0.58, 0), Color = c, Stroke = 1.5, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.24, 0, 0.24, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 2})
  for i = 0, 7 do
    local deg = i * 45
    local rad = math.rad(deg)
    local tx = 0.5 + math.cos(rad) * 0.38
    local ty = 0.5 + math.sin(rad) * 0.38
    AddPart(h, {Pos = UDim2.new(tx, 0, ty, 0), Size = UDim2.new(0.18, 0, 0.14, 0), Rot = deg, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
  end
end

IconBuilders.cog = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0), Color = c, Stroke = 2, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.22, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 2})
  for i = 0, 5 do
    local deg = i * 60
    local rad = math.rad(deg)
    local tx = 0.5 + math.cos(rad) * 0.37
    local ty = 0.5 + math.sin(rad) * 0.37
    AddPart(h, {Pos = UDim2.new(tx, 0, ty, 0), Size = UDim2.new(0.20, 0, 0.18, 0), Rot = deg, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
  end
end

IconBuilders.games = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.88, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 5), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.3, 0, 0.52, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.3, 0, 0.52, 0), Size = UDim2.new(0, 1.5, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.66, 0, 0.46, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.76, 0, 0.58, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.search = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.42, 0, 0.42, 0), Size = UDim2.new(0.56, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.76, 0, 0.76, 0), Size = UDim2.new(0.32, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.refresh = function(h, c, z)
  -- Open circular arc (clockwise, gap at top-right) + arrowhead
  local cx, cy, r = 0.5, 0.5, 0.34
  local startDeg, endDeg, steps = -40, 250, 14
  local pts = {}
  for i = 0, steps do
    local a = math.rad(startDeg + (endDeg - startDeg) * i / steps)
    pts[#pts + 1] = {cx + r * math.cos(a), cy + r * math.sin(a)}
  end
  IconEngine.Path(h, c, z, pts, false, 1.5)

  -- Arrowhead at the arc's end, pointing along the clockwise tangent
  local a = math.rad(endDeg)
  local tx, ty = cx + r * math.cos(a), cy + r * math.sin(a)
  local dx, dy = -math.sin(a), math.cos(a)
  local nx, ny = -dy, dx
  local len, wid = 0.2, 0.18
  local tipX, tipY = tx + dx * 0.06, ty + dy * 0.06
  IconEngine.Path(h, c, z + 1, {
    {tipX - dx * len + nx * wid, tipY - dy * len + ny * wid},
    {tipX, tipY},
    {tipX - dx * len - nx * wid, tipY - dy * len - ny * wid},
  }, false, 1.5)
end

IconBuilders.minimize = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.54, 0), Size = UDim2.new(0.68, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.maximize = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.restore = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.42, 0, 0.58, 0), Size = UDim2.new(0.5, 0, 0.5, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.6, 0, 0.4, 0), Size = UDim2.new(0.5, 0, 0.5, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.close = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.76, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.76, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.chevron = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.52, 0, 0.36, 0), Size = UDim2.new(0.46, 0, 0, 1.6), Rot = 42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.52, 0, 0.64, 0), Size = UDim2.new(0.46, 0, 0, 1.6), Rot = -42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.spark = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.55, 0, 0.55, 0), Rot = 45, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.resize_grip = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.52, 0, 0.52, 0), Size = UDim2.new(0.74, 0, 0, 1.5), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.73, 0, 0.73, 0), Size = UDim2.new(0.40, 0, 0, 1.5), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.sidebar = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0.72, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.36, 0, 0.5, 0), Size = UDim2.new(0, 1.5, 0.68, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.38, 0), Size = UDim2.new(0.28, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.62, 0), Size = UDim2.new(0.28, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.click = function(h, c, z)
  IconEngine.Path(h, c, z + 1, {
    {0.375, 0.375},
    {0.583, 0.875},
    {0.658, 0.658},
    {0.875, 0.583},
  }, true, 1.4)
  IconEngine.Path(h, c, z, { {0.583, 0.171}, {0.500, 0.250} }, false, 1.3)
  IconEngine.Path(h, c, z, { {0.300, 0.092}, {0.333, 0.213} }, false, 1.3)
  IconEngine.Path(h, c, z, { {0.092, 0.300}, {0.213, 0.333} }, false, 1.3)
  IconEngine.Path(h, c, z, { {0.250, 0.500}, {0.171, 0.583} }, false, 1.3)
end

IconBuilders.home = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.32, 0, 0.30, 0), Size = UDim2.new(0.50, 0, 0, 1.6), Rot = -38, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.68, 0, 0.30, 0), Size = UDim2.new(0.50, 0, 0, 1.6), Rot = 38, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.60, 0, 0.44, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.72, 0), Size = UDim2.new(0.20, 0, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.farm = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.54, 0), Size = UDim2.new(0, 1.6, 0.56, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.32, 0, 0.34, 0), Size = UDim2.new(0.34, 0, 0.20, 0), Rot = 32, Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.68, 0, 0.30, 0), Size = UDim2.new(0.34, 0, 0.20, 0), Rot = -32, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.84, 0), Size = UDim2.new(0.66, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.money = function(h, c, z)
  IconEngine.Ring(h, c, z, 0.5, 0.5, 0.86)
  IconEngine.Path(h, c, z, {{0.63, 0.33}, {0.42, 0.33}, {0.36, 0.41}, {0.42, 0.49}, {0.58, 0.51}, {0.64, 0.59}, {0.58, 0.67}, {0.37, 0.67}})
  IconEngine.Path(h, c, z, {{0.5, 0.23}, {0.5, 0.77}})
end

IconBuilders.combat = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.46, 0), Size = UDim2.new(0.82, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.46, 0), Size = UDim2.new(0.82, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.28, 0, 0.72, 0), Size = UDim2.new(0.28, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.72, 0, 0.72, 0), Size = UDim2.new(0.28, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.sword = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.56, 0, 0.44, 0), Size = UDim2.new(0.76, 0, 0, 2.0), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.34, 0, 0.66, 0), Size = UDim2.new(0.34, 0, 0, 1.8), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.22, 0, 0.78, 0), Size = UDim2.new(0.18, 0, 0.18, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.teleport = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.46, 0, 0.56, 0), Size = UDim2.new(0.64, 0, 0.64, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.38, 0), Size = UDim2.new(0.44, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.72, 0, 0.22, 0), Size = UDim2.new(0.26, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.80, 0, 0.30, 0), Size = UDim2.new(0, 1.6, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.map = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.08, 0.2}, {0.36, 0.1}, {0.64, 0.2}, {0.92, 0.1}, {0.92, 0.8}, {0.64, 0.9}, {0.36, 0.8}, {0.08, 0.9}}, true)
  IconEngine.Path(h, c, z, {{0.36, 0.1}, {0.36, 0.8}})
  IconEngine.Path(h, c, z, {{0.64, 0.2}, {0.64, 0.9}})
end

IconBuilders.server = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.82, 0, 0.30, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 3), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.70, 0), Size = UDim2.new(0.82, 0, 0.30, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 3), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.24, 0, 0.30, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.24, 0, 0.70, 0), Size = UDim2.new(0, 2.5, 0, 2.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.64, 0, 0.30, 0), Size = UDim2.new(0.24, 0, 0, 1.3), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.64, 0, 0.70, 0), Size = UDim2.new(0.24, 0, 0, 1.3), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.globe = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.82, 0, 0.82, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.38, 0, 0.82, 0), Color = c, Stroke = 1.2, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.80, 0, 0, 1.3), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.shop = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.18, 0.3}, {0.82, 0.3}, {0.88, 0.9}, {0.12, 0.9}}, true)
  IconEngine.Path(h, c, z, {{0.34, 0.42}, {0.34, 0.22}, {0.42, 0.1}, {0.58, 0.1}, {0.66, 0.22}, {0.66, 0.42}})
end

IconBuilders.misc = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.86, 0, 0.54, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.28, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.50, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.72, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.wrench = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.14, 0.74}, {0.46, 0.42}, {0.42, 0.24}, {0.54, 0.1}, {0.72, 0.08}, {0.6, 0.22}, {0.64, 0.36}, {0.78, 0.4}, {0.92, 0.28}, {0.9, 0.46}, {0.76, 0.58}, {0.58, 0.54}, {0.26, 0.86}, {0.14, 0.86}}, true)
end

IconBuilders.info = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0.84, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0, 2.4, 0, 2.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.8, 0.30, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.warning = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.5, 0.1}, {0.94, 0.86}, {0.06, 0.86}}, true)
  IconEngine.Path(h, c, z, {{0.5, 0.38}, {0.5, 0.6}})
  IconEngine.Dot(h, c, z, 0.5, 0.74, 0.1)
end

IconBuilders.shield = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.5, 0.06}, {0.86, 0.2}, {0.82, 0.6}, {0.68, 0.8}, {0.5, 0.94}, {0.32, 0.8}, {0.18, 0.6}, {0.14, 0.2}}, true)
  IconEngine.Path(h, c, z, {{0.34, 0.48}, {0.46, 0.6}, {0.68, 0.36}})
end

IconBuilders.key = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.28, 0, 0.5, 0), Size = UDim2.new(0.38, 0, 0.38, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.66, 0, 0.5, 0), Size = UDim2.new(0.44, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.72, 0, 0.62, 0), Size = UDim2.new(0, 1.6, 0.18, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.84, 0, 0.60, 0), Size = UDim2.new(0, 1.6, 0.15, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.lock = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.40, 0, 0.34, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.68, 0, 0.46, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0, 2.6, 0, 4.2), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
end

IconBuilders.save = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.76, 0, 0.76, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.46, 0, 0.25, 0), Size = UDim2.new(0.36, 0, 0.22, 0), Color = c, Stroke = 1.2, Radius = UDim.new(0, 1), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.68, 0), Size = UDim2.new(0.46, 0, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.folder = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.08, 0.2}, {0.38, 0.2}, {0.48, 0.32}, {0.92, 0.32}, {0.92, 0.82}, {0.08, 0.82}}, true)
end

IconBuilders.trash = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.18, 0), Size = UDim2.new(0.28, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.28, 0), Size = UDim2.new(0.76, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.56, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.42, 0, 0.62, 0), Size = UDim2.new(0, 1.3, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.58, 0, 0.62, 0), Size = UDim2.new(0, 1.3, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.copy = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.38, 0, 0.38, 0), Size = UDim2.new(0.50, 0, 0.56, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.62, 0), Size = UDim2.new(0.50, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.link = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.36, 0, 0.62, 0), Size = UDim2.new(0.46, 0, 0.26, 0), Rot = -45, Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.64, 0, 0.38, 0), Size = UDim2.new(0.46, 0, 0.26, 0), Rot = -45, Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.discord = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.34, 0.2}, {0.18, 0.28}, {0.08, 0.62}, {0.1, 0.74}, {0.3, 0.84}, {0.38, 0.72}, {0.62, 0.72}, {0.7, 0.84}, {0.9, 0.74}, {0.92, 0.62}, {0.82, 0.28}, {0.66, 0.2}, {0.6, 0.28}, {0.4, 0.28}}, true)
  IconEngine.Dot(h, c, z, 0.36, 0.52, 0.14)
  IconEngine.Dot(h, c, z, 0.64, 0.52, 0.14)
end

IconBuilders.play = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.30, 0, 0.50, 0), Size = UDim2.new(0, 1.8, 0.64, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.55, 0, 0.36, 0), Size = UDim2.new(0.56, 0, 0, 1.8), Rot = 30, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.55, 0, 0.64, 0), Size = UDim2.new(0.56, 0, 0, 1.8), Rot = -30, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.eye = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.88, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.check = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.32, 0, 0.58, 0), Size = UDim2.new(0.34, 0, 0, 1.8), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.60, 0, 0.48, 0), Size = UDim2.new(0.56, 0, 0, 1.8), Rot = -48, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.star = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.5, 0.07}, {0.618, 0.368}, {0.937, 0.388}, {0.69, 0.592}, {0.77, 0.902}, {0.5, 0.73}, {0.23, 0.902}, {0.31, 0.592}, {0.063, 0.388}, {0.382, 0.368}}, true)
end

IconBuilders.power = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.56, 0), Size = UDim2.new(0.70, 0, 0.70, 0), Color = c, Stroke = 1.5, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.26, 0), Size = UDim2.new(0, 1.8, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.logout = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.34, 0, 0.5, 0), Size = UDim2.new(0.42, 0, 0.70, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.5, 0), Size = UDim2.new(0.34, 0, 0, 1.7), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.76, 0, 0.36, 0), Size = UDim2.new(0.22, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.76, 0, 0.64, 0), Size = UDim2.new(0.22, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.code = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.30, 0, 0.42, 0), Size = UDim2.new(0.32, 0, 0, 1.7), Rot = -55, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.30, 0, 0.58, 0), Size = UDim2.new(0.32, 0, 0, 1.7), Rot = 55, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.70, 0, 0.42, 0), Size = UDim2.new(0.32, 0, 0, 1.7), Rot = 55, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.70, 0, 0.58, 0), Size = UDim2.new(0.32, 0, 0, 1.7), Rot = -55, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.terminal = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.86, 0, 0.68, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.32, 0, 0.40, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Rot = -50, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.32, 0, 0.56, 0), Size = UDim2.new(0.22, 0, 0, 1.5), Rot = 50, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.60, 0, 0.64, 0), Size = UDim2.new(0.26, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.heart = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.55, 0), Size = UDim2.new(0.48, 0, 0.48, 0), Rot = 45, Color = c, Fill = true, ZIndex = z})
  IconEngine.Dot(h, c, z, 0.33, 0.38, 0.48)
  IconEngine.Dot(h, c, z, 0.67, 0.38, 0.48)
end

IconBuilders.zap = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.58, 0.06}, {0.18, 0.56}, {0.48, 0.56}, {0.42, 0.94}, {0.82, 0.44}, {0.52, 0.44}}, true)
end

IconBuilders.flag = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.26, 0, 0.52, 0), Size = UDim2.new(0, 1.7, 0.76, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.58, 0, 0.32, 0), Size = UDim2.new(0.52, 0, 0.34, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.crown = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.16, 0.72}, {0.08, 0.26}, {0.32, 0.46}, {0.5, 0.16}, {0.68, 0.46}, {0.92, 0.26}, {0.84, 0.72}}, true)
  IconEngine.Path(h, c, z, {{0.18, 0.88}, {0.82, 0.88}})
end

IconBuilders.gem = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.28, 0.14}, {0.72, 0.14}, {0.92, 0.38}, {0.5, 0.9}, {0.08, 0.38}}, true)
  IconEngine.Path(h, c, z, {{0.08, 0.38}, {0.92, 0.38}})
  IconEngine.Path(h, c, z, {{0.36, 0.38}, {0.5, 0.9}, {0.64, 0.38}})
end

IconBuilders.gift = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.1, 0.3}, {0.9, 0.3}, {0.9, 0.46}, {0.1, 0.46}}, true)
  IconEngine.Path(h, c, z, {{0.18, 0.46}, {0.18, 0.9}, {0.82, 0.9}, {0.82, 0.46}})
  IconEngine.Path(h, c, z, {{0.5, 0.3}, {0.5, 0.9}})
  IconEngine.Path(h, c, z, {{0.5, 0.3}, {0.3, 0.22}, {0.3, 0.1}, {0.42, 0.1}, {0.5, 0.3}, {0.58, 0.1}, {0.7, 0.1}, {0.7, 0.22}, {0.5, 0.3}})
end

IconBuilders.timer = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0.70, 0, 0.70, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.6, 0.28, 0), Rot = -42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.38, 0, 0.16, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.16, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.bell = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.14, 0.72}, {0.24, 0.6}, {0.24, 0.38}, {0.34, 0.2}, {0.5, 0.14}, {0.66, 0.2}, {0.76, 0.38}, {0.76, 0.6}, {0.86, 0.72}}, true)
  IconEngine.Path(h, c, z, {{0.5, 0.06}, {0.5, 0.14}})
  IconEngine.Path(h, c, z, {{0.42, 0.88}, {0.58, 0.88}})
end

IconBuilders.download = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.5, 0.08}, {0.5, 0.62}})
  IconEngine.Path(h, c, z, {{0.28, 0.42}, {0.5, 0.64}, {0.72, 0.42}})
  IconEngine.Path(h, c, z, {{0.14, 0.7}, {0.14, 0.88}, {0.86, 0.88}, {0.86, 0.7}})
end

IconBuilders.upload = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.5, 0.1}, {0.5, 0.64}})
  IconEngine.Path(h, c, z, {{0.28, 0.32}, {0.5, 0.1}, {0.72, 0.32}})
  IconEngine.Path(h, c, z, {{0.14, 0.7}, {0.14, 0.88}, {0.86, 0.88}, {0.86, 0.7}})
end

IconBuilders.edit = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.12, 0.88}, {0.18, 0.66}, {0.68, 0.16}, {0.84, 0.32}, {0.34, 0.82}}, true)
  IconEngine.Path(h, c, z, {{0.58, 0.26}, {0.74, 0.42}})
end

IconBuilders.plus = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.70, 0, 0, 2.0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 2.0, 0.70, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.minus = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.70, 0, 0, 2.0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.user = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.32, 0), Size = UDim2.new(0.36, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.78, 0), Size = UDim2.new(0.70, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.users = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.36, 0, 0.34, 0), Size = UDim2.new(0.30, 0, 0.30, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.40, 0, 0.76, 0), Size = UDim2.new(0.54, 0, 0.32, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.70, 0, 0.36, 0), Size = UDim2.new(0.26, 0, 0.26, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.72, 0, 0.74, 0), Size = UDim2.new(0.42, 0, 0.28, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.target = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.82, 0, 0.82, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.48, 0, 0.48, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.crosshair = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.80, 0, 0.80, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 1.6, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.26, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.skull = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.new(0.64, 0, 0.62, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.38, 0, 0.42, 0), Size = UDim2.new(0.14, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.42, 0), Size = UDim2.new(0.14, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.42, 0, 0.76, 0), Size = UDim2.new(0, 1.4, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.58, 0, 0.76, 0), Size = UDim2.new(0, 1.4, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.fire = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.52, 0.06}, {0.72, 0.3}, {0.82, 0.54}, {0.76, 0.78}, {0.6, 0.91}, {0.4, 0.91}, {0.24, 0.78}, {0.18, 0.56}, {0.32, 0.34}, {0.4, 0.5}})
  IconEngine.Path(h, c, z, {{0.4, 0.5}, {0.52, 0.06}})
  IconEngine.Path(h, c, z, {{0.5, 0.58}, {0.62, 0.76}, {0.5, 0.9}, {0.38, 0.76}}, true)
end

IconBuilders.sun = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.44, 0, 0.44, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  for i = 0, 7 do
    local a = math.rad(i * 45)
    AddPart(h, {
      Pos = UDim2.new(0.5 + math.cos(a) * 0.34, 0, 0.5 + math.sin(a) * 0.34, 0),
      Size = UDim2.new(0.20, 0, 0, 1.6),
      Rot = math.deg(a),
      Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z,
    })
  end
end

IconBuilders.moon = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.44, 0, 0.5, 0), Size = UDim2.new(0.72, 0, 0.72, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  local cutout = AddPart(h, {Pos = UDim2.new(0.63, 0, 0.40, 0), Size = UDim2.new(0.58, 0, 0.58, 0), Color = THEME.Canvas, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
  cutout:SetAttribute("IconTintFill", nil)
  cutout:SetAttribute("IconTintCutout", true)
end

IconBuilders.cloud = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.38, 0, 0.44, 0), Size = UDim2.new(0.40, 0, 0.40, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.52, 0), Size = UDim2.new(0.46, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.66, 0), Size = UDim2.new(0.72, 0, 0.26, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.snowflake = function(h, c, z)
  for i = 0, 2 do
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0, 1.5), Rot = i * 60, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  end
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.14, 0, 0.14, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.ban = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.82, 0, 0.82, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.74, 0, 0, 1.7), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.question = function(h, c, z)
  IconEngine.Ring(h, c, z, 0.5, 0.5, 0.86)
  IconEngine.Path(h, c, z, {{0.37, 0.38}, {0.41, 0.29}, {0.5, 0.26}, {0.6, 0.29}, {0.63, 0.39}, {0.59, 0.47}, {0.5, 0.53}, {0.5, 0.6}})
  IconEngine.Dot(h, c, z, 0.5, 0.74, 0.1)
end

IconBuilders.book = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.5, 0.24}, {0.32, 0.14}, {0.08, 0.16}, {0.08, 0.78}, {0.32, 0.76}, {0.5, 0.86}, {0.68, 0.76}, {0.92, 0.78}, {0.92, 0.16}, {0.68, 0.14}}, true)
  IconEngine.Path(h, c, z, {{0.5, 0.24}, {0.5, 0.86}})
end

IconBuilders.chart = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.28, 0, 0.62, 0), Size = UDim2.new(0.14, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.14, 0, 0.56, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.72, 0, 0.40, 0), Size = UDim2.new(0.14, 0, 0.80, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.80, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.trophy = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.28, 0.12}, {0.72, 0.12}, {0.72, 0.4}, {0.62, 0.56}, {0.5, 0.6}, {0.38, 0.56}, {0.28, 0.4}}, true)
  IconEngine.Path(h, c, z, {{0.28, 0.2}, {0.1, 0.2}, {0.14, 0.4}, {0.32, 0.46}})
  IconEngine.Path(h, c, z, {{0.72, 0.2}, {0.9, 0.2}, {0.86, 0.4}, {0.68, 0.46}})
  IconEngine.Path(h, c, z, {{0.5, 0.6}, {0.5, 0.86}})
  IconEngine.Path(h, c, z, {{0.32, 0.88}, {0.68, 0.88}})
end

IconBuilders.medal = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.22, 0.08}, {0.42, 0.42}})
  IconEngine.Path(h, c, z, {{0.78, 0.08}, {0.58, 0.42}})
  IconEngine.Path(h, c, z, {{0.42, 0.08}, {0.55, 0.3}})
  IconEngine.Ring(h, c, z, 0.5, 0.66, 0.46)
  IconEngine.Dot(h, c, z, 0.5, 0.66, 0.14)
end

IconBuilders.rocket = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.5, 0.06}, {0.66, 0.24}, {0.68, 0.5}, {0.62, 0.7}, {0.38, 0.7}, {0.32, 0.5}, {0.34, 0.24}}, true)
  IconEngine.Ring(h, c, z, 0.5, 0.36, 0.12)
  IconEngine.Path(h, c, z, {{0.32, 0.5}, {0.16, 0.68}, {0.18, 0.82}, {0.38, 0.7}})
  IconEngine.Path(h, c, z, {{0.68, 0.5}, {0.84, 0.68}, {0.82, 0.82}, {0.62, 0.7}})
  IconEngine.Path(h, c, z, {{0.5, 0.82}, {0.5, 0.94}})
end

IconBuilders.grid = function(h, c, z)
  local cells = {
    UDim2.new(0.28, 0, 0.28, 0),
    UDim2.new(0.72, 0, 0.28, 0),
    UDim2.new(0.28, 0, 0.72, 0),
    UDim2.new(0.72, 0, 0.72, 0),
  }
  for i, pos in ipairs(cells) do
    AddPart(h, {Pos = pos, Size = UDim2.new(0.36, 0, 0.36, 0), Color = c, Fill = (i % 2 == 0), Stroke = (i % 2 == 1) and 1.3 or nil, Radius = UDim.new(0, 2), ZIndex = z})
  end
end

IconBuilders.list = function(h, c, z)
  for i = 0, 2 do
    local y = 0.28 + i * 0.22
    AddPart(h, {Pos = UDim2.new(0.22, 0, y, 0), Size = UDim2.new(0, 2.4, 0, 2.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.60, 0, y, 0), Size = UDim2.new(0.52, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  end
end

IconBuilders.filter = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.1, 0.16}, {0.9, 0.16}, {0.6, 0.5}, {0.6, 0.78}, {0.4, 0.9}, {0.4, 0.5}}, true)
end

IconBuilders.pin = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.5, 0.94}, {0.26, 0.58}, {0.2, 0.38}, {0.29, 0.18}, {0.5, 0.08}, {0.71, 0.18}, {0.8, 0.38}, {0.74, 0.58}}, true)
  IconEngine.Ring(h, c, z, 0.5, 0.38, 0.18)
end

IconBuilders.camera = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.80, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 4), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.new(0.30, 0, 0.14, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.image = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.1, 0.14}, {0.9, 0.14}, {0.9, 0.86}, {0.1, 0.86}}, true)
  IconEngine.Dot(h, c, z, 0.32, 0.36, 0.16)
  IconEngine.Path(h, c, z, {{0.12, 0.8}, {0.38, 0.56}, {0.52, 0.68}, {0.68, 0.48}, {0.88, 0.7}})
end

IconBuilders.music = function(h, c, z)
  AddPart(h, {Pos = UDim2.new(0.62, 0, 0.36, 0), Size = UDim2.new(0, 1.8, 0.44, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
  AddPart(h, {Pos = UDim2.new(0.72, 0, 0.28, 0), Size = UDim2.new(0.24, 0, 0.16, 0), Rot = -18, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
  AddPart(h, {Pos = UDim2.new(0.38, 0, 0.68, 0), Size = UDim2.new(0.24, 0, 0.20, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.volume = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.1, 0.36}, {0.26, 0.36}, {0.48, 0.16}, {0.48, 0.84}, {0.26, 0.64}, {0.1, 0.64}}, true)
  IconEngine.Path(h, c, z, {{0.64, 0.36}, {0.71, 0.5}, {0.64, 0.64}})
  IconEngine.Path(h, c, z, {{0.77, 0.22}, {0.9, 0.5}, {0.77, 0.78}})
end

IconBuilders.activity = function(h, c, z)
  IconEngine.Path(h, c, z, {{0.06, 0.52}, {0.28, 0.52}, {0.4, 0.16}, {0.6, 0.86}, {0.72, 0.52}, {0.94, 0.52}})
end

IconBuilders.emotes = function(h, c, z)
  IconEngine.Ring(h, c, z, 0.5, 0.5, 0.86)
  IconEngine.Dot(h, c, z, 0.35, 0.42, 0.10)
  IconEngine.Dot(h, c, z, 0.65, 0.42, 0.10)
  IconEngine.Path(h, c, z, {{0.28, 0.62}, {0.4, 0.74}, {0.6, 0.74}, {0.72, 0.62}})
end

IconBuilders.palette = function(h, c, z)
  IconEngine.Ring(h, c, z, 0.5, 0.5, 0.82)
  IconEngine.Dot(h, c, z, 0.34, 0.36, 0.13)
  IconEngine.Dot(h, c, z, 0.58, 0.27, 0.13)
  IconEngine.Dot(h, c, z, 0.72, 0.46, 0.13)
  IconEngine.Dot(h, c, z, 0.34, 0.64, 0.13)
  IconEngine.Ring(h, c, z, 0.62, 0.7, 0.16)
end


-- Compact helpers for extra vector icons
local P, D, R = IconEngine.Path, IconEngine.Dot, IconEngine.Ring
local function S(h, c, z, x1, y1, x2, y2, t)
  P(h, c, z, {{x1, y1}, {x2, y2}}, false, t or 1.5)
end
local function B(h, c, z, x, y, w, ht, rot, fill, stroke, rx, pill)
  AddPart(h, {
    Pos = UDim2.new(x, 0, y, 0),
    Size = UDim2.new(w, 0, ht, 0),
    Rot = rot or 0,
    Color = c,
    Fill = fill,
    Stroke = stroke,
    Radius = pill and UDim.new(1, 0) or (rx and rx > 0 and UDim.new(0, rx) or nil),
    ZIndex = z,
  })
end

-- [ EXTRA ICONS (355) ]

IconBuilders.arrow_up = function(h, c, z) S(h,c,z,0.5,0.86,0.5,0.16) P(h,c,z,{{0.24,0.42},{0.5,0.14},{0.76,0.42}}) end
IconBuilders.arrow_down = function(h, c, z) S(h,c,z,0.5,0.14,0.5,0.84) P(h,c,z,{{0.24,0.58},{0.5,0.86},{0.76,0.58}}) end
IconBuilders.arrow_left = function(h, c, z) S(h,c,z,0.86,0.5,0.16,0.5) P(h,c,z,{{0.42,0.24},{0.14,0.5},{0.42,0.76}}) end
IconBuilders.arrow_right = function(h, c, z) S(h,c,z,0.14,0.5,0.84,0.5) P(h,c,z,{{0.58,0.24},{0.86,0.5},{0.58,0.76}}) end
IconBuilders.chevron_up = function(h, c, z) P(h,c,z,{{0.2,0.62},{0.5,0.32},{0.8,0.62}},false,1.6) end
IconBuilders.chevron_down = function(h, c, z) P(h,c,z,{{0.2,0.38},{0.5,0.68},{0.8,0.38}},false,1.6) end
IconBuilders.chevron_left = function(h, c, z) P(h,c,z,{{0.62,0.2},{0.32,0.5},{0.62,0.8}},false,1.6) end
IconBuilders.chevron_right = function(h, c, z) P(h,c,z,{{0.38,0.2},{0.68,0.5},{0.38,0.8}},false,1.6) end
IconBuilders.chevrons_up = function(h, c, z) P(h,c,z,{{0.24,0.76},{0.5,0.52},{0.76,0.76}}) P(h,c,z,{{0.24,0.46},{0.5,0.22},{0.76,0.46}}) end
IconBuilders.chevrons_down = function(h, c, z) P(h,c,z,{{0.24,0.24},{0.5,0.48},{0.76,0.24}}) P(h,c,z,{{0.24,0.54},{0.5,0.78},{0.76,0.54}}) end
IconBuilders.chevrons_left = function(h, c, z) P(h,c,z,{{0.76,0.24},{0.52,0.5},{0.76,0.76}}) P(h,c,z,{{0.46,0.24},{0.22,0.5},{0.46,0.76}}) end
IconBuilders.chevrons_right = function(h, c, z) P(h,c,z,{{0.24,0.24},{0.48,0.5},{0.24,0.76}}) P(h,c,z,{{0.54,0.24},{0.78,0.5},{0.54,0.76}}) end
IconBuilders.corner_down_left = function(h, c, z) P(h,c,z,{{0.8,0.2},{0.8,0.64},{0.2,0.64}}) P(h,c,z,{{0.38,0.46},{0.18,0.64},{0.38,0.82}}) end
IconBuilders.corner_down_right = function(h, c, z) P(h,c,z,{{0.2,0.2},{0.2,0.64},{0.8,0.64}}) P(h,c,z,{{0.62,0.46},{0.82,0.64},{0.62,0.82}}) end
IconBuilders.arrow_up_right = function(h, c, z) S(h,c,z,0.22,0.78,0.78,0.22) P(h,c,z,{{0.36,0.22},{0.78,0.22},{0.78,0.64}}) end
IconBuilders.hamburger = function(h, c, z) S(h,c,z,0.14,0.24,0.86,0.24,1.7) S(h,c,z,0.14,0.5,0.86,0.5,1.7) S(h,c,z,0.14,0.76,0.86,0.76,1.7) end
IconBuilders.more_vertical = function(h, c, z) D(h,c,z,0.5,0.22,0.16) D(h,c,z,0.5,0.5,0.16) D(h,c,z,0.5,0.78,0.16) end
IconBuilders.more_horizontal = function(h, c, z) D(h,c,z,0.22,0.5,0.16) D(h,c,z,0.5,0.5,0.16) D(h,c,z,0.78,0.5,0.16) end
IconBuilders.ellipsis = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.42,0,false,1.3,0,true) D(h,c,z,0.28,0.5,0.12) D(h,c,z,0.5,0.5,0.12) D(h,c,z,0.72,0.5,0.12) end
IconBuilders.dashboard = function(h, c, z) B(h,c,z,0.28,0.34,0.32,0.42,0,false,1.3,2) B(h,c,z,0.72,0.24,0.32,0.22,0,true,nil,2) B(h,c,z,0.72,0.66,0.32,0.42,0,false,1.3,2) B(h,c,z,0.28,0.76,0.32,0.22,0,true,nil,2) end
IconBuilders.layers = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.88,0.3},{0.5,0.5},{0.12,0.3}},true) P(h,c,z,{{0.12,0.5},{0.5,0.7},{0.88,0.5}}) P(h,c,z,{{0.12,0.7},{0.5,0.9},{0.88,0.7}}) end
IconBuilders.layout = function(h, c, z) B(h,c,z,0.5,0.5,0.82,0.76,0,false,1.4,2) S(h,c,z,0.1,0.34,0.9,0.34,1.3) S(h,c,z,0.38,0.34,0.38,0.88,1.3) end
IconBuilders.columns = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.74,0,false,1.4,2) S(h,c,z,0.38,0.14,0.38,0.86,1.3) S(h,c,z,0.64,0.14,0.64,0.86,1.3) end
IconBuilders.split = function(h, c, z) B(h,c,z,0.26,0.5,0.34,0.74,0,false,1.3,2) B(h,c,z,0.74,0.5,0.34,0.74,0,false,1.3,2) end
IconBuilders.dock_left = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.72,0,false,1.3,2) B(h,c,z,0.24,0.5,0.24,0.62,0,true,nil,1) end
IconBuilders.dock_right = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.72,0,false,1.3,2) B(h,c,z,0.76,0.5,0.24,0.62,0,true,nil,1) end
IconBuilders.dock_top = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.72,0,false,1.3,2) B(h,c,z,0.5,0.28,0.74,0.2,0,true,nil,1) end
IconBuilders.dock_bottom = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.72,0,false,1.3,2) B(h,c,z,0.5,0.72,0.74,0.2,0,true,nil,1) end
IconBuilders.panel_left = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.74,0,false,1.4,2) S(h,c,z,0.38,0.14,0.38,0.86,1.4) P(h,c,z,{{0.72,0.38},{0.58,0.5},{0.72,0.62}}) end
IconBuilders.panel_right = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.74,0,false,1.4,2) S(h,c,z,0.62,0.14,0.62,0.86,1.4) P(h,c,z,{{0.28,0.38},{0.42,0.5},{0.28,0.62}}) end
IconBuilders.window = function(h, c, z) B(h,c,z,0.5,0.5,0.86,0.72,0,false,1.4,3) S(h,c,z,0.08,0.34,0.92,0.34,1.3) D(h,c,z,0.22,0.24,0.09) D(h,c,z,0.34,0.24,0.09) end
IconBuilders.tabs = function(h, c, z) B(h,c,z,0.5,0.56,0.84,0.62,0,false,1.3,2) B(h,c,z,0.28,0.24,0.36,0.16,0,true,nil,1) B(h,c,z,0.7,0.24,0.32,0.16,0,false,1.2,1) end
IconBuilders.sidebar_open = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.72,0,false,1.3,2) S(h,c,z,0.34,0.14,0.34,0.86,1.3) P(h,c,z,{{0.54,0.36},{0.7,0.5},{0.54,0.64}}) end
IconBuilders.sidebar_close = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.72,0,false,1.3,2) S(h,c,z,0.34,0.14,0.34,0.86,1.3) P(h,c,z,{{0.7,0.36},{0.54,0.5},{0.7,0.64}}) end
IconBuilders.expand = function(h, c, z) P(h,c,z,{{0.62,0.12},{0.88,0.12},{0.88,0.38}}) S(h,c,z,0.58,0.42,0.86,0.14) P(h,c,z,{{0.12,0.62},{0.12,0.88},{0.38,0.88}}) S(h,c,z,0.42,0.58,0.14,0.86) end
IconBuilders.collapse = function(h, c, z) P(h,c,z,{{0.54,0.2},{0.54,0.46},{0.8,0.46}}) S(h,c,z,0.56,0.44,0.88,0.12) P(h,c,z,{{0.2,0.54},{0.46,0.54},{0.46,0.8}}) S(h,c,z,0.44,0.56,0.12,0.88) end
IconBuilders.fullscreen = function(h, c, z) P(h,c,z,{{0.14,0.34},{0.14,0.14},{0.34,0.14}}) P(h,c,z,{{0.66,0.14},{0.86,0.14},{0.86,0.34}}) P(h,c,z,{{0.86,0.66},{0.86,0.86},{0.66,0.86}}) P(h,c,z,{{0.34,0.86},{0.14,0.86},{0.14,0.66}}) end
IconBuilders.exit_fullscreen = function(h, c, z) P(h,c,z,{{0.14,0.36},{0.36,0.36},{0.36,0.14}}) P(h,c,z,{{0.64,0.14},{0.64,0.36},{0.86,0.36}}) P(h,c,z,{{0.64,0.86},{0.64,0.64},{0.86,0.64}}) P(h,c,z,{{0.14,0.64},{0.36,0.64},{0.36,0.86}}) end
IconBuilders.zoom_in = function(h, c, z) R(h,c,z,0.42,0.42,0.56) S(h,c,z,0.63,0.63,0.88,0.88,1.7) S(h,c,z,0.42,0.28,0.42,0.56,1.3) S(h,c,z,0.28,0.42,0.56,0.42,1.3) end
IconBuilders.zoom_out = function(h, c, z) R(h,c,z,0.42,0.42,0.56) S(h,c,z,0.63,0.63,0.88,0.88,1.7) S(h,c,z,0.28,0.42,0.56,0.42,1.3) end
IconBuilders.drag = function(h, c, z) S(h,c,z,0.5,0.12,0.5,0.88) S(h,c,z,0.12,0.5,0.88,0.5) P(h,c,z,{{0.38,0.24},{0.5,0.12},{0.62,0.24}}) P(h,c,z,{{0.38,0.76},{0.5,0.88},{0.62,0.76}}) P(h,c,z,{{0.24,0.38},{0.12,0.5},{0.24,0.62}}) P(h,c,z,{{0.76,0.38},{0.88,0.5},{0.76,0.62}}) end
IconBuilders.grip = function(h, c, z) D(h,c,z,0.36,0.22,0.14) D(h,c,z,0.64,0.22,0.14) D(h,c,z,0.36,0.5,0.14) D(h,c,z,0.64,0.5,0.14) D(h,c,z,0.36,0.78,0.14) D(h,c,z,0.64,0.78,0.14) end
IconBuilders.move = function(h, c, z) B(h,c,z,0.32,0.5,0.38,0.52,0,false,1.3,2) S(h,c,z,0.58,0.5,0.9,0.5) P(h,c,z,{{0.74,0.32},{0.9,0.5},{0.74,0.68}}) end
IconBuilders.sort = function(h, c, z) S(h,c,z,0.3,0.18,0.3,0.82) P(h,c,z,{{0.14,0.36},{0.3,0.18},{0.46,0.36}}) S(h,c,z,0.7,0.18,0.7,0.82) P(h,c,z,{{0.54,0.64},{0.7,0.82},{0.86,0.64}}) end
IconBuilders.sort_asc = function(h, c, z) S(h,c,z,0.14,0.24,0.56,0.24) S(h,c,z,0.14,0.5,0.44,0.5) S(h,c,z,0.14,0.76,0.32,0.76) S(h,c,z,0.74,0.22,0.74,0.84) P(h,c,z,{{0.58,0.4},{0.74,0.2},{0.9,0.4}}) end
IconBuilders.sort_desc = function(h, c, z) S(h,c,z,0.14,0.24,0.32,0.24) S(h,c,z,0.14,0.5,0.44,0.5) S(h,c,z,0.14,0.76,0.56,0.76) S(h,c,z,0.74,0.16,0.74,0.78) P(h,c,z,{{0.58,0.62},{0.74,0.82},{0.9,0.62}}) end
IconBuilders.swap = function(h, c, z) S(h,c,z,0.16,0.34,0.84,0.34) P(h,c,z,{{0.68,0.18},{0.84,0.34},{0.68,0.5}}) S(h,c,z,0.16,0.66,0.84,0.66) P(h,c,z,{{0.32,0.5},{0.16,0.66},{0.32,0.82}}) end
IconBuilders.sync = function(h, c, z) local pts={{},{}} for i=0,8 do local a=math.rad(-150+i*18) pts[1][i+1]={0.5+0.34*math.cos(a),0.5+0.34*math.sin(a)} local b=math.rad(30+i*18) pts[2][i+1]={0.5+0.34*math.cos(b),0.5+0.34*math.sin(b)} end P(h,c,z,pts[1],false,1.4) P(h,c,z,pts[2],false,1.4) P(h,c,z,{{0.72,0.38},{0.84,0.46},{0.88,0.3}}) P(h,c,z,{{0.28,0.62},{0.16,0.54},{0.12,0.7}}) end
IconBuilders.undo = function(h, c, z) P(h,c,z,{{0.22,0.38},{0.66,0.38},{0.84,0.54},{0.84,0.7},{0.66,0.82},{0.34,0.82}}) P(h,c,z,{{0.4,0.2},{0.2,0.38},{0.4,0.56}}) end
IconBuilders.redo = function(h, c, z) P(h,c,z,{{0.78,0.38},{0.34,0.38},{0.16,0.54},{0.16,0.7},{0.34,0.82},{0.66,0.82}}) P(h,c,z,{{0.6,0.2},{0.8,0.38},{0.6,0.56}}) end
IconBuilders.rotate_cw = function(h, c, z) local pts={} for i=0,10 do local a=math.rad(135+i*19) pts[#pts+1]={0.5+0.34*math.cos(a),0.5+0.34*math.sin(a)} end P(h,c,z,pts,false,1.4) P(h,c,z,{{0.68,0.16},{0.84,0.32},{0.64,0.38}}) end
IconBuilders.rotate_ccw = function(h, c, z) local pts={} for i=0,10 do local a=math.rad(45-i*19) pts[#pts+1]={0.5+0.34*math.cos(a),0.5+0.34*math.sin(a)} end P(h,c,z,pts,false,1.4) P(h,c,z,{{0.32,0.16},{0.16,0.32},{0.36,0.38}}) end
IconBuilders.external_link = function(h, c, z) P(h,c,z,{{0.48,0.2},{0.16,0.2},{0.16,0.84},{0.8,0.84},{0.8,0.52}}) S(h,c,z,0.44,0.56,0.86,0.14) P(h,c,z,{{0.58,0.14},{0.86,0.14},{0.86,0.42}}) end
IconBuilders.open_in_new = function(h, c, z) P(h,c,z,{{0.44,0.16},{0.14,0.16},{0.14,0.86},{0.84,0.86},{0.84,0.56}}) B(h,c,z,0.7,0.3,0.42,0.42,0,false,1.3,1) P(h,c,z,{{0.58,0.2},{0.8,0.2},{0.8,0.42}}) S(h,c,z,0.56,0.44,0.78,0.22) end
IconBuilders.unpin = function(h, c, z) P(h,c,z,{{0.5,0.9},{0.26,0.56},{0.24,0.34},{0.34,0.18},{0.5,0.1},{0.66,0.18},{0.76,0.34},{0.74,0.56}},true) S(h,c,z,0.12,0.14,0.88,0.86,1.6) end
IconBuilders.bookmark = function(h, c, z) P(h,c,z,{{0.24,0.12},{0.76,0.12},{0.76,0.9},{0.5,0.68},{0.24,0.9}},true) end
IconBuilders.tag = function(h, c, z) P(h,c,z,{{0.12,0.12},{0.52,0.12},{0.9,0.5},{0.5,0.9},{0.12,0.52}},true) D(h,c,z,0.32,0.32,0.12) end
IconBuilders.tags = function(h, c, z) P(h,c,z,{{0.1,0.16},{0.46,0.16},{0.78,0.48},{0.46,0.82},{0.1,0.46}},true) D(h,c,z,0.28,0.32,0.1) P(h,c,z,{{0.58,0.16},{0.9,0.48},{0.58,0.82}}) end
IconBuilders.badge = function(h, c, z) P(h,c,z,{{0.5,0.08},{0.72,0.18},{0.88,0.38},{0.88,0.62},{0.72,0.82},{0.5,0.92},{0.28,0.82},{0.12,0.62},{0.12,0.38},{0.28,0.18}},true) P(h,c,z,{{0.34,0.52},{0.46,0.64},{0.68,0.38}}) end
IconBuilders.toggle_on = function(h, c, z) B(h,c,z,0.5,0.5,0.88,0.52,0,false,1.4,0,true) D(h,c,z,0.68,0.5,0.32) end
IconBuilders.toggle_off = function(h, c, z) B(h,c,z,0.5,0.5,0.88,0.52,0,false,1.4,0,true) R(h,c,z,0.32,0.5,0.3) S(h,c,z,0.14,0.18,0.86,0.82,1.5) end
IconBuilders.checkbox = function(h, c, z) B(h,c,z,0.5,0.5,0.78,0.78,0,false,1.4,3) P(h,c,z,{{0.28,0.52},{0.44,0.68},{0.74,0.34}},false,1.6) end
IconBuilders.radio = function(h, c, z) R(h,c,z,0.5,0.5,0.82) D(h,c,z,0.5,0.5,0.38) end
IconBuilders.slider = function(h, c, z) S(h,c,z,0.12,0.34,0.88,0.34) D(h,c,z,0.66,0.34,0.22) S(h,c,z,0.12,0.68,0.88,0.68) D(h,c,z,0.34,0.68,0.22) end
IconBuilders.dropdown = function(h, c, z) B(h,c,z,0.5,0.5,0.86,0.56,0,false,1.4,3) P(h,c,z,{{0.34,0.44},{0.5,0.6},{0.66,0.44}}) end
IconBuilders.keyboard = function(h, c, z) B(h,c,z,0.5,0.52,0.9,0.58,0,false,1.4,3) D(h,c,z,0.22,0.4,0.08) D(h,c,z,0.4,0.4,0.08) D(h,c,z,0.6,0.4,0.08) D(h,c,z,0.78,0.4,0.08) S(h,c,z,0.28,0.66,0.72,0.66,1.6) end
IconBuilders.mouse = function(h, c, z) B(h,c,z,0.5,0.5,0.56,0.84,0,false,1.4,0,true) S(h,c,z,0.5,0.22,0.5,0.4,1.6) end
IconBuilders.gamepad = function(h, c, z) B(h,c,z,0.5,0.54,0.88,0.54,0,false,1.4,6) S(h,c,z,0.32,0.24,0.68,0.24) S(h,c,z,0.2,0.54,0.38,0.54) S(h,c,z,0.29,0.45,0.29,0.63) D(h,c,z,0.66,0.48,0.11) D(h,c,z,0.76,0.6,0.11) end
IconBuilders.controller = function(h, c, z) P(h,c,z,{{0.24,0.28},{0.76,0.28},{0.9,0.68},{0.74,0.82},{0.62,0.62},{0.38,0.62},{0.26,0.82},{0.1,0.68}},true) S(h,c,z,0.22,0.48,0.38,0.48) S(h,c,z,0.3,0.4,0.3,0.56) D(h,c,z,0.68,0.44,0.09) D(h,c,z,0.76,0.54,0.09) end
IconBuilders.touch = function(h, c, z) R(h,c,z,0.5,0.26,0.32) B(h,c,z,0.5,0.56,0.24,0.62,0,false,1.4,4) S(h,c,z,0.22,0.18,0.14,0.12) S(h,c,z,0.78,0.18,0.86,0.12) end
IconBuilders.joystick = function(h, c, z) B(h,c,z,0.5,0.78,0.72,0.26,0,false,1.4,2) S(h,c,z,0.5,0.65,0.5,0.34,1.6) D(h,c,z,0.5,0.24,0.26) end
IconBuilders.backspace = function(h, c, z) P(h,c,z,{{0.34,0.24},{0.88,0.24},{0.88,0.76},{0.34,0.76},{0.12,0.5}},true) S(h,c,z,0.48,0.38,0.7,0.62) S(h,c,z,0.7,0.38,0.48,0.62) end
IconBuilders.enter = function(h, c, z) P(h,c,z,{{0.82,0.24},{0.82,0.64},{0.2,0.64}}) P(h,c,z,{{0.38,0.46},{0.18,0.64},{0.38,0.82}}) end
IconBuilders.escape = function(h, c, z) P(h,c,z,{{0.44,0.84},{0.84,0.84},{0.84,0.16},{0.16,0.16},{0.16,0.44}}) S(h,c,z,0.56,0.56,0.16,0.16) P(h,c,z,{{0.4,0.16},{0.16,0.16},{0.16,0.4}}) end
IconBuilders.command = function(h, c, z) B(h,c,z,0.26,0.26,0.24,0.24,0,false,1.3,4) B(h,c,z,0.74,0.26,0.24,0.24,0,false,1.3,4) B(h,c,z,0.26,0.74,0.24,0.24,0,false,1.3,4) B(h,c,z,0.74,0.74,0.24,0.24,0,false,1.3,4) B(h,c,z,0.5,0.5,0.24,0.24,0,false,1.3,0) end
IconBuilders.shortcut = function(h, c, z) B(h,c,z,0.5,0.5,0.8,0.8,0,false,1.4,4) P(h,c,z,{{0.56,0.24},{0.36,0.52},{0.52,0.52},{0.44,0.76},{0.66,0.46},{0.5,0.46}},true) end
IconBuilders.brush = function(h, c, z) P(h,c,z,{{0.78,0.12},{0.88,0.22},{0.48,0.62},{0.38,0.52}},true) P(h,c,z,{{0.38,0.52},{0.2,0.64},{0.14,0.86},{0.36,0.8},{0.48,0.62}},true) end
IconBuilders.eraser = function(h, c, z) P(h,c,z,{{0.58,0.16},{0.88,0.46},{0.46,0.88},{0.16,0.58}},true) S(h,c,z,0.34,0.4,0.64,0.7) S(h,c,z,0.46,0.88,0.88,0.88) end
IconBuilders.eyedropper = function(h, c, z) S(h,c,z,0.18,0.82,0.62,0.38,1.8) S(h,c,z,0.46,0.28,0.72,0.54,1.6) B(h,c,z,0.74,0.26,0.24,0.24,45,true,nil,4) D(h,c,z,0.16,0.84,0.12) end
IconBuilders.paint_bucket = function(h, c, z) P(h,c,z,{{0.16,0.5},{0.54,0.14},{0.82,0.42},{0.44,0.78}},true) D(h,c,z,0.84,0.72,0.18) S(h,c,z,0.34,0.24,0.6,0.5) end
IconBuilders.ruler = function(h, c, z) P(h,c,z,{{0.14,0.68},{0.68,0.14},{0.88,0.34},{0.34,0.88}},true) S(h,c,z,0.32,0.5,0.42,0.6) S(h,c,z,0.48,0.34,0.58,0.44) S(h,c,z,0.58,0.24,0.68,0.34) end
IconBuilders.scissors = function(h, c, z) R(h,c,z,0.28,0.72,0.28) R(h,c,z,0.72,0.72,0.28) S(h,c,z,0.36,0.6,0.78,0.16) S(h,c,z,0.64,0.6,0.22,0.16) end
IconBuilders.paperclip = function(h, c, z) P(h,c,z,{{0.78,0.34},{0.38,0.74},{0.2,0.74},{0.16,0.58},{0.58,0.16},{0.78,0.16},{0.84,0.34},{0.42,0.76},{0.52,0.84},{0.86,0.5}}) end
IconBuilders.autofarm = function(h, c, z) S(h,c,z,0.5,0.86,0.5,0.46) B(h,c,z,0.36,0.54,0.24,0.14,28,true,nil,0,true) B(h,c,z,0.64,0.48,0.24,0.14,-28,true,nil,0,true) P(h,c,z,{{0.24,0.28},{0.5,0.14},{0.76,0.28}}) P(h,c,z,{{0.66,0.14},{0.76,0.28},{0.6,0.32}}) end
IconBuilders.autoclick = function(h, c, z) P(h,c,z,{{0.38,0.38},{0.56,0.86},{0.64,0.64},{0.86,0.56}},true) R(h,c,z,0.34,0.34,0.42) S(h,c,z,0.74,0.14,0.82,0.24) end
IconBuilders.anti_afk = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.86,0.24},{0.8,0.64},{0.5,0.9},{0.2,0.64},{0.14,0.24}},true) P(h,c,z,{{0.38,0.38},{0.62,0.38},{0.38,0.62},{0.62,0.62}}) S(h,c,z,0.2,0.22,0.8,0.78,1.5) end
IconBuilders.afk = function(h, c, z) P(h,c,z,{{0.16,0.28},{0.48,0.28},{0.16,0.72},{0.48,0.72}},false,1.6) P(h,c,z,{{0.58,0.18},{0.84,0.18},{0.58,0.48},{0.84,0.48}},false,1.4) P(h,c,z,{{0.62,0.62},{0.82,0.62},{0.62,0.84},{0.82,0.84}},false,1.3) end
IconBuilders.macro = function(h, c, z) P(h,c,z,{{0.56,0.12},{0.22,0.54},{0.48,0.54},{0.42,0.88},{0.78,0.44},{0.52,0.44}},true) R(h,c,z,0.22,0.24,0.16) R(h,c,z,0.78,0.76,0.16) end
IconBuilders.quest = function(h, c, z) B(h,c,z,0.5,0.5,0.64,0.76,0,false,1.4,3) S(h,c,z,0.5,0.28,0.5,0.54,1.8) D(h,c,z,0.5,0.68,0.1) end
IconBuilders.missions = function(h, c, z) B(h,c,z,0.5,0.54,0.68,0.76,0,false,1.4,3) B(h,c,z,0.5,0.16,0.32,0.14,0,true,nil,2) S(h,c,z,0.32,0.42,0.68,0.42) S(h,c,z,0.32,0.58,0.68,0.58) S(h,c,z,0.32,0.74,0.56,0.74) end
IconBuilders.boss = function(h, c, z) P(h,c,z,{{0.24,0.4},{0.12,0.14},{0.34,0.28},{0.66,0.28},{0.88,0.14},{0.76,0.4},{0.8,0.72},{0.5,0.9},{0.2,0.72}},true) D(h,c,z,0.38,0.54,0.11) D(h,c,z,0.62,0.54,0.11) S(h,c,z,0.38,0.74,0.62,0.74) end
IconBuilders.dungeon = function(h, c, z) P(h,c,z,{{0.16,0.88},{0.16,0.46},{0.3,0.2},{0.5,0.12},{0.7,0.2},{0.84,0.46},{0.84,0.88}},true) S(h,c,z,0.38,0.28,0.38,0.88) S(h,c,z,0.62,0.28,0.62,0.88) S(h,c,z,0.16,0.56,0.84,0.56) end
IconBuilders.wave = function(h, c, z) P(h,c,z,{{0.1,0.42},{0.3,0.26},{0.5,0.42},{0.7,0.26},{0.9,0.42}}) P(h,c,z,{{0.1,0.68},{0.3,0.52},{0.5,0.68},{0.7,0.52},{0.9,0.68}}) end
IconBuilders.portal = function(h, c, z) B(h,c,z,0.5,0.5,0.62,0.86,0,false,1.4,0,true) B(h,c,z,0.5,0.5,0.34,0.52,0,false,1.3,0,true) D(h,c,z,0.5,0.5,0.12) end
IconBuilders.egg = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.72,0.26},{0.8,0.56},{0.72,0.82},{0.5,0.9},{0.28,0.82},{0.2,0.56},{0.28,0.26}},true) end
IconBuilders.egg_crack = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.72,0.26},{0.8,0.56},{0.72,0.82},{0.5,0.9},{0.28,0.82},{0.2,0.56},{0.28,0.26}},true) P(h,c,z,{{0.22,0.52},{0.42,0.44},{0.52,0.6},{0.66,0.46},{0.78,0.56}}) end
IconBuilders.hatch = function(h, c, z) P(h,c,z,{{0.24,0.42},{0.32,0.16},{0.5,0.1},{0.68,0.16},{0.76,0.42},{0.6,0.36},{0.44,0.46},{0.34,0.34}},true) P(h,c,z,{{0.2,0.58},{0.34,0.68},{0.5,0.56},{0.66,0.68},{0.8,0.58},{0.72,0.84},{0.5,0.92},{0.28,0.84}},true) end
IconBuilders.pet = function(h, c, z) D(h,c,z,0.5,0.66,0.34) D(h,c,z,0.24,0.42,0.16) D(h,c,z,0.4,0.24,0.16) D(h,c,z,0.6,0.24,0.16) D(h,c,z,0.76,0.42,0.16) end
IconBuilders.pets = function(h, c, z) D(h,c,z,0.34,0.68,0.26) D(h,c,z,0.2,0.48,0.13) D(h,c,z,0.34,0.36,0.13) D(h,c,z,0.48,0.48,0.13) D(h,c,z,0.7,0.48,0.24) D(h,c,z,0.58,0.28,0.12) D(h,c,z,0.72,0.2,0.12) D(h,c,z,0.84,0.32,0.12) end
IconBuilders.inventory = function(h, c, z) B(h,c,z,0.5,0.5,0.82,0.82,0,false,1.4,2) S(h,c,z,0.38,0.1,0.38,0.9,1.2) S(h,c,z,0.62,0.1,0.62,0.9,1.2) S(h,c,z,0.1,0.38,0.9,0.38,1.2) S(h,c,z,0.1,0.62,0.9,0.62,1.2) end
IconBuilders.backpack = function(h, c, z) B(h,c,z,0.5,0.56,0.64,0.66,0,false,1.4,5) P(h,c,z,{{0.36,0.24},{0.36,0.1},{0.64,0.1},{0.64,0.24}}) B(h,c,z,0.5,0.66,0.42,0.24,0,false,1.2,2) end
IconBuilders.chest = function(h, c, z) B(h,c,z,0.5,0.56,0.8,0.62,0,false,1.4,4) S(h,c,z,0.1,0.46,0.9,0.46,1.4) B(h,c,z,0.5,0.48,0.16,0.2,0,true,nil,1) end
IconBuilders.crate = function(h, c, z) B(h,c,z,0.5,0.5,0.78,0.78,0,false,1.4,2) S(h,c,z,0.14,0.14,0.86,0.86,1.2) S(h,c,z,0.86,0.14,0.14,0.86,1.2) end
IconBuilders.loot = function(h, c, z) P(h,c,z,{{0.34,0.26},{0.66,0.26},{0.58,0.38},{0.78,0.56},{0.72,0.86},{0.28,0.86},{0.22,0.56},{0.42,0.38}},true) S(h,c,z,0.5,0.5,0.5,0.72) S(h,c,z,0.4,0.6,0.6,0.6) end
IconBuilders.gacha = function(h, c, z) R(h,c,z,0.5,0.38,0.62) S(h,c,z,0.2,0.38,0.8,0.38) B(h,c,z,0.5,0.78,0.48,0.22,0,false,1.3,2) D(h,c,z,0.4,0.28,0.12) end
IconBuilders.dice = function(h, c, z) B(h,c,z,0.5,0.5,0.76,0.76,0,false,1.4,4) D(h,c,z,0.32,0.32,0.11) D(h,c,z,0.68,0.32,0.11) D(h,c,z,0.5,0.5,0.11) D(h,c,z,0.32,0.68,0.11) D(h,c,z,0.68,0.68,0.11) end
IconBuilders.puzzle = function(h, c, z) P(h,c,z,{{0.18,0.26},{0.42,0.26},{0.44,0.14},{0.58,0.14},{0.6,0.26},{0.82,0.26},{0.82,0.46},{0.7,0.48},{0.7,0.62},{0.82,0.64},{0.82,0.84},{0.18,0.84}},true) end
IconBuilders.fruit = function(h, c, z) R(h,c,z,0.5,0.58,0.62) S(h,c,z,0.5,0.28,0.56,0.12) B(h,c,z,0.64,0.18,0.2,0.1,25,true,nil,0,true) end
IconBuilders.devil_fruit = function(h, c, z) R(h,c,z,0.5,0.58,0.62) P(h,c,z,{{0.5,0.28},{0.5,0.14},{0.66,0.12}}) P(h,c,z,{{0.38,0.54},{0.46,0.44},{0.58,0.52},{0.52,0.66},{0.4,0.64},{0.46,0.56}}) end
IconBuilders.aura = function(h, c, z) D(h,c,z,0.5,0.5,0.28) R(h,c,z,0.5,0.5,0.58) R(h,c,z,0.5,0.5,0.86) end
IconBuilders.haki = function(h, c, z) P(h,c,z,{{0.5,0.08},{0.58,0.32},{0.84,0.2},{0.66,0.44},{0.92,0.5},{0.66,0.58},{0.84,0.8},{0.58,0.68},{0.5,0.92},{0.42,0.68},{0.16,0.8},{0.34,0.58},{0.08,0.5},{0.34,0.44},{0.16,0.2},{0.42,0.32}},true) end
IconBuilders.spirit = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.72,0.36},{0.74,0.62},{0.5,0.9},{0.26,0.62},{0.28,0.36}},true) R(h,c,z,0.5,0.5,0.22) end
IconBuilders.soul = function(h, c, z) P(h,c,z,{{0.5,0.12},{0.76,0.46},{0.5,0.88},{0.24,0.46}},true) D(h,c,z,0.5,0.48,0.2) end
IconBuilders.mana = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.78,0.54},{0.72,0.78},{0.5,0.9},{0.28,0.78},{0.22,0.54}},true) D(h,c,z,0.5,0.62,0.18) end
IconBuilders.stamina = function(h, c, z) P(h,c,z,{{0.62,0.1},{0.26,0.52},{0.48,0.52},{0.38,0.9},{0.74,0.46},{0.52,0.46}},true) S(h,c,z,0.14,0.84,0.28,0.84) end
IconBuilders.skill = function(h, c, z) P(h,c,z,{{0.5,0.08},{0.6,0.4},{0.92,0.5},{0.6,0.6},{0.5,0.92},{0.4,0.6},{0.08,0.5},{0.4,0.4}},true) end
IconBuilders.skills = function(h, c, z) P(h,c,z,{{0.3,0.14},{0.38,0.32},{0.56,0.4},{0.38,0.48},{0.3,0.66},{0.22,0.48},{0.06,0.4},{0.22,0.32}},true) P(h,c,z,{{0.72,0.42},{0.78,0.56},{0.92,0.62},{0.78,0.68},{0.72,0.82},{0.66,0.68},{0.52,0.62},{0.66,0.56}},true) end
IconBuilders.ability = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.84,0.3},{0.84,0.7},{0.5,0.9},{0.16,0.7},{0.16,0.3}},true) P(h,c,z,{{0.54,0.28},{0.38,0.52},{0.52,0.52},{0.46,0.72},{0.62,0.48},{0.48,0.48}},true) end
IconBuilders.magic = function(h, c, z) S(h,c,z,0.16,0.84,0.66,0.34,1.8) P(h,c,z,{{0.74,0.1},{0.78,0.22},{0.9,0.26},{0.78,0.3},{0.74,0.42},{0.7,0.3},{0.58,0.26},{0.7,0.22}},true) D(h,c,z,0.34,0.24,0.09) end
IconBuilders.wand = function(h, c, z) S(h,c,z,0.14,0.86,0.68,0.32,1.8) B(h,c,z,0.74,0.26,0.18,0.18,45,true,nil,1) end
IconBuilders.staff = function(h, c, z) S(h,c,z,0.22,0.88,0.66,0.3,1.7) R(h,c,z,0.74,0.22,0.24) D(h,c,z,0.74,0.22,0.09) end
IconBuilders.spell = function(h, c, z) P(h,c,z,{{0.5,0.34},{0.26,0.28},{0.1,0.32},{0.1,0.84},{0.26,0.8},{0.5,0.86},{0.74,0.8},{0.9,0.84},{0.9,0.32},{0.74,0.28}},true) S(h,c,z,0.5,0.34,0.5,0.86) P(h,c,z,{{0.5,0.06},{0.54,0.16},{0.64,0.2},{0.54,0.24},{0.5,0.32},{0.46,0.24},{0.36,0.2},{0.46,0.16}},true) end
IconBuilders.bow = function(h, c, z) P(h,c,z,{{0.24,0.14},{0.54,0.24},{0.68,0.5},{0.54,0.76},{0.24,0.86}}) S(h,c,z,0.24,0.14,0.24,0.86,1.2) S(h,c,z,0.16,0.5,0.88,0.5,1.5) P(h,c,z,{{0.76,0.38},{0.9,0.5},{0.76,0.62}}) end
IconBuilders.arrow = function(h, c, z) S(h,c,z,0.16,0.84,0.84,0.16,1.6) P(h,c,z,{{0.58,0.16},{0.84,0.16},{0.84,0.42}}) P(h,c,z,{{0.12,0.72},{0.26,0.74},{0.28,0.88}}) end
IconBuilders.gun = function(h, c, z) P(h,c,z,{{0.16,0.34},{0.86,0.34},{0.86,0.5},{0.46,0.5},{0.36,0.82},{0.18,0.82},{0.26,0.5},{0.16,0.5}},true) S(h,c,z,0.48,0.5,0.44,0.62) end
IconBuilders.rifle = function(h, c, z) P(h,c,z,{{0.1,0.58},{0.28,0.44},{0.88,0.44},{0.88,0.52},{0.58,0.52},{0.54,0.72},{0.44,0.72},{0.46,0.52},{0.26,0.6},{0.1,0.72}},true) S(h,c,z,0.42,0.36,0.62,0.36,1.5) end
IconBuilders.sniper = function(h, c, z) S(h,c,z,0.08,0.52,0.92,0.52,1.8) S(h,c,z,0.34,0.38,0.66,0.38,1.8) S(h,c,z,0.1,0.52,0.22,0.72,1.6) S(h,c,z,0.74,0.52,0.82,0.74,1.3) end
IconBuilders.bullet = function(h, c, z) P(h,c,z,{{0.36,0.86},{0.36,0.38},{0.5,0.12},{0.64,0.38},{0.64,0.86}},true) S(h,c,z,0.36,0.68,0.64,0.68) end
IconBuilders.ammo = function(h, c, z) P(h,c,z,{{0.2,0.84},{0.2,0.38},{0.28,0.18},{0.36,0.38},{0.36,0.84}},true) P(h,c,z,{{0.42,0.84},{0.42,0.38},{0.5,0.18},{0.58,0.38},{0.58,0.84}},true) P(h,c,z,{{0.64,0.84},{0.64,0.38},{0.72,0.18},{0.8,0.38},{0.8,0.84}},true) end
IconBuilders.bomb = function(h, c, z) R(h,c,z,0.44,0.6,0.6) S(h,c,z,0.6,0.36,0.72,0.24) S(h,c,z,0.72,0.24,0.84,0.28) D(h,c,z,0.84,0.16,0.12) end
IconBuilders.explosion = function(h, c, z) P(h,c,z,{{0.5,0.08},{0.6,0.32},{0.84,0.18},{0.7,0.42},{0.92,0.54},{0.68,0.64},{0.8,0.86},{0.56,0.72},{0.44,0.92},{0.36,0.68},{0.12,0.78},{0.28,0.54},{0.08,0.38},{0.34,0.36},{0.24,0.14},{0.46,0.3}},true) end
IconBuilders.axe = function(h, c, z) S(h,c,z,0.2,0.82,0.74,0.28,1.8) P(h,c,z,{{0.52,0.18},{0.78,0.14},{0.86,0.42},{0.62,0.54}},true) end
IconBuilders.pickaxe = function(h, c, z) S(h,c,z,0.2,0.82,0.72,0.3,1.8) P(h,c,z,{{0.3,0.18},{0.58,0.18},{0.82,0.42},{0.82,0.7}}) end
IconBuilders.hammer = function(h, c, z) S(h,c,z,0.2,0.82,0.64,0.38,1.8) B(h,c,z,0.68,0.32,0.44,0.22,45,true,nil,2) end
IconBuilders.shovel = function(h, c, z) S(h,c,z,0.24,0.2,0.72,0.68,1.6) S(h,c,z,0.16,0.28,0.32,0.12,1.6) P(h,c,z,{{0.58,0.68},{0.76,0.56},{0.88,0.88},{0.56,0.76}},true) end
IconBuilders.shield_off = function(h, c, z) P(h,c,z,{{0.5,0.08},{0.84,0.22},{0.8,0.6},{0.5,0.92},{0.2,0.6},{0.16,0.22}},true) S(h,c,z,0.14,0.14,0.86,0.86,1.6) end
IconBuilders.parry = function(h, c, z) P(h,c,z,{{0.44,0.14},{0.74,0.26},{0.7,0.6},{0.44,0.88},{0.18,0.6},{0.14,0.26}},true) P(h,c,z,{{0.88,0.24},{0.64,0.46},{0.86,0.66}}) end
IconBuilders.dodge = function(h, c, z) P(h,c,z,{{0.54,0.22},{0.84,0.5},{0.54,0.78}}) S(h,c,z,0.22,0.5,0.84,0.5) S(h,c,z,0.12,0.3,0.36,0.3) S(h,c,z,0.12,0.7,0.36,0.7) end
IconBuilders.fishing = function(h, c, z) P(h,c,z,{{0.24,0.84},{0.24,0.3},{0.54,0.14},{0.72,0.28}}) S(h,c,z,0.72,0.28,0.72,0.68,1.2) P(h,c,z,{{0.72,0.68},{0.62,0.82},{0.52,0.74}}) end
IconBuilders.rod = function(h, c, z) S(h,c,z,0.16,0.86,0.74,0.16,1.7) R(h,c,z,0.34,0.68,0.18) S(h,c,z,0.74,0.16,0.74,0.74,1.2) end
IconBuilders.fish = function(h, c, z) P(h,c,z,{{0.28,0.5},{0.48,0.28},{0.78,0.36},{0.88,0.5},{0.78,0.64},{0.48,0.72}},true) P(h,c,z,{{0.28,0.5},{0.12,0.32},{0.12,0.68}},true) D(h,c,z,0.72,0.46,0.09) end
IconBuilders.bait = function(h, c, z) S(h,c,z,0.58,0.12,0.58,0.66) P(h,c,z,{{0.58,0.66},{0.46,0.84},{0.28,0.76},{0.3,0.58}}) P(h,c,z,{{0.3,0.58},{0.4,0.5}}) end
IconBuilders.radar = function(h, c, z) R(h,c,z,0.5,0.5,0.84) R(h,c,z,0.5,0.5,0.46) S(h,c,z,0.5,0.5,0.78,0.22) D(h,c,z,0.64,0.62,0.12) end
IconBuilders.esp = function(h, c, z) P(h,c,z,{{0.14,0.32},{0.14,0.14},{0.32,0.14}}) P(h,c,z,{{0.68,0.14},{0.86,0.14},{0.86,0.32}}) P(h,c,z,{{0.86,0.68},{0.86,0.86},{0.68,0.86}}) P(h,c,z,{{0.32,0.86},{0.14,0.86},{0.14,0.68}}) R(h,c,z,0.5,0.4,0.2) S(h,c,z,0.38,0.66,0.62,0.66) end
IconBuilders.hitbox = function(h, c, z) B(h,c,z,0.5,0.5,0.76,0.76,0,false,1.4,2) S(h,c,z,0.12,0.5,0.88,0.5,1.2) S(h,c,z,0.5,0.12,0.5,0.88,1.2) D(h,c,z,0.5,0.5,0.16) end
IconBuilders.wallhack = function(h, c, z) S(h,c,z,0.14,0.24,0.86,0.24) S(h,c,z,0.14,0.76,0.86,0.76) S(h,c,z,0.36,0.12,0.36,0.24) S(h,c,z,0.64,0.76,0.64,0.88) R(h,c,z,0.5,0.5,0.24) D(h,c,z,0.5,0.5,0.1) end
IconBuilders.tracer = function(h, c, z) D(h,c,z,0.5,0.86,0.14) S(h,c,z,0.5,0.86,0.2,0.22) S(h,c,z,0.5,0.86,0.5,0.16) S(h,c,z,0.5,0.86,0.8,0.22) D(h,c,z,0.2,0.22,0.1) D(h,c,z,0.5,0.16,0.1) D(h,c,z,0.8,0.22,0.1) end
IconBuilders.skeleton = function(h, c, z) R(h,c,z,0.5,0.2,0.22) S(h,c,z,0.5,0.31,0.5,0.64) S(h,c,z,0.24,0.44,0.76,0.44) S(h,c,z,0.3,0.54,0.7,0.54) S(h,c,z,0.5,0.64,0.34,0.88) S(h,c,z,0.5,0.64,0.66,0.88) end
IconBuilders.noclip = function(h, c, z) S(h,c,z,0.5,0.12,0.5,0.88,1.8) S(h,c,z,0.12,0.5,0.88,0.5,1.5) P(h,c,z,{{0.72,0.34},{0.88,0.5},{0.72,0.66}}) end
IconBuilders.infinite_jump = function(h, c, z) R(h,c,z,0.34,0.7,0.28) R(h,c,z,0.66,0.7,0.28) P(h,c,z,{{0.32,0.42},{0.5,0.22},{0.68,0.42}}) S(h,c,z,0.5,0.22,0.5,0.54) end
IconBuilders.jump = function(h, c, z) D(h,c,z,0.5,0.2,0.16) P(h,c,z,{{0.18,0.76},{0.34,0.44},{0.66,0.44},{0.82,0.76}}) S(h,c,z,0.2,0.88,0.8,0.88) end
IconBuilders.walk = function(h, c, z) D(h,c,z,0.52,0.18,0.18) S(h,c,z,0.52,0.28,0.48,0.56) S(h,c,z,0.3,0.44,0.7,0.4) S(h,c,z,0.48,0.56,0.32,0.88) S(h,c,z,0.48,0.56,0.68,0.88) end
IconBuilders.sprint = function(h, c, z) D(h,c,z,0.64,0.18,0.18) S(h,c,z,0.58,0.28,0.44,0.56) S(h,c,z,0.28,0.38,0.76,0.44) S(h,c,z,0.44,0.56,0.22,0.84) S(h,c,z,0.44,0.56,0.72,0.82) S(h,c,z,0.1,0.26,0.32,0.26) end
IconBuilders.dash = function(h, c, z) P(h,c,z,{{0.58,0.24},{0.86,0.5},{0.58,0.76}}) S(h,c,z,0.3,0.5,0.84,0.5) S(h,c,z,0.1,0.32,0.42,0.32) S(h,c,z,0.16,0.68,0.42,0.68) end
IconBuilders.glide = function(h, c, z) P(h,c,z,{{0.1,0.46},{0.5,0.18},{0.9,0.46}},true) S(h,c,z,0.5,0.46,0.5,0.74) S(h,c,z,0.36,0.86,0.5,0.74) S(h,c,z,0.64,0.86,0.5,0.74) end
IconBuilders.swim = function(h, c, z) D(h,c,z,0.68,0.3,0.18) P(h,c,z,{{0.24,0.48},{0.48,0.36},{0.64,0.52}}) P(h,c,z,{{0.1,0.72},{0.3,0.62},{0.5,0.72},{0.7,0.62},{0.9,0.72}}) P(h,c,z,{{0.1,0.88},{0.3,0.78},{0.5,0.88},{0.7,0.78},{0.9,0.88}}) end
IconBuilders.climb = function(h, c, z) S(h,c,z,0.28,0.12,0.28,0.88) S(h,c,z,0.72,0.12,0.72,0.88) S(h,c,z,0.28,0.3,0.72,0.3) S(h,c,z,0.28,0.5,0.72,0.5) S(h,c,z,0.28,0.7,0.72,0.7) end
IconBuilders.sit = function(h, c, z) D(h,c,z,0.4,0.22,0.18) P(h,c,z,{{0.38,0.34},{0.38,0.6},{0.66,0.6},{0.66,0.88}}) S(h,c,z,0.24,0.42,0.24,0.88) S(h,c,z,0.24,0.7,0.56,0.7) end
IconBuilders.vehicle = function(h, c, z) P(h,c,z,{{0.12,0.68},{0.12,0.46},{0.28,0.26},{0.68,0.26},{0.84,0.46},{0.88,0.68}},true) R(h,c,z,0.28,0.72,0.22) R(h,c,z,0.72,0.72,0.22) end
IconBuilders.car = function(h, c, z) P(h,c,z,{{0.1,0.64},{0.14,0.44},{0.32,0.26},{0.68,0.26},{0.82,0.44},{0.9,0.52},{0.9,0.64}},true) D(h,c,z,0.28,0.68,0.18) D(h,c,z,0.72,0.68,0.18) end
IconBuilders.bike = function(h, c, z) R(h,c,z,0.24,0.68,0.32) R(h,c,z,0.76,0.68,0.32) P(h,c,z,{{0.24,0.68},{0.44,0.42},{0.68,0.42},{0.48,0.68}},true) S(h,c,z,0.64,0.28,0.76,0.68) end
IconBuilders.boat = function(h, c, z) P(h,c,z,{{0.12,0.64},{0.88,0.64},{0.76,0.84},{0.24,0.84}},true) P(h,c,z,{{0.48,0.56},{0.48,0.14},{0.78,0.56}},true) end
IconBuilders.ship = function(h, c, z) P(h,c,z,{{0.08,0.6},{0.92,0.6},{0.8,0.84},{0.2,0.84}},true) B(h,c,z,0.5,0.44,0.44,0.22,0,false,1.3,1) B(h,c,z,0.46,0.24,0.14,0.14,0,true,nil,1) end
IconBuilders.plane = function(h, c, z) S(h,c,z,0.5,0.1,0.5,0.86,2) P(h,c,z,{{0.1,0.56},{0.5,0.34},{0.9,0.56}}) S(h,c,z,0.34,0.82,0.66,0.82,1.6) end
IconBuilders.helicopter = function(h, c, z) S(h,c,z,0.16,0.22,0.84,0.22,1.6) S(h,c,z,0.5,0.22,0.5,0.36) B(h,c,z,0.42,0.52,0.44,0.3,0,false,1.4,4) S(h,c,z,0.64,0.52,0.88,0.44) S(h,c,z,0.24,0.78,0.64,0.78) end
IconBuilders.magnet = function(h, c, z) P(h,c,z,{{0.22,0.16},{0.22,0.58},{0.34,0.8},{0.5,0.86},{0.66,0.8},{0.78,0.58},{0.78,0.16}}) S(h,c,z,0.14,0.32,0.3,0.32) S(h,c,z,0.7,0.32,0.86,0.32) end
IconBuilders.vacuum = function(h, c, z) P(h,c,z,{{0.18,0.24},{0.38,0.24},{0.68,0.54},{0.54,0.68}},true) S(h,c,z,0.64,0.62,0.84,0.82) D(h,c,z,0.86,0.56,0.09) D(h,c,z,0.88,0.36,0.09) D(h,c,z,0.66,0.86,0.09) end
IconBuilders.collector = function(h, c, z) P(h,c,z,{{0.16,0.46},{0.16,0.86},{0.84,0.86},{0.84,0.46}}) D(h,c,z,0.34,0.24,0.11) D(h,c,z,0.5,0.16,0.11) D(h,c,z,0.66,0.24,0.11) S(h,c,z,0.5,0.36,0.5,0.68) P(h,c,z,{{0.38,0.56},{0.5,0.7},{0.62,0.56}}) end
IconBuilders.magnet_pull = function(h, c, z) P(h,c,z,{{0.2,0.26},{0.2,0.62},{0.32,0.82},{0.48,0.86},{0.64,0.82},{0.76,0.62},{0.76,0.26}}) S(h,c,z,0.48,0.08,0.48,0.46) P(h,c,z,{{0.36,0.34},{0.48,0.48},{0.6,0.34}}) end
IconBuilders.rebirth = function(h, c, z) local pts={} for i=0,11 do local a=math.rad(130+i*20) pts[#pts+1]={0.5+0.36*math.cos(a),0.5+0.36*math.sin(a)} end P(h,c,z,pts,false,1.4) P(h,c,z,{{0.72,0.2},{0.88,0.38},{0.68,0.42}}) D(h,c,z,0.5,0.5,0.2) end
IconBuilders.prestige = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.6,0.34},{0.86,0.36},{0.66,0.54},{0.72,0.8},{0.5,0.66},{0.28,0.8},{0.34,0.54},{0.14,0.36},{0.4,0.34}},true) S(h,c,z,0.28,0.9,0.72,0.9,1.6) end
IconBuilders.level = function(h, c, z) B(h,c,z,0.24,0.74,0.18,0.28,0,true,nil,1) B(h,c,z,0.5,0.64,0.18,0.48,0,true,nil,1) B(h,c,z,0.76,0.52,0.18,0.72,0,true,nil,1) S(h,c,z,0.2,0.34,0.48,0.14) P(h,c,z,{{0.34,0.14},{0.48,0.14},{0.48,0.28}}) end
IconBuilders.xp = function(h, c, z) B(h,c,z,0.5,0.5,0.78,0.56,45,false,1.4,3) D(h,c,z,0.5,0.5,0.22) end
IconBuilders.trade = function(h, c, z) S(h,c,z,0.16,0.34,0.84,0.34) P(h,c,z,{{0.68,0.2},{0.84,0.34},{0.68,0.48}}) S(h,c,z,0.84,0.66,0.16,0.66) P(h,c,z,{{0.32,0.52},{0.16,0.66},{0.32,0.8}}) R(h,c,z,0.5,0.5,0.14) end
IconBuilders.upgrade = function(h, c, z) B(h,c,z,0.5,0.5,0.82,0.82,0,false,1.4,4) P(h,c,z,{{0.3,0.5},{0.5,0.3},{0.7,0.5}}) P(h,c,z,{{0.3,0.7},{0.5,0.5},{0.7,0.7}}) end
IconBuilders.anvil = function(h, c, z) P(h,c,z,{{0.1,0.32},{0.78,0.32},{0.9,0.26},{0.82,0.46},{0.66,0.5},{0.68,0.76},{0.8,0.84},{0.2,0.84},{0.32,0.76},{0.34,0.5},{0.16,0.44}},true) end
IconBuilders.forge = function(h, c, z) P(h,c,z,{{0.14,0.58},{0.82,0.58},{0.72,0.84},{0.24,0.84}},true) S(h,c,z,0.22,0.16,0.6,0.44,1.7) B(h,c,z,0.62,0.4,0.24,0.16,35,true,nil,1) end
IconBuilders.clan = function(h, c, z) P(h,c,z,{{0.24,0.12},{0.76,0.12},{0.76,0.72},{0.5,0.9},{0.24,0.72}},true) S(h,c,z,0.5,0.3,0.5,0.64) S(h,c,z,0.36,0.46,0.64,0.46) end
IconBuilders.guild = function(h, c, z) P(h,c,z,{{0.5,0.08},{0.84,0.22},{0.8,0.62},{0.5,0.92},{0.2,0.62},{0.16,0.22}},true) P(h,c,z,{{0.34,0.38},{0.5,0.54},{0.66,0.38}}) S(h,c,z,0.5,0.28,0.5,0.7) end
IconBuilders.party = function(h, c, z) D(h,c,z,0.5,0.26,0.2) D(h,c,z,0.24,0.48,0.16) D(h,c,z,0.76,0.48,0.16) P(h,c,z,{{0.22,0.82},{0.34,0.64},{0.66,0.64},{0.78,0.82}}) end
IconBuilders.leaderboard = function(h, c, z) B(h,c,z,0.24,0.68,0.2,0.36,0,false,1.3,1) B(h,c,z,0.5,0.56,0.22,0.6,0,true,nil,1) B(h,c,z,0.76,0.72,0.2,0.28,0,false,1.3,1) D(h,c,z,0.5,0.16,0.12) end
IconBuilders.rank_up = function(h, c, z) P(h,c,z,{{0.24,0.38},{0.5,0.14},{0.76,0.38}}) P(h,c,z,{{0.24,0.62},{0.5,0.38},{0.76,0.62}}) P(h,c,z,{{0.24,0.86},{0.5,0.62},{0.76,0.86}}) end
IconBuilders.potion = function(h, c, z) S(h,c,z,0.4,0.14,0.6,0.14,1.6) P(h,c,z,{{0.42,0.14},{0.42,0.34},{0.2,0.56},{0.24,0.84},{0.76,0.84},{0.8,0.56},{0.58,0.34},{0.58,0.14}},true) S(h,c,z,0.26,0.64,0.74,0.64) end
IconBuilders.flask = function(h, c, z) S(h,c,z,0.36,0.12,0.64,0.12,1.6) P(h,c,z,{{0.42,0.12},{0.42,0.34},{0.16,0.86},{0.84,0.86},{0.58,0.34},{0.58,0.12}},true) D(h,c,z,0.46,0.68,0.1) D(h,c,z,0.58,0.56,0.08) end
IconBuilders.elixir = function(h, c, z) S(h,c,z,0.42,0.12,0.58,0.12,1.6) P(h,c,z,{{0.44,0.12},{0.44,0.28},{0.2,0.54},{0.5,0.9},{0.8,0.54},{0.56,0.28},{0.56,0.12}},true) D(h,c,z,0.5,0.58,0.14) end
IconBuilders.bandage = function(h, c, z) B(h,c,z,0.5,0.5,0.86,0.38,-45,false,1.4,0,true) D(h,c,z,0.44,0.46,0.08) D(h,c,z,0.54,0.46,0.08) D(h,c,z,0.44,0.54,0.08) D(h,c,z,0.54,0.54,0.08) end
IconBuilders.medkit = function(h, c, z) B(h,c,z,0.5,0.56,0.82,0.6,0,false,1.4,3) P(h,c,z,{{0.36,0.26},{0.36,0.14},{0.64,0.14},{0.64,0.26}}) S(h,c,z,0.5,0.42,0.5,0.7,1.8) S(h,c,z,0.36,0.56,0.64,0.56,1.8) end
IconBuilders.ghost = function(h, c, z) P(h,c,z,{{0.22,0.84},{0.22,0.42},{0.32,0.18},{0.5,0.1},{0.68,0.18},{0.78,0.42},{0.78,0.84},{0.64,0.74},{0.5,0.86},{0.36,0.74}},true) D(h,c,z,0.38,0.42,0.11) D(h,c,z,0.62,0.42,0.11) end
IconBuilders.angel = function(h, c, z) B(h,c,z,0.5,0.18,0.44,0.14,0,false,1.3,0,true) P(h,c,z,{{0.5,0.42},{0.12,0.3},{0.18,0.62},{0.5,0.78},{0.82,0.62},{0.88,0.3}},true) end
IconBuilders.wings = function(h, c, z) P(h,c,z,{{0.44,0.56},{0.1,0.24},{0.14,0.54},{0.24,0.74},{0.44,0.66}},true) P(h,c,z,{{0.56,0.56},{0.9,0.24},{0.86,0.54},{0.76,0.74},{0.56,0.66}},true) end
IconBuilders.halo = function(h, c, z) B(h,c,z,0.5,0.44,0.84,0.28,-10,false,1.5,0,true) D(h,c,z,0.22,0.72,0.08) D(h,c,z,0.78,0.68,0.08) end
IconBuilders.emote_wheel = function(h, c, z) R(h,c,z,0.5,0.5,0.84) R(h,c,z,0.5,0.5,0.26) S(h,c,z,0.5,0.08,0.5,0.37) S(h,c,z,0.5,0.63,0.5,0.92) S(h,c,z,0.08,0.5,0.37,0.5) S(h,c,z,0.63,0.5,0.92,0.5) end
IconBuilders.dance = function(h, c, z) D(h,c,z,0.5,0.18,0.18) S(h,c,z,0.5,0.28,0.5,0.58) P(h,c,z,{{0.22,0.28},{0.5,0.4},{0.8,0.26}}) P(h,c,z,{{0.28,0.88},{0.5,0.58},{0.74,0.84}}) end
IconBuilders.pose = function(h, c, z) D(h,c,z,0.5,0.18,0.18) S(h,c,z,0.5,0.28,0.5,0.58) P(h,c,z,{{0.22,0.44},{0.5,0.36},{0.78,0.44}}) P(h,c,z,{{0.34,0.82},{0.5,0.58},{0.66,0.82}}) S(h,c,z,0.22,0.88,0.78,0.88) end
IconBuilders.avatar = function(h, c, z) B(h,c,z,0.5,0.5,0.8,0.8,0,false,1.4,4) D(h,c,z,0.5,0.38,0.24) P(h,c,z,{{0.26,0.84},{0.34,0.64},{0.66,0.64},{0.74,0.84}}) end
IconBuilders.outfit = function(h, c, z) P(h,c,z,{{0.34,0.16},{0.66,0.16},{0.9,0.36},{0.76,0.54},{0.7,0.46},{0.7,0.86},{0.3,0.86},{0.3,0.46},{0.24,0.54},{0.1,0.36}},true) end
IconBuilders.skin = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.84,0.28},{0.84,0.72},{0.5,0.9},{0.16,0.72},{0.16,0.28}},true) S(h,c,z,0.16,0.28,0.5,0.48) S(h,c,z,0.84,0.28,0.5,0.48) S(h,c,z,0.5,0.48,0.5,0.9) end
IconBuilders.unlock = function(h, c, z) P(h,c,z,{{0.34,0.44},{0.34,0.26},{0.42,0.14},{0.6,0.14},{0.7,0.24}}) B(h,c,z,0.5,0.66,0.66,0.44,0,false,1.4,3) D(h,c,z,0.5,0.66,0.14) end
IconBuilders.eye_off = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.48,0,false,1.4,0,true) D(h,c,z,0.5,0.5,0.22) S(h,c,z,0.14,0.16,0.86,0.84,1.6) end
IconBuilders.hide = function(h, c, z) P(h,c,z,{{0.14,0.42},{0.32,0.62},{0.5,0.68},{0.68,0.62},{0.86,0.42}}) S(h,c,z,0.5,0.68,0.5,0.82) S(h,c,z,0.28,0.6,0.18,0.72) S(h,c,z,0.72,0.6,0.82,0.72) end
IconBuilders.fingerprint = function(h, c, z) R(h,c,z,0.5,0.5,0.8) R(h,c,z,0.5,0.5,0.5) S(h,c,z,0.5,0.42,0.5,0.66,1.6) end
IconBuilders.face_id = function(h, c, z) P(h,c,z,{{0.14,0.34},{0.14,0.14},{0.34,0.14}}) P(h,c,z,{{0.66,0.14},{0.86,0.14},{0.86,0.34}}) P(h,c,z,{{0.86,0.66},{0.86,0.86},{0.66,0.86}}) P(h,c,z,{{0.34,0.86},{0.14,0.86},{0.14,0.66}}) D(h,c,z,0.38,0.42,0.1) D(h,c,z,0.62,0.42,0.1) P(h,c,z,{{0.38,0.64},{0.5,0.72},{0.62,0.64}}) end
IconBuilders.keycard = function(h, c, z) B(h,c,z,0.5,0.5,0.88,0.62,0,false,1.4,3) B(h,c,z,0.28,0.48,0.2,0.16,0,true,nil,1) S(h,c,z,0.5,0.42,0.78,0.42) S(h,c,z,0.5,0.58,0.72,0.58) end
IconBuilders.verified = function(h, c, z) R(h,c,z,0.5,0.5,0.82) P(h,c,z,{{0.32,0.52},{0.46,0.66},{0.7,0.36}},false,1.6) end
IconBuilders.check_circle = function(h, c, z) R(h,c,z,0.5,0.5,0.84) P(h,c,z,{{0.3,0.52},{0.44,0.66},{0.72,0.36}}) end
IconBuilders.x_circle = function(h, c, z) R(h,c,z,0.5,0.5,0.84) S(h,c,z,0.34,0.34,0.66,0.66) S(h,c,z,0.66,0.34,0.34,0.66) end
IconBuilders.minus_circle = function(h, c, z) R(h,c,z,0.5,0.5,0.84) S(h,c,z,0.3,0.5,0.7,0.5,1.6) end
IconBuilders.plus_circle = function(h, c, z) R(h,c,z,0.5,0.5,0.84) S(h,c,z,0.3,0.5,0.7,0.5,1.6) S(h,c,z,0.5,0.3,0.5,0.7,1.6) end
IconBuilders.help_circle = function(h, c, z) R(h,c,z,0.5,0.5,0.84) P(h,c,z,{{0.38,0.36},{0.46,0.28},{0.58,0.3},{0.6,0.42},{0.5,0.52},{0.5,0.6}}) D(h,c,z,0.5,0.72,0.1) end
IconBuilders.info_circle = function(h, c, z) R(h,c,z,0.5,0.5,0.84) D(h,c,z,0.5,0.3,0.11) S(h,c,z,0.5,0.46,0.5,0.72,1.6) end
IconBuilders.bell_off = function(h, c, z) P(h,c,z,{{0.18,0.72},{0.26,0.6},{0.26,0.38},{0.36,0.2},{0.5,0.14},{0.64,0.2},{0.74,0.38},{0.74,0.6},{0.82,0.72}},true) S(h,c,z,0.42,0.86,0.58,0.86) S(h,c,z,0.14,0.14,0.86,0.86,1.6) end
IconBuilders.bell_ring = function(h, c, z) P(h,c,z,{{0.22,0.72},{0.28,0.6},{0.28,0.4},{0.38,0.24},{0.5,0.18},{0.62,0.24},{0.72,0.4},{0.72,0.6},{0.78,0.72}},true) S(h,c,z,0.44,0.86,0.56,0.86) P(h,c,z,{{0.14,0.3},{0.1,0.44},{0.14,0.58}}) P(h,c,z,{{0.86,0.3},{0.9,0.44},{0.86,0.58}}) end
IconBuilders.megaphone = function(h, c, z) P(h,c,z,{{0.16,0.42},{0.38,0.42},{0.78,0.18},{0.78,0.82},{0.38,0.58},{0.16,0.58}},true) S(h,c,z,0.3,0.58,0.38,0.84,1.6) end
IconBuilders.announcement = function(h, c, z) P(h,c,z,{{0.16,0.4},{0.38,0.4},{0.72,0.18},{0.72,0.78},{0.38,0.56},{0.16,0.56}},true) S(h,c,z,0.28,0.56,0.34,0.82) D(h,c,z,0.86,0.48,0.12) end
IconBuilders.news = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.76,0,false,1.4,2) B(h,c,z,0.32,0.36,0.26,0.22,0,true,nil,1) S(h,c,z,0.54,0.28,0.78,0.28) S(h,c,z,0.54,0.44,0.78,0.44) S(h,c,z,0.2,0.62,0.78,0.62) S(h,c,z,0.2,0.76,0.64,0.76) end
IconBuilders.spinner = function(h, c, z) local pts={} for i=0,11 do local a=math.rad(i*24) pts[#pts+1]={0.5+0.36*math.cos(a),0.5+0.36*math.sin(a)} end P(h,c,z,pts,false,1.7) end
IconBuilders.loading = function(h, c, z) for i=0,7 do local a=math.rad(i*45) D(h,c,z,0.5+0.36*math.cos(a),0.5+0.36*math.sin(a),i<3 and 0.14 or 0.09) end end
IconBuilders.hourglass = function(h, c, z) S(h,c,z,0.22,0.14,0.78,0.14,1.6) S(h,c,z,0.22,0.86,0.78,0.86,1.6) P(h,c,z,{{0.26,0.14},{0.74,0.14},{0.5,0.5},{0.74,0.86},{0.26,0.86},{0.5,0.5}},true) end
IconBuilders.clock = function(h, c, z) R(h,c,z,0.5,0.5,0.84) S(h,c,z,0.5,0.24,0.5,0.5,1.5) S(h,c,z,0.5,0.5,0.68,0.6,1.5) end
IconBuilders.calendar = function(h, c, z) B(h,c,z,0.5,0.54,0.8,0.72,0,false,1.4,3) S(h,c,z,0.1,0.38,0.9,0.38) S(h,c,z,0.32,0.1,0.32,0.24) S(h,c,z,0.68,0.1,0.68,0.24) D(h,c,z,0.32,0.56,0.1) D(h,c,z,0.5,0.56,0.1) D(h,c,z,0.68,0.56,0.1) end
IconBuilders.history = function(h, c, z) local pts={} for i=0,11 do local a=math.rad(-145+i*24) pts[#pts+1]={0.5+0.36*math.cos(a),0.5+0.36*math.sin(a)} end P(h,c,z,pts,false,1.4) P(h,c,z,{{0.14,0.22},{0.2,0.4},{0.38,0.36}}) S(h,c,z,0.5,0.28,0.5,0.52) S(h,c,z,0.5,0.52,0.66,0.62) end
IconBuilders.update = function(h, c, z) local pts={} for i=0,10 do local a=math.rad(135+i*25) pts[#pts+1]={0.5+0.36*math.cos(a),0.5+0.36*math.sin(a)} end P(h,c,z,pts,false,1.4) S(h,c,z,0.5,0.68,0.5,0.32) P(h,c,z,{{0.36,0.46},{0.5,0.3},{0.64,0.46}}) end
IconBuilders.battery = function(h, c, z) B(h,c,z,0.46,0.5,0.72,0.48,0,false,1.4,2) B(h,c,z,0.86,0.5,0.08,0.22,0,true,nil,1) B(h,c,z,0.4,0.5,0.44,0.26,0,true,nil,1) end
IconBuilders.battery_low = function(h, c, z) B(h,c,z,0.46,0.5,0.72,0.48,0,false,1.4,2) B(h,c,z,0.86,0.5,0.08,0.22,0,true,nil,1) B(h,c,z,0.24,0.5,0.14,0.26,0,true,nil,1) end
IconBuilders.battery_charging = function(h, c, z) B(h,c,z,0.46,0.5,0.72,0.48,0,false,1.4,2) B(h,c,z,0.86,0.5,0.08,0.22,0,true,nil,1) P(h,c,z,{{0.5,0.3},{0.36,0.52},{0.48,0.52},{0.42,0.7},{0.58,0.48},{0.46,0.48}},true) end
IconBuilders.gauge = function(h, c, z) local pts={} for i=0,10 do local a=math.rad(150+i*24) pts[#pts+1]={0.5+0.38*math.cos(a),0.56+0.38*math.sin(a)} end P(h,c,z,pts,false,1.5) S(h,c,z,0.5,0.58,0.7,0.36,1.6) D(h,c,z,0.5,0.58,0.14) end
IconBuilders.speedometer = function(h, c, z) local pts={} for i=0,10 do local a=math.rad(165+i*21) pts[#pts+1]={0.5+0.4*math.cos(a),0.6+0.4*math.sin(a)} end P(h,c,z,pts,false,1.5) S(h,c,z,0.5,0.62,0.28,0.38,1.6) D(h,c,z,0.5,0.62,0.14) S(h,c,z,0.14,0.78,0.86,0.78) end
IconBuilders.thermometer = function(h, c, z) B(h,c,z,0.5,0.42,0.22,0.62,0,false,1.3,0,true) D(h,c,z,0.5,0.74,0.3) S(h,c,z,0.5,0.34,0.5,0.68,1.5) end
IconBuilders.alert_circle = function(h, c, z) R(h,c,z,0.5,0.5,0.84) S(h,c,z,0.5,0.28,0.5,0.54,1.6) D(h,c,z,0.5,0.7,0.11) end
IconBuilders.skull_crossbones = function(h, c, z) R(h,c,z,0.5,0.32,0.46) D(h,c,z,0.4,0.32,0.1) D(h,c,z,0.6,0.32,0.1) S(h,c,z,0.18,0.62,0.82,0.88,1.5) S(h,c,z,0.82,0.62,0.18,0.88,1.5) end
IconBuilders.pause = function(h, c, z) B(h,c,z,0.34,0.5,0.18,0.64,0,true,nil,1) B(h,c,z,0.66,0.5,0.18,0.64,0,true,nil,1) end
IconBuilders.stop = function(h, c, z) B(h,c,z,0.5,0.5,0.62,0.62,0,true,nil,3) end
IconBuilders.skip_next = function(h, c, z) P(h,c,z,{{0.22,0.2},{0.22,0.8},{0.64,0.5}},true) B(h,c,z,0.76,0.5,0.12,0.58,0,true,nil,1) end
IconBuilders.skip_prev = function(h, c, z) P(h,c,z,{{0.78,0.2},{0.78,0.8},{0.36,0.5}},true) B(h,c,z,0.24,0.5,0.12,0.58,0,true,nil,1) end
IconBuilders.fast_forward = function(h, c, z) P(h,c,z,{{0.14,0.24},{0.14,0.76},{0.5,0.5}},true) P(h,c,z,{{0.52,0.24},{0.52,0.76},{0.88,0.5}},true) end
IconBuilders.rewind = function(h, c, z) P(h,c,z,{{0.48,0.24},{0.48,0.76},{0.12,0.5}},true) P(h,c,z,{{0.86,0.24},{0.86,0.76},{0.5,0.5}},true) end
IconBuilders.repeat = function(h, c, z) P(h,c,z,{{0.16,0.44},{0.16,0.28},{0.82,0.28}}) P(h,c,z,{{0.68,0.16},{0.82,0.28},{0.68,0.4}}) P(h,c,z,{{0.84,0.56},{0.84,0.72},{0.18,0.72}}) P(h,c,z,{{0.32,0.6},{0.18,0.72},{0.32,0.84}}) end
IconBuilders.shuffle = function(h, c, z) S(h,c,z,0.14,0.28,0.34,0.28) S(h,c,z,0.34,0.28,0.66,0.72) S(h,c,z,0.66,0.72,0.86,0.72) S(h,c,z,0.14,0.72,0.34,0.72) S(h,c,z,0.34,0.72,0.66,0.28) S(h,c,z,0.66,0.28,0.86,0.28) P(h,c,z,{{0.76,0.18},{0.86,0.28},{0.76,0.38}}) P(h,c,z,{{0.76,0.62},{0.86,0.72},{0.76,0.82}}) end
IconBuilders.loop = function(h, c, z) R(h,c,z,0.3,0.5,0.36) R(h,c,z,0.7,0.5,0.36) P(h,c,z,{{0.42,0.32},{0.58,0.68}}) P(h,c,z,{{0.58,0.32},{0.42,0.68}}) end
IconBuilders.record = function(h, c, z) R(h,c,z,0.5,0.5,0.84) D(h,c,z,0.5,0.5,0.38) end
IconBuilders.broadcast = function(h, c, z) D(h,c,z,0.5,0.5,0.18) P(h,c,z,{{0.3,0.3},{0.22,0.5},{0.3,0.7}}) P(h,c,z,{{0.7,0.3},{0.78,0.5},{0.7,0.7}}) P(h,c,z,{{0.18,0.18},{0.08,0.5},{0.18,0.82}}) P(h,c,z,{{0.82,0.18},{0.92,0.5},{0.82,0.82}}) end
IconBuilders.mic = function(h, c, z) B(h,c,z,0.5,0.34,0.3,0.48,0,false,1.4,0,true) P(h,c,z,{{0.24,0.44},{0.24,0.58},{0.36,0.7},{0.64,0.7},{0.76,0.58},{0.76,0.44}}) S(h,c,z,0.5,0.7,0.5,0.88) S(h,c,z,0.34,0.88,0.66,0.88) end
IconBuilders.mic_off = function(h, c, z) B(h,c,z,0.5,0.34,0.3,0.48,0,false,1.4,0,true) S(h,c,z,0.5,0.7,0.5,0.88) S(h,c,z,0.34,0.88,0.66,0.88) S(h,c,z,0.14,0.14,0.86,0.86,1.6) end
IconBuilders.headphones = function(h, c, z) P(h,c,z,{{0.16,0.62},{0.16,0.44},{0.28,0.22},{0.5,0.16},{0.72,0.22},{0.84,0.44},{0.84,0.62}}) B(h,c,z,0.22,0.68,0.18,0.32,0,true,nil,3) B(h,c,z,0.78,0.68,0.18,0.32,0,true,nil,3) end
IconBuilders.headset = function(h, c, z) P(h,c,z,{{0.16,0.6},{0.16,0.42},{0.28,0.2},{0.5,0.14},{0.72,0.2},{0.84,0.42},{0.84,0.6}}) B(h,c,z,0.22,0.62,0.16,0.28,0,true,nil,3) B(h,c,z,0.78,0.62,0.16,0.28,0,true,nil,3) P(h,c,z,{{0.78,0.76},{0.68,0.88},{0.5,0.88}}) end
IconBuilders.volume_low = function(h, c, z) P(h,c,z,{{0.18,0.38},{0.34,0.38},{0.56,0.18},{0.56,0.82},{0.34,0.62},{0.18,0.62}},true) P(h,c,z,{{0.72,0.36},{0.78,0.5},{0.72,0.64}}) end
IconBuilders.volume_high = function(h, c, z) P(h,c,z,{{0.1,0.36},{0.24,0.36},{0.44,0.16},{0.44,0.84},{0.24,0.64},{0.1,0.64}},true) P(h,c,z,{{0.58,0.38},{0.64,0.5},{0.58,0.62}}) P(h,c,z,{{0.72,0.26},{0.8,0.5},{0.72,0.74}}) P(h,c,z,{{0.84,0.14},{0.94,0.5},{0.84,0.86}}) end
IconBuilders.volume_mute = function(h, c, z) P(h,c,z,{{0.12,0.36},{0.26,0.36},{0.46,0.18},{0.46,0.82},{0.26,0.64},{0.12,0.64}},true) S(h,c,z,0.62,0.36,0.88,0.64,1.6) S(h,c,z,0.88,0.36,0.62,0.64,1.6) end
IconBuilders.video = function(h, c, z) B(h,c,z,0.38,0.5,0.56,0.56,0,false,1.4,3) P(h,c,z,{{0.66,0.42},{0.9,0.26},{0.9,0.74},{0.66,0.58}},true) end
IconBuilders.video_off = function(h, c, z) B(h,c,z,0.38,0.5,0.56,0.56,0,false,1.4,3) P(h,c,z,{{0.66,0.42},{0.9,0.26},{0.9,0.74},{0.66,0.58}},true) S(h,c,z,0.12,0.16,0.88,0.84,1.6) end
IconBuilders.film = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.74,0,false,1.4,2) S(h,c,z,0.28,0.14,0.28,0.86) S(h,c,z,0.72,0.14,0.72,0.86) S(h,c,z,0.28,0.5,0.72,0.5) S(h,c,z,0.08,0.36,0.28,0.36) S(h,c,z,0.08,0.64,0.28,0.64) S(h,c,z,0.72,0.36,0.92,0.36) S(h,c,z,0.72,0.64,0.92,0.64) end
IconBuilders.clapperboard = function(h, c, z) B(h,c,z,0.5,0.62,0.8,0.54,0,false,1.4,2) P(h,c,z,{{0.1,0.34},{0.84,0.14},{0.88,0.28},{0.14,0.48}},true) S(h,c,z,0.36,0.26,0.44,0.4) S(h,c,z,0.6,0.2,0.68,0.34) end
IconBuilders.cast = function(h, c, z) P(h,c,z,{{0.14,0.38},{0.14,0.18},{0.86,0.18},{0.86,0.82},{0.62,0.82}}) D(h,c,z,0.16,0.82,0.12) P(h,c,z,{{0.16,0.66},{0.3,0.7},{0.34,0.82}}) P(h,c,z,{{0.16,0.5},{0.42,0.58},{0.5,0.82}}) end
IconBuilders.airplay = function(h, c, z) P(h,c,z,{{0.22,0.68},{0.12,0.68},{0.12,0.16},{0.88,0.16},{0.88,0.68},{0.78,0.68}}) P(h,c,z,{{0.32,0.84},{0.5,0.58},{0.68,0.84}},true) end
IconBuilders.screenshot = function(h, c, z) P(h,c,z,{{0.14,0.34},{0.14,0.14},{0.34,0.14}}) P(h,c,z,{{0.66,0.14},{0.86,0.14},{0.86,0.34}}) P(h,c,z,{{0.86,0.66},{0.86,0.86},{0.66,0.86}}) P(h,c,z,{{0.34,0.86},{0.14,0.86},{0.14,0.66}}) R(h,c,z,0.5,0.5,0.34) end
IconBuilders.crop = function(h, c, z) P(h,c,z,{{0.28,0.1},{0.28,0.72},{0.9,0.72}}) P(h,c,z,{{0.1,0.28},{0.72,0.28},{0.72,0.9}}) end
IconBuilders.sparkles = function(h, c, z) P(h,c,z,{{0.4,0.12},{0.46,0.36},{0.7,0.42},{0.46,0.48},{0.4,0.72},{0.34,0.48},{0.1,0.42},{0.34,0.36}},true) P(h,c,z,{{0.76,0.56},{0.8,0.68},{0.92,0.72},{0.8,0.76},{0.76,0.88},{0.72,0.76},{0.6,0.72},{0.72,0.68}},true) end
IconBuilders.file = function(h, c, z) P(h,c,z,{{0.2,0.1},{0.6,0.1},{0.82,0.32},{0.82,0.9},{0.2,0.9}},true) P(h,c,z,{{0.6,0.1},{0.6,0.32},{0.82,0.32}}) end
IconBuilders.file_plus = function(h, c, z) P(h,c,z,{{0.2,0.1},{0.6,0.1},{0.82,0.32},{0.82,0.9},{0.2,0.9}},true) S(h,c,z,0.5,0.46,0.5,0.72) S(h,c,z,0.36,0.59,0.64,0.59) end
IconBuilders.file_text = function(h, c, z) P(h,c,z,{{0.2,0.1},{0.6,0.1},{0.82,0.32},{0.82,0.9},{0.2,0.9}},true) S(h,c,z,0.34,0.48,0.66,0.48) S(h,c,z,0.34,0.64,0.66,0.64) S(h,c,z,0.34,0.78,0.54,0.78) end
IconBuilders.file_code = function(h, c, z) P(h,c,z,{{0.2,0.1},{0.6,0.1},{0.82,0.32},{0.82,0.9},{0.2,0.9}},true) P(h,c,z,{{0.42,0.52},{0.32,0.62},{0.42,0.72}}) P(h,c,z,{{0.58,0.52},{0.68,0.62},{0.58,0.72}}) end
IconBuilders.file_json = function(h, c, z) P(h,c,z,{{0.2,0.1},{0.6,0.1},{0.82,0.32},{0.82,0.9},{0.2,0.9}},true) P(h,c,z,{{0.44,0.48},{0.36,0.48},{0.36,0.74},{0.44,0.74}}) P(h,c,z,{{0.56,0.48},{0.64,0.48},{0.64,0.74},{0.56,0.74}}) end
IconBuilders.file_check = function(h, c, z) P(h,c,z,{{0.2,0.1},{0.6,0.1},{0.82,0.32},{0.82,0.9},{0.2,0.9}},true) P(h,c,z,{{0.36,0.62},{0.46,0.72},{0.66,0.5}}) end
IconBuilders.folder_open = function(h, c, z) P(h,c,z,{{0.1,0.78},{0.1,0.22},{0.38,0.22},{0.48,0.34},{0.82,0.34},{0.82,0.48}}) P(h,c,z,{{0.1,0.78},{0.24,0.48},{0.92,0.48},{0.78,0.78}},true) end
IconBuilders.folder_plus = function(h, c, z) P(h,c,z,{{0.08,0.2},{0.38,0.2},{0.48,0.32},{0.92,0.32},{0.92,0.82},{0.08,0.82}},true) S(h,c,z,0.5,0.44,0.5,0.7) S(h,c,z,0.38,0.57,0.62,0.57) end
IconBuilders.archive = function(h, c, z) B(h,c,z,0.5,0.24,0.86,0.2,0,false,1.4,2) B(h,c,z,0.5,0.6,0.74,0.52,0,false,1.4,2) S(h,c,z,0.4,0.52,0.6,0.52,1.6) end
IconBuilders.zip = function(h, c, z) B(h,c,z,0.5,0.5,0.72,0.8,0,false,1.4,2) S(h,c,z,0.5,0.12,0.5,0.86,1.3) S(h,c,z,0.4,0.28,0.5,0.28) S(h,c,z,0.5,0.44,0.6,0.44) S(h,c,z,0.4,0.6,0.5,0.6) end
IconBuilders.package = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.86,0.3},{0.86,0.7},{0.5,0.9},{0.14,0.7},{0.14,0.3}},true) S(h,c,z,0.14,0.3,0.5,0.5) S(h,c,z,0.86,0.3,0.5,0.5) S(h,c,z,0.5,0.5,0.5,0.9) S(h,c,z,0.32,0.2,0.68,0.4) end
IconBuilders.box = function(h, c, z) B(h,c,z,0.5,0.5,0.78,0.78,0,false,1.4,2) S(h,c,z,0.12,0.36,0.88,0.36,1.3) S(h,c,z,0.4,0.56,0.6,0.56,1.6) end
IconBuilders.cube = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.86,0.3},{0.86,0.7},{0.5,0.9},{0.14,0.7},{0.14,0.3}},true) S(h,c,z,0.14,0.3,0.5,0.5) S(h,c,z,0.86,0.3,0.5,0.5) S(h,c,z,0.5,0.5,0.5,0.9) end
IconBuilders.database = function(h, c, z) B(h,c,z,0.5,0.24,0.72,0.22,0,false,1.3,0,true) P(h,c,z,{{0.14,0.24},{0.14,0.76},{0.32,0.88},{0.68,0.88},{0.86,0.76},{0.86,0.24}}) P(h,c,z,{{0.14,0.52},{0.32,0.62},{0.68,0.62},{0.86,0.52}}) end
IconBuilders.storage = function(h, c, z) B(h,c,z,0.5,0.28,0.82,0.28,0,false,1.3,3) B(h,c,z,0.5,0.72,0.82,0.28,0,false,1.3,3) D(h,c,z,0.72,0.28,0.1) D(h,c,z,0.72,0.72,0.1) end
IconBuilders.cloud_upload = function(h, c, z) B(h,c,z,0.4,0.4,0.36,0.36,0,true,nil,0,true) B(h,c,z,0.62,0.46,0.42,0.32,0,true,nil,0,true) B(h,c,z,0.5,0.56,0.68,0.24,0,true,nil,0,true) S(h,c,z,0.5,0.92,0.5,0.66,1.6) P(h,c,z,{{0.38,0.76},{0.5,0.64},{0.62,0.76}}) end
IconBuilders.cloud_download = function(h, c, z) B(h,c,z,0.4,0.38,0.36,0.36,0,true,nil,0,true) B(h,c,z,0.62,0.44,0.42,0.32,0,true,nil,0,true) B(h,c,z,0.5,0.54,0.68,0.24,0,true,nil,0,true) S(h,c,z,0.5,0.64,0.5,0.9,1.6) P(h,c,z,{{0.38,0.8},{0.5,0.92},{0.62,0.8}}) end
IconBuilders.cloud_off = function(h, c, z) B(h,c,z,0.38,0.44,0.38,0.38,0,true,nil,0,true) B(h,c,z,0.62,0.52,0.44,0.34,0,true,nil,0,true) B(h,c,z,0.5,0.64,0.7,0.24,0,true,nil,0,true) S(h,c,z,0.12,0.14,0.88,0.86,1.6) end
IconBuilders.wifi = function(h, c, z) D(h,c,z,0.5,0.78,0.16) P(h,c,z,{{0.32,0.62},{0.5,0.52},{0.68,0.62}}) P(h,c,z,{{0.2,0.46},{0.5,0.32},{0.8,0.46}}) P(h,c,z,{{0.1,0.3},{0.5,0.14},{0.9,0.3}}) end
IconBuilders.wifi_off = function(h, c, z) D(h,c,z,0.5,0.78,0.14) P(h,c,z,{{0.26,0.56},{0.5,0.44},{0.74,0.56}}) P(h,c,z,{{0.12,0.36},{0.5,0.18},{0.88,0.36}}) S(h,c,z,0.14,0.14,0.86,0.86,1.6) end
IconBuilders.signal = function(h, c, z) B(h,c,z,0.2,0.76,0.12,0.22,0,true,nil,1) B(h,c,z,0.4,0.66,0.12,0.42,0,true,nil,1) B(h,c,z,0.6,0.56,0.12,0.62,0,true,nil,1) B(h,c,z,0.8,0.46,0.12,0.82,0,true,nil,1) end
IconBuilders.bluetooth = function(h, c, z) S(h,c,z,0.48,0.1,0.48,0.9,1.5) P(h,c,z,{{0.48,0.1},{0.74,0.3},{0.26,0.7}}) P(h,c,z,{{0.26,0.3},{0.74,0.7},{0.48,0.9}}) end
IconBuilders.hotspot = function(h, c, z) D(h,c,z,0.5,0.56,0.18) R(h,c,z,0.5,0.56,0.48) R(h,c,z,0.5,0.56,0.78) end
IconBuilders.cpu = function(h, c, z) B(h,c,z,0.5,0.5,0.56,0.56,0,false,1.4,2) B(h,c,z,0.5,0.5,0.24,0.24,0,true,nil,1) S(h,c,z,0.36,0.1,0.36,0.22) S(h,c,z,0.64,0.1,0.64,0.22) S(h,c,z,0.36,0.78,0.36,0.9) S(h,c,z,0.64,0.78,0.64,0.9) S(h,c,z,0.1,0.36,0.22,0.36) S(h,c,z,0.1,0.64,0.22,0.64) S(h,c,z,0.78,0.36,0.9,0.36) S(h,c,z,0.78,0.64,0.9,0.64) end
IconBuilders.gpu = function(h, c, z) B(h,c,z,0.52,0.52,0.76,0.48,0,false,1.4,2) S(h,c,z,0.14,0.2,0.14,0.84,1.6) R(h,c,z,0.4,0.52,0.24) R(h,c,z,0.72,0.52,0.24) end
IconBuilders.ram = function(h, c, z) B(h,c,z,0.5,0.44,0.86,0.42,0,false,1.4,2) B(h,c,z,0.28,0.44,0.14,0.2,0,true,nil,1) B(h,c,z,0.5,0.44,0.14,0.2,0,true,nil,1) B(h,c,z,0.72,0.44,0.14,0.2,0,true,nil,1) S(h,c,z,0.26,0.66,0.26,0.8) S(h,c,z,0.5,0.66,0.5,0.8) S(h,c,z,0.74,0.66,0.74,0.8) end
IconBuilders.memory = function(h, c, z) B(h,c,z,0.5,0.5,0.48,0.78,0,false,1.4,2) S(h,c,z,0.12,0.26,0.26,0.26) S(h,c,z,0.12,0.5,0.26,0.5) S(h,c,z,0.12,0.74,0.26,0.74) S(h,c,z,0.74,0.26,0.88,0.26) S(h,c,z,0.74,0.5,0.88,0.5) S(h,c,z,0.74,0.74,0.88,0.74) end
IconBuilders.chip = function(h, c, z) B(h,c,z,0.5,0.5,0.6,0.6,0,false,1.4,2) S(h,c,z,0.34,0.34,0.66,0.34) S(h,c,z,0.34,0.5,0.66,0.5) S(h,c,z,0.34,0.66,0.52,0.66) S(h,c,z,0.5,0.08,0.5,0.2) S(h,c,z,0.5,0.8,0.5,0.92) S(h,c,z,0.08,0.5,0.2,0.5) S(h,c,z,0.8,0.5,0.92,0.5) end
IconBuilders.circuit = function(h, c, z) D(h,c,z,0.2,0.26,0.16) D(h,c,z,0.8,0.26,0.16) D(h,c,z,0.5,0.78,0.16) P(h,c,z,{{0.26,0.26},{0.44,0.26},{0.5,0.44},{0.5,0.7}}) P(h,c,z,{{0.74,0.26},{0.56,0.26},{0.5,0.44}}) end
IconBuilders.usb = function(h, c, z) S(h,c,z,0.5,0.86,0.5,0.16,1.6) P(h,c,z,{{0.4,0.26},{0.5,0.14},{0.6,0.26}}) P(h,c,z,{{0.5,0.66},{0.26,0.52},{0.26,0.38}}) D(h,c,z,0.26,0.36,0.12) P(h,c,z,{{0.5,0.58},{0.74,0.46},{0.74,0.34}}) B(h,c,z,0.74,0.32,0.12,0.12,0,true,nil,1) end
IconBuilders.plug = function(h, c, z) S(h,c,z,0.36,0.12,0.36,0.34,1.6) S(h,c,z,0.64,0.12,0.64,0.34,1.6) P(h,c,z,{{0.24,0.34},{0.76,0.34},{0.7,0.64},{0.3,0.64}},true) S(h,c,z,0.5,0.64,0.5,0.88,1.6) end
IconBuilders.monitor = function(h, c, z) B(h,c,z,0.5,0.42,0.86,0.58,0,false,1.4,3) S(h,c,z,0.5,0.72,0.5,0.86,1.6) S(h,c,z,0.28,0.86,0.72,0.86,1.6) end
IconBuilders.smartphone = function(h, c, z) B(h,c,z,0.5,0.5,0.54,0.84,0,false,1.4,4) D(h,c,z,0.5,0.78,0.09) S(h,c,z,0.42,0.2,0.58,0.2) end
IconBuilders.tablet = function(h, c, z) B(h,c,z,0.5,0.5,0.7,0.86,0,false,1.4,4) D(h,c,z,0.5,0.8,0.09) end
IconBuilders.webhook = function(h, c, z) R(h,c,z,0.5,0.28,0.26) R(h,c,z,0.28,0.7,0.26) R(h,c,z,0.72,0.7,0.26) S(h,c,z,0.42,0.38,0.34,0.58) S(h,c,z,0.58,0.38,0.66,0.58) S(h,c,z,0.4,0.7,0.6,0.7) end
IconBuilders.api = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.6,0,false,1.3,4) P(h,c,z,{{0.24,0.64},{0.32,0.36},{0.4,0.64}}) S(h,c,z,0.27,0.54,0.37,0.54) D(h,c,z,0.52,0.5,0.12) S(h,c,z,0.7,0.36,0.7,0.64) end
IconBuilders.brackets = function(h, c, z) P(h,c,z,{{0.42,0.18},{0.24,0.18},{0.24,0.82},{0.42,0.82}}) P(h,c,z,{{0.58,0.18},{0.76,0.18},{0.76,0.82},{0.58,0.82}}) end
IconBuilders.braces = function(h, c, z) P(h,c,z,{{0.42,0.16},{0.3,0.22},{0.3,0.44},{0.2,0.5},{0.3,0.56},{0.3,0.78},{0.42,0.84}}) P(h,c,z,{{0.58,0.16},{0.7,0.22},{0.7,0.44},{0.8,0.5},{0.7,0.56},{0.7,0.78},{0.58,0.84}}) end
IconBuilders.regex = function(h, c, z) D(h,c,z,0.24,0.74,0.14) S(h,c,z,0.64,0.18,0.64,0.58) S(h,c,z,0.46,0.28,0.82,0.48) S(h,c,z,0.82,0.28,0.46,0.48) end
IconBuilders.hash = function(h, c, z) S(h,c,z,0.16,0.36,0.84,0.36,1.5) S(h,c,z,0.16,0.64,0.84,0.64,1.5) S(h,c,z,0.38,0.14,0.3,0.86,1.5) S(h,c,z,0.7,0.14,0.62,0.86,1.5) end
IconBuilders.git_branch = function(h, c, z) R(h,c,z,0.28,0.22,0.2) R(h,c,z,0.28,0.78,0.2) R(h,c,z,0.74,0.32,0.2) S(h,c,z,0.28,0.32,0.28,0.68) P(h,c,z,{{0.74,0.42},{0.74,0.58},{0.28,0.68}}) end
IconBuilders.git_commit = function(h, c, z) R(h,c,z,0.5,0.5,0.34) S(h,c,z,0.1,0.5,0.33,0.5,1.6) S(h,c,z,0.67,0.5,0.9,0.5,1.6) end
IconBuilders.git_merge = function(h, c, z) R(h,c,z,0.28,0.22,0.2) R(h,c,z,0.28,0.78,0.2) R(h,c,z,0.74,0.68,0.2) S(h,c,z,0.28,0.32,0.28,0.68) P(h,c,z,{{0.28,0.32},{0.46,0.58},{0.64,0.66}}) end
IconBuilders.git_pull = function(h, c, z) R(h,c,z,0.26,0.22,0.2) R(h,c,z,0.26,0.78,0.2) R(h,c,z,0.74,0.78,0.2) S(h,c,z,0.26,0.32,0.26,0.68) P(h,c,z,{{0.54,0.24},{0.74,0.24},{0.74,0.68}}) P(h,c,z,{{0.62,0.14},{0.52,0.24},{0.62,0.34}}) end
IconBuilders.github = function(h, c, z) R(h,c,z,0.5,0.5,0.82) D(h,c,z,0.5,0.54,0.36) P(h,c,z,{{0.36,0.4},{0.32,0.24},{0.44,0.34}}) P(h,c,z,{{0.64,0.4},{0.68,0.24},{0.56,0.34}}) S(h,c,z,0.5,0.68,0.5,0.9) end
IconBuilders.inspector = function(h, c, z) B(h,c,z,0.44,0.44,0.62,0.62,0,false,1.3,3) R(h,c,z,0.68,0.68,0.3) S(h,c,z,0.79,0.79,0.92,0.92,1.6) end
IconBuilders.debugger = function(h, c, z) B(h,c,z,0.5,0.56,0.42,0.48,0,false,1.4,0,true) R(h,c,z,0.5,0.26,0.22) S(h,c,z,0.16,0.42,0.28,0.46) S(h,c,z,0.14,0.6,0.28,0.6) S(h,c,z,0.18,0.76,0.3,0.7) S(h,c,z,0.84,0.42,0.72,0.46) S(h,c,z,0.86,0.6,0.72,0.6) S(h,c,z,0.82,0.76,0.7,0.7) end
IconBuilders.message = function(h, c, z) P(h,c,z,{{0.14,0.18},{0.86,0.18},{0.86,0.7},{0.42,0.7},{0.2,0.88},{0.24,0.7},{0.14,0.7}},true) S(h,c,z,0.32,0.38,0.68,0.38) S(h,c,z,0.32,0.52,0.58,0.52) end
IconBuilders.messages = function(h, c, z) P(h,c,z,{{0.1,0.18},{0.66,0.18},{0.66,0.54},{0.3,0.54},{0.16,0.68},{0.18,0.54},{0.1,0.54}},true) P(h,c,z,{{0.42,0.44},{0.9,0.44},{0.9,0.76},{0.78,0.76},{0.82,0.9},{0.64,0.76},{0.42,0.76}},true) end
IconBuilders.comment = function(h, c, z) P(h,c,z,{{0.14,0.2},{0.86,0.2},{0.86,0.7},{0.44,0.7},{0.22,0.88},{0.26,0.7},{0.14,0.7}},true) D(h,c,z,0.34,0.45,0.1) D(h,c,z,0.5,0.45,0.1) D(h,c,z,0.66,0.45,0.1) end
IconBuilders.mail = function(h, c, z) B(h,c,z,0.5,0.5,0.84,0.62,0,false,1.4,3) P(h,c,z,{{0.1,0.26},{0.5,0.56},{0.9,0.26}}) end
IconBuilders.inbox = function(h, c, z) P(h,c,z,{{0.2,0.2},{0.8,0.2},{0.9,0.56},{0.9,0.84},{0.1,0.84},{0.1,0.56}},true) P(h,c,z,{{0.12,0.56},{0.34,0.56},{0.4,0.68},{0.6,0.68},{0.66,0.56},{0.88,0.56}}) end
IconBuilders.send = function(h, c, z) P(h,c,z,{{0.12,0.48},{0.88,0.14},{0.6,0.88},{0.44,0.56}},true) S(h,c,z,0.44,0.56,0.88,0.14) end
IconBuilders.reply = function(h, c, z) P(h,c,z,{{0.38,0.24},{0.14,0.46},{0.38,0.68}}) P(h,c,z,{{0.16,0.46},{0.68,0.46},{0.84,0.6},{0.84,0.82}}) end
IconBuilders.forward = function(h, c, z) P(h,c,z,{{0.62,0.24},{0.86,0.46},{0.62,0.68}}) P(h,c,z,{{0.84,0.46},{0.32,0.46},{0.16,0.6},{0.16,0.82}}) end
IconBuilders.at = function(h, c, z) R(h,c,z,0.5,0.5,0.34) S(h,c,z,0.67,0.34,0.67,0.62) P(h,c,z,{{0.78,0.74},{0.58,0.86},{0.34,0.84},{0.16,0.66},{0.16,0.36},{0.34,0.16},{0.64,0.16},{0.84,0.34},{0.84,0.58},{0.72,0.66}}) end
IconBuilders.mention = function(h, c, z) R(h,c,z,0.46,0.48,0.3) R(h,c,z,0.46,0.48,0.68) D(h,c,z,0.82,0.22,0.14) end
IconBuilders.thumbs_up = function(h, c, z) B(h,c,z,0.22,0.62,0.16,0.44,0,true,nil,2) P(h,c,z,{{0.32,0.44},{0.48,0.16},{0.58,0.16},{0.54,0.42},{0.84,0.42},{0.8,0.84},{0.32,0.84}},true) end
IconBuilders.thumbs_down = function(h, c, z) B(h,c,z,0.22,0.38,0.16,0.44,0,true,nil,2) P(h,c,z,{{0.32,0.56},{0.48,0.84},{0.58,0.84},{0.54,0.58},{0.84,0.58},{0.8,0.16},{0.32,0.16}},true) end
IconBuilders.heart_off = function(h, c, z) B(h,c,z,0.5,0.54,0.44,0.44,45,true) D(h,c,z,0.35,0.38,0.44) D(h,c,z,0.65,0.38,0.44) S(h,c,z,0.14,0.14,0.86,0.86,1.8) end
IconBuilders.hand_wave = function(h, c, z) B(h,c,z,0.48,0.58,0.42,0.42,0,true,nil,6) S(h,c,z,0.34,0.18,0.38,0.44,1.6) S(h,c,z,0.5,0.14,0.5,0.42,1.6) S(h,c,z,0.64,0.2,0.62,0.44,1.6) P(h,c,z,{{0.14,0.32},{0.1,0.46}}) P(h,c,z,{{0.84,0.26},{0.9,0.4}}) end
IconBuilders.user_plus = function(h, c, z) D(h,c,z,0.36,0.3,0.32) P(h,c,z,{{0.12,0.82},{0.2,0.6},{0.52,0.6},{0.6,0.82}},true) S(h,c,z,0.78,0.36,0.78,0.64) S(h,c,z,0.64,0.5,0.92,0.5) end
IconBuilders.user_minus = function(h, c, z) D(h,c,z,0.36,0.3,0.32) P(h,c,z,{{0.12,0.82},{0.2,0.6},{0.52,0.6},{0.6,0.82}},true) S(h,c,z,0.64,0.5,0.92,0.5) end
IconBuilders.user_check = function(h, c, z) D(h,c,z,0.36,0.3,0.32) P(h,c,z,{{0.12,0.82},{0.2,0.6},{0.52,0.6},{0.6,0.82}},true) P(h,c,z,{{0.64,0.52},{0.74,0.62},{0.92,0.4}}) end
IconBuilders.user_x = function(h, c, z) D(h,c,z,0.36,0.3,0.32) P(h,c,z,{{0.12,0.82},{0.2,0.6},{0.52,0.6},{0.6,0.82}},true) S(h,c,z,0.68,0.4,0.88,0.6) S(h,c,z,0.88,0.4,0.68,0.6) end
IconBuilders.user_cog = function(h, c, z) D(h,c,z,0.36,0.3,0.32) P(h,c,z,{{0.12,0.82},{0.2,0.6},{0.52,0.6},{0.6,0.82}},true) R(h,c,z,0.78,0.66,0.22) D(h,c,z,0.78,0.5,0.08) D(h,c,z,0.78,0.82,0.08) end
IconBuilders.bot = function(h, c, z) B(h,c,z,0.5,0.56,0.72,0.54,0,false,1.4,5) S(h,c,z,0.5,0.14,0.5,0.28) D(h,c,z,0.5,0.12,0.1) D(h,c,z,0.36,0.52,0.12) D(h,c,z,0.64,0.52,0.12) S(h,c,z,0.38,0.7,0.62,0.7) end
IconBuilders.robot = function(h, c, z) B(h,c,z,0.5,0.54,0.64,0.56,0,false,1.4,2) S(h,c,z,0.5,0.12,0.5,0.26) B(h,c,z,0.36,0.46,0.14,0.12,0,true,nil,1) B(h,c,z,0.64,0.46,0.14,0.12,0,true,nil,1) S(h,c,z,0.34,0.66,0.66,0.66) S(h,c,z,0.1,0.5,0.18,0.5) S(h,c,z,0.82,0.5,0.9,0.5) end
IconBuilders.ai = function(h, c, z) P(h,c,z,{{0.5,0.12},{0.58,0.38},{0.84,0.46},{0.58,0.54},{0.5,0.8},{0.42,0.54},{0.16,0.46},{0.42,0.38}},true) P(h,c,z,{{0.24,0.16},{0.28,0.24},{0.36,0.26},{0.28,0.28},{0.24,0.36},{0.2,0.28},{0.12,0.26},{0.2,0.24}},true) D(h,c,z,0.78,0.78,0.12) end
IconBuilders.wallet = function(h, c, z) B(h,c,z,0.5,0.56,0.82,0.6,0,false,1.4,3) P(h,c,z,{{0.16,0.26},{0.72,0.14},{0.76,0.26}}) D(h,c,z,0.72,0.56,0.12) end
IconBuilders.credit_card = function(h, c, z) B(h,c,z,0.5,0.5,0.86,0.58,0,false,1.4,3) B(h,c,z,0.5,0.38,0.84,0.12,0,true) S(h,c,z,0.22,0.64,0.46,0.64) end
IconBuilders.bank = function(h, c, z) P(h,c,z,{{0.12,0.34},{0.5,0.12},{0.88,0.34}},true) S(h,c,z,0.24,0.36,0.24,0.76,1.6) S(h,c,z,0.5,0.36,0.5,0.76,1.6) S(h,c,z,0.76,0.36,0.76,0.76,1.6) S(h,c,z,0.12,0.82,0.88,0.82,1.8) end
IconBuilders.coins = function(h, c, z) B(h,c,z,0.36,0.36,0.46,0.22,0,false,1.3,0,true) P(h,c,z,{{0.13,0.36},{0.13,0.72},{0.36,0.8},{0.59,0.72},{0.59,0.36}}) B(h,c,z,0.66,0.58,0.44,0.2,0,false,1.3,0,true) P(h,c,z,{{0.44,0.58},{0.44,0.82},{0.66,0.88},{0.88,0.82},{0.88,0.58}}) end
IconBuilders.receipt = function(h, c, z) P(h,c,z,{{0.22,0.1},{0.78,0.1},{0.78,0.9},{0.66,0.8},{0.5,0.9},{0.34,0.8},{0.22,0.9}},true) S(h,c,z,0.34,0.32,0.66,0.32) S(h,c,z,0.34,0.48,0.66,0.48) S(h,c,z,0.34,0.64,0.56,0.64) end
IconBuilders.percent = function(h, c, z) R(h,c,z,0.28,0.28,0.24) R(h,c,z,0.72,0.72,0.24) S(h,c,z,0.22,0.78,0.78,0.22,1.6) end
IconBuilders.discount = function(h, c, z) P(h,c,z,{{0.5,0.08},{0.72,0.18},{0.88,0.38},{0.88,0.62},{0.72,0.82},{0.5,0.92},{0.28,0.82},{0.12,0.62},{0.12,0.38},{0.28,0.18}},true) S(h,c,z,0.36,0.64,0.64,0.36) D(h,c,z,0.36,0.36,0.11) D(h,c,z,0.64,0.64,0.11) end
IconBuilders.ticket = function(h, c, z) P(h,c,z,{{0.1,0.28},{0.9,0.28},{0.9,0.42},{0.8,0.5},{0.9,0.58},{0.9,0.72},{0.1,0.72},{0.1,0.58},{0.2,0.5},{0.1,0.42}},true) S(h,c,z,0.56,0.32,0.56,0.44) S(h,c,z,0.56,0.56,0.56,0.68) end
IconBuilders.rain = function(h, c, z) B(h,c,z,0.4,0.32,0.36,0.34,0,true,nil,0,true) B(h,c,z,0.62,0.38,0.42,0.3,0,true,nil,0,true) B(h,c,z,0.5,0.48,0.68,0.22,0,true,nil,0,true) S(h,c,z,0.34,0.68,0.26,0.84) S(h,c,z,0.54,0.68,0.46,0.84) S(h,c,z,0.74,0.68,0.66,0.84) end
IconBuilders.storm = function(h, c, z) B(h,c,z,0.4,0.3,0.36,0.32,0,true,nil,0,true) B(h,c,z,0.62,0.36,0.4,0.28,0,true,nil,0,true) B(h,c,z,0.5,0.44,0.66,0.2,0,true,nil,0,true) P(h,c,z,{{0.54,0.58},{0.4,0.74},{0.54,0.74},{0.44,0.92}}) end
IconBuilders.thunder = function(h, c, z) P(h,c,z,{{0.58,0.08},{0.22,0.54},{0.48,0.54},{0.38,0.92},{0.78,0.44},{0.52,0.44}},true) S(h,c,z,0.16,0.24,0.26,0.32) S(h,c,z,0.84,0.72,0.74,0.64) end
IconBuilders.wind = function(h, c, z) P(h,c,z,{{0.12,0.36},{0.66,0.36},{0.76,0.26},{0.66,0.18},{0.58,0.24}}) S(h,c,z,0.12,0.54,0.86,0.54) P(h,c,z,{{0.12,0.72},{0.56,0.72},{0.64,0.82},{0.56,0.88},{0.48,0.82}}) end
IconBuilders.fog = function(h, c, z) B(h,c,z,0.42,0.3,0.36,0.3,0,true,nil,0,true) B(h,c,z,0.62,0.36,0.38,0.26,0,true,nil,0,true) S(h,c,z,0.14,0.6,0.86,0.6) S(h,c,z,0.22,0.78,0.78,0.78) end
IconBuilders.rainbow = function(h, c, z) P(h,c,z,{{0.1,0.76},{0.16,0.44},{0.34,0.26},{0.5,0.22},{0.66,0.26},{0.84,0.44},{0.9,0.76}}) P(h,c,z,{{0.24,0.76},{0.3,0.54},{0.5,0.4},{0.7,0.54},{0.76,0.76}}) P(h,c,z,{{0.38,0.76},{0.5,0.58},{0.62,0.76}}) end
IconBuilders.sunrise = function(h, c, z) P(h,c,z,{{0.28,0.66},{0.34,0.5},{0.5,0.44},{0.66,0.5},{0.72,0.66}}) S(h,c,z,0.1,0.68,0.9,0.68,1.5) S(h,c,z,0.5,0.14,0.5,0.34) P(h,c,z,{{0.38,0.24},{0.5,0.14},{0.62,0.24}}) S(h,c,z,0.22,0.82,0.78,0.82) end
IconBuilders.sunset = function(h, c, z) P(h,c,z,{{0.28,0.66},{0.34,0.5},{0.5,0.44},{0.66,0.5},{0.72,0.66}}) S(h,c,z,0.1,0.68,0.9,0.68,1.5) S(h,c,z,0.5,0.14,0.5,0.34) P(h,c,z,{{0.38,0.26},{0.5,0.36},{0.62,0.26}}) S(h,c,z,0.22,0.82,0.78,0.82) end
IconBuilders.leaf = function(h, c, z) P(h,c,z,{{0.24,0.76},{0.2,0.44},{0.42,0.2},{0.84,0.16},{0.8,0.58},{0.56,0.8}},true) S(h,c,z,0.14,0.86,0.68,0.32) end
IconBuilders.tree = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.8,0.48},{0.64,0.48},{0.86,0.72},{0.14,0.72},{0.36,0.48},{0.2,0.48}},true) S(h,c,z,0.5,0.72,0.5,0.92,2.0) end
IconBuilders.flower = function(h, c, z) D(h,c,z,0.5,0.5,0.24) D(h,c,z,0.5,0.2,0.22) D(h,c,z,0.5,0.8,0.22) D(h,c,z,0.2,0.5,0.22) D(h,c,z,0.8,0.5,0.22) D(h,c,z,0.28,0.28,0.2) D(h,c,z,0.72,0.28,0.2) D(h,c,z,0.28,0.72,0.2) D(h,c,z,0.72,0.72,0.2) end
IconBuilders.mountain = function(h, c, z) P(h,c,z,{{0.08,0.84},{0.38,0.24},{0.58,0.62},{0.72,0.42},{0.92,0.84}},true) end
IconBuilders.water = function(h, c, z) P(h,c,z,{{0.5,0.1},{0.78,0.52},{0.72,0.78},{0.5,0.9},{0.28,0.78},{0.22,0.52}},true) P(h,c,z,{{0.38,0.68},{0.48,0.76},{0.6,0.68}}) end
IconBuilders.waves = function(h, c, z) P(h,c,z,{{0.1,0.34},{0.3,0.22},{0.5,0.34},{0.7,0.22},{0.9,0.34}}) P(h,c,z,{{0.1,0.54},{0.3,0.42},{0.5,0.54},{0.7,0.42},{0.9,0.54}}) P(h,c,z,{{0.1,0.74},{0.3,0.62},{0.5,0.74},{0.7,0.62},{0.9,0.74}}) end
IconBuilders.compass = function(h, c, z) R(h,c,z,0.5,0.5,0.84) P(h,c,z,{{0.68,0.32},{0.56,0.56},{0.32,0.68},{0.44,0.44}},true) end
IconBuilders.navigation = function(h, c, z) P(h,c,z,{{0.14,0.48},{0.86,0.14},{0.52,0.86},{0.44,0.56}},true) end
IconBuilders.anchor = function(h, c, z) R(h,c,z,0.5,0.22,0.2) S(h,c,z,0.5,0.32,0.5,0.86,1.6) S(h,c,z,0.32,0.46,0.68,0.46) P(h,c,z,{{0.16,0.62},{0.28,0.82},{0.5,0.88},{0.72,0.82},{0.84,0.62}}) end
IconBuilders.candle = function(h, c, z) B(h,c,z,0.5,0.66,0.32,0.46,0,false,1.4,2) P(h,c,z,{{0.5,0.12},{0.62,0.28},{0.5,0.38},{0.38,0.28}},true) S(h,c,z,0.28,0.88,0.72,0.88) end
IconBuilders.lamp = function(h, c, z) P(h,c,z,{{0.24,0.54},{0.36,0.18},{0.64,0.18},{0.76,0.54}},true) S(h,c,z,0.5,0.54,0.5,0.86,1.6) S(h,c,z,0.3,0.86,0.7,0.86,1.6) end
IconBuilders.lightbulb = function(h, c, z) P(h,c,z,{{0.36,0.6},{0.28,0.46},{0.28,0.28},{0.4,0.14},{0.6,0.14},{0.72,0.28},{0.72,0.46},{0.64,0.6}},true) S(h,c,z,0.38,0.74,0.62,0.74,1.6) S(h,c,z,0.42,0.86,0.58,0.86,1.6) end
IconBuilders.flashlight = function(h, c, z) P(h,c,z,{{0.14,0.52},{0.48,0.18},{0.68,0.38},{0.34,0.72}},true) S(h,c,z,0.64,0.16,0.78,0.12) S(h,c,z,0.74,0.28,0.88,0.24) S(h,c,z,0.78,0.4,0.9,0.42) end

function IconEngine.ResolveName(iconName)
  if type(iconName) ~= "string" then
    return nil
  end
  local key = string.lower(string.gsub(iconName, "^%s*(.-)%s*$", "%1"))
  if IconBuilders[key] then
    return key
  end
  local aliased = IconAliases[key]
  if aliased and IconBuilders[aliased] then
    return aliased
  end
  return nil
end

function IconEngine.Has(iconName)
  return IconEngine.ResolveName(iconName) ~= nil
end

function IconEngine.GetNames()
  local names = {}
  for name in pairs(IconBuilders) do
    table.insert(names, name)
  end
  table.sort(names)
  return names
end

function IconEngine.Create(iconName, parent, sizePx, color, zIndex)
  local holder = Instance.new("Frame")
  holder.Name = "Icon_" .. tostring(iconName or "spark")
  holder.BackgroundTransparency = 1
  holder.BorderSizePixel = 0
  holder.Size = UDim2.new(0, sizePx, 0, sizePx)
  holder.ZIndex = zIndex or (parent and parent.ZIndex + 1 or 5)
  holder.Active = false
  holder.Selectable = false
  holder.Parent = parent

  local c = color or THEME.TextPrimary
  local z = holder.ZIndex

  if type(iconName) == "string" then
    local asset = nil
    if string.match(iconName, "^rbxassetid://") or string.match(iconName, "^rbxthumb://") then
      asset = iconName
    elseif string.match(iconName, "^%d+$") then
      asset = "rbxassetid://" .. iconName
    end
    if asset then
      local img = Instance.new("ImageLabel")
      img.Name = "IconImage"
      img.BackgroundTransparency = 1
      img.BorderSizePixel = 0
      img.Size = UDim2.new(1, 0, 1, 0)
      img.Image = asset
      img.ImageColor3 = c
      img.ScaleType = Enum.ScaleType.Fit
      img.ZIndex = z
      img.Active = false
      img.Selectable = false
      img.Parent = holder
      img:SetAttribute("IconTintImage", true)
      return holder
    end
  end

  local resolved = IconEngine.ResolveName(iconName)
  local builder = (resolved and IconBuilders[resolved]) or IconBuilders.spark
  builder(holder, c, z)

  return holder
end

function IconEngine.SetColor(iconHolder, newColor, animated)
  if not iconHolder then return end
  for _, desc in ipairs(iconHolder:GetDescendants()) do
    if desc:IsA("Frame") and desc:GetAttribute("IconTintFill") then
      if animated then
        TweenService:Create(desc, TWEEN_FAST, {BackgroundColor3 = newColor}):Play()
      else
        desc.BackgroundColor3 = newColor
      end
    elseif desc:IsA("Frame") and desc:GetAttribute("IconTintCutout") then
      if animated then
        TweenService:Create(desc, TWEEN_FAST, {BackgroundColor3 = THEME.Canvas}):Play()
      else
        desc.BackgroundColor3 = THEME.Canvas
      end
    elseif desc:IsA("UIStroke") and desc:GetAttribute("IconTintStroke") then
      if animated then
        TweenService:Create(desc, TWEEN_FAST, {Color = newColor}):Play()
      else
        desc.Color = newColor
      end
    elseif desc:IsA("ImageLabel") and desc:GetAttribute("IconTintImage") then
      if animated then
        TweenService:Create(desc, TWEEN_FAST, {ImageColor3 = newColor}):Play()
      else
        desc.ImageColor3 = newColor
      end
    end
  end
end

 return IconEngine
end
