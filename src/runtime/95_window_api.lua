-- [ RUNTIME SETTINGS & WINDOW CONTROLLER ]
local function ResetRuntimeSettings()
    table.clear(toggleStates)
    table.clear(pendingSavedToggleStates)
    table.clear(dropdownStore.values)
    table.clear(dropdownStore.pending)
    table.clear(ConfigStore.sliders)
    table.clear(ConfigStore.pendingSliders)
    table.clear(ConfigStore.inputs)
    table.clear(ConfigStore.pendingInputs)
    table.clear(ConfigStore.keybinds)
    table.clear(ConfigStore.pendingKeybinds)
    table.clear(ConfigStore.colors)
    table.clear(ConfigStore.pendingColors)

    windowToggleKey = Enum.KeyCode.RightShift
    if UI.KeybindHintLabel then UI.KeybindHintLabel.Text = windowToggleKey.Name end
    SetTransparentBackground(false, true)
    SetNotificationsDisabled(false, true)
    if Winter3D then
        Winter3D.SetSnowBankEnabled(false, true)
        Winter3D.SetSnowfallEnabled(false, true)
        Winter3D.SetSnowmanEnabled(false, true)
        Winter3D.SetSnowBorderEnabled(false, true)
    end
    ApplyTheme("Black", false, true)
    if FlushSave then FlushSave() end
    ShowNotification("All saved settings have been reset to defaults.", "Settings", THEME.Success)
    return true
end

local function GetRuntimeSettingsStatus()
    return {
        Version = YANZHUB_SCHEMA_VERSION,
        LibraryVersion = YANZHUB_VERSION,
        ApiVersion = YANZHUB_API_VERSION,
        ConfigName = Assets.CONFIG_NAME ~= "" and Assets.CONFIG_NAME or nil,
        File = Assets.SETTINGS_FILE,
        CanRead = type(Assets.readfile) == "function",
        CanWrite = type(Assets.writefile) == "function",
        SessionCacheAvailable = type(executionEnv) == "table",
        Theme = currentThemeName,
        ToggleKey = windowToggleKey.Name,
        Active = not isRuntimeDestroyed,
    }
end

local function refreshApiTab(tabName)
    if ScheduleRender then
        ScheduleRender(tabName)
    elseif activePage == tabName then
        RenderCurrentPage(UI.SearchInput.Text, { preserveScroll = true })
    end
end

