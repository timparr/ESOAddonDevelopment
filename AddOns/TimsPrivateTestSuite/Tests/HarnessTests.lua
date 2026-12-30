EVENT_ADD_ON_LOADED = 1
EVENT_PLAYER_ACTIVATED = 2
ADDON_STATE_DISABLED, ADDON_STATE_ENABLED = 1, 2
ADDON_STATE_NO_STATE, ADDON_STATE_TOC_LOADED = 3, 4
ADDON_STATE_DEPENDENCIES_DISABLED, ADDON_STATE_VERSION_MISMATCH = 5, 6
ADDON_STATE_ERROR_STATE_UNABLE_TO_LOAD = 7
SLASH_COMMANDS = {}
EVENT_MANAGER = { handlers = {} }
SI_DIALOG_CONFIRM = "Confirm"
SI_DIALOG_CANCEL = "Cancel"
dialogs = {}
reloaded, loggedOut = 0, 0
timestamp, gameTime, apiVersion, characterId = 1000, 5000, 101051, "character-1"
function GetTimeStamp() return timestamp end
function GetGameTimeMilliseconds() return gameTime end
function GetAPIVersion() return apiVersion end
function GetCurrentCharacterId() return characterId end
function Id64ToString(value) return value end
function ReloadUI() reloaded = reloaded + 1 end
function Logout() loggedOut = loggedOut + 1 end
messages = {}
CHAT_ROUTER = {}
function CHAT_ROUTER:AddDebugMessage(text) messages[#messages + 1] = text end
function d(text) CHAT_ROUTER:AddDebugMessage(text) end
function ZO_PreHook(object, name, hook)
    local original = assert(object[name])
    object[name] = function(...)
        if hook(...) then return end
        return original(...)
    end
    return original
end
function ZO_Dialogs_RegisterCustomDialog(name, definition) dialogs[name] = definition end
function ZO_Dialogs_ShowDialog(name, data)
    shownDialog, shownData = assert(dialogs[name]), data
end
function zo_callLater(callback) laterCallback = callback end
function GetAddOnManager() return addonManager end

local function MakeAddonManager(profileNames)
    local manager = { entries = {}, calls = 0, dependsOn = {} }
    local seen = {}
    for _, names in ipairs(profileNames) do
        for _, name in ipairs(names) do
            if not seen[name] then
                seen[name] = true
                manager.entries[#manager.entries + 1] = { name = name, enabled = false }
            end
        end
    end
    manager.entries[#manager.entries + 1] = { name = "OtherAddon", enabled = true }
    function manager:GetNumAddOns() return #self.entries end
    function manager:GetAddOnInfo(index)
        local entry = self.entries[index]
        local state = entry.state
        if state == nil then
            state = entry.enabled and ADDON_STATE_ENABLED or ADDON_STATE_DISABLED
            if entry.enabled and self.unavailableDependencies == entry.name then
                state = ADDON_STATE_DEPENDENCIES_DISABLED
            end
        end
        return entry.name, nil, nil, nil, entry.enabled, state
    end
    function manager:SetAddOnEnabled(index, enabled)
        self.calls = self.calls + 1
        local entry = self.entries[index]
        if self.blockName == entry.name and enabled then return end
        local dependencies = self.dependsOn[entry.name]
        if type(dependencies) == "string" then dependencies = { dependencies } end
        if enabled and dependencies then
            for _, dependency in ipairs(dependencies) do
                for _, item in ipairs(self.entries) do
                    if item.name == dependency and not item.enabled then return end
                end
            end
        end
        entry.enabled = enabled
    end
    function manager:GetAddOnNumDependencies(index)
        local dependencies = self.dependsOn[self.entries[index].name]
        if type(dependencies) == "string" then return 1 end
        return dependencies and #dependencies or 0
    end
    function manager:GetAddOnDependencyInfo(index, dependencyIndex)
        local dependencies = self.dependsOn[self.entries[index].name]
        local name = type(dependencies) == "string" and dependencies or dependencies[dependencyIndex]
        for _, entry in ipairs(self.entries) do
            if entry.name == name then return name, true, entry.enabled, 0, 6 end
        end
        return name, false, false, 0, 0
    end
    function manager:GetAddOnVersion() return self.version or 6 end
    function manager:Enabled(name)
        for _, entry in ipairs(self.entries) do
            if entry.name == name then return entry.enabled end
        end
        error("Unknown addon: " .. name)
    end
    return manager
end

local function InstallManager()
    addonManager = MakeAddonManager({ {
        "TimsPrivateTestSuite", "LibTimsUtilities", "libAddonKeybinds",
        "VotansKeybinder", "AddonSelector", "LibScrollableMenu",
    } })
    return addonManager
end

InstallManager()
for _, entry in ipairs(addonManager.entries) do
    entry.enabled = entry.name == "TimsPrivateTestSuite" or entry.name == "LibTimsUtilities"
        or entry.name == "VotansKeybinder" or entry.name == "libAddonKeybinds"
end

local function SetupSelector()
    AddonSelectorGlobal = {
        acwsvChar = { loadAddonPackOnLogout = { packName = "Writs", charName = "$G" } },
        getSVTableForPackBySavedType = function() return { Writs = { Example = "Example" } } end,
        loadAddonPackNow = function() end,
    }
end

function EVENT_MANAGER:RegisterForEvent(name, event, callback) self.handlers[event] = callback end
function EVENT_MANAGER:UnregisterForEvent(name, event) self.handlers[event] = nil end
function FireEvent(event, ...)
    local callback = EVENT_MANAGER.handlers[event]
    if callback then callback(event, ...) end
end

local function MakeControl()
    local control = { children = {}, handlers = {}, hidden = true }
    function control:GetNamedChild(name)
        if not self.children[name] then self.children[name] = MakeControl() end
        return self.children[name]
    end
    function control:SetHidden(value) self.hidden = value end
    function control:IsControlHidden() return self.hidden end
    function control:SetHeight(value) self.height = value end
    function control:SetHandler(name, handler) self.handlers[name] = handler end
    function control:SetEnabled(value) self.enabled = value end
    function control:SetText(value)
        local changed = self.text ~= value
        self.text = value
        if changed and self.handlers.OnTextChanged then self.handlers.OnTextChanged(self) end
    end
    function control:GetText() return self.text or "" end
    function control:SetColor(...) self.color = { ... } end
    function control:ClearAnchors() end
    function control:SetAnchor(...) self.anchor = { ... } end
    function control:BringWindowToTop() self.raised = (self.raised or 0) + 1 end
    function control:GetLeft() return 100 end
    function control:GetTop() return 200 end
    return control
end

TOPLEFT = 1
createdRows = {}
function CreateControlFromVirtual(prefix, parent, template, index)
    local control = MakeControl()
    createdRows[prefix .. index] = control
    return control
end
function ZO_CheckButton_SetCheckState(control, checked) control.checked = checked end
function ZO_CheckButton_SetEnableState(control, enabled) control.enabled = enabled end
function ZO_CheckButton_SetToggleFunction(control, callback) control.toggle = callback end
function ZO_CheckButton_OnClicked(control)
    if control.enabled then
        control.checked = not control.checked
        control.toggle(control, control.checked)
    end
end
function ZO_ComboBox_ObjectFromContainer(container)
    if container.combo then return container.combo end
    local combo = { items = {}, sortsItems = true }
    function combo:ClearItems() self.items, self.selectedItem, self.selectedText = {}, nil, "" end
    function combo:SetSortsItems(value) self.sortsItems = value end
    function combo:CreateItemEntry(text, callback, enabled)
        return { text = text, callback = callback, enabled = enabled ~= false }
    end
    function combo:AddItem(item)
        self.items[#self.items + 1] = item
        if self.sortsItems then table.sort(self.items, function(a, b) return a.text < b.text end) end
    end
    function combo:SelectItem(item) self.selectedItem = item end
    function combo:SetSelectedItemText(text) self.selectedText = text end
    function combo:SetEnabled(value) self.enabled = value end
    container.combo = combo
    return combo
end

GuiRoot = MakeControl()
TimsPrivateTestSuiteWindow = MakeControl()
TimsPrivateTestSuiteWindow:GetNamedChild("TargetDropdown").SetEnabled = nil
TimsPrivateTestSuiteMinimized = MakeControl()
TimsPrivateTestSuiteMinimized:GetNamedChild("Expand"):SetHidden(false)
TimsPrivateTestSuiteCursorLock = MakeControl()
TOPLEVEL_LOCKS_UI_MODE = true
SCENE_MANAGER = { registered = {}, shown = 0, cursorMode = false }
function SCENE_MANAGER:RegisterTopLevel(control, locksUIMode) self.registered[control] = locksUIMode end
function SCENE_MANAGER:ShowTopLevel(control)
    assert(self.registered[control])
    if control:IsControlHidden() then
        control:SetHidden(false)
        self.shown = self.shown + 1
        self.cursorMode = true
    end
end
function SCENE_MANAGER:HideTopLevel(control)
    assert(self.registered[control])
    if not control:IsControlHidden() then
        control:SetHidden(true)
        self.shown = self.shown - 1
        if self.shown == 0 then self.cursorMode = false end
    end
end
function SCENE_MANAGER:IsInUIMode() return self.cursorMode end
function SCENE_MANAGER:SetInUIMode(value) self.cursorMode = value end
function SCENE_MANAGER:ShowBaseScene() end

CENTER_SCREEN_ANNOUNCE = {}
function CENTER_SCREEN_ANNOUNCE:DisplayMessage() end

local definitions = {
    guidedTestLists = {
        {
            id = "messaging",
            label = "Messaging",
            guidedTests = {
                { stepNumber = 1, label = "See first", actions = { "run", "pass", "fail" } },
                { stepNumber = 2, label = "See second", actions = { "run", "pass", "fail" } },
            },
        },
        {
            id = "secondary",
            label = "Secondary",
            guidedTests = {
                { stepNumber = 1, label = "See secondary", actions = { "pass", "fail" } },
            },
        },
    },
    uiTriggers = { { id = "picker", label = "Open picker" } },
}
LibTimsUtilities = {
    Version = "0.1.0",
    IconPicker = {},
    Diagnostics = { releaseSuite = { testEntries = definitions, guidedTestLists = {} } },
    reviewtests = {},
}
LibTimsUtilities_Diagnostics = LibTimsUtilities.Diagnostics
pickerState, unitCalls = { open = false, calls = 0 }, 0
observedCallback, rawObservedCallback, observedId = nil, nil, nil
local activeAttempt
local provider = LibTimsUtilities.reviewtests

function provider.SetRemote(remote)
    assert(type(remote) == "table" and type(remote.advanceTestEntry) == "function")
    activeAttempt = nil
    provider.remote = remote
end

local function StoreAttempt(attempt, passed, text)
    if activeAttempt ~= attempt then return false end
    local result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists[attempt.listId]
    assert(result.reviewId == attempt.reviewId)
    if passed then
        result.passed = result.passed + 1
    else
        result.failures[#result.failures + 1] = text ~= "" and text or "Failed without details."
    end
    result.nextStepNumber = tonumber(attempt.guidedTestId:match("%.(%d+)$")) + 1
    activeAttempt = nil
    attempt.remote.advanceTestEntry(attempt.guidedTestId)
    return true
end

function provider.TriggerUI(id)
    assert(id == "picker")
    LibTimsUtilities.IconPicker.Open(GuiRoot, "Private picker test", "test.dds", { 1, 1, 1, 1 },
        function(icon) TimsPrivateTestSuiteWindow:GetNamedChild("Result"):SetText("Selected: " .. icon) end,
        function() TimsPrivateTestSuiteWindow:GetNamedChild("Result"):SetText("Picker cancelled.") end)
end

function provider.TriggerUnitTests(reviewId)
    unitCalls = unitCalls + 1
    local suite = LibTimsUtilities.Diagnostics.releaseSuite
    local result = { reviewId = reviewId, passed = 3, total = 3, failures = {} }
    suite.unitSuite = result
    provider.remote.advanceTestEntry("unitTests")
    return result
end

function provider.TriggerTestStep(reviewId, guidedTestId)
    local listId, number = guidedTestId:match("^([^.]+)%.(%d+)$")
    local list
    for _, candidate in ipairs(definitions.guidedTestLists) do
        if candidate.id == listId then list = candidate; break end
    end
    assert(list and list.guidedTests[tonumber(number)])
    local existing = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists[listId]
    if tonumber(number) == 1 and (not existing or existing.reviewId ~= reviewId) then
        LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists[listId] = {
            reviewId = reviewId, passed = 0, total = #list.guidedTests, failures = {}, nextStepNumber = 1,
        }
    end
    local attempt = {
        reviewId = reviewId, guidedTestId = guidedTestId, listId = listId,
        remote = provider.remote, state = "running",
    }
    activeAttempt = attempt
    observedId = guidedTestId
    rawObservedCallback = function(ok, reason, metadata)
        if activeAttempt ~= attempt then return end
        if not ok then
            attempt.state = "failure"
            provider.onFail(reviewId, guidedTestId, "Test error: " .. tostring(reason))
        elseif type(metadata) ~= "table" or type(metadata.rateLimitHit) ~= "boolean" then
            attempt.state = "failure"
            provider.onFail(reviewId, guidedTestId, "Test returned invalid rate-limit diagnostics.")
        elseif metadata.rateLimitHit then
            attempt.state = "failure"
            provider.onFail(reviewId, guidedTestId, "Rate limit hit")
        else
            attempt.state = "ready"
        end
    end
    observedCallback = function(ok, reason, metadata)
        rawObservedCallback(ok, reason, metadata or { rateLimitHit = false })
    end
end

function provider.onPass(reviewId, guidedTestId)
    local attempt = activeAttempt
    if not attempt or attempt.reviewId ~= reviewId or attempt.guidedTestId ~= guidedTestId then
        return false, "The guided test attempt is no longer active."
    end
    if attempt.state == "running" then return false, "The automatic check is still running." end
    if attempt.state ~= "ready" then return false, "The automatic check did not pass." end
    StoreAttempt(attempt, true, "")
    return true
end

function provider.onFail(reviewId, guidedTestId, text)
    local attempt = activeAttempt
    if not attempt or attempt.reviewId ~= reviewId or attempt.guidedTestId ~= guidedTestId then
        return false, "The guided test attempt is no longer active."
    end
    return StoreAttempt(attempt, false, text)
end

function provider.writeReviewProgress(reviewId, apiVersion, passed, total)
    local suite = LibTimsUtilities.Diagnostics.releaseSuite
    suite.testReportsReviewId = reviewId
    suite.testReportsApiVersion = apiVersion
    suite.testReports = string.format("%d | %s | %d/%d tests passed | COMPLETE",
        timestamp, LibTimsUtilities.Version, passed, total)
end

function provider.beginReviewProgress(reviewId, apiVersion)
    local suite = LibTimsUtilities.Diagnostics.releaseSuite
    suite.testReportsReviewId = reviewId
    suite.testReportsApiVersion = apiVersion
    suite.testReports = string.format("%d | %s | IN PROGRESS", timestamp, LibTimsUtilities.Version)
end

function LibTimsUtilities.CancelObservedTest()
    local attempt = activeAttempt
    if attempt then provider.onFail(attempt.reviewId, attempt.guidedTestId, "Observed test cancelled") end
end

function LibTimsUtilities.RunObservedTest(id, callback)
    observedId, observedCallback = id, callback
end

function LibTimsUtilities.IconPicker.IsOpen() return pickerState.open end
function LibTimsUtilities.IconPicker.Open(anchor, title, icon, color, confirm, cancel)
    assert(type(anchor.GetLeft) == "function" and type(title) == "string" and title ~= "")
    assert(type(icon) == "string" and type(color) == "table" and #color == 4)
    assert(type(confirm) == "function" and type(cancel) == "function")
    pickerState.calls = pickerState.calls + 1
    pickerState.anchor, pickerState.title, pickerState.icon = anchor, title, icon
    pickerState.color, pickerState.confirm, pickerState.cancel = color, confirm, cancel
end

local function Initialize(initial)
    FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
    FireEvent(EVENT_PLAYER_ACTIVATED, initial)
end

local function Click(name)
    TimsPrivateTestSuiteWindow:GetNamedChild(name).handlers.OnClicked()
end

local function TestRow(index)
    return createdRows["TimsPrivateTestSuiteTestEntry" .. index]
end

local function OwnRow(name)
    for index, choice in ipairs(TimsPrivateTestSuite.SetupProfiles.own) do
        if choice.name == name then
            local row = assert(createdRows["TimsPrivateOwn" .. index], "No setup row was created for " .. name)
            assert(row:GetNamedChild("Label").text == choice.label, "The setup row of " .. name .. " has another label")
            return row
        end
    end
    error("The setup list has no addon " .. name)
end

local function SelectTarget(name)
    local combo = ZO_ComboBox_ObjectFromContainer(TimsPrivateTestSuiteWindow:GetNamedChild("TargetDropdown"))
    for _, item in ipairs(combo.items) do
        if item.text == name then
            item.callback()
            return
        end
    end
    error("Target not found in dropdown: " .. name)
end

function GetHarnessTests()
    local tests = {}
    local function Add(name, run, setup)
        tests[#tests + 1] = { name = name, run = run, setup = setup }
    end

    Add("review report completes only after every suite and list has an outcome", function()
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").text == "Start Review",
            tostring(TimsPrivateTestSuiteWindow:GetNamedChild("TargetName").text) .. " / "
                .. tostring(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text) .. " / "
                .. tostring(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text))
        assert(not TestRow(1):GetNamedChild("Button").enabled)
        assert(not TestRow(2):GetNamedChild("Button").enabled)
        assert(TestRow(1):GetNamedChild("Status").text == "Nothing new")
        assert(createdRows.TimsPrivateTestSuiteUtilityEntry1:GetNamedChild("Button").enabled)
        Click("StartRound")
        local reviewId = TimsPrivateTestSuite.reviewId
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        assert(type(reviewId) == "string" and reviewId ~= "")
        assert(provider.remote ~= nil and suite.testReports:find("| IN PROGRESS$", 1) ~= nil)
        assert(TestRow(1):GetNamedChild("Button").enabled)
        assert(TestRow(2):GetNamedChild("Button").enabled)
        TestRow(1):GetNamedChild("Button").handlers.OnClicked()
        assert(unitCalls == 1 and suite.unitSuite.reviewId == reviewId)
        assert(TestRow(1):GetNamedChild("Status").text == "Passed")
        assert(suite.testReports:find("| IN PROGRESS$", 1) ~= nil)
        TestRow(2):GetNamedChild("Button").handlers.OnClicked()
        observedCallback(true)
        TimsPrivateTestSuiteMinimized:GetNamedChild("Pass").handlers.OnClicked()
        assert(observedId == "messaging.2")
        observedCallback(true)
        TimsPrivateTestSuiteMinimized:GetNamedChild("Pass").handlers.OnClicked()
        TestRow(3):GetNamedChild("Button").handlers.OnClicked()
        TimsPrivateTestSuiteMinimized:GetNamedChild("FailureNote"):SetText("Observed failure")
        TimsPrivateTestSuiteMinimized:GetNamedChild("Fail").handlers.OnClicked()
        local result = suite.guidedTestLists.secondary
        assert(result.reviewId == reviewId and result.failures[1] == "Observed failure")
        assert(result.nextStepNumber == 2)
        assert(suite.testReports == "1000 | 0.1.0 | 2/3 tests passed | COMPLETE")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").text == "Start New Review")
        assert(not TestRow(1):GetNamedChild("Button").enabled)
        assert(TestRow(1):GetNamedChild("Status").text == "Passed")
        assert(suite.testReportsReviewId == reviewId)
        assert(suite.testReportsApiVersion == 101051)
    end)

    Add("target switching adopts the active report and resumes only its saved list cursor", function()
        Initialize()
        Click("StartRound")
        local reviewId = TimsPrivateTestSuite.reviewId
        TestRow(2):GetNamedChild("Button").handlers.OnClicked()
        assert(observedId == "messaging.1")
        observedCallback(true)
        TimsPrivateTestSuiteMinimized:GetNamedChild("Pass").handlers.OnClicked()
        local result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        assert(result.reviewId == reviewId and result.passed == 1 and result.nextStepNumber == 2)
        SelectTarget("InventoryCompanion")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "not enabled for testing")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").hidden)
        assert(TestRow(1).hidden and TestRow(2).hidden)
        assert(TimsPrivateTestSuite_SavedVariables.selectedTestTarget == "InventoryCompanion")
        assert(TimsPrivateTestSuite_SavedVariables.setupSelections.InventoryCompanion)
        assert(TimsPrivateTestSuite_SavedVariables.unrelated == "preserved")
        SelectTarget("LibTimsUtilities")
        TestRow(2):GetNamedChild("Button").handlers.OnClicked()
        assert(observedId == "messaging.2")
        assert(result.passed == 1 and result.nextStepNumber == 2)
        InventoryCompanion = nil
        TimsPrivateTestSuite.SetSelectedTestTarget("InventoryCompanion")
        TimsPrivateTestSuite.RefreshLibraryTests()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "InventoryCompanion not loaded")
        local combo = ZO_ComboBox_ObjectFromContainer(
            TimsPrivateTestSuiteWindow:GetNamedChild("TargetDropdown"))
        assert(combo.selectedItem.text == "InventoryCompanion (not loaded)")
    end, function()
        InventoryCompanion = {}
        addonManager.entries[#addonManager.entries + 1] = { name = "InventoryCompanion", enabled = true }
        TimsPrivateTestSuite_SavedVariables = {
            schemaVersion = 1,
            setupSelections = { InventoryCompanion = true },
            unrelated = "preserved",
        }
    end)

    Add("target dropdown groups owned addons and rejects non-owned selections", function()
        Initialize()
        local combo = ZO_ComboBox_ObjectFromContainer(TimsPrivateTestSuiteWindow:GetNamedChild("TargetDropdown"))
        assert(#combo.items == 4 and combo.items[1].text == "LibTimsUtilities")
        assert(combo.items[2].text == "----------------" and combo.items[2].enabled == false
            and combo.items[2].callback == nil)
        assert(combo.items[3].text == "AutoNomNom" and combo.items[4].text == "InventoryCompanion")
        assert(not combo.sortsItems)
        assert(TimsPrivateTestSuite_SavedVariables.selectedTestTarget == "OtherAddon")
        assert(combo.selectedItem == nil and combo.selectedText == "Select an addon")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "Select one of your addons")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").hidden)
        SelectTarget("InventoryCompanion")
        assert(TimsPrivateTestSuite_SavedVariables.selectedTestTarget == "InventoryCompanion")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "not enabled for testing")
        SelectTarget("LibTimsUtilities")
        Click("StartRound")
        TimsPrivateTestSuite_SavedVariables.selectedTestTarget = "OtherAddon"
        TimsPrivateTestSuite.RefreshLibraryTests()
        assert(TimsPrivateTestSuite_SavedVariables.selectedTestTarget == "OtherAddon")
        assert(TimsPrivateTestSuite.reviewId == nil and TestRow(1).hidden)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").hidden)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "Select one of your addons")
    end, function()
        AutoNomNom, InventoryCompanion, OtherAddon = {}, {}, {}
        addonManager.entries[#addonManager.entries + 1] = { name = "InventoryCompanion", enabled = true }
        addonManager.entries[#addonManager.entries + 1] = { name = "AutoNomNom", enabled = true }
        TimsPrivateTestSuite_SavedVariables = { schemaVersion = 1, selectedTestTarget = "OtherAddon" }
    end)

    Add("malformed opt-in marker stays grouped and reports a provider error", function()
        Initialize()
        local combo = ZO_ComboBox_ObjectFromContainer(TimsPrivateTestSuiteWindow:GetNamedChild("TargetDropdown"))
        assert(combo.items[1].text == "AutoNomNom" and combo.items[2].text == "LibTimsUtilities")
        SelectTarget("AutoNomNom")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "Provider error")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("marker", 1, true))
    end, function()
        AutoNomNom = {}
        AutoNomNom_Diagnostics = { releaseSuite = { testEntries = "malformed" } }
        addonManager.entries[#addonManager.entries + 1] = { name = "AutoNomNom", enabled = true }
    end)

    Add("restarting a review invalidates stale callbacks and preserves old results", function()
        Initialize()
        Click("StartRound")
        TestRow(2):GetNamedChild("Button").handlers.OnClicked()
        local oldReviewId, oldCallback = TimsPrivateTestSuite.reviewId, observedCallback
        local result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        Click("StartRound")
        assert(TimsPrivateTestSuite.reviewId ~= oldReviewId)
        oldCallback(true)
        assert(result.reviewId == oldReviewId and result.passed == 0 and result.nextStepNumber == 1)
        assert(LibTimsUtilities.Diagnostics.releaseSuite.testReportsReviewId ~= oldReviewId)
    end)

    Add("new report IDs do not reuse IDs retained by old results", function()
        Initialize()
        Click("StartRound")
        local reviewId = TimsPrivateTestSuite.reviewId
        assert(reviewId ~= "1000-5000-1")
        assert(LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging.reviewId == "1000-5000-1")
    end, function()
        LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging = {
            reviewId = "1000-5000-1", passed = 0, total = 2, failures = {},
        }
    end)

    Add("UI triggers work before a review without changing tester saved data", function()
        local legacy = "preserve this legacy value"
        TimsPrivateTestSuite_SavedVariables = {
            schemaVersion = 1, guidedReport = legacy, preserved = true,
        }
        Initialize()
        createdRows.TimsPrivateTestSuiteUtilityEntry1:GetNamedChild("Button").handlers.OnClicked()
        assert(pickerState.calls == 1 and TimsPrivateTestSuite_SavedVariables.guidedReport == legacy)
        pickerState.confirm("selected.dds")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text == "Selected: selected.dds")
        assert(TimsPrivateTestSuite_SavedVariables.preserved)
    end)

    Add("missing optional library is retained as an unloaded selected target", function()
        Initialize()
        local combo = ZO_ComboBox_ObjectFromContainer(TimsPrivateTestSuiteWindow:GetNamedChild("TargetDropdown"))
        assert(combo.enabled)
        assert(#combo.items == 1 and combo.items[1].text == "LibTimsUtilities (not loaded)")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "LibTimsUtilities not loaded")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").hidden)
        assert(not TestRow(1) or TestRow(1).hidden)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked)
    end, function() LibTimsUtilities = nil end)

    Add("invalid tester settings disable the target dropdown", function()
        local saved = { schemaVersion = 2 }
        TimsPrivateTestSuite_SavedVariables = saved
        Initialize()
        TimsPrivateTestSuite.RefreshLibraryTests()
        local combo = ZO_ComboBox_ObjectFromContainer(TimsPrivateTestSuiteWindow:GetNamedChild("TargetDropdown"))
        assert(combo.enabled == false)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("Invalid tester settings", 1, true))
        assert(TimsPrivateTestSuite_SavedVariables == saved and saved.schemaVersion == 2)
    end)

    Add("malformed opted-in provider is reported as an error", function()
        provider.beginReviewProgress = nil
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "Provider error")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("beginReviewProgress", 1, true))
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").hidden)
    end)

    Add("providers without guided lists or UI triggers need only the unit methods", function()
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("UtilitiesHeading").hidden)
        Click("StartRound")
        TestRow(1):GetNamedChild("Button").handlers.OnClicked()
        assert(LibTimsUtilities.Diagnostics.releaseSuite.testReports
            == "1000 | 0.1.0 | 1/1 tests passed | COMPLETE")
    end, function()
        definitions.guidedTestLists = {}
        definitions.uiTriggers = {}
        LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists = {}
        provider.TriggerUI = nil
        provider.TriggerTestStep = nil
        provider.onPass = nil
        provider.onFail = nil
    end)

    Add("QuestBlocker provider runs through the generic tester", function()
        Initialize()
        SelectTarget("QuestBlocker")
        local window = TimsPrivateTestSuiteWindow
        assert(window:GetNamedChild("TargetName").text == "QuestBlocker")
        assert(window:GetNamedChild("UtilitiesHeading").hidden)
        assert(not TestRow(2) or TestRow(2).hidden)
        Click("StartRound")
        local reviewId = TimsPrivateTestSuite.reviewId
        TestRow(1):GetNamedChild("Button").handlers.OnClicked()
        local suite = QuestBlocker_Diagnostics.releaseSuite
        assert(suite.unitSuite.reviewId == reviewId)
        assert(suite.unitSuite.passed == 2 and suite.unitSuite.total == 2)
        assert(#suite.unitSuite.failures == 0)
        assert(suite.testReports == "1000 | 0.1.0 | 1/1 tests passed | COMPLETE")
        assert(suite.testReportsApiVersion == 101051)
        assert(TestRow(1):GetNamedChild("Status").text == "Passed")
        assert(LibTimsUtilities.Diagnostics.releaseSuite.unitSuite == nil)
        Click("StartRound")
        local previousReview = TimsPrivateTestSuite.reviewId
        QuestBlocker.Debug()
        assert(suite.testReportsReviewId == nil and suite.unitSuite.reviewId == reviewId)
        assert(previousReview ~= reviewId)
        TimsPrivateTestSuite.RefreshLibraryTests()
        assert(window:GetNamedChild("StartRound").text == "Start New Review")
        assert(TestRow(1):GetNamedChild("Status").text == "Nothing new")
    end, function()
        addonManager.entries[#addonManager.entries + 1] = { name = "QuestBlocker", enabled = true }
        QuestBlocker_Diagnostics = {
            releaseSuite = {
                testEntries = { guidedTestLists = {}, uiTriggers = {} },
                guidedTestLists = {},
            },
        }
        QuestBlocker = {
            DisplayName = "QuestBlocker",
            Version = "0.1.0",
            state = { diagnosticsReady = true, diagnostics = QuestBlocker_Diagnostics },
        }
        assert(loadstring(QuestBlockerUnitTestsSource, "QuestBlocker_UnitTests.lua"))()
        QuestBlocker.GetReleaseTests = function()
            return {
                { name = "synthetic one", run = function() end },
                { name = "synthetic two", run = function() end },
            }
        end
    end)

    Add("QuestBlocker is selectable in setup", function()
        addonManager.entries[#addonManager.entries + 1] = { name = "QuestBlocker", enabled = false }
        addonManager.entries[#addonManager.entries + 1] = { name = "LibAddonMenu-2.0", enabled = false }
        addonManager.dependsOn.QuestBlocker = { "LibTimsUtilities", "LibAddonMenu-2.0" }
        Initialize()
        ZO_CheckButton_OnClicked(OwnRow("QuestBlocker"):GetNamedChild("Check"))
        Click("SetupReload")
        assert(reloaded == 1 and addonManager:Enabled("QuestBlocker"))
        assert(addonManager:Enabled("LibTimsUtilities"))
        assert(addonManager:Enabled("LibAddonMenu-2.0"))
    end)

    Add("legacy completed report without an ID remains read-only", function()
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        suite.testReports = "1000 | 0.1.0 | 3/3 tests passed"
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").text == "Start New Review")
        assert(not TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").hidden)
        assert(TestRow(1):GetNamedChild("Status").text == "Nothing new")
        assert(not TestRow(1):GetNamedChild("Button").enabled)
    end)

    Add("matching cursorless in-progress results reset only that guided list", function()
        Initialize()
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        local result = suite.guidedTestLists.messaging
        assert(result.reviewId == "resume-1" and result.passed == 0
            and #result.failures == 0 and result.nextStepNumber == 1)
        assert(TestRow(2):GetNamedChild("Status").text == "0/2 finished")
        TestRow(2):GetNamedChild("Button").handlers.OnClicked()
        assert(observedId == "messaging.1")
    end, function()
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        suite.testReports = "1000 | 0.1.0 | IN PROGRESS"
        suite.testReportsReviewId = "resume-1"
        suite.testReportsApiVersion = 101051
        suite.guidedTestLists.messaging = {
            reviewId = "resume-1", passed = 1, total = 2, failures = {},
        }
    end)

    Add("legacy completed report with matching result IDs remains read-only", function()
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        suite.testReports = "1000 | 0.1.0 | 2/3 tests passed"
        suite.testReportsReviewId = "legacy-review"
        suite.testReportsApiVersion = 101051
        suite.unitSuite = {
            reviewId = "legacy-review", passed = 3, total = 3, failures = {},
        }
        suite.guidedTestLists.messaging = {
            reviewId = "legacy-review", passed = 2, total = 2, failures = {}, nextStepNumber = 3,
        }
        suite.guidedTestLists.secondary = {
            reviewId = "legacy-review", passed = 0, total = 1, failures = { "Failed" }, nextStepNumber = 2,
        }
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").text == "Start New Review")
        assert(TestRow(1):GetNamedChild("Status").text == "Passed")
        assert(TestRow(3):GetNamedChild("Status").text == "Failed")
        assert(not TestRow(2):GetNamedChild("Button").enabled)
    end)

    Add("completed report with missing per-entry result is a provider error", function()
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        suite.testReports = "1000 | 0.1.0 | 0/3 tests passed | COMPLETE"
        suite.testReportsReviewId = "review-1"
        suite.testReportsApiVersion = 101051
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("TargetStatus").text == "Provider error")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("unit-suite result", 1, true))
    end)

    Add("setup label clicks follow checkbox behavior", function()
        Initialize()
        local row = OwnRow("InventoryCompanion")
        local check, label = row:GetNamedChild("Check"), row:GetNamedChild("Label")
        function label:GetParent() return row end
        local onMouseUp = assert(loadstring(
            "return function(self, button, upInside)\n" .. CheckboxLabelHandlerSource .. "\nend"))()
        onMouseUp(label, 1, false)
        assert(not check.checked and not TimsPrivateTestSuite_SavedVariables.setupSelections.InventoryCompanion)
        onMouseUp(label, 1, true)
        assert(check.checked and TimsPrivateTestSuite_SavedVariables.setupSelections.InventoryCompanion)
        onMouseUp(label, 1, true)
        assert(not check.checked and not TimsPrivateTestSuite_SavedVariables.setupSelections.InventoryCompanion)
        ZO_CheckButton_SetEnableState(check, false)
        onMouseUp(label, 1, true)
        assert(not check.checked and not TimsPrivateTestSuite_SavedVariables.setupSelections.InventoryCompanion)
    end)

    Add("setup starts from ESO startup state and marks pending changes", function()
        addonManager = MakeAddonManager({ {
            "TimsPrivateTestSuite", "VotansKeybinder", "libAddonKeybinds",
            "InventoryCompanion", "FlobotsBlameGame", "LibTimsUtilities",
        } })
        for _, entry in ipairs(addonManager.entries) do
            entry.enabled = entry.name == "FlobotsBlameGame" or entry.name == "LibTimsUtilities"
            if entry.name == "InventoryCompanion" then
                entry.enabled, entry.state = true, ADDON_STATE_DEPENDENCIES_DISABLED
            elseif entry.name == "OtherAddon" then
                entry.state = 99
            end
        end
        TimsPrivateTestSuite_SavedVariables = {
            schemaVersion = 1, setupSelections = { InventoryCompanion = true, Unlisted = true },
            unrelated = "preserved",
        }
        Initialize()
        local inventory = OwnRow("InventoryCompanion")
        local flo, lib = OwnRow("FlobotsBlameGame"), OwnRow("LibTimsUtilities")
        assert(not inventory:GetNamedChild("Check").checked)
        assert(flo:GetNamedChild("Check").checked and lib:GetNamedChild("Check").checked)
        assert(TimsPrivateTestSuite_SavedVariables.setupSelections.Unlisted)
        assert(TimsPrivateTestSuite_SavedVariables.unrelated == "preserved")
        for _, entry in ipairs(addonManager.entries) do
            if entry.name == "LibTimsUtilities" then entry.enabled = false end
        end
        ZO_CheckButton_OnClicked(lib:GetNamedChild("Check"))
        assert(not lib:GetNamedChild("Check").checked)
        assert(lib:GetNamedChild("Label").color[2] == 0.8)
        ZO_CheckButton_OnClicked(lib:GetNamedChild("Check"))
        assert(lib:GetNamedChild("Label").color[2] == 1)
        Click("SelectNone")
        assert(not flo:GetNamedChild("Check").checked and flo:GetNamedChild("Label").color[2] == 0.8)
        assert(TimsPrivateTestSuite_SavedVariables.setupSelections.Unlisted)
    end)

    Add("required dependents untick while optional dependents stay selected", function()
        addonManager = MakeAddonManager({ {
            "TimsPrivateTestSuite", "VotansKeybinder", "libAddonKeybinds",
            "InventoryCompanion", "AutoNomNom", "FlobotsBlameGame", "LibTimsUtilities",
            "TimCollectibles", "AutoCategory", "TamrielTradeCentre", "FCOItemSaver",
        } })
        addonManager.dependsOn.InventoryCompanion = "LibTimsUtilities"
        addonManager.dependsOn.AutoNomNom = "LibTimsUtilities"
        addonManager.dependsOn.TimCollectibles = "InventoryCompanion"
        Initialize()
        local inventory = OwnRow("InventoryCompanion"):GetNamedChild("Check")
        local nom = OwnRow("AutoNomNom"):GetNamedChild("Check")
        local flo = OwnRow("FlobotsBlameGame"):GetNamedChild("Check")
        local lib = OwnRow("LibTimsUtilities"):GetNamedChild("Check")
        local collectibles = OwnRow("TimCollectibles"):GetNamedChild("Check")
        ZO_CheckButton_OnClicked(flo)
        assert(flo.checked and lib.checked)
        ZO_CheckButton_OnClicked(flo)
        assert(not flo.checked and lib.checked)
        ZO_CheckButton_OnClicked(flo)
        ZO_CheckButton_OnClicked(inventory)
        ZO_CheckButton_OnClicked(nom)
        ZO_CheckButton_OnClicked(collectibles)
        assert(collectibles.checked)
        ZO_CheckButton_OnClicked(lib)
        assert(flo.checked and not lib.checked)
        assert(not inventory.checked and not nom.checked and not collectibles.checked)
        ZO_CheckButton_OnClicked(flo)
        ZO_CheckButton_OnClicked(flo)
        assert(flo.checked and lib.checked)
        ZO_CheckButton_OnClicked(lib)
        Click("SetupReload")
        assert(reloaded == 1 and addonManager:Enabled("FlobotsBlameGame"))
        assert(not addonManager:Enabled("InventoryCompanion") and not addonManager:Enabled("LibTimsUtilities"))
    end)

    Add("an unrelated missing dependency does not block unticking Lib", function()
        addonManager = MakeAddonManager({ {
            "TimsPrivateTestSuite", "VotansKeybinder", "libAddonKeybinds",
            "InventoryCompanion", "AutoNomNom", "FlobotsBlameGame", "LibTimsUtilities",
            "AutoCategory", "TamrielTradeCentre", "FCOItemSaver",
        } })
        addonManager.dependsOn.InventoryCompanion = "LibTimsUtilities"
        addonManager.dependsOn.AutoNomNom = "MissingLibrary"
        Initialize()
        local inventory = OwnRow("InventoryCompanion"):GetNamedChild("Check")
        local nom = OwnRow("AutoNomNom"):GetNamedChild("Check")
        local flo = OwnRow("FlobotsBlameGame"):GetNamedChild("Check")
        local lib = OwnRow("LibTimsUtilities"):GetNamedChild("Check")
        ZO_CheckButton_OnClicked(flo)
        ZO_CheckButton_OnClicked(inventory)
        ZO_CheckButton_OnClicked(nom)
        assert(nom.checked and TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("MissingLibrary", 1, true))
        ZO_CheckButton_OnClicked(lib)
        assert(not lib.checked and not inventory.checked and flo.checked and nom.checked)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("MissingLibrary", 1, true))
    end)

    Add("invalid startup load state prevents setup changes", function()
        for _, entry in ipairs(addonManager.entries) do
            if entry.name == "LibTimsUtilities" then entry.state = 99 end
        end
        Initialize()
        assert(not TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").enabled)
        assert(not TimsPrivateTestSuiteWindow:GetNamedChild("SelectNone").enabled)
        assert(not OwnRow("InventoryCompanion"):GetNamedChild("Check").enabled)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("Invalid ESO addon load state", 1, true))
    end)

    Add("setup applies required addons without automatically including Lib", function()
        local manager = InstallManager()
        manager.dependsOn.libAddonKeybinds = "VotansKeybinder"
        Initialize()
        Click("SetupReload")
        assert(reloaded == 1 and not manager:Enabled("OtherAddon"))
        for _, name in ipairs({ "TimsPrivateTestSuite", "VotansKeybinder", "libAddonKeybinds" }) do
            assert(manager:Enabled(name), name)
        end
        assert(not manager:Enabled("LibTimsUtilities"))
    end)

    Add("missing setup dependencies fail before changing addon selection", function()
        local manager = InstallManager()
        manager.dependsOn.TimsPrivateTestSuite = "MissingLibrary"
        Initialize()
        Click("SetupReload")
        assert(manager.calls == 0 and manager:Enabled("OtherAddon") and reloaded == 0)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("MissingLibrary", 1, true))
    end)

    Add("optional addon omissions require confirmation without changing selection", function()
        addonManager = MakeAddonManager({ {
            "TimsPrivateTestSuite", "VotansKeybinder", "libAddonKeybinds", "FlobotsBlameGame",
        } })
        Initialize()
        ZO_CheckButton_OnClicked(OwnRow("FlobotsBlameGame"):GetNamedChild("Check"))
        Click("SetupReload")
        assert(shownDialog and shownData.warnings:find("LibTimsUtilities", 1, true))
        assert(addonManager.calls == 0 and addonManager:Enabled("OtherAddon") and reloaded == 0)
        shownDialog.buttons[1].callback({ data = shownData })
        assert(reloaded == 1 and not addonManager:Enabled("OtherAddon"))
    end)

    Add("finished confirmation hands off logout only after a valid reload", function()
        local manager = InstallManager()
        Initialize()
        Click("Finished")
        assert(shownDialog and manager.calls == 0)
        shownDialog.buttons[1].callback()
        assert(manager:Enabled("AddonSelector") and manager:Enabled("LibScrollableMenu"))
        assert(manager:Enabled("OtherAddon") and reloaded == 1 and loggedOut == 0)
        SetupSelector()
        for _, source in ipairs(RuntimeSources) do assert(loadstring(source))() end
        Initialize(false)
        assert(loggedOut == 1 and TimsPrivateTestSuite_SavedVariables.pendingLogout == nil)
    end)

    return tests
end
