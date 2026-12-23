Test.case("Destroy disconnects all persistent and row-level service connections including Slider, ColorPicker, and Winter3D", function()
    local Library = Mock.loadLibrary()
    local Window = Library:CreateWindow({ Name = "LeakSpec", ClearDefaultTabs = true })
    local Tab = Window:CreateTab("Controls", { Select = true })

    Tab:CreateSlider({ Name = "S1", Min = 0, Max = 100, Default = 50 })
    Tab:CreateSlider({ Name = "S2", Min = 0, Max = 100, Default = 25 })
    Tab:CreateColorPicker({ Name = "C1", Default = "#FF5500" })
    Tab:CreateKeybind({ Name = "K1", Default = Enum.KeyCode.J })
    Mock.flush()

    -- Turn on a 3D Winter layer via Settings tab so RunService.RenderStepped is active
    Window:SelectTab("Settings")
    local pageScroll = game:GetService("CoreGui").YanzHubUI.MainFrame:FindFirstChild("PageScroll", true)
    local snowRow = pageScroll:FindFirstChild("Row_3D Falling Snow")
    Test.truthy(snowRow, "Expected 3D Falling Snow toggle row in Settings")
    Mock.click(snowRow)
    Mock.flush()

    -- Switch back to Controls tab so Slider/ColorPicker row connections are active
    Window:SelectTab("Controls")
    Mock.flush()

    local activeCounts = Mock.getServiceConnectionCounts()
    Test.truthy(activeCounts.InputBegan > 0, "Expected active InputBegan listener")
    Test.truthy(activeCounts.InputChanged >= 3, "Expected window + Slider + ColorPicker InputChanged listeners")
    Test.truthy(activeCounts.RenderStepped == 1, "Expected active Winter3D RenderStepped listener")

    Window:Destroy()

    local afterCounts = Mock.getServiceConnectionCounts()
    Test.eq(afterCounts.InputBegan, 0, "InputBegan connections must be 0 after Destroy")
    Test.eq(afterCounts.InputChanged, 0, "InputChanged connections must be 0 after Destroy")
    Test.eq(afterCounts.InputEnded, 0, "InputEnded connections must be 0 after Destroy")
    Test.eq(afterCounts.RenderStepped, 0, "RenderStepped connections must be 0 after Destroy")
    Test.eq(afterCounts.CameraChanged, 0, "CameraChanged connections must be 0 after Destroy")
    Test.eq(afterCounts.ViewportChanged, 0, "ViewportChanged connections must be 0 after Destroy")
end)

Test.case("re-executing library without calling Destroy cleans up previous session connections and flushes pending saves", function()
    local Lib1 = Mock.loadLibrary()
    local w1 = Lib1:CreateWindow({ Name = "ReloadHub", ConfigName = "ReloadSpec", ClearDefaultTabs = true })
    local t1 = w1:CreateTab("Main", { Select = true })
    t1:CreateSlider({ Name = "S1", Min = 0, Max = 100, Default = 40 })
    local tgl1 = t1:CreateToggle({ Name = "PersistAcrossReload", Default = false })
    Mock.flush()

    tgl1:SetValue(true, true) -- pending debounced save (not flushed yet!)

    -- Simulate user pressing Execute again in their executor
    local Lib2 = Mock.loadLibrary()
    local w2 = Lib2:CreateWindow({ Name = "ReloadHub", ConfigName = "ReloadSpec", ClearDefaultTabs = true })
    local t2 = w2:CreateTab("Main", { Select = true })
    local tgl2 = t2:CreateToggle({ Name = "PersistAcrossReload", Default = false })
    Mock.flush()

    Test.eq(tgl2:GetValue(), true, "Pending debounced save from session 1 must flush before session 2 loads")

    w2:Destroy()
    local afterCounts = Mock.getServiceConnectionCounts()
    Test.eq(afterCounts.InputBegan, 0)
    Test.eq(afterCounts.InputChanged, 0)
    Test.eq(afterCounts.InputEnded, 0)
end)
