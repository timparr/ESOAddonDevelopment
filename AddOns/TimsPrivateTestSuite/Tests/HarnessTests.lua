EVENT_ADD_ON_LOADED = 1
EVENT_PLAYER_ACTIVATED = 2
SLASH_COMMANDS = {}
EVENT_MANAGER = { handlers = {} }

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
    function control:SetHandler(name, handler) self.handlers[name] = handler end
    function control:SetEnabled(value) self.enabled = value end
    function control:SetText(value) self.text = value end
    function control:BringWindowToTop() self.raised = (self.raised or 0) + 1 end
    function control:GetLeft() return 100 end
    function control:GetTop() return 200 end
    return control
end

TimsPrivateTestSuiteWindow = MakeControl()
LibTimsUtilities = { IconPicker = {} }
pickerState = { open = false, calls = 0 }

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
        window:GetNamedChild("Close").handlers.OnClicked()
        assert(window.hidden)
        FireEvent(EVENT_PLAYER_ACTIVATED)
        assert(window.hidden)
        SLASH_COMMANDS["/tptest"]()
        assert(not window.hidden and window.raised == 2)
        SLASH_COMMANDS["/tptest"]()
        assert(not window.hidden and window.raised == 3)
    end)

    Add("missing library leaves a visible panel and disables the picker", function()
        Initialize()
        FireEvent(EVENT_PLAYER_ACTIVATED)
        local window = TimsPrivateTestSuiteWindow
        assert(not window.hidden and not window:GetNamedChild("Picker").enabled)
        assert(window:GetNamedChild("Result").text == "LibTimsUtilities picker unavailable")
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
        assert(pickerState.calls == 1 and pickerState.anchor == window)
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
        TimsPrivateTestSuiteWindow:SetHidden(true)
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

    Add("test actions do not change unrelated saved data", function()
        local own = { preserved = true }
        local consumer = { preserved = true }
        TimsPrivateTestSuite_SavedVariables = own
        OtherAddon_SavedVariables = consumer
        Initialize()
        TimsPrivateTestSuite.OpenPickerTest()
        pickerState.confirm("selected.dds", nil)
        assert(TimsPrivateTestSuite_SavedVariables == own and own.preserved)
        assert(OtherAddon_SavedVariables == consumer and consumer.preserved)
    end)

    return tests
end
