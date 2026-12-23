Test.case("creating 50 controls on active tab batches into a single deferred render", function()
    local Library = Mock.loadLibrary()
    local Window = Library:CreateWindow({ Name = "BatchHub", ClearDefaultTabs = true })
    local Tab = Window:CreateTab("Main", { Select = true })

    local pageScroll = game:GetService("CoreGui").YanzHubUI.MainFrame:FindFirstChild("PageScroll", true)
    local addedRows = 0
    pageScroll.ChildAdded:Connect(function(child)
        if child:IsA("GuiObject") then
            addedRows = addedRows + 1
        end
    end)

    for i = 1, 50 do
        Tab:CreateToggle({ Name = "BatchToggle_" .. i, Default = (i % 2 == 0) })
    end

    -- Before deferred tick runs, zero intermediate O(n^2) re-renders occurred
    Test.eq(addedRows, 0, "Controls should queue a single deferred render instead of synchronous re-renders")

    Mock.flush()
    Test.eq(addedRows, 50, "Deferred render should create each of the 50 rows exactly once")

    Window:Destroy()
end)
