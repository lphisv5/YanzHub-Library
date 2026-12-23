-- Headless Roblox + Executor mock runtime for Luau CLI testing.
-- Requires `JSON` table to be in scope (loaded before this file by tests/run.py).

local nativeTypeof = typeof or type
local nativePrint = print
local env = getfenv(0)

local function customTypeof(v)
    if type(v) == "table" then
        local tag = rawget(v, "__typeof")
        if type(tag) == "string" then
            return tag
        end
    end
    return nativeTypeof(v)
end

-- =============================================================
-- [ SIGNALS & CONNECTIONS ]
-- =============================================================
local function createSignal(name, owner)
    local connections = {}
    local signal = {
        __typeof = "RBXScriptSignal",
        _name = name or "Signal",
        _owner = owner,
        _connections = connections,
    }

    function signal:Connect(fn)
        assert(type(fn) == "function", "Connect expects a function")
        local conn
        conn = {
            __typeof = "RBXScriptConnection",
            Connected = true,
            _fn = fn,
            Disconnect = function(selfConn)
                local target = selfConn or conn
                if not target.Connected then
                    return
                end
                target.Connected = false
                for i = #connections, 1, -1 do
                    if connections[i] == target then
                        table.remove(connections, i)
                        break
                    end
                end
            end,
        }
        table.insert(connections, conn)
        return conn
    end

    function signal:Once(fn)
        assert(type(fn) == "function", "Once expects a function")
        local conn
        conn = signal:Connect(function(...)
            if conn then
                conn:Disconnect()
            end
            fn(...)
        end)
        return conn
    end

    function signal:Fire(...)
        local snapshot = table.clone(connections)
        for _, conn in ipairs(snapshot) do
            if conn.Connected then
                conn._fn(...)
            end
        end
    end

    function signal:_disconnectAll()
        for i = #connections, 1, -1 do
            connections[i].Connected = false
            connections[i] = nil
        end
    end

    return signal
end

-- =============================================================
-- [ DATATYPES ]
-- =============================================================
local UDim = {}
local UDimMT = {
    __add = function(a, b)
        return UDim.new(a.Scale + b.Scale, a.Offset + b.Offset)
    end,
    __sub = function(a, b)
        return UDim.new(a.Scale - b.Scale, a.Offset - b.Offset)
    end,
    __eq = function(a, b)
        return a.Scale == b.Scale and a.Offset == b.Offset
    end,
    __tostring = function(a)
        return string.format("%g, %g", a.Scale, a.Offset)
    end,
}
function UDim.new(scale, offset)
    return setmetatable({
        __typeof = "UDim",
        Scale = tonumber(scale) or 0,
        Offset = tonumber(offset) or 0,
    }, UDimMT)
end

local UDim2 = {}
local UDim2MT
UDim2MT = {
    __add = function(a, b)
        return UDim2.new(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset)
    end,
    __sub = function(a, b)
        return UDim2.new(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset)
    end,
    __eq = function(a, b)
        return a.X == b.X and a.Y == b.Y
    end,
    __tostring = function(a)
        return string.format("{%s}, {%s}", tostring(a.X), tostring(a.Y))
    end,
    __index = {
        Lerp = function(self, goal, alpha)
            local t = tonumber(alpha) or 0
            return UDim2.new(
                self.X.Scale + (goal.X.Scale - self.X.Scale) * t,
                self.X.Offset + (goal.X.Offset - self.X.Offset) * t,
                self.Y.Scale + (goal.Y.Scale - self.Y.Scale) * t,
                self.Y.Offset + (goal.Y.Offset - self.Y.Offset) * t
            )
        end,
    },
}
function UDim2.new(xs, xo, ys, yo)
    if customTypeof(xs) == "UDim" and customTypeof(xo) == "UDim" then
        local xDim, yDim = xs, xo
        return setmetatable({
            __typeof = "UDim2",
            X = xDim,
            Y = yDim,
            Width = xDim,
            Height = yDim,
        }, UDim2MT)
    end
    local xDim = UDim.new(xs, xo)
    local yDim = UDim.new(ys, yo)
    return setmetatable({
        __typeof = "UDim2",
        X = xDim,
        Y = yDim,
        Width = xDim,
        Height = yDim,
    }, UDim2MT)
end
function UDim2.fromOffset(x, y)
    return UDim2.new(0, x, 0, y)
end
function UDim2.fromScale(x, y)
    return UDim2.new(x, 0, y, 0)
end

local Vector2 = {}
local Vector2MT
Vector2MT = {
    __add = function(a, b)
        return Vector2.new(a.X + b.X, a.Y + b.Y)
    end,
    __sub = function(a, b)
        return Vector2.new(a.X - b.X, a.Y - b.Y)
    end,
    __mul = function(a, b)
        if type(a) == "number" then
            return Vector2.new(a * b.X, a * b.Y)
        elseif type(b) == "number" then
            return Vector2.new(a.X * b, a.Y * b)
        end
        return Vector2.new(a.X * b.X, a.Y * b.Y)
    end,
    __div = function(a, b)
        if type(b) == "number" then
            return Vector2.new(a.X / b, a.Y / b)
        end
        return Vector2.new(a.X / b.X, a.Y / b.Y)
    end,
    __unm = function(a)
        return Vector2.new(-a.X, -a.Y)
    end,
    __eq = function(a, b)
        return a.X == b.X and a.Y == b.Y
    end,
    __tostring = function(a)
        return string.format("%g, %g", a.X, a.Y)
    end,
    __index = function(self, key)
        if key == "Magnitude" then
            return math.sqrt(self.X * self.X + self.Y * self.Y)
        elseif key == "Unit" then
            local m = math.sqrt(self.X * self.X + self.Y * self.Y)
            if m == 0 then return Vector2.new(0, 0) end
            return Vector2.new(self.X / m, self.Y / m)
        elseif key == "Lerp" then
            return function(s, goal, alpha)
                return Vector2.new(s.X + (goal.X - s.X) * alpha, s.Y + (goal.Y - s.Y) * alpha)
            end
        end
        return nil
    end,
}
function Vector2.new(x, y)
    return setmetatable({
        __typeof = "Vector2",
        X = tonumber(x) or 0,
        Y = tonumber(y) or 0,
    }, Vector2MT)
