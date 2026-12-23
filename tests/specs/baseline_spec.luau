Test.case("public API controls, persistence, winter3d, keybinds, and dialog work", function()
    local Library = Mock.loadLibrary()
    Test.truthy(#Library:GetIcons() > 20, "Expected GetIcons() to return built-in icons")

    local Window = Library:CreateWindow({
        Name = "SpecHub",
        Author = "Tester",
        Theme = "Black",
        ClearDefaultTabs = true,
        ShowSupportedGames = false,
    })

    local Tab = Window:CreateTab("Main", { Icon = "general", Select = true })
    Mock.flush()

    local toggleCalls = {}
    local tgl = Tab:CreateToggle({
        Name = "Auto Farm",
        Default = false,
        Flag = "AutoFarmFlag",
        Callback = function(v) table.insert(toggleCalls, v) end,
    })
    Test.eq(tgl:GetValue(), false, "Initial toggle value")
    tgl:SetValue(true)
    Mock.flush()
    Test.eq(tgl:GetValue(), true, "Updated toggle value")
    Test.eq(#toggleCalls, 1, "Toggle callback count")
    Test.eq(Library:GetFlag("AutoFarmFlag"), tgl, "Flag lookup")

    local sldVal = nil
    local sld = Tab:CreateSlider({
        Name = "Speed",
        Min = 10,
        Max = 100,
        Default = 25,
        Increment = 5,
        Callback = function(v) sldVal = v end,
    })
    Test.eq(sld:GetValue(), 25)
    sld:SetValue(60)
    Mock.flush()
    Test.eq(sld:GetValue(), 60)
    Test.eq(sldVal, 60)

    local ddVal = nil
    local dd = Tab:CreateDropdown({
        Name = "Mode",
        Options = { "Fast", "Safe", "Stealth" },
        Default = "Safe",
        Callback = function(v) ddVal = v end,
    })
    Test.eq(dd:GetValue(), "Safe")
    dd:SetValue("Stealth")
    Mock.flush()
    Test.eq(dd:GetValue(), "Stealth")
    Test.eq(ddVal, "Stealth")

    local mdd = Tab:CreateDropdown({
        Name = "Targets",
        Multi = true,
        Options = { "Mobs", "Bosses", "Chests" },
        Default = { "Mobs" },
    })
    Test.eq(#mdd:GetSelectedList(), 1)
    mdd:SetValue({ "Bosses", "Chests" })
    Mock.flush()
    Test.eq(#mdd:GetSelectedList(), 2)

    local inp = Tab:CreateInput({
        Name = "Note",
        Default = "hello",
    })
    Test.eq(inp:GetValue(), "hello")
    inp:SetValue("world")
    Mock.flush()
    Test.eq(inp:GetValue(), "world")

    local kbFired = 0
    local kb = Tab:CreateKeybind({
        Name = "Dash",
        Default = Enum.KeyCode.F,
        Mode = "Toggle",
        Callback = function() kbFired = kbFired + 1 end,
    })
    Test.eq(kb:GetKey(), Enum.KeyCode.F)
    Mock.pressKey(Enum.KeyCode.F)
    Test.eq(kb:GetState(), true)
    Test.eq(kbFired, 1)

    local cp = Tab:CreateColorPicker({
        Name = "ESP Color",
        Default = "#FF0080",
    })
    Test.eq(cp:GetHex(), "#FF0080")
    cp:SetValue("#00FF40")
    Mock.flush()
    Test.eq(cp:GetHex(), "#00FF40")

    local lbl = Tab:CreateLabel("Initial label")
    Mock.flush()
    lbl:SetText("Updated label", "Sub")

    local para = Tab:CreateParagraph({ Title = "T", Content = "C" })
    Mock.flush()
    para:SetText("NewC", "NewT")

    Window:SetTheme("White")
    Window:SetTheme("Black")
    Test.eq(Library:SaveSettings(), true, "SaveSettings should succeed")

    local dlg = Window:Dialog({ Title = "Confirm", Content = "Proceed?" })
    Test.truthy(dlg and type(dlg.Close) == "function")
    dlg.Close()

    local unloaded = false
    Window:OnUnload(function() unloaded = true end)
    Window:Destroy()
    Test.eq(unloaded, true, "OnUnload should fire on Destroy")
end)
