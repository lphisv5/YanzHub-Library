local ThemePack = {}

ThemePack.Version = "1.0.0"

ThemePack.Aliases = {
    Black = "Dark",
    White = "Light",
}

ThemePack.Categories = {
    "Color Themes",
    "Dark Themes",
    "Light Themes",
    "Custom Themes",
}

ThemePack.Order = {
    "Dark",
    "Blue",
    "Purple",
    "Red",
    "Orange",
    "Pink",
    "Sakura",
    "Green",
    "Teal",
    "Cyan",
    "Yellow",
    "Indigo",
    "Light",
}

ThemePack.Themes = {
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
        Swatches = {
            Color3.fromRGB(13, 14, 14),
            Color3.fromRGB(19, 20, 20),
            Color3.fromRGB(13, 14, 14),
            Color3.fromRGB(236, 236, 238),
        },
    },

    Blue = {
        Void = Color3.fromRGB(8, 16, 28),
        TopBar = Color3.fromRGB(10, 20, 34),
        Sidebar = Color3.fromRGB(12, 24, 40),
        Canvas = Color3.fromRGB(12, 24, 40),
        Card = Color3.fromRGB(20, 39, 60),
        CardHover = Color3.fromRGB(28, 52, 79),
        Elevated = Color3.fromRGB(31, 58, 86),
        Border = Color3.fromRGB(38, 69, 102),
        BorderBright = Color3.fromRGB(84, 142, 194),
        TextPrimary = Color3.fromRGB(216, 235, 255),
        TextSecondary = Color3.fromRGB(142, 178, 214),
        TextMuted = Color3.fromRGB(90, 124, 160),
        Accent = Color3.fromRGB(138, 196, 239),
        AccentInverse = Color3.fromRGB(10, 20, 34),
        ActiveTab = Color3.fromRGB(26, 49, 75),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(48, 24, 34),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(12, 24, 40),
            Color3.fromRGB(31, 58, 86),
            Color3.fromRGB(138, 196, 239),
            Color3.fromRGB(216, 235, 255),
        },
    },

    Purple = {
        Void = Color3.fromRGB(16, 13, 28),
        TopBar = Color3.fromRGB(19, 16, 33),
        Sidebar = Color3.fromRGB(23, 19, 38),
        Canvas = Color3.fromRGB(23, 19, 38),
        Card = Color3.fromRGB(35, 29, 56),
        CardHover = Color3.fromRGB(46, 39, 72),
        Elevated = Color3.fromRGB(52, 45, 79),
        Border = Color3.fromRGB(62, 54, 94),
        BorderBright = Color3.fromRGB(132, 114, 178),
        TextPrimary = Color3.fromRGB(239, 233, 251),
        TextSecondary = Color3.fromRGB(168, 154, 198),
        TextMuted = Color3.fromRGB(112, 98, 144),
        Accent = Color3.fromRGB(198, 178, 242),
        AccentInverse = Color3.fromRGB(20, 16, 34),
        ActiveTab = Color3.fromRGB(42, 36, 66),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(56, 24, 42),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(23, 19, 38),
            Color3.fromRGB(52, 45, 79),
            Color3.fromRGB(198, 178, 242),
            Color3.fromRGB(239, 233, 251),
        },
    },

    Red = {
        Void = Color3.fromRGB(17, 10, 11),
        TopBar = Color3.fromRGB(20, 12, 13),
        Sidebar = Color3.fromRGB(24, 15, 16),
        Canvas = Color3.fromRGB(24, 15, 16),
        Card = Color3.fromRGB(36, 21, 23),
        CardHover = Color3.fromRGB(47, 27, 30),
        Elevated = Color3.fromRGB(51, 29, 32),
        Border = Color3.fromRGB(68, 38, 42),
        BorderBright = Color3.fromRGB(154, 80, 86),
        TextPrimary = Color3.fromRGB(247, 222, 222),
        TextSecondary = Color3.fromRGB(186, 138, 142),
        TextMuted = Color3.fromRGB(128, 86, 90),
        Accent = Color3.fromRGB(239, 125, 125),
        AccentInverse = Color3.fromRGB(22, 12, 14),
        ActiveTab = Color3.fromRGB(44, 25, 28),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(252, 130, 130),
        DangerSurface = Color3.fromRGB(68, 24, 28),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(24, 15, 16),
            Color3.fromRGB(51, 29, 32),
            Color3.fromRGB(239, 125, 125),
            Color3.fromRGB(247, 222, 222),
        },
    },

    Orange = {
        Void = Color3.fromRGB(21, 14, 9),
        TopBar = Color3.fromRGB(25, 17, 11),
        Sidebar = Color3.fromRGB(30, 21, 14),
        Canvas = Color3.fromRGB(30, 21, 14),
        Card = Color3.fromRGB(45, 32, 22),
        CardHover = Color3.fromRGB(60, 42, 30),
        Elevated = Color3.fromRGB(72, 51, 39),
        Border = Color3.fromRGB(84, 60, 45),
        BorderBright = Color3.fromRGB(168, 124, 92),
        TextPrimary = Color3.fromRGB(245, 232, 220),
        TextSecondary = Color3.fromRGB(190, 162, 140),
        TextMuted = Color3.fromRGB(132, 108, 90),
        Accent = Color3.fromRGB(224, 178, 141),
        AccentInverse = Color3.fromRGB(26, 17, 11),
        ActiveTab = Color3.fromRGB(54, 38, 28),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(60, 28, 22),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(30, 21, 14),
            Color3.fromRGB(72, 51, 39),
            Color3.fromRGB(224, 178, 141),
            Color3.fromRGB(245, 232, 220),
        },
    },

    Pink = {
        Void = Color3.fromRGB(21, 13, 19),
        TopBar = Color3.fromRGB(25, 15, 23),
        Sidebar = Color3.fromRGB(29, 18, 27),
        Canvas = Color3.fromRGB(29, 18, 27),
        Card = Color3.fromRGB(45, 31, 42),
        CardHover = Color3.fromRGB(58, 41, 55),
        Elevated = Color3.fromRGB(67, 49, 64),
        Border = Color3.fromRGB(80, 56, 75),
        BorderBright = Color3.fromRGB(168, 118, 146),
        TextPrimary = Color3.fromRGB(245, 231, 238),
        TextSecondary = Color3.fromRGB(188, 156, 174),
        TextMuted = Color3.fromRGB(130, 102, 118),
        Accent = Color3.fromRGB(224, 169, 196),
        AccentInverse = Color3.fromRGB(27, 16, 25),
        ActiveTab = Color3.fromRGB(54, 38, 51),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(62, 24, 38),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(29, 18, 27),
            Color3.fromRGB(67, 49, 64),
            Color3.fromRGB(224, 169, 196),
            Color3.fromRGB(245, 231, 238),
        },
    },

    Sakura = {
        Void = Color3.fromRGB(255, 248, 251),
        TopBar = Color3.fromRGB(255, 250, 253),
        Sidebar = Color3.fromRGB(255, 240, 245),
        Canvas = Color3.fromRGB(255, 245, 248),
        Card = Color3.fromRGB(255, 250, 253),
        CardHover = Color3.fromRGB(252, 234, 241),
        Elevated = Color3.fromRGB(248, 226, 235),
        Border = Color3.fromRGB(238, 206, 219),
        BorderBright = Color3.fromRGB(215, 127, 157),
        TextPrimary = Color3.fromRGB(43, 30, 37),
        TextSecondary = Color3.fromRGB(112, 82, 96),
        TextMuted = Color3.fromRGB(158, 124, 138),
        Accent = Color3.fromRGB(215, 127, 157),
        AccentInverse = Color3.fromRGB(255, 252, 254),
        ActiveTab = Color3.fromRGB(250, 224, 234),
        Success = Color3.fromRGB(22, 163, 74),
        Warning = Color3.fromRGB(217, 119, 6),
        Danger = Color3.fromRGB(212, 48, 72),
        DangerSurface = Color3.fromRGB(254, 226, 232),
        SpecularAlpha = 0.88,
        IsLight = true,
        Category = "Light Themes",
        Swatches = {
            Color3.fromRGB(255, 245, 248),
            Color3.fromRGB(255, 250, 253),
            Color3.fromRGB(215, 127, 157),
            Color3.fromRGB(43, 30, 37),
        },
    },

    Green = {
        Void = Color3.fromRGB(7, 18, 12),
        TopBar = Color3.fromRGB(9, 22, 15),
        Sidebar = Color3.fromRGB(10, 26, 18),
        Canvas = Color3.fromRGB(10, 26, 18),
        Card = Color3.fromRGB(17, 39, 27),
        CardHover = Color3.fromRGB(23, 51, 36),
        Elevated = Color3.fromRGB(26, 57, 40),
        Border = Color3.fromRGB(34, 70, 50),
        BorderBright = Color3.fromRGB(82, 164, 114),
        TextPrimary = Color3.fromRGB(219, 244, 229),
        TextSecondary = Color3.fromRGB(138, 188, 158),
        TextMuted = Color3.fromRGB(86, 130, 104),
        Accent = Color3.fromRGB(125, 219, 160),
        AccentInverse = Color3.fromRGB(9, 24, 16),
        ActiveTab = Color3.fromRGB(22, 48, 34),
        Success = Color3.fromRGB(125, 219, 160),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(46, 24, 26),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(10, 26, 18),
            Color3.fromRGB(26, 57, 40),
            Color3.fromRGB(125, 219, 160),
            Color3.fromRGB(219, 244, 229),
        },
    },

    Teal = {
        Void = Color3.fromRGB(6, 18, 19),
        TopBar = Color3.fromRGB(8, 22, 23),
        Sidebar = Color3.fromRGB(9, 26, 27),
        Canvas = Color3.fromRGB(9, 26, 27),
        Card = Color3.fromRGB(15, 38, 40),
        CardHover = Color3.fromRGB(20, 49, 52),
        Elevated = Color3.fromRGB(22, 56, 59),
        Border = Color3.fromRGB(30, 70, 74),
        BorderBright = Color3.fromRGB(72, 162, 158),
        TextPrimary = Color3.fromRGB(214, 244, 242),
        TextSecondary = Color3.fromRGB(134, 188, 184),
        TextMuted = Color3.fromRGB(82, 130, 128),
        Accent = Color3.fromRGB(104, 213, 207),
        AccentInverse = Color3.fromRGB(8, 24, 25),
        ActiveTab = Color3.fromRGB(19, 48, 50),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(46, 24, 28),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(9, 26, 27),
            Color3.fromRGB(22, 56, 59),
            Color3.fromRGB(104, 213, 207),
            Color3.fromRGB(214, 244, 242),
        },
    },

    Cyan = {
        Void = Color3.fromRGB(6, 17, 22),
        TopBar = Color3.fromRGB(7, 20, 26),
        Sidebar = Color3.fromRGB(8, 24, 30),
        Canvas = Color3.fromRGB(8, 24, 30),
        Card = Color3.fromRGB(14, 36, 44),
        CardHover = Color3.fromRGB(18, 47, 56),
        Elevated = Color3.fromRGB(20, 54, 64),
        Border = Color3.fromRGB(28, 68, 80),
        BorderBright = Color3.fromRGB(68, 158, 182),
        TextPrimary = Color3.fromRGB(212, 242, 251),
        TextSecondary = Color3.fromRGB(132, 184, 200),
        TextMuted = Color3.fromRGB(80, 126, 140),
        Accent = Color3.fromRGB(95, 208, 234),
        AccentInverse = Color3.fromRGB(7, 22, 28),
        ActiveTab = Color3.fromRGB(18, 46, 55),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(46, 24, 30),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(8, 24, 30),
            Color3.fromRGB(20, 54, 64),
            Color3.fromRGB(95, 208, 234),
            Color3.fromRGB(212, 242, 251),
        },
    },

    Yellow = {
        Void = Color3.fromRGB(20, 16, 6),
        TopBar = Color3.fromRGB(24, 19, 7),
        Sidebar = Color3.fromRGB(28, 22, 8),
        Canvas = Color3.fromRGB(28, 22, 8),
        Card = Color3.fromRGB(41, 32, 14),
        CardHover = Color3.fromRGB(52, 41, 18),
        Elevated = Color3.fromRGB(58, 46, 20),
        Border = Color3.fromRGB(74, 58, 26),
        BorderBright = Color3.fromRGB(172, 146, 68),
        TextPrimary = Color3.fromRGB(246, 239, 216),
        TextSecondary = Color3.fromRGB(190, 178, 134),
        TextMuted = Color3.fromRGB(132, 120, 82),
        Accent = Color3.fromRGB(242, 207, 106),
        AccentInverse = Color3.fromRGB(26, 20, 7),
        ActiveTab = Color3.fromRGB(49, 39, 17),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(56, 28, 18),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(28, 22, 8),
            Color3.fromRGB(58, 46, 20),
            Color3.fromRGB(242, 207, 106),
            Color3.fromRGB(246, 239, 216),
        },
    },

    Indigo = {
        Void = Color3.fromRGB(11, 12, 28),
        TopBar = Color3.fromRGB(14, 15, 34),
        Sidebar = Color3.fromRGB(16, 17, 40),
        Canvas = Color3.fromRGB(16, 17, 40),
        Card = Color3.fromRGB(25, 27, 58),
        CardHover = Color3.fromRGB(32, 35, 74),
        Elevated = Color3.fromRGB(36, 39, 82),
        Border = Color3.fromRGB(46, 50, 102),
        BorderBright = Color3.fromRGB(112, 118, 198),
        TextPrimary = Color3.fromRGB(226, 228, 251),
        TextSecondary = Color3.fromRGB(154, 158, 206),
        TextMuted = Color3.fromRGB(100, 104, 152),
        Accent = Color3.fromRGB(154, 162, 242),
        AccentInverse = Color3.fromRGB(14, 15, 36),
        ActiveTab = Color3.fromRGB(30, 33, 68),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(248, 113, 113),
        DangerSurface = Color3.fromRGB(48, 22, 40),
        SpecularAlpha = 0.78,
        IsLight = false,
        Category = "Dark Themes",
        Swatches = {
            Color3.fromRGB(16, 17, 40),
            Color3.fromRGB(36, 39, 82),
            Color3.fromRGB(154, 162, 242),
            Color3.fromRGB(226, 228, 251),
        },
    },

    Light = {
        Void = Color3.fromRGB(255, 255, 255),
        TopBar = Color3.fromRGB(250, 250, 250),
        Sidebar = Color3.fromRGB(244, 244, 246),
        Canvas = Color3.fromRGB(247, 247, 247),
        Card = Color3.fromRGB(255, 255, 255),
        CardHover = Color3.fromRGB(240, 240, 242),
        Elevated = Color3.fromRGB(235, 235, 238),
        Border = Color3.fromRGB(220, 220, 225),
        BorderBright = Color3.fromRGB(156, 156, 166),
        TextPrimary = Color3.fromRGB(14, 14, 16),
        TextSecondary = Color3.fromRGB(92, 92, 102),
        TextMuted = Color3.fromRGB(136, 136, 146),
        Accent = Color3.fromRGB(0, 0, 0),
        AccentInverse = Color3.fromRGB(255, 255, 255),
        ActiveTab = Color3.fromRGB(232, 232, 236),
        Success = Color3.fromRGB(22, 163, 74),
        Warning = Color3.fromRGB(217, 119, 6),
        Danger = Color3.fromRGB(220, 38, 38),
        DangerSurface = Color3.fromRGB(254, 226, 226),
        SpecularAlpha = 0.94,
        IsLight = true,
        Category = "Light Themes",
        Swatches = {
            Color3.fromRGB(247, 247, 247),
            Color3.fromRGB(255, 255, 255),
            Color3.fromRGB(247, 247, 247),
            Color3.fromRGB(0, 0, 0),
        },
    },
}

