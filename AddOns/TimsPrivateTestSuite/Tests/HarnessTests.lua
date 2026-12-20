EVENT_ADD_ON_LOADED = 1
EVENT_PLAYER_ACTIVATED = 2
ADDON_STATE_DEPENDENCIES_DISABLED = 5
SLASH_COMMANDS = {}
EVENT_MANAGER = { handlers = {} }
SI_DIALOG_CONFIRM = "Confirm"
SI_DIALOG_CANCEL = "Cancel"
SI_DIALOG_OK = "OK"
dialogs = {}
reloaded = 0
loggedOut = 0
timestamp = 1000
characterId = "character-1"

function GetTimeStamp() return timestamp end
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
    shownDialog = assert(dialogs[name])
    shownData = data
end
function zo_callLater(callback) laterCallback = callback end
function RunLater()
    local callback = assert(laterCallback)
    laterCallback = nil
    callback()
end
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
        if self.nilMissingMetadata then return name, false, false, nil, nil end
        return name, false, false, 0, 0
    end
    function manager:GetAddOnVersion(index)
        return self.version or 6
    end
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

function EVENT_MANAGER:RegisterForEvent(name, event, callback)
    self.handlers[event] = callback
end

function EVENT_MANAGER:UnregisterForEvent(name, event)
    self.handlers[event] = nil
end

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
    function control:SetEnabled(value)
        self.enabled = value
        if self.checked ~= nil then self.checked = false end
    end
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
function SCENE_MANAGER:RegisterTopLevel(control, locksUIMode)
    self.registered[control] = locksUIMode
end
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
function SCENE_MANAGER:IsLockedInUIMode()
    for control, locksUIMode in pairs(self.registered) do
        if locksUIMode and not control:IsControlHidden() then return true end
    end
    return false
end
SCENE_SHOWN, SCENE_HIDDEN = 1, 2
inventoryScene = { callbacks = {}, state = SCENE_HIDDEN }
function inventoryScene:IsShowing() return self.state == SCENE_SHOWN end
function inventoryScene:RegisterCallback(name, callback) self.callbacks[name] = callback end
function inventoryScene:UnregisterCallback(name, callback)
    assert(self.callbacks[name] == callback)
    self.callbacks[name] = nil
end
function inventoryScene:SetState(state)
    local old = self.state
    self.state = state
    if self.callbacks.StateChange then self.callbacks.StateChange(old, state) end
end
function SCENE_MANAGER:GetScene(name) if name == "inventory" then return inventoryScene end end
function IsInGamepadPreferredMode() return false end
CENTER_SCREEN_ANNOUNCE = {}
function CENTER_SCREEN_ANNOUNCE:DisplayMessage(params) end
LibTimsUtilities = { Version = "0.1.0", IconPicker = {}, Diagnostics = { releaseSuite = {} } }
pickerState = { open = false, calls = 0 }
unitCalls = 0
observedCallback = nil
function LibTimsUtilities.GetObservedTestDefinitions()
    return {
        { id = "first", name = "First", instructions = "See first", stopOnFailure = true, watchTag = "LTUOBS FIRST",
          expectedChat = {}, expectedHud = {} },
        { id = "second", name = "Second", instructions = "See second", stopOnFailure = false, watchTag = "LTUOBS SECOND",
          expectedChat = {}, expectedHud = {} },
    }
end
function LibTimsUtilities.RunObservedTest(id, callback)
    observedId = id
    rawObservedCallback = callback
    observedCallback = function(ok, reason, metadata)
        callback(ok, reason, metadata or { rateLimitHit = false })
    end
end
function LibTimsUtilities.CancelObservedTest() observedCallback = nil end

function LibTimsUtilities.RunReleaseUnitTests()
    unitCalls = unitCalls + 1
    LibTimsUtilities.Diagnostics.releaseSuite.testReports = "1000 | 0.1.0 | 3/3 tests passed"
end

function LibTimsUtilities.IconPicker.IsOpen()
    return pickerState.open
end

