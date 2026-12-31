local this = InventoryCompanion
local function Setup()
    local order = { contexts = {} }
    for _, key in ipairs({ "backpack", "bank", "guild_bank", "house_bank",
        "crafting_station", "craft_bag", "furniture_vault" }) do
        order.contexts[key] = { display = {}, matching = {}, hidden = {}, displayPositions = {} }
    end
    this.accountWide = { trackedRules = {}, trackedItems = {}, autoCategoryOrder = order,
        fcoIntegrationState = "off", diagnosticLoggingEnabled = false }
    this.character = { useCharacterItemList = false, trackedRules = {} }
    this.preLoadedRulesets = {}
    _G[this.SettingsName] = { Default = { account = { ["$AccountWide"] = this.accountWide } } }
    FCOIS = nil
    this.InvalidateRuleCache()
    this.PrepareProfilePreferences(this.accountWide)
end

function GetFeatureAcceptanceTests()
    local tests = {}
    local function Add(name, run) tests[#tests + 1] = { name = name, run = run } end
    Add("Feature acceptance runs actual scenarios without touching live settings or diagnostics", function()
        Setup()
        local account, character, baseline, saved, logger =
            this.accountWide, this.character, this.preLoadedRulesets, _G[this.SettingsName], this.DiagnosticLog
        local before, context, revision = this.CopySavedValue(saved), this.GetTrackerContext()
        local lines = this.RunFeatureAcceptanceTests()
        local passed = 0
        for _, line in ipairs(lines) do
            assert(not line:match("^FAIL "), line)
            if line:match("^PASS ") then passed = passed + 1 end
        end
        assert(passed == 15, "Missing acceptance assertions: " .. passed)
        assert(this.accountWide == account and this.character == character
            and this.preLoadedRulesets == baseline and _G[this.SettingsName] == saved
            and this.DiagnosticLog == logger and FCOIS == nil)
        local afterContext, afterRevision = this.GetTrackerContext()
        assert(context == afterContext and revision == afterRevision)
        assert(LibTimsUtilities.ValuesEqual(before, saved))
    end)
    Add("Feature acceptance reports injected mutation failure and restores profile/cache/hooks", function()
        Setup()
        local original, account, rules = this.UpdateRuleMarkerConditions, this.accountWide, this.GetRuntimeRules()
        local refresh, saved = this.RefreshGroupsEditor, _G[this.SettingsName]
        this.UpdateRuleMarkerConditions = function() error("injected acceptance failure") end
        local ok, lines = pcall(this.RunFeatureAcceptanceTests)
        this.UpdateRuleMarkerConditions = original
        assert(ok, lines)
        local found = false
        for _, line in ipairs(lines) do
            if line:match("^FAIL ") and line:find("injected acceptance failure", 1, true) then found = true end
        end
        assert(found and this.accountWide == account and _G[this.SettingsName] == saved
            and this.RefreshGroupsEditor == refresh and this.GetRuntimeRules() == rules)
    end)
    Add("Feature acceptance validates enabled live metadata and read-only slot agreement", function()
        Setup()
        this.accountWide.fcoIntegrationState = "enabled"
        local oldBagSize, oldLink, oldName = GetBagSize, GetItemLink, GetItemLinkName
        local queried = 0
        FCOIS = {
            libsLoadedProperly = true, addonVars = { gAddonLoaded = true },
            settingsVars = { settings = { isIconEnabled = { [1] = true, [2] = false },
                markedItems = {} } }, markedItems = {},
            GetSavedVarsMarkedItemsTableName = function() return "markedItems" end,
            GetLAMMarkerIconsDropdown = function() return { "Default", "Custom" }, { 1, 2 } end,
            BuildIconText = function(name) return "|t16:16:icon.dds|t " .. name end,
            IsMarked = function(bag, slot, ids)
                assert(bag == BAG_BACKPACK and slot == 0 and #ids == 1 and ids[1] == 1)
                queried = queried + 1
                return true, { [1] = true }
            end,
        }
        GetBagSize, GetItemLink, GetItemLinkName =
            function() return 1 end, function() return "map" end, function(link) return link end
        local dependency, before = FCOIS, this.CopySavedValue(FCOIS.settingsVars.settings)
        local ok, lines = pcall(this.RunFeatureAcceptanceTests)
        GetBagSize, GetItemLink, GetItemLinkName = oldBagSize, oldLink, oldName
        FCOIS = nil
        assert(ok, lines)
        for _, line in ipairs(lines) do assert(line:match("^PASS "), line) end
        assert(queried == 2 and LibTimsUtilities.ValuesEqual(before, dependency.settingsVars.settings))
    end)
    Add("Feature acceptance rejects missing result groups and counts PASS but not WARN", function()
        Setup()
        local original = this.RunTrackerAcceptanceTests
        this.RunTrackerAcceptanceTests = function() return {} end
        local ok, lines = pcall(this.RunFeatureAcceptanceTests)
        this.RunTrackerAcceptanceTests = original
        assert(ok, lines)
        local found = false
        for _, line in ipairs(lines) do
            if line:find("FAIL Acceptance F16: results:", 1, true) then found = true end
        end
        assert(found)
        local results = { "PASS existing" }
        local passed = this.AppendFeatureAcceptanceResults(results, 1)
        local count = 0
        for _, line in ipairs(results) do if line:match("^PASS ") then count = count + 1 end end
        assert(passed == count and passed == 16)
    end)
    Add("Feature acceptance completed report routes to real logger with logging disabled", function()
        Setup()
        local log = this.DiagnosticLog
        log.Initialize()
        log.Start()
        local store = log.GetStore()
        local events, samples, revision = this.CopySavedValue(store.events),
            this.CopySavedValue(store.samples), log.GetEnableRevision()
        local lines = { "[InventoryCompanion tests] acceptance routing" }
        this.AppendFeatureAcceptanceResults(lines, 0)
        local first = assert(AcceptanceInGameTestSource:find("local function FinishTestReport(", 1, true))
        local last = assert(AcceptanceInGameTestSource:find("\nlocal function RunTests(", first, true))
        local finish = assert(loadstring(AcceptanceInGameTestSource:sub(first, last - 1)
            .. "\nreturn FinishTestReport"))()
        -- The actual local reporter closes over the addon table.
        setfenv(finish, setmetatable({ this = this }, { __index = _G }))
        local alerts, showAlert = {}, LibTimsUtilities.Messages.ShowAlertSmall
        LibTimsUtilities.Messages.ShowAlertSmall = function(message) alerts[#alerts + 1] = message end
        log.BeginReleaseSuite()
        local ok, failure = pcall(finish, lines, {}, 15, 15)
        LibTimsUtilities.Messages.ShowAlertSmall = showAlert
        assert(ok, failure)
        assert(#alerts == 1 and alerts[1] == "Tests complete: 15/15 passed.")
        assert(log.GetStore() == store and #store.testReports == 1)
        assert(#store.testReports[1].lines == #lines)
        assert(LibTimsUtilities.ValuesEqual(events, store.events) and LibTimsUtilities.ValuesEqual(samples, store.samples))
        assert(store.trackerMismatchEvidence == nil and revision == log.GetEnableRevision()
            and this.accountWide.diagnosticLoggingEnabled == false)
    end)
    Add("ictest is read-only without the test addon and adds the test addon's results to the same report", function()
        Setup()
        local lines, completed
        local faulted = false
        local integration = this.AutoCategoryIntegration
        local addon = setmetatable({
            state = { isLoaded = true },
            DiagnosticLog = {
                BeginReleaseSuite = function() end,
                CompleteReleaseSuite = function(passed, total) completed = passed .. "/" .. total; return completed end,
                RecordTestReport = function(value) lines = value; return { sequence = 1 } end,
            },
            Utils = OldUtils(), -- For the addon as it was before the move onto LibTimsUtilities.
            InventoryScanner = { GetBagContents = function()
                return { { itemId = 1, link = "item", count = 1 } }
            end },
            GetTrackerBagIdList = function() return { BAG_BACKPACK } end,
            GetTrackerDisplayList = function() return {}, nil, { items = {} }, 0 end,
            GetItemTransferDiagnosticLines = function() return { "transfer diagnostics" } end,
            AutoCategoryIntegration = setmetatable({
                GetOrphanedAssignmentReport = function() return {} end,
                IsFaulted = function() return faulted end,
                GetStatus = function() return "faulted", "test fault" end,
            }, { __index = integration }),
        }, { __index = this })
        local environment = setmetatable({ InventoryCompanion = addon, SLASH_COMMANDS = {} }, { __index = _G })
        setfenv(assert(loadstring(AcceptanceInGameTestSource)), environment)()
        local before = this.CopySavedValue(_G[this.SettingsName])
        LibTimsUtilities.Messages.ShowAlertSmall = function() end
        environment.SLASH_COMMANDS["/ictest"]("")
        local function Find(text)
            for _, line in ipairs(lines) do if line:find(text, 1, true) then return line end end
        end
        assert(Find("PASS Live read-only scan"), table.concat(lines, "\n"))
        assert(Find("real tracker build") and Find("transfer diagnostics"))
        assert(not Find("Acceptance") and not Find("Synthetic"))
        assert(completed == nil, "The read-only checks must not count as a tested release")
        local passed, total = lines[1]:match("(%d+)/(%d+) passed")
        addon.SetExtraTests(function(results, options)
            assert(options.verbose)
            results[#results + 1] = "PASS extra one"
            results[#results + 1] = "FAIL extra two"
            return 1, "extra summary"
        end)
        assert(not pcall(addon.SetExtraTests, function() end), "Extra tests must be set only once")
        environment.SLASH_COMMANDS["/ictest"]("verbose")
        assert(completed == (passed + 1) .. "/" .. (total + 2), completed)
        assert(Find("PASS extra one") and Find("FAIL extra two") and Find("extra summary"))
        addon.InventoryScanner.GetBagContents = function() faulted = true; return {} end
        environment.SLASH_COMMANDS["/ictest"]("verbose")
        assert(Find("FAIL AutoCategory faulted during diagnostics: test fault"))
        assert(LibTimsUtilities.ValuesEqual(before, _G[this.SettingsName]))
    end)
    return tests
end