end
Vector2.zero = Vector2.new(0, 0)
Vector2.one = Vector2.new(1, 1)

local Vector3 = {}
local Vector3MT
Vector3MT = {
    __add = function(a, b)
        return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
    end,
    __sub = function(a, b)
        return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
    end,
    __mul = function(a, b)
        if type(a) == "number" then
            return Vector3.new(a * b.X, a * b.Y, a * b.Z)
        elseif type(b) == "number" then
            return Vector3.new(a.X * b, a.Y * b, a.Z * b)
        end
        return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
    end,
    __div = function(a, b)
        if type(b) == "number" then
            return Vector3.new(a.X / b, a.Y / b, a.Z / b)
        end
        return Vector3.new(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
    end,
    __unm = function(a)
        return Vector3.new(-a.X, -a.Y, -a.Z)
    end,
    __eq = function(a, b)
        return a.X == b.X and a.Y == b.Y and a.Z == b.Z
    end,
    __tostring = function(a)
        return string.format("%g, %g, %g", a.X, a.Y, a.Z)
    end,
    __index = function(self, key)
        if key == "Magnitude" then
            return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
        elseif key == "Unit" then
            local m = math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
            if m == 0 then return Vector3.new(0, 0, 0) end
            return Vector3.new(self.X / m, self.Y / m, self.Z / m)
        elseif key == "Dot" then
            return function(s, o) return s.X * o.X + s.Y * o.Y + s.Z * o.Z end
        elseif key == "Cross" then
            return function(s, o)
                return Vector3.new(
                    s.Y * o.Z - s.Z * o.Y,
                    s.Z * o.X - s.X * o.Z,
                    s.X * o.Y - s.Y * o.X
                )
            end
        elseif key == "Lerp" then
            return function(s, goal, alpha)
                return Vector3.new(
                    s.X + (goal.X - s.X) * alpha,
                    s.Y + (goal.Y - s.Y) * alpha,
                    s.Z + (goal.Z - s.Z) * alpha
                )
            end
        end
        return nil
    end,
}
function Vector3.new(x, y, z)
    return setmetatable({
        __typeof = "Vector3",
        X = tonumber(x) or 0,
        Y = tonumber(y) or 0,
        Z = tonumber(z) or 0,
    }, Vector3MT)
end
Vector3.zero = Vector3.new(0, 0, 0)
Vector3.one = Vector3.new(1, 1, 1)

local CFrame = {}
local CFrameMT
CFrameMT = {
    __mul = function(a, b)
        if customTypeof(b) == "Vector3" then
            return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
        elseif customTypeof(b) == "CFrame" then
            return CFrame.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
        end
        return a
    end,
    __add = function(a, b)
        return CFrame.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
    end,
    __sub = function(a, b)
        return CFrame.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
    end,
    __tostring = function(a)
        return string.format("CFrame(%g, %g, %g)", a.X, a.Y, a.Z)
    end,
    __index = {
        Inverse = function(self)
            return CFrame.new(-self.X, -self.Y, -self.Z)
        end,
        Lerp = function(self, goal, alpha)
            return CFrame.new(
                self.X + (goal.X - self.X) * alpha,
                self.Y + (goal.Y - self.Y) * alpha,
                self.Z + (goal.Z - self.Z) * alpha
            )
        end,
        ToWorldSpace = function(self, cf)
            return self * cf
        end,
        ToObjectSpace = function(self, cf)
            return self:Inverse() * cf
        end,
        PointToWorldSpace = function(self, v)
            return self * v
        end,
    },
}
function CFrame.new(a, b, c)
    local x, y, z = 0, 0, 0
    if customTypeof(a) == "Vector3" then
        x, y, z = a.X, a.Y, a.Z
    elseif type(a) == "number" then
        x, y, z = a, tonumber(b) or 0, tonumber(c) or 0
    end
    local pos = Vector3.new(x, y, z)
    return setmetatable({
        __typeof = "CFrame",
        X = x,
        Y = y,
        Z = z,
        Position = pos,
        LookVector = Vector3.new(0, 0, -1),
        RightVector = Vector3.new(1, 0, 0),
        UpVector = Vector3.new(0, 1, 0),
    }, CFrameMT)
end
function CFrame.Angles(_rx, _ry, _rz)
    return CFrame.new(0, 0, 0)
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
CFrame.identity = CFrame.new(0, 0, 0)

local Color3 = {}
local function rgbToHsv(r, g, b)
    local maxC = math.max(r, g, b)
    local minC = math.min(r, g, b)
    local delta = maxC - minC
    local h = 0
    if delta > 0 then
        if maxC == r then
            h = ((g - b) / delta) % 6
        elseif maxC == g then
            h = ((b - r) / delta) + 2
        else
            h = ((r - g) / delta) + 4
        end
        h = h / 6
    end
    local s = (maxC == 0) and 0 or (delta / maxC)
    return h, s, maxC
end

local function hsvToRgb(h, s, v)
    h = (h % 1) * 6
    local c = v * s
    local x = c * (1 - math.abs((h % 2) - 1))
    local m = v - c
    local r, g, b = 0, 0, 0
    if h < 1 then r, g, b = c, x, 0
    elseif h < 2 then r, g, b = x, c, 0
    elseif h < 3 then r, g, b = 0, c, x
    elseif h < 4 then r, g, b = 0, x, c
    elseif h < 5 then r, g, b = x, 0, c
    else r, g, b = c, 0, x end
    return r + m, g + m, b + m
end

local Color3MT = {
    __eq = function(a, b)
        return math.abs(a.R - b.R) < 1e-4 and math.abs(a.G - b.G) < 1e-4 and math.abs(a.B - b.B) < 1e-4
    end,
    __tostring = function(a)
        return string.format("%g, %g, %g", a.R, a.G, a.B)
    end,
    __index = {
        Lerp = function(self, goal, alpha)
            local t = math.clamp(tonumber(alpha) or 0, 0, 1)
            return Color3.new(
                self.R + (goal.R - self.R) * t,
                self.G + (goal.G - self.G) * t,
                self.B + (goal.B - self.B) * t
            )
        end,
        ToHSV = function(self)
            return rgbToHsv(self.R, self.G, self.B)
        end,
        ToHex = function(self)
            local r = math.clamp(math.floor(self.R * 255 + 0.5), 0, 255)
            local g = math.clamp(math.floor(self.G * 255 + 0.5), 0, 255)
            local b = math.clamp(math.floor(self.B * 255 + 0.5), 0, 255)
            return string.format("%02x%02x%02x", r, g, b)
        end,
    },
}
function Color3.new(r, g, b)
    return setmetatable({
        __typeof = "Color3",
        R = math.clamp(tonumber(r) or 0, 0, 1),
        G = math.clamp(tonumber(g) or 0, 0, 1),
        B = math.clamp(tonumber(b) or 0, 0, 1),
    }, Color3MT)
end
function Color3.fromRGB(r, g, b)
    return Color3.new((tonumber(r) or 0) / 255, (tonumber(g) or 0) / 255, (tonumber(b) or 0) / 255)
end
function Color3.fromHSV(h, s, v)
    local r, g, b = hsvToRgb(tonumber(h) or 0, math.clamp(tonumber(s) or 0, 0, 1), math.clamp(tonumber(v) or 0, 0, 1))
    return Color3.new(r, g, b)
end
function Color3.toHSV(col)
    return rgbToHsv(col.R, col.G, col.B)
end
function Color3.fromHex(hex)
    local cleaned = string.gsub(tostring(hex or ""), "^#", "")
    local r = tonumber(string.sub(cleaned, 1, 2), 16) or 0
    local g = tonumber(string.sub(cleaned, 3, 4), 16) or 0
    local b = tonumber(string.sub(cleaned, 5, 6), 16) or 0
    return Color3.fromRGB(r, g, b)
end

-- =============================================================
-- [ ENUM SYSTEM ]
-- =============================================================
local VALID_KEYCODES = {
    Unknown = true, Backspace = true, Tab = true, Clear = true, Return = true, Pause = true, Escape = true,
    Space = true, QuotedDouble = true, Hash = true, Dollar = true, Percent = true, Ampersand = true,
    Quote = true, LeftParenthesis = true, RightParenthesis = true, Asterisk = true, Plus = true,
    Comma = true, Minus = true, Period = true, Slash = true,
    Zero = true, One = true, Two = true, Three = true, Four = true,
    Five = true, Six = true, Seven = true, Eight = true, Nine = true,
    Colon = true, Semicolon = true, LessThan = true, Equals = true, GreaterThan = true,
    Question = true, At = true, LeftBracket = true, Backslash = true, RightBracket = true,
    Caret = true, Underscore = true, Backquote = true,
    A = true, B = true, C = true, D = true, E = true, F = true, G = true, H = true, I = true,
    J = true, K = true, L = true, M = true, N = true, O = true, P = true, Q = true, R = true,
    S = true, T = true, U = true, V = true, W = true, X = true, Y = true, Z = true,
    Delete = true, KeypadZero = true, KeypadOne = true, KeypadTwo = true, KeypadThree = true,
    KeypadFour = true, KeypadFive = true, KeypadSix = true, KeypadSeven = true, KeypadEight = true,
    KeypadNine = true, KeypadPeriod = true, KeypadDivide = true, KeypadMultiply = true,
    KeypadMinus = true, KeypadPlus = true, KeypadEnter = true, KeypadEquals = true,
    Up = true, Down = true, Right = true, Left = true, Insert = true, Home = true, End = true,
    PageUp = true, PageDown = true,
    F1 = true, F2 = true, F3 = true, F4 = true, F5 = true, F6 = true,
    F7 = true, F8 = true, F9 = true, F10 = true, F11 = true, F12 = true,
    NumLock = true, CapsLock = true, ScrollLock = true,
    RightShift = true, LeftShift = true, RightControl = true, LeftControl = true,
    RightAlt = true, LeftAlt = true, RightMeta = true, LeftMeta = true,
}

local enumTypes = {}
local Enum = setmetatable({ __typeof = "Enums" }, {
    __index = function(_, enumTypeName)
        if type(enumTypeName) ~= "string" then return nil end
        local enumType = enumTypes[enumTypeName]
        if not enumType then
            local items = {}
            local nextVal = 0
            enumType = setmetatable({
                __typeof = "Enum",
                _name = enumTypeName,
                GetEnumItems = function()
                    local list = {}
                    for _, item in pairs(items) do
                        table.insert(list, item)
                    end
                    return list
                end,
            }, {
                __index = function(selfType, itemName)
                    if type(itemName) ~= "string" then return nil end
                    if items[itemName] then
                        return items[itemName]
                    end
                    if enumTypeName == "KeyCode" and not VALID_KEYCODES[itemName] then
                        error(itemName .. " is not a valid member of \"Enum.KeyCode\"", 2)
                    end
                    nextVal = nextVal + 1
                    local item = {
                        __typeof = "EnumItem",
                        Name = itemName,
                        Value = nextVal,
                        EnumType = selfType,
                    }
                    items[itemName] = item
                    return item
                end,
                __tostring = function()
                    return "Enum." .. enumTypeName
                end,
            })
            enumTypes[enumTypeName] = enumType
        end
        return enumType
    end,
})

local TweenInfo = {}
function TweenInfo.new(time, easingStyle, easingDirection, repeatCount, reverses, delayTime)
    return {
        __typeof = "TweenInfo",
        Time = tonumber(time) or 1,
        EasingStyle = easingStyle or Enum.EasingStyle.Quad,
        EasingDirection = easingDirection or Enum.EasingDirection.Out,
        RepeatCount = tonumber(repeatCount) or 0,
        Reverses = reverses == true,
        DelayTime = tonumber(delayTime) or 0,
    }
end

local NumberSequenceKeypoint = {}
function NumberSequenceKeypoint.new(time, value, envelope)
    return {
        __typeof = "NumberSequenceKeypoint",
        Time = time,
        Value = value,
        Envelope = envelope or 0,
    }
end

local NumberSequence = {}
function NumberSequence.new(a, b)
    local kps
    if type(a) == "table" then
        kps = a
    else
        kps = {
            NumberSequenceKeypoint.new(0, a),
            NumberSequenceKeypoint.new(1, b ~= nil and b or a),
        }
    end
    return { __typeof = "NumberSequence", Keypoints = kps }
end

local ColorSequenceKeypoint = {}
function ColorSequenceKeypoint.new(time, value)
    return {
        __typeof = "ColorSequenceKeypoint",
        Time = time,
        Value = value,
    }
end

local ColorSequence = {}
function ColorSequence.new(a, b)
    local kps
    if type(a) == "table" and customTypeof(a) ~= "Color3" then
        kps = a
    else
        kps = {
            ColorSequenceKeypoint.new(0, a),
            ColorSequenceKeypoint.new(1, b ~= nil and b or a),
        }
    end
    return { __typeof = "ColorSequence", Keypoints = kps }
end

local Random = {}
function Random.new(seed)
    local state = (tonumber(seed) or 12345) % 2147483647
    if state <= 0 then state = state + 2147483646 end
    local rng = { __typeof = "Random" }
    local function nextRaw()
        state = (state * 16807) % 2147483647
        return (state - 1) / 2147483646
    end
    function rng:NextNumber(minVal, maxVal)
        local r = nextRaw()
        if minVal == nil then return r end
        return minVal + (maxVal - minVal) * r
    end
    function rng:NextInteger(minVal, maxVal)
        local r = nextRaw()
        return math.floor(minVal + r * (maxVal - minVal + 1))
    end
    return rng
end

-- =============================================================
-- [ TASK SCHEDULER & VIRTUAL CLOCK ]
-- =============================================================
local Mock = {
    clock = 0,
    warnings = {},
    prints = {},
    unhandledErrors = {},
    genv = {},
    fs = {
        files = {},
        folders = {},
        writeCount = 0,
        readCount = 0,
        writesByPath = {},
    },
    http = {
        routes = {},
        requests = {},
    },
    librarySource = "",
    examplesSource = "",
    _deferQueue = {},
    _delayQueue = {},
    _nextTimerId = 0,
    _focusedTextBox = nil,
}

local function runCallback(fn, ...)
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then
        table.insert(Mock.unhandledErrors, tostring(err))
        if Mock.verbose then
            nativePrint("[Mock unhandled task error] " .. tostring(err))
        end
    end
end

local taskLib = {}
function taskLib.spawn(fnOrThread, ...)
    if type(fnOrThread) == "thread" then
        local ok, err = coroutine.resume(fnOrThread, ...)
        if not ok then
            table.insert(Mock.unhandledErrors, tostring(err))
        end
        return fnOrThread
    end
    assert(type(fnOrThread) == "function", "task.spawn expects a function or thread")
    local args = table.pack(...)
    local co = coroutine.create(function()
        runCallback(fnOrThread, table.unpack(args, 1, args.n))
    end)
    coroutine.resume(co)
    return co
end

function taskLib.defer(fn, ...)
    assert(type(fn) == "function", "task.defer expects a function")
    Mock._nextTimerId = Mock._nextTimerId + 1
    local entry = {
        id = Mock._nextTimerId,
        cancelled = false,
        fn = fn,
        args = table.pack(...),
    }
    table.insert(Mock._deferQueue, entry)
    return entry
end

function taskLib.delay(duration, fn, ...)
    assert(type(fn) == "function", "task.delay expects a function")
    Mock._nextTimerId = Mock._nextTimerId + 1
    local entry = {
        id = Mock._nextTimerId,
        due = Mock.clock + math.max(tonumber(duration) or 0, 0),
        cancelled = false,
        fn = fn,
        args = table.pack(...),
    }
    table.insert(Mock._delayQueue, entry)
    return entry
end

function taskLib.wait(duration)
    local dt = math.max(tonumber(duration) or 0.016, 0)
    Mock.clock = Mock.clock + dt
    return dt
end

function taskLib.cancel(handle)
    if type(handle) == "table" then
        handle.cancelled = true
    end
end

function Mock.flush()
    local guard = 0
    while #Mock._deferQueue > 0 do
        guard = guard + 1
        if guard > 10000 then
            error("Infinite task.defer loop detected in Mock.flush()")
        end
        local batch = Mock._deferQueue
        Mock._deferQueue = {}
        for _, item in ipairs(batch) do
            if not item.cancelled then
                runCallback(item.fn, table.unpack(item.args, 1, item.args.n))
            end
        end
    end
end

function Mock.advance(seconds)
    Mock.flush()
    local targetTime = Mock.clock + math.max(tonumber(seconds) or 0, 0)
    while true do
        local nextIdx = nil
        local earliestDue = nil
        for idx, timer in ipairs(Mock._delayQueue) do
            if not timer.cancelled and timer.due <= targetTime then
                if not earliestDue or timer.due < earliestDue or (timer.due == earliestDue and timer.id < Mock._delayQueue[nextIdx].id) then
                    earliestDue = timer.due
                    nextIdx = idx
                end
            end
        end
        if not nextIdx then
            break
        end
        local timer = table.remove(Mock._delayQueue, nextIdx)
        if not timer.cancelled then
            Mock.clock = timer.due
            runCallback(timer.fn, table.unpack(timer.args, 1, timer.args.n))
            Mock.flush()
        end
    end
    Mock.clock = targetTime
    Mock.flush()
end

-- =============================================================
-- [ INSTANCE SYSTEM ]
-- =============================================================
local CLASS_PARENTS = {
    GuiBase2d = "Instance",
    LayerCollector = "GuiBase2d",
    ScreenGui = "LayerCollector",
    GuiObject = "GuiBase2d",
    Frame = "GuiObject",
    ScrollingFrame = "GuiObject",
    ViewportFrame = "GuiObject",
    TextLabel = "GuiObject",
    TextBox = "GuiObject",
    ImageLabel = "GuiObject",
    GuiButton = "GuiObject",
    TextButton = "GuiButton",
    ImageButton = "GuiButton",
    UIBase = "Instance",
    UIComponent = "UIBase",
    UICorner = "UIComponent",
    UIStroke = "UIComponent",
    UIGradient = "UIComponent",
    UIPadding = "UIComponent",
    UIScale = "UIComponent",
    UILayout = "UIComponent",
    UIListLayout = "UILayout",
    UIGridLayout = "UILayout",
    PVInstance = "Instance",
    Model = "PVInstance",
    BasePart = "PVInstance",
    Part = "BasePart",
    Camera = "PVInstance",
    SpecialMesh = "Instance",
    Folder = "Instance",
    PlayerGui = "LayerCollector",
    CoreGui = "Instance",
    Workspace = "Instance",
    Player = "Instance",
}

local function classIsA(className, targetClass)
    if className == targetClass or targetClass == "Instance" then
        return true
    end
    local cur = CLASS_PARENTS[className]
    while cur do
        if cur == targetClass then
            return true
        end
        cur = CLASS_PARENTS[cur]
    end
    return false
end

local SIGNAL_NAMES = {
    MouseButton1Click = true,
    MouseButton1Down = true,
    MouseButton1Up = true,
    MouseButton2Click = true,
    MouseEnter = true,
    MouseLeave = true,
    MouseMoved = true,
    Activated = true,
    InputBegan = true,
    InputChanged = true,
    InputEnded = true,
    Focused = true,
    FocusLost = true,
    AncestryChanged = true,
    Destroying = true,
    Changed = true,
    ChildAdded = true,
    ChildRemoved = true,
}

local InstanceMethods = {}

function InstanceMethods:IsA(targetClass)
    return classIsA(rawget(self, "_className"), targetClass)
end

function InstanceMethods:GetChildren()
    return table.clone(rawget(self, "_children"))
end

function InstanceMethods:GetDescendants()
    local out = {}
    local function walk(node)
        for _, child in ipairs(rawget(node, "_children")) do
            table.insert(out, child)
            walk(child)
        end
    end
    walk(self)
    return out
end

function InstanceMethods:FindFirstChild(name, recursive)
    for _, child in ipairs(rawget(self, "_children")) do
        if child.Name == name then
            return child
        end
    end
    if recursive then
        for _, child in ipairs(rawget(self, "_children")) do
            local found = child:FindFirstChild(name, true)
            if found then return found end
        end
    end
    return nil
end

function InstanceMethods:FindFirstChildOfClass(className)
    for _, child in ipairs(rawget(self, "_children")) do
        if child.ClassName == className then
            return child
        end
    end
    return nil
end

function InstanceMethods:FindFirstChildWhichIsA(className, recursive)
    for _, child in ipairs(rawget(self, "_children")) do
        if child:IsA(className) then
            return child
        end
    end
    if recursive then
        for _, child in ipairs(rawget(self, "_children")) do
            local found = child:FindFirstChildWhichIsA(className, true)
            if found then return found end
        end
    end
    return nil
end

function InstanceMethods:WaitForChild(name, _timeout)
    return self:FindFirstChild(name)
end

function InstanceMethods:SetAttribute(name, val)
    rawget(self, "_attributes")[name] = val
end

function InstanceMethods:GetAttribute(name)
    return rawget(self, "_attributes")[name]
end

function InstanceMethods:GetAttributes()
    return table.clone(rawget(self, "_attributes"))
end

function InstanceMethods:GetPropertyChangedSignal(propName)
    local propSignals = rawget(self, "_propSignals")
    if not propSignals[propName] then
        propSignals[propName] = createSignal("Changed_" .. tostring(propName), self)
    end
    return propSignals[propName]
end

function InstanceMethods:ClearAllChildren()
    local children = table.clone(rawget(self, "_children"))
    for _, child in ipairs(children) do
        child:Destroy()
    end
end

function InstanceMethods:CaptureFocus()
    if self:IsA("TextBox") then
        Mock._focusedTextBox = self
        self.Focused:Fire()
    end
end

function InstanceMethods:ReleaseFocus(enterPressed)
    if self:IsA("TextBox") then
        if Mock._focusedTextBox == self then
            Mock._focusedTextBox = nil
        end
        self.FocusLost:Fire(enterPressed == true)
    end
end

function InstanceMethods:IsFocused()
    return Mock._focusedTextBox == self
end

local function setInstanceParent(inst, newParent)
    local props = rawget(inst, "_props")
    local oldParent = props.Parent
    if oldParent == newParent then
        return
    end
    if oldParent then
        local siblings = rawget(oldParent, "_children")
        for i = #siblings, 1, -1 do
            if siblings[i] == inst then
                table.remove(siblings, i)
                break
            end
        end
        local s = rawget(oldParent, "_signals").ChildRemoved
        if s then s:Fire(inst) end
    end
    props.Parent = newParent
    if newParent then
        table.insert(rawget(newParent, "_children"), inst)
        local s = rawget(newParent, "_signals").ChildAdded
        if s then s:Fire(inst) end
    end
    local function notifyAncestry(node)
        local sig = rawget(node, "_signals").AncestryChanged
        if sig then
            sig:Fire(inst, newParent)
        end
        for _, child in ipairs(rawget(node, "_children")) do
            notifyAncestry(child)
        end
    end
    notifyAncestry(inst)
    local pSig = rawget(inst, "_propSignals").Parent
    if pSig then pSig:Fire() end
end

function InstanceMethods:Destroy()
    if rawget(self, "_destroyed") then
        return
    end
    rawset(self, "_destroyed", true)
    if Mock._focusedTextBox == self then
        Mock._focusedTextBox = nil
    end
    local destroyingSig = rawget(self, "_signals").Destroying
    if destroyingSig then
        destroyingSig:Fire()
    end
    setInstanceParent(self, nil)
    for _, sig in pairs(rawget(self, "_signals")) do
        sig:_disconnectAll()
    end
    for _, sig in pairs(rawget(self, "_propSignals")) do
        sig:_disconnectAll()
    end
    local children = table.clone(rawget(self, "_children"))
    for _, child in ipairs(children) do
        child:Destroy()
    end
end

local InstanceMT = {
    __index = function(self, key)
        if key == "ClassName" then
            return rawget(self, "_className")
        end
        local method = InstanceMethods[key]
        if method then
            return method
        end
        local props = rawget(self, "_props")
        local val = props[key]
        if val ~= nil then
            return val
        end
        if SIGNAL_NAMES[key] then
            local signals = rawget(self, "_signals")
            if not signals[key] then
                signals[key] = createSignal(key, self)
            end
            return signals[key]
        end
        -- Child lookup fallback (e.g. parent.ChildName) only if explicitly matching a child
        for _, child in ipairs(rawget(self, "_children")) do
            if child.Name == key then
                return child
            end
        end
        return nil
    end,
    __newindex = function(self, key, value)
        if key == "Parent" then
            setInstanceParent(self, value)
            return
        end
        local props = rawget(self, "_props")
        local prev = props[key]
        props[key] = value
        if prev ~= value then
            local pSig = rawget(self, "_propSignals")[key]
            if pSig then
                pSig:Fire()
            end
            local cSig = rawget(self, "_signals").Changed
            if cSig then
                cSig:Fire(key)
            end
        end
    end,
    __tostring = function(self)
        return tostring(rawget(self, "_props").Name or rawget(self, "_className"))
    end,
}

local Instance = {}
function Instance.new(className, parent)
    assert(type(className) == "string" and className ~= "", "Instance.new expects className")
    local props = {
        Name = className,
        Visible = true,
        Active = false,
        Selectable = false,
        Enabled = true,
        ClipsDescendants = false,
        AutoButtonColor = true,
        ResetOnSpawn = true,
        IgnoreGuiInset = false,
        BackgroundTransparency = 0,
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 1,
        Size = UDim2.new(0, 0, 0, 0),
        Position = UDim2.new(0, 0, 0, 0),
        AnchorPoint = Vector2.new(0, 0),
        AbsolutePosition = Vector2.new(100, 100),
        AbsoluteSize = Vector2.new(240, 40),
        CanvasPosition = Vector2.new(0, 0),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Text = "",
        PlaceholderText = "",
        TextColor3 = Color3.new(0, 0, 0),
        TextTransparency = 0,
        TextSize = 14,
        Image = "",
        ImageColor3 = Color3.new(1, 1, 1),
        ImageTransparency = 0,
        Rotation = 0,
        ZIndex = 1,
        LayoutOrder = 0,
        Thickness = 1,
        Transparency = 0,
        Scale = 1,
        ViewportSize = Vector2.new(1280, 720),
        FieldOfView = 70,
        CFrame = CFrame.identity,
    }
    local inst = setmetatable({
        __typeof = "Instance",
        _className = className,
        _props = props,
        _children = {},
        _attributes = {},
        _signals = {},
        _propSignals = {},
        _destroyed = false,
    }, InstanceMT)
    if parent ~= nil then
        inst.Parent = parent
    end
    return inst
end

-- =============================================================
-- [ SERVICES & GAME ]
-- =============================================================
local CoreGui = Instance.new("CoreGui")
local HiddenUI = Instance.new("Folder")
HiddenUI.Name = "HiddenUI"

local PlayerGui = Instance.new("PlayerGui")
local LocalPlayer = Instance.new("Player")
LocalPlayer.Name = "TestPlayer"
LocalPlayer.DisplayName = "TestPlayer"
LocalPlayer.UserId = 123456
PlayerGui.Parent = LocalPlayer

local Players = {
    __typeof = "Instance",
    LocalPlayer = LocalPlayer,
}

local RunService = {
    __typeof = "Instance",
    RenderStepped = createSignal("RenderStepped"),
    Heartbeat = createSignal("Heartbeat"),
    Stepped = createSignal("Stepped"),
}

local UserInputService = {
    __typeof = "Instance",
    TouchEnabled = false,
    KeyboardEnabled = true,
    MouseEnabled = true,
    InputBegan = createSignal("InputBegan"),
    InputChanged = createSignal("InputChanged"),
    InputEnded = createSignal("InputEnded"),
}
function UserInputService:GetFocusedTextBox()
    return Mock._focusedTextBox
end

local TweenService = { __typeof = "Instance" }
function TweenService:Create(instance, _tweenInfo, goalTable)
    local completed = createSignal("TweenCompleted")
    local tween = {
        Completed = completed,
        Play = function()
            if instance and not rawget(instance, "_destroyed") and type(goalTable) == "table" then
                for k, v in pairs(goalTable) do
                    instance[k] = v
                end
            end
            completed:Fire(Enum.PlaybackState.Completed)
        end,
        Cancel = function() end,
        Pause = function() end,
    }
    return tween
end

local HttpService = { __typeof = "Instance" }
function HttpService:JSONEncode(val)
    return JSON.encode(val)
end
function HttpService:JSONDecode(str)
    return JSON.decode(str)
end

local MarketplaceService = { __typeof = "Instance" }
function MarketplaceService:GetProductInfo(placeId)
    return {
        Name = "Mock Experience " .. tostring(placeId),
        IconImageAssetId = 999999,
    }
end

local workspaceInst = Instance.new("Workspace")
workspaceInst.Name = "Workspace"
local defaultCamera = Instance.new("Camera")
defaultCamera.Name = "Camera"
defaultCamera.ViewportSize = Vector2.new(1280, 720)
defaultCamera.Parent = workspaceInst
workspaceInst.CurrentCamera = defaultCamera

local SERVICES = {
    CoreGui = CoreGui,
    Players = Players,
    RunService = RunService,
    TweenService = TweenService,
    UserInputService = UserInputService,
    HttpService = HttpService,
    MarketplaceService = MarketplaceService,
    Workspace = workspaceInst,
}

local DEFAULT_GAMES_JSON = '{"games":[{"name":"Mock Battlegrounds","placeId":1001,"status":"Online"}]}'

local gameObj = {
    __typeof = "Instance",
    PlaceId = 1001,
    JobId = "mock-job-id",
}
function gameObj:GetService(name)
    if SERVICES[name] then
        return SERVICES[name]
    end
    local stub = Instance.new("Folder")
    stub.Name = name
    SERVICES[name] = stub
    return stub
end
function gameObj:HttpGet(url)
    table.insert(Mock.http.requests, url)
    local handler = Mock.http.routes[url]
    if type(handler) == "function" then
        return handler(url)
    elseif type(handler) == "string" then
        return handler
    end
    if string.find(url, "library%.lua") and Mock.librarySource ~= "" then
        return Mock.librarySource
    end
    if string.find(url, "/api/games") then
        return DEFAULT_GAMES_JSON
    end
    if string.find(url, "gist%.githubusercontent%.com") then
        return "rbxassetid://124040918845222"
    end
    return ""
end

-- =============================================================
-- [ EXECUTOR FILESYSTEM & GLOBALS ]
-- =============================================================
local function normalizePath(path)
    assert(type(path) == "string" and path ~= "", "File path must be a non-empty string")
    local p = string.gsub(path, "\\", "/")
    p = string.gsub(p, "^%./", "")
    p = string.gsub(p, "/+", "/")
    p = string.gsub(p, "/$", "")
    return p
end

local function writefileFn(path, content)
    local p = normalizePath(path)
    assert(type(content) == "string", "writefile expects string content")
    Mock.fs.files[p] = content
    Mock.fs.writeCount = Mock.fs.writeCount + 1
    Mock.fs.writesByPath[p] = (Mock.fs.writesByPath[p] or 0) + 1
end

local function readfileFn(path)
    local p = normalizePath(path)
    Mock.fs.readCount = Mock.fs.readCount + 1
    local content = Mock.fs.files[p]
    if content == nil then
        error("File does not exist: " .. p)
    end
    return content
end

local function isfileFn(path)
    if type(path) ~= "string" or path == "" then return false end
    return Mock.fs.files[normalizePath(path)] ~= nil
end

local function makefolderFn(path)
    local p = normalizePath(path)
    local cur = ""
    for part in string.gmatch(p, "[^/]+") do
        cur = (cur == "") and part or (cur .. "/" .. part)
        Mock.fs.folders[cur] = true
    end
end

local function isfolderFn(path)
    if type(path) ~= "string" or path == "" then return false end
    return Mock.fs.folders[normalizePath(path)] == true
end

local function delfileFn(path)
    local p = normalizePath(path)
    if Mock.fs.files[p] == nil then
        error("File does not exist: " .. p)
    end
    Mock.fs.files[p] = nil
end

local function listfilesFn(folderPath)
    local prefix = normalizePath(folderPath)
    local out = {}
    local needle = prefix .. "/"
    for filePath in pairs(Mock.fs.files) do
        if string.sub(filePath, 1, #needle) == needle then
            local rest = string.sub(filePath, #needle + 1)
            if not string.find(rest, "/", 1, true) then
                table.insert(out, filePath)
            end
        end
    end
    table.sort(out)
    return out
end

local function getcustomassetFn(path)
    return "rbxasset://custom/" .. normalizePath(path)
end

-- =============================================================
-- [ MOCK HELPERS FOR SPECS ]
-- =============================================================
function Mock.getServiceConnectionCounts()
    return {
        InputBegan = #UserInputService.InputBegan._connections,
        InputChanged = #UserInputService.InputChanged._connections,
        InputEnded = #UserInputService.InputEnded._connections,
        RenderStepped = #RunService.RenderStepped._connections,
        CameraChanged = #(rawget(workspaceInst, "_propSignals").CurrentCamera and rawget(workspaceInst, "_propSignals").CurrentCamera._connections or {}),
        ViewportChanged = #(rawget(defaultCamera, "_propSignals").ViewportSize and rawget(defaultCamera, "_propSignals").ViewportSize._connections or {}),
    }
end

function Mock.pressKey(keyCode, gameProcessed)
    UserInputService.InputBegan:Fire({
        UserInputType = Enum.UserInputType.Keyboard,
        KeyCode = keyCode,
        Position = Vector3.new(0, 0, 0),
    }, gameProcessed == true)
end

function Mock.releaseKey(keyCode)
    UserInputService.InputEnded:Fire({
        UserInputType = Enum.UserInputType.Keyboard,
        KeyCode = keyCode,
        Position = Vector3.new(0, 0, 0),
    }, false)
end

function Mock.click(guiButton, x, y)
    local pos = Vector3.new(x or 120, y or 120, 0)
    local inputObj = {
        UserInputType = Enum.UserInputType.MouseButton1,
        KeyCode = Enum.KeyCode.Unknown,
        Position = pos,
    }
    guiButton.InputBegan:Fire(inputObj)
    guiButton.MouseButton1Down:Fire(pos.X, pos.Y)
    guiButton.MouseButton1Click:Fire()
    guiButton.Activated:Fire(inputObj, 1)
    guiButton.InputEnded:Fire(inputObj)
    UserInputService.InputEnded:Fire(inputObj, false)
end

function Mock.reset(keepFiles)
    Mock.clock = 0
    table.clear(Mock.warnings)
    table.clear(Mock.prints)
    table.clear(Mock.unhandledErrors)
    table.clear(Mock.genv)
    table.clear(Mock._deferQueue)
    table.clear(Mock._delayQueue)
    table.clear(Mock.http.routes)
    table.clear(Mock.http.requests)
    Mock._focusedTextBox = nil

    if not keepFiles then
        table.clear(Mock.fs.files)
        table.clear(Mock.fs.folders)
    end
    Mock.fs.writeCount = 0
    Mock.fs.readCount = 0
    table.clear(Mock.fs.writesByPath)

    CoreGui:ClearAllChildren()
    HiddenUI:ClearAllChildren()
    PlayerGui:ClearAllChildren()

    UserInputService.InputBegan:_disconnectAll()
    UserInputService.InputChanged:_disconnectAll()
    UserInputService.InputEnded:_disconnectAll()
    RunService.RenderStepped:_disconnectAll()
    RunService.Heartbeat:_disconnectAll()
    RunService.Stepped:_disconnectAll()
    for _, sig in pairs(rawget(workspaceInst, "_propSignals")) do
        sig:_disconnectAll()
    end
    for _, sig in pairs(rawget(defaultCamera, "_propSignals")) do
        sig:_disconnectAll()
    end
    defaultCamera.ViewportSize = Vector2.new(1280, 720)
end

function Mock.resetWriteCounters()
    Mock.fs.writeCount = 0
    Mock.fs.readCount = 0
    table.clear(Mock.fs.writesByPath)
end

function Mock.loadLibrary()
    assert(Mock.librarySource ~= "", "Mock.librarySource is not populated")
    local chunk, err = loadstring(Mock.librarySource, "@library.lua")
    if not chunk then
        error("Failed to compile library.lua: " .. tostring(err))
    end
    return chunk()
end

function Mock.runExamples()
    assert(Mock.examplesSource ~= "", "Mock.examplesSource is not populated")
    local chunk, err = loadstring(Mock.examplesSource, "@examples.lua")
    if not chunk then
        error("Failed to compile examples.lua: " .. tostring(err))
    end
    return chunk()
end

-- Install globals into top-level Luau environment
env.typeof = customTypeof
env.Instance = Instance
env.UDim = UDim
env.UDim2 = UDim2
env.Vector2 = Vector2
env.Vector3 = Vector3
env.CFrame = CFrame
env.Color3 = Color3
env.Enum = Enum
env.TweenInfo = TweenInfo
env.NumberSequence = NumberSequence
env.NumberSequenceKeypoint = NumberSequenceKeypoint
env.ColorSequence = ColorSequence
env.ColorSequenceKeypoint = ColorSequenceKeypoint
env.Random = Random
env.task = taskLib
env.game = gameObj
env.workspace = workspaceInst
env.tick = function() return Mock.clock end

env.warn = function(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[i] = tostring(select(i, ...))
    end
    table.insert(Mock.warnings, table.concat(parts, " "))
end

Mock.nativePrint = nativePrint
env.print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[i] = tostring(select(i, ...))
    end
    local msg = table.concat(parts, "\t")
    table.insert(Mock.prints, msg)
    if Mock.verbose then
        nativePrint(...)
    end
end

env.getgenv = function() return Mock.genv end
env.gethui = function() return HiddenUI end
env.writefile = writefileFn
env.readfile = readfileFn
env.isfile = isfileFn
env.isfolder = isfolderFn
env.makefolder = makefolderFn
env.delfile = delfileFn
env.listfiles = listfilesFn
env.getcustomasset = getcustomassetFn

env.Mock = Mock
return Mock
