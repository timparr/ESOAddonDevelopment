local controls = {}
local function MakeControl(name)
    local control = { name = name, children = {}, handlers = {}, hidden = false }
    function control:GetNamedChild(child)
        if not self.children[child] then self.children[child] = MakeControl(self.name .. child) end
        return self.children[child]
    end
    function control:SetHidden(value)
        local changed = self.hidden ~= value
        self.hidden = value
        if changed and value and self.handlers.OnHide then self.handlers.OnHide(self) end
    end
    function control:SetHandler(event, handler) self.handlers[event] = handler end
    function control:SetColor(...) self.color = { ... } end
    function control:SetTexture(value) self.texture = value end
    function control:SetTextureCoords(...) self.coords = { ... } end
    function control:SetText(value) self.text = value end
    function control:SetEnabled(value) self.enabled = value end
    function control:ClearAnchors() end
    function control:SetAnchor(...) self.anchor = { ... } end
    function control:SetWidth(value) self.width = value end
    function control:SetHeight(value) self.height = value end
    function control:SetDimensions(width, height) self.width, self.height = width, height end
    function control:GetLeft() return 12 end
    function control:GetTop() return 34 end
    function control:BringWindowToTop() end
    return control
end

LibTimsUtilities_IconPickerWindow = MakeControl("picker")
GuiRoot = MakeControl("root")
TOPLEFT = 1
function CreateControlFromVirtual(prefix, parent, template, index)
    local control = MakeControl(prefix .. index)
    controls[#controls + 1] = control
    return control
end
function ZO_Scroll_UpdateScrollBar() end
function ZO_Scroll_ResetToTop() end
COLOR_PICKER = { Show = function() end }

EVENT_ADD_ON_LOADED = 1
EVENT_MANAGER = {}
function EVENT_MANAGER:RegisterForEvent(name, event, callback) self.callback = callback end
function EVENT_MANAGER:UnregisterForEvent() end
function ZO_CreateStringId(name, value) end
now = 10000
function GetGameTimeMilliseconds() return now end
function GetTimeStamp() return 123456 end
chat, alerts = {}, {}
function d(text) chat[#chat + 1] = text end
SOUNDS = { NONE = 0 }
CSA_CATEGORY_LARGE_TEXT, CSA_CATEGORY_MAJOR_TEXT, CSA_CATEGORY_SMALL_TEXT = 1, 2, 3
CENTER_SCREEN_ANNOUNCE_TYPE_DISPLAY_ANNOUNCEMENT = 1
CENTER_SCREEN_ANNOUNCE = {}
function CENTER_SCREEN_ANNOUNCE:CreateMessageParams(category)
    local params = { category = category }
    function params:SetText(text) self.text = text end
    function params:SetCSAType(value) self.csaType = value end
    function params:MarkSuppressIconFrame() self.suppressedIcon = true end
    return params
end
function CENTER_SCREEN_ANNOUNCE:DisplayMessage(params) alerts[#alerts + 1] = params end

function GetLibraryTests()
    local lib = LibTimsUtilities
    local tests = {}
    local function Add(name, run) tests[#tests + 1] = { name = name, run = run } end

    Add("initialization validates diagnostics and preserves unrelated fields", function()
        assert(lib.Diagnostics == nil and #chat == 0)
        LibTimsUtilities_Diagnostics = { unrelated = 42, releaseSuite = { testReports = 42, other = true } }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.unrelated == 42 and lib.Diagnostics.releaseSuite.other)
        assert(#chat == 1 and chat[1]:find("malformed", 1, true))
        assert(lib.Diagnostics.releaseSuite.testReports == nil)
        LibTimsUtilities_Diagnostics = { unrelated = 43, releaseSuite = "invalid" }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.unrelated == 43 and type(lib.Diagnostics.releaseSuite) == "table")
        assert(chat[#chat]:find("malformed", 1, true))
        LibTimsUtilities_Diagnostics = "invalid"
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(type(lib.Diagnostics) == "table" and type(lib.Diagnostics.releaseSuite) == "table")
        assert(chat[#chat]:find("malformed", 1, true))
        LibTimsUtilities_Diagnostics = { releaseSuite = { testReports = "123 | ... | 0/0 tests passed" } }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.releaseSuite.testReports == nil)
        LibTimsUtilities_Diagnostics = { releaseSuite = { testReports = "123 | 0.1.0 | 1/2 tests passed" } }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.releaseSuite.testReports == "123 | 0.1.0 | 1/2 tests passed")
        LibTimsUtilities_Diagnostics = { unrelated = 42, releaseSuite = { other = true } }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
    end)

    Add("registration rejects bad inputs and observes the live debug getter", function()
        assert(not pcall(lib.RegisterAddon, "", function() return false end))
        assert(not pcall(lib.RegisterAddon, "   ", function() return false end))
        assert(not pcall(lib.RegisterAddon, "Name", true))
        assert(not pcall(lib.UserMessage, {}, "x"))
        local value = false
        local token = lib.RegisterAddon("Example Name", function() return value end)
        assert(lib.DisplayName(token) == "Example Name")
        local before = #chat
        lib.DebugMessage(token, "hidden")
        assert(#chat == before)
        value = true
        lib.DebugMessage(token, "visible")
        assert(chat[#chat] == "|c4FC3F7Example Name (DEBUG):|r visible")
        value = "true"
        assert(not pcall(lib.DebugMessage, token, "invalid"))
        local marker = {}
        local failing = lib.RegisterAddon("Failing", function() error(marker) end)
        local ok, err = pcall(lib.DebugMessage, failing, "invalid")
        assert(not ok and err == marker)
    end)

    Add("global limiter compares consumers and enforces duplicate and burst boundaries", function()
        local a = lib.RegisterAddon("A", function() return false end)
        local b = lib.RegisterAddon("B", function() return true end)
        local clock = 10000
        lib.BeginMessageCapture(function() return clock end)
        lib.UserMessage(a, "same", "one")
        clock = clock + 499
        lib.UserMessage(b, "same", "two")
        clock = clock + 1
        lib.UserMessage(b, "same", "three")
        for index = 1, 5 do
            clock = clock + 1
            lib.UserMessage(index % 2 == 0 and a or b, "message " .. index, "alert")
        end
        local messages = lib.EndMessageCapture()
        assert(#messages == 8 and messages[2].suppressed and not messages[3].suppressed)
        assert(messages[7].hud == "...check chat for more!" and messages[8].hud == nil)
        assert(messages[8].chat == "message 5")
    end)

    Add("restricted warnings retain destination and duplicate-key behavior", function()
        local token = lib.RegisterAddon("Warnings", function() return false end)
        local clock = 20000
        lib.BeginMessageCapture(function() return clock end)
        lib.UserWarning(token, nil, "one", true)
        clock = clock + 1
        lib.UserWarning(token, nil, "two", true)
        clock = clock + 1
        lib.UserWarning(token, nil, "two", true)
        for index = 3, 7 do
            clock = clock + 1
            lib.UserWarning(token, nil, "alert " .. index, true)
        end
        local messages = lib.EndMessageCapture()
        assert(#messages == 7 and messages[3].suppressed)
        assert(messages[7].hud == "alert 6")
    end)

    Add("sender identity and debug setting control actual duplicate output", function()
        now = now + 100000
        local a = lib.RegisterAddon("Sender A", function() return false end)
        local debugB = true
        local b = lib.RegisterAddon("Sender B", function() return debugB end)
        lib.UserMessage(a, "identity", nil)
        assert(chat[#chat] == "|cFFFFFFSender A: |ridentity")
        now = now + 1
        lib.UserMessage(b, "identity", "alert")
        assert(chat[#chat] == "|cFF9800Sender B: |r[DUPLICATE BLOCKED] identity")
        assert(alerts[#alerts].text == "|cFF9800[DUP] alert|r")
        debugB = false
        now = now + 1
        lib.UserMessage(b, "identity", "alert")
        assert(chat[#chat] == "|c888888[Sender B Dupe Suppressed]:|r identity")
    end)

    Add("formatting and geometry preserve outputs and required inputs", function()
        assert(lib.FormatTime(0) == "0s" and lib.FormatTime(60) == "1m" and lib.FormatTime(61) == "1m 1s")
        assert(lib.FormatBigNumber(nil) == "0" and lib.FormatBigNumber(false) == "0")
        assert(lib.FormatBigNumber(1000000) == "1.00m")
        local value, count = lib.EscapeEsoMarkup("a|b|")
        assert(value == "a||b||" and count == 2)
        assert(lib.UnCamelCase("TestAPI2") == "Test API 2")
        local a = {x=0, y=0, width=10, height=10}
        local b = {x=10, y=0, width=10, height=10}
        assert(not lib.Intersects(a, b, 0) and lib.Intersects(a, b, 1))
        assert(lib.Clamp(30, 5, 10) == 5 and lib.Clamp(2, 12, 10) == 0)
        assert(not pcall(lib.Intersects, a, b) and not pcall(lib.Clamp, 1, nil, 2))
    end)

    Add("timers preserve nils and clean up nested errors independently", function()
        local clock = 0
        local timer = lib.CreateTimer(function() clock = clock + 1; return clock end)
        local other = lib.CreateTimer(function() return 10 end)
        local marker = {}
        assert(timer.GetLastTiming() == nil)
        local values = { n = 0 }
        local function Save(...) values = { n = select("#", ...), ... } end
        Save(timer.TimeAction("action", function(a, b, c)
            assert(a == 1 and b == nil and c == 3)
            local ok, err = pcall(timer.TimePhase, "bad", function() error(marker) end)
            assert(not ok and err == marker)
            timer.TimePhase("next", function() timer.TimeAction("nested", function() end) end)
            other.TimeAction("independent", function() end)
            return nil, "value", nil
        end, 1, nil, 3))
        assert(values.n == 3 and values[1] == nil and values[2] == "value" and values[3] == nil)
        local record = timer.GetLastTiming()
        assert(record.phases[1].depth == 0 and record.phases[1].ms == nil)
        assert(record.phases[2].depth == 0 and record.phases[3].depth == 1)
        assert(other.GetLastTiming().name == "independent")
        local ok, err = pcall(timer.TimeAction, "failure", function() error(marker) end)
        assert(not ok and err == marker)
        timer.TimeAction("after", function() end)
        assert(timer.GetLastTiming().name == "after")

        local clockCalls = 0
        local failingClock = lib.CreateTimer(function()
            clockCalls = clockCalls + 1
            if clockCalls == 2 then error("clock failed") end
            return clockCalls
        end)
        ok, err = pcall(failingClock.TimeAction, "unfinished", function() error(marker) end)
        assert(not ok and err == marker and clockCalls == 1)
        assert(failingClock.GetLastTiming().name == "unfinished" and failingClock.GetLastTiming().ms == nil)
        clockCalls = 2
        failingClock.TimeAction("recovered", function() end)
        assert(failingClock.GetLastTiming().name == "recovered")

        clockCalls = 0
        local finalClockFailure = lib.CreateTimer(function()
            clockCalls = clockCalls + 1
            if clockCalls == 4 then error("final clock failed") end
            return clockCalls
        end)
        finalClockFailure.TimeAction("previous", function() end)
        ok, err = pcall(finalClockFailure.TimeAction, "latest", function() end)
        assert(not ok and tostring(err):find("final clock failed", 1, true))
        assert(finalClockFailure.GetLastTiming().name == "latest" and finalClockFailure.GetLastTiming().ms == nil)
        finalClockFailure.TimeAction("after clock failure", function() end)
        assert(finalClockFailure.GetLastTiming().name == "after clock failure")
    end)

    Add("release suite records the required result without touching unrelated data", function()
        lib.RunReleaseUnitTests()
        assert(lib.Diagnostics.unrelated == 42 and lib.Diagnostics.releaseSuite.other)
        assert(lib.Diagnostics.releaseSuite.testReports == "123456 | 0.1.0 | 3/3 tests passed")
    end)

    return tests
end
