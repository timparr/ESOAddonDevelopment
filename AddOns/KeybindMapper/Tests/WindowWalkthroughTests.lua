-- TESTKeybindWindow, the guided test in the game, against our real window and the Test Project's real guided tests.
EVENT_LUA_ERROR, DT_HIGH, TEXT_WRAP_MODE_WORD = "lua error", 2, 0
function GetTimeString() return "12:00:00" end
local function Part()
    return setmetatable({ parts = {} }, { __index = function(part, name)
        if name == "GetNamedChild" then return function(_, child) part.parts[child] = part.parts[child] or Part(); return part.parts[child] end end
        if name == "SetText" then return function(_, text) part.text = text end end
        if name == "GetText" then return function() return part.text or "" end end
        if name == "SetHandler" then return function(_, _, run) part.run = run end end
        if name == "GetNumChildren" then return function() return 0 end end
        if name == "IsControlHidden" then return function() return true end end
        return function() end
    end })
end
local cursor, toggle
local function Start(isVotansOn)
    AddExampleActions()
    VOTANS_KEYBINDER, Game.forbidWrites = isVotansOn and { account = { Keybindings = {} } } or nil, true
    Game.Reload()
    TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized, TESTKeybindWindow_Diagnostics, TESTKeybindWindow_Log = Part(), Part(), nil, nil
    TimsPrivateTestSuite = { SetGuidedMode = function(_, on) cursor = on end, SetSelectedTestTarget = function(name) Equal(name, "TESTKeybindWindow") end }
    assert(loadstring(ReadTestProjectFile("GuidedTests.lua"), "@GuidedTests.lua"))()
    for file in ReadTestFile("TESTKeybindWindow/TESTKeybindWindow.txt"):gmatch("[^\r\n]+%.lua") do
        assert(loadstring(ReadTestFile("TESTKeybindWindow/" .. file), "@" .. file))()
    end
    Game.Fire(EVENT_ADD_ON_LOADED, "TESTKeybindWindow")
    -- The game tells a control when it comes and goes.
    toggle = toggle or SCENE_MANAGER.Toggle
    function SCENE_MANAGER:Toggle(name)
        toggle(self, name)
        local handler = KeybindMapper_Window.handlers[self.current == name and "OnEffectivelyShown" or "OnEffectivelyHidden"]
        if handler then handler() end
    end
    local addon, suite = TESTKeybindWindow, TESTKeybindWindow_Diagnostics.releaseSuite
    TimsPrivateTestSuite.reviewId = "r1"
    TimsPrivateTestSuite.GetActiveTestContext = function() return { provider = addon.reviewtests, suite = suite, entries = suite.testEntries, report = { reviewId = "r1", state = "in-progress" } } end
    addon.reviewtests.SetRemote({ advanceTestEntry = function(id)
        local list = id:match("^(.+)%.%d+$")
        if list then TimsPrivateTestSuite.GetGuidedTestState(list).advance("r1", id) end
    end })
    addon.reviewtests.beginReviewProgress("r1", 1)
    TimsPrivateTestSuite.InitializeGuidedTests()
    TimsPrivateTestSuite.SetReviewRoundActive(true)
    assert(TimsPrivateTestSuite.ValidateGuidedTestEntries(suite.testEntries))
    return addon, suite
end
local function Text() return TimsPrivateTestSuiteMinimized:GetNamedChild("Instructions"):GetText() end
local function Press(button) TimsPrivateTestSuiteMinimized:GetNamedChild(button).run(); Game.Advance(500) end
local function Saved() return KeybindMapper_SavedVariables.Default["@Example"]["$AccountWide"] end
local function Key(key) KeybindMapper.Window.OnKeyDown(key) end
local function Refused(words)
    Press("Pass")
    if not (Text():find("can't pass yet", 1, true) and Text():find(words, 1, true)) then error("It passed, or said something else: " .. Text(), 2) end
end

