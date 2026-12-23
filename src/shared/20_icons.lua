-- [ PROCEDURAL VECTOR ICON ENGINE ]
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
}

local IconBuilders = {}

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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.72, 0, 0.72, 0), Color = c, Stroke = 1.5, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.76, 0, 0.24, 0), Size = UDim2.new(0, 4, 0, 4), Rot = 45, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0.84, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 1.4, 0.54, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.38, 0), Size = UDim2.new(0.30, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.50, 0), Size = UDim2.new(0.30, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.30, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.38, 0), Size = UDim2.new(0.50, 0, 0.50, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.38, 0), Size = UDim2.new(0.18, 0, 0.18, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.70, 0), Size = UDim2.new(0, 1.8, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.56, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.28, 0), Size = UDim2.new(0.38, 0, 0.30, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.72, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.52, 0), Size = UDim2.new(0, 2.2, 0, 2.2), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.52, 0), Size = UDim2.new(0, 2.2, 0, 2.2), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
end

IconBuilders.misc = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.86, 0, 0.54, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.50, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.5, 0), Size = UDim2.new(0, 2.6, 0, 2.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.wrench = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.58, 0), Size = UDim2.new(0.64, 0, 0, 2.2), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.68, 0, 0.32, 0), Size = UDim2.new(0.36, 0, 0.36, 0), Color = c, Stroke = 1.6, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.22, 0, 0.78, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.info = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.84, 0, 0.84, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0, 2.4, 0, 2.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.8, 0.30, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.warning = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.68, 0, 0.68, 0), Rot = 45, Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.new(0, 1.8, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.68, 0), Size = UDim2.new(0, 2.2, 0, 2.2), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.shield = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.48, 0), Size = UDim2.new(0.68, 0, 0.76, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 5), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.54, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Rot = 42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.56, 0, 0.48, 0), Size = UDim2.new(0.32, 0, 0, 1.6), Rot = -48, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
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
    AddPart(h, {Pos = UDim2.new(0.30, 0, 0.28, 0), Size = UDim2.new(0.34, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.56, 0), Size = UDim2.new(0.80, 0, 0.54, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.50, 0), Size = UDim2.new(0.86, 0, 0.62, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 6), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.36, 0, 0.52, 0), Size = UDim2.new(0, 3.0, 0, 3.0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.64, 0, 0.52, 0), Size = UDim2.new(0, 3.0, 0, 3.0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.new(0.36, 0, 0, 1.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0), Rot = 45, Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.24, 0, 0.24, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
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
    AddPart(h, {Pos = UDim2.new(0.34, 0, 0.36, 0), Size = UDim2.new(0.38, 0, 0.38, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.66, 0, 0.36, 0), Size = UDim2.new(0.38, 0, 0.38, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.56, 0, 0.56, 0), Rot = 45, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.zap = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.58, 0, 0.26, 0), Size = UDim2.new(0.34, 0, 0.40, 0), Rot = 26, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.44, 0, 0.60, 0), Size = UDim2.new(0.34, 0, 0.44, 0), Rot = 26, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.42, 0, 0.44, 0), Size = UDim2.new(0.30, 0, 0.30, 0), Rot = 26, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
end

IconBuilders.flag = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.26, 0, 0.52, 0), Size = UDim2.new(0, 1.7, 0.76, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.58, 0, 0.32, 0), Size = UDim2.new(0.52, 0, 0.34, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.crown = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.68, 0), Size = UDim2.new(0.74, 0, 0.20, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.24, 0, 0.42, 0), Size = UDim2.new(0.24, 0, 0.36, 0), Rot = 18, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.34, 0), Size = UDim2.new(0.24, 0, 0.46, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.76, 0, 0.42, 0), Size = UDim2.new(0.24, 0, 0.36, 0), Rot = -18, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
end

IconBuilders.gem = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.66, 0, 0.66, 0), Rot = 45, Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.38, 0, 0, 1.3), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.gift = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.36, 0, 0.24, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.72, 0, 0.46, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0, 1.6, 0.46, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0, 1.6, 0.24, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
end

