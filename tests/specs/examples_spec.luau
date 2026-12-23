Test.case("examples.lua executes cleanly end-to-end", function()
    Mock.runExamples()
    Mock.flush()

    local coreGui = game:GetService("CoreGui")
    local screenGui = coreGui:FindFirstChild("YanzHubUI")
    Test.truthy(screenGui, "Expected YanzHubUI ScreenGui in CoreGui")
    Test.truthy(screenGui:FindFirstChild("MainFrame"), "Expected MainFrame inside YanzHubUI")
end)

Test.case("all interactive buttons in examples.lua run without errors", function()
    Mock.runExamples()
    Mock.flush()

    local coreGui = game:GetService("CoreGui")
    local screenGui = coreGui:FindFirstChild("YanzHubUI")
    local mainFrame = screenGui:FindFirstChild("MainFrame")
    local navScroll = mainFrame:FindFirstChild("NavScroll", true)
    local pageScroll = mainFrame:FindFirstChild("PageScroll", true)
    Test.truthy(navScroll and pageScroll, "Expected NavScroll and PageScroll")

    -- Click through non-destructive tabs and trigger buttons
    for _, navChild in ipairs(navScroll:GetChildren()) do
        if navChild:IsA("TextButton") and navChild.Visible and navChild.Name ~= "Nav_Lifecycle" then
            Mock.click(navChild)
            Mock.flush()
            for _, row in ipairs(pageScroll:GetChildren()) do
                if row:IsA("TextButton") and row.Visible and not string.find(row.Name, "Destroy", 1, true) then
                    Mock.click(row)
                    Mock.flush()
                end
            end
        end
    end
end)
