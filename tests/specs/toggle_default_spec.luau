Test.case("newly added toggle with Default = true starts true even when v5 settings file exists", function()
    local Library = Mock.loadLibrary()

    -- First session: user turns ToggleA off and saves
    local w1 = Library:CreateWindow({ Name = "DefHub", ConfigName = "DefSpec", ClearDefaultTabs = true })
    local t1 = w1:CreateTab("Main")
    local tglA1 = t1:CreateToggle({ Name = "ToggleA", Default = true })
    Test.eq(tglA1:GetValue(), true, "Fresh session honors Default = true")
    tglA1:SetValue(false, true)
    Library:SaveSettings()
    w1:Destroy()

    -- Second session: ToggleA stays false from save, while newly added ToggleB honors Default = true
    local w2 = Library:CreateWindow({ Name = "DefHub", ConfigName = "DefSpec", ClearDefaultTabs = true })
    local t2 = w2:CreateTab("Main")
    local tglA2 = t2:CreateToggle({ Name = "ToggleA", Default = true })
    local tglB2 = t2:CreateToggle({ Name = "ToggleB", Default = true })
    Test.eq(tglA2:GetValue(), false, "Saved false toggle must remain false")
    Test.eq(tglB2:GetValue(), true, "New toggle absent from v5 file must honor Default = true")
    w2:Destroy()
end)

Test.case("legacy schema v4 settings file migrates cleanly to v5", function()
    -- Seed a v4 JSON file where ToggleOn is true and ToggleOff was omitted (off in v4)
    writefile("YanzHub/LegacyV4.json", '{"Version":4,"Toggles":{"Main:ToggleOn":true},"UI":{"Theme":"White"}}')

    local Library = Mock.loadLibrary()
    local w1 = Library:CreateWindow({ Name = "LegacyHub", ConfigName = "LegacyV4", ClearDefaultTabs = true })
    local t1 = w1:CreateTab("Main")
    local tOn = t1:CreateToggle({ Name = "ToggleOn", Default = false })
    local tOff = t1:CreateToggle({ Name = "ToggleOff", Default = true })

    Test.eq(tOn:GetValue(), true, "v4 true toggle restored")
    Test.eq(tOff:GetValue(), false, "v4 omitted toggle stays false on migration load")
    Library:SaveSettings()
    w1:Destroy()

    -- File is now upgraded to v5; adding a brand-new ToggleNew honors Default = true
    local w2 = Library:CreateWindow({ Name = "LegacyHub", ConfigName = "LegacyV4", ClearDefaultTabs = true })
    local t2 = w2:CreateTab("Main")
    local tOn2 = t2:CreateToggle({ Name = "ToggleOn", Default = false })
    local tOff2 = t2:CreateToggle({ Name = "ToggleOff", Default = true })
    local tNew = t2:CreateToggle({ Name = "ToggleNew", Default = true })

    Test.eq(tOn2:GetValue(), true)
    Test.eq(tOff2:GetValue(), false)
    Test.eq(tNew:GetValue(), true, "After v5 upgrade, newly introduced toggles honor Default = true")
    w2:Destroy()
end)