local BuiltWindow = (function(options)
    options = type(options) == "table" and options or {}

    local showSupportedGames = options.ShowSupportedGames ~= false

    if not showDemoTabs then
        UI.PageTitleLabel.Text = "Welcome"
        UI.ActiveTabHeaderLabel.Text = options.Name or "My Hub"
    end

    if navGamesItem and navGamesItem.Button then
        navGamesItem.Button.Visible = showSupportedGames
    end
    if not showSupportedGames then
        if isGamesPanelOpen and ToggleGamesPanel then
            ToggleGamesPanel(false)
        end
        if RegisteredTabs.General and type(RegisteredTabs.General.Items) == "table" then
            for i = #RegisteredTabs.General.Items, 1, -1 do
                if RegisteredTabs.General.Items[i].title == "Supported games" then
                    table.remove(RegisteredTabs.General.Items, i)
                end
            end
        end
    end

    if type(options.Name) == "string" and options.Name ~= "" then
        UI.BrandTitle.Text = options.Name
        UI.PillText.Text = options.Name
    end

    if type(options.Logo) == "string" and options.Logo ~= "" then
        Assets.SetAllHubLogos(options.Logo)
    end

    if type(options.Author) == "string" then
        UI.BrandAuthor.Text = options.Author
    elseif type(options.Subtitle) == "string" then
        UI.BrandAuthor.Text = options.Subtitle
    end

    if typeof(options.Size) == "UDim2" then
        savedWindowSize = options.Size
        UI.MainFrame.Size = options.Size
    end

    local savedUIPrefs = type(loadedSettings.UI) == "table" and loadedSettings.UI or {}

    if savedUIPrefs.ToggleKey == nil and typeof(options.Keybind) == "EnumItem" and options.Keybind.EnumType == Enum.KeyCode then
        windowToggleKey = options.Keybind
        UI.KeybindHintLabel.Text = options.Keybind.Name
    end

    if savedUIPrefs.Theme == nil and type(options.Theme) == "string" and THEMES[options.Theme] then
        ApplyTheme(options.Theme, false, true)
    end

    if options.HidePlayerProfile == true then
        UI.ProfileCard.Visible = false
    end

    local window = {
        Name = options.Name or "My Hub",
    }

    function window:SetTitle(title)
        assert(type(title) == "string" and title ~= "", "SetTitle expects a non-empty string")
        self.Name = title
        UI.BrandTitle.Text = title
        UI.PillText.Text = title
        UI.ActiveTabHeaderLabel.Text = activePage and activePage or title
    end

    function window:SetLogo(assetOrUrl)
        assert(type(assetOrUrl) == "string" and assetOrUrl ~= "", "SetLogo expects a non-empty asset ID or URL")
        Assets.SetAllHubLogos(assetOrUrl)
    end

    function window:SetSubtitle(subtitle)
        assert(type(subtitle) == "string", "SetSubtitle expects a string")
        UI.BrandAuthor.Text = subtitle
    end

    function window:SetTheme(themeName)
        assert(type(themeName) == "string" and THEMES[themeName] ~= nil, "Unknown theme: " .. tostring(themeName))
        ApplyTheme(themeName, true)
    end

    function window:SaveConfig(profileName)
        return SaveConfigProfile(profileName)
    end

    function window:LoadConfig(profileName, silent)
        return LoadConfigProfile(profileName, silent)
    end

    function window:DeleteConfig(profileName)
        return DeleteConfigProfile(profileName)
    end

    function window:ListConfigs()
        return ListConfigProfiles()
    end

    function window:Notify(message, title, accentColor, iconName)
        if type(message) == "table" then
            local opts = message
            ShowNotification(
                tostring(opts.Message or opts.Content or opts.Description or ""),
                opts.Title or self.Name,
                opts.Color or opts.AccentColor or THEME.Accent,
                opts.Icon
            )
            return
        end
        ShowNotification(
            tostring(message or ""),
            title or self.Name,
            accentColor or THEME.Accent,
            iconName
        )
    end

    function window:Dialog(dialogOptions)
        return ShowModalDialog(dialogOptions)
    end

    function window:OnUnload(callback)
        assert(type(callback) == "function", "OnUnload expects a function")
        table.insert(unloadCallbacks, WrapCallback("OnUnload", self.Name, callback))
        return self
    end

    function window:SelectTab(tabName)
        assert(RegisteredTabs[tabName], "Unknown tab: " .. tostring(tabName))
        ShowPage(tabName)
    end

    function window:GetTab(tabName)
        return self.Tabs and self.Tabs[tabName] or nil
    end

    function window:RemoveTab(tabName)
        local targetTab = self.Tabs and self.Tabs[tabName] or nil
        if targetTab and type(targetTab.Remove) == "function" then
            return targetTab:Remove()
        end
        return false
    end

    function window:CreateTab(tabName, tabOptions)
        assert(type(tabName) == "string" and tabName ~= "", "CreateTab expects a tab name")
        assert(not RegisteredTabs[tabName], "Tab already exists: " .. tabName)

        tabOptions = type(tabOptions) == "table" and tabOptions or {}

        local tabConfig = {
            Name = tabName,
            Icon = tabOptions.Icon or "general",
            Group = "Modules",
            Order = tonumber(tabOptions.Order) or (#navItems + 2),
            Items = {},
        }

        RegisteredTabs[tabName] = tabConfig
        if modulesSectionLabel then
            modulesSectionLabel.Visible = true
        end

        local navItem = CreateNavItem(tabName, tabConfig.Icon, tabConfig.Order)
        table.insert(navItems, navItem)

        navItem.Button.MouseButton1Click:Connect(function()
            ShowPage(tabName)
        end)

        local tabStateKeys = {}
        local tabFlags = {}
        local tabKeybindEntries = {}

        local function attachControlLifecycle(control, item, controlOptions, stateKey, kind)
            if type(controlOptions) == "table" then
                if controlOptions.Visible == false then
                    item.hidden = true
                end
                if controlOptions.Locked == true then
                    item.locked = true
                    if type(controlOptions.LockReason) == "string" and controlOptions.LockReason ~= "" then
                        item.lockReason = controlOptions.LockReason
                    end
                end
                local flag = controlOptions.Flag
                if type(flag) == "string" and flag ~= "" then
                    ConfigStore.flags[flag] = control
                    table.insert(tabFlags, { name = flag, control = control })
                end
            end
            if type(stateKey) == "string" and kind ~= nil then
                controlsByKey[stateKey] = {
                    kind = kind,
                    control = control,
                    item = item,
                }
                table.insert(tabStateKeys, stateKey)
            end

            function control:SetVisible(visible)
                local shouldHide = (visible == false)
                if item.hidden == shouldHide then
                    return self
                end
                item.hidden = shouldHide
                refreshApiTab(tabName)
                return self
            end

            function control:IsVisible()
                return item.hidden ~= true
            end

            function control:SetLocked(locked, reason)
                item.locked = (locked == true)
                item.lockReason = (item.locked and type(reason) == "string" and reason ~= "") and reason or nil
                if type(item._syncLock) == "function" then
                    item._syncLock()
                else
                    refreshApiTab(tabName)
                end
                return self
            end

            function control:IsLocked()
                return item.locked == true
            end

            return control
        end

        local tab = {
            Name = tabName,
            Items = tabConfig.Items,
        }

        function tab:CreateSection(sectionName)
            assert(type(sectionName) == "string" and sectionName ~= "", "CreateSection expects a title")
            table.insert(tabConfig.Items, {
                section = sectionName,
            })
            refreshApiTab(tabName)
            return self
        end

        function tab:CreateDivider()
            table.insert(tabConfig.Items, {
                divider = true,
            })
            refreshApiTab(tabName)
            return self
        end

        function tab:CreateButton(controlOptions)
            assert(type(controlOptions) == "table", "CreateButton expects an options table")

            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Button Name is required")

            local rawCallback = controlOptions.Callback or controlOptions.callback
            assert(rawCallback == nil or type(rawCallback) == "function", "Button Callback must be a function")
            local callback = WrapCallback("Button", title, rawCallback)

            local item = {
                Name = title,
                title = title,
                description = controlOptions.Description or "",
                buttonLabel = controlOptions.ButtonText or controlOptions.Label,
                icon = controlOptions.Icon or controlOptions.icon,
                compact = controlOptions.Compact == true,
                onClick = function()
                    if callback then
                        callback()
                    end
                end,
            }

            attachControlLifecycle(item, item, controlOptions, nil, nil)
            function item:Fire()
                if item.locked ~= true and callback then
                    callback()
                end
            end

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            return item
        end

        function tab:CreateDropdown(controlOptions)
            assert(type(controlOptions) == "table", "CreateDropdown expects an options table")

            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Dropdown Name is required")

            local sourceOptions = controlOptions.Options or controlOptions.options
            assert(type(sourceOptions) == "table" and #sourceOptions > 0, "Dropdown Options must be a non-empty array")

            local rawCallback = controlOptions.Callback or controlOptions.callback
            assert(rawCallback == nil or type(rawCallback) == "function", "Dropdown Callback must be a function")
            local callback = WrapCallback("Dropdown", title, rawCallback)

            local isMulti = controlOptions.Multi == true
            local stateKey = AllocateStateKey(tabName, title, controlOptions.SaveKey)
            local savedDropdownVal = dropdownStore.pending[stateKey]
            if savedDropdownVal == nil then
                savedDropdownVal = dropdownStore.values[stateKey]
            end

            local function parseOptions(srcList)
                local list = {}
                for index, option in ipairs(srcList) do
                    local entry
                    if type(option) == "table" then
                        entry = {
                            label = tostring(option.Name or option.Label or option.label or option.Value or option.value or ""),
                            value = option.Value ~= nil and option.Value or (option.value ~= nil and option.value or option.Name or option.Label or option.label),
                        }
                    else
                        entry = {label = tostring(option), value = option}
                    end
                    assert(entry.value ~= nil, "Dropdown option values cannot be nil")
                    list[index] = entry
                end
                return list
            end

            local options = parseOptions(sourceOptions)
            local item
            local restoredFromSave = false

            if isMulti then
                local selectedMap = {}
                local function applyMultiSource(src)
                    table.clear(selectedMap)
                    if type(src) ~= "table" then return end
                    local lookup = {}
                    for k, v in pairs(src) do
                        if type(k) == "number" then
                            lookup[v] = true
                        elseif v == true then
                            lookup[k] = true
                        end
                    end
                    for _, entry in ipairs(options) do
                        if lookup[entry.value] or lookup[entry.label] then
                            selectedMap[entry.value] = true
                        end
                    end
                end

                if type(savedDropdownVal) == "table" then
                    applyMultiSource(savedDropdownVal)
                    restoredFromSave = true
                elseif type(controlOptions.Default) == "table" then
                    applyMultiSource(controlOptions.Default)
                end

                local function getSelectedList()
                    local arr = {}
                    for _, entry in ipairs(options) do
                        if selectedMap[entry.value] then
                            table.insert(arr, entry.value)
                        end
                    end
                    return arr
                end

                local function recordMulti()
                    local saveArr = {}
                    for _, entry in ipairs(options) do
                        if selectedMap[entry.value] then
                            local vt = type(entry.value)
                            table.insert(saveArr, (vt == "string" or vt == "number" or vt == "boolean") and entry.value or entry.label)
                        end
                    end
                    dropdownStore.values[stateKey] = saveArr
                    dropdownStore.pending[stateKey] = nil
                end

                recordMulti()
                item = {
                    title = title,
                    description = controlOptions.Description or "",
                    dropdown = options,
                    multi = true,
                    selectedMap = selectedMap,
                    stateKey = stateKey,
                    onSelect = callback,
                }
                table.insert(tabConfig.Items, item)
                refreshApiTab(tabName)
                if restoredFromSave and callback then
                    task.defer(callback, selectedMap, getSelectedList())
                end

                local flag = controlOptions.Flag
                local control = {Name = title, Flag = flag, StateKey = stateKey}
                attachControlLifecycle(control, item, controlOptions, stateKey, "multi_dropdown")
                function control:GetValue()
                    return item.selectedMap
                end
                function control:GetSelectedList()
                    return getSelectedList()
                end
                function control:SetValue(valuesTable, silent)
                    applyMultiSource(valuesTable)
                    recordMulti()
                    if SaveSettings then SaveSettings() end
                    SyncItem(item)
                    if not silent and callback then
                        task.spawn(callback, item.selectedMap, getSelectedList())
                    end
                    return true
                end
                function control:SetOptions(newOptions, preserveValue)
                    assert(type(newOptions) == "table" and #newOptions > 0, "SetOptions expects a non-empty array")
                    local prev = {}
                    if preserveValue ~= false then
                        for k, v in pairs(item.selectedMap) do prev[k] = v end
                    end
                    options = parseOptions(newOptions)
                    item.dropdown = options
                    applyMultiSource(prev)
                    recordMulti()
                    if SaveSettings then SaveSettings() end
                    refreshApiTab(tabName)
                end
                return control
            else
                local selectedValue = controlOptions.Default
                local selectedLabel = nil

                if savedDropdownVal ~= nil and type(savedDropdownVal) ~= "table" then
                    for _, entry in ipairs(options) do
                        if entry.value == savedDropdownVal or entry.label == savedDropdownVal then
                            selectedValue = entry.value
                            selectedLabel = entry.label
                            restoredFromSave = true
                            break
                        end
                    end
                end

                if selectedLabel == nil then
                    for _, entry in ipairs(options) do
                        if selectedValue ~= nil and entry.value == selectedValue then
                            selectedLabel = entry.label
                            break
                        end
                    end
                end

                if selectedLabel == nil then
                    selectedValue = options[1].value
                    selectedLabel = options[1].label
                end

                local function recordDropdownState(val, lbl)
                    local vt = type(val)
                    dropdownStore.values[stateKey] = (vt == "string" or vt == "number" or vt == "boolean") and val or lbl
                    dropdownStore.pending[stateKey] = nil
                end

                recordDropdownState(selectedValue, selectedLabel)

                item = {
                    title = title,
                    description = controlOptions.Description or "",
                    dropdown = options,
                    selectedValue = selectedValue,
                    selectedLabel = selectedLabel,
                    stateKey = stateKey,
                    onSelect = callback,
                }

                table.insert(tabConfig.Items, item)
                refreshApiTab(tabName)
                if restoredFromSave and callback then
                    task.defer(callback, selectedValue)
                end

                local flag = controlOptions.Flag
                local control = {Name = title, Flag = flag, StateKey = stateKey}
                attachControlLifecycle(control, item, controlOptions, stateKey, "dropdown")
                function control:GetValue()
                    return item.selectedValue
                end
                function control:SetValue(value, silent)
                    for _, option in ipairs(item.dropdown) do
                        if option.value == value then
                            item.selectedValue = option.value
                            item.selectedLabel = option.label
                            recordDropdownState(option.value, option.label)
                            if SaveSettings then SaveSettings() end
                            SyncItem(item)
                            if not silent and callback then
                                task.spawn(callback, option.value)
                            end
                            return true
                        end
                    end
                    return false
                end
                function control:SetOptions(newOptions, preserveValue)
                    assert(type(newOptions) == "table" and #newOptions > 0, "SetOptions expects a non-empty array")
                    local previousValue = item.selectedValue
                    local rebuilt = parseOptions(newOptions)
                    item.dropdown = rebuilt
                    local keep = false
                    if preserveValue ~= false then
                        for _, option in ipairs(rebuilt) do
                            if option.value == previousValue then
                                keep = true
                                item.selectedValue = option.value
                                item.selectedLabel = option.label
                                break
                            end
                        end
                    end
                    if not keep then
                        item.selectedValue = rebuilt[1].value
                        item.selectedLabel = rebuilt[1].label
                        recordDropdownState(item.selectedValue, item.selectedLabel)
                        if SaveSettings then SaveSettings() end
                    end
                    refreshApiTab(tabName)
                end
                return control
            end
        end

        function tab:CreateSlider(controlOptions)
            assert(type(controlOptions) == "table", "CreateSlider expects an options table")
            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Slider Name is required")

            local minVal = tonumber(controlOptions.Min) or 0
            local maxVal = tonumber(controlOptions.Max) or 100
            if maxVal <= minVal then maxVal = minVal + 1 end
            local step = tonumber(controlOptions.Increment or controlOptions.Step) or 1
            if step <= 0 then step = 1 end

            local rawCallback = controlOptions.Callback or controlOptions.callback
            assert(rawCallback == nil or type(rawCallback) == "function", "Slider Callback must be a function")
            local callback = WrapCallback("Slider", title, rawCallback)

            local stateKey = AllocateStateKey(tabName, title, controlOptions.SaveKey)
            local savedVal = ConfigStore.pendingSliders[stateKey]
            if savedVal == nil then savedVal = ConfigStore.sliders[stateKey] end

            local initialVal = tonumber(controlOptions.Default) or minVal
            local restored = false
            if controlOptions.Save ~= false and type(savedVal) == "number" then
                initialVal = savedVal
                restored = true
            end
            initialVal = math.clamp(initialVal, minVal, maxVal)

            if controlOptions.Save ~= false then
                ConfigStore.sliders[stateKey] = initialVal
                ConfigStore.pendingSliders[stateKey] = nil
            end

            local item = {
                title = title,
                description = controlOptions.Description or "",
                slider = true,
                min = minVal,
                max = maxVal,
                increment = step,
                suffix = tostring(controlOptions.Suffix or ""),
                live = controlOptions.Live ~= false,
                save = controlOptions.Save ~= false,
                value = initialVal,
                stateKey = stateKey,
                onChange = callback,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            if restored and callback then
                task.defer(callback, initialVal)
            end

            local flag = controlOptions.Flag
            local control = {Name = title, Flag = flag, StateKey = stateKey}
            attachControlLifecycle(control, item, controlOptions, stateKey, "slider")
            function control:GetValue()
                return item.value
            end
            function control:SetValue(newVal, silent)
                local num = tonumber(newVal)
                if not num then return false end
                num = math.clamp(num, item.min, item.max)
                item.value = num
                if item.save then
                    ConfigStore.sliders[stateKey] = num
                    ConfigStore.pendingSliders[stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                SyncItem(item)
                if not silent and callback then
                    task.spawn(callback, num)
                end
                return true
            end
            function control:SetRange(newMin, newMax)
                assert(type(newMin) == "number" and type(newMax) == "number" and newMax > newMin, "Invalid slider range")
                item.min = newMin
                item.max = newMax
                item.value = math.clamp(item.value, newMin, newMax)
                SyncItem(item)
            end
            return control
        end

        function tab:CreateInput(controlOptions)
            assert(type(controlOptions) == "table", "CreateInput expects an options table")
            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Input Name is required")

            local rawCallback = controlOptions.Callback or controlOptions.callback
            assert(rawCallback == nil or type(rawCallback) == "function", "Input Callback must be a function")
            local callback = WrapCallback("Input", title, rawCallback)

            local stateKey = AllocateStateKey(tabName, title, controlOptions.SaveKey)
            local savedVal = ConfigStore.pendingInputs[stateKey]
            if savedVal == nil then savedVal = ConfigStore.inputs[stateKey] end

            local initialVal = tostring(controlOptions.Default or "")
            local restored = false
            if controlOptions.Save ~= false and type(savedVal) == "string" then
                initialVal = savedVal
                restored = true
            end

            if controlOptions.Save ~= false then
                ConfigStore.inputs[stateKey] = initialVal
                ConfigStore.pendingInputs[stateKey] = nil
            end

            local item = {
                title = title,
                description = controlOptions.Description or "",
                input = true,
                placeholder = controlOptions.Placeholder or "Type here...",
                numeric = controlOptions.Numeric == true,
                clearOnFocus = controlOptions.ClearOnFocus == true,
                triggerOnChanged = controlOptions.TriggerOnChanged == true,
                save = controlOptions.Save ~= false,
                value = initialVal,
                stateKey = stateKey,
                onChange = callback,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            if restored and initialVal ~= "" and callback then
                task.defer(callback, initialVal, false)
            end

            local flag = controlOptions.Flag
            local control = {Name = title, Flag = flag, StateKey = stateKey}
            attachControlLifecycle(control, item, controlOptions, stateKey, "input")
            function control:GetValue()
                return item.value
            end
            function control:SetValue(text, silent)
                local val = tostring(text or "")
                item.value = val
                if item.save then
                    ConfigStore.inputs[stateKey] = val
                    ConfigStore.pendingInputs[stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                SyncItem(item)
                if not silent and callback then
                    task.spawn(callback, val, false)
                end
            end
            function control:SetPlaceholder(placeholder)
                item.placeholder = tostring(placeholder or "")
                SyncItem(item)
            end
            return control
        end

        function tab:CreateKeybind(controlOptions)
            assert(type(controlOptions) == "table", "CreateKeybind expects an options table")
            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Keybind Name is required")

            local rawCallback = controlOptions.Callback or controlOptions.callback
            local rawOnChanged = controlOptions.OnChanged or controlOptions.onChanged
            assert(rawCallback == nil or type(rawCallback) == "function", "Keybind Callback must be a function")
            assert(rawOnChanged == nil or type(rawOnChanged) == "function", "Keybind OnChanged must be a function")
            local callback = WrapCallback("Keybind", title, rawCallback)
            local onChanged = WrapCallback("Keybind.OnChanged", title, rawOnChanged)

            local stateKey = AllocateStateKey(tabName, title, controlOptions.SaveKey)
            local savedKeyName = ConfigStore.pendingKeybinds[stateKey]
            if savedKeyName == nil then savedKeyName = ConfigStore.keybinds[stateKey] end

            local resolvedKey = nil
            if typeof(controlOptions.Default) == "EnumItem" and controlOptions.Default.EnumType == Enum.KeyCode then
                resolvedKey = controlOptions.Default
            elseif type(controlOptions.Default) == "string" then
                resolvedKey = ResolveKeyCodeByName(controlOptions.Default)
            end

            if controlOptions.Save ~= false and type(savedKeyName) == "string" then
                resolvedKey = if savedKeyName == "None" then nil else ResolveKeyCodeByName(savedKeyName)
            end

            if controlOptions.Save ~= false then
                ConfigStore.keybinds[stateKey] = resolvedKey and resolvedKey.Name or "None"
                ConfigStore.pendingKeybinds[stateKey] = nil
            end

            local mode = controlOptions.Mode or "Press"
            local kbEntry = {
                stateKey = stateKey,
                keyCode = resolvedKey,
                mode = mode,
                active = false,
                onTrigger = callback,
                onChanged = onChanged,
                syncVisual = nil,
                item = nil,
            }
            table.insert(ConfigStore.customKeybinds, kbEntry)
            table.insert(tabKeybindEntries, kbEntry)

            local item = {
                title = title,
                description = controlOptions.Description or ("Mode: " .. mode .. " • Click to rebind"),
                customKeybind = kbEntry,
                save = controlOptions.Save ~= false,
                stateKey = stateKey,
            }
            kbEntry.item = item

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)

            local flag = controlOptions.Flag
            local control = {Name = title, Flag = flag, StateKey = stateKey}
            attachControlLifecycle(control, item, controlOptions, stateKey, "keybind")
            function control:GetKey()
                return kbEntry.keyCode
            end
            function control:GetState()
                return kbEntry.active == true
            end
            function control:SetKey(keyOrName, silent)
                local newKey = nil
                if typeof(keyOrName) == "EnumItem" and keyOrName.EnumType == Enum.KeyCode then
                    newKey = keyOrName
                elseif type(keyOrName) == "string" then
                    newKey = ResolveKeyCodeByName(keyOrName)
                end
                kbEntry.keyCode = newKey
                if item.save then
                    ConfigStore.keybinds[stateKey] = newKey and newKey.Name or "None"
                    ConfigStore.pendingKeybinds[stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                if type(kbEntry.syncVisual) == "function" then
                    kbEntry.syncVisual()
                end
                if not silent and onChanged then
                    task.spawn(onChanged, newKey)
                end
            end
            return control
        end

        function tab:CreateColorPicker(controlOptions)
            assert(type(controlOptions) == "table", "CreateColorPicker expects an options table")
            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "ColorPicker Name is required")

            local rawCallback = controlOptions.Callback or controlOptions.callback
            assert(rawCallback == nil or type(rawCallback) == "function", "ColorPicker Callback must be a function")
            local callback = WrapCallback("ColorPicker", title, rawCallback)

            local stateKey = AllocateStateKey(tabName, title, controlOptions.SaveKey)
            local savedHex = ConfigStore.pendingColors[stateKey]
            if savedHex == nil then savedHex = ConfigStore.colors[stateKey] end

            local initialColor = (typeof(controlOptions.Default) == "Color3") and controlOptions.Default
                or HexToColor3(controlOptions.Default)
                or Color3.fromRGB(255, 255, 255)
            local restored = false

            if controlOptions.Save ~= false and type(savedHex) == "string" then
                local parsed = HexToColor3(savedHex)
                if parsed then
                    initialColor = parsed
                    restored = true
                end
            end

            if controlOptions.Save ~= false then
                ConfigStore.colors[stateKey] = Color3ToHex(initialColor)
                ConfigStore.pendingColors[stateKey] = nil
            end

            local item = {
                title = title,
                description = controlOptions.Description or "",
                colorPicker = true,
                save = controlOptions.Save ~= false,
                value = initialColor,
                stateKey = stateKey,
                onChange = callback,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            if restored and callback then
                task.defer(callback, initialColor)
            end

            local flag = controlOptions.Flag
            local control = {Name = title, Flag = flag, StateKey = stateKey}
            attachControlLifecycle(control, item, controlOptions, stateKey, "color")
            function control:GetValue()
                return item.value
            end
            function control:GetHex()
                return Color3ToHex(item.value)
            end
            function control:SetValue(colorOrHex, silent)
                local col = (typeof(colorOrHex) == "Color3") and colorOrHex or HexToColor3(colorOrHex)
                if not col then return false end
                item.value = col
                if item.save then
                    ConfigStore.colors[stateKey] = Color3ToHex(col)
                    ConfigStore.pendingColors[stateKey] = nil
                    if SaveSettings then SaveSettings() end
                end
                SyncItem(item)
                if not silent and callback then
                    task.spawn(callback, col)
                end
                return true
            end
            return control
        end

        function tab:CreateParagraph(controlOptions)
            assert(type(controlOptions) == "table", "CreateParagraph expects an options table")
            local title = controlOptions.Title or controlOptions.Name or ""
            local content = controlOptions.Content or controlOptions.Description or ""

            local item = {
                title = tostring(title),
                description = tostring(content),
                paragraph = true,
                accentColor = controlOptions.AccentColor,
                textColor = controlOptions.Color,
                _refs = nil,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)

            local control = {Name = item.title}
            attachControlLifecycle(control, item, controlOptions, nil, nil)
            local function syncLiveRefs()
                local refs = item._refs
                if refs and refs.row and refs.row.Parent then
                    refs.titleLabel.Text = item.title
                    refs.titleLabel.Visible = (item.title ~= "")
                    refs.titleLabel.TextColor3 = item.textColor or THEME.TextPrimary
                    refs.bodyLabel.Text = item.description
                    refs.bodyLabel.Visible = (item.description ~= "")
                    if type(item._syncLock) == "function" then
                        item._syncLock()
                    end
                end
            end

            function control:SetTitle(newTitle)
                item.title = tostring(newTitle or "")
                syncLiveRefs()
            end
            function control:SetDescription(newContent)
                item.description = tostring(newContent or "")
                syncLiveRefs()
            end
            function control:SetText(newContent, newTitle)
                if newTitle ~= nil then
                    item.title = tostring(newTitle)
                end
                item.description = tostring(newContent or "")
                syncLiveRefs()
            end
            function control:SetColor(newColor)
                item.textColor = newColor
                syncLiveRefs()
            end
            return control
        end

        function tab:CreateLabel(controlOptions)
            if type(controlOptions) == "string" then
                controlOptions = {Title = controlOptions}
            end
            assert(type(controlOptions) == "table", "CreateLabel expects a string or options table")
            local title = controlOptions.Text or controlOptions.Title or controlOptions.Name or ""
            local desc = controlOptions.Description or controlOptions.Content or ""

            local item = {
                title = tostring(title),
                description = tostring(desc),
                paragraph = true,
                isLabel = true,
                accentColor = controlOptions.AccentColor,
                textColor = controlOptions.Color,
                _refs = nil,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)

            local control = {Name = item.title}
            attachControlLifecycle(control, item, controlOptions, nil, nil)
            local function syncLiveRefs()
                local refs = item._refs
                if refs and refs.row and refs.row.Parent then
                    refs.titleLabel.Text = item.title
                    refs.titleLabel.Visible = (item.title ~= "")
                    refs.titleLabel.TextColor3 = item.textColor or THEME.TextPrimary
                    refs.bodyLabel.Text = item.description
                    refs.bodyLabel.Visible = (item.description ~= "")
                    if type(item._syncLock) == "function" then
                        item._syncLock()
                    end
                end
            end

            function control:SetText(newText, newDesc)
                item.title = tostring(newText or "")
                if newDesc ~= nil then
                    item.description = tostring(newDesc)
                end
                syncLiveRefs()
            end
            function control:SetColor(newColor)
                item.textColor = newColor
                syncLiveRefs()
            end
            return control
        end

        function tab:CreateToggle(controlOptions)
            assert(type(controlOptions) == "table", "CreateToggle expects an options table")

            local title = controlOptions.Name or controlOptions.Title
            assert(type(title) == "string" and title ~= "", "Toggle Name is required")

            local rawCallback = controlOptions.Callback or controlOptions.callback
            assert(rawCallback == nil or type(rawCallback) == "function", "Toggle Callback must be a function")
            local callback = WrapCallback("Toggle", title, rawCallback)

            local stateKey = AllocateStateKey(tabName, title, controlOptions.SaveKey)
            if pendingSavedToggleStates[stateKey] ~= nil then
                toggleStates[stateKey] = pendingSavedToggleStates[stateKey] == true
            elseif loadedSettings.SourceVersion ~= nil and loadedSettings.SourceVersion < 5 then
                toggleStates[stateKey] = false
            elseif toggleStates[stateKey] == nil then
                toggleStates[stateKey] = controlOptions.Default == true
            end

            apiToggleKeys[stateKey] = true
            pendingSavedToggleStates[stateKey] = nil

            local item = {
                title = title,
                description = controlOptions.Description or "",
                toggle = true,
                stateKey = stateKey,
                onToggle = function(enabled)
                    if callback then
                        callback(enabled)
                    end
                end,
            }

            table.insert(tabConfig.Items, item)
            refreshApiTab(tabName)
            if SaveSettings then SaveSettings() end
            if toggleStates[stateKey] == true and callback then
                task.defer(callback, true)
            end

            local flag = controlOptions.Flag
            local control = {
                Name = title,
                Flag = flag,
                StateKey = stateKey,
            }
            attachControlLifecycle(control, item, controlOptions, stateKey, "toggle")

            function control:GetValue()
                return toggleStates[stateKey] == true
            end

            function control:SetValue(enabled, silent)
                enabled = enabled == true
                toggleStates[stateKey] = enabled
                if SaveSettings then SaveSettings() end
                SyncItem(item)

                if not silent and callback then
                    task.spawn(callback, enabled)
                end
            end

            return control
        end

        function tab:GetToggle(toggleName)
            return toggleStates[tabName .. ":" .. toggleName] == true
        end

        function tab:Remove()
            if not RegisteredTabs[tabName] then
                return false
            end

            RegisteredTabs[tabName] = nil
            if window.Tabs then
                window.Tabs[tabName] = nil
            end

            for i = #navItems, 1, -1 do
                if navItems[i] == navItem or navItems[i].Name == tabName then
                    local removedNav = table.remove(navItems, i)
                    if removedNav and removedNav.Button then
                        pcall(function()
                            removedNav.Button:Destroy()
                        end)
                    end
                end
            end

            for _, flagInfo in ipairs(tabFlags) do
                if ConfigStore.flags[flagInfo.name] == flagInfo.control then
                    ConfigStore.flags[flagInfo.name] = nil
                end
            end
            table.clear(tabFlags)

            for _, kb in ipairs(tabKeybindEntries) do
                for i = #ConfigStore.customKeybinds, 1, -1 do
                    if ConfigStore.customKeybinds[i] == kb then
                        table.remove(ConfigStore.customKeybinds, i)
                    end
                end
            end
            table.clear(tabKeybindEntries)

            for _, sKey in ipairs(tabStateKeys) do
                controlsByKey[sKey] = nil
                apiToggleKeys[sKey] = nil
                usedStateKeys[sKey] = nil
            end
            table.clear(tabStateKeys)

            local hasModuleTabs = false
            local fallbackTab = nil
            for _, remaining in ipairs(navItems) do
                if remaining.Name ~= "Settings" and RegisteredTabs[remaining.Name] then
                    hasModuleTabs = true
                    if not fallbackTab then
                        fallbackTab = remaining.Name
                    end
                end
            end
            if modulesSectionLabel then
                modulesSectionLabel.Visible = hasModuleTabs
            end

            if activePage == tabName then
                if fallbackTab then
                    ShowPage(fallbackTab)
                elseif RegisteredTabs["Settings"] then
                    ShowPage("Settings")
                else
                    ClearPageRows()
                    activePage = nil
                    currentSidebarTarget = nil
                    UI.PageTitleLabel.Text = "Welcome"
                    UI.ActiveTabHeaderLabel.Text = window.Name
                end
            end

            return true
        end

        local isFirstApiTab = next(self.Tabs or {}) == nil
        local shouldSelectTab = tabOptions.Select == true
            or isFirstApiTab
            or not RegisteredTabs[activePage]

        if shouldSelectTab then
            ShowPage(tabName)
        end

        self.Tabs = self.Tabs or {}
        self.Tabs[tabName] = tab
        return tab
    end

    function window:Destroy()
        if isRuntimeDestroyed then
            return
        end
        if IsSavePending and IsSavePending() and FlushSave then
            FlushSave()
        end
        isRuntimeDestroyed = true

        for _, fn in ipairs(unloadCallbacks) do
            if type(fn) == "function" then
                pcall(fn)
            end
        end
        table.clear(unloadCallbacks)
        table.clear(ConfigStore.customKeybinds)
        table.clear(ConfigStore.flags)
        table.clear(controlsByKey)

        ClearRowConnections()
        for _, connection in ipairs(persistentConnections) do
            pcall(function()
                connection:Disconnect()
            end)
        end
        table.clear(persistentConnections)

        if executionEnv["__YanzHubUIUnloadCallbacks"] == unloadCallbacks then
            executionEnv["__YanzHubUIUnloadCallbacks"] = nil
        end
        if executionEnv["__YanzHubUIConnections"] == persistentConnections then
            executionEnv["__YanzHubUIConnections"] = nil
        end
        if executionEnv["__YanzHubUIRowConnections"] == rowConnections then
            executionEnv["__YanzHubUIRowConnections"] = nil
        end

        YanzHubUI:Destroy()
    end

    if showDemoTabs and RegisteredTabs["General"] then
        ShowPage("General")
    elseif not activePage then
        UI.PageTitleLabel.Text = "Welcome"
        UI.ActiveTabHeaderLabel.Text = window.Name
    end

    window.Tabs = {}
    return window
end)(windowOptions)

return {
    Window = BuiltWindow,
    Alive = function()
        return not isRuntimeDestroyed and YanzHubUI.Parent ~= nil
    end,
    SaveSettings = function()
        return FlushSave and FlushSave() == true or false
    end,
    ResetSettings = ResetRuntimeSettings,
    GetSettingsStatus = GetRuntimeSettingsStatus,
    RefreshThemes = function(updatedThemeName)
        if isRuntimeDestroyed then
            return
        end
        if updatedThemeName and currentThemeName == updatedThemeName and ApplyTheme then
            ApplyTheme(updatedThemeName, false, true)
        elseif activePage == "Settings" and ScheduleRender then
            ScheduleRender("Settings")
        end
    end,
}
