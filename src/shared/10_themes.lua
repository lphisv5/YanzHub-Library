-- [ DUAL THEME SYSTEM (BLACK & WHITE), LAYOUT & MOTION ]
local WINDOW_RADIUS = 12
local SIDEBAR_WIDTH = 212
local HEADER_HEIGHT = 54
local DEFAULT_WIDTH = 780
local DEFAULT_HEIGHT = 540
local MIN_WINDOW_WIDTH = 560
local MIN_WINDOW_HEIGHT = 380
local DEFAULT_SIZE = UDim2.new(0, DEFAULT_WIDTH, 0, DEFAULT_HEIGHT)

local THEMES = {
    Black = {
        Void = Color3.fromRGB(7, 7, 9),                -- Deepest pitch black
        TopBar = Color3.fromRGB(9, 9, 11),             -- Opaque matte header
        Sidebar = Color3.fromRGB(10, 10, 12),          -- Matte carbon sidebar
        Canvas = Color3.fromRGB(12, 12, 15),           -- Content backdrop
        Card = Color3.fromRGB(18, 18, 21),             -- Surface card
        CardHover = Color3.fromRGB(24, 24, 29),        -- Card hover state
        Elevated = Color3.fromRGB(30, 30, 36),         -- Pills, badges, switches
        Border = Color3.fromRGB(36, 36, 43),           -- 1px hairline divider
        BorderBright = Color3.fromRGB(68, 68, 80),     -- Active/hover hairline
        TextPrimary = Color3.fromRGB(246, 246, 248),   -- Crisp off-white
        TextSecondary = Color3.fromRGB(142, 142, 154), -- Zinc gray
        TextMuted = Color3.fromRGB(88, 88, 98),        -- Metadata / section labels
        Accent = Color3.fromRGB(255, 255, 255),        -- Pure white accent
        AccentInverse = Color3.fromRGB(9, 9, 11),      -- Black text/knob on white
        ActiveTab = Color3.fromRGB(24, 24, 28),        -- Selected sidebar row
        Success = Color3.fromRGB(74, 222, 128),        -- Online / Current game
        Danger = Color3.fromRGB(248, 113, 113),        -- Close hover / error
        DangerSurface = Color3.fromRGB(44, 18, 22),    -- Subtle crimson tint
        SpecularAlpha = 0.84,
        IsLight = false,
    },
    White = {
        Void = Color3.fromRGB(255, 255, 255),          -- Pure white
        TopBar = Color3.fromRGB(250, 250, 252),        -- Clean matte top bar
        Sidebar = Color3.fromRGB(244, 244, 247),       -- Soft alabaster sidebar
        Canvas = Color3.fromRGB(255, 255, 255),        -- Crisp white canvas
        Card = Color3.fromRGB(245, 245, 248),          -- Light surface card
        CardHover = Color3.fromRGB(236, 236, 242),     -- Card hover state
        Elevated = Color3.fromRGB(228, 228, 235),      -- Pills, badges, switches
        Border = Color3.fromRGB(218, 218, 226),        -- 1px hairline divider
        BorderBright = Color3.fromRGB(164, 164, 178),  -- Active/hover hairline
        TextPrimary = Color3.fromRGB(14, 14, 18),      -- Deep ink black
        TextSecondary = Color3.fromRGB(88, 88, 100),   -- Neutral slate
        TextMuted = Color3.fromRGB(132, 132, 146),     -- Metadata / section labels
        Accent = Color3.fromRGB(14, 14, 18),           -- Monochrome black accent
        AccentInverse = Color3.fromRGB(255, 255, 255), -- White text/knob on black
        ActiveTab = Color3.fromRGB(232, 232, 239),     -- Selected sidebar row
        Success = Color3.fromRGB(22, 163, 74),         -- Crisp emerald green
        Danger = Color3.fromRGB(220, 38, 38),          -- Crisp red
        DangerSurface = Color3.fromRGB(254, 226, 226), -- Soft rose tint
        SpecularAlpha = 0.96,
        IsLight = true,
    },
}

local THEME_ORDER = {"Black", "White"}

local function ColorLuminance(col)
    if typeof(col) ~= "Color3" then
        return 0
    end
    return 0.2126 * col.R + 0.7152 * col.G + 0.0722 * col.B
end

