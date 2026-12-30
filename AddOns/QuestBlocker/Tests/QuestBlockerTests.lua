local testCount = 0
local failures = {}

local function Test(name, callback)
    testCount = testCount + 1
    local ok, detail = pcall(callback)
    if not ok then
        failures[#failures + 1] = name .. ": " .. tostring(detail)
    end
end

local function DeepCopy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, item in pairs(value) do copy[DeepCopy(key)] = DeepCopy(item) end
    return copy
end

local function DeepEqual(left, right)
    if type(left) ~= type(right) then return false end
    if type(left) ~= "table" then return left == right end
    for key, value in pairs(left) do
        if not DeepEqual(value, right[key]) then return false end
    end
    for key in pairs(right) do
        if left[key] == nil then return false end
    end
    return true
end

-- Looks inside the expanders as well.
local function FindOption(options, optionType, name)
    local function Find(list)
        for _, option in ipairs(list) do
            if option.type == optionType and option.name == name then return option end
            local inside = option.type == "submenu" and Find(option.controls)
            if inside then return inside end
        end
    end
    return Find(options) or error("Missing " .. optionType .. " option " .. name)
end

local function LoadAddon(savedVariables, diagnosticData, questNames, useReleasedCode)
    local calls = {
        events = {},
        bookEvents = {},
        hiddenScenes = {},
        reopened = {},
        now = 100000,
        isInWorld = true,
        constructors = 0,
        registrations = 0,
        warnings = {},
        abandoned = {},
        stringIds = {},
        debug = {},
    }
    lastCalls = calls
    QuestBlocker = nil
    QuestBlocker_SavedVariables = savedVariables
    QuestBlocker_Diagnostics = diagnosticData
    syntheticQuests = {}
    for index, name in ipairs(questNames or {}) do
        syntheticQuests[index] = { name = name, canAbandon = true }
    end
    EVENT_ADD_ON_LOADED = "add-on-loaded"
    EVENT_QUEST_ADDED = "quest-added"
    EVENT_QUEST_REMOVED = "quest-removed"
    EVENT_CHATTER_END = "chatter-end"
    EVENT_CHATTER_BEGIN = "chatter-begin"
    EVENT_CONVERSATION_UPDATED = "conversation-updated"
    EVENT_QUEST_OFFERED = "quest-offered"
    EVENT_QUEST_COMPLETE_DIALOG = "quest-complete-dialog"
    EVENT_MANAGER = {
        RegisterForEvent = function(_, addonName, eventCode, callback)
            local events = addonName == "QuestBlocker_Books" and calls.bookEvents or calls.events
            events[eventCode] = callback
        end,
        UnregisterForEvent = function(_, addonName, eventCode)
            if addonName == "QuestBlocker_Books" then calls.bookEvents[eventCode] = nil end
        end,
    }
    for index, name in ipairs({
        "START_SHOP", "START_REPAIR_ALL", "START_BANK", "START_GUILDBANK", "START_TRADINGHOUSE",
        "START_GUILDKIOSK_BID", "START_GUILDKIOSK_PURCHASE", "START_STABLE", "START_BUY_BAG_SPACE", "START_MAIL",
        "START_CRAFT", "START_DYE_STATION", "START_RETRAIT", "START_ARMORY", "START_COMPANION_MENU",
        "START_SKILL_RESPEC", "START_ATTRIBUTE_RESPEC", "START_KEEP", "START_KEEP_TRAVEL", "START_KEEP_GUILD_CLAIM",
        "START_KEEP_GUILD_RELEASE", "START_GRAVEYARD_TRAVEL", "START_TRIBUTE", "START_TRIAL_PROGRESSION",
        "START_ANTIQUITY_SCRYING",
    }) do
        _G["CHATTER_" .. name] = 1000 + index
    end
    CHATTER_START_TALK, CHATTER_TALK_CHOICE = 100, 101
    CHATTER_START_NEW_QUEST_BESTOWAL, CHATTER_START_COMPLETE_QUEST = 200, 300
    CHATTER_TALK_CHOICE_PAY_BOUNTY, CHATTER_TALK_CHOICE_MONEY = 105, 106
    CHATTER_START_ADVANCE_COMPLETABLE_QUEST_CONDITIONS = 4000
    calls.choices, calls.farewell = {}, { "", "", false }
    GetChatterOption = function(index)
        local choice = calls.choices[index]
        return choice.text, choice.kind, 0, choice.red == true, choice.chosenBefore == true, choice.teleport or 0, 0
    end
    GetChatterFarewell = function() return unpack(calls.farewell) end
    SelectChatterOption = function(index) calls.selected = index end
    ResetChatter = function() calls.selected = "start" end
    EVENT_SHOW_BOOK, EVENT_HIDE_BOOK, EVENT_QUEST_ADVANCED = "show-book", "hide-book", "quest-advanced"
    INTERACTION_BOOK = 7
    GetGameTimeMilliseconds = function() return calls.now end
    zo_callLater = function(callback) calls.later = callback end
    GetLoreBookOverrideImageFromBookId = function(bookId) return "image " .. bookId, 3 end
    LORE_READER = { Show = function(_, ...) calls.reopened[#calls.reopened + 1] = { ... } end }
    SCENE_MANAGER = {
        IsShowingBaseScene = function() return calls.isInWorld end,
        IsShowingBaseSceneNext = function() return calls.isClosingBook == true end,
        Hide = function(_, scene) calls.hiddenScenes[#calls.hiddenScenes + 1] = scene end,
    }
    EndInteraction = function(kind)
        if kind == INTERACTION_BOOK then
            calls.booksClosed = (calls.booksClosed or 0) + 1
            return
        end
        assert(kind == 14, "closed the wrong kind of interaction")
        calls.selected = "close"
    end
    GetOfferedQuestInfo = function() return calls.offer end
    CompleteQuest = function() calls.completed = (calls.completed or 0) + 1 end
    IsInCyrodiil = function() return calls.isInCyrodiil == true end
    IsInImperialCity = function() return calls.isInImperialCity == true end
    IsShiftKeyDown = function() return calls.keyDown == "shift" end
    IsControlKeyDown = function() return calls.keyDown == "ctrl" end
    IsAltKeyDown = function() return calls.keyDown == "alt" end
    IsUnderArrest = function() return calls.isUnderArrest == true end
    IsInGamepadPreferredMode = function() return false end
    ZO_INTERACTION_SYSTEM_NAME = "interact"
    SYSTEMS = {
        GetObject = function()
            return {
                GetRewardData = function(_, index) return calls.rewards and calls.rewards[index] or {} end,
                IsCurrencyReward = function(_, rewardType) return rewardType == "currency" end,
                WouldCurrencyExceedMax = function(_, _, amount) return amount > 100 end,
            }
        end,
    }
    GetDisplayName = function() return "account" end
    GetCurrentCharacterId = function() return 101 end
    GetUnitName = function(unitTag)
        if unitTag == "interact" then return calls.speaker or "" end
        return "Test Character"
    end
    AcceptOfferedQuest = function() calls.accepted = (calls.accepted or 0) + 1 end
    AcceptSharedQuest = function() end
    GetOfferedQuestShareInfo = function() return calls.sharedName end
    ZO_PreHook = function(name, callback)
        local original = _G[name]
        _G[name] = function(...)
            if not callback(...) then return original(...) end
        end
    end
    ZO_PostHookHandler = function(control, name, callback)
        local original = control.handlers[name]
        control:SetHandler(name, function(...)
            original(...)
            callback(...)
        end)
    end
    MAX_JOURNAL_QUESTS = 25
    GetNumJournalQuests = function() return #syntheticQuests end
    IsValidQuestIndex = function(index)
        return type(index) == "number" and index == math.floor(index) and syntheticQuests[index] ~= nil
    end
    GetJournalQuestName = function(index)
        return syntheticQuests[index] and syntheticQuests[index].name
    end
    CanAbandonJournalQuest = function(index)
        return syntheticQuests[index] and syntheticQuests[index].canAbandon == true
    end
    AbandonQuest = function(index)
        calls.abandoned[#calls.abandoned + 1] = index
        local name = syntheticQuests[index].name
        syntheticQuests[index] = nil
        if calls.events[EVENT_QUEST_REMOVED] then calls.events[EVENT_QUEST_REMOVED](0, false, index, name) end
    end
    GetTimeStamp = function() return 123456 end
    ZO_DeepTableCopy = DeepCopy
    zo_strupper = string.upper
    zo_strformat = function(_, text) return text end
    GetInteractionType = function() return 14 end
    ZO_CreateStringId = function(id, label) calls.stringIds[id] = label end
    d = function(message) calls.debug[#calls.debug + 1] = message end
    ZO_Dialogs_RegisterCustomDialog = function(name, definition)
        calls.dialogDefinition = definition
    end
    ZO_Dialogs_ShowDialog = function(name, data)
        calls.dialogData = data
    end
    GAMEPAD_DIALOGS = { BASIC = "basic" }
    SI_DIALOG_CANCEL = "Cancel"
    TRACK_TYPE_QUEST = "quest"
    QUEST_JOURNAL_MANAGER = { quests = {} }
    CALLBACK_MANAGER = {
        RegisterCallback = function(_, name, callback)
            calls.callbacks = calls.callbacks or {}
            calls.callbacks[name] = callback
        end,
        UnregisterCallback = function() end,
        FireCallbacks = function(_, name, panel)
            calls.firedCallbacks = calls.firedCallbacks or {}
            calls.firedCallbacks[name] = (calls.firedCallbacks[name] or 0) + 1
        end,
    }
    FOCUSED_QUEST_TRACKER = {
        assistedData = nil,
        nextCount = 0,
        tracked = {},
        AssistNext = function(self) self.nextCount = self.nextCount + 1 end,
        BeginTracking = function(self, trackType, questIndex)
            self.tracked[#self.tracked + 1] = { trackType, questIndex }
            return true
        end,
    }
    LibTimsUtilities = {
        RegisterAddon = function(name, debugGetter)
            calls.registrations = calls.registrations + 1
            calls.registeredName = name
            calls.debugGetter = debugGetter
            return "test-token"
        end,
        UserWarning = function(token, chatMessage, hudAlert, restrictDestinations)
            calls.warnings[#calls.warnings + 1] = {
                token = token,
                chat = chatMessage,
                hud = hudAlert,
                restricted = restrictDestinations,
            }
        end,
    }
    LibAddonMenu2 = {
        RegisterAddonPanel = function(_, id, data)
            calls.panelId = id
            return { id = id, data = data }
        end,
        RegisterOptionControls = function(_, id, options)
            calls.optionControls = options
            QuestBlocker_ProfileCopySource = {
                UpdateChoices = function(self, choices, values)
                    self.choices = choices
                    self.values = values
                end,
            }
        end,
        OpenToPanel = function(_, panel) calls.openedPanel = panel end,
    }
    ZO_SavedVars = {
        NewAccountWide = function(_, name, version, _, defaults)
            calls.constructors = calls.constructors + 1
            local root = _G[name]
            if root == nil then root = {}; _G[name] = root end
            if root.Default == nil then root.Default = {} end
            if root.Default.account == nil then root.Default.account = {} end
            local profiles = root.Default.account
            if profiles["$AccountWide"] == nil then
                profiles["$AccountWide"] = DeepCopy(defaults)
                profiles["$AccountWide"].version = version
            end
            return profiles["$AccountWide"]
        end,
        NewCharacterIdSettings = function(_, name, version, _, defaults)
            calls.constructors = calls.constructors + 1
            local root = _G[name]
            if root == nil then root = {}; _G[name] = root end
            if root.Default == nil then root.Default = {} end
            if root.Default.account == nil then root.Default.account = {} end
            local profiles = root.Default.account
            if profiles[101] == nil then
                profiles[101] = DeepCopy(defaults)
                profiles[101].version = version
            end
            return profiles[101]
        end,
    }
    if useReleasedCode then
        assert(loadstring(ReleasedMainSource, "released main.lua"))()
        assert(loadstring(ReleasedSettingsSource, "released QuestBlocker_Settings.lua"))()
        assert(loadstring(ReleasedUnitTestsSource, "released QuestBlocker_UnitTests.lua"))()
    else
        assert(loadstring(MainSource, "main.lua"))()
        assert(loadstring(ConversationsSource, "QuestBlocker_Conversations.lua"))()
        assert(loadstring(BooksSource, "QuestBlocker_Books.lua"))()
        assert(loadstring(SettingsSource, "QuestBlocker_Settings.lua"))()
        assert(loadstring(UnitTestsSource, "QuestBlocker_UnitTests.lua"))()
    end
    calls.events[EVENT_ADD_ON_LOADED](1, "QuestBlocker")
    return calls, QuestBlocker
end

Test("new profiles use expected defaults and one library registration", function()
    local calls, addon = LoadAddon(nil, nil, { "Beta", "Alpha" })
    assert(addon.state.accountWide.enabled == true)
    assert(addon.state.accountWide.messages.enabledChanged.hud == true)
    assert(addon.state.accountWide.messages.enabledChanged.chat == true)
    assert(addon.state.accountWide.messages.questDrop.hud == false)
    assert(addon.state.accountWide.messages.questDrop.chat == true)
    assert(addon.state.character.useAccountWideList == true)
    assert(#addon.state.character.autoRefuse == 0)
    assert(calls.registrations == 1 and calls.registeredName == "QuestBlocker")
    assert(calls.debugGetter() == false)
    assert(calls.panelId == "QuestBlockerSettingsPanel")
    assert(addon.Settings.panel.data.name == "QuestBlocker")
    assert(calls.constructors == 2)
    assert(addon.state.activeQuests[1].name == "Alpha")
    assert(addon.state.activeQuests[2].name == "Beta")
end)

Test("active quest refresh includes sparse journal slots", function()
    local calls, addon = LoadAddon(nil, nil, {})
    syntheticQuests[4] = { name = "Beta", canAbandon = true }
    syntheticQuests[20] = { name = "Alpha", canAbandon = true }
    GetNumJournalQuests = function() return 2 end
    addon.RefreshActiveQuests()
    assert(#addon.state.activeQuests == 2)
    assert(addon.state.activeQuests[1].name == "Alpha")
    assert(addon.state.activeQuests[1].journalIndex == 20)
    assert(addon.state.activeQuests[2].name == "Beta")
    assert(addon.state.activeQuests[2].journalIndex == 4)
end)

Test("opening the settings panel refreshes current quests", function()
    local calls, addon = LoadAddon(nil, nil, {})
    syntheticQuests[1] = { name = "New Quest", canAbandon = true }
    calls.callbacks["LAM-PanelOpened"]({})
    assert(#addon.state.activeQuests == 0)
    calls.callbacks["LAM-PanelOpened"](addon.Settings.panel)
    assert(#addon.state.activeQuests == 1)
    assert(addon.state.activeQuests[1].name == "New Quest")
end)

Test("quest lists use distinct named scroll containers and show rows", function()
    local calls = LoadAddon(nil, nil, { "Active Quest" })
    local names = {}
    local function NewControl(name)
        local control = { name = name, width = 400 }
        function control:GetName() return self.name end
        function control:GetWidth() return self.width end
        function control:SetWidth(value) self.width = value end
        function control:SetHeight(value) self.height = value end
        function control:SetDimensions(width, height) self.width, self.height = width, height end
        function control:SetAnchor(...) self.anchor = { ... } end
        function control:ClearAnchors() end
        function control:SetAnchorFill() end
        function control:SetFont() end
        function control:SetWrapMode() end
        function control:SetText(value) self.text = value end
        function control:SetColor(value) self.color = value end
        function control:SetMouseEnabled(value) self.mouseEnabled = value end
        function control:SetHandler(name, handler)
            self.handlers = self.handlers or {}
            self.handlers[name] = handler
        end
        function control:WasTruncated() return self.truncated end
        function control:SetHidden(value) self.hidden = value end
        function control:SetTexture(value) self.texture = value end
        function control:SetEnabled(value) self.enabled = value end
        function control:GetNamedChild(name) return self[name] end
        return control
    end
    WINDOW_MANAGER = {
        CreateControlFromVirtual = function(_, name, parent, template)
            if template == "ZO_ScrollContainer" then
                assert(type(name) == "string" and name ~= "" and not names[name],
                    "scroll containers require distinct names")
                names[name] = true
                local scroll = NewControl(name)
                scroll.ScrollChild = NewControl(name .. "ScrollChild")
                return scroll
            end
            return NewControl(name)
        end,
        CreateControl = function(_, name) return NewControl(name) end,
    }
    TOPLEFT, TOP, CT_CONTROL, CT_LABEL, TEXT_WRAP_MODE_ELLIPSIS, CT_TEXTURE = 1, 2, 3, 4, 5, 6
    local tooltip
    ZO_Tooltips_ShowTextTooltip = function(_, _, text) tooltip = text end
    ZO_Tooltips_HideTextTooltip = function() tooltip = nil end
    ZO_Scroll_UpdateScrollBar = function() end
    MOUSE_BUTTON_INDEX_LEFT = 1
    ZO_CheckButton_SetToggleFunction = function(button, callback) button.toggle = callback end
    -- As in the game, setting the tick also makes a greyed-out box usable again.
    ZO_CheckButton_SetCheckState = function(button, isTicked) button.isTicked, button.isEnabled = isTicked, true end
    ZO_CheckButton_SetEnableState = function(button, isEnabled) button.isEnabled = isEnabled end
    ZO_SELECTED_TEXT = { UnpackRGBA = function() return "white" end }
    ZO_DISABLED_TEXT = { UnpackRGBA = function() return "grey" end }
    ZO_CheckButton_OnClicked = function(button)
        if not button.isEnabled then return end
        button.isTicked = not button.isTicked
        button.toggle(button, button.isTicked)
    end
    local current = FindOption(calls.optionControls, "submenu", "Current quests").controls[1]
    local autoSection = FindOption(calls.optionControls, "submenu", "Auto-Refuse list").controls
    local sortBy, auto = autoSection[1], autoSection[2]
    local currentControl = NewControl(current.reference)
    local autoControl = NewControl(auto.reference)
    current.createFunc(currentControl)
    auto.createFunc(autoControl)
    assert(currentControl.rows[1].nameLabel.text == "Active Quest")
    assert(currentControl.rows[1].hidden == false)
    assert(currentControl.rows[1].dropAlways.enabled == true)
    local label = currentControl.rows[1].nameLabel
    label.truncated = true
    label.handlers.OnMouseEnter(label)
    assert(tooltip == "Active Quest")
    label.handlers.OnMouseExit()
    assert(tooltip == nil)
    assert(#autoControl.rows == 0)

    local addon = QuestBlocker
    local account = addon.state.accountWide
    account.questGivers = { Both = { "One", "Two" }, Other = { "Two" } }
    addon.AddAlways("Both")
    addon.AddAlways("Unknown")
    local function Shown()
        auto.refreshFunc(autoControl)
        local parts = {}
        for _, row in ipairs(autoControl.rows) do
            if not row.hidden then
                local tick = row.skipConversation.hidden and "" or (row.skipConversation.isTicked and "+" or "-")
                if tick ~= "" and not row.skipConversation.isEnabled then tick = "grey" .. tick end
                assert(tick == "" or row.skipConversationLabel.color == (row.skipConversation.isEnabled and "white" or "grey"))
                assert(row.skipConversationLabel.hidden == row.skipConversation.hidden)
                -- A row is either a giver, with an arrow, or a quest, with Remove.
                assert(row.remove.hidden == not row.arrow.hidden)
                local arrow = row.arrow.hidden and "" or (row.arrow.texture:find("tree_open", 1, true) and "v " or "> ")
                parts[#parts + 1] = arrow .. tick .. row.nameLabel.text
            end
        end
        return table.concat(parts, ", ")
    end
    local function Click(index)
        local refreshes = calls.firedCallbacks["LAM-RefreshPanel"]
        local tick = autoControl.rows[index].skipConversation
        autoControl.rows[index].skipConversationLabel.handlers.OnMouseUp(nil, MOUSE_BUTTON_INDEX_LEFT, true)
        assert(not tick.isEnabled or calls.firedCallbacks["LAM-RefreshPanel"] == refreshes + 1,
            "the other rows of the giver must follow")
    end
    local function ClickHeading(index, part, button)
        local row = autoControl.rows[index]
        local refreshes = calls.firedCallbacks["LAM-RefreshPanel"]
        local isToggle = row.group ~= nil and button == nil
        row[part or "nameLabel"].handlers.OnMouseUp(nil, button or MOUSE_BUTTON_INDEX_LEFT, true)
        assert(calls.firedCallbacks["LAM-RefreshPanel"] == refreshes + (isToggle and 1 or 0),
            "the list must be drawn again")
    end
    assert(sortBy.name == "Sort by" and sortBy.getFunc() == "giver")
    assert(Shown() == "v +ONE (1), Both, v +TWO (1), Both, v grey+QUEST GIVER NOT KNOWN YET (1), Unknown")
    -- The tick on a heading is for that giver only.
    Click(3)
    assert(DeepEqual(account.talkNormally, { Two = true }))
    assert(Shown() == "v +ONE (1), Both, v -TWO (1), Both, v grey+QUEST GIVER NOT KNOWN YET (1), Unknown")
    addon.AddAlways("Other")
    assert(Shown() == "v +ONE (1), Both, v -TWO (2), Both, Other, v grey+QUEST GIVER NOT KNOWN YET (1), Unknown")
    autoControl.rows[3].skipConversation.handlers.OnMouseEnter()
    assert(tooltip:find("all of their quests", 1, true) and not tooltip:find("isn't known yet", 1, true))
    autoControl.rows[6].skipConversation.handlers.OnMouseEnter()
    assert(tooltip:find("Pick the quest up once more", 1, true))
    tooltip = nil
    Click(6)
    assert(DeepEqual(account.talkNormally, { Two = true }), "a quest with no known giver can't be changed")
    -- A click on a heading's name or arrow closes and opens it. The tick still works while it is closed.
    ClickHeading(3)
    ClickHeading(5)
    assert(#autoControl.rows == 7)
    assert(Shown() == "v +ONE (1), Both, > -TWO (2), v grey+QUEST GIVER NOT KNOWN YET (1), Unknown")
    Click(3)
    ClickHeading(4, "arrow")
    assert(Shown() == "v +ONE (1), Both, > +TWO (2), > grey+QUEST GIVER NOT KNOWN YET (1)")
    ClickHeading(4)
    ClickHeading(3, "nameLabel", 2)
    ClickHeading(2)
    assert(DeepEqual(account.closedGivers, { Two = true }), "only a left click on a heading may open or close it")
    Click(3)
    -- By name, a row stands for all givers of its quest.
    sortBy.setFunc("name")
    assert(Shown() == "-Both, -Other, grey+Unknown")
    ClickHeading(3)
    assert(DeepEqual(account.closedGivers, { Two = true }), "a row that was a heading before must not close anything")
    Click(1)
    assert(next(account.talkNormally) == nil and Shown() == "+Both, +Other, grey+Unknown")
    Click(1)
    assert(DeepEqual(account.talkNormally, { One = true, Two = true }) and Shown() == "-Both, -Other, grey+Unknown")
    Click(2)
    assert(DeepEqual(account.talkNormally, { One = true }) and Shown() == "-Both, +Other, grey+Unknown")
    autoControl.rows[1].remove.handlers.OnClicked()
    assert(Shown() == "+Other, grey+Unknown" and account.talkNormally.One == true)
    -- A character's own settings have their own ticks.
    addon.SetUseAccountWideList(false)
    addon.AddAlways("Both")
    assert(Shown() == "+Both")
    addon.SetUseAccountWideList(true)

    -- As LibAddonMenu makes an expander: closed, and opened and closed by its title and the strip along its bottom.
    local titles = {
        ["Account-wide options"] = "Account", Messages = "Message", ["Per-character options"] = "Character",
        ["Current quests"] = "Current", ["Auto-Refuse list"] = "Auto",
    }
    local function CreateSections()
        for _, option in ipairs(calls.optionControls) do
            local name = titles[option.name]
            assert(option.reference == "QuestBlocker_" .. name .. "Section")
            local section = NewControl(name)
            section.open, section.played = false, 0
            section.animation = { PlayFromStart = function() section.played = section.played + 1 end }
            for _, toggle in ipairs({ "label", "btmToggle" }) do
                section[toggle] = NewControl(toggle)
                section[toggle]:SetHandler("OnMouseUp", function() section.open = not section.open end)
            end
            _G[option.reference] = section
        end
    end
    local function OpenSections()
        local open = {}
        for _, name in ipairs({ "Account", "Message", "Character", "Current", "Auto" }) do
            local section = _G["QuestBlocker_" .. name .. "Section"]
            assert(section.played == (section.open and 1 or 0))
            if section.open then open[#open + 1] = name end
        end
        return table.concat(open, " ")
    end
    CreateSections()
    QuestBlocker_CurrentQuestList = currentControl
    QuestBlocker_AutoRefuseList = autoControl
    QuestBlocker_ProfileCopySource.combobox = NewControl("CopyCombobox")
    QuestBlocker_ProfileCopyButton = { button = NewControl("CopyButton") }
    LEFT, RIGHT = 6, 7
    calls.callbacks["LAM-PanelControlsCreated"](QuestBlocker.Settings.panel)
    assert(DeepEqual({ unpack(QuestBlocker_ProfileCopyButton.button.anchor, 3) }, { RIGHT, 8, 0 }))
    assert(QuestBlocker_ProfileCopyButton.button.anchor[1] == LEFT)
    assert(QuestBlocker_ProfileCopyButton.button.anchor[2] == QuestBlocker_ProfileCopySource.combobox)
    assert(OpenSections() == "Account Message Character Current Auto" and next(account.closedSections) == nil)
    QuestBlocker_AccountSection.label.handlers.OnMouseUp()
    QuestBlocker_AutoSection.btmToggle.handlers.OnMouseUp()
    QuestBlocker_CurrentSection.label.handlers.OnMouseUp()
    QuestBlocker_CurrentSection.label.handlers.OnMouseUp()
    assert(DeepEqual(account.closedSections, { account = true, auto = true }))

    -- After a reload, also on a character with its own settings.
    addon.SetUseAccountWideList(false)
    local reloadedCalls, reloaded = LoadAddon(QuestBlocker_SavedVariables, nil, {})
    QuestBlocker_ProfileCopySource.combobox = NewControl("CopyCombobox")
    CreateSections()
    reloadedCalls.callbacks["LAM-PanelControlsCreated"](reloaded.Settings.panel)
    assert(OpenSections() == "Message Character Current")
    QuestBlocker_AutoSection.label.handlers.OnMouseUp()
    assert(DeepEqual(reloaded.state.accountWide.closedSections, { account = true }))
end)

Test("the settings are in expanders, and none is inside another", function()
    local calls = LoadAddon(nil, nil, {})
    local names = {}
    for _, option in ipairs(calls.optionControls) do
        assert(option.type == "submenu", "outside an expander: " .. tostring(option.name))
        names[#names + 1] = option.name
        for _, inside in ipairs(option.controls) do assert(inside.type ~= "submenu") end
    end
    assert(table.concat(names, ", ")
        == "Account-wide options, Messages, Per-character options, Current quests, Auto-Refuse list")
    local tooltip = FindOption(calls.optionControls, "dropdown", "Skip all dialog").tooltip
    assert(tooltip:find("still isn't skipped", 1, true))
end)

Test("schema 2 is rejected before constructors and remains unchanged", function()
    local saved = {
        Default = {
            account = {
                ["$AccountWide"] = { version = 2, enabled = true, autoRefuse = {} },
                [101] = { version = 1, useAccountWideList = true, autoRefuse = {} },
            },
        },
    }
    local before = DeepCopy(saved)
    local ok = pcall(function() LoadAddon(saved, nil, {}) end)
    assert(not ok)
    assert(lastCalls.constructors == 0)
    assert(DeepEqual(saved, before))
    assert(QuestBlocker == nil or QuestBlocker.state.loaded == false)
end)

Test("all profiles validate before missing defaults are normalized", function()
    local saved = {
        Default = {
            account = {
                ["$AccountWide"] = { version = 1, unrelated = "keep" },
                [101] = { version = 1, useAccountWideList = false, autoRefuse = { "Saved Quest" } },
                [102] = { version = 2, autoRefuse = {} },
            },
            anotherAccount = {
                ["$AccountWide"] = { version = 1, unrelated = "untouched" },
            },
        },
    }
    local before = DeepCopy(saved)
    local ok = pcall(function() LoadAddon(saved, nil, {}) end)
    assert(not ok)
    assert(DeepEqual(saved, before))
end)

Test("valid saved profiles preserve unrelated keys and normalize missing options", function()
    local saved = {
        Default = {
            account = {
                ["$AccountWide"] = { version = 1, unrelated = "keep" },
                [101] = { version = 1, useAccountWideList = false, autoRefuse = { "Saved Quest" } },
            },
            anotherAccount = {
                ["$AccountWide"] = { version = 1, unrelated = "untouched" },
            },
        },
    }
    local calls, addon = LoadAddon(saved, nil, {})
    assert(addon.state.accountWide.unrelated == "keep")
    assert(addon.state.accountWide.enabled == true)
    assert(addon.state.character.autoRefuse[1] == "Saved Quest")
    assert(saved.Default.anotherAccount["$AccountWide"].enabled == nil)
    assert(calls.constructors == 2)
end)

Test("malformed quest names in saved data are rejected before constructors", function()
    local saved = {
        Default = {
            account = {
                ["$AccountWide"] = { version = 1, enabled = true, autoRefuse = { [2] = "Gap" } },
                [101] = { version = 1, useAccountWideList = true, autoRefuse = {} },
            },
        },
    }
    local before = DeepCopy(saved)
    local ok = pcall(function() LoadAddon(saved, nil, {}) end)
    assert(not ok and DeepEqual(saved, before))
end)

Test("Drop Always adds only and pickup matching is exact", function()
    local calls, addon = LoadAddon(nil, nil, { "Quest .*", "Different" })
    assert(addon.AddAlways("Quest .*"))
    assert(#calls.abandoned == 0)
    addon.HandleQuestAdded(1, 1, "Quest .*")
    assert(#calls.abandoned == 1 and calls.abandoned[1] == 1)
    addon.HandleQuestAdded(1, 1, "Different")
    assert(#calls.abandoned == 1)
    assert(not addon.ContainsName("Quest Anything", addon.GetSelectedAutoRefuseList()))
end)

Test("disabled pickup and later enable do not abandon an existing quest", function()
    local calls, addon = LoadAddon(nil, nil, { "Keep This" })
    addon.AddAlways("Keep This")
    addon.SetEnabled(false)
    addon.HandleQuestAdded(1, 1, "Keep This")
    addon.SetEnabled(true)
    assert(#calls.abandoned == 0)
end)

Test("non-abandonable pickup reports an error instead of success", function()
    local calls, addon = LoadAddon(nil, nil, { "Protected" })
    addon.AddAlways("Protected")
    syntheticQuests[1].canAbandon = false
    local warnings = #calls.warnings
    addon.HandleQuestAdded(1, 1, "Protected")
    assert(#calls.abandoned == 0 and #calls.warnings == warnings + 1)
    assert(calls.warnings[#calls.warnings].chat:find("cannot be abandoned", 1, true))
end)

Test("conversation pickups wait until chatter ends", function()
    local calls, addon = LoadAddon(nil, nil, { "Existing", "First", "Keep", "Second" })
    addon.AddAlways("Existing")
    addon.AddAlways("First")
    addon.AddAlways("Second")
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    addon.HandleQuestAdded(1, 2, "First")
    addon.HandleQuestAdded(1, 3, "Keep")
    addon.HandleQuestAdded(1, 4, "Second")
    assert(#calls.abandoned == 0)
    calls.events[EVENT_CHATTER_END]()
    assert(#calls.abandoned == 2)
    assert(syntheticQuests[1].name == "Existing" and syntheticQuests[3].name == "Keep")
    assert(syntheticQuests[2] == nil and syntheticQuests[4] == nil)
    calls.events[EVENT_CHATTER_END]()
    assert(#calls.abandoned == 2)
end)

Test("unrelated chatter end leaves the quest list alone", function()
    local calls, addon = LoadAddon(nil, nil, { "Existing" })
    local active = addon.state.activeQuests
    calls.events[EVENT_CHATTER_END]()
    assert(addon.state.activeQuests == active)
end)

Test("pending drops respect disabling and list changes", function()
    local calls, addon = LoadAddon(nil, nil, { "Disabled", "Removed" })
    addon.AddAlways("Disabled")
    addon.AddAlways("Removed")
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    addon.HandleQuestAdded(1, 1, "Disabled")
    addon.SetEnabled(false)
    addon.SetEnabled(true)
    addon.HandleQuestAdded(1, 2, "Removed")
    addon.RemoveAlways("Removed")
    calls.events[EVENT_CHATTER_END]()
    assert(#calls.abandoned == 0)
end)

Test("removing a held quest cancels its own drop without an error", function()
    local calls, addon = LoadAddon(nil, nil, { "Listed" })
    addon.AddAlways("Listed")
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    addon.HandleQuestAdded(1, 1, "Listed")
    local warnings = #calls.warnings
    calls.events[EVENT_QUEST_REMOVED](0, false, 1, "Listed", 0, 0, 1)
    syntheticQuests[1] = { name = "Listed", canAbandon = true }
    calls.events[EVENT_CHATTER_END]()
    assert(#calls.abandoned == 0 and #calls.warnings == warnings)
end)

Test("a held drop survives another quest being handed in or dropped", function()
    for _, isCompleted in ipairs({ true, false }) do
        local calls, addon = LoadAddon(nil, nil, { "Other", "Listed" })
        addon.AddAlways("Listed")
        calls.events[EVENT_CHATTER_BEGIN](0, 1)
        addon.HandleQuestAdded(1, 2, "Listed")
        local warnings = #calls.warnings
        syntheticQuests[1] = nil
        calls.events[EVENT_QUEST_REMOVED](0, isCompleted, 1, "Other", 0, 0, 1)
        assert(#calls.abandoned == 0 and #calls.warnings == warnings)
        calls.events[EVENT_CHATTER_END]()
        assert(#calls.abandoned == 1 and calls.abandoned[1] == 2)
    end
end)

Test("a quest handed in and a listed one given in the same slot is dropped at the end", function()
    local calls, addon = LoadAddon(nil, nil, { "Finished" })
    addon.AddAlways("Listed")
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    calls.events[EVENT_QUEST_COMPLETE_DIALOG](0, 1)
    syntheticQuests[1] = nil
    calls.events[EVENT_QUEST_REMOVED](0, true, 1, "Finished", 0, 0, 1)
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    syntheticQuests[1] = { name = "Listed", canAbandon = true }
    addon.HandleQuestAdded(1, 1, "Listed")
    assert(#calls.abandoned == 0)
    calls.events[EVENT_CHATTER_END]()
    assert(#calls.abandoned == 1)
end)

Test("a giver of several quests gives a listed one once per conversation", function()
    local calls, addon = LoadAddon(nil, nil, {})
    addon.AddAlways("Listed")
    -- The giver offers whatever isn't in the journal, so a drop in mid-conversation would never end.
    local offers, given = { "Listed", "Wanted" }, 0
    local function NextOffer()
        for slot, name in ipairs(offers) do
            if syntheticQuests[slot] == nil then return slot, name end
        end
    end
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    local slot, name = NextOffer()
    while slot do
        given = given + 1
        assert(given <= 2, "a listed quest was given again in the same conversation")
        calls.events[EVENT_QUEST_OFFERED](0)
        syntheticQuests[slot] = { name = name, canAbandon = true }
        addon.HandleQuestAdded(1, slot, name)
        calls.events[EVENT_CHATTER_BEGIN](0, 1)
        slot, name = NextOffer()
    end
    assert(given == 2 and #calls.abandoned == 0)
    calls.events[EVENT_CHATTER_END]()
    assert(#calls.abandoned == 1 and calls.abandoned[1] == 1 and syntheticQuests[2].name == "Wanted")
end)

Test("a quest offered without a conversation is held, and one added after the end is dropped at once", function()
    local calls, addon = LoadAddon(nil, nil, { "Listed", "Late" })
    addon.AddAlways("Listed")
    addon.AddAlways("Late")
    calls.events[EVENT_QUEST_OFFERED](0)
    addon.HandleQuestAdded(1, 1, "Listed")
    assert(#calls.abandoned == 0)
    calls.events[EVENT_CHATTER_END]()
    assert(#calls.abandoned == 1)
    addon.HandleQuestAdded(1, 2, "Late")
    assert(#calls.abandoned == 2 and calls.abandoned[2] == 2)
end)

Test("unverifiable queued quests cannot drop replacements", function()
    local calls, addon = LoadAddon(nil, nil, { "Listed" })
    addon.AddAlways("Listed")
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    addon.HandleQuestAdded(1, 1, "Listed")
    syntheticQuests[1] = { name = "Replacement", canAbandon = true }
    local warnings = #calls.warnings
    calls.events[EVENT_CHATTER_END]()
    assert(#calls.abandoned == 0 and #calls.warnings == warnings + 1)
end)

Test("manual drop remains immediate during conversation", function()
    local calls, addon = LoadAddon(nil, nil, { "Manual" })
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    assert(addon.DropNow(1, "Manual"))
    assert(#calls.abandoned == 1)
end)

Test("invalid pickup boundaries report and never abandon", function()
    local calls, addon = LoadAddon(nil, nil, { "Listed" })
    addon.AddAlways("Listed")
    addon.HandleQuestAdded(1, 77, "Listed")
    addon.HandleQuestAdded(1, 1, nil)
    assert(#calls.abandoned == 0)
    assert(#calls.warnings >= 2)
end)

Test("message destinations are independent and both-off skips the library", function()
    local calls, addon = LoadAddon(nil, nil, {})
    local function LastWarning() return calls.warnings[#calls.warnings] end
    addon.SetMessageDestination("questDrop", "hud", false)
    addon.SetMessageDestination("questDrop", "chat", false)
    local before = #calls.warnings
    addon.SendMessage("questDrop", "message")
    assert(#calls.warnings == before)
    addon.SetMessageDestination("questDrop", "chat", true)
    addon.SendMessage("questDrop", "chat only")
    assert(LastWarning().chat == "chat only" and LastWarning().hud == nil)
    assert(LastWarning().restricted == true and LastWarning().token == "test-token")
    addon.SetMessageDestination("questDrop", "chat", false)
    addon.SetMessageDestination("questDrop", "hud", true)
    addon.SendMessage("questDrop", "hud only")
    assert(LastWarning().chat == nil and LastWarning().hud == "hud only")
    addon.SetMessageDestination("questDrop", "chat", true)
    addon.SendMessage("questDrop", "both")
    assert(LastWarning().chat == "both" and LastWarning().hud == "both")
end)

Test("Drop Now works while disabled and does not alter the Auto-Refuse list", function()
    local calls, addon = LoadAddon(nil, nil, { "Manual Quest" })
    addon.AddAlways("Keep Entry")
    addon.SetEnabled(false)
    local before = DeepCopy(addon.GetSelectedAutoRefuseList())
    assert(addon.DropNow(1, "Manual Quest"))
    assert(#calls.abandoned == 1)
    assert(DeepEqual(addon.GetSelectedAutoRefuseList(), before))
end)

Test("stale manual selection is rejected without abandonment", function()
    local calls, addon = LoadAddon(nil, nil, { "Current Quest" })
    assert(not addon.DropNow(1, "Old Quest"))
    assert(not addon.DropNow(77, "Current Quest"))
    assert(#calls.abandoned == 0)
end)

Test("character lists start blank and confirmed copying replaces only that list", function()
    local saved = {
        Default = {
            account = {
                ["$AccountWide"] = {
                    version = 1,
                    enabled = false,
                    messages = {
                        enabledChanged = { hud = false, chat = true },
                        questDrop = { hud = false, chat = true },
                        error = { hud = true, chat = true },
                    },
                    autoRefuse = { "Shared One", "Shared Two" },
                },
            },
        },
    }
    local calls, addon = LoadAddon(saved, nil, {})
    addon.SetUseAccountWideList(false)
    assert(#addon.state.character.autoRefuse == 0)
    local dropdown = FindOption(calls.optionControls, "dropdown", "Copy from")
    local go = FindOption(calls.optionControls, "button", "Go")
    assert(go.disabled() == true)
    dropdown.setFunc("$AccountWide")
    assert(go.disabled() == false)
    go.func()
    assert(calls.dialogData.sourceLabel == "Account-wide")
    local question = calls.dialogDefinition.mainText.text({ data = calls.dialogData })
    assert(question:find("Skip conversation", 1, true) and question:find("Skip all dialog", 1, true))
    assert(question:find("Skip books", 1, true))
    assert(#addon.state.character.autoRefuse == 0)
    dropdown.setFunc("$AccountWide")
    go.func()
    calls.dialogDefinition.buttons[1].callback({ data = calls.dialogData })
    assert(#addon.state.character.autoRefuse == 2)
    assert(addon.state.character.autoRefuse[1] == "Shared One")
    assert(addon.state.accountWide.enabled == false)
    assert(addon.state.accountWide.messages.enabledChanged.chat == true)
    addon.AddAlways("Character Only")
    assert(not addon.ContainsName("Character Only", addon.state.accountWide.autoRefuse))
end)

local function SavedByReleasedCode()
    local saved = {
        Default = {
            account = {
                ["$AccountWide"] = { version = 1, enabled = false, autoRefuse = { "Shared" } },
                [101] = { version = 1, useAccountWideList = false, autoRefuse = { "Own One", "Own Two" } },
            },
        },
    }
    LoadAddon(saved, nil, {}, true)
    assert(saved.Default.account["$AccountWide"].talkNormally == nil)
    return saved
end

Test("settings from the last release load unchanged with every quest ticked", function()
    local saved = SavedByReleasedCode()
    local before = DeepCopy(saved)
    local _, addon = LoadAddon(saved, nil, {})
    for key, profile in pairs(before.Default.account) do
        for field, value in pairs(profile) do
            assert(DeepEqual(saved.Default.account[key][field], value), "changed: " .. field)
        end
    end
    assert(next(addon.state.accountWide.talkNormally) == nil and next(addon.state.character.talkNormally) == nil)
    assert(addon.state.accountWide.skipAllDialog == "none" and addon.state.character.skipAllDialog == "none")
    assert(next(addon.state.accountWide.questGivers) == nil and addon.state.accountWide.listSort == "giver")
    assert(next(addon.state.accountWide.closedGivers) == nil)
    assert(addon.state.accountWide.pauseKey == "shift")
    assert(addon.state.accountWide.skipBooks == "none" and addon.state.character.skipBooks == "none")
end)

Test("the last release can still read and change the new settings", function()
    local saved = SavedByReleasedCode()
    local _, addon = LoadAddon(saved, nil, {})
    addon.SetSkipConversation({ "Giver Two" }, false)
    addon.SetSectionOpen("messages", false)
    addon.ToggleGiverOpen("Giver One")
    addon.SetSkipAllDialog("pvp")
    addon.SetListSort("name")
    addon.SetPauseKey("alt")
    addon.SetSkipBooks("notQuest")
    addon.state.accountWide.questGivers["Own One"] = { "Giver One", "Giver Two" }
    local before = DeepCopy(saved)
    local _, released = LoadAddon(saved, nil, {}, true)
    assert(DeepEqual(saved, before))
    assert(released.RemoveAlways("Own Two") and released.AddAlways("Own Three"))
    local _, again = LoadAddon(saved, nil, {})
    assert(DeepEqual(again.GetSelectedAutoRefuseList(), { "Own One", "Own Three" }))
    assert(again.GetSelectedProfile().skipAllDialog == "pvp" and again.state.accountWide.listSort == "name")
    assert(again.state.accountWide.pauseKey == "alt" and again.GetSelectedProfile().skipBooks == "notQuest")
    assert(DeepEqual(again.GetSelectedProfile().talkNormally, { ["Giver Two"] = true }))
    assert(DeepEqual(again.state.accountWide.closedSections, { messages = true }))
    assert(DeepEqual(again.state.accountWide.closedGivers, { ["Giver One"] = true }))
end)

Test("an unticked quest from before the tick belonged to the giver is dropped on load", function()
    local saved = SavedByReleasedCode()
    local profiles = saved.Default.account
    profiles["$AccountWide"].questGivers = { ["Kill Enemy Dragonknights"] = { "Bounty Board" } }
    profiles["$AccountWide"].talkNormally = { ["Kill Enemy Dragonknights"] = true, ["Bounty Board"] = true }
    profiles[101].talkNormally = { ["Kill Enemy Dragonknights"] = true }
    profiles[102] = { version = 1, autoRefuse = {}, talkNormally = { Shared = true, ["Bounty Board"] = true } }
    LoadAddon(saved, nil, {})
    assert(DeepEqual(profiles["$AccountWide"].talkNormally, { ["Bounty Board"] = true }))
    assert(next(profiles[101].talkNormally) == nil)
    assert(DeepEqual(profiles[102].talkNormally, { ["Bounty Board"] = true }))
    -- A character's settings without any shared ones, as after editing the file.
    LoadAddon({ Default = { account = { [101] = { version = 1, talkNormally = { Quest = true } } } } }, nil, {})
    assert(next(QuestBlocker.state.character.talkNormally) == nil)
end)

Test("malformed skip settings are refused and left as they were", function()
    local invalid = {
        { "$AccountWide", "talkNormally", { "Quest" } },
        { "$AccountWide", "talkNormally", { Quest = false } },
        { "$AccountWide", "closedSections", { "messages" } },
        { "$AccountWide", "closedSections", { messages = false } },
        { 101, "closedSections", {} },
        { "$AccountWide", "closedGivers", { "Giver" } },
        { "$AccountWide", "closedGivers", { Giver = false } },
        { 101, "closedGivers", {} },
        { "$AccountWide", "skipAllDialog", "sometimes" },
        { "$AccountWide", "skipAllDialog", true },
        { "$AccountWide", "questGivers", { Quest = "Giver" } },
        { "$AccountWide", "questGivers", { Quest = { "Giver", "Giver" } } },
        { "$AccountWide", "listSort", "age" },
        { "$AccountWide", "skipBooks", "quest" },
        { 101, "skipBooks", true },
        { "$AccountWide", "pauseKey", "space" },
        { "$AccountWide", "pauseKey", true },
        { 101, "talkNormally", "Quest" },
        { 101, "skipAllDialog", "PvP" },
        { 101, "questGivers", {} },
        { 101, "listSort", "name" },
        { 101, "pauseKey", "shift" },
    }
    for _, item in ipairs(invalid) do
        local saved = SavedByReleasedCode()
        saved.Default.account[item[1]][item[2]] = item[3]
        local before = DeepCopy(saved)
        local ok = pcall(LoadAddon, saved, nil, {})
        assert(not ok and lastCalls.constructors == 0, "accepted: " .. item[2])
        assert(DeepEqual(saved, before), "changed: " .. item[2])
    end
end)

Test("the list, ticks, Skip all dialog and Skip books switch together", function()
    local _, addon = LoadAddon(nil, nil, {})
    addon.SetSkipBooks("all")
    addon.AddAlways("Shared")
    addon.SetSkipConversation({ "Giver" }, false)
    addon.SetSkipAllDialog("all")
    addon.SetUseAccountWideList(false)
    local own = addon.GetSelectedProfile()
    assert(#own.autoRefuse == 0 and next(own.talkNormally) == nil and own.skipAllDialog == "none"
        and own.skipBooks == "none")
    addon.AddAlways("Shared")
    addon.SetSkipBooks("notQuest")
    addon.SetSkipAllDialog("pvp")
    assert(own.talkNormally.Giver == nil and addon.state.accountWide.talkNormally.Giver == true)
    addon.SetUseAccountWideList(true)
    local shared = addon.GetSelectedProfile()
    assert(shared.talkNormally.Giver == true and shared.skipAllDialog == "all" and shared.skipBooks == "all")
end)

Test("copying replaces the list, ticks, Skip all dialog and Skip books and nothing else", function()
    local _, addon = LoadAddon(nil, nil, {})
    local account = addon.state.accountWide
    addon.AddAlways("Shared")
    addon.SetSkipConversation({ "Giver" }, false)
    addon.SetSkipAllDialog("all")
    addon.SetSkipBooks("notQuest")
    addon.SetListSort("giver")
    account.questGivers.Shared = { "Giver" }
    addon.SetUseAccountWideList(false)
    addon.AddAlways("Own")
    addon.SetSkipConversation({ "Own Giver" }, false)
    local before = DeepCopy(account)
    assert(addon.CopyProfile("$AccountWide", addon.GetSelectedAutoRefuseList()))
    local own = addon.GetSelectedProfile()
    assert(own == addon.state.character and own.useAccountWideList == false)
    assert(DeepEqual(own.autoRefuse, { "Shared" }) and DeepEqual(own.talkNormally, { Giver = true }))
    assert(own.skipAllDialog == "all" and own.questGivers == nil and own.listSort == nil
        and own.closedSections == nil and own.closedGivers == nil)
    assert(own.pauseKey == nil and own.skipBooks == "notQuest")
    addon.SetSkipConversation({ "Giver" }, true)
    addon.SetSkipAllDialog("none")
    assert(DeepEqual(account, before), "the source must be left alone")
end)

-- Plays one pickup as recorded in the game. The name is gone when the last quest of a conversation arrives.
local function PickUp(calls, addon, slot, questName, speaker, isLast)
    calls.speaker = speaker
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    calls.events[EVENT_QUEST_OFFERED](0)
    AcceptOfferedQuest()
    if isLast then calls.speaker = nil end
    syntheticQuests[slot] = { name = questName, canAbandon = true }
    addon.HandleQuestAdded(1, slot, questName)
    if isLast then calls.events[EVENT_CHATTER_END]() end
end

local function Givers(addon, questName) return addon.state.accountWide.questGivers[questName] end

Test("the giver of every quest is learned, from people and boards", function()
    local calls, addon = LoadAddon(nil, nil, {})
    PickUp(calls, addon, 1, "First", "Giver One", false)
    PickUp(calls, addon, 2, "Second", "Giver One", true)
    PickUp(calls, addon, 3, "Bounty", "Mission Board", true)
    assert(DeepEqual(Givers(addon, "First"), { "Giver One" }) and DeepEqual(Givers(addon, "Second"), { "Giver One" }))
    assert(DeepEqual(Givers(addon, "Bounty"), { "Mission Board" }))
    assert(calls.accepted == 3, "the game's own function must still run")
end)

Test("a second giver is added once and another character sees both", function()
    local calls, addon = LoadAddon(nil, nil, {})
    for _, speaker in ipairs({ "Giver One", "Giver Two", "Giver One" }) do
        PickUp(calls, addon, 1, "Quest", speaker, true)
    end
    assert(DeepEqual(Givers(addon, "Quest"), { "Giver One", "Giver Two" }))
    addon.SetUseAccountWideList(false)
    assert(addon.state.character.questGivers == nil)
    local saved = DeepCopy(QuestBlocker_SavedVariables)
    saved.Default.account[101] = nil
    local _, other = LoadAddon(saved, nil, {})
    assert(DeepEqual(Givers(other, "Quest"), { "Giver One", "Giver Two" }))
end)

Test("givers are learned while disabled and before a listed quest is dropped", function()
    local calls, addon = LoadAddon(nil, nil, {})
    addon.AddAlways("Listed")
    PickUp(calls, addon, 1, "Listed", "Giver One", true)
    assert(#calls.abandoned == 1 and DeepEqual(Givers(addon, "Listed"), { "Giver One" }))
    addon.SetEnabled(false)
    PickUp(calls, addon, 1, "Other", "Giver Two", true)
    assert(#calls.abandoned == 1 and DeepEqual(Givers(addon, "Other"), { "Giver Two" }))
end)

Test("a quest given without an offer, or arriving after the end, still has its giver", function()
    local calls, addon = LoadAddon(nil, nil, { "Given", "Late" })
    calls.speaker = "Giver One"
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    addon.HandleQuestAdded(1, 1, "Given")
    assert(DeepEqual(Givers(addon, "Given"), { "Giver One" }))
    calls.events[EVENT_QUEST_OFFERED](0)
    AcceptOfferedQuest()
    calls.speaker = nil
    calls.events[EVENT_CHATTER_END]()
    addon.HandleQuestAdded(1, 2, "Late")
    assert(DeepEqual(Givers(addon, "Late"), { "Giver One" }))
end)

Test("shared quests and pickups outside a conversation record nobody", function()
    local calls, addon = LoadAddon(nil, nil, { "Found", "Shared", "Offered" })
    addon.HandleQuestAdded(1, 1, "Found")
    calls.sharedName = "Shared"
    AcceptSharedQuest(7)
    addon.HandleQuestAdded(1, 2, "Shared")
    -- A share accepted while someone is offering another quest.
    calls.speaker = "Giver One"
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    calls.events[EVENT_QUEST_OFFERED](0)
    AcceptSharedQuest(7)
    AcceptOfferedQuest()
    addon.HandleQuestAdded(1, 2, "Shared")
    addon.HandleQuestAdded(1, 3, "Offered")
    assert(Givers(addon, "Found") == nil and Givers(addon, "Shared") == nil)
    assert(DeepEqual(Givers(addon, "Offered"), { "Giver One" }))
end)

Test("an offer that gave nothing is forgotten when the next conversation starts", function()
    local calls, addon = LoadAddon(nil, nil, { "Quest" })
    calls.speaker = "Giver One"
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    AcceptOfferedQuest()
    calls.events[EVENT_CHATTER_END]()
    calls.speaker = "Giver Two"
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    addon.HandleQuestAdded(1, 1, "Quest")
    assert(DeepEqual(Givers(addon, "Quest"), { "Giver Two" }))
end)

-- A small stand-in for the game. giver.start(state) returns the choices at the start. A choice is { text, kind } with
-- quest = the quest it gives, pages = the pages of its offer, handIn = the slot it hands in, or to = its next page.
-- It returns what was picked, and ends with "close", "player" (left open) or "game" (the game ended it).
local function Talk(calls, addon, giver)
    local state = giver.state or { nextSlot = 1 }
    giver.state = state
    local path, steps = {}, 0
    calls.speaker = giver.name
    calls.farewell = { "", "", giver.isFarewellRed == true }
    local function Added(quest)
        state.nextSlot = state.nextSlot + 1
        syntheticQuests[state.nextSlot] = { name = quest, canAbandon = true }
        addon.HandleQuestAdded(1, state.nextSlot, quest)
    end
    local function Show(choices, body)
        calls.selected, calls.choices = nil, choices
        if body then
            calls.farewell[1] = giver.canGoBack and "Back" or ""
            calls.events[EVENT_CONVERSATION_UPDATED](0, body, #choices)
        else
            calls.farewell[1] = ""
            calls.events[EVENT_CHATTER_BEGIN](0, #choices)
        end
    end
    local function Finish(how)
        path[#path + 1] = how
        calls.speaker = nil
        if how ~= "player" then calls.events[EVENT_CHATTER_END]() end
        return table.concat(path, ", ")
    end
    Show(giver.start(state))
    while true do
        steps = steps + 1
        assert(steps < 40, "endless conversation: " .. table.concat(path, ", "))
        if calls.selected == nil then return Finish("player") end
        if calls.selected == "close" then return Finish("close") end
        if calls.selected == "start" then
            path[#path + 1] = "back"
            -- Which event answers ResetChatter isn't known, so the tests use both.
            Show(giver.start(state), giver.isBackAnUpdate and "Welcome back" or nil)
        else
            local choice = calls.choices[calls.selected]
            path[#path + 1] = choice.text
            if choice.quest then
                for page = 1, choice.pages or 1 do
                    local accepted = calls.accepted or 0
                    calls.offer = choice.isRefused and "Page " .. page % 2 or choice.offer or choice.quest .. page
                    calls.events[EVENT_QUEST_OFFERED](0)
                    if calls.accepted ~= accepted + 1 then return Finish("player") end
                end
                if not choice.isImpossible then Added(choice.quest) end
                if choice.isLast then return Finish("game") end
                Show(giver.start(state))
            elseif choice.handIn then
                local completed = calls.completed or 0
                calls.events[EVENT_QUEST_COMPLETE_DIALOG](0, choice.handIn)
                if calls.completed ~= completed + 1 then return Finish("player") end
                local name = syntheticQuests[choice.handIn].name
                syntheticQuests[choice.handIn] = nil
                calls.events[EVENT_QUEST_REMOVED](0, true, choice.handIn, name, 0, 0, 1)
                Show(giver.start(state))
            else
                Show(choice.to or {}, choice.text .. " answer")
            end
        end
    end
end

local function Choice(text, kind, extra)
    local choice = extra or {}
    choice.text, choice.kind = text, kind
    return choice
end
local function Chat(text, extra) return Choice(text, CHATTER_START_TALK, extra) end
local function Offer(quest, extra)
    extra = extra or {}
    extra.quest = quest
    return Choice("Offer", CHATTER_START_NEW_QUEST_BESTOWAL, extra)
end
local function InJournal(quest)
    for _, entry in pairs(syntheticQuests) do
        if entry.name == quest then return true end
    end
    return false
end
local function Fixed(name, ...)
    local choices = { ... }
    return { name = name, start = function() return choices end }
end
-- Gives each quest that isn't in the journal, all behind the same words, and then has something to say.
local function GiverOf(name, ...)
    local quests = { ... }
    return {
        name = name,
        start = function()
            for _, quest in ipairs(quests) do
                if not InJournal(quest) then return { Offer(quest, { pages = 2 }) } end
            end
            return { Chat("What else?") }
        end,
    }
end
local function LoadWithGiver(mode, listed, giver)
    local calls, addon = LoadAddon(nil, nil, {})
    for _, quest in ipairs(listed) do
        addon.AddAlways(quest)
        if giver then addon.state.accountWide.questGivers[quest] = { giver } end
    end
    addon.SetSkipAllDialog(mode)
    return calls, addon
end

Test("an unticked giver stays so when their quests are added, removed or learned", function()
    local calls, addon = LoadWithGiver("all", { "A", "B" }, "Giver")
    local function IsSkipped() return Talk(calls, addon, Fixed("Giver", Chat("Hello"))) ~= "player" end
    local function End() calls.events[EVENT_CHATTER_END]() end
    addon.SetSkipConversation({ "Giver" }, false)
    assert(not IsSkipped())
    End()
    addon.RemoveAlways("A")
    addon.AddAlways("A")
    addon.AddAlways("C")
    assert(not IsSkipped())
    syntheticQuests[1] = { name = "C", canAbandon = true }
    addon.HandleQuestAdded(1, 1, "C")
    End()
    assert(DeepEqual(addon.state.accountWide.questGivers.C, { "Giver" }) and not IsSkipped())
    End()
    for _, quest in ipairs({ "A", "B", "C" }) do addon.RemoveAlways(quest) end
    assert(not IsSkipped() and DeepEqual(addon.GetSelectedProfile().talkNormally, { Giver = true }))
    End()
    addon.SetSkipConversation({ "Giver" }, true)
    assert(IsSkipped() and not pcall(addon.SetSkipConversation, {}, false))
end)

Test("a known giver of several quests gives them all, and the listed ones are dropped at the end", function()
    local calls, addon = LoadWithGiver("none", { "Listed" }, "Giver")
    local giver = GiverOf("Giver", "Wanted", "Listed", "Also wanted")
    assert(Talk(calls, addon, giver) == "Offer, Offer, Offer, What else?, close")
    assert(#calls.abandoned == 1 and not InJournal("Listed") and InJournal("Wanted") and InJournal("Also wanted"))
    assert(calls.accepted == 6)
    assert(DeepEqual(addon.state.accountWide.questGivers["Also wanted"], { "Giver" }))
    assert(Talk(calls, addon, giver) == "Offer, What else?, close" and #calls.abandoned == 2)
end)

Test("a board that ends the conversation itself can be used over and over", function()
    local calls, addon = LoadWithGiver("none", { "Listed" }, "Mission Board")
    local board = Fixed("Mission Board", Offer("Listed", { isLast = true }))
    for count = 1, 3 do
        assert(Talk(calls, addon, board) == "Offer, game")
        assert(#calls.abandoned == count and addon.state.conversation == nil)
    end
end)

Test("a hand-in goes first, and a listed quest from the same conversation is still dropped", function()
    local calls, addon = LoadWithGiver("none", { "Listed" }, "Giver")
    syntheticQuests[1] = { name = "Finished", canAbandon = true }
    local giver = {
        name = "Giver",
        start = function()
            local choices = {}
            if not InJournal("Listed") then choices[1] = Offer("Listed") end
            if InJournal("Finished") then
                choices[#choices + 1] = Choice("Hand in", CHATTER_START_COMPLETE_QUEST, { handIn = 1 })
            end
            return choices
        end,
    }
    assert(Talk(calls, addon, giver) == "Hand in, Offer, close")
    assert(calls.completed == 1 and #calls.abandoned == 1 and next(syntheticQuests) == nil)
end)

Test("a hand-in that the game would warn about is left to the player", function()
    local calls, addon = LoadWithGiver("all", {})
    syntheticQuests[1] = { name = "Finished", canAbandon = true }
    calls.rewards = { { { rewardType = "item", amount = 500 }, { rewardType = "currency", amount = 101 } } }
    local giver = Fixed("Giver", Choice("Hand in", CHATTER_START_COMPLETE_QUEST, { handIn = 1 }))
    assert(Talk(calls, addon, giver) == "Hand in, player" and calls.completed == nil)
end)

Test("who is skipped follows the list, its ticks, Skip all dialog and the zone", function()
    local function Run(mode, listed, untick, zone, disabled)
        local calls, addon = LoadWithGiver(mode, listed, "Giver")
        if untick then addon.SetSkipConversation({ untick }, false) end
        if zone then calls[zone] = true end
        if disabled then addon.SetEnabled(false) end
        return Talk(calls, addon, Fixed("Giver", Chat("Hello"))) ~= "player"
    end
    assert(not Run("none", {}) and Run("none", { "A" }) and Run("none", { "A", "B" }))
    assert(not Run("none", { "A", "B" }, "Giver") and not Run("all", { "A", "B" }, "Giver"))
    assert(Run("none", { "A" }, "Someone else") and Run("none", { "A" }, "A") and not Run("all", {}, "Giver"))
    assert(Run("all", {}) and not Run("pvp", {}))
    assert(Run("pvp", {}, nil, "isInCyrodiil") and Run("pvp", {}, nil, "isInImperialCity"))
    assert(not Run("none", {}, nil, "isInCyrodiil") and not Run("pvp", { "A" }, "Giver", "isInCyrodiil"))
    assert(not Run("all", { "A" }, nil, "isInCyrodiil", true))
end)

Test("unticking brings the conversation back and ticking skips it again", function()
    local calls, addon = LoadWithGiver("all", { "A" }, "Giver")
    local giver = Fixed("Giver", Chat("Hello"))
    addon.SetSkipConversation({ "Giver" }, false)
    assert(Talk(calls, addon, giver) == "player")
    calls.events[EVENT_CHATTER_END]()
    addon.SetSkipConversation({ "Giver" }, true)
    assert(Talk(calls, addon, giver) == "Hello, close")
end)

Test("red choices, services and unknown choices are left to the player", function()
    local function Run(...)
        local calls, addon = LoadWithGiver("all", {})
        return Talk(calls, addon, Fixed("Giver", ...))
    end
    assert(Run(Chat("Hello"), Chat("Betray", { red = true })) == "player")
    assert(Run(Offer("Quest"), Chat("Betray", { red = true })) == "player")
    for _, service in ipairs({ CHATTER_START_SHOP, CHATTER_START_BANK, CHATTER_START_GUILDBANK, CHATTER_START_STABLE,
        CHATTER_START_TRADINGHOUSE, CHATTER_START_CRAFT, CHATTER_START_ARMORY, CHATTER_START_COMPANION_MENU }) do
        assert(Run(Chat("Hello"), Choice("Service", service)) == "player")
    end
    assert(Run(Chat("Hello"), Chat("Take me to Daggerfall", { teleport = 7 })) == "player")
    assert(Run(Chat("Hello"), Choice("Pay", CHATTER_TALK_CHOICE_PAY_BOUNTY)) == "Hello, close")
    assert(Run(Choice("Pay", CHATTER_TALK_CHOICE_PAY_BOUNTY)) == "player")
    assert(Run(Choice("Give gold", CHATTER_TALK_CHOICE_MONEY)) == "player")
    assert(Run(Choice("Place the goods", CHATTER_START_ADVANCE_COMPLETABLE_QUEST_CONDITIONS)) == "player")
    assert(Run() == "close")
    local calls, addon = LoadWithGiver("all", {})
    local giver = Fixed("Giver", Chat("Hello"))
    giver.isFarewellRed = true
    assert(Talk(calls, addon, giver) == "player")
end)

Test("branches are followed to the end, and back to the start when the game offers it", function()
    local quest = Offer("Hidden", { isLast = true })
    local function Branching(canGoBack)
        local giver = Fixed("Giver", Chat("First", { to = { Choice("Go on", CHATTER_TALK_CHOICE,
            { to = { Choice("Go on", CHATTER_TALK_CHOICE) } }) } }), Chat("Second", { to = { quest } }))
        giver.canGoBack = canGoBack
        return giver
    end
    local calls, addon = LoadWithGiver("all", {})
    assert(Talk(calls, addon, Branching(true)) == "First, Go on, Go on, back, Second, Offer, game")
    assert(Talk(calls, addon, Branching(false)) == "First, Go on, Go on, close")
    local answered = Branching(true)
    answered.isBackAnUpdate = true
    assert(Talk(calls, addon, answered) == "First, Go on, Go on, back, Second, Offer, game")
end)

Test("a conversation with an arresting guard is left alone", function()
    local calls, addon = LoadWithGiver("all", {})
    calls.isUnderArrest = true
    assert(Talk(calls, addon, Fixed("Guard", Chat("What did I do?"))) == "player")
end)

Test("talk that was never picked goes first", function()
    local calls, addon = LoadWithGiver("all", {})
    assert(Talk(calls, addon, Fixed("Giver", Chat("Old", { chosenBefore = true }), Chat("New"))) == "New, close")
end)

Test("talk that leads back to itself ends", function()
    local again = Choice("Again", CHATTER_TALK_CHOICE)
    again.to = { again }
    local calls, addon = LoadWithGiver("all", {})
    assert(Talk(calls, addon, Fixed("Giver", again)) == "Again, Again, close")
end)

Test("a quest that can't be given is left to the player instead of being picked for ever", function()
    local calls, addon = LoadWithGiver("all", {})
    assert(Talk(calls, addon, Fixed("Giver", Offer("Quest", { isImpossible = true }))) == "Offer, player")
    calls, addon = LoadWithGiver("all", {})
    assert(Talk(calls, addon, Fixed("Giver", Offer("Quest", { isRefused = true, pages = 6 }))) == "Offer, player")
    assert(calls.accepted == 2)
    calls, addon = LoadWithGiver("all", {})
    local first, second = Offer("One", { offer = "Same words" }), Offer("Two", { offer = "Same words" })
    assert(Talk(calls, addon, { name = "Giver", start = function()
        return not InJournal("One") and { first } or not InJournal("Two") and { second } or {}
    end }) == "Offer, Offer, close")
end)

Test("an offer without a conversation is left to the player", function()
    local calls, addon = LoadWithGiver("all", {})
    calls.events[EVENT_QUEST_OFFERED](0)
    assert(calls.accepted == nil)
    calls.events[EVENT_CHATTER_END]()
end)

Test("a normal conversation is left to the player, also at an offer or a hand-in", function()
    for _, setting in ipairs({ "none", "unticked", "disabled" }) do
        local calls, addon = LoadWithGiver(setting == "none" and "none" or "all", { "A" }, "Giver")
        if setting == "unticked" then addon.SetSkipConversation({ "Giver" }, false) end
        if setting == "disabled" then addon.SetEnabled(false) end
        syntheticQuests[1] = { name = "Finished", canAbandon = true }
        calls.speaker = setting == "none" and "Stranger" or "Giver"
        calls.choices = { Chat("Hello") }
        calls.events[EVENT_CHATTER_BEGIN](0, 1)
        calls.events[EVENT_CONVERSATION_UPDATED](0, "Answer", 1)
        calls.events[EVENT_QUEST_OFFERED](0)
        calls.events[EVENT_QUEST_COMPLETE_DIALOG](0, 1)
        assert(calls.selected == nil and calls.accepted == nil and calls.completed == nil, setting)
    end
end)

Test("who is skipped is decided once per conversation", function()
    local calls, addon = LoadWithGiver("all", {})
    calls.speaker, calls.choices = "Giver", { Chat("Hello"), Chat("More") }
    calls.events[EVENT_CHATTER_BEGIN](0, 2)
    addon.SetSkipAllDialog("none")
    calls.selected = nil
    calls.events[EVENT_CHATTER_BEGIN](0, 2)
    assert(calls.selected == 2)
end)

Test("a conversation cut off without an end doesn't carry over to someone else", function()
    local calls, addon = LoadWithGiver("none", { "A" }, "Giver")
    calls.speaker, calls.choices = "Giver", { Chat("Hello") }
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    assert(calls.selected == 1)
    calls.speaker, calls.selected = "Stranger", nil
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    assert(calls.selected == nil)
    syntheticQuests[1] = { name = "New", canAbandon = true }
    addon.HandleQuestAdded(1, 1, "New")
    assert(DeepEqual(addon.state.accountWide.questGivers.New, { "Stranger" }))
end)

-- Starts a conversation with the giver with this key down, and returns whether a choice was picked.
local function StartHolding(calls, key, giver)
    calls.keyDown, calls.speaker, calls.selected, calls.choices = key, giver, nil, { Chat("Hello") }
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    return calls.selected ~= nil
end
local function Arrive(addon, slot, quest)
    syntheticQuests[slot] = { name = quest, canAbandon = true }
    addon.HandleQuestAdded(1, slot, quest)
end

Test("a conversation started with the key held is left alone to its end, and the next one isn't", function()
    for _, mode in ipairs({ "none", "all" }) do
        local calls, addon = LoadWithGiver(mode, { "A", "B" }, "Giver")
        addon.state.accountWide.questGivers.B = nil
        assert(not StartHolding(calls, "shift", "Giver"))
        calls.keyDown = nil
        calls.events[EVENT_QUEST_OFFERED](0)
        AcceptOfferedQuest()
        Arrive(addon, 1, "A")
        -- The game starts the conversation again after each quest.
        calls.events[EVENT_CHATTER_BEGIN](0, 1)
        calls.events[EVENT_CONVERSATION_UPDATED](0, "Answer", 1)
        calls.events[EVENT_QUEST_COMPLETE_DIALOG](0, 1)
        assert(calls.selected == nil and calls.accepted == 1 and calls.completed == nil)
        Arrive(addon, 2, "B")
        calls.speaker = nil
        calls.events[EVENT_CHATTER_END]()
        assert(#calls.abandoned == 0 and addon.ContainsName("A", addon.GetSelectedAutoRefuseList()))
        assert(DeepEqual(Givers(addon, "B"), { "Giver" }), "the giver is still learned")
        assert(StartHolding(calls, nil, "Giver"))
        Arrive(addon, 3, "A")
        calls.events[EVENT_CHATTER_END]()
        assert(DeepEqual(calls.abandoned, { 3 }))
    end
end)

Test("only the chosen key counts, and None turns it off", function()
    for _, chosen in ipairs({ "shift", "ctrl", "alt", "none" }) do
        for _, held in ipairs({ "shift", "ctrl", "alt" }) do
            local calls, addon = LoadWithGiver("none", { "A" }, "Giver")
            local dropdown = FindOption(calls.optionControls, "dropdown", "Hold to pause QuestBlocker")
            for index, label in ipairs(dropdown.choices) do
                assert(dropdown.choicesValues[index] == label:lower())
            end
            dropdown.setFunc(chosen)
            assert(dropdown.getFunc() == chosen)
            assert(StartHolding(calls, held, "Giver") == (chosen ~= held), chosen .. " " .. held)
            Arrive(addon, 1, "A")
            calls.events[EVENT_CHATTER_END]()
            assert(#calls.abandoned == (chosen == held and 0 or 1), chosen .. " " .. held)
        end
    end
    assert(not pcall(QuestBlocker.SetPauseKey, "space"))
end)

Test("the key keeps a quest at the moment it is picked up, and only that one", function()
    local calls, addon = LoadWithGiver("none", { "Found", "Late", "Dropped" })
    calls.keyDown = "shift"
    Arrive(addon, 1, "Found")
    calls.keyDown = nil
    Arrive(addon, 2, "Dropped")
    assert(DeepEqual(calls.abandoned, { 2 }))
    -- Pressed late, in a conversation that isn't being skipped.
    assert(not StartHolding(calls, nil, "Stranger"))
    calls.keyDown = "shift"
    Arrive(addon, 3, "Late")
    calls.keyDown = nil
    Arrive(addon, 4, "Dropped")
    calls.events[EVENT_CHATTER_END]()
    assert(DeepEqual(calls.abandoned, { 2, 4 }))
end)

Test("the key pressed after a skipped conversation started doesn't stop the skipping", function()
    local calls = LoadWithGiver("none", { "A" }, "Giver")
    assert(StartHolding(calls, nil, "Giver"))
    calls.keyDown, calls.selected = "shift", nil
    calls.events[EVENT_CONVERSATION_UPDATED](0, "Answer", 1)
    assert(calls.selected == 1)
end)

Test("disabling in mid-conversation stops the skipping", function()
    local calls, addon = LoadWithGiver("all", {})
    calls.speaker, calls.choices = "Giver", { Chat("Hello") }
    calls.events[EVENT_CHATTER_BEGIN](0, 1)
    assert(calls.selected == 1)
    addon.SetEnabled(false)
    calls.selected = nil
    calls.events[EVENT_CONVERSATION_UPDATED](0, "Answer", 1)
    assert(calls.selected == nil)
end)

Test("the Skip all dialog drop-down follows the selected settings", function()
    local calls, addon = LoadAddon(nil, nil, {})
    local dropdown = FindOption(calls.optionControls, "dropdown", "Skip all dialog")
    assert(dropdown.getFunc() == "none")
    dropdown.setFunc("pvp")
    addon.SetUseAccountWideList(false)
    assert(dropdown.getFunc() == "none" and addon.state.accountWide.skipAllDialog == "pvp")
end)

-- Opens a book in the world and lets the game close it if the addon asked for that. Returns whether it was closed.
local function OpenBook(calls, title)
    local closedBefore = calls.booksClosed or 0
    if calls.bookEvents[EVENT_SHOW_BOOK] == nil then return false end
    calls.bookEvents[EVENT_SHOW_BOOK](0, title or "Title", "Body", 4, true, 12)
    if (calls.booksClosed or 0) == closedBefore then return false end
    assert(calls.booksClosed == closedBefore + 1)
    calls.bookEvents[EVENT_HIDE_BOOK](0)
    return true
end

local function LoadWithBooks(mode)
    local calls, addon = LoadAddon(nil, nil, {})
    addon.SetSkipBooks(mode)
    return calls, addon
end

Test("Skip books closes books only when it is on, in either window", function()
    local calls, addon = LoadAddon(nil, nil, {})
    assert(not OpenBook(calls))
    addon.SetSkipBooks("all")
    assert(OpenBook(calls) and calls.hiddenScenes[1] == "gamepad_loreReaderDefault")
    addon.SetSkipBooks("notQuest")
    assert(OpenBook(calls) and #calls.reopened == 0)
    addon.SetSkipBooks("none")
    assert(not OpenBook(calls))
    assert(not pcall(addon.SetSkipBooks, "quest"))
end)

Test("Skip books listens only while it is needed", function()
    local calls, addon = LoadAddon(nil, nil, {})
    local function Listening()
        local e = calls.bookEvents
        local reading = e[EVENT_SHOW_BOOK] ~= nil
        assert(reading == (e[EVENT_HIDE_BOOK] ~= nil))
        local quests = e[EVENT_QUEST_ADDED] ~= nil
        assert(quests == (e[EVENT_QUEST_ADVANCED] ~= nil))
        return (reading and "books" or "") .. (quests and " quests" or "")
    end
    assert(Listening() == "")
    addon.SetSkipBooks("all")
    assert(Listening() == "books")
    addon.SetSkipBooks("notQuest")
    assert(Listening() == "books quests")
    addon.SetEnabled(false)
    assert(Listening() == "" and not OpenBook(calls))
    addon.SetEnabled(true)
    assert(Listening() == "books quests")
    addon.SetUseAccountWideList(false)
    assert(Listening() == "")
    assert(addon.CopyProfile("$AccountWide", addon.GetSelectedAutoRefuseList()))
    assert(Listening() == "books quests")
    calls = LoadAddon(QuestBlocker_SavedVariables, nil, {})
    assert(calls.bookEvents[EVENT_SHOW_BOOK] ~= nil, "a saved setting must work after loading")
end)

Test("the pause key keeps a book open, and only that one", function()
    for _, mode in ipairs({ "all", "notQuest" }) do
        local calls = LoadWithBooks(mode)
        calls.keyDown = "shift"
        assert(not OpenBook(calls))
        calls.keyDown = nil
        assert(OpenBook(calls))
    end
end)

Test("a book opened up to 2 seconds after a quest starts or moves on stays open", function()
    for _, event in ipairs({ "quest-added", "quest-advanced" }) do
        local calls = LoadWithBooks("notQuest")
        calls.bookEvents[event](0, 1, "Quest")
        calls.now = calls.now + 2000
        assert(not OpenBook(calls))
        calls.now = calls.now + 1
        assert(OpenBook(calls))
    end
end)

Test("a skipped book reopens once when a quest starts or moves on up to 2 seconds later", function()
    for _, event in ipairs({ "quest-added", "quest-advanced" }) do
        local calls = LoadWithBooks("notQuest")
        assert(OpenBook(calls, "Quest Book"))
        calls.now = calls.now + 2000
        calls.isInWorld, calls.isClosingBook = false, true
        calls.bookEvents[event](0, 1, "Quest")
        calls.bookEvents[event](0, 1, "Quest")
        assert(#calls.reopened == 1)
        assert(DeepEqual(calls.reopened[1], { "Quest Book", "Body", 4, true, "image 12", 3 }))
    end
    local calls = LoadWithBooks("notQuest")
    assert(OpenBook(calls))
    calls.now = calls.now + 2001
    calls.bookEvents[EVENT_QUEST_ADVANCED](0, 1, "Quest")
    assert(#calls.reopened == 0)
end)

Test("a quest that moves on before the game has closed the book reopens it after that", function()
    local calls = LoadWithBooks("notQuest")
    calls.bookEvents[EVENT_SHOW_BOOK](0, "Title", "Body", 4, true, 12)
    calls.now = calls.now + 100
    calls.bookEvents[EVENT_QUEST_ADVANCED](0, 1, "Quest")
    assert(#calls.reopened == 0)
    calls.isInWorld = false -- the book is still showing, and the game may close it after our handler
    calls.bookEvents[EVENT_HIDE_BOOK](0)
    assert(#calls.reopened == 0)
    calls.isClosingBook = true
    calls.later()
    assert(#calls.reopened == 1)
    calls.later()
    assert(#calls.reopened == 1)
end)

Test("changing the settings forgets the last book and quest", function()
    local calls, addon = LoadWithBooks("notQuest")
    calls.bookEvents[EVENT_QUEST_ADVANCED](0, 1, "Quest")
    addon.SetSkipBooks("notQuest")
    assert(OpenBook(calls))
    addon.SetSkipBooks("notQuest")
    calls.bookEvents[EVENT_QUEST_ADVANCED](0, 1, "Quest")
    assert(#calls.reopened == 0)
end)

Test("a book opened in a conversation that was started with the pause key held stays open", function()
    local calls = LoadWithBooks("all")
    calls.speaker, calls.keyDown = "Giver", "shift"
    calls.events[EVENT_CHATTER_BEGIN](0, 0)
    calls.keyDown = nil
    assert(not OpenBook(calls))
    calls.events[EVENT_CHATTER_END]()
    assert(OpenBook(calls))
end)

Test("a skipped book doesn't reopen over another window, or after a later book", function()
    local calls = LoadWithBooks("notQuest")
    assert(OpenBook(calls))
    calls.isInWorld = false
    calls.bookEvents[EVENT_QUEST_ADVANCED](0, 1, "Quest")
    calls.isInWorld = true
    calls.bookEvents[EVENT_QUEST_ADVANCED](0, 1, "Quest")
    assert(#calls.reopened == 0)
    calls = LoadWithBooks("notQuest")
    assert(OpenBook(calls, "First"))
    calls.keyDown = "shift"
    assert(not OpenBook(calls, "Second"))
    calls.bookEvents[EVENT_QUEST_ADVANCED](0, 1, "Quest")
    assert(#calls.reopened == 0)
end)

Test("the Skip books drop-down follows the selected settings", function()
    local calls, addon = LoadAddon(nil, nil, {})
    local dropdown = FindOption(calls.optionControls, "dropdown", "Skip books")
    assert(DeepEqual(dropdown.choices, { "All", "None", "All except quest books" }))
    assert(DeepEqual(dropdown.choicesValues, { "all", "none", "notQuest" }))
    assert(dropdown.getFunc() == "none")
    dropdown.setFunc("notQuest")
    addon.SetUseAccountWideList(false)
    assert(dropdown.getFunc() == "none" and addon.state.accountWide.skipBooks == "notQuest")
end)

Test("copy validation rejects self-copy and unavailable sources", function()
    local calls, addon = LoadAddon(nil, nil, {})
    local shared = addon.GetSelectedAutoRefuseList()
    assert(addon.ValidateCopySource("$AccountWide", shared) == nil)
    assert(not addon.CopyProfile("missing", shared))
    assert(#calls.warnings >= 2)
end)

Test("quest cycling matches QuestCycleHotKeys and obeys enabled state", function()
    local _, addon = LoadAddon(nil, nil, {})
    QUEST_JOURNAL_MANAGER.quests = {
        { questIndex = 4 },
        { questIndex = 8 },
        { questIndex = 12 },
    }
    FOCUSED_QUEST_TRACKER.assistedData = { arg1 = 8 }
    addon.PreviousQuest()
    assert(FOCUSED_QUEST_TRACKER.tracked[1][2] == 4)
    FOCUSED_QUEST_TRACKER.assistedData = { arg1 = 4 }
    addon.PreviousQuest()
    assert(FOCUSED_QUEST_TRACKER.tracked[2][2] == 12)
    FOCUSED_QUEST_TRACKER.assistedData = nil
    addon.PreviousQuest()
    assert(#FOCUSED_QUEST_TRACKER.tracked == 2)
    addon.NextQuest()
    assert(FOCUSED_QUEST_TRACKER.nextCount == 1)
    addon.SetEnabled(false)
    addon.PreviousQuest()
    addon.NextQuest()
    assert(#FOCUSED_QUEST_TRACKER.tracked == 2)
    assert(FOCUSED_QUEST_TRACKER.nextCount == 1)
end)

Test("toggle and settings hotkeys use the registered panel and account state", function()
    local calls, addon = LoadAddon(nil, nil, {})
    addon.ToggleEnabled()
    assert(addon.state.accountWide.enabled == false)
    addon.ToggleEnabled()
    assert(addon.state.accountWide.enabled == true)
    addon.OpenSettings()
    assert(calls.openedPanel == addon.Settings.panel)
end)

Test("in-game Release Test Suite records its outcome", function()
    local calls, addon = LoadAddon(nil, nil, {})
    local passed, count, total = addon.RunReleaseTestSuite()
    assert(passed and count == total and total == 8)
    assert(addon.state.diagnostics.releaseSuite.testReports == "123456 | " .. ManifestVersion .. " | 8/8 tests passed")
    local recordedTiming = false
    for _, message in ipairs(calls.debug) do
        if message:find("Exact-name lookup performance:", 1, true) then recordedTiming = true end
    end
    assert(not recordedTiming, "The release suite reported an unneeded synthetic timing benchmark")
end)

Test("malformed release report is reported and replaced without changing other diagnostics", function()
    local diagnostic = { releaseSuite = { testReports = "not a valid report", other = "keep" }, unrelated = "keep" }
    local calls, addon = LoadAddon(nil, diagnostic, {})
    assert(addon.state.diagnosticsReady)
    assert(diagnostic.releaseSuite.testReports == nil)
    assert(diagnostic.releaseSuite.other == "keep" and diagnostic.unrelated == "keep")
    assert(#calls.debug > 0)
    assert(addon.RunReleaseTestSuite())
    assert(diagnostic.releaseSuite.testReports == "123456 | " .. ManifestVersion .. " | 8/8 tests passed")
end)

Test("malformed diagnostics containers are reported and preserved", function()
    local diagnostic = { releaseSuite = "invalid", unrelated = "keep" }
    local before = DeepCopy(diagnostic)
    local calls, addon = LoadAddon(nil, diagnostic, {})
    assert(not addon.state.diagnosticsReady and not addon.RunReleaseTestSuite())
    assert(DeepEqual(diagnostic, before) and #calls.debug > 0)
end)

Test("unit-only provider runs the existing suite and completes its review", function()
    local diagnostic = { unrelated = "keep", releaseSuite = { other = "keep" } }
    local _, addon = LoadAddon(nil, diagnostic, {})
    local suite = diagnostic.releaseSuite
    assert(next(suite.testEntries.guidedTestLists) == nil)
    assert(next(suite.testEntries.uiTriggers) == nil)
    assert(next(suite.guidedTestLists) == nil)
    local provider = addon.reviewtests
    local notifications = 0
    provider.SetRemote({ advanceTestEntry = function(entry)
        assert(entry == "unitTests")
        notifications = notifications + 1
        provider.writeReviewProgress("review-1", 101051, 1, 1)
    end })
    provider.beginReviewProgress("review-1", 101051)
    assert(suite.testReports == "123456 | " .. ManifestVersion .. " | IN PROGRESS")
    provider.TriggerUnitTests("review-1")
    assert(notifications == 1)
    assert(suite.unitSuite.reviewId == "review-1")
    assert(suite.unitSuite.passed == 8 and suite.unitSuite.total == 8)
    assert(#suite.unitSuite.failures == 0)
    assert(suite.testReports == "123456 | " .. ManifestVersion .. " | 1/1 tests passed | COMPLETE")
    assert(suite.testReportsApiVersion == 101051)
    assert(suite.other == "keep" and diagnostic.unrelated == "keep")
    local _, reloaded = LoadAddon(nil, diagnostic, {})
    assert(reloaded.state.diagnosticsReady and suite.unitSuite.reviewId == "review-1")
end)

Test("unit-only provider retains failures and rejects false completion", function()
    local _, addon = LoadAddon(nil, nil, {})
    addon.GetReleaseTests = function()
        return {
            { name = "passes", run = function() end },
            { name = "fails", run = function() error("deliberate failure") end },
        }
    end
    local provider = addon.reviewtests
    provider.SetRemote({ advanceTestEntry = function(entry) assert(entry == "unitTests") end })
    provider.beginReviewProgress("review-2", 101051)
    provider.TriggerUnitTests("review-2")
    local suite = addon.state.diagnostics.releaseSuite
    assert(suite.unitSuite.passed == 1 and suite.unitSuite.total == 2)
    assert(#suite.unitSuite.failures == 1)
    assert(suite.unitSuite.failures[1]:find("deliberate failure", 1, true))
    assert(not pcall(provider.writeReviewProgress, "review-2", 101051, 1, 1))
    assert(suite.testReports:find("IN PROGRESS", 1, true))
    provider.writeReviewProgress("review-2", 101051, 0, 1)
    assert(suite.testReports == "123456 | " .. ManifestVersion .. " | 0/1 tests passed | COMPLETE")
end)

Test("stale reviews and replaced remotes cannot record unit results", function()
    local _, addon = LoadAddon(nil, nil, {})
    local provider = addon.reviewtests
    local notifications, runs = 0, 0
    local replacement = { advanceTestEntry = function() notifications = notifications + 1 end }
    provider.SetRemote({ advanceTestEntry = function() notifications = notifications + 1 end })
    provider.beginReviewProgress("old", 101051)
    addon.GetReleaseTests = function()
        return { { name = "replace remote", run = function()
            runs = runs + 1
            provider.SetRemote(replacement)
        end } }
    end
    provider.TriggerUnitTests("old")
    assert(runs == 1 and notifications == 0)
    assert(addon.state.diagnostics.releaseSuite.unitSuite == nil)
    provider.beginReviewProgress("new", 101051)
    provider.TriggerUnitTests("old")
    assert(runs == 1 and notifications == 0)
    assert(addon.state.diagnostics.releaseSuite.testReportsReviewId == "new")
end)

Test("restarting a review while tests run discards the old result", function()
    local _, addon = LoadAddon(nil, nil, {})
    local provider = addon.reviewtests
    local notifications = 0
    provider.SetRemote({ advanceTestEntry = function() notifications = notifications + 1 end })
    provider.beginReviewProgress("old", 101051)
    addon.GetReleaseTests = function()
        return { { name = "start another review", run = function()
            provider.beginReviewProgress("new", 101051)
        end } }
    end
    provider.TriggerUnitTests("old")
    local suite = addon.state.diagnostics.releaseSuite
    assert(suite.testReportsReviewId == "new")
    assert(suite.testReports == "123456 | " .. ManifestVersion .. " | IN PROGRESS")
    assert(suite.unitSuite == nil and notifications == 0)
end)

Test("standalone run replaces review metadata without attributing old results", function()
    local calls, addon = LoadAddon(nil, nil, {})
    local provider = addon.reviewtests
    local suite = addon.state.diagnostics.releaseSuite
    local oldResult = { reviewId = "older", passed = 1, total = 1, failures = {} }
    suite.unitSuite = oldResult
    provider.SetRemote({ advanceTestEntry = function() error("stale notification") end })
    provider.beginReviewProgress("unfinished", 101051)
    addon.GetReleaseTests = function() return { { name = "pass", run = function() end } } end
    assert(addon.RunReleaseTestSuite())
    assert(suite.testReports == "123456 | " .. ManifestVersion .. " | 1/1 tests passed")
    assert(suite.testReportsReviewId == nil and suite.testReportsApiVersion == nil)
    assert(suite.unitSuite == oldResult)
    provider.TriggerUnitTests("unfinished")
    assert(suite.unitSuite == oldResult)
    local warned = false
    for _, message in ipairs(calls.debug) do
        if message:find("review", 1, true) then warned = true end
    end
    assert(warned, "Replacing an unfinished review must be reported")
end)

Test("standalone run clears metadata from a completed review", function()
    local _, addon = LoadAddon(nil, nil, {})
    local provider = addon.reviewtests
    provider.SetRemote({ advanceTestEntry = function()
        provider.writeReviewProgress("completed", 101051, 1, 1)
    end })
    provider.beginReviewProgress("completed", 101051)
    addon.GetReleaseTests = function() return { { name = "pass", run = function() end } } end
    provider.TriggerUnitTests("completed")
    local suite = addon.state.diagnostics.releaseSuite
    local result = suite.unitSuite
    assert(addon.RunReleaseTestSuite())
    assert(suite.testReportsReviewId == nil and suite.testReportsApiVersion == nil)
    assert(suite.testReports == "123456 | " .. ManifestVersion .. " | 1/1 tests passed")
    assert(suite.unitSuite == result)
end)

Test("interrupted standalone report remains incomplete and can be rerun", function()
    local _, addon = LoadAddon(nil, nil, {})
    addon.GetReleaseTests = function() error("suite unavailable") end
    assert(not pcall(addon.RunReleaseTestSuite))
    local suite = addon.state.diagnostics.releaseSuite
    assert(suite.testReports == "123456 | " .. ManifestVersion .. " | IN PROGRESS")
    assert(suite.testReportsReviewId == nil and suite.testReportsApiVersion == nil)
    local _, reloaded = LoadAddon(nil, QuestBlocker_Diagnostics, {})
    reloaded.GetReleaseTests = function() return { { name = "pass", run = function() end } } end
    assert(reloaded.RunReleaseTestSuite())
    assert(suite.testReports == "123456 | " .. ManifestVersion .. " | 1/1 tests passed")
end)

Test("malformed provider fields are reported and preserved", function()
    local diagnostic = { releaseSuite = {
        testEntries = { guidedTestLists = {}, uiTriggers = {} },
        guidedTestLists = {},
        unitSuite = "invalid",
    }, unrelated = "keep" }
    local before = DeepCopy(diagnostic)
    local calls, addon = LoadAddon(nil, diagnostic, {})
    assert(not addon.state.diagnosticsReady)
    assert(DeepEqual(diagnostic, before))
    local named = false
    for _, message in ipairs(calls.debug) do
        if message:find("unitSuite", 1, true) then named = true end
    end
    assert(named, "The malformed field must be named")
    assert(not addon.RunReleaseTestSuite())
end)

Test("malformed definitions and report metadata are reported and preserved", function()
    local invalid = {
        { field = "testEntries", value = "invalid" },
        { field = "guidedTestLists", value = { unexpected = {} } },
        { field = "testReportsApiVersion", value = "invalid" },
    }
    for _, item in ipairs(invalid) do
        local suite = {
            testEntries = { guidedTestLists = {}, uiTriggers = {} },
            guidedTestLists = {},
        }
        suite[item.field] = item.value
        local diagnostic = { releaseSuite = suite, unrelated = "keep" }
        local before = DeepCopy(diagnostic)
        local calls, addon = LoadAddon(nil, diagnostic, {})
        assert(not addon.state.diagnosticsReady and DeepEqual(diagnostic, before))
        local named = false
        for _, message in ipairs(calls.debug) do
            if message:find(item.field, 1, true) then named = true end
        end
        assert(named, "The malformed field must be named: " .. item.field)
    end
end)

if #failures > 0 then
    for _, failure in ipairs(failures) do print("FAIL " .. failure) end
    error(tostring(#failures) .. " of " .. tostring(testCount) .. " QuestBlocker tests failed")
end

print("OK - " .. tostring(testCount) .. " QuestBlocker tests passed")
