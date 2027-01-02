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
LibTimsUtilities_IconPickerCursorLock = MakeControl("pickerCursorLock")
TOPLEVEL_LOCKS_UI_MODE = true
SCENE_MANAGER = { RegisterTopLevel = function() end }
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

EVENT_ADD_ON_LOADED, EVENT_OPEN_FENCE, EVENT_CLOSE_STORE = 1, 2, 3
EVENT_MANAGER = { registered = {} }
function EVENT_MANAGER:RegisterForEvent(name, event, callback)
    if event == EVENT_ADD_ON_LOADED then self.callback = callback end
    self.registered[#self.registered + 1] = { name = name, event = event, callback = callback }
end
function EVENT_MANAGER:UnregisterForEvent() end
function ZO_CreateStringId(name, value) end
now = 10000
function GetGameTimeMilliseconds() return now end
function GetTimeStamp() return 123456 end
chat, alerts = {}, {}
CHAT_ROUTER = {}
function CHAT_ROUTER:AddDebugMessage(text) chat[#chat + 1] = text end
function d(text) CHAT_ROUTER:AddDebugMessage(text) end
function ZO_PreHook(object, name, hook)
    local original = assert(object[name])
    object[name] = function(...)
        if hook(...) then return end
        return original(...)
    end
    return original
end
SOUNDS = { NONE = 0 }
CSA_CATEGORY_LARGE_TEXT, CSA_CATEGORY_MAJOR_TEXT, CSA_CATEGORY_SMALL_TEXT = 1, 2, 3
CENTER_SCREEN_ANNOUNCE_TYPE_DISPLAY_ANNOUNCEMENT = 1
CENTER_SCREEN_ANNOUNCE = {}
function CENTER_SCREEN_ANNOUNCE:CreateMessageParams(category)
    local params = { category = category }
    function params:SetText(text) self.text = text end
    function params:GetMainText() return self.text end
    function params:GetCategory() return self.category end
    function params:SetCSAType(value) self.csaType = value end
    function params:MarkSuppressIconFrame() self.suppressedIcon = true end
    return params
end
function CENTER_SCREEN_ANNOUNCE:DisplayMessage(params) alerts[#alerts + 1] = params end

-- Just enough of the world for the library's own test of world markers. WorldMarkerTests.lua tests them in detail.
local worldControl = setmetatable({}, { __index = function() return function() return 0, 0, 0 end end })
WINDOW_MANAGER = {
    CreateControl = function() return worldControl end,
    CreateTopLevelWindow = function() return worldControl end,
}
function EVENT_MANAGER:RegisterForUpdate() end
function EVENT_MANAGER:UnregisterForUpdate() end
ZO_HUDFadeSceneFragment = { New = function() return {} end }
local worldScene = { AddFragment = function() end, RemoveFragment = function() end }
HUD_SCENE, HUD_UI_SCENE, HOUSING_EDITOR_HUD_SCENE, HOUSING_EDITOR_HUD_UI_SCENE = worldScene, worldScene, worldScene, worldScene
function GetUnitRawWorldPosition() return 1, 1000, 1000, 1000 end
function WorldPositionToGuiRender3DPosition(x, y, z) return x / 100, y / 100, z / 100 end
function Set3DRenderSpaceToCurrentCamera() end
function GetCameraForward() return 0, 0, 1 end
zo_sqrt, zo_atan2, zo_round = math.sqrt, math.atan2, function(value) return math.floor(value + 0.5) end
function zo_distance3D() return 0 end
function ZO_ShallowTableCopy(source)
    local copy = {}
    for key, value in pairs(source) do copy[key] = value end
    return copy
end

function GetLibraryTests()
    local lib = LibTimsUtilities
    local text = lib.Text
    local tests = {}
    local function Add(name, run) tests[#tests + 1] = { name = name, run = run } end

    Add("initialization validates diagnostics and preserves unrelated fields", function()
        assert(lib.Diagnostics == nil and #chat == 0)
        LibTimsUtilities_Diagnostics = { unrelated = 42, releaseSuite = { testReports = 42, other = true } }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.unrelated == 42 and lib.Diagnostics.releaseSuite.other)
        assert(#chat == 1 and chat[1]:find("malformed", 1, true))
        assert(lib.Diagnostics.releaseSuite.testReports == 42)
        LibTimsUtilities_Diagnostics = { unrelated = 43, releaseSuite = "invalid" }
        local ok = pcall(EVENT_MANAGER.callback, EVENT_ADD_ON_LOADED, lib.Name)
        assert(not ok and LibTimsUtilities_Diagnostics.releaseSuite == "invalid")
        LibTimsUtilities_Diagnostics = "invalid"
        ok = pcall(EVENT_MANAGER.callback, EVENT_ADD_ON_LOADED, lib.Name)
        assert(not ok and LibTimsUtilities_Diagnostics == "invalid")
        LibTimsUtilities_Diagnostics = { releaseSuite = { testReports = "123 | ... | 0/0 tests passed" } }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.releaseSuite.testReports == "123 | ... | 0/0 tests passed")
        LibTimsUtilities_Diagnostics = { releaseSuite = { testReports = "123 | 0.1.0 | 1/2 tests passed" } }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.releaseSuite.testReports == "123 | 0.1.0 | 1/2 tests passed")
        LibTimsUtilities_Diagnostics = {
            releaseSuite = {
                testReports = "123 | 0.1.0 | IN PROGRESS",
                testReportsReviewId = "review-start",
                testReportsApiVersion = 101051,
            },
        }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.releaseSuite.testReports == "123 | 0.1.0 | IN PROGRESS")
        LibTimsUtilities_Diagnostics = {
            releaseSuite = {
                testReports = "123 | 0.1.0 | 1/2 tests passed | COMPLETE",
                testReportsReviewId = "review-complete",
                testReportsApiVersion = 101051,
            },
        }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.releaseSuite.testReports:match("| COMPLETE$"))
        LibTimsUtilities_Diagnostics = {
            releaseSuite = {
                testReports = "123 | 0.1.0 | IN PROGRESS",
                testReportsApiVersion = 101051,
            },
        }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.releaseSuite.testReports == "123 | 0.1.0 | IN PROGRESS")
        assert(chat[#chat]:find("metadata is malformed", 1, true))
        LibTimsUtilities_Diagnostics = {
            releaseSuite = { testReportsApiVersion = "malformed" },
        }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.releaseSuite.testReportsApiVersion == "malformed")
        assert(chat[#chat]:find("testReportsApiVersion", 1, true))
        local malformed = { state = "unexpected" }
        LibTimsUtilities_Diagnostics = {
            releaseSuite = { testReports = "123 | 0.1.0 | 1/2 tests passed", other = true },
            unitTestResults = malformed, unrelated = 41,
        }
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.unitTestResults == malformed and lib.Diagnostics.unrelated == 41)
        assert(lib.Diagnostics.releaseSuite.other and chat[#chat]:find("unitTestResults", 1, true))
        local valid = {
            timestamp = 123, libraryVersion = "0.1.0", state = "complete", outcome = "fail",
            tests = { { name = "first", status = "pass" }, { name = "second", status = "fail", detail = "failed" } },
        }
        LibTimsUtilities_Diagnostics.unitTestResults = valid
        local before = #chat
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.unitTestResults == valid and #chat == before)
        valid.timestamp = 124
        EVENT_MANAGER.callback(EVENT_ADD_ON_LOADED, lib.Name)
        assert(lib.Diagnostics.unitTestResults == valid and chat[#chat]:find("malformed", 1, true))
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

    Add("rate limit diagnostics belong to the sending registration and exclude synthetic capture", function()
        local a = lib.RegisterAddon("Counter A", function() return false end)
        local b = lib.RegisterAddon("Counter B", function() return false end)
        assert(not pcall(lib.GetRateLimitHitCount, {}))
        now = now + 100000
        for index = 1, 5 do
            lib.UserMessage(a, "counter " .. index, "alert")
            now = now + 1
        end
        assert(lib.GetRateLimitHitCount(a) == 0 and lib.GetRateLimitHitCount(b) == 0)
        lib.UserMessage(b, "limited", "alert")
        assert(lib.GetRateLimitHitCount(a) == 0 and lib.GetRateLimitHitCount(b) == 1)
        now = now + 1
        lib.UserMessage(a, "limited", "alert")
        assert(lib.GetRateLimitHitCount(a) == 0 and lib.GetRateLimitHitCount(b) == 1)
        lib.UserMessage(a, "limited again", "alert")
        assert(lib.GetRateLimitHitCount(a) == 1 and lib.GetRateLimitHitCount(b) == 1)
        local syntheticClock = 100000
        lib.BeginMessageCapture(function() return syntheticClock end)
        for index = 1, 7 do
            lib.UserMessage(b, "synthetic " .. index, "alert")
            syntheticClock = syntheticClock + 1
        end
        lib.EndMessageCapture()
        assert(lib.GetRateLimitHitCount(a) == 1 and lib.GetRateLimitHitCount(b) == 1)
        now = now + 3001
        lib.UserMessage(b, "after reset", "alert")
        assert(lib.GetRateLimitHitCount(b) == 1)
    end)

    Add("formatting and geometry preserve outputs and required inputs", function()
        assert(lib.FormatTime(0) == "0s" and lib.FormatTime(60) == "1m" and lib.FormatTime(61) == "1m 1s")
        assert(lib.FormatBigNumber(nil) == "0" and lib.FormatBigNumber(false) == "0")
        assert(lib.FormatBigNumber(1000000) == "1m")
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

    Add("direct release suite keeps detailed diagnostics without writing review progress", function()
        local previousReport = lib.Diagnostics.releaseSuite.testReports
        lib.RunReleaseUnitTests()
        assert(lib.Diagnostics.unrelated == 42 and lib.Diagnostics.releaseSuite.other)
        assert(lib.Diagnostics.releaseSuite.testReports == previousReport)
        local details = lib.Diagnostics.unitTestResults
        assert(details.timestamp == 123456 and details.libraryVersion == lib.Version)
        assert(details.state == "complete" and details.outcome == "pass" and #details.tests == 6)
        for _, result in ipairs(details.tests) do
            assert(result.name ~= "" and result.status == "pass" and result.detail == nil)
        end
    end)

    Add("direct release suite replaces detailed diagnostics and reports individual failures", function()
        local previous = lib.Diagnostics.unitTestResults
        local summary = "987 | " .. lib.Version .. " | 1/2 tests passed"
        lib.Diagnostics.releaseSuite.testReports = summary
        local original = text.FormatTime
        text.FormatTime = function() return "unexpected" end
        local ok, failure = pcall(lib.RunReleaseUnitTests)
        text.FormatTime = original
        assert(ok, tostring(failure))
        local details = lib.Diagnostics.unitTestResults
        assert(details ~= previous and details.state == "complete" and details.outcome == "fail")
        assert(lib.Diagnostics.releaseSuite.testReports == summary)
        assert(#details.tests == 6 and details.tests[4].name == "formatting and geometry")
        assert(details.tests[4].status == "fail")
        assert(details.tests[4].detail:find("expected 1m 1s, got unexpected", 1, true))
        assert(details.tests[5].status == "pass")
    end)

    Add("contract unit suite replaces failed execution and notifies the runner", function()
        local summary, oldChat = lib.Diagnostics.releaseSuite.testReports, d
        local advanced
        lib.reviewtests.SetRemote({ advanceTestEntry = function(stepId) advanced = stepId end })
        local originalFormat = text.FormatTime
        text.FormatTime = function() return "unexpected" end
        d = function() error("synthetic chat failure") end
        local ok, result = pcall(lib.reviewtests.TriggerUnitTests, "review-error")
        text.FormatTime = originalFormat
        d = oldChat
        assert(ok and result.reviewId == "review-error" and result.passed == 0 and result.total == 6)
        assert(result.failures[1]:find("synthetic chat failure", 1, true))
        assert(lib.Diagnostics.releaseSuite.unitSuite == result and advanced == "unitTests")
        assert(lib.Diagnostics.releaseSuite.testReports == summary)
    end)

    Add("contract data and review progress use the declared SavedVariables shape", function()
        local suite = lib.Diagnostics.releaseSuite
        local entries = suite.testEntries
        assert(type(entries.guidedTestLists) == "table" and #entries.guidedTestLists == 1)
        assert(entries.guidedTestLists[1].id == "messaging")
        assert(#entries.guidedTestLists[1].guidedTests == 2)
        assert(entries.guidedTestLists[1].guidedTests[1].stepNumber == 1)
        assert(entries.guidedTestLists[1].guidedTests[1].actions[1] == "run")
        local pickerStep = entries.guidedTestLists[1].guidedTests[2]
        assert(pickerStep.stepNumber == 2 and pickerStep.triggerId == "picker")
        assert(pickerStep.actions[1] == "pass" and pickerStep.actions[2] == "fail")
        assert(type(entries.uiTriggers) == "table" and entries.uiTriggers[1].id == "picker")
        local previous = suite.testReports
        local previousReviewId, previousApiVersion = suite.testReportsReviewId, suite.testReportsApiVersion
        assert(not pcall(lib.reviewtests.beginReviewProgress, "", 101051))
        assert(not pcall(lib.reviewtests.beginReviewProgress, "review", 0))
        assert(not pcall(lib.reviewtests.writeReviewProgress, "", 101051, 1, 2))
        assert(not pcall(lib.reviewtests.writeReviewProgress, "review", 0, 1, 2))
        assert(not pcall(lib.reviewtests.writeReviewProgress, "review", 101051, 3, 2))
        lib.reviewtests.beginReviewProgress("review-progress", 101051)
        assert(suite.testReports == "123456 | " .. lib.Version .. " | IN PROGRESS")
        assert(suite.testReportsReviewId == "review-progress")
        assert(suite.testReportsApiVersion == 101051)
        lib.reviewtests.writeReviewProgress("review-progress", 101051, 1, 2)
        assert(suite.testReports == "123456 | " .. lib.Version .. " | 1/2 tests passed | COMPLETE")
        assert(suite.testReportsReviewId == "review-progress")
        assert(suite.testReportsApiVersion == 101051)
        suite.testReports, suite.testReportsReviewId, suite.testReportsApiVersion =
            previous, previousReviewId, previousApiVersion
    end)

    Add("guided cursors advance with outcomes and malformed data is preserved", function()
        local suite = lib.Diagnostics.releaseSuite
        local previous = suite.guidedTestLists
        local oldPickerOpen = lib.IconPicker.Open
        local initial = {
            reviewId = "cursor-review", passed = 1, total = 2,
            failures = {}, nextStepNumber = 2,
        }
        suite.guidedTestLists = { messaging = initial }
        lib.IconPicker.Open = function() end
        lib.reviewtests.SetRemote({ advanceTestEntry = function() end })
        lib.reviewtests.TriggerTestStep("cursor-review", "messaging.2")
        assert(lib.reviewtests.onFail("cursor-review", "messaging.2", "failure"))
        local failed = suite.guidedTestLists.messaging
        assert(failed ~= initial and failed.nextStepNumber == 3)
        assert(failed.passed == 1 and failed.failures[1] == "failure")
        assert(not pcall(lib.reviewtests.TriggerTestStep, "cursor-review", "messaging.2"))
        assert(suite.guidedTestLists.messaging == failed)

        local malformed = {
            reviewId = "cursor-review", passed = 0, total = 2,
            failures = {}, nextStepNumber = 4,
        }
        suite.guidedTestLists.messaging = malformed
        assert(not pcall(lib.reviewtests.TriggerTestStep, "cursor-review", "messaging.1"))
        assert(suite.guidedTestLists.messaging == malformed)

        suite.guidedTestLists = "malformed"
        lib.InitializeReviewTestData()
        assert(not pcall(lib.reviewtests.TriggerTestStep, "cursor-review", "messaging.1"))
        assert(suite.guidedTestLists == "malformed")
        suite.guidedTestLists = previous
        lib.InitializeReviewTestData()
        lib.reviewtests.SetRemote({ advanceTestEntry = function() end })
        lib.IconPicker.Open = oldPickerOpen
    end)

    Add("guided provider stores passing results and ignores a replaced remote", function()
        local oldLater, oldChat, oldAlerts, oldNow = zo_callLater, chat, alerts, now
        local oldPickerOpen = lib.IconPicker.Open
        local tasks, advances = {}, {}
        local pickerCalls = 0
        zo_callLater = function(callback, delay)
            tasks[#tasks + 1] = { callback = callback, due = now + delay }
        end
        lib.IconPicker.Open = function() pickerCalls = pickerCalls + 1 end
        local remote = { advanceTestEntry = function(stepId) advances[#advances + 1] = stepId end }
        lib.reviewtests.SetRemote(remote)
        chat, alerts = {}, {}
        local function RunScheduled()
            while #tasks > 0 do
                table.sort(tasks, function(a, b) return a.due < b.due end)
                local task = table.remove(tasks, 1)
                now = math.max(now, task.due)
                task.callback()
            end
        end
        local ok, failure = pcall(function()
            lib.reviewtests.TriggerTestStep("review-guided", "messaging.1")
            RunScheduled()
            local result = lib.Diagnostics.releaseSuite.guidedTestLists.messaging
            assert(result.reviewId == "review-guided" and result.passed == 0,
                table.concat(result.failures, "; "))
            assert(#result.failures == 0, table.concat(result.failures, "; "))
            local accepted, reason = lib.reviewtests.onPass("review-guided", "messaging.1")
            assert(accepted, reason)
            result = lib.Diagnostics.releaseSuite.guidedTestLists.messaging
            assert(result.passed == 1 and result.nextStepNumber == 2 and advances[1] == "messaging.1")

            lib.reviewtests.TriggerTestStep("review-guided", "messaging.2")
            assert(pickerCalls == 1 and result.total == 2 and result.passed == 1)
            accepted, reason = lib.reviewtests.onPass("review-guided", "messaging.2")
            assert(accepted, reason)
            result = lib.Diagnostics.releaseSuite.guidedTestLists.messaging
            assert(result.passed == 2 and result.nextStepNumber == 3 and advances[2] == "messaging.2")

            lib.reviewtests.TriggerTestStep("review-picker-error", "messaging.1")
            RunScheduled()
            accepted, reason = lib.reviewtests.onPass("review-picker-error", "messaging.1")
            assert(accepted, reason)
            lib.IconPicker.Open = function() error("synthetic picker failure") end
            assert(lib.reviewtests.TriggerTestStep("review-picker-error", "messaging.2"))
            local failedResult = lib.Diagnostics.releaseSuite.guidedTestLists.messaging
            assert(failedResult.reviewId == "review-picker-error" and failedResult.passed == 1
                and failedResult.total == 2
                and failedResult.failures[1]:find("UI trigger failed: ", 1, true)
                and failedResult.failures[1]:find("synthetic picker failure", 1, true))
            assert(advances[4] == "messaging.2")

            lib.reviewtests.TriggerTestStep("review-stale", "messaging.1")
            local oldRemote = lib.reviewtests.remote
            local newAdvances = {}
            lib.reviewtests.SetRemote({ advanceTestEntry = function(stepId) newAdvances[#newAdvances + 1] = stepId end })
            lib.CancelObservedTest()
            RunScheduled()
            assert(lib.Diagnostics.releaseSuite.guidedTestLists.messaging.reviewId == "review-stale")
            assert(#newAdvances == 0 and oldRemote == remote)
        end)
        lib.CancelObservedTest()
        lib.IconPicker.Open = oldPickerOpen
        zo_callLater, chat, alerts, now = oldLater, oldChat, oldAlerts, oldNow
        if not ok then error(failure, 0) end
    end)

    Add("paced messaging emits numbered batches and cancels stale callbacks", function()
        local oldLater, oldChat, oldAlerts, oldNow = zo_callLater, chat, alerts, now
        local tasks, completed = {}, nil
        zo_callLater = function(callback, delay)
            tasks[#tasks + 1] = { callback = callback, due = now + delay }
        end
        local function Start()
            tasks, chat, alerts, completed = {}, {}, {}, nil
            lib.RunObservedTest("messaging", function(ok, reason, metadata) completed = { ok, reason, metadata } end)
            assert(not pcall(lib.RunObservedTest, "messaging", function() end))
        end
        local function RunNext(extraDelay)
            table.sort(tasks, function(a, b) return a.due < b.due end)
            local task = table.remove(tasks, 1)
            now = math.max(now, task.due) + (extraDelay or 0)
            task.callback()
        end
        local function RunTasks()
            while #tasks > 0 do RunNext() end
            assert(completed and completed[1] == true)
        end
        local ok, failure = pcall(function()
            local definitions = lib.GetObservedTestDefinitions()
            assert(#definitions == 2 and definitions[1].id == "messaging" and not definitions[1].stopOnFailure)
            assert(definitions[2].id == "picker" and definitions[2].manual)
            assert(definitions[2].instructions:find("picker", 1, true))
            assert(#definitions[1].instructions <= 65 and not definitions[1].instructions:find("\n", 1, true))
            definitions[1].expectedChat[1] = "changed"
            definitions[1].expectedHud[1].text = "changed"
            definitions = lib.GetObservedTestDefinitions()
            local definition = definitions[1]
            assert(definition.expectedChat[1] == "|cFFFFFFLTU Test A: |r1 - Normal chat [LTU-MSG]")
            assert(definition.expectedHud[1].text == "|cFFFFFF2 - Small white [LTU-MSG]|r")
            assert(#definition.expectedChat == 8 and #definition.expectedHud == 11)
            now = now + 100000
            Start()
            local batches, batch, numbered, waits, executed = {}, {}, {}, 0, {}
            local previousLast, firstBatchMessage, lastBatchMessage
            while #tasks > 0 do
                local previousChat, previousHud = #chat, #alerts
                RunNext(#executed == 1 and 5000 or 0)
                executed[#executed + 1] = now
                for position = previousChat + 1, #chat do
                    batch[#batch + 1] = chat[position]
                    firstBatchMessage = firstBatchMessage or now
                    lastBatchMessage = now
                end
                for position = previousHud + 1, #alerts do
                    local text = alerts[position].text
                    if text == "|cFFFFFFWait...|r" or text == "|c00FF00TEST OVER|r" then
                        assert(#batch > 0 and #batch <= 5)
                        if previousLast then assert(firstBatchMessage - previousLast >= 3001) end
                        previousLast = lastBatchMessage
                        batches[#batches + 1] = batch
                        batch, firstBatchMessage, lastBatchMessage = {}, nil, nil
                        if text == "|cFFFFFFWait...|r" then
                            waits = waits + 1
                            assert(not text:find(definition.watchTag, 1, true))
                        else
                            assert(now - previousLast == 1500)
                        end
                    else
                        batch[#batch + 1] = text
                        firstBatchMessage = firstBatchMessage or now
                        lastBatchMessage = now
                    end
                end
            end
            assert(completed and completed[1] and not completed[3].rateLimitHit)
            assert(waits == 3 and #batches == 4)
            for index, expected in ipairs({ 5, 5, 5, 3 }) do assert(#batches[index] == expected) end
            for _, messages in ipairs(batches) do
                for _, text in ipairs(messages) do
                    local plain = text:gsub("|c%x%x%x%x%x%x", ""):gsub("|r", "")
                    local number = tonumber(plain:match("(%d+) %- %S"))
                    assert(number and not numbered[number], "Message needs a distinct number: " .. plain)
                    numbered[number] = true
                end
            end
            for index = 1, 18 do assert(numbered[index], "Missing message " .. index) end
            assert(#chat == #definition.expectedChat)
            for position, message in ipairs(chat) do assert(message == definition.expectedChat[position]) end
            local actualHud = {}
            for _, alert in ipairs(alerts) do
                if alert.text ~= "|cFFFFFFWait...|r" then actualHud[#actualHud + 1] = alert end
            end
            assert(#actualHud == #definition.expectedHud)
            for position, alert in ipairs(actualHud) do
                assert(alert.text == definition.expectedHud[position].text)
                assert(alert.category == definition.expectedHud[position].category)
            end
            for _, pair in ipairs({ {1, 2}, {4, 5}, {7, 8} }) do
                assert(executed[pair[2]] - executed[pair[1]] >= 1500)
            end

            now = now + 100000
            local other = lib.RegisterAddon("Other", function() return false end)
            for index = 1, 5 do
                lib.UserMessage(other, "preload " .. index, nil)
                now = now + 1
            end
            Start()
            RunTasks()
            assert(completed[3].rateLimitHit)
            Start()
            RunTasks()
            assert(not completed[3].rateLimitHit)

            now = now + 100000
            Start()
            RunNext()
            local stale = tasks
            local cancelled
            lib.CancelObservedTest()
            assert(completed[1] == false and completed[2] == "Observed test cancelled")
            tasks, chat, alerts = {}, {}, {}
            lib.RunObservedTest("messaging", function(ok, reason)
                cancelled = not ok and reason
            end)
            for _, task in ipairs(stale) do task.callback() end
            assert(not cancelled and #chat == 0 and #alerts == 0)
            lib.CancelObservedTest()
            assert(cancelled == "Observed test cancelled")

            local calls = 0
            zo_callLater = function(callback, delay)
                calls = calls + 1
                if calls == 2 then error("scheduler failure") end
                tasks[#tasks + 1] = { callback = callback, due = now + delay }
            end
            tasks, completed = {}, nil
            assert(pcall(lib.RunObservedTest, "messaging", function(ok, reason) completed = { ok, reason } end))
            RunNext()
            assert(completed and not completed[1] and completed[2]:find("scheduler failure", 1, true))
            zo_callLater = function(callback, delay)
                tasks[#tasks + 1] = { callback = callback, due = now + delay }
            end
            assert(pcall(lib.RunObservedTest, "messaging", function() end))
        end)
        lib.CancelObservedTest()
        zo_callLater, chat, alerts, now = oldLater, oldChat, oldAlerts, oldNow
        if not ok then error(failure, 0) end
    end)

    return tests
end
