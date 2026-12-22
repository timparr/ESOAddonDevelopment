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

local function FindOption(options, optionType, name)
    for _, option in ipairs(options) do
        if option.type == optionType and option.name == name then return option end
    end
    error("Missing " .. optionType .. " option " .. name)
end

local function LoadAddon(savedVariables, diagnosticData, questNames)
    local calls = {
        events = {},
        constructors = 0,
        registrations = 0,
        warnings = {},
        abandoned = {},
        stringIds = {},
        debug = {},
    }
    lastCalls = calls
    QuestingTools = nil
    QuestingTools_SavedVariables = savedVariables
    QuestingTools_Diagnostics = diagnosticData
    syntheticQuests = {}
    for index, name in ipairs(questNames or {}) do
        syntheticQuests[index] = { name = name, canAbandon = true }
    end
    EVENT_ADD_ON_LOADED = "add-on-loaded"
    EVENT_QUEST_ADDED = "quest-added"
    EVENT_QUEST_REMOVED = "quest-removed"
    EVENT_MANAGER = {
        RegisterForEvent = function(_, addonName, eventCode, callback)
            calls.events[eventCode] = callback
        end,
        UnregisterForEvent = function() end,
    }
    GetDisplayName = function() return "account" end
    GetCurrentCharacterId = function() return 101 end
    GetUnitName = function() return "Test Character" end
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
        table.remove(syntheticQuests, index)
    end
    GetGameTimeMilliseconds = function() return math.floor(os.clock() * 1000) end
    GetTimeStamp = function() return 123456 end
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
            for _, option in ipairs(options) do
                if option.reference == "QuestingTools_ProfileCopySource" then
                    QuestingTools_ProfileCopySource = {
                        UpdateChoices = function(self, choices, values)
                            self.choices = choices
                            self.values = values
                        end,
                    }
                end
            end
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
    assert(loadstring(MainSource, "main.lua"))()
    assert(loadstring(SettingsSource, "QuestingTools_Settings.lua"))()
    assert(loadstring(UnitTestsSource, "QuestingTools_UnitTests.lua"))()
    calls.events[EVENT_ADD_ON_LOADED](1, "QuestingTools")
    return calls, QuestingTools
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
    assert(calls.registrations == 1 and calls.registeredName == "QuestingTools")
    assert(calls.debugGetter() == false)
    assert(calls.panelId == "QuestingToolsSettingsPanel")
    assert(calls.constructors == 2)
    assert(addon.state.activeQuests[1].name == "Alpha")
    assert(addon.state.activeQuests[2].name == "Beta")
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
    assert(QuestingTools == nil or QuestingTools.state.loaded == false)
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
    dropdown.setFunc("$AccountWide")
    go.func()
    assert(calls.dialogData.sourceLabel == "Account-wide")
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

Test("copy validation rejects self-copy and unavailable sources", function()
    local calls, addon = LoadAddon(nil, nil, {})
    local shared = addon.GetSelectedAutoRefuseList()
    assert(addon.ValidateCopySource("$AccountWide", shared) == nil)
    assert(not addon.CopyAutoRefuseList("missing", shared))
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
    local _, addon = LoadAddon(nil, nil, {})
    local passed, count, total = addon.RunReleaseTestSuite()
    assert(passed and count == total and total == 2)
    assert(addon.state.diagnostics.releaseSuite.testReports == "123456 | 0.1.0 | 2/2 tests passed")
end)

Test("malformed diagnostics are reported and preserved", function()
    local diagnostic = { releaseSuite = { testReports = "not a valid report" }, unrelated = "keep" }
    local before = DeepCopy(diagnostic)
    local calls, addon = LoadAddon(nil, diagnostic, {})
    assert(not addon.state.diagnosticsReady)
    assert(not addon.RunReleaseTestSuite())
    assert(DeepEqual(diagnostic, before))
    assert(#calls.debug > 0)
end)

if #failures > 0 then
    for _, failure in ipairs(failures) do print("FAIL " .. failure) end
    error(tostring(#failures) .. " of " .. tostring(testCount) .. " QuestingTools tests failed")
end

print("OK - " .. tostring(testCount) .. " QuestingTools tests passed")