local function Luminance(col)
    return 0.299 * col.R + 0.587 * col.G + 0.114 * col.B
end

local function Blend(a, b, t)
    return Color3.new(
        a.R + (b.R - a.R) * t,
        a.G + (b.G - a.G) * t,
        a.B + (b.B - a.B) * t
    )
end

local function ToHex(col)
    if typeof(col) ~= "Color3" then return "#FFFFFF" end
    local r = math.clamp(math.floor(col.R * 255 + 0.5), 0, 255)
    local g = math.clamp(math.floor(col.G * 255 + 0.5), 0, 255)
    local b = math.clamp(math.floor(col.B * 255 + 0.5), 0, 255)
    return string.format("#%02X%02X%02X", r, g, b)
end

local function FromHex(hex)
    if typeof(hex) == "Color3" then return hex end
    if type(hex) ~= "string" then return nil end
    local clean = string.gsub(hex, "^#", "")
    if #clean == 6 and string.match(clean, "^%x%x%x%x%x%x$") then
        local r = tonumber(string.sub(clean, 1, 2), 16)
        local g = tonumber(string.sub(clean, 3, 4), 16)
        local b = tonumber(string.sub(clean, 5, 6), 16)
        if r and g and b then
            return Color3.fromRGB(r, g, b)
        end
    end
    return nil
