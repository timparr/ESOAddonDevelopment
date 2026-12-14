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
    Add("Installation load check still detects duplicate copies without a mode bootstrap", function()
        local messages, shown, registered = {}, 0, nil
        local environment = setmetatable({
            GAMEPAD_DIALOGS = { BASIC = 1 }, EVENT_PLAYER_ACTIVATED = 1,
            ZO_Dialogs_RegisterCustomDialog = function() end,
            ZO_Dialogs_ShowDialog = function() shown = shown + 1 end,
            d = function(message) messages[#messages + 1] = message end,
            EVENT_MANAGER = {
                RegisterForEvent = function(_, _, _, callback) registered = callback end,
                UnregisterForEvent = function() end,
            },
        }, { __index = function(_, key)
            if key ~= "InventoryCompanion" then return _G[key] end
        end })
        local chunk = assert(loadstring(AcceptanceLoadCheckSource))
        setfenv(chunk, environment)
        chunk()
        assert(#messages == 0 and registered == nil, "First installation must not warn")
        environment.InventoryCompanion = {}
        chunk()
        assert(#messages == 1 and registered)
        registered()
        assert(shown == 1 and #messages == 2, "Second installation must show duplicate warning")
    end)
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
        assert(this.SavedValuesEqual(before, saved))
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
        assert(queried == 2 and this.SavedValuesEqual(before, dependency.settingsVars.settings))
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
        local alerts, utils = {}, this.Utils
        this.Utils = { ShowAlertSmall = function(message) alerts[#alerts + 1] = message end }
        log.BeginReleaseSuite()
        local ok, failure = pcall(finish, lines, {}, 15, 15)
        this.Utils = utils
        assert(ok, failure)
        assert(#alerts == 1 and alerts[1] == "Tests complete: 15/15 passed.")
        assert(log.GetStore() == store and #store.testReports == 1)
        assert(#store.testReports[1].lines == #lines)
        assert(this.SavedValuesEqual(events, store.events) and this.SavedValuesEqual(samples, store.samples))
        assert(store.trackerMismatchEvidence == nil and revision == log.GetEnableRevision()
            and this.accountWide.diagnosticLoggingEnabled == false)
    end)
    return tests
end
