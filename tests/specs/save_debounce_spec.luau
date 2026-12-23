Test.case("creating 50 toggles and updating values coalesces into at most 1 disk write", function()
    local Library = Mock.loadLibrary()
    local Window = Library:CreateWindow({ Name = "DebounceHub", ConfigName = "DebounceSpec", ClearDefaultTabs = true })
    local Tab = Window:CreateTab("Main", { Select = true })
    Mock.resetWriteCounters()

    local toggles = {}
    for i = 1, 50 do
        toggles[i] = Tab:CreateToggle({ Name = "Toggle_" .. i, Default = false })
    end
    for i = 1, 20 do
        toggles[i]:SetValue(true, true)
    end

    Test.eq(Mock.fs.writeCount, 0, "No synchronous disk writes should occur inside debounce window")
    Mock.advance(0.6)
    Test.eq(Mock.fs.writeCount, 1, "All 70 mutations must coalesce into exactly 1 disk write")

    Window:Destroy()
end)

Test.case("Library:SaveSettings and Destroy flush pending saves immediately without duplicate timer write", function()
    local Library = Mock.loadLibrary()
    local Window = Library:CreateWindow({ Name = "FlushHub", ConfigName = "FlushSpec", ClearDefaultTabs = true })
    local Tab = Window:CreateTab("Main", { Select = true })
    local tgl = Tab:CreateToggle({ Name = "FastToggle", Default = false })
    Mock.advance(0.6)
    Mock.resetWriteCounters()

    tgl:SetValue(true, true)
    Test.eq(Mock.fs.writeCount, 0)

    -- Explicit SaveSettings flushes immediately
    Test.eq(Library:SaveSettings(), true)
    Test.eq(Mock.fs.writeCount, 1, "Explicit SaveSettings flushes immediately")

    -- Letting debounce window pass must not write a second time
    Mock.advance(0.6)
    Test.eq(Mock.fs.writeCount, 1, "Timer expiry after explicit flush must not double-write")

    -- Pending change right before Destroy is flushed on Destroy
    tgl:SetValue(false, true)
    Test.eq(Mock.fs.writeCount, 1)
    Window:Destroy()
    Test.eq(Mock.fs.writeCount, 2, "Destroy must flush pending debounced save")
end)