end

function ThemePack.BuildCustomTheme(baseBg, surface, accent, textPrimary)
    baseBg = FromHex(baseBg) or Color3.fromRGB(16, 18, 24)
    surface = FromHex(surface) or Blend(baseBg, Color3.new(1, 1, 1), 0.08)
    accent = FromHex(accent) or Color3.fromRGB(138, 196, 239)
    textPrimary = FromHex(textPrimary) or Color3.fromRGB(240, 242, 248)

    local isLight = Luminance(baseBg) > 0.55
    local opp = isLight and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)

    local voidCol = Blend(baseBg, isLight and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), 0.25)
    local topBarCol = Blend(baseBg, opp, 0.03)
    local cardHover = Blend(surface, opp, isLight and 0.06 or 0.09)
    local elevated = Blend(surface, opp, isLight and 0.10 or 0.14)
    local border = Blend(surface, opp, isLight and 0.16 or 0.18)
    local borderBright = Blend(accent, border, 0.35)
    local textSecondary = Blend(textPrimary, baseBg, 0.38)
    local textMuted = Blend(textPrimary, baseBg, 0.58)
    local accentInverse = (Luminance(accent) > 0.55) and Color3.fromRGB(12, 12, 16) or Color3.fromRGB(255, 255, 255)
    local activeTab = Blend(surface, baseBg, 0.25)

    return {
        Void = voidCol,
        TopBar = topBarCol,
        Sidebar = baseBg,
        Canvas = baseBg,
        Card = surface,
        CardHover = cardHover,
        Elevated = elevated,
        Border = border,
        BorderBright = borderBright,
        TextPrimary = textPrimary,
        TextSecondary = textSecondary,
        TextMuted = textMuted,
        Accent = accent,
        AccentInverse = accentInverse,
        ActiveTab = activeTab,
        Success = isLight and Color3.fromRGB(22, 163, 74) or Color3.fromRGB(74, 222, 128),
        Warning = isLight and Color3.fromRGB(217, 119, 6) or Color3.fromRGB(251, 191, 36),
        Danger = isLight and Color3.fromRGB(220, 38, 38) or Color3.fromRGB(248, 113, 113),
        DangerSurface = isLight and Color3.fromRGB(254, 226, 226) or Color3.fromRGB(52, 22, 26),
        SpecularAlpha = isLight and 0.92 or 0.78,
        IsLight = isLight,
        IsCustom = true,
        Category = "Custom Themes",
        Swatches = { baseBg, surface, accent, textPrimary },
    }
end

function ThemePack.SerializeCustomColors(palette)
    if type(palette) ~= "table" or type(palette.Swatches) ~= "table" then return nil end
    return {
        Bg = ToHex(palette.Swatches[1]),
        Surface = ToHex(palette.Swatches[2]),
        Accent = ToHex(palette.Swatches[3]),
        Text = ToHex(palette.Swatches[4]),
    }
end

function ThemePack.ResolveName(name)
    if type(name) ~= "string" then return nil end
    return ThemePack.Aliases[name] or name
end

return ThemePack