Test("every step of the guided test passes when it is done, and not before", function()
    local addon, suite = Start(true)
    TimsPrivateTestSuite.SetGuidedMode = function(_, on) cursor = on end
    for _, step in ipairs(addon.Lists[1].steps) do if #step.text > 400 then error("Too long: " .. step.text) end end
    TimsPrivateTestSuite.StartGuidedTestList("window"); Equal(KeybindMapper.Window.IsShowing(), false); Game.Advance(500)
    Equal(KeybindMapper.Window.IsShowing(), true, "opened by itself")
    KeybindMapper.Window.Toggle(); Refused("/kbmap"); SLASH_COMMANDS["/kbmap"](); Press("Pass")
    Refused("noticed W"); Key(KEY_W); Press("Pass")
    Refused("noticed Shift"); Game.heldKeys.S = true; KeybindMapper.Window.OnUpdate(); Game.heldKeys.S = nil; KeybindMapper.Window.OnUpdate(); Press("Pass")
    Refused("the word map"); KeybindMapper_Search:TakeFocus(); Key(KEY_W); KeybindMapper_Search:SetText("Map"); KeybindMapper_Search:LoseFocus(); Press("Pass")
    Refused("still open"); cursor = false; Key(KEY_ESCAPE); Equal(cursor, true, "the cursor for Pass"); Press("Pass")
    Equal(KeybindMapper.Window.IsShowing(), false); Refused("Keybindings screen")
    KEYBINDINGS_FRAGMENT:Show(true); Refused("opened from there"); Game.Click("Open Keybind Mapper", ZO_Keybindings); Press("Pass")
    local result = suite.guidedTestLists.window
    Equal(result.passed, 6); Equal(#result.failures, 0); Equal(Game.writes, 0)
    Equal(TESTKeybindWindow_Log.lines[#TESTKeybindWindow_Log.lines]:find("KEYS CHANGED | $") ~= nil, true, "no key has changed")
end)

Test("the move from Votan's does nothing during the guided test", function()
    Start(true)
    VOTANS_KEYBINDER.account.Keybindings.MOVE_FORWARD = { { keyCode = KEY_K, mod1 = 0, mod2 = 0, mod3 = 0, mod4 = 0 } }
    local function Move()
        KeybindMapper.Window.Refresh(); Game.Click("Move over from Votan's"); Equal(next(Saved().shared), nil)
        Equal(Saved().movedAt, nil); Equal(Saved().started, nil); Equal(KeybindMapper.Editor.GetSummary(), nil); Equal(Game.writes, 0)
    end
    KeybindMapper.Window.Toggle(); Move(); KeybindMapper.Window.Toggle()
    TimsPrivateTestSuite.StartGuidedTestList("window"); Game.Advance(500); Move()
    Equal(Text():find("switched off in this test", 1, true) ~= nil, true); Press("Pass"); Equal(TESTKeybindWindow_Diagnostics.releaseSuite.guidedTestLists.window.passed, 1)
    Game.Reload(); KeybindMapper.Window.Toggle(); Game.Click("Move over from Votan's"); Equal(Saved().movedAt ~= nil, true, "without the test it moves")
end)

Test("a failed step keeps the note, and an error of ours stops Pass", function()
    local _, suite = Start(true)
    TimsPrivateTestSuite.StartGuidedTestList("window"); Game.Advance(500)
    Game.Fire(EVENT_LUA_ERROR, "user:/AddOns/SomeoneElse/x.lua:1: theirs"); Press("Pass"); Equal(suite.guidedTestLists.window.passed, 1)
    Game.Fire(EVENT_LUA_ERROR, "user:/AddOns/KeybindMapper/x.lua:1: ours"); Key(KEY_W); Refused("ours")
    TimsPrivateTestSuiteMinimized:GetNamedChild("FailureNote"):SetText("red box"); Press("Fail")
    Equal(suite.guidedTestLists.window.failures[1]:find("red box", 1, true) ~= nil, true); Equal(suite.guidedTestLists.window.nextStepNumber, 3)
end)

Test("the guided test's automatic part sees Votan's off, and an assistant without a job", function()
    local addon = Start(false)
    local _, total, failures = addon.RunUnitTests()
    Equal(total, 4); Equal(failures[1]:find("Votan's", 1, true) ~= nil, true); Equal(failures[2]:find("102", 1, true) ~= nil, true)
    Equal(ReadTestFile("TESTKeybindWindow/Walkthrough.lua"), ReadTestFile("../../../Templates/Walkthrough/Walkthrough.lua"), "a copy of the template")
end)