function LibTimsUtilities.IconPicker.Open(anchor, title, icon, color, confirm, cancel)
    assert(type(anchor:GetLeft()) == "number" and type(anchor:GetTop()) == "number")
    assert(type(title) == "string" and title:match("%S"))
    assert(type(icon) == "string" and icon ~= "")
    assert(type(color) == "table" and #color == 4)
    for index = 1, 4 do
        assert(type(color[index]) == "number" and color[index] >= 0 and color[index] <= 1)
    end
    assert(type(confirm) == "function" and type(cancel) == "function")
    pickerState.calls = pickerState.calls + 1
    pickerState.anchor, pickerState.title, pickerState.icon = anchor, title, icon
    pickerState.color, pickerState.confirm, pickerState.cancel = color, confirm, cancel
end

local function Initialize()
    FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
end

function GetHarnessTests()
    local tests = {}
    local function Add(name, run, setup)
        tests[#tests + 1] = { name = name, run = run, setup = setup }
    end

    Add("startup is one-shot and the slash command reopens the panel", function()
        local window = TimsPrivateTestSuiteWindow
        assert(window.hidden and pickerState.calls == 0)
        FireEvent(EVENT_ADD_ON_LOADED, "OtherAddon")
        assert(EVENT_MANAGER.handlers[EVENT_ADD_ON_LOADED])
        Initialize()
        assert(not EVENT_MANAGER.handlers[EVENT_ADD_ON_LOADED] and window.hidden)
        assert(window:GetNamedChild("Picker").enabled and pickerState.calls == 0)
        FireEvent(EVENT_PLAYER_ACTIVATED)
        assert(not window.hidden and not EVENT_MANAGER.handlers[EVENT_PLAYER_ACTIVATED])
        assert(SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 1)
        window:GetNamedChild("Close").handlers.OnClicked()
        assert(window.hidden and not SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 0)
        FireEvent(EVENT_PLAYER_ACTIVATED)
        assert(window.hidden)
        SLASH_COMMANDS["/tptest"]()
        assert(not window.hidden and window.raised == 2 and SCENE_MANAGER.shown == 1)
        SLASH_COMMANDS["/tptest"]()
        assert(not window.hidden and window.raised == 3 and SCENE_MANAGER.shown == 1)
        SCENE_MANAGER:HideTopLevel(TimsPrivateTestSuiteCursorLock)
        assert(not window.hidden and not SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 0)
        SLASH_COMMANDS["/tptest"]()
        assert(not window.hidden and SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 1)
    end)

    Add("cursor lock can be released without hiding the tester", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window = TimsPrivateTestSuiteWindow
        local check = window:GetNamedChild("KeepCursor")
        assert(check.checked and SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 1)
        check.toggle(check, false)
        assert(not window.hidden and not SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 0
            and not TimsPrivateTestSuiteMinimized:GetNamedChild("KeepCursor").checked)
        SLASH_COMMANDS["/tptest"]()
        assert(not window.hidden and SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 0)
        check.toggle(check, true)
        assert(SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 1
            and TimsPrivateTestSuiteMinimized:GetNamedChild("KeepCursor").checked)
        window:GetNamedChild("Close").handlers.OnClicked()
        assert(window.hidden and not SCENE_MANAGER.cursorMode and SCENE_MANAGER.shown == 0)
    end)

    Add("compact guided controls save feedback and restore the full panel", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("Guided").handlers.OnClicked()
        window:GetNamedChild("Minimize").handlers.OnClicked()
        assert(compact:GetNamedChild("Instructions").text == "See first")
        compact:GetNamedChild("Run").handlers.OnClicked()
        assert(not compact:GetNamedChild("Pass").enabled)
        observedCallback(true)
        assert(compact:GetNamedChild("Fail").enabled)
        compact:GetNamedChild("FailureNote"):SetText("Observed failure")
        compact:GetNamedChild("Fail").handlers.OnClicked()
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(report.tests[1].status == "fail" and report.tests[1].note == "Observed failure")
        assert(report.state == "complete")
        assert(not window.hidden and compact.hidden and window:GetNamedChild("SetupReload").enabled)
        assert(compact:GetNamedChild("Run").hidden and compact:GetNamedChild("Fail").hidden)
    end)

    Add("guided runs maximize and reopen without restarting", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("Guided").handlers.OnClicked()
        local title = compact:GetNamedChild("Title").text
        assert(title:find("Test 1/3: First", 1, true))
        assert(window.hidden and not compact.hidden and not compact:GetNamedChild("Expand").hidden)
        compact:GetNamedChild("Run").handlers.OnClicked()
        assert(window.hidden and not compact.hidden and SCENE_MANAGER.shown == 1)
        compact:GetNamedChild("Expand").handlers.OnClicked()
        assert(not window.hidden and compact.hidden)
        observedCallback(true)
        assert(not window.hidden and compact.hidden)
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(not window:GetNamedChild("Guided").enabled)
        assert(not pcall(window:GetNamedChild("Guided").handlers.OnClicked))
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport == report and report.state == "in-progress")
        window:GetNamedChild("Minimize").handlers.OnClicked()
        assert(window.hidden and not compact.hidden)
        SLASH_COMMANDS["/tptest"]()
        assert(window.hidden and not compact.hidden and SCENE_MANAGER.shown == 1)
        assert(compact:GetNamedChild("Title").text:find("Auto: passed", 1, true))
        compact:GetNamedChild("Pass").handlers.OnClicked()
        title = "Test 2/3: Second"
        assert(compact:GetNamedChild("Title").text:find(title, 1, true))
        compact:GetNamedChild("Close").handlers.OnClicked()
        assert(window.hidden and compact.hidden and SCENE_MANAGER.shown == 0)
        SLASH_COMMANDS["/tptest"]()
        assert(window.hidden and not compact.hidden and compact:GetNamedChild("Title").text:find(title, 1, true))
    end)

    Add("loaded library tests are available regardless of addon selection", function()
        Initialize()
        local window = TimsPrivateTestSuiteWindow
        assert(not window:GetNamedChild("Picker").hidden and not window:GetNamedChild("UnitTests").hidden)
        for _, entry in ipairs(addonManager.entries) do
            if entry.name == "OtherAddon" then entry.enabled = true end
            if entry.name == "LibTimsUtilities" then entry.enabled = false end
        end
        SLASH_COMMANDS["/tptest"]()
        assert(not window:GetNamedChild("Picker").hidden and not window:GetNamedChild("UnitTests").hidden)
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(unitCalls == 1 and window:GetNamedChild("UnitResult").text == "3/3 passed")
    end)

    Add("missing optional library opens silently and hides its tests", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window = TimsPrivateTestSuiteWindow
        assert(not window.hidden and window:GetNamedChild("Picker").hidden and window:GetNamedChild("UnitTests").hidden)
        assert(window:GetNamedChild("Result").text == "Choose a test to begin.")
        assert(window:GetNamedChild("SetupReload").handlers.OnClicked)
        assert(window:GetNamedChild("Finished").handlers.OnClicked)
    end, function() LibTimsUtilities = nil end)

    Add("incompatible library is reported without invoking its partial API", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window = TimsPrivateTestSuiteWindow
        assert(not window.hidden and not window:GetNamedChild("Picker").enabled)
        assert(window:GetNamedChild("Result").text == "LibTimsUtilities picker unavailable")
    end, function()
        LibTimsUtilities = { IconPicker = { Open = function() error("must not run") end } }
    end)

    Add("picker action passes a valid synthetic fixture and reports confirmation", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window = TimsPrivateTestSuiteWindow
        window:GetNamedChild("Picker").handlers.OnClicked()
        assert(pickerState.calls == 1 and pickerState.anchor == GuiRoot)
        assert(pickerState.title == "Private picker test")
        assert(pickerState.icon == "esoui/art/icons/item_generic_coinbag.dds")
        assert(pickerState.color[1] == 0.2 and pickerState.color[4] == 1)
        pickerState.confirm("selected.dds", { 0.1, 0.2, 0.3, 0.4 })
        assert(window:GetNamedChild("Result").text == "Selected: selected.dds\nRGBA: 0.100, 0.200, 0.300, 0.400")
        assert(TimsPrivateTestSuite.lastPickerResult == window:GetNamedChild("Result").text)
    end)

    Add("busy picker is not replaced", function()
        Initialize()
        pickerState.open = true
        TimsPrivateTestSuite.OpenPickerTest()
        assert(pickerState.calls == 0)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text == "The icon picker is already in use.")
    end)

    Add("default colour and cancellation are reported after closing the panel", function()
        Initialize()
        TimsPrivateTestSuite.OpenPickerTest()
        pickerState.confirm("selected.dds", nil)
        assert(TimsPrivateTestSuite.lastPickerResult == "Selected: selected.dds\nno colour (default)")
        TimsPrivateTestSuiteWindow:GetNamedChild("Close").handlers.OnClicked()
        pickerState.cancel()
        assert(TimsPrivateTestSuite.lastPickerResult == "Picker cancelled.")
        SLASH_COMMANDS["/tptest"]()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text == "Picker cancelled.")
    end)

    Add("the optional dependency is checked again when the action runs", function()
        Initialize()
        LibTimsUtilities = nil
        TimsPrivateTestSuite.OpenPickerTest()
        local window = TimsPrivateTestSuiteWindow
        assert(not window:GetNamedChild("Picker").enabled)
        assert(window:GetNamedChild("Result").text == "LibTimsUtilities picker unavailable")
        assert(pickerState.calls == 0)
    end)

    Add("unit results are displayed until a manual reload", function()
        Initialize()
        local window = TimsPrivateTestSuiteWindow
        assert(window:GetNamedChild("UnitTests").enabled)
        assert(window:GetNamedChild("UnitResult").text == "Nothing new")
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(unitCalls == 1 and reloaded == 0)
        assert(window:GetNamedChild("UnitResult").text == "3/3 passed")
        assert(window:GetNamedChild("Result").text == "Passed: 3/3 tests passed.")
        window:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 1)
    end)

    Add("unit failures and execution errors appear without reloading", function()
        Initialize()
        local window = TimsPrivateTestSuiteWindow
        LibTimsUtilities.RunReleaseUnitTests = function()
            LibTimsUtilities.Diagnostics.releaseSuite.testReports = "1000 | 0.1.0 | 2/3 tests passed"
        end
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(window:GetNamedChild("UnitResult").text == "2/3 passed")
        assert(window:GetNamedChild("Result").text == "Failed: 2/3 tests passed.")
        assert(reloaded == 0)
        local previousDetails = { preserved = true }
        LibTimsUtilities.Diagnostics.unitTestResults = previousDetails
        LibTimsUtilities.RunReleaseUnitTests = function()
            LibTimsUtilities.Diagnostics.unitTestResults = { state = "in-progress" }
            error("suite error")
        end
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(window:GetNamedChild("UnitResult").text == "Error")
        assert(window:GetNamedChild("Result").text:find("suite error", 1, true))
        assert(LibTimsUtilities.Diagnostics.releaseSuite.testReports == "1000 | 0.1.0 | 2/3 tests passed")
        assert(LibTimsUtilities.Diagnostics.unitTestResults == previousDetails)
        assert(reloaded == 0)
        LibTimsUtilities.RunReleaseUnitTests = function()
            LibTimsUtilities.Diagnostics.releaseSuite.testReports = "1000 | 0.1.0 | IN PROGRESS"
            error("suite interrupted")
        end
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(window:GetNamedChild("Result").text:find("suite interrupted", 1, true))
        assert(LibTimsUtilities.Diagnostics.releaseSuite.testReports == "1000 | 0.1.0 | 2/3 tests passed")
    end)

    Add("identical fresh reports pass but a missing new report does not", function()
        Initialize()
        local window = TimsPrivateTestSuiteWindow
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        suite.testReports = "1000 | 0.1.0 | 3/3 tests passed"
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(window:GetNamedChild("UnitResult").text == "3/3 passed")
        LibTimsUtilities.RunReleaseUnitTests = function() end
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(window:GetNamedChild("UnitResult").text == "Error")
        assert(window:GetNamedChild("Result").text:find("no new valid result", 1, true))
        assert(suite.testReports == "1000 | 0.1.0 | 3/3 tests passed")
    end)

    Add("malformed reports and a disappearing test API are reported", function()
        Initialize()
        local window = TimsPrivateTestSuiteWindow
        LibTimsUtilities.Diagnostics.releaseSuite.testReports = "1000 | 0.1.0 | 3/3 tests passed"
        local previousDetails = { preserved = true }
        LibTimsUtilities.Diagnostics.unitTestResults = previousDetails
        LibTimsUtilities.RunReleaseUnitTests = function()
            LibTimsUtilities.Diagnostics.releaseSuite.testReports = "1000 | 0.1.0 | 4/3 tests passed"
            LibTimsUtilities.Diagnostics.unitTestResults = { state = "complete" }
        end
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(window:GetNamedChild("Result").text:find("no new valid result", 1, true))
        assert(LibTimsUtilities.Diagnostics.releaseSuite.testReports == "1000 | 0.1.0 | 3/3 tests passed")
        assert(LibTimsUtilities.Diagnostics.unitTestResults == previousDetails)
        LibTimsUtilities.RunReleaseUnitTests = nil
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        assert(window:GetNamedChild("UnitResult").text == "Unavailable")
        assert(window:GetNamedChild("Result").text:find("did not run", 1, true))
        assert(reloaded == 0)
    end)

    Add("unit label starts fresh while preserving the saved result", function()
        LibTimsUtilities.Diagnostics.releaseSuite.testReports = "1000 | 0.1.0 | 2/3 tests passed"
        Initialize()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("UnitResult").text == "Nothing new")
        assert(LibTimsUtilities.Diagnostics.releaseSuite.testReports == "1000 | 0.1.0 | 2/3 tests passed")
    end)

    Add("missing unit test API disables the action without disabling the picker", function()
        Initialize()
        local window = TimsPrivateTestSuiteWindow
        assert(window:GetNamedChild("Picker").enabled and not window:GetNamedChild("UnitTests").enabled)
    end, function() LibTimsUtilities.RunReleaseUnitTests = nil end)

    Add("test actions do not change unrelated saved data", function()
        local own = { schemaVersion = 1, preserved = true }
        local consumer = { preserved = true }
        TimsPrivateTestSuite_SavedVariables = own
        OtherAddon_SavedVariables = consumer
        Initialize()
        TimsPrivateTestSuite.OpenPickerTest()
        pickerState.confirm("selected.dds", nil)
        assert(TimsPrivateTestSuite_SavedVariables == own and own.preserved)
        assert(OtherAddon_SavedVariables == consumer and consumer.preserved)
    end)

    Add("library setup applies only the requested addons and reloads", function()
        local manager = InstallManager()
        manager.dependsOn.libAddonKeybinds = "VotansKeybinder"
        Initialize()
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 1 and not manager:Enabled("OtherAddon"))
        for _, name in ipairs({ "TimsPrivateTestSuite", "LibTimsUtilities", "VotansKeybinder", "libAddonKeybinds" }) do
            assert(manager:Enabled(name), name)
        end
        assert(not manager:Enabled("AddonSelector") and not manager:Enabled("LibScrollableMenu"))
    end)

    Add("checkboxes remember independent choices including unavailable scaffolds", function()
        addonManager = MakeAddonManager({ {
            "TimsPrivateTestSuite", "LibTimsUtilities", "VotansKeybinder", "libAddonKeybinds",
            "InventoryCompanion", "AssistantsAndMore",
        } })
        Initialize()
        local inventory = createdRows.TimsPrivateOwn1:GetNamedChild("Check")
        local scaffold = createdRows.TimsPrivateOwn5:GetNamedChild("Check")
        assert(not inventory.checked and not scaffold.checked and scaffold.enabled)
        assert(createdRows.TimsPrivateOwn5:GetNamedChild("Label").color[1] == 0.5)
        inventory.toggle(inventory, true)
        scaffold.toggle(scaffold, true)
        local saved = TimsPrivateTestSuite_SavedVariables.setupSelections
        assert(saved.InventoryCompanion and saved.AssistantsAndMore)
        assert(not saved.TimCollectibles)
        inventory.toggle(inventory, false)
        addonManager.entries[6].enabled = true
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 1 and not addonManager:Enabled("AssistantsAndMore"))
        assert(saved.AssistantsAndMore)
        TimsPrivateTestSuiteWindow:GetNamedChild("SelectNone").handlers.OnClicked()
        assert(next(TimsPrivateTestSuite_SavedVariables.setupSelections) == nil)
        assert(not inventory.checked and not scaffold.checked)
    end)

    Add("saved choices remain checked when the panel initializes", function()
        TimsPrivateTestSuite_SavedVariables = {
            schemaVersion = 1,
            setupSelections = { LibTimsUtilities = true, rChat = true },
        }
        Initialize()
        assert(createdRows.TimsPrivateOwn4:GetNamedChild("Check").checked)
        assert(createdRows.TimsPrivateOther8:GetNamedChild("Check").checked)
    end)

    Add("selected addon includes required and owned optional integrations", function()
        addonManager = MakeAddonManager({ {
            "TimsPrivateTestSuite", "LibTimsUtilities", "VotansKeybinder", "libAddonKeybinds",
            "InventoryCompanion", "LibAddonMenu-2.0", "AutoCategory", "TamrielTradeCentre", "FCOItemSaver",
        } })
        addonManager.dependsOn.InventoryCompanion = "LibAddonMenu-2.0"
        Initialize()
        local check = createdRows.TimsPrivateOwn1:GetNamedChild("Check")
        check.toggle(check, true)
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 1 and not addonManager:Enabled("OtherAddon"))
        for _, name in ipairs({ "InventoryCompanion", "LibAddonMenu-2.0", "AutoCategory",
                               "TamrielTradeCentre", "FCOItemSaver", "LibTimsUtilities" }) do
            assert(addonManager:Enabled(name), name)
        end
    end)

    Add("optional omissions require confirmation without changing the selection", function()
        addonManager = MakeAddonManager({ {
            "TimsPrivateTestSuite", "VotansKeybinder", "libAddonKeybinds",
        } })
        Initialize()
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(shownDialog and shownData.warnings:find("LibTimsUtilities", 1, true))
        assert(addonManager.calls == 0 and addonManager:Enabled("OtherAddon") and reloaded == 0)
        shownDialog.buttons[1].callback({ data = shownData })
        assert(reloaded == 1 and not addonManager:Enabled("OtherAddon"))
    end)

    Add("missing required dependencies and old mandatory libraries fail before changes", function()
        local manager = InstallManager()
        manager.dependsOn.TimsPrivateTestSuite = "MissingLibrary"
        manager.nilMissingMetadata = true
        Initialize()
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(manager.calls == 0 and reloaded == 0)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("MissingLibrary", 1, true))
        manager.dependsOn.TimsPrivateTestSuite = nil
        manager.version = 5
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(manager.calls == 0 and reloaded == 0)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("version 6", 1, true))
    end)

    Add("unloadable optional integrations are reported and omitted after confirmation", function()
        addonManager = MakeAddonManager({ {
            "TimsPrivateTestSuite", "LibTimsUtilities", "VotansKeybinder", "libAddonKeybinds",
            "InventoryCompanion", "AutoCategory", "TamrielTradeCentre", "FCOItemSaver",
        } })
        addonManager.dependsOn.FCOItemSaver = "MissingFcoDependency"
        addonManager.nilMissingMetadata = true
        Initialize()
        local check = createdRows.TimsPrivateOwn1:GetNamedChild("Check")
        check.toggle(check, true)
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(addonManager.calls == 0 and shownData.warnings:find("MissingFcoDependency", 1, true))
        shownDialog.buttons[1].callback({ data = shownData })
        assert(reloaded == 1 and addonManager:Enabled("InventoryCompanion"))
        assert(not addonManager:Enabled("FCOItemSaver"))
    end)

    Add("guided label starts fresh and shows in-progress results", function()
        local old = {
            state = "complete", startedAt = 100, libraryVersion = "0.1.0", outcome = "pass",
            tests = { { id = "old", status = "pass" } },
        }
        TimsPrivateTestSuite_SavedVariables = { schemaVersion = 1, guidedReport = old, preserved = true }
        Initialize()
        local window = TimsPrivateTestSuiteWindow
        assert(window:GetNamedChild("Guided").enabled)
        assert(window:GetNamedChild("GuidedResult").text == "Nothing new")
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport == old)
        window:GetNamedChild("Guided").handlers.OnClicked()
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(report ~= old and report.state == "in-progress" and report.outcome == "pending")
        assert(window:GetNamedChild("GuidedResult").text == "In progress")
        assert(report.tests[1].status == "not-run" and TimsPrivateTestSuite_SavedVariables.preserved)
    end)

    Add("completed results remain saved but labels reset after reload", function()
        Initialize()
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("UnitTests").handlers.OnClicked()
        window:GetNamedChild("Guided").handlers.OnClicked()
        compact:GetNamedChild("Run").handlers.OnClicked()
        observedCallback(true)
        compact:GetNamedChild("Pass").handlers.OnClicked()
        compact:GetNamedChild("Run").handlers.OnClicked()
        observedCallback(true)
        compact:GetNamedChild("Pass").handlers.OnClicked()
        inventoryScene:SetState(SCENE_SHOWN)
        inventoryScene:SetState(SCENE_HIDDEN)
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(report.tests[3].automaticStatus == "pass" and report.tests[3].humanStatus == nil)
        local summary = LibTimsUtilities.Diagnostics.releaseSuite.testReports
        assert(window:GetNamedChild("UnitResult").text == "3/3 passed")
        assert(window:GetNamedChild("GuidedResult").text == "3/3 passed")
        window:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 1)
        for _, source in ipairs(RuntimeSources) do assert(loadstring(source))() end
        Initialize()
        assert(window:GetNamedChild("UnitResult").text == "Nothing new")
        assert(window:GetNamedChild("GuidedResult").text == "Nothing new")
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport == report and report.outcome == "pass")
        assert(LibTimsUtilities.Diagnostics.releaseSuite.testReports == summary)
    end)

    Add("guided tests can repeat, pass and fail with a note", function()
        Initialize()
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("Guided").handlers.OnClicked()
        compact:GetNamedChild("Run").handlers.OnClicked()
        assert(observedId == "first" and not compact:GetNamedChild("Pass").enabled)
        observedCallback(true)
        assert(compact:GetNamedChild("Pass").enabled)
        compact:GetNamedChild("Run").handlers.OnClicked()
        assert(not compact:GetNamedChild("Pass").enabled)
        observedCallback(true)
        compact:GetNamedChild("Pass").handlers.OnClicked()
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.tests[1].status == "pass")
        compact:GetNamedChild("Run").handlers.OnClicked()
        assert(observedId == "second")
        observedCallback(true)
        compact:GetNamedChild("FailureNote"):SetText("Unexpected output")
        compact:GetNamedChild("Fail").handlers.OnClicked()
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(report.state == "in-progress" and report.tests[2].status == "fail")
        inventoryScene:SetState(SCENE_SHOWN)
        inventoryScene:SetState(SCENE_HIDDEN)
        assert(report.state == "complete" and report.outcome == "fail")
        assert(report.tests[2].status == "fail" and report.tests[2].note == "Unexpected output")
        assert(window:GetNamedChild("GuidedResult").text == "2/3 passed")
        assert(compact:GetNamedChild("Run").hidden and compact:GetNamedChild("FailureNoteBackdrop").hidden)
        window:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 1)
    end)

    Add("guided early failure leaves remaining tests not run", function()
        Initialize()
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("Guided").handlers.OnClicked()
        compact:GetNamedChild("Run").handlers.OnClicked()
        observedCallback(true)
        compact:GetNamedChild("Fail").handlers.OnClicked()
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(report.state == "complete" and report.outcome == "fail")
        assert(report.tests[1].status == "fail" and report.tests[1].note == nil)
        assert(report.tests[2].status == "not-run")
    end)

    Add("guided execution errors are recorded and never presented as a pass", function()
        Initialize()
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("Guided").handlers.OnClicked()
        compact:GetNamedChild("Run").handlers.OnClicked()
        observedCallback(false, "HUD failed")
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(report.state == "in-progress" and report.tests[1].automaticStatus == "fail")
        assert(report.tests[1].automaticDetails:find("HUD failed", 1, true))
        compact:GetNamedChild("Pass").handlers.OnClicked()
        assert(report.state == "complete" and report.outcome == "fail")
        assert(report.tests[1].status == "fail" and report.tests[1].humanStatus == "pass")
        assert(compact:GetNamedChild("Run").hidden and window:GetNamedChild("SetupReload").enabled)
    end)

    Add("automatic checks compare live submissions and preserve retry notes", function()
        LibTimsUtilities.GetObservedTestDefinitions = function()
            return { {
                id = "checked", name = "Checked", instructions = "Observe", stopOnFailure = false,
                watchTag = "LTUOBS CHECK",
                expectedChat = { "LTUOBS CHECK chat" }, expectedHud = { { text = "LTUOBS CHECK hud", category = 7 } },
            } }
        end
        CENTER_SCREEN_ANNOUNCE.DisplayMessage = function(_, params)
            params.text, params.category = nil, nil
            return false
        end
        local function EmitHud(text, category)
            local params = { text = text, category = category }
            function params:GetMainText() return self.text end
            function params:GetCategory() return self.category end
            CENTER_SCREEN_ANNOUNCE:DisplayMessage(params)
        end
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("Guided").handlers.OnClicked()
        compact:GetNamedChild("FailureNote"):SetText("Looks odd")
        local result = TimsPrivateTestSuite_SavedVariables.guidedReport.tests[1]

        compact:GetNamedChild("Run").handlers.OnClicked()
        d("unrelated LTU message")
        d("LTUOBS OTHER message")
        d("LTUOBS CHECK incorrect")
        EmitHud("LTUOBS CHECK hud", 7)
        observedCallback(true)
        assert(result.automaticStatus == "fail" and result.automaticDetails:find("chat item 1", 1, true))
        assert(compact:GetNamedChild("Title").text:find("Auto: FAILED", 1, true))

        compact:GetNamedChild("Run").handlers.OnClicked()
        d("LTUOBS CHECK chat")
        EmitHud("LTUOBS CHECK hud", 8)
        observedCallback(true)
        assert(result.automaticStatus == "fail" and result.automaticDetails:find("hud item 1", 1, true))
        assert(compact:GetNamedChild("FailureNote"):GetText() == "Looks odd")

        compact:GetNamedChild("Run").handlers.OnClicked()
        d("LTUOBS CHECK chat")
        observedCallback(true)
        assert(result.automaticStatus == "fail" and result.automaticDetails:find("hud item 1", 1, true))

        compact:GetNamedChild("Run").handlers.OnClicked()
        d("LTUOBS CHECK chat")
        d("LTUOBS CHECK unexpected")
        EmitHud("LTUOBS CHECK hud", 7)
        observedCallback(true)
        assert(result.automaticStatus == "fail" and result.automaticDetails:find("chat item 2", 1, true))

        compact:GetNamedChild("Run").handlers.OnClicked()
        d("unrelated LTU message")
        d("LTUOBS OTHER message")
        d("LTUOBS CHECK chat")
        EmitHud("LTUOBS CHECK hud", 7)
        observedCallback(true)
        assert(result.automaticStatus == "pass" and result.automaticDetails == nil)
        compact:GetNamedChild("Pass").handlers.OnClicked()
        assert(result.status == "pass" and result.humanStatus == "pass" and result.note == "Looks odd")
    end)

    Add("invalid diagnostics fail and rate-limited attempts cannot pass", function()
        Initialize()
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("Guided").handlers.OnClicked()
        local result = TimsPrivateTestSuite_SavedVariables.guidedReport.tests[1]
        for _, metadata in ipairs({ false, {}, { rateLimitHit = "yes" } }) do
            compact:GetNamedChild("Run").handlers.OnClicked()
            rawObservedCallback(true, nil, metadata)
            assert(result.automaticStatus == "fail")
            assert(result.automaticDetails == "Test returned invalid rate-limit diagnostics.")
        end
        compact:GetNamedChild("Run").handlers.OnClicked()
        rawObservedCallback(true)
        assert(result.automaticStatus == "fail")
        compact:GetNamedChild("Run").handlers.OnClicked()
        observedCallback(true, nil, { rateLimitHit = true })
        assert(result.automaticStatus == "rate-limit" and result.status == "not-run")
        assert(compact:GetNamedChild("Title").text:find("Rate limit hit", 1, true))
        assert(not compact:GetNamedChild("Pass").enabled and compact:GetNamedChild("Fail").enabled)
        assert(not pcall(compact:GetNamedChild("Pass").handlers.OnClicked))
        compact:GetNamedChild("Fail").handlers.OnClicked()
        assert(result.status == "fail" and result.humanStatus == "fail")
        for _, source in ipairs(RuntimeSources) do assert(loadstring(source))() end
        Initialize()
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.tests[1] == result)
        assert(result.automaticStatus == "rate-limit")
    end)

    Add("missing output hooks prevent a guided run without replacing its report", function()
        local old = {
            state = "complete", startedAt = 100, libraryVersion = "0.1.0", outcome = "pass",
            tests = { { id = "old", status = "pass" } },
        }
        TimsPrivateTestSuite_SavedVariables = { schemaVersion = 1, guidedReport = old }
        Initialize()
        CENTER_SCREEN_ANNOUNCE.DisplayMessage = nil
        TimsPrivateTestSuiteWindow:GetNamedChild("Guided").handlers.OnClicked()
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport == old)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("Could not watch test output", 1, true))
    end)

    Add("action fail records feedback and unregisters its scene callback", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("KeepCursor").toggle(nil, false)
        window:GetNamedChild("Guided").handlers.OnClicked()
        assert(SCENE_MANAGER.shown == 1 and window.hidden and not compact.hidden)
        local other = MakeControl()
        SCENE_MANAGER:RegisterTopLevel(other, true)
        for index = 1, 2 do
            compact:GetNamedChild("Run").handlers.OnClicked()
            observedCallback(true)
            if index == 2 then SCENE_MANAGER:ShowTopLevel(other) end
            compact:GetNamedChild("Pass").handlers.OnClicked()
        end
        assert(SCENE_MANAGER.shown == 1 and not other.hidden)
        assert(compact:GetNamedChild("Instructions").text:find("other UI", 1, true))
        assert(compact:GetNamedChild("Run").hidden and compact:GetNamedChild("Pass").hidden)
        assert(not compact:GetNamedChild("ActionFail").hidden and compact:GetNamedChild("ActionFail").enabled)
        local stale = inventoryScene.callbacks.StateChange
        compact:GetNamedChild("FailureNote"):SetText("Cannot open it")
        compact:GetNamedChild("ActionFail").handlers.OnClicked()
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        local result = report.tests[3]
        assert(report.state == "complete" and report.outcome == "fail")
        assert(result.status == "fail" and result.humanStatus == "fail" and result.automaticStatus == nil)
        assert(result.note == "Cannot open it" and inventoryScene.callbacks.StateChange == nil)
        stale(SCENE_SHOWN, SCENE_HIDDEN)
        assert(report.outcome == "fail" and result.automaticStatus == nil)
        assert(SCENE_MANAGER.shown == 1 and not other.hidden)
        SCENE_MANAGER:HideTopLevel(other)
        for _, source in ipairs(RuntimeSources) do assert(loadstring(source))() end
        Initialize()
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport == report)
        assert(result.humanStatus == "fail" and result.note == "Cannot open it")
    end)

    Add("automatic inventory action handles open, hidden and maximized panels", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("KeepCursor").toggle(nil, false)
        window:GetNamedChild("Guided").handlers.OnClicked()
        for _ = 1, 2 do
            compact:GetNamedChild("Run").handlers.OnClicked()
            observedCallback(true)
            compact:GetNamedChild("Pass").handlers.OnClicked()
        end
        assert(inventoryScene.callbacks.StateChange and SCENE_MANAGER.shown == 0)
        local completing = inventoryScene.callbacks.StateChange
        compact:GetNamedChild("Close").handlers.OnClicked()
        inventoryScene:SetState(SCENE_SHOWN)
        inventoryScene:SetState(SCENE_HIDDEN)
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(report.state == "complete" and report.outcome == "pass")
        assert(report.tests[3].automaticStatus == "pass" and report.tests[3].humanStatus == nil)
        completing(SCENE_SHOWN, SCENE_HIDDEN)
        assert(SCENE_MANAGER.shown == 0 and compact.hidden and window.hidden and not SCENE_MANAGER.cursorMode)
        assert(inventoryScene.callbacks.StateChange == nil)
        SLASH_COMMANDS["/tptest"]()
        assert(not window.hidden and compact.hidden and SCENE_MANAGER.shown == 0)
        window:GetNamedChild("Guided").handlers.OnClicked()
        for index = 1, 2 do
            compact:GetNamedChild("Run").handlers.OnClicked()
            observedCallback(true)
            if index == 2 then inventoryScene.state = SCENE_SHOWN end
            compact:GetNamedChild("Pass").handlers.OnClicked()
        end
        assert(compact:GetNamedChild("Instructions").text:find("Close, then", 1, true))
        inventoryScene:SetState(SCENE_HIDDEN)
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.state == "in-progress")
        compact:GetNamedChild("Expand").handlers.OnClicked()
        assert(not window.hidden and compact.hidden and SCENE_MANAGER.shown == 0)
        inventoryScene:SetState(SCENE_SHOWN)
        inventoryScene:SetState(SCENE_HIDDEN)
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.outcome == "pass")
        assert(not window.hidden and compact.hidden and window:GetNamedChild("SetupReload").enabled)
        assert(SCENE_MANAGER.shown == 0)
        assert(not window:GetNamedChild("KeepCursor").checked)
    end)

    Add("an unavailable action can be failed with feedback", function()
        IsInGamepadPreferredMode = function() return true end
        Initialize()
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("Guided").handlers.OnClicked()
        for _ = 1, 2 do
            compact:GetNamedChild("Run").handlers.OnClicked()
            observedCallback(true)
            compact:GetNamedChild("Pass").handlers.OnClicked()
        end
        assert(compact:GetNamedChild("Title").text:find("Auto: FAILED", 1, true))
        assert(compact:GetNamedChild("Instructions").text:find("keyboard mode", 1, true))
        compact:GetNamedChild("FailureNote"):SetText("Gamepad")
        compact:GetNamedChild("ActionFail").handlers.OnClicked()
        local result = TimsPrivateTestSuite_SavedVariables.guidedReport.tests[3]
        assert(result.status == "fail" and result.automaticStatus == "fail")
        assert(result.humanStatus == "fail" and result.note == "Gamepad")
    end)

    Add("interrupted guided reports are preserved and identified on reload", function()
        Initialize()
        local window = TimsPrivateTestSuiteWindow
        window:GetNamedChild("Guided").handlers.OnClicked()
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        for _, source in ipairs(RuntimeSources) do assert(loadstring(source))() end
        Initialize()
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport == report and report.state == "in-progress")
        assert(window:GetNamedChild("GuidedResult").text == "Interrupted")
    end)

    Add("missing addons leave the selection untouched and report the problem", function()
        addonManager = MakeAddonManager({ { "TimsPrivateTestSuite" } })
        Initialize()
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(addonManager.calls == 0 and addonManager:Enabled("OtherAddon") and reloaded == 0)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("unavailable addon", 1, true))
    end)

    Add("failed selection restores the previous state without reloading", function()
        local manager = InstallManager()
        manager.blockName = "LibTimsUtilities"
        Initialize()
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 0 and manager:Enabled("OtherAddon"))
        assert(not manager:Enabled("TimsPrivateTestSuite") and not manager:Enabled("VotansKeybinder"))
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("previous selection restored", 1, true))
    end)

    Add("dependency errors restore the previous selection instead of reloading", function()
        local manager = InstallManager()
        manager.unavailableDependencies = "LibTimsUtilities"
        Initialize()
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 0 and manager:Enabled("OtherAddon"))
        assert(not manager:Enabled("LibTimsUtilities"))
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("Missing or disabled dependencies", 1, true))
    end)

    Add("finished confirmation enables selector and hands off logout across reload", function()
        local manager = InstallManager()
        Initialize()
        TimsPrivateTestSuiteWindow:GetNamedChild("Finished").handlers.OnClicked()
        assert(shownDialog and reloaded == 0 and manager.calls == 0)
        shownDialog.buttons[1].callback()
        assert(manager:Enabled("AddonSelector") and manager:Enabled("LibScrollableMenu"))
        assert(manager:Enabled("OtherAddon") and reloaded == 1 and loggedOut == 0)
        assert(TimsPrivateTestSuite_SavedVariables.pendingLogout.characterId == characterId)
        SetupSelector()
        for _, source in ipairs(RuntimeSources) do
            assert(loadstring(source))()
        end
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED, false)
        assert(loggedOut == 1 and TimsPrivateTestSuite_SavedVariables.pendingLogout == nil)
    end)

    Add("finished does not log out after login or a stale or wrong-character handoff", function()
        Initialize()
        SetupSelector()
        local saved = TimsPrivateTestSuite_SavedVariables
        saved.pendingLogout = { characterId = characterId, requestedAt = timestamp }
        TimsPrivateTestSuite.ResumeFinished(true)
        assert(loggedOut == 0 and saved.pendingLogout == nil)
        saved.pendingLogout = { characterId = characterId, requestedAt = timestamp - 301 }
        TimsPrivateTestSuite.ResumeFinished(false)
        assert(loggedOut == 0 and saved.pendingLogout == nil)
        saved.pendingLogout = { characterId = "other", requestedAt = timestamp }
        TimsPrivateTestSuite.ResumeFinished(false)
        assert(loggedOut == 0 and saved.pendingLogout == nil)
    end)

    Add("finished reports a missing logout pack rather than logging out", function()
        Initialize()
        TimsPrivateTestSuite_SavedVariables.pendingLogout = { characterId = characterId, requestedAt = timestamp }
        AddonSelectorGlobal = { acwsvChar = {}, getSVTableForPackBySavedType = function() end, loadAddonPackNow = function() end }
        TimsPrivateTestSuite.ResumeFinished(false)
        assert(loggedOut == 0 and TimsPrivateTestSuite_SavedVariables.pendingLogout == nil)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("No Addon Selector logout pack", 1, true))
    end)

    Add("invalid saved handoff is rejected without changing unrelated data", function()
        TimsPrivateTestSuite_SavedVariables = { schemaVersion = 1, preserved = true, pendingLogout = "invalid" }
        Initialize()
        assert(TimsPrivateTestSuite_SavedVariables.pendingLogout == "invalid")
        assert(TimsPrivateTestSuite_SavedVariables.preserved)
        assert(SLASH_COMMANDS["/tptest"] and not TimsPrivateTestSuiteWindow:GetNamedChild("Finished").enabled)
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text:find("Invalid tester saved data", 1, true))
    end)

    Add("invalid selections and guided reports preserve data and disable writes", function()
        for _, invalid in ipairs({
            { schemaVersion = 1, preserved = true, setupSelections = { InventoryCompanion = "yes" } },
            { schemaVersion = 1, preserved = true, guidedReport = { state = "complete" } },
            { schemaVersion = 1, preserved = true, guidedReport = {
                state = "complete", startedAt = 100, libraryVersion = "0.1.0", outcome = "pass",
                tests = { { id = "first", status = "pass", automaticStatus = "fail", humanStatus = "pass" } },
            } },
            { schemaVersion = 1, preserved = true, guidedReport = {
                state = "in-progress", startedAt = 100, libraryVersion = "0.1.0", outcome = "pending",
                tests = { { id = "first", status = "not-run", automaticDetails = {} } },
            } },
            { schemaVersion = 1, preserved = true, guidedReport = {
                state = "complete", startedAt = 100, libraryVersion = "0.1.0", outcome = "fail",
                tests = { { id = "first", status = "fail", automaticStatus = "rate-limit", humanStatus = "pass" } },
            } },
        }) do
            TimsPrivateTestSuite_SavedVariables = invalid
            for _, source in ipairs(RuntimeSources) do assert(loadstring(source))() end
            Initialize()
            local window = TimsPrivateTestSuiteWindow
            assert(invalid.preserved and TimsPrivateTestSuite_SavedVariables == invalid)
            assert(not window:GetNamedChild("SetupReload").enabled)
            assert(not window:GetNamedChild("Guided").enabled)
            assert(window:GetNamedChild("Picker").enabled and SLASH_COMMANDS["/tptest"])
            assert(window:GetNamedChild("Result").text:find("Invalid tester saved data", 1, true))
        end
    end)

    return tests
end
