local Library = assert(
	loadstring(game:HttpGet("https://raw.githubusercontent.com/lphisv5/YanzHub-Library/main/library.lua")),
	"Failed to load YanzHub Library"
)()

assert(type(Library.GetIcons) == "function", "Library:GetIcons() is not available")
local AllIcons = Library:GetIcons()

local function copyText(text)
	local fn = setclipboard
		or toclipboard
		or set_clipboard
		or (type(Clipboard) == "table" and Clipboard.set)
		or (type(syn) == "table" and syn.write_clipboard)
	if type(fn) == "function" then
		return pcall(fn, text) == true
	end
	return false
end

local Window = Library:CreateWindow({
	Name = "Yanz Hub",
	Subtitle = "Icon Viewer (" .. #AllIcons .. ")",
	Theme = "Dark",
	Keybind = Enum.KeyCode.RightShift,
})

local Tab = Window:CreateTab("Icons", {
	Icon = "grid",
	Order = 1,
	Select = true,
})

local function onCopy(iconName)
	if copyText(iconName) then
		Window:Notify('Copied "' .. iconName .. '"', "Icon Copied", nil, iconName)
	else
		Window:Notify('Icon: "' .. iconName .. '"', "Icons", nil, iconName)
	end
end

if type(Tab.CreateIconGrid) == "function" then
	Tab:CreateIconGrid({
		Icons = AllIcons,
		OnClick = onCopy,
	})
else
	for _, iconName in ipairs(AllIcons) do
		Tab:CreateButton({
			Name = iconName,
			ButtonText = "Copy",
			Icon = iconName,
			Compact = true,
			Callback = function()
				onCopy(iconName)
			end,
		})
	end
end
