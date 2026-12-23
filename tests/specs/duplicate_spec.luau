Test.case("duplicate control names in same tab are disambiguated with warning and SaveKey avoids collision", function()
    local Library = Mock.loadLibrary()
    local Window = Library:CreateWindow({ Name = "DupSpec", ClearDefaultTabs = true })
    local Tab = Window:CreateTab("Combat")

    local first = Tab:CreateToggle({ Name = "Enabled", Default = true })
    local second = Tab:CreateToggle({ Name = "Enabled", Default = false })

    Test.eq(first:GetValue(), true, "First duplicate toggle keeps its own state")
    Test.eq(second:GetValue(), false, "Second duplicate toggle keeps its own state")

    second:SetValue(true, true)
    first:SetValue(false, true)
    Test.eq(first:GetValue(), false)
    Test.eq(second:GetValue(), true)

    local foundDupWarn = false
    for _, w in ipairs(Mock.warnings) do
        if string.find(w, "Duplicate control name", 1, true) then
            foundDupWarn = true
            break
        end
    end
    Test.truthy(foundDupWarn, "Expected duplicate control warning")

    -- Explicit SaveKey prevents collision and emits no new warning
    local warnCountBefore = #Mock.warnings
    local k1 = Tab:CreateToggle({ Name = "Auto Attack", SaveKey = "MeleeAutoAttack", Default = true })
    local k2 = Tab:CreateToggle({ Name = "Auto Attack", SaveKey = "RangedAutoAttack", Default = false })
    Test.eq(#Mock.warnings, warnCountBefore, "Unique SaveKey must not warn")
    Test.eq(k1:GetValue(), true)
    Test.eq(k2:GetValue(), false)
end)
