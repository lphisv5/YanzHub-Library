-- Yanz Hub - (v8.5 - Android & PC)
local YANZHUB_BUILD = "8.5"
local YANZHUB_VERSION = "8.5.0"
local YANZHUB_API_VERSION = "2.4.0"
local YANZHUB_SCHEMA_VERSION = 5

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

-- [ EXECUTION ENVIRONMENT & EXECUTOR FUNCTION RESOLVER ]
local executionEnv = _G
pcall(function()
    if typeof(getgenv) == "function" then
        executionEnv = getgenv()
    end
end)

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
            if type(primaryName) == "string" and type(environment[primaryName]) == "function" then
                return environment[primaryName]
            end
            if type(legacyName) == "string" and type(environment[legacyName]) == "function" then
                return environment[legacyName]
            end
        end
    end
    return nil
end

local function SanitizeIdentifier(rawName)
    if type(rawName) ~= "string" then
        return ""
    end
    return (string.gsub(rawName, "[^%w_%-]", ""))
end
