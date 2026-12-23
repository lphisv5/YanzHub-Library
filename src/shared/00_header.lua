-- Yanz Hub - (v8.4 - Android & PC)
local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalPlayer = Players.LocalPlayer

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
