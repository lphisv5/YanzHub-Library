Test.case("loadstring does not mount ScreenGui before CreateWindow", function()
    local Library = Mock.loadLibrary()
    local coreGui = game:GetService("CoreGui")
    Test.eq(coreGui:FindFirstChild("YanzHubUI"), nil, "ScreenGui must not exist before CreateWindow")

    -- Pre-window methods work
    Test.truthy(#Library:GetIcons() > 20, "GetIcons works before CreateWindow")
    local preStatus = Library:GetSettingsStatus()
    Test.eq(preStatus.Active, false, "Pre-window status Active must be false")

    local Window = Library:CreateWindow({ Name = "LazyHub", ClearDefaultTabs = true })
    Test.truthy(Window, "CreateWindow returns window")
    Test.truthy(coreGui:FindFirstChild("YanzHubUI"), "ScreenGui mounted on CreateWindow")
    Test.eq(Library:GetSettingsStatus().Active, true, "Active status true after CreateWindow")
end)

Test.case("Destroy allows recreating window and preserves Library.Flags table reference", function()
    local Library = Mock.loadLibrary()
    local flagsRef = Library.Flags
    local coreGui = game:GetService("CoreGui")

    local w1 = Library:CreateWindow({ Name = "FirstHub", ClearDefaultTabs = true })
    local w1Dup = Library:CreateWindow({ Name = "IgnoredSecondCall" })
    Test.eq(w1, w1Dup, "Second CreateWindow while active returns existing window")

    local t1 = w1:CreateTab("Tab1")
    t1:CreateToggle({ Name = "T1", Default = true, Flag = "FirstFlag" })
    Test.truthy(Library:GetFlag("FirstFlag"), "FirstFlag registered")

    w1:Destroy()
    Test.eq(coreGui:FindFirstChild("YanzHubUI"), nil, "ScreenGui destroyed")
    Test.eq(Library:GetFlag("FirstFlag"), nil, "Flags cleared on Destroy")
    Test.eq(Library.Flags, flagsRef, "Flags table identity preserved")

    local w2 = Library:CreateWindow({ Name = "SecondHub", ClearDefaultTabs = true })
    Test.truthy(w2 ~= w1, "CreateWindow after Destroy creates a new window")
    Test.truthy(coreGui:FindFirstChild("YanzHubUI"), "New ScreenGui mounted")

    local t2 = w2:CreateTab("Tab2")
    local ctrl2 = t2:CreateToggle({ Name = "T2", Default = false, Flag = "SecondFlag" })
    Test.eq( flagsRef["SecondFlag"], ctrl2, "Shared Flags table receives new window flags")
end)

Test.case("ConfigName isolates per-hub settings files and defaults to YanzHub_Settings.json", function()
    local Library = Mock.loadLibrary()

    -- Hub A writes to YanzHub/HubAlpha.json
    local wA = Library:CreateWindow({
        Name = "Alpha",
        ConfigName = "HubAlpha/../!!",
        ClearDefaultTabs = true,
    })
    Test.eq(Library:GetSettingsStatus().File, "YanzHub/HubAlpha.json", "Sanitized ConfigName path")
    local tabA = wA:CreateTab("Main")
    local tglA = tabA:CreateToggle({ Name = "SharedToggleName", Default = false })
    tglA:SetValue(true, true)
    Library:SaveSettings()
    Test.truthy(isfile("YanzHub/HubAlpha.json"), "HubAlpha settings file written")
    wA:Destroy()

    -- Hub B uses separate ConfigName and must not inherit HubAlpha's toggle
    local wB = Library:CreateWindow({
        Name = "Beta",
        ConfigName = "HubBeta",
        ClearDefaultTabs = true,
    })
    Test.eq(Library:GetSettingsStatus().File, "YanzHub/HubBeta.json")
    local tabB = wB:CreateTab("Main")
    local tglB = tabB:CreateToggle({ Name = "SharedToggleName", Default = false })
    Test.eq(tglB:GetValue(), false, "HubBeta must not read HubAlpha state")
    Library:SaveSettings()
    Test.truthy(isfile("YanzHub/HubBeta.json"), "HubBeta settings file written")
    wB:Destroy()

    -- Reloading HubAlpha restores its own state
    local wA2 = Library:CreateWindow({
        Name = "Alpha",
        ConfigName = "HubAlpha",
        ClearDefaultTabs = true,
    })
    local tabA2 = wA2:CreateTab("Main")
    local tglA2 = tabA2:CreateToggle({ Name = "SharedToggleName", Default = false })
    Test.eq(tglA2:GetValue(), true, "HubAlpha state restored independently")
    wA2:Destroy()

    -- Omitting ConfigName still uses legacy YanzHub_Settings.json
    local wDefault = Library:CreateWindow({ Name = "DefaultHub", ClearDefaultTabs = true })
    Test.eq(Library:GetSettingsStatus().File, "YanzHub_Settings.json")
    wDefault:Destroy()
end)
