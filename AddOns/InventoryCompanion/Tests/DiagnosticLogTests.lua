local function LoadLog(saved, enabled, source)
    local messages = {}
    local addon = { Name = "InventoryCompanion_DEV", Version = "1.10.1",
        accountWide = { diagnosticLoggingEnabled = enabled == true } }
    local clock = 100
    local environment = setmetatable({
        InventoryCompanion = addon, InventoryCompanion_Diagnostics = saved,
        GetTimeStamp = function() clock = clock + 1; return clock end,
        GetGameTimeMilliseconds = function() return clock * 10 end,
        GetAPIVersion = function() return 101049 end,
        IsESOPlusSubscriber = function() return true end,
        GetUnitName = function() return "Test character" end,
        GetCurrentCharacterId = function() return "123" end,
        d = function(message) messages[#messages + 1] = message end,
    }, { __index = _G })
    local chunk = assert(loadstring(source or DiagnosticLogSource))
    setfenv(chunk, environment)()
    return addon.DiagnosticLog, environment, messages, addon
end

local function AssertFails(callback, expected)
    local ok, failure = pcall(callback)
    assert(not ok and tostring(failure):find(expected, 1, true),
        "Expected failure containing " .. expected .. ", got " .. tostring(failure))
end

local function Event()
    return { timestamp = 1, gameTimeMs = 2, kind = "test", message = "kept" }
end

local function Sample()
    return { timestamp = 1, elapsedMs = 2 }
end

local function LoadFinalizer(addon, messages, alerts)
    local first = assert(TestReportSource:find("local function FinishTestReport(", 1, true))
    local last = assert(TestReportSource:find("local function RunTests(", first, true))
    local environment = setmetatable({
        InventoryCompanion = addon,
        d = function(message) messages[#messages + 1] = message end,
    }, { __index = _G })
    addon.Utils = OldUtils() -- For the addon as it was before the move onto LibTimsUtilities.
    LibTimsUtilities.Messages.ShowAlertSmall = function(message) alerts[#alerts + 1] = message end
    local chunk = assert(loadstring("local this = InventoryCompanion\n"
        .. TestReportSource:sub(first, last - 1) .. "\nreturn FinishTestReport"))
    setfenv(chunk, environment)
    return chunk()
end

function GetDiagnosticLogTests()
    return {
        { name = "Acceptance evidence checks restore logger on success and injected failure", run = function()
            local log, environment, messages, addon = LoadLog(nil, true)
            local uninitialized = log.RunAcceptanceTests()
            assert(#uninitialized >= 3)
            for _, line in ipairs(uninitialized) do assert(line:find("^PASS Acceptance evidence:"), line) end
            assert(not pcall(log.GetStore), "Uninitialized logger must remain uninitialized")
            log.Initialize()
            log.Start()
            log.Event("trackerMismatch", "live evidence")
            local saved, account, chat = log.GetStore(), addon.accountWide, environment.d
            local global, revision, count = environment.InventoryCompanion_Diagnostics, log.GetEnableRevision(), #messages
            local function verify()
                assert(log.GetStore() == saved and environment.InventoryCompanion_Diagnostics == global)
                assert(addon.accountWide == account and account.diagnosticLoggingEnabled)
                assert(log.GetEnableRevision() == revision and environment.d == chat and #messages == count)
                assert(saved.trackerMismatchEvidence.event.message == "live evidence")
            end
            local lines = log.RunAcceptanceTests()
            assert(#lines >= 3)
            for _, line in ipairs(lines) do assert(line:find("^PASS Acceptance evidence:"), line) end
            verify()
            local timestamp = environment.GetTimeStamp
            environment.GetTimeStamp = function() error("injected evidence failure") end
            lines = log.RunAcceptanceTests()
            environment.GetTimeStamp = timestamp
            local failed = false
            for _, line in ipairs(lines) do
                if line:find("^FAIL Acceptance evidence:") and line:find("injected evidence failure", 1, true) then
                    failed = true
                end
            end
            assert(failed, "Injected logger failure must be reported")
            verify()
            log.SetEnabled(false)
            local disabledRevision, disabledCount = log.GetEnableRevision(), #saved.events
            lines = log.RunAcceptanceTests()
            for _, line in ipairs(lines) do assert(line:find("^PASS Acceptance evidence:"), line) end
            assert(log.GetStore() == saved and addon.accountWide == account
                and account.diagnosticLoggingEnabled == false and log.GetEnableRevision() == disabledRevision
                and #saved.events == disabledCount and environment.d == chat and #messages == count)
        end },
        { name = "Explicit error events persist complete chunked details with logging off", run = function()
            local log, environment, _, addon = LoadLog(nil, false)
            log.Initialize()
            log.Start()
            local input = { string.rep("x", 1899) .. string.rep("\195\169", 2000), "" }
            for index = 1, 110 do input[#input + 1] = "trace " .. index end
            assert(log.Event("acFailure", "Requested error", input, true))
            assert(not log.Event("background", "Still disabled"))
            local saved = environment.InventoryCompanion_Diagnostics
            assert(#saved.events == 1 and addon.accountWide.diagnosticLoggingEnabled == false
                and #saved.testReports == 0)
            local details = saved.events[1].details
            assert(table.concat(details, "") == table.concat(input, "")
                and details[#details - 110] == "" and details[#details] == "trace 110")
            for _, line in ipairs(details) do
                assert(#line <= 1900, "Explicit error strings must survive ESO serialization")
            end
            input[1] = "changed"
            local reload = LoadLog(saved, false)
            reload.Initialize()
            assert(reload.IsAvailable() and reload.GetStore().events[1].details[1] ~= "changed")
        end },
        { name = "Explicit error events report unavailable saved diagnostics without modifying them", run = function()
            local saved = { schemaVersion = 999 }
            local log, environment = LoadLog(saved, false)
            log.Initialize()
            log.Start()
            local recorded, reason = log.Event("acFailure", "Requested error", { "trace" }, true)
            assert(recorded == nil and reason:find("Unsupported diagnostic schema", 1, true)
                and environment.InventoryCompanion_Diagnostics == saved and saved.events == nil)
        end },
        { name = "Manifest loads existing settings and persists both saved globals using ESO tokenization", run = function()
            local declaration = assert(DiagnosticManifestSource:match("## SavedVariables: ([^\r\n]+)"))
            local settings = { version = 11, preserved = true }
            local disk = { InventoryCompanion_SavedVariables = settings }
            local loaded = {}
            for name in declaration:gmatch("%S+") do loaded[name] = disk[name] end
            assert(loaded.InventoryCompanion_SavedVariables == settings
                and loaded.InventoryCompanion_SavedVariables_dev == nil,
                "ESO must load the existing settings global, not construct fresh defaults")
            local log, environment = LoadLog(loaded.InventoryCompanion_Diagnostics, false)
            environment.InventoryCompanion_SavedVariables = loaded.InventoryCompanion_SavedVariables
            log.Initialize()
            log.Start()
            log.RecordTestReport({ "report" })
            local written = {}
            for name in declaration:gmatch("%S+") do written[name] = environment[name] end
            assert(written.InventoryCompanion_SavedVariables == settings
                and written.InventoryCompanion_SavedVariables_dev == nil
                and written.InventoryCompanion_Diagnostics.testReports[1].lines[1] == "report",
                "Both settings and diagnostic data must remain owned by this installation's save file")
        end },
        { name = "Oversized test report lines survive ESO serialization without losing text or UTF-8 boundaries", run = function()
            local function Serialize(value)
                if type(value) == "string" and #value > 2000 then return nil end
                if type(value) ~= "table" then return value end
                local copy = {}
                for key, entry in pairs(value) do copy[key] = Serialize(entry) end
                return copy
            end
            local log, environment = LoadLog(nil, false)
            log.Initialize()
            log.Start()
            for _, text in ipairs({
                string.rep("x", 2000), string.rep("x", 2001), string.rep("x", 10000),
                string.rep('"\n\\', 1000), string.rep("\226\130\172", 900),
                string.rep("\240\159\152\128", 600),
            }) do
                local longLine = "FAIL example: " .. text
                local input = { "header", longLine, "", "footer" }
                local report = log.RecordTestReport(input)
                local saved = Serialize(environment.InventoryCompanion_Diagnostics)
                local reload = LoadLog(saved, false)
                reload.Initialize()
                assert(reload.IsAvailable(), "ESO serialization must not leave holes in report history")
                local restored = saved.testReports[#saved.testReports].lines
                assert(restored[1] == "header" and restored[#restored - 1] == ""
                    and restored[#restored] == "footer")
                assert(table.concat(restored, "", 2, #restored - 2) == longLine,
                    "Chunking must retain every byte of the original failure detail")
                assert(input[2] == longLine and #input == 4, "Caller-owned report lines must not change")
                for _, line in ipairs(report.lines) do
                    assert(#line <= 1900, "Report chunks must stay below ESO's 2000-byte string limit")
                    local first = line:byte(1)
                    assert(first == nil or first < 128 or first >= 192,
                        "A stored chunk must not start in the middle of a UTF-8 character")
                end
            end
        end },
        { name = "Diagnostic formats 1 and 2 migrate atomically and retain unrelated evidence", run = function()
            for version = 1, 2 do
                local original = { schemaVersion = version, runs = { { label = "benchmark" } },
                    nextRunId = 2, unrelated = { keep = true } }
                if version == 1 then
                    original.playEvents, original.scanSamples = { Event() }, { Sample() }
                else
                    original.events, original.samples = { Event() }, { trackerScan = { Sample() } }
                end
                local log, environment = LoadLog(original)
                log.Initialize()
                local migrated = environment.InventoryCompanion_Diagnostics
                assert(migrated.schemaVersion == 4 and migrated.events[1].message == "kept")
                assert(migrated.samples.trackerScan[1].elapsedMs == 2)
                assert(migrated.runs[1].label == "benchmark" and migrated.unrelated.keep)
                assert(migrated.nextRunId == 2 and #migrated.testReports == 0)
                assert(original.schemaVersion == version, "Migration must stage without mutating its source")
                local reload, reloaded = LoadLog(migrated)
                reload.Initialize()
                assert(reload.IsAvailable() and reloaded.InventoryCompanion_Diagnostics.schemaVersion == 4)
            end
        end },
        { name = "Malformed diagnostics remain untouched and report recording fails explicitly", run = function()
            local badStores = {
                { schemaVersion = 2, events = { [2] = Event() }, samples = {} },
                { schemaVersion = 3, events = {}, samples = {}, testReports = {
                    { sequence = 2, timestamp = 1, lines = { "kept" } },
                    { sequence = 1, timestamp = 1, lines = { "out of order" } },
                }, nextTestReportSequence = 3 },
                { schemaVersion = 3, events = {}, samples = {}, testReports = {}, nextTestReportSequence = 0 },
                { schemaVersion = 5, untouched = true },
            }
            for _, original in ipairs(badStores) do
                local log, environment, messages = LoadLog(original)
                log.Initialize()
                assert(not log.IsAvailable() and environment.InventoryCompanion_Diagnostics == original)
                log.Start()
                local report, reason = log.RecordTestReport({ "FAIL fixture" })
                assert(report == nil and type(reason) == "string" and #messages == 1)
                assert(messages[1]:find("unchanged", 1, true))
            end
        end },
        { name = "Preserved diagnostic format-1, format-2 and format-3 readers refuse protected format unchanged", run = function()
            local current, currentEnvironment = LoadLog(nil, true)
            current.Initialize()
            current.Start()
            current.RecordTestReport({ "complete report" })
            current.Event("trackerMismatch", "preserved mismatch", { "slot evidence" })
            local saved = currentEnvironment.InventoryCompanion_Diagnostics
            local evidence = saved.trackerMismatchEvidence
            assert(HistoricalDiagnosticSchema3Source:find("local schemaVersion = 3", 1, true),
                "The pinned historical reader must actually use format 3")
            for _, source in ipairs({ HistoricalDiagnosticSchema2Source, HistoricalDiagnosticSchema3Source }) do
                local older, olderEnvironment, messages = LoadLog(saved, true, source)
                older.Initialize()
                assert(not older.IsAvailable() and olderEnvironment.InventoryCompanion_Diagnostics == saved)
                assert(saved.schemaVersion == 4 and saved.testReports[1].lines[1] == "complete report")
                assert(saved.trackerMismatchEvidence == evidence and evidence.event.details[1] == "slot evidence")
                assert(#messages == 1 and messages[1]:find("unchanged", 1, true))
            end
            local first = assert(HistoricalDiagnosticSchema1Source:find(
                "local function ValidateDiagnosticStore(", 1, true))
            local last = assert(HistoricalDiagnosticSchema1Source:find(
                "function this.InitializeFCOItemSaverDiagnostics(", first, true))
            local oldest = assert(loadstring(HistoricalDiagnosticSchema1Source:sub(first, last - 1)
                .. "\nreturn ValidateDiagnosticStore"))()
            AssertFails(function() oldest(saved) end, "Unsupported diagnostic schema")
            assert(saved.schemaVersion == 4 and saved.testReports[1].lines[1] == "complete report")
            assert(saved.trackerMismatchEvidence == evidence and evidence.event.message == "preserved mismatch")
        end },
        { name = "Diagnostic format-3 migration preserves reports, history and unrelated data atomically", run = function()
            local older, environment = LoadLog(nil, true, HistoricalDiagnosticSchema3Source)
            older.Initialize()
            older.Start()
            older.RecordTestReport({ "old report" })
            older.Sample("trackerScan", { elapsedMs = 7 })
            older.Event("trackerMismatch", "historical mismatch")
            local original = environment.InventoryCompanion_Diagnostics
            original.unrelated = { keep = true }
            local current, migratedEnvironment = LoadLog(original, true)
            current.Initialize()
            local migrated = migratedEnvironment.InventoryCompanion_Diagnostics
            assert(current.IsAvailable() and migrated.schemaVersion == 4 and original.schemaVersion == 3)
            assert(migrated.testReports[1].lines[1] == "old report" and migrated.nextTestReportSequence == 2)
            assert(migrated.events[2].message == "historical mismatch"
                and migrated.samples.trackerScan[1].elapsedMs == 7 and migrated.unrelated.keep)
            assert(migrated.trackerMismatchEvidence == nil and original.trackerMismatchEvidence == nil,
                "Migration must arm capture for the next incident rather than pin historical events")
            current.Start()
            current.Event("trackerMismatch", "next incident")
            assert(migrated.trackerMismatchEvidence.event.message == "next incident"
                and original.trackerMismatchEvidence == nil)
        end },
        { name = "Protected tracker evidence survives rollover independently while logging continues", run = function()
            local log, environment, _, addon = LoadLog(nil, true)
            log.Initialize()
            log.Start()
            for index = 1, 60 do
                log.Sample("trackerScan", { value = index, context = { phase = "scan" } })
                log.Sample("trackerRefresh", { value = index, context = { phase = "refresh" } })
            end
            local details = { "first evidence" }
            assert(log.Event("trackerMismatch", "first incident", details))
            local saved = environment.InventoryCompanion_Diagnostics
            local evidence = saved.trackerMismatchEvidence
            assert(evidence.event.details[1] == "first evidence" and evidence.session.kind == "session")
            for _, stream in ipairs({ "trackerScan", "trackerRefresh" }) do
                assert(#evidence.samples[stream] == 50 and evidence.samples[stream][1].value == 11
                    and evidence.samples[stream][50].value == 60)
                saved.samples[stream][60].context.phase = "changed"
                assert(evidence.samples[stream][50].context.phase ~= "changed")
            end
            details[1] = "changed input"
            saved.events[1].message = "changed session"
            saved.events[2].details[1] = "changed rolling event"
            assert(evidence.event.details[1] == "first evidence" and evidence.session.message ~= "changed session")
            for index = 1, 2010 do
                assert(log.Event("tick", tostring(index)))
                log.Sample("trackerScan", { value = index })
                log.Sample("trackerRefresh", { value = index })
            end
            assert(log.Event("trackerMismatch", "second incident"))
            assert(saved.trackerMismatchEvidence == evidence and evidence.event.message == "first incident")
            assert(#saved.events == 1000 and saved.events[#saved.events].message == "second incident"
                and #saved.samples.trackerScan == 2000 and #saved.samples.trackerRefresh == 2000)
            assert(log.IsEnabled() and addon.accountWide.diagnosticLoggingEnabled,
                "Protecting an incident must not stop background logging")
            local reload, reloaded = LoadLog(saved, true)
            reload.Initialize()
            reload.Start()
            reload.Event("trackerMismatch", "after reload")
            local restored = reloaded.InventoryCompanion_Diagnostics.trackerMismatchEvidence
            assert(restored.event.message == "first incident" and restored.event.details[1] == "first evidence"
                and restored.samples.trackerScan[1].value == 11)
        end },
        { name = "Quiet tracker resync stays rolling without arming or replacing protected evidence", run = function()
            local log, environment = LoadLog(nil, true)
            log.Initialize()
            log.Start()
            assert(log.Event("trackerResync", "expected bulk change", { "count differences=1" }))
            local saved = environment.InventoryCompanion_Diagnostics
            assert(saved.trackerMismatchEvidence == nil and saved.events[2].kind == "trackerResync")
            log.Event("trackerMismatch", "unexpected drift", { "genuine evidence" })
            local evidence = saved.trackerMismatchEvidence
            assert(log.Event("trackerResync", "later bulk change", { "count differences=2" }))
            assert(saved.trackerMismatchEvidence == evidence
                and evidence.event.message == "unexpected drift"
                and saved.events[4].kind == "trackerResync" and log.IsEnabled())
        end },
        { name = "Protected tracker evidence follows committed early events and disabled logging", run = function()
            for _, enabled in ipairs({ false, true }) do
                local log, environment = LoadLog(nil, enabled)
                log.Initialize()
                log.Event("trackerMismatch", "first pending")
                log.Event("trackerMismatch", "second pending")
                assert(environment.InventoryCompanion_Diagnostics.trackerMismatchEvidence == nil)
                log.Start()
                local saved = environment.InventoryCompanion_Diagnostics
                if enabled then
                    local evidence = saved.trackerMismatchEvidence
                    assert(evidence.event.message == "first pending" and evidence.session.kind == "session")
                    assert(#evidence.samples.trackerScan == 0 and #evidence.samples.trackerRefresh == 0)
                else
                    assert(not log.Event("trackerMismatch", "still disabled")
                        and saved.trackerMismatchEvidence == nil and #saved.events == 0)
                    log.SetEnabled(true)
                    log.Event("trackerMismatch", "enabled later")
                    assert(saved.trackerMismatchEvidence.event.message == "enabled later"
                        and saved.trackerMismatchEvidence.session == nil)
                end
            end
        end },
        { name = "Clear removes protected tracker evidence and rearms capture without changing settings", run = function()
            local log, environment, _, addon = LoadLog(nil, true)
            log.Initialize()
            log.Start()
            log.RecordTestReport({ "report" })
            log.BeginReleaseSuite()
            log.Event("trackerMismatch", "old incident")
            local saved = environment.InventoryCompanion_Diagnostics
            saved.unrelated = { keep = true }
            log.Clear()
            assert(saved.trackerMismatchEvidence == nil and #saved.events == 0
                and next(saved.samples) == nil and #saved.testReports == 0
                and saved.releaseSuite.testReports == nil)
            assert(saved.schemaVersion == 4 and saved.nextTestReportSequence == 2
                and saved.unrelated.keep and addon.accountWide.diagnosticLoggingEnabled)
            local reload, reloaded = LoadLog(saved, true)
            reload.Initialize()
            reload.Start()
            reload.Event("trackerMismatch", "new incident")
            assert(reloaded.InventoryCompanion_Diagnostics.trackerMismatchEvidence.event.message == "new incident")
        end },
        { name = "Malformed protected tracker evidence is reported without modifying saved data", run = function()
            local function Valid()
                local event = Event()
                event.kind = "trackerMismatch"
                return { event = event, samples = { trackerScan = {}, trackerRefresh = {} } }
            end
            local wrongKind, wrongSession, sparse, oversized = Valid(), Valid(), Valid(), Valid()
            wrongKind.event.kind = "other"
            wrongSession.session = Event()
            sparse.samples.trackerScan[2] = Sample()
            for index = 1, 51 do oversized.samples.trackerRefresh[index] = Sample() end
            for _, evidence in ipairs({ false, {}, wrongKind, wrongSession, sparse, oversized }) do
                local original = { schemaVersion = 4, events = {}, samples = {},
                    testReports = {}, nextTestReportSequence = 1, trackerMismatchEvidence = evidence }
                local log, environment, messages = LoadLog(original, true)
                log.Initialize()
                assert(not log.IsAvailable() and environment.InventoryCompanion_Diagnostics == original
                    and original.trackerMismatchEvidence == evidence and #original.events == 0)
                assert(#messages == 1 and messages[1]:find("unchanged", 1, true))
            end
            local old = { schemaVersion = 3, events = {}, samples = {}, testReports = {},
                nextTestReportSequence = 1, trackerMismatchEvidence = Valid() }
            local log, environment = LoadLog(old)
            log.Initialize()
            assert(not log.IsAvailable() and environment.InventoryCompanion_Diagnostics == old
                and old.schemaVersion == 3)
        end },
        { name = "Early diagnostic failures follow the session marker only when enabled", run = function()
            for _, enabled in ipairs({ false, true }) do
                local log, environment = LoadLog(nil, enabled)
                log.Initialize()
                log.Event("earlyFailure", "preflight problem")
                log.Start()
                local events = environment.InventoryCompanion_Diagnostics.events
                if enabled then
                    assert(#events == 2 and events[1].kind == "session" and events[2].kind == "earlyFailure")
                else
                    assert(#events == 0)
                end
            end
        end },
        { name = "Background logging stays bounded and does not evict complete test reports", run = function()
            local log, environment = LoadLog(nil, true)
            log.Initialize()
            log.Start()
            local lines = {}
            for index = 1, 125 do lines[index] = "line " .. index end
            log.RecordTestReport(lines)
            log.Event("details", "bounded details", lines)
            local details = environment.InventoryCompanion_Diagnostics.events[2].details
            assert(#details == 100 and details[100]:find("omitted", 1, true))
            for index = 1, 2010 do
                log.Event("tick", tostring(index))
                log.Sample("timing", { value = index })
            end
            local saved = environment.InventoryCompanion_Diagnostics
            assert(#saved.events == 1000 and saved.events[1].message == "1011")
            assert(#saved.samples.timing == 2000 and saved.samples.timing[1].value == 11)
            assert(#saved.testReports[1].lines == 125 and saved.testReports[1].lines[125] == "line 125")
        end },
        { name = "Test reports save with logging off and retain exactly the latest ten completions", run = function()
            local log, environment, _, addon = LoadLog(nil, false)
            log.Initialize()
            log.Start()
            local completeSecond = function() return log.RecordTestReport({ "second invocation finished first" }) end
            local completeFirst = function() return log.RecordTestReport({ "first invocation finished second" }) end
            local second, first = completeSecond(), completeFirst()
            assert(second.sequence == 1 and first.sequence == 2 and first.timestamp > second.timestamp)
            for index = 3, 11 do log.RecordTestReport({ "completion " .. index }) end
            local saved = environment.InventoryCompanion_Diagnostics
            assert(#saved.testReports == 10 and saved.testReports[1].sequence == 2)
            assert(saved.testReports[10].sequence == 11 and saved.nextTestReportSequence == 12)
            assert(not addon.accountWide.diagnosticLoggingEnabled and #saved.events == 0)
            local reload, reloaded = LoadLog(saved, false)
            reload.Initialize()
            reload.Start()
            assert(reloaded.InventoryCompanion_Diagnostics.testReports[1].lines[1]
                == "first invocation finished second")
            local nextReport = reload.RecordTestReport({ "after reload" })
            assert(nextReport.sequence == 12 and #reloaded.InventoryCompanion_Diagnostics.testReports == 10)
        end },
        { name = "Report ownership and Clear preserve unrelated diagnostic data", run = function()
            local log, environment = LoadLog(nil, false)
            log.Initialize()
            log.Start()
            local input = { "original" }
            log.RecordTestReport(input)
            input[1] = "changed"
            local saved = environment.InventoryCompanion_Diagnostics
            assert(saved.testReports[1].lines[1] == "original")
            saved.runs, saved.nextRunId = { "benchmark" }, 2
            log.Clear()
            assert(#saved.testReports == 0 and #saved.events == 0 and next(saved.samples) == nil)
            assert(saved.runs[1] == "benchmark" and saved.nextRunId == 2)
            assert(log.RecordTestReport({ "next" }).sequence == 2)
        end },
        { name = "Logging revisions expose off-on transitions without coupling to AC", run = function()
            local log = LoadLog(nil, true)
            log.Initialize()
            log.Start()
            local first = log.GetEnableRevision()
            log.SetEnabled(false)
            log.SetEnabled(true)
            assert(log.GetEnableRevision() == first + 2)
            log.SetEnabled(true)
            assert(log.GetEnableRevision() == first + 2)
        end },
        { name = "Malformed report inputs fail at the API boundary without partial history writes", run = function()
            local log, environment = LoadLog(nil)
            log.Initialize()
            log.Start()
            AssertFails(function() log.RecordTestReport({ [2] = "sparse" }) end, "dense")
            AssertFails(function() log.RecordTestReport({ "text", {} }) end, "text")
            assert(#environment.InventoryCompanion_Diagnostics.testReports == 0)
            assert(environment.InventoryCompanion_Diagnostics.nextTestReportSequence == 1)
        end },
        { name = "Copy and verbose finalization saves full failures instead of raising report errors", run = function()
            local log, environment, messages, addon = LoadLog(nil, false)
            log.Initialize()
            log.Start()
            local alerts = {}
            local finish = LoadFinalizer(addon, messages, alerts)
            local lines = { "[InventoryCompanion tests] 0/1 passed.", "[InventoryCompanion tests] FAIL example" }
            log.BeginReleaseSuite()
            finish(lines, { copy = true }, 0, 1)
            assert(#environment.InventoryCompanion_Diagnostics.testReports == 1)
            assert(#messages == 1 and messages[1] == "[InventoryCompanion tests] Tests complete: 0/1 passed.")
            assert(#alerts == 1 and alerts[1] == "Tests complete: 0/1 passed.")
            assert(environment.InventoryCompanion_Diagnostics.testReports[1].lines[2] == lines[2])
            log.BeginReleaseSuite()
            finish(lines, { verbose = true, copy = true }, 0, 1)
            assert(#environment.InventoryCompanion_Diagnostics.testReports == 2)
            assert(messages[2] == lines[1] and messages[3] == lines[2])
            assert(messages[4]:find("memory", 1, true) and messages[4]:find("/reloadui", 1, true))
            assert(#alerts == 2 and alerts[2] == alerts[1])
            assert(not addon.accountWide.diagnosticLoggingEnabled)
        end },
        { name = "Quiet finalization shows one chat and HUD summary while saving discovery and transfer details", run = function()
            local log, environment, messages, addon = LoadLog(nil, false)
            log.Initialize()
            log.Start()
            local alerts = {}
            local finish = LoadFinalizer(addon, messages, alerts)
            local lines = { "[InventoryCompanion tests] 2/2 passed; detailed timings",
                "[InventoryCompanion tests] INFO dependency discovery",
                "[InventoryCompanion tests] PASS example",
                "[InventoryCompanion tests] WARN optional dependency absent",
                "[InventoryCompanion] Quick Transfers: context=none" }
            log.BeginReleaseSuite()
            finish(lines, {}, 2, 2)
            assert(#messages == 1 and messages[1] == "[InventoryCompanion tests] Tests complete: 2/2 passed.")
            assert(#alerts == 1 and alerts[1] == "Tests complete: 2/2 passed.")
            local saved = environment.InventoryCompanion_Diagnostics.testReports[1].lines
            assert(#saved == #lines)
            for index, line in ipairs(lines) do assert(saved[index] == line) end
        end },
        { name = "Release-suite result uses the agreed line format and replaces in-progress on completion", run = function()
            local log, environment = LoadLog(nil, false)
            log.Initialize()
            log.Start()
            local saved = environment.InventoryCompanion_Diagnostics
            assert(log.BeginReleaseSuite() == "101 | 1.10.1 | IN PROGRESS")
            assert(saved.releaseSuite.testReports == "101 | 1.10.1 | IN PROGRESS")
            assert(log.CompleteReleaseSuite(3, 3) == "102 | 1.10.1 | 3/3 tests passed")
            assert(saved.releaseSuite.testReports == "102 | 1.10.1 | 3/3 tests passed")
            log.BeginReleaseSuite()
            assert(saved.releaseSuite.testReports == "103 | 1.10.1 | IN PROGRESS",
                "A new run must replace the previous passing result immediately")
            assert(log.CompleteReleaseSuite(1, 2) == "104 | 1.10.1 | 1/2 tests passed",
                "Failed tests must be reflected in the pass rate")
            assert(saved.releaseSuite.testReports == "104 | 1.10.1 | 1/2 tests passed")
        end },
        { name = "Malformed release-suite data resets only its saved field and reports the repair", run = function()
            local malformed = {
                false,
                "stale passing text",
                { testReports = {} },
                { testReports = "10 | 1.10.1 | 4/2 tests passed", retained = true },
            }
            for _, releaseSuite in ipairs(malformed) do
                local original = { schemaVersion = 4, events = { Event() }, samples = { scan = { Sample() } },
                    testReports = { { sequence = 1, timestamp = 2, lines = { "history" } } },
                    nextTestReportSequence = 2, releaseSuite = releaseSuite, unrelated = { keep = true } }
                local log, environment, messages = LoadLog(original, false)
                log.Initialize()
                assert(log.IsAvailable(), "Malformed suite results must not disable otherwise valid diagnostics")
                local saved = environment.InventoryCompanion_Diagnostics
                assert(saved.events[1].message == "kept" and saved.samples.scan[1].elapsedMs == 2)
                assert(saved.testReports[1].lines[1] == "history" and saved.unrelated.keep)
                assert(type(saved.releaseSuite) == "table" and saved.releaseSuite.testReports == nil)
                assert(original.releaseSuite == releaseSuite and original.events[1].message == "kept",
                    "Repair must stage a copy and leave the external saved value untouched")
                assert(#messages == 1 and messages[1]:find("Malformed releaseSuite", 1, true))
            end
        end },
        { name = "v1.10.0 and v1.9.0 diagnostic readers preserve the common result line", run = function()
            local line = "123 | 1.10.1 | 2/3 tests passed"
            for _, source in ipairs({ HistoricalReleaseSchema110Source, HistoricalReleaseSchema19Source }) do
                assert(source:find("local schemaVersion = 4", 1, true),
                    "Pinned released reader must support diagnostic schema 4")
                local original = { schemaVersion = 4, events = { Event() }, samples = {},
                    testReports = { { sequence = 1, timestamp = 2, lines = { "structured history" } } },
                    nextTestReportSequence = 2, releaseSuite = { testReports = line },
                    unrelated = { keep = true } }
                local older, environment = LoadLog(original, false, source)
                older.Initialize()
                assert(older.IsAvailable(), "Released reader must tolerate the additional unknown field")
                local restored = environment.InventoryCompanion_Diagnostics
                assert(restored ~= original and restored.releaseSuite.testReports == line)
                assert(restored.testReports[1].lines[1] == "structured history" and restored.unrelated.keep)
                assert(original.releaseSuite.testReports == line,
                    "Synthetic fixture source must remain unchanged after loading")
            end
        end },
        { name = "Unavailable-store finalization visibly distinguishes unsaved reports", run = function()
            local log, _, messages, addon = LoadLog({ schemaVersion = 99 }, false)
            log.Initialize()
            log.Start()
            local alerts = {}
            local finish = LoadFinalizer(addon, messages, alerts)
            local before = #messages
            finish({ "summary", "FAIL example" }, { copy = true }, 0, 1)
            assert(#messages == before + 3 and #alerts == 3)
            assert(messages[before + 1]:find("Release suite result NOT saved", 1, true))
            assert(messages[#messages]:find("NOT saved", 1, true))
            assert(alerts[1]:find("Release suite result NOT saved", 1, true))
            assert(alerts[3]:find("NOT saved", 1, true))
            assert(not messages[#messages]:find("recorded", 1, true))
        end },
    }
end
