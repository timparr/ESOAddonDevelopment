-- Makes a temporary addon testable in TimsPrivateTestSuite. Copy this file unchanged; README.md beside it says how.
-- addon: the addon's global table, with
--   Name, Version ("1.0.0"; raise it whenever the steps change),
--   Lists = { { id, label, steps = { { text, any fields of your own } } } }
--   RunUnitTests() returning passed, total, failures
--   Optional: Log(...), AfterList(list),
--   BeforeStep(step) may return the text to show in the place of the step's own, such as one that names an item,
--   CheckStep(step) may return why a step can't be passed. The window then says so, and the step stays open until it can
--   be passed or the player presses Fail. It must not raise an error
-- It gives the addon reviewtests, with Initialize(), ShowStepText(text), which changes the text of the step that is open, and
-- KeepClearOf(controls), which moves the window when it covers one of them
local PROBLEM_LENGTH = 280 -- What the window has room for, beside the words around it
local EDGE = 20

function TESTWalkthrough_Create(addon)
    local reviewtests = {}
    addon.reviewtests = reviewtests
    local remote, suite
    local listsById, testsById = {}, {}
    local openTestId

    local function Log(...)
        if addon.Log then addon.Log(...) end
    end

    local function Shorten(text)
        return #text > PROBLEM_LENGTH and text:sub(1, PROBLEM_LENGTH) .. "..." or text
    end

    local function BuildEntries()
        local entries = { guidedTestLists = {}, uiTriggers = {} }
        for _, list in ipairs(addon.Lists) do
            listsById[list.id] = list
            local tests = {}
            for number, step in ipairs(list.steps) do
                tests[number] = { stepNumber = number, label = step.text, actions = { "pass", "fail" } }
                testsById[list.id .. "." .. number] = tests[number]
            end
            entries.guidedTestLists[#entries.guidedTestLists + 1] =
                { id = list.id, label = list.label, guidedTests = tests }
        end
        return entries
    end

    local function FindStep(reviewId, guidedTestId)
        assert(suite.testReportsReviewId == reviewId, "This review is no longer the current one")
        local listId, number = guidedTestId:match("^(.+)%.(%d+)$")
        local list = assert(listsById[listId], "Unknown test: " .. tostring(guidedTestId))
        number = tonumber(number)
        return list, number, assert(list.steps[number], "Unknown step: " .. guidedTestId)
    end

    local function Record(reviewId, guidedTestId, failure)
        local list, number, step = FindStep(reviewId, guidedTestId)
        local result = suite.guidedTestLists[list.id]
        if result == nil or result.reviewId ~= reviewId or result.nextStepNumber ~= number then
            return false, "That is not the current step."
        end
        local problem = addon.CheckStep and addon.CheckStep(step)
        if failure == nil and problem then
            Log("PASS REFUSED", guidedTestId, problem)
            reviewtests.ShowStepText("This can't pass yet: " .. Shorten(problem)
                .. "\nPut it right and press Pass again, or press Fail to go on.")
            return true
        end
        if problem then failure = (failure ~= "" and failure .. " | " or "") .. "The addon saw: " .. problem end
        if failure == nil then
            result.passed = result.passed + 1
        else
            result.failures[#result.failures + 1] = guidedTestId .. ": " .. (failure ~= "" and failure or "no note")
        end
        result.nextStepNumber = number + 1
        Log(failure == nil and "STEP PASS" or "STEP FAIL", guidedTestId, step.text, failure or "")
        if number == #list.steps and addon.AfterList then addon.AfterList(list) end
        remote.advanceTestEntry(guidedTestId)
        return true
    end

    function reviewtests.onPass(reviewId, guidedTestId) return Record(reviewId, guidedTestId) end
    function reviewtests.onFail(reviewId, guidedTestId, text) return Record(reviewId, guidedTestId, text) end

    function reviewtests.SetRemote(newRemote) remote = newRemote end

    function reviewtests.beginReviewProgress(reviewId, apiVersion)
        suite.testReportsReviewId = reviewId
        suite.testReportsApiVersion = apiVersion
        suite.testReports = GetTimeStamp() .. " | " .. addon.Version .. " | IN PROGRESS"
        Log("REVIEW START", reviewId)
    end

    function reviewtests.writeReviewProgress(reviewId, _, passed, total)
        assert(suite.testReportsReviewId == reviewId, "This review is no longer the current one")
        suite.testReports = GetTimeStamp() .. " | " .. addon.Version .. " | " .. passed .. "/" .. total
            .. " tests passed | COMPLETE"
        Log("REVIEW END", passed, total)
    end

    function reviewtests.TriggerUnitTests(reviewId)
        if suite.testReportsReviewId ~= reviewId then return end
        local passed, total, failures = addon.RunUnitTests()
        suite.unitSuite = { reviewId = reviewId, passed = passed, total = total, failures = failures }
        Log("AUTOMATIC TESTS", passed, total, table.concat(failures, "; "))
        remote.advanceTestEntry("unitTests")
    end

    function reviewtests.ShowStepText(text)
        testsById[openTestId].label = text
        TimsPrivateTestSuite.RefreshGuidedTests()
        Log("STEP TEXT", openTestId, text)
    end

    function reviewtests.TriggerTestStep(reviewId, guidedTestId)
        local list, _, step = FindStep(reviewId, guidedTestId)
        local result = suite.guidedTestLists[list.id]
        if result == nil or result.reviewId ~= reviewId then
            suite.guidedTestLists[list.id] =
                { reviewId = reviewId, passed = 0, total = #list.steps, failures = {}, nextStepNumber = 1 }
        end
        -- The tester holds the cursor during a step, so that the player couldn't play. Give the game back.
        TimsPrivateTestSuite.SetGuidedMode(true, false)
        openTestId = guidedTestId
        Log("STEP START", guidedTestId, step.text)
        local text = addon.BeforeStep and addon.BeforeStep(step, list)
        if text then reviewtests.ShowStepText(text) end
    end

    -- Above the game's own windows, each part by itself, as the tester gives the note a low tier of its own. GetChild gives
    -- nothing for a child that addons may not have, though GetNumChildren counts it.
    local function RaiseAboveGameWindows(control)
        control:SetDrawTier(DT_HIGH)
        for index = 1, control:GetNumChildren() do
            local child = control:GetChild(index)
            if child then RaiseAboveGameWindows(child) end
        end
    end

    local function CountCovered(controls, left, top, width, height)
        local count = 0
        for _, control in ipairs(controls) do
            local otherLeft, otherTop, otherRight, otherBottom = control:GetScreenRect()
            if not control:IsHidden() and left < otherRight and otherLeft < left + width and top < otherBottom and otherTop < top + height then
                count = count + 1
            end
        end
        return count
    end

    -- Moves the step's window to the corner where it covers the fewest of these controls, if it covers any now. It stays while
    -- the mouse is on it, so that no button moves away from under it.
    function reviewtests.KeepClearOf(controls)
        local window = TimsPrivateTestSuiteMinimized
        if window:IsHidden() or MouseIsOver(window) then return end
        local width, height = window:GetDimensions()
        local fewest = CountCovered(controls, window:GetLeft(), window:GetTop(), width, height)
        if fewest == 0 then return end
        local right, bottom = GuiRoot:GetWidth() - width - EDGE, GuiRoot:GetHeight() - height - EDGE
        local best
        for _, corner in ipairs({ { EDGE, EDGE }, { EDGE, bottom }, { right, EDGE }, { right, bottom } }) do
            local count = CountCovered(controls, corner[1], corner[2], width, height)
            if count < fewest then best, fewest = corner, count end
        end
        if not best then return end
        window:ClearAnchors()
        window:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, best[1], best[2])
    end

    -- The tester's small window has room for one line. Make room for a few sentences.
    local function EnlargeStepWindow()
        local window = TimsPrivateTestSuiteMinimized
        window:SetDimensions(720, 215)
        local instructions = window:GetNamedChild("Instructions")
        instructions:SetDimensions(696, 118)
        instructions:SetFont("ZoFontGame")
        instructions:SetWrapMode(TEXT_WRAP_MODE_WORD)
        local note = window:GetNamedChild("FailureNoteBackdrop")
        note:ClearAnchors()
        note:SetAnchor(TOPLEFT, window, TOPLEFT, 12, 164)
        RaiseAboveGameWindows(window)
    end

    -- Call it from the addon's own EVENT_ADD_ON_LOADED.
    function reviewtests.Initialize()
        local diagnosticsName = addon.Name .. "_Diagnostics"
        local diagnostics = _G[diagnosticsName]
        if type(diagnostics) ~= "table" or diagnostics.version ~= addon.Version then
            diagnostics = { version = addon.Version, releaseSuite = { guidedTestLists = {} } }
            _G[diagnosticsName] = diagnostics
        end
        suite = diagnostics.releaseSuite
        suite.testEntries = BuildEntries()
        remote = { advanceTestEntry = function() end }
        if TimsPrivateTestSuite == nil then return end
        EnlargeStepWindow()
        TimsPrivateTestSuite.SetSelectedTestTarget(addon.Name)
    end
end
