Test.case("demo tabs are hidden by default and only registered when ShowDemoTabs = true", function()
    local Library = Mock.loadLibrary()

    -- Default window without ClearDefaultTabs must NOT include demo tabs
    local w1 = Library:CreateWindow({ Name = "CleanHub" })
    local navScroll1 = game:GetService("CoreGui").YanzHubUI.MainFrame:FindFirstChild("NavScroll", true)
    Test.eq(navScroll1:FindFirstChild("Nav_Raids"), nil, "Demo tab Raids must not exist by default")
    Test.eq(navScroll1:FindFirstChild("Nav_Hogyoku"), nil, "Demo tab Hogyoku must not exist by default")
    Test.eq(navScroll1:FindFirstChild("Nav_Races"), nil, "Demo tab Races must not exist by default")
    Test.truthy(navScroll1:FindFirstChild("Nav_Settings"), "Built-in Settings tab must still exist")
    w1:Destroy()

    -- Explicit ShowDemoTabs = true opts into demo tabs
    local w2 = Library:CreateWindow({ Name = "DemoHub", ShowDemoTabs = true })
    local navScroll2 = game:GetService("CoreGui").YanzHubUI.MainFrame:FindFirstChild("NavScroll", true)
    Test.truthy(navScroll2:FindFirstChild("Nav_Raids"), "ShowDemoTabs = true registers Raids")
    Test.truthy(navScroll2:FindFirstChild("Nav_Races"), "ShowDemoTabs = true registers Races")
    w2:Destroy()
end)

Test.case("errors inside user callbacks are caught by SafeCall with control name and OnCallbackError hook", function()
    local Library = Mock.loadLibrary()
    local capturedErrors = {}

    local Window = Library:CreateWindow({
        Name = "ErrorHub",
        OnCallbackError = function(label, err)
            table.insert(capturedErrors, { label = label, err = err })
        end,
    })

    local Tab = Window:CreateTab("Main", { Select = true })
    Tab:CreateButton({
        Name = "ExplodingButton",
        Callback = function()
            error("boom from button")
        end,
    })
    local badToggle = Tab:CreateToggle({
        Name = "ExplodingToggle",
        Default = false,
        Callback = function()
            error("boom from toggle")
        end,
    })
    local badSlider = Tab:CreateSlider({
        Name = "ExplodingSlider",
        Min = 0,
        Max = 100,
        Default = 10,
        Callback = function()
            error("boom from slider")
        end,
    })
    Mock.flush()

    local pageScroll = game:GetService("CoreGui").YanzHubUI.MainFrame:FindFirstChild("PageScroll", true)
    local btnRow = pageScroll:FindFirstChild("Row_ExplodingButton")
    Test.truthy(btnRow, "Expected Row_ExplodingButton")

    -- Trigger button via UI click and toggle/slider via SetValue
    Mock.click(btnRow)
    badToggle:SetValue(true)
    badSlider:SetValue(55)
    Mock.flush()

    -- Zero unhandled async coroutine crashes; all 3 caught cleanly
    Test.eq(#Mock.unhandledErrors, 0, "SafeCall must prevent unhandled task errors")
    Test.eq(#capturedErrors, 3, "OnCallbackError should receive all 3 callback failures")
    Test.eq(capturedErrors[1].label, 'Button "ExplodingButton"')
    Test.eq(capturedErrors[2].label, 'Toggle "ExplodingToggle"')
    Test.eq(capturedErrors[3].label, 'Slider "ExplodingSlider"')

    Window:Destroy()
end)

Test.case("unified version metadata matches across Library and GetSettingsStatus", function()
    local Library = Mock.loadLibrary()
    Test.eq(Library.Version, "8.5.0")
    Test.eq(Library.Build, "8.5")
    Test.eq(Library.ApiVersion, "2.4.0")
    Test.eq(Library.SchemaVersion, 5)

    local preStatus = Library:GetSettingsStatus()
    Test.eq(preStatus.Version, 5)
    Test.eq(preStatus.LibraryVersion, "8.5.0")
    Test.eq(preStatus.ApiVersion, "2.4.0")

    local Window = Library:CreateWindow({ Name = "VerHub" })
    local liveStatus = Library:GetSettingsStatus()
    Test.eq(liveStatus.Version, 5)
    Test.eq(liveStatus.LibraryVersion, "8.5.0")
    Test.eq(liveStatus.ApiVersion, "2.4.0")
    Window:Destroy()
end)
