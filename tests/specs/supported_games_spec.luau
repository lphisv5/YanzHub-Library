Test.case("ShowSupportedGames = false hides Supported Games sidebar button", function()
    local Library = Mock.loadLibrary()
    local Window = Library:CreateWindow({
        Name = "NoGamesHub",
        ClearDefaultTabs = true,
        ShowSupportedGames = false,
    })
    Window:CreateTab("Main")
    Mock.flush()

    local navScroll = game:GetService("CoreGui").YanzHubUI.MainFrame:FindFirstChild("NavScroll", true)
    local gamesBtn = navScroll:FindFirstChild("Nav_Supported Games")
    Test.truthy(gamesBtn, "Supported Games nav button exists")
    Test.eq(gamesBtn.Visible, false, "ShowSupportedGames = false must hide Supported Games button")
end)

Test.case("ShowSupportedGames defaults to visible when omitted or true", function()
    local Library = Mock.loadLibrary()
    local Window = Library:CreateWindow({
        Name = "WithGamesHub",
        ClearDefaultTabs = true,
    })
    Window:CreateTab("Main")
    Mock.flush()

    local navScroll = game:GetService("CoreGui").YanzHubUI.MainFrame:FindFirstChild("NavScroll", true)
    local gamesBtn = navScroll:FindFirstChild("Nav_Supported Games")
    Test.truthy(gamesBtn, "Supported Games nav button exists")
    Test.eq(gamesBtn.Visible, true, "ShowSupportedGames should default to visible")
end)
