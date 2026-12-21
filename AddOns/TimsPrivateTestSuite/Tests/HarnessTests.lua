EVENT_ADD_ON_LOADED = 1
EVENT_PLAYER_ACTIVATED = 2
ADDON_STATE_DEPENDENCIES_DISABLED = 5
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
        local state = entry.enabled and self.unavailableDependencies == entry.name
            and ADDON_STATE_DEPENDENCIES_DISABLED or nil
        return entry.name, nil, nil, nil, entry.enabled, state
    end
    function manager:SetAddOnEnabled(index, enabled)
        self.calls = self.calls + 1
        local entry = self.entries[index]
        if self.blockName == entry.name and enabled then return end
        local dependency = self.dependsOn[entry.name]
        if enabled and dependency then
            for _, item in ipairs(self.entries) do
                if item.name == dependency and not item.enabled then return end
            end
        end
        entry.enabled = enabled
    end
    function manager:GetAddOnNumDependencies(index)
        return self.dependsOn[self.entries[index].name] and 1 or 0
    end
    function manager:GetAddOnDependencyInfo(index)
        local name = self.dependsOn[self.entries[index].name]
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

GuiRoot = MakeControl()
TimsPrivateTestSuiteWindow = MakeControl()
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
    },
    uiTriggers = { { id = "picker", label = "Open picker" } },
}
LibTimsUtilities = {
    Version = "0.1.0",
    IconPicker = {},
    Diagnostics = { releaseSuite = { testEntries = definitions, guidedTestLists = {} } },
    reviewtests = {},
}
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
    local list = assert(definitions.guidedTestLists[1])
    assert(list.id == listId and list.guidedTests[tonumber(number)])
    if tonumber(number) == 1 then
        LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists[listId] = {
            reviewId = reviewId, passed = 0, total = #list.guidedTests, failures = {},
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
    suite.testReports = string.format("%d | %s | %d/%d tests passed", timestamp, LibTimsUtilities.Version, passed, total)
    suite.testReportsReviewId = reviewId
    suite.testReportsApiVersion = apiVersion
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

local function Initialize()
    FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
end

local function Click(name)
    TimsPrivateTestSuiteWindow:GetNamedChild(name).handlers.OnClicked()
end

function GetHarnessTests()
    local tests = {}
    local function Add(name, run, setup)
        tests[#tests + 1] = { name = name, run = run, setup = setup }
    end

    Add("startup gates contract tests until a review round starts", function()
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("UnitTests").enabled == false)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Guided").enabled == false)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Picker").enabled)
        Click("StartRound")
        local reviewId = TimsPrivateTestSuite.reviewId
        assert(type(reviewId) == "string" and reviewId ~= "")
        assert(provider.remote ~= nil and TimsPrivateTestSuiteWindow:GetNamedChild("UnitTests").enabled)
        apiVersion = 101052
        Click("UnitTests")
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        assert(unitCalls == 1 and suite.unitSuite.reviewId == reviewId)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("UnitResult").text == "Passed: 3/3 tests passed")
        assert(suite.testReports == "1000 | 0.1.0 | 1/2 tests passed")
        assert(suite.testReportsReviewId == reviewId)
        assert(suite.testReportsApiVersion == 101051)
    end)

    Add("guided actions use addon-owned definitions and stored outcomes", function()
        Initialize()
        Click("StartRound")
        local reviewId = TimsPrivateTestSuite.reviewId
        Click("Guided")
        local compact = TimsPrivateTestSuiteMinimized
        assert(observedId == "messaging.1")
        assert(compact:GetNamedChild("Instructions").text == "See first")
        compact:GetNamedChild("Pass").handlers.OnClicked()
        assert(compact:GetNamedChild("Instructions").text == "The automatic check is still running.")
        observedCallback(true)
        compact:GetNamedChild("Pass").handlers.OnClicked()
        local result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        assert(result.reviewId == reviewId and result.passed == 1 and #result.failures == 0)
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport == nil)
        assert(observedId == "messaging.2" and compact:GetNamedChild("Instructions").text == "See second")
    end)

    Add("human fail during a running step advances once and rejects late completion", function()
        Initialize()
        Click("StartRound")
        Click("Guided")
        local compact = TimsPrivateTestSuiteMinimized
        local staleCompletion = observedCallback
        compact:GetNamedChild("FailureNote"):SetText("Observed issue")
        compact:GetNamedChild("Fail").handlers.OnClicked()
        local result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        assert(result.passed == 0 and result.total == 2 and result.failures[1] == "Observed issue")
        assert(observedId == "messaging.2")
        staleCompletion(true)
        assert(result.passed == 0 and #result.failures == 1)
        observedCallback(true)
        compact:GetNamedChild("Pass").handlers.OnClicked()
        assert(TimsPrivateTestSuiteMinimized.hidden)
    end)

    Add("new round invalidates callbacks and does not import old results", function()
        Initialize()
        Click("StartRound")
        Click("Guided")
        local oldReviewId, oldCallback = TimsPrivateTestSuite.reviewId, observedCallback
        local result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        Click("StartRound")
        assert(TimsPrivateTestSuite.reviewId ~= oldReviewId)
        oldCallback(true)
        assert(result.reviewId == oldReviewId and result.passed == 0)
        assert(TimsPrivateTestSuiteMinimized.hidden)
    end)

    Add("UI triggers work before a review round and preserve legacy saved data", function()
        local legacy = "preserve this legacy value"
        TimsPrivateTestSuite_SavedVariables = {
            schemaVersion = 1, guidedReport = legacy, preserved = true,
        }
        Initialize()
        Click("Picker")
        assert(pickerState.calls == 1 and TimsPrivateTestSuite_SavedVariables.guidedReport == legacy)
        pickerState.confirm("selected.dds")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text == "Selected: selected.dds")
        assert(TimsPrivateTestSuite_SavedVariables.preserved)
    end)

    Add("missing optional library hides its tests but leaves setup available", function()
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Picker").hidden)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("UnitTests").hidden)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked)
    end, function() LibTimsUtilities = nil end)

    Add("incompatible provider stays unavailable without calling partial methods", function()
        LibTimsUtilities = { Diagnostics = { releaseSuite = {} }, reviewtests = {} }
        Initialize()
        assert(not TimsPrivateTestSuiteWindow:GetNamedChild("StartRound").enabled)
        assert(not TimsPrivateTestSuiteWindow:GetNamedChild("UnitTests").enabled)
    end)

    Add("setup applies required addons and preserves unrelated selection", function()
        local manager = InstallManager()
        manager.dependsOn.libAddonKeybinds = "VotansKeybinder"
        Initialize()
        Click("SetupReload")
        assert(reloaded == 1 and not manager:Enabled("OtherAddon"))
        for _, name in ipairs({ "TimsPrivateTestSuite", "LibTimsUtilities", "VotansKeybinder", "libAddonKeybinds" }) do
            assert(manager:Enabled(name), name)
        end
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
            "TimsPrivateTestSuite", "VotansKeybinder", "libAddonKeybinds",
        } })
        Initialize()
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
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED, false)
        assert(loggedOut == 1 and TimsPrivateTestSuite_SavedVariables.pendingLogout == nil)
    end)

    return tests
end