IconBuilders.timer = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0.70, 0, 0.70, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.6, 0.28, 0), Rot = -42, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.16, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.16, 0), Size = UDim2.new(0.20, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.bell = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.50, 0), Size = UDim2.new(0.58, 0, 0.60, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.18, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.84, 0), Size = UDim2.new(0.20, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.download = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.36, 0), Size = UDim2.new(0, 1.8, 0.32, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.37, 0, 0.28, 0), Size = UDim2.new(0.24, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.63, 0, 0.28, 0), Size = UDim2.new(0.24, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.62, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.20, 0, 0.78, 0), Size = UDim2.new(0, 1.6, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.80, 0, 0.78, 0), Size = UDim2.new(0, 1.6, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.upload = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.60, 0), Size = UDim2.new(0, 1.8, 0.32, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.37, 0, 0.68, 0), Size = UDim2.new(0.24, 0, 0, 1.6), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.63, 0, 0.68, 0), Size = UDim2.new(0.24, 0, 0, 1.6), Rot = 45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.14, 0), Size = UDim2.new(0, 1.8, 0.34, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.62, 0, 0, 1.6), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.20, 0, 0.78, 0), Size = UDim2.new(0, 1.6, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.80, 0, 0.78, 0), Size = UDim2.new(0, 1.6, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.edit = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.40, 0, 0.60, 0), Size = UDim2.new(0.52, 0, 0, 2.2), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.66, 0, 0.34, 0), Size = UDim2.new(0.34, 0, 0, 2.2), Rot = -45, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.24, 0, 0.76, 0), Size = UDim2.new(0.26, 0, 0.16, 0), Rot = -45, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.62, 0, 0.52, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.34, 0), Size = UDim2.new(0.30, 0, 0.40, 0), Rot = 18, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.66, 0), Size = UDim2.new(0.20, 0, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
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
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.34, 0), Size = UDim2.new(0.52, 0, 0.40, 0), Color = c, Stroke = 1.5, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.new(0, 1.7, 0.22, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.80, 0), Size = UDim2.new(0, 2.4, 0, 2.4), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.book = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.76, 0, 0.68, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 1.4, 0.56, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.chart = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.62, 0), Size = UDim2.new(0.14, 0, 0.36, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.14, 0, 0.56, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.40, 0), Size = UDim2.new(0.14, 0, 0.80, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.80, 0, 0, 1.5), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.trophy = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.36, 0), Size = UDim2.new(0.48, 0, 0.44, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 4), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.70, 0), Size = UDim2.new(0.14, 0, 0.24, 0), Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(0.46, 0, 0.12, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.medal = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.26, 0), Size = UDim2.new(0.24, 0, 0.36, 0), Rot = 18, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.26, 0), Size = UDim2.new(0.24, 0, 0.36, 0), Rot = -18, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.46, 0, 0.46, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
end

IconBuilders.rocket = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.40, 0), Size = UDim2.new(0.42, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.30, 0), Size = UDim2.new(0.30, 0, 0.30, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.34, 0, 0.72, 0), Size = UDim2.new(0.22, 0, 0.28, 0), Rot = 24, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.66, 0, 0.72, 0), Size = UDim2.new(0.22, 0, 0.28, 0), Rot = -24, Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.84, 0), Size = UDim2.new(0.18, 0, 0.24, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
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
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.34, 0), Size = UDim2.new(0.52, 0, 0, 1.7), Rot = -38, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.68, 0, 0.34, 0), Size = UDim2.new(0.52, 0, 0, 1.7), Rot = 38, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.34, 0, 0.34, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.pin = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.36, 0), Size = UDim2.new(0.46, 0, 0.46, 0), Color = c, Stroke = 1.4, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.36, 0), Size = UDim2.new(0.16, 0, 0.16, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 2})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.72, 0), Size = UDim2.new(0, 1.8, 0.28, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
end

IconBuilders.camera = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.80, 0, 0.56, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 4), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.52, 0), Size = UDim2.new(0.28, 0, 0.28, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.new(0.30, 0, 0.14, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z + 1})
end

IconBuilders.image = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.80, 0, 0.68, 0), Color = c, Stroke = 1.4, Radius = UDim.new(0, 3), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.32, 0, 0.34, 0), Size = UDim2.new(0.14, 0, 0.14, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.40, 0, 0.70, 0), Size = UDim2.new(0.34, 0, 0, 1.6), Rot = -32, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.64, 0, 0.56, 0), Size = UDim2.new(0.34, 0, 0, 1.6), Rot = -32, Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.music = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.62, 0, 0.36, 0), Size = UDim2.new(0, 1.8, 0.44, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.28, 0), Size = UDim2.new(0.24, 0, 0.16, 0), Rot = -18, Color = c, Fill = true, Radius = UDim.new(0, 1), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.38, 0, 0.68, 0), Size = UDim2.new(0.24, 0, 0.20, 0), Color = c, Fill = true, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

IconBuilders.volume = function(h, c, z)
    AddPart(h, {Pos = UDim2.new(0.28, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.34, 0), Color = c, Fill = true, Radius = UDim.new(0, 2), ZIndex = z})
    AddPart(h, {Pos = UDim2.new(0.46, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.46, 0), Color = c, Stroke = 1.3, Radius = UDim.new(0, 2), ZIndex = z + 1})
    AddPart(h, {Pos = UDim2.new(0.72, 0, 0.5, 0), Size = UDim2.new(0.26, 0, 0.52, 0), Color = c, Stroke = 1.3, Radius = UDim.new(1, 0), ZIndex = z + 1})
end

function IconEngine.ResolveName(iconName)
    if type(iconName) ~= "string" then
        return nil
    end
    local key = string.lower((string.gsub(iconName, "^%s*(.-)%s*$", "%1")))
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
