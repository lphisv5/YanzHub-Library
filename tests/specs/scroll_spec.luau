Test.case("SetValue across all controls updates in-place without resetting scroll or recreating rows", function()
    local Library = Mock.loadLibrary()
    local Window = Library:CreateWindow({ Name = "ScrollSpec", ClearDefaultTabs = true })
    local Tab = Window:CreateTab("Main", { Select = true })

    local tgl = Tab:CreateToggle({ Name = "ToggleA", Default = false })
    local sld = Tab:CreateSlider({ Name = "SliderA", Min = 0, Max = 100, Default = 20 })
    local inp = Tab:CreateInput({ Name = "InputA", Default = "init" })
    local dd = Tab:CreateDropdown({ Name = "DropA", Options = { "One", "Two", "Three" }, Default = "One" })
    local mdd = Tab:CreateDropdown({ Name = "MultiA", Multi = true, Options = { "X", "Y", "Z" }, Default = { "X" } })
    local cp = Tab:CreateColorPicker({ Name = "ColorA", Default = "#112233" })
    local lbl = Tab:CreateLabel("Live Label")
    Mock.flush()

    local pageScroll = game:GetService("CoreGui").YanzHubUI.MainFrame:FindFirstChild("PageScroll", true)
    Test.truthy(pageScroll, "Expected PageScroll")

    local initialRows = {}
    for _, child in ipairs(pageScroll:GetChildren()) do
        if child:IsA("GuiObject") then
            initialRows[child.Name] = child
        end
    end

    -- Simulate user scrolling down to Y = 340
    pageScroll.CanvasPosition = Vector2.new(0, 340)

    tgl:SetValue(true, true)
    sld:SetValue(85, true)
    sld:SetRange(0, 200)
    inp:SetValue("updated text", true)
    inp:SetPlaceholder("New placeholder...")
    dd:SetValue("Three", true)
    mdd:SetValue({ "Y", "Z" }, true)
    cp:SetValue("#AABBCC", true)
    lbl:SetText("Updated Live Label", "No scroll jump")
    Mock.flush()

    Test.eq(pageScroll.CanvasPosition, Vector2.new(0, 340), "CanvasPosition must not reset on SetValue")

    -- Verify exact same GuiObject instances (no destroy + recreate)
    for rowName, originalRow in pairs(initialRows) do
        local currentRow = pageScroll:FindFirstChild(rowName)
        Test.eq(currentRow, originalRow, "Row instance should be updated in-place for " .. rowName)
    end

    -- Structural SetOptions also preserves scroll position
    dd:SetOptions({ "Alpha", "Beta" }, false)
    Mock.flush()
    Test.eq(pageScroll.CanvasPosition, Vector2.new(0, 340), "SetOptions must preserve CanvasPosition")
end)
