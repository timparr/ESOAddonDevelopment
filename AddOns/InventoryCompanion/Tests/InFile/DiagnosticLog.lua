-- Run-RuleTests.py adds this to the end of Core/DiagnosticLog.lua, so that it reaches that file's locals.
function log.RunAcceptanceTests()
    local oldStore, oldReason, oldInitialized, oldStarted = store, unavailableReason, initialized, started
    local oldPending, oldRevision = pendingEvents, enableRevision
    local oldAccount, oldGlobal, oldChat = this.accountWide, InventoryCompanion_Diagnostics, d
    local results = {}
    local ok, failure = pcall(function()
        store, unavailableReason, initialized, started = PrepareStore(nil), nil, true, true
        pendingEvents, enableRevision = {}, 1
        this.accountWide = { diagnosticLoggingEnabled = true }
        InventoryCompanion_Diagnostics = store
        d = function() end
        local function check(name, run)
            local passed, err = pcall(run)
            results[#results + 1] = (passed and "PASS" or "FAIL") .. " Acceptance evidence: " .. name
                .. (passed and "" or " - " .. tostring(err))
        end
        check("quiet resync never protects or overwrites", function()
            log.Event("trackerResync", "expected")
            assert(store.trackerMismatchEvidence == nil)
            log.Event("trackerMismatch", "first")
            local evidence = store.trackerMismatchEvidence
            assert(evidence and evidence.event.message == "first")
            log.Event("trackerResync", "later")
            log.Event("trackerMismatch", "second")
            assert(store.trackerMismatchEvidence == evidence)
        end)
        check("rolling retention preserves first incident", function()
            log.Clear()
            log.Event("session", "synthetic session")
            log.Sample("trackerScan", { value = 17 })
            log.Sample("trackerRefresh", { value = 23 })
            log.Event("trackerMismatch", "protected")
            local evidence = assert(store.trackerMismatchEvidence)
            for index = 1, maxEvents + 1 do log.Event("other", tostring(index)) end
            for index = 1, maxSamples + 1 do log.Sample("trackerScan", { value = index }) end
            assert(store.events[1].kind ~= "trackerMismatch" and evidence.event.message == "protected")
            assert(evidence.session.message == "synthetic session"
                and evidence.samples.trackerScan[1].value == 17
                and evidence.samples.trackerRefresh[1].value == 23
                and store.trackerMismatchEvidence == evidence)
        end)
        check("clear rearms and disabled logging suppresses", function()
            log.Clear()
            assert(store.trackerMismatchEvidence == nil and #store.events == 0)
            log.SetEnabled(false)
            local eventCount = #store.events
            assert(log.Event("trackerMismatch", "disabled") == false)
            log.Sample("trackerScan", { value = 1 })
            assert(store.trackerMismatchEvidence == nil and #store.events == eventCount
                and store.samples.trackerScan == nil)
            log.SetEnabled(true)
            log.Event("trackerMismatch", "rearmed")
            assert(store.trackerMismatchEvidence.event.message == "rearmed")
        end)
    end)
    store, unavailableReason, initialized, started = oldStore, oldReason, oldInitialized, oldStarted
    pendingEvents, enableRevision = oldPending, oldRevision
    this.accountWide, InventoryCompanion_Diagnostics, d = oldAccount, oldGlobal, oldChat
    if not ok then results[#results + 1] = "FAIL Acceptance evidence: setup - " .. tostring(failure) end
    return results
end
