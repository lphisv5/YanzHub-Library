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
	Subtitle = "Icon Viewer (" .. #AllIcons .. " Icons)",
	Theme = "Dark",
	Keybind = Enum.KeyCode.RightShift,
})

local Tab = Window:CreateTab("Icons", {
	Icon = "grid",
	Order = 1,
	Select = true,
})

local PER_PAGE = 40
local state = {
	query = "",
	filtered = AllIcons,
	page = 1,
	totalPages = math.max(1, math.ceil(#AllIcons / PER_PAGE)),
	ready = false,
}

local function buildPageOptions(list)
	local opts = {}
	local total = #list
	if total == 0 then
		opts[1] = { Label = "Page 1 (0 results)", Value = 1 }
		return opts, 1
	end
	local pages = math.ceil(total / PER_PAGE)
	for p = 1, pages do
		local s = (p - 1) * PER_PAGE + 1
		local e = math.min(p * PER_PAGE, total)
		opts[p] = { Label = string.format("Page %d (%d-%d)", p, s, e), Value = p }
	end
	return opts, pages
end

local function copyIcon(iconName)
	if copyText(iconName) then
		Window:Notify('Copied "' .. iconName .. '" to clipboard.', "Icon Copied", nil, iconName)
	else
		Window:Notify('Icon: "' .. iconName .. '" (clipboard unsupported)', "Icons", nil, iconName)
	end
end

local SearchBox
local PageDropdown
local baseCount = 0
local sectionItem
local setPage

local function rebuildRows()
	for i = #Tab.Items, baseCount + 1, -1 do
		Tab.Items[i] = nil
	end

	local total = #state.filtered
	if total == 0 then
		sectionItem.section = string.format('No match "%s" (%d)', state.query, #AllIcons)
		Tab.Items[#Tab.Items + 1] = {
			title = "No matching icons found",
			description = "Click to reset filter",
			buttonLabel = "Reset",
			icon = "refresh",
			onClick = function()
				state.query = ""
				state.filtered = AllIcons
				local opts, pages = buildPageOptions(state.filtered)
				state.totalPages = pages
				state.page = 1
				rebuildRows()
				SearchBox:SetValue("", true)
				PageDropdown:SetOptions(opts, false)
			end,
		}
		return
	end

	local s = (state.page - 1) * PER_PAGE + 1
	local e = math.min(state.page * PER_PAGE, total)
	sectionItem.section = (state.query ~= "")
		and string.format('"%s" • %d-%d / %d', state.query, s, e, total)
		or string.format('Icons • %d-%d / %d (P%d/%d)', s, e, total, state.page, state.totalPages)

	for i = s, e do
		local iconName = state.filtered[i]
		Tab.Items[#Tab.Items + 1] = {
			title = iconName,
			description = "",
			buttonLabel = "Copy",
			icon = iconName,
			compact = true,
			onClick = function()
				copyIcon(iconName)
			end,
		}
	end

	if state.totalPages > 1 then
		Tab.Items[#Tab.Items + 1] = {
			title = "Previous Page",
			description = "",
			buttonLabel = "Prev",
			icon = "chevron_left",
			compact = true,
			onClick = function()
				setPage(state.page > 1 and (state.page - 1) or state.totalPages)
			end,
		}
		Tab.Items[#Tab.Items + 1] = {
			title = "Next Page",
			description = "",
			buttonLabel = "Next",
			icon = "chevron_right",
			compact = true,
			onClick = function()
				setPage(state.page < state.totalPages and (state.page + 1) or 1)
			end,
		}
	end
end

setPage = function(targetPage)
	state.page = math.clamp(math.floor(tonumber(targetPage) or 1), 1, state.totalPages)
	rebuildRows()
	PageDropdown:SetValue(state.page, true)
end

SearchBox = Tab:CreateInput({
	Name = "Search Icons",
	Placeholder = "Filter name + Enter (empty = all)",
	Save = false,
	Callback = function(text)
		local q = string.lower((tostring(text or ""):gsub("^%s*(.-)%s*$", "%1")))
		if q == state.query then
			return
		end
		state.query = q
		if q == "" then
			state.filtered = AllIcons
		else
			local matches = {}
			for _, name in ipairs(AllIcons) do
				if string.find(string.lower(name), q, 1, true) then
					matches[#matches + 1] = name
				end
			end
			state.filtered = matches
		end
		local opts, pages = buildPageOptions(state.filtered)
		state.totalPages = pages
		state.page = 1
		rebuildRows()
		PageDropdown:SetOptions(opts, false)
	end,
})

local initOpts, initPages = buildPageOptions(state.filtered)
state.totalPages = initPages

PageDropdown = Tab:CreateDropdown({
	Name = "Page",
	Options = initOpts,
	Default = 1,
	Callback = function(val)
		if not state.ready then
			return
		end
		local target = math.clamp(math.floor(tonumber(val) or 1), 1, state.totalPages)
		if target ~= state.page then
			setPage(target)
		end
	end,
})

Tab:CreateSection("Icons")
baseCount = #Tab.Items
sectionItem = Tab.Items[baseCount]

local startPage = math.clamp(math.floor(tonumber(PageDropdown:GetValue()) or 1), 1, state.totalPages)
state.ready = true
setPage(startPage)
