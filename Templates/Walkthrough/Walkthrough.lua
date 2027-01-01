-- Makes a temporary addon testable in TimsPrivateTestSuite. Copy this file unchanged; README.md beside it says how.
-- addon: the addon's global table, with
--   Name, Version ("1.0.0"; raise it whenever the steps change),
--   Lists = { { id, label, steps = { { text, any fields of your own } } } }
--   RunUnitTests() returning passed, total, failures
--   Optional: Log(...), AfterList(list),
--   BeforeStep(step) may return the text to show in the place of the step's own, such as one that names an item,
--   CheckStep(step) may return why a step that the player passes has failed all the same. It must not raise an error
-- It gives the addon reviewtests, with Initialize() and ShowStepText(text), which changes the text of the step that is open
function TESTWalkthrough_Create(addon)
    local reviewtests = {}
    addon.reviewtests = reviewtests
    local remote, suite
    local listsById, testsById = {}, {}
    local openTestId

    local function Log(...)
        if addon.Log then addon.Log(...) end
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
        if failure == nil and addon.CheckStep then
            failure = addon.CheckStep(step)
            -- The window goes straight on to the next step, so the chat is the only place to say it.
            if failure then d("[" .. addon.Name .. "] Step " .. number .. " of " .. list.label .. " failed: " .. failure) end
        end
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