local function ParseThemeColor(val)
    if typeof(val) == "Color3" then
        return val
    elseif type(val) == "string" then
        local cleaned = string.gsub(val, "^#", "")
        if #cleaned == 6 and string.match(cleaned, "^%x%x%x%x%x%x$") then
            local r = tonumber(string.sub(cleaned, 1, 2), 16)
            local g = tonumber(string.sub(cleaned, 3, 4), 16)
            local b = tonumber(string.sub(cleaned, 5, 6), 16)
            if r and g and b then
                return Color3.fromRGB(r, g, b)
            end
        end
    end
    return nil
end

local function RegisterCustomTheme(themeName, palette)
    assert(type(themeName) == "string" and themeName ~= "", "AddTheme expects a non-empty theme name")
    assert(type(palette) == "table", "AddTheme expects a theme color table")

    local canvasOverride = ParseThemeColor(palette.Canvas)
    local isLight
    if type(palette.IsLight) == "boolean" then
        isLight = palette.IsLight
    elseif canvasOverride then
        isLight = ColorLuminance(canvasOverride) > 0.55
    elseif palette.Base == "White" then
        isLight = true
    else
        isLight = false
    end

    local baseTheme = isLight and THEMES.White or THEMES.Black
    local merged = {}
    for k, v in pairs(baseTheme) do
        merged[k] = v
    end
    merged.IsLight = isLight

    for k, v in pairs(palette) do
        if k == "SpecularAlpha" and type(v) == "number" then
            merged.SpecularAlpha = math.clamp(v, 0, 1)
        elseif k == "IsLight" and type(v) == "boolean" then
            merged.IsLight = v
        elseif k ~= "Base" and baseTheme[k] ~= nil then
            local parsed = ParseThemeColor(v)
            if parsed then
                merged[k] = parsed
            end
        end
    end

    if palette.Accent ~= nil and palette.AccentInverse == nil then
        merged.AccentInverse = ColorLuminance(merged.Accent) > 0.55
            and Color3.fromRGB(9, 9, 11)
            or Color3.fromRGB(255, 255, 255)
    end

    local existed = THEMES[themeName] ~= nil
    THEMES[themeName] = merged
    if not existed then
        table.insert(THEME_ORDER, themeName)
    end
    return merged
end

local function GetThemeNames()
    local list = {}
    for i, name in ipairs(THEME_ORDER) do
        list[i] = name
    end
    return list
end

local THEME = {}
for k, v in pairs(THEMES.Black) do THEME[k] = v end

local TWEEN_FAST = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_SMOOTH = TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local TWEEN_SPRING = TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TWEEN_TOGGLE = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

-- [ CORNER-SAFE SURFACE HELPER ]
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
    local function addSquarePatch(name, anchor, pos)
        local patch = Instance.new("Frame")
        patch.Name = name
        patch.Parent = surface
        patch.BackgroundColor3 = color
        patch.BackgroundTransparency = 0
        patch.BorderSizePixel = 0
        patch.AnchorPoint = anchor
        patch.Position = pos
        patch.Size = UDim2.new(0, patchSize, 0, patchSize)
        patch.Active = false
        patch.Selectable = false
        patch.ZIndex = zIndex
    end

    if not roundedCorners.TL then
        addSquarePatch("SquareTL", Vector2.new(0, 0), UDim2.new(0, 0, 0, 0))
    end
    if not roundedCorners.TR then
        addSquarePatch("SquareTR", Vector2.new(1, 0), UDim2.new(1, 0, 0, 0))
    end
    if not roundedCorners.BL then
        addSquarePatch("SquareBL", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0))
    end
    if not roundedCorners.BR then
        addSquarePatch("SquareBR", Vector2.new(1, 1), UDim2.new(1, 0, 1, 0))
    end

    return surface
end

local function UpdateCornerSafeSurface(surface, newColor, animated, newTransparency)
    if not surface then return end
    local props = {BackgroundColor3 = newColor}
    if newTransparency ~= nil then
        props.BackgroundTransparency = newTransparency
    end
    if animated then
        TweenService:Create(surface, TWEEN_SMOOTH, props):Play()
    else
        surface.BackgroundColor3 = newColor
        if newTransparency ~= nil then
            surface.BackgroundTransparency = newTransparency
        end
    end
    for _, child in ipairs(surface:GetChildren()) do
        if child:IsA("Frame") then
            if animated then
                TweenService:Create(child, TWEEN_SMOOTH, props):Play()
            else
                child.BackgroundColor3 = newColor
                if newTransparency ~= nil then
                    child.BackgroundTransparency = newTransparency
                end
            end
        end
    end
end
