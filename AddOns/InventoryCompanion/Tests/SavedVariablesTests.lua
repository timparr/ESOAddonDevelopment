local function LoadAddon(saved, releaseReader, development, packagedRelease)
    function GetDisplayName() return "account" end
    local calls = { constructors = 0, modules = 0, strings = 0, warnings = {} }
    EVENT_ADD_ON_LOADED = 1
    EVENT_MANAGER = {
        RegisterForEvent = function(_, _, _, callback) calls.onLoaded = callback end,
        UnregisterForEvent = function() end,
    }
    SLASH_COMMANDS = {}
    ZO_CreateStringId = function() calls.strings = calls.strings + 1 end
    d = function(message) calls.warnings[#calls.warnings + 1] = message end
    -- Only historical readers still consume the old mode flag.
    InventoryCompanion = releaseReader and { IsDevelopment = development == true } or nil
    assert(loadstring(packagedRelease and PackagedReleaseInitSource
        or releaseReader == "transfers" and TransferReleaseInitSource
        or releaseReader == "release16" and Schema16ReleaseInitSource
        or releaseReader == 17 and Schema17DevInitSource
        or releaseReader == 16 and Schema16DevInitSource
        or releaseReader == 15 and Schema15DevInitSource
        or releaseReader == 14 and Schema14DevInitSource
        or releaseReader == 11 and Schema11ReleaseInitSource
        or releaseReader and Schema10ReleaseInitSource or SavedVariablesInitSource))()
    if not releaseReader then AddChanges(InventoryCompanion) end
    assert(loadstring(releaseReader == "transfers" and TransferReleaseConstantsSource
        or releaseReader == "release16" and Schema16ReleaseConstantsSource
        or releaseReader == 17 and Schema17DevConstantsSource
        or releaseReader == 16 and Schema16DevConstantsSource
        or releaseReader == 15 and Schema15DevConstantsSource
        or releaseReader == 14 and Schema14DevConstantsSource
        or releaseReader == 11 and Schema11ReleaseConstantsSource
        or releaseReader and Schema10ReleaseConstantsSource or SavedVariablesConstantsSource))()
    local addon = InventoryCompanion
    local loggingDefault = addon.defaultsAccount.diagnosticLoggingEnabled
    local ttcDefaults = addon.defaultsAccount.ttcIntegration
    if not releaseReader then assert(loadstring(SavedVariablesTTCSource))() end
    _G[addon.SettingsName] = saved
    addon.FCOItemSaver = {
        GetGroups = function() return {} end,
        RegisterBuiltInGroups = function() end,
    }
    addon.GetDiscoverableCurrencyTypes = function() return {} end
    addon.DiagnosticLog = {
        Initialize = function() end,
        Start = function()
            assert(type(addon.accountWide.diagnosticLoggingEnabled) == "boolean",
                "Diagnostic logging must be validated before the logger starts")
        end,
        Sample = function() end,
        Event = function() end,
        IsEnabled = function() return false end,
        GetEnableRevision = function() return 0 end,
    }
    if not releaseReader or releaseReader == 17 or releaseReader == 16 or releaseReader == "release16" then
        assert(loadstring(releaseReader == "release16" and Schema16ReleaseFiltersSource
            or releaseReader == 17 and Schema17DevFiltersSource
            or releaseReader == 16 and Schema16DevFiltersSource or SavedVariablesItemFiltersSource))()
    end
    assert(loadstring(releaseReader == "transfers" and TransferReleaseDatabaseSource
        or releaseReader == "release16" and Schema16ReleaseDatabaseSource
        or releaseReader == 17 and Schema17DevDatabaseSource
        or releaseReader == 16 and Schema16DevDatabaseSource
        or releaseReader == 15 and Schema15DevDatabaseSource
        or releaseReader == 14 and Schema14DevDatabaseSource
        or releaseReader == 11 and Schema11ReleaseDatabaseSource
        or releaseReader and Schema10ReleaseDatabaseSource or SavedVariablesDatabaseSource))()
    if not releaseReader then
        calls.applyFirstRunDefaults = addon.ApplyFirstRunDefaults
        addon.ApplyFirstRunDefaults = function() end
    end
    assert(loadstring(releaseReader == "transfers" and TransferReleaseIntegrationSource
        or releaseReader == "release16" and Schema16ReleaseIntegrationSource
        or releaseReader == 17 and Schema17DevIntegrationSource
        or releaseReader == 16 and Schema16DevIntegrationSource
        or releaseReader == 15 and Schema15DevIntegrationSource
        or releaseReader == 14 and Schema14DevIntegrationSource
        or releaseReader == 11 and Schema11ReleaseIntegrationSource
        or releaseReader and Schema10ReleaseIntegrationSource or SavedVariablesIntegrationSource))()
    addon.preLoadedRulesets = {
        builtin = {
            displayName = "Built-in", patterns = { "a", "b" },
            display = { show = true, notify = false, bank = false, group = true, isExpanded = true, isHidden = false },
        },
    }
    addon.defaultsAccount = { trackedRules = {}, debug = {}, bankItemDelay = 100, guildBankPartialWithdrawEnabled = true,
        diagnosticLoggingEnabled = loggingDefault == true, fcoIntegrationState = "off", ttcIntegration = ttcDefaults,
        PanelSettings = {
            Tracker = {
                showTrackedItemsPanel = true, showEmptyTrackedItems = true, wrapTrackedItemNames = false,
                trackerGroupThreshold = 8, trackerMaxRows = 20, trackerTitleSize = 20,
                Layout_NoScene = { offsetX = 50, offsetY = 50 },
            },
            Currency = {
                showEmptyCurrencies = true, currencyGridColumns = 3,
                currencyPreferences = {}, capacityPreferences = {},
                Layout_NoScene = { offsetX = 50, offsetY = 150 },
            },
        },
        autoCategoryTimingThresholdMs = 500 }
    addon.defaultsCharacter = { itemListInitialized = false, useCharacterItemList = false }
    for _, method in ipairs({
        "InitContextMenus", "InitializeCurrencyHelper", "InitializeProgressBarResources",
        "InitializeCurrencyGridColumns", "InitResourceProgressBars", "InitItemTrackerPanel", "InitCurrencyPanel",
        "CreateSettingsPanel", "UpdateEventRegistry", "StartTrackerMarkerPolling", "InitializeItemTransfersPanel",
    }) do
        addon[method] = function() calls.modules = calls.modules + 1 end
    end
    addon.StartTrackerMarkerPolling = function() end
    addon.TrackingSnapshot = { UpdateConsumers = function() end }
    addon.TTCViewKeybind = { Initialize = function() end }
    addon.HouseMarkers = { Initialize = function() end }
    if releaseReader then
        addon.InitCutsceneTicker = function() calls.modules = calls.modules + 1 end
    end
    addon.PanelLayout = {
        Initialize = function() end,
        CompleteInitialization = function() end,
        OnProfileChanged = function() end,
    }
    local function NewProfile(_, name, version, namespace, defaults, key)
        calls.constructors = calls.constructors + 1
        assert(namespace == nil and version == addon.SettingsVersion,
            "Constructors must request the active schema version without a namespace")
        local root = _G[name]
        if root == nil then root = {}; _G[name] = root end
        root.Default = root.Default or {}
        root.Default.account = root.Default.account or {}
        local profile = root.Default.account[key]
        if profile == nil then profile = {}; root.Default.account[key] = profile end
        -- Reproduce ZOS's destructive version handling, including its downgrade overwrite.
        if profile.version == nil or profile.version < version then
            for field in pairs(profile) do profile[field] = nil end
        end
        profile.version = version
        for field, value in pairs(defaults) do
            if profile[field] == nil then
                profile[field] = type(value) == "table" and addon.CopySavedValue(value) or value
            end
        end
        return profile
    end
    ZO_SavedVars = {
        NewAccountWide = function(self, name, version, namespace, defaults)
            return NewProfile(self, name, version, namespace, defaults, "$AccountWide")
        end,
        NewCharacterIdSettings = function(self, name, version, namespace, defaults)
            return NewProfile(self, name, version, namespace, defaults, "character")
        end,
    }
    calls.initialize = function() calls.onLoaded(EVENT_ADD_ON_LOADED, addon.Name) end
    return addon, calls
end

local function AssertStopped(addon, calls, expectedMessage)
    local ok, message = pcall(calls.initialize)
    assert(not ok and (expectedMessage == nil or tostring(message):find(expectedMessage, 1, true)),
        "Expected initialization error: " .. tostring(message))
    assert(calls.constructors == 0 and calls.modules == 0 and calls.strings == 0,
        "Rejected data must stop initialization before constructors, modules, or UI setup")
    assert(not addon.state.isLoaded and addon.accountWide == nil and addon.character == nil,
        "Rejected addon must remain unloaded")
end

local function NewCollisionRules()
    return {
        custom_collision = {
            displayName = "Furniture Materials",
            patterns = { "Mundane Rune", "*test item *" },
            autoCategoryEnabled = true,
            display = {
                notifyChat = true, notifyHud = true, showBackpack = false, showBank = true,
                group = false, isExpanded = false,
            },
        },
        furniture_materials = {
            displayName = "Obsolete built-in data",
            addedPatterns = { "stale target pattern" },
            display = { notifyChat = false },
        },
        custom_miscellaneous = {
            displayName = "Miscellaneous",
            patterns = { "custom miscellaneous item" },
        },
        uppercase_collision = {
            displayName = "FURNITURE MATERIALS",
            patterns = { "leave me unchanged" },
        },
    }
end

local function NewCollisionOrder()
    return { contexts = { backpack = {
        display = {
            "ic:custom_collision", "ic:furniture_materials", "ic:custom_miscellaneous", "ic:__ic_other",
        },
        matching = { "ic:custom_collision", "ic:furniture_materials", "ic:custom_miscellaneous" },
        hidden = { ["ic:custom_collision"] = true, ["ic:furniture_materials"] = false },
        displayPositions = {
            ["ic:custom_collision"] = 7, ["ic:furniture_materials"] = 9,
            ["ic:custom_miscellaneous"] = 4,
        },
    } } }
end

-- As ZO_SavedVars fills what is missing, also in a table inside a table.
local function FillDefaults(saved, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if not saved[key] then saved[key] = {} end
            if type(saved[key]) == "table" then FillDefaults(saved[key], value) end
        elseif saved[key] == nil then
            saved[key] = value
        end
    end
end

local houseMarkerDefaults = { enabled = true, showMapPins = true, showNames = true, showDepositNumbers = true,
    visibleUpTo = 200, startFadingAt = 5, showTextWithin = 20, nameSize = 100, depositNumberSize = 100 }

local function RealAccountDefaults()
    local before = InventoryCompanion
    InventoryCompanion = {}
    assert(loadstring(SavedVariablesConstantsSource))()
    local defaults = InventoryCompanion.defaultsAccount
    InventoryCompanion = before
    return defaults
end

function GetSavedVariablesTests()
    return {
        {
            name = "House marker settings are optional, and get the specified defaults where they are missing",
            run = function()
                local defaults = { houseMarkers = RealAccountDefaults().houseMarkers }
                assert(LibTimsUtilities.ValuesEqual(defaults.houseMarkers, houseMarkerDefaults))
                for _, settings in ipairs({ false, {}, { showNames = false, nameSize = 155, unrelated = "keep" } }) do
                    settings = settings or nil
                    local account = { version = 17, trackedRules = {}, houseMarkers = settings }
                    local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                    local expected = addon.CopySavedValue(houseMarkerDefaults)
                    for key, value in pairs(settings or {}) do expected[key] = value end
                    calls.initialize()
                    assert(addon.SettingsVersion == 17 and account.houseMarkers == settings)
                    FillDefaults(account, defaults)
                    assert(LibTimsUtilities.ValuesEqual(account.houseMarkers, expected))
                end
            end,
        },
        {
            name = "House marker settings that are damaged, or in a character's profile, stop the start without a change",
            run = function()
                local function Check(settings, problem)
                    local good = { version = 17, trackedRules = {}, houseMarkers = { nameSize = 100 } }
                    local saved = { Default = { first = { ["$AccountWide"] = good },
                        account = { ["$AccountWide"] = { version = 17, trackedRules = {}, houseMarkers = settings } } } }
                    local addon, calls = LoadAddon(saved)
                    local goodBefore, before = addon.CopySavedValue(good), addon.CopySavedValue({ settings })[1]
                    if problem then
                        AssertStopped(addon, calls, problem)
                        assert(LibTimsUtilities.ValuesEqual(good, goodBefore), "The other account has changed")
                    else
                        addon.PrepareSavedVariables()
                        assert(LibTimsUtilities.ValuesEqual(settings, before))
                    end
                end
                Check("on", ".houseMarkers must be a table")
                for _, key in ipairs({ "enabled", "showMapPins", "showNames", "showDepositNumbers" }) do
                    Check({ [key] = 1 }, key .. " must be boolean")
                    Check({ [key] = false })
                end
                for key, range in pairs({ visibleUpTo = { 10, 200 }, startFadingAt = { 5, 200 }, showTextWithin = { 2, 50 },
                    nameSize = { 50, 300 }, depositNumberSize = { 50, 300 } }) do
                    for _, value in ipairs({ range[1] - 1, range[2] + 1, range[1] + 0.5, 0 / 0, 1 / 0, tostring(range[1]), true }) do
                        Check({ [key] = value }, key .. " must be an integer from " .. range[1] .. " to " .. range[2])
                    end
                    for _, value in ipairs({ range[1], range[1] + 1, range[2] }) do Check({ [key] = value }) end
                end

                local saved = { Default = { account = { ["$AccountWide"] = { version = 17, trackedRules = {} },
                    character = { version = 17, trackedRules = {}, houseMarkers = {} } } } }
                local addon, calls = LoadAddon(saved)
                AssertStopped(addon, calls, ".houseMarkers is account-wide")
            end,
        },
        {
            name = "House marker settings survive the released 1.11.3, which doesn't know them",
            run = function()
                local current = {}
                for name, source in pairs(Release1113Sources) do current[name], _G[name] = _G[name], source end
                local ok, failure = pcall(function()
                    local settings = { enabled = false, visibleUpTo = 57 }
                    local account = { version = 17, trackedRules = {}, houseMarkers = settings }
                    local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                    assert(addon.Version == "1.11.3")
                    calls.initialize()
                    assert(addon.state.isLoaded and account.houseMarkers == settings)
                    assert(LibTimsUtilities.ValuesEqual(settings, { enabled = false, visibleUpTo = 57 }))
                end)
                for name, source in pairs(current) do _G[name] = source end
                assert(ok, failure)
            end,
        },
        {
            name = "TTC settings migrate all accounts atomically and preserve unrelated data",
            run = function()
                local first = { version = 17, ttcIntegration = { trashMaximum = 25, other = "keep" } }
                local second = { version = 17, ttcIntegration = { treasureMinimum = 2000 } }
                local saved = { Default = {
                    first = { ["$AccountWide"] = first },
                    second = { ["$AccountWide"] = second },
                } }
                local addon = LoadAddon(saved)
                addon.PrepareSavedVariables()
                assert(first.ttcIntegration.state == "off" and first.ttcIntegration.priceChoice == "suggested")
                assert(first.ttcIntegration.trashMaximum == 25 and first.ttcIntegration.other == "keep")
                assert(second.ttcIntegration.trashMaximum == 50 and second.ttcIntegration.treasureMinimum == 2000)
                assert(first.ttcIntegration.jackpotMinimum == 100000 and second.ttcIntegration.jackpotMinimum == 100000)

                local unchanged = { version = 17, ttcIntegration = { trashMaximum = 25 } }
                local malformed = { version = 17, ttcIntegration = {
                    trashMaximum = 50, treasureMinimum = 1000, jackpotMinimum = 1000 } }
                local original = unchanged.ttcIntegration
                addon = LoadAddon({ Default = {
                    first = { ["$AccountWide"] = unchanged },
                    second = { ["$AccountWide"] = malformed },
                } })
                assert(not pcall(addon.PrepareSavedVariables))
                assert(unchanged.ttcIntegration == original and original.state == nil)
                assert(malformed.ttcIntegration.jackpotMinimum == 1000 and malformed.version == 17)
            end,
        },
        {
            name = "Transfer saved fields survive released reader initialization undo backup and profile copying",
            run = function()
                for _, reader in ipairs({ "transfers", false }) do
                    local account = { version = 15, itemListInitialized = true, trackedRules = {
                        builtin = { transferEnabled = true },
                        custom = { patterns = { "probe" }, transferEnabled = true },
                        off = { patterns = { "off" }, transferEnabled = false },
                    } }
                    local character = { version = 15, itemListInitialized = false, useCharacterItemList = false,
                        itemTransfersPanelOpen = { bank = true, houseBank = false },
                        itemTransfersPanelPositions = {
                            bank = { offsetX = 120, offsetY = 140 },
                            houseBank = { offsetX = 220, offsetY = 240 },
                        } }
                    local addon, calls = LoadAddon({ Default = { account = {
                        ["$AccountWide"] = account, character = character,
                    } } }, reader or nil)
                    calls.initialize()
                    addon.RefreshItemTrackerPanel, addon.RefreshCurrencyPanel, addon.UpdateEventRegistry =
                        function() end, function() end, function() end
                    local snapshot = addon.CaptureEditorState("groups")
                    account.trackedRules.builtin.transferEnabled = nil
                    assert(addon.RestoreEditorState("groups", snapshot))
                    assert(account.trackedRules.builtin.transferEnabled == true)
                    addon.UpdateRuleProperty("custom", "displayName", "Renamed")
                    addon.UpdateRulePatterns("builtin", { "changed" })
                    addon.ResetRule("builtin")
                    assert(account.trackedRules.builtin.transferEnabled == true)
                    assert(account.trackedRules.custom.transferEnabled == true)
                    assert(account.trackedRules.off.transferEnabled == false)
                    if reader then
                        addon.SaveAccountWideListBackup()
                        account.trackedRules.custom.transferEnabled = nil
                        addon.RestoreAccountWideListBackup()
                        assert(account.trackedRules.custom.transferEnabled == true)
                    end
                    addon.SetUseCharacterItemList(true)
                    assert(addon.CopyProfile("$AccountWide"))
                    assert(character.trackedRules.custom.transferEnabled == true)
                    assert(character.trackedRules ~= account.trackedRules)
                    assert(character.itemTransfersPanelOpen.bank == true
                        and character.itemTransfersPanelOpen.houseBank == false)
                    assert(character.itemTransfersPanelPositions.bank.offsetX == 120
                        and character.itemTransfersPanelPositions.houseBank.offsetY == 240,
                        "Current and released readers must preserve character positions through profile copying")
                    assert(account.itemTransfersPanelPositions == nil)
                    addon.SetUseCharacterItemList(false)
                    assert(addon.CopyProfile("character"))
                    assert(account.itemTransfersPanelPositions == nil
                        and character.itemTransfersPanelPositions.bank.offsetX == 120,
                        "Full profile copies must neither transfer nor erase character-owned positions")
                    addon.SetUseCharacterItemList(true)
                    addon.DeleteCustomRule("custom")
                    assert(character.trackedRules.custom == nil and account.trackedRules.custom.transferEnabled == true)
                end
            end,
        },
        {
            name = "Transfer malformed flags and panel states stop before constructors without mutation",
            run = function()
                for _, malformed in ipairs({
                    { trackedRules = { custom = { patterns = { "probe" }, transferEnabled = "yes" } } },
                    { itemTransfersPanelOpen = "yes" },
                    { itemTransfersPanelOpen = { bank = "yes" } },
                    { itemTransfersPanelOpen = { furnitureVault = true } },
                    { itemTransfersPanelPositions = "yes" },
                    { itemTransfersPanelPositions = { furnitureVault = { offsetX = 1, offsetY = 2 } } },
                    { itemTransfersPanelPositions = { bank = 42 } },
                    { itemTransfersPanelPositions = { bank = { offsetX = 1 } } },
                    { itemTransfersPanelPositions = { bank = { offsetX = "1", offsetY = 2 } } },
                    { itemTransfersPanelPositions = { bank = { offsetX = math.huge, offsetY = 2 } } },
                    { itemTransfersPanelPositions = { bank = { offsetX = 0 / 0, offsetY = 2 } } },
                    { itemTransfersPanelPositions = { bank = { offsetX = 1, offsetY = 2, width = 10 } } },
                }) do
                    local character = { version = 15, itemListInitialized = true, useCharacterItemList = false }
                    for key, value in pairs(malformed) do character[key] = value end
                    local addon, calls = LoadAddon({ Default = { account = {
                        ["$AccountWide"] = { version = 15 }, character = character,
                    } } })
                    AssertStopped(addon, calls)
                    for key, value in pairs(malformed) do assert(character[key] == value) end
                    assert(character.version == 15)
                end
            end,
        },
        {
            name = "Transfer account-owned panel state is rejected before mutation",
            run = function()
                for _, account in ipairs({
                    { version = 15, itemTransfersPanelOpen = { bank = true } },
                    { version = 15, itemTransfersPanelPositions = { bank = { offsetX = 1, offsetY = 2 } } },
                }) do
                    local saved = { Default = { account = { ["$AccountWide"] = account } } }
                    local addon, calls = LoadAddon(saved)
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "character-owned")
                    assert(LibTimsUtilities.ValuesEqual(saved, before), "Rejected transfer data must remain untouched")
                end
            end,
        },
        {
            name = "Transfer position saves restore after reader reconstruction and reject invalid coordinates without mutation",
            run = function()
                local addon, calls = LoadAddon(nil)
                calls.initialize()
                assert(addon.GetItemTransfersPanelPosition("bank") == nil)
                addon.SaveItemTransfersPanelPosition("bank", 120, 140)
                addon.SaveItemTransfersPanelPosition("houseBank", 220, 240)
                local saved = addon.CopySavedValue(_G[addon.SettingsName])
                local restored, restoredCalls = LoadAddon(saved)
                restoredCalls.initialize()
                assert(restored.GetItemTransfersPanelPosition("bank").offsetX == 120)
                assert(restored.GetItemTransfersPanelPosition("houseBank").offsetY == 240)
                local before = restored.CopySavedValue(restored.character.itemTransfersPanelPositions)
                local ok = pcall(restored.SaveItemTransfersPanelPosition, "bank", math.huge, 0)
                assert(not ok and LibTimsUtilities.ValuesEqual(before, restored.character.itemTransfersPanelPositions))
            end,
        },
        {
            name = "Actual prior schema 15 reader preserves edited built-in and custom marker conditions",
            run = function()
                local function Rules()
                    return {
                        builtin = { markerConditions = { include = { 2 }, exclude = { 1 } },
                            display = { notify = true } },
                        custom = { displayName = "Custom", patterns = { "*map*" },
                            markerConditions = { include = { 1, 3 }, exclude = { 3 } } },
                    }
                end
                local account = { version = 15, fcoIntegrationState = "enabled", trackedRules = Rules(),
                    trackedItems = {}, unrelated = { keep = true } }
                local character = { version = 15, itemListInitialized = true, useCharacterItemList = true,
                    trackedRules = Rules(), trackedItems = {} }
                local saved = { Default = { account = { ["$AccountWide"] = account, character = character } } }
                local addon = LoadAddon(saved, 15, true)
                assert(addon.SettingsVersion == 15)
                local beforeAccount = addon.CopySavedValue(account.trackedRules)
                local beforeCharacter = addon.CopySavedValue(character.trackedRules)
                addon.PrepareSavedVariables()
                assert(LibTimsUtilities.ValuesEqual(account.trackedRules, beforeAccount)
                    and LibTimsUtilities.ValuesEqual(character.trackedRules, beforeCharacter)
                    and account.unrelated.keep)
            end,
        },
        {
            name = "Schema 15 profiles migrate without changing rules, and lose the retired backup",
            run = function()
                local function Rules()
                    return { custom = { displayName = "Custom", patterns = { "*writ*" },
                        markerConditions = { include = { 2 }, exclude = {} }, unrelated = "keep" } }
                end
                local function Profile()
                    return { version = 15, itemListInitialized = true, trackedRules = Rules(), unrelated = { keep = true } }
                end
                local account, inactive, other = Profile(), Profile(), Profile()
                account.accountWideListBackup = { formatVersion = 1, trackedRules = Rules(), trackedItems = {},
                    autoCategoryOrder = { contexts = {} } }
                local saved = { Default = { account = { ["$AccountWide"] = account, inactive = inactive },
                    other = { ["$AccountWide"] = other } } }
                local addon = LoadAddon(saved)
                local beforeRules = addon.CopySavedValue(account.trackedRules)
                addon.PrepareSavedVariables()
                assert(account.version == 17 and inactive.version == 17 and other.version == 17)
                assert(LibTimsUtilities.ValuesEqual(account.trackedRules, beforeRules)
                    and account.accountWideListBackup == nil
                    and inactive.unrelated.keep and other.unrelated.keep)
                assert(account.trackedRules.custom.itemFilters == nil,
                    "Migration must not add filter fields to existing groups")
            end,
        },
        {
            name = "Schema 16 filters remain unchanged, and the retired backup goes",
            run = function()
                local function Rules()
                    return { custom = { patterns = { "*" }, itemFilters = {
                        include = { { id = "craftedByCharacter", characterName = "Crafter" } },
                        exclude = { { id = "stolen" } },
                    } } }
                end
                local account = { version = 16, itemListInitialized = true, trackedRules = Rules(),
                    accountWideListBackup = { formatVersion = 1, trackedRules = Rules(), trackedItems = {},
                        autoCategoryOrder = { contexts = {} } } }
                local addon = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                local active = addon.CopySavedValue(account.trackedRules)
                addon.PrepareSavedVariables()
                assert(account.version == 17 and LibTimsUtilities.ValuesEqual(account.trackedRules, active)
                    and account.accountWideListBackup == nil)
            end,
        },
        {
            name = "Actual schema 16 DEV reader rejects the new filter without mutation",
            run = function()
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount", "backup" }) do
                    local newer = { version = 16, trackedRules = {
                        custom = { patterns = { "*" },
                            itemFilters = { include = {}, exclude = { { id = "notCraftedByMe" } } } },
                    }, unrelated = { keep = true } }
                    local saved = { Default = { account = {
                        ["$AccountWide"] = { version = 16, trackedRules = {} },
                    } } }
                    if location == "backup" then
                        saved.Default.account["$AccountWide"].accountWideListBackup = {
                            formatVersion = 1, trackedRules = newer.trackedRules, trackedItems = {},
                            autoCategoryOrder = { contexts = {} },
                        }
                    elseif location == "otherAccount" then
                        saved.Default.other = { inactive = newer }
                    else
                        saved.Default.account[location] = newer
                    end
                    local addon, calls = LoadAddon(saved, 16, true)
                    assert(addon.SettingsVersion == 16)
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "unknown filter ID")
                    assert(LibTimsUtilities.ValuesEqual(saved, before),
                        "Schema-16 DEV must reject newer data before any mutation")
                end
            end,
        },
        {
            name = "Malformed schema 16 filters stop before changing profiles",
            run = function()
                for _, location in ipairs({ "active", "inactive", "otherAccount" }) do
                    local valid = { version = 15, trackedRules = { builtin = { patterns = { "changed" } } } }
                    local invalidRules = { custom = { itemFilters = {
                        include = { { id = "craftedByCharacter" } }, exclude = {},
                    } } }
                    local bad = { version = 16, trackedRules = invalidRules }
                    local saved = { Default = { account = { ["$AccountWide"] = valid } } }
                    if location == "active" then saved.Default.account["$AccountWide"] = bad
                    elseif location == "inactive" then saved.Default.account.inactive = bad
                    elseif location == "otherAccount" then saved.Default.other = { inactive = bad } end
                    local addon, calls = LoadAddon(saved)
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "itemFilters")
                    assert(LibTimsUtilities.ValuesEqual(saved, before), "Invalid filters must not partially migrate data")
                end
            end,
        },
        {
            name = "Actual schema 15 reader rejects currency destination data without mutation",
            run = function()
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local newer = { version = 16, hideAllPanels = true, unrelated = { keep = true },
                        PanelSettings = { Currency = { showCurrencyPanel = false,
                            currencyPreferences = { [1] = { notify = true, notifyChat = true, notifyHud = false } },
                            capacityPreferences = { bag = { notify = true, notifyChat = false, notifyHud = true } },
                        } } }
                    local saved = { Default = { account = {
                        ["$AccountWide"] = { version = 15, trackedRules = {} },
                    } } }
                    if location == "otherAccount" then
                        saved.Default.other = { inactive = newer }
                    else
                        saved.Default.account[location] = newer
                    end
                    local addon, calls = LoadAddon(saved, 15, true)
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "supports version 15")
                    assert(LibTimsUtilities.ValuesEqual(saved, before),
                        "Schema-15 reader must not mutate newer currency destination data")
                end
            end,
        },
        {
            name = "Actual schema 15 DEV reader refuses schema 16 filter data without mutation",
            run = function()
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local newer = { version = 16, trackedRules = {
                        custom = { patterns = { "*" },
                            itemFilters = { include = {}, exclude = { { id = "stolen" } } } },
                    }, unrelated = { keep = true } }
                    local saved = { Default = { account = {
                        ["$AccountWide"] = { version = 15, trackedRules = {} },
                    } } }
                    if location == "otherAccount" then
                        saved.Default.other = { inactive = newer }
                    else
                        saved.Default.account[location] = newer
                    end
                    local addon, calls = LoadAddon(saved, 15, true)
                    assert(addon.SettingsVersion == 15)
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "supports version 15")
                    assert(LibTimsUtilities.ValuesEqual(saved, before),
                        "Schema-15 DEV must reject newer data before any mutation")
                end
            end,
        },
        {
            name = "Actual schema 14 DEV reader refuses schema 15 in all profile locations",
            run = function()
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local newer = { version = 15, trackedRules = {
                        custom = { markerConditions = { include = { 9 }, exclude = {} } },
                    }, unrelated = { keep = true } }
                    local saved = { Default = { account = {
                        ["$AccountWide"] = { version = 14, trackedRules = {} },
                    } } }
                    if location == "otherAccount" then
                        saved.Default.other = { inactive = newer }
                    else
                        saved.Default.account[location] = newer
                    end
                    local addon, calls = LoadAddon(saved, 14, true)
                    assert(addon.SettingsVersion == 14 and addon.SettingsName == "InventoryCompanion_SavedVariables_dev")
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "supports version 14")
                    assert(LibTimsUtilities.ValuesEqual(saved, before),
                        "Schema-14 DEV must reject newer data before any mutation")
                end
            end,
        },
        {
            name = "Schema 14 FCO groups migrate to custom marker conditions with edits",
            run = function()
                local function Rules()
                    return { __ic_fco_deconstruct = {
                        displayName = "My deconstruction group",
                        addedPatterns = { "*writ*" },
                        display = { notifyChat = true },
                        autoCategoryEnabled = true,
                    } }
                end
                local function Order()
                    return { contexts = { backpack = {
                        display = { "ic:__ic_fco_deconstruct" },
                        matching = { "ic:__ic_fco_deconstruct" },
                        hidden = {}, displayPositions = { ["ic:__ic_fco_deconstruct"] = 1 },
                    } } }
                end
                local account = { version = 14, itemListInitialized = true, fcoIntegrationState = "enabled",
                    fcoTestGroupsCreated = true, trackedRules = Rules(), trackedItems = {}, autoCategoryOrder = Order() }
                local character = { version = 14, itemListInitialized = true, useCharacterItemList = true,
                    fcoTestGroupsCreated = true, trackedRules = Rules(), trackedItems = {}, autoCategoryOrder = Order() }
                local uninitialized = { version = 14, itemListInitialized = false, useCharacterItemList = false,
                    fcoTestGroupsCreated = true, trackedRules = Rules(), trackedItems = {}, autoCategoryOrder = Order() }
                local addon = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = account, character = character, uninitialized = uninitialized,
                } } }, nil, true)
                local groups = {
                    { key = "__ic_fco_deconstruct", name = "Deconstruct", legacyMarkerId = 9 },
                    { key = "__ic_fco_sell_vendor", name = "Sell to vendor", legacyMarkerId = 5 },
                    { key = "__ic_fco_sell_guild", name = "Sell at guild store", legacyMarkerId = 11 },
                }
                addon.FCOItemSaver.GetGroups = function() return groups end
                for _, group in ipairs(groups) do
                    addon.preLoadedRulesets[group.key] = {
                        displayName = group.name, patterns = {}, isFCOGroup = true,
                        display = { show = true, notify = false, bank = false, group = true,
                            isExpanded = true, isHidden = false },
                    }
                end
                addon.PrepareSavedVariables()
                for _, profile in ipairs({ account, character, uninitialized }) do
                    local converted = profile.trackedRules.__ic_fco_deconstruct
                    assert(converted.displayName == "My deconstruction group"
                        and converted.patterns[1] == "*writ*" and converted.display.notifyChat
                        and converted.autoCategoryEnabled and converted.markerConditions.include[1] == 9)
                    assert(profile.trackedRules.__ic_fco_sell_vendor.markerConditions.include[1] == 5
                        and profile.trackedRules.__ic_fco_sell_guild.markerConditions.include[1] == 11)
                    assert(profile.autoCategoryOrder.contexts.backpack.display[1] == "ic:__ic_fco_deconstruct")
                end
                assert(account.version == 17 and character.version == 17
                    and uninitialized.version == 17
                    and uninitialized.itemListInitialized == true,
                    "Legacy group data must remain initialized and must not be overwritten on profile selection")
                assert(addon.preLoadedRulesets.__ic_fco_deconstruct == nil,
                    "Migrated groups must no longer be special built-ins")
            end,
        },
        {
            name = "Actual released schema 11 refuses schemas 14 and 15 in all profile locations without mutation",
            run = function()
              for _, newerVersion in ipairs({ 14, 15 }) do
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local newer = { version = newerVersion, fcoTestGroupsCreated = true,
                        fcoIntegrationState = "enabled", diagnosticLoggingEnabled = true,
                        trackedRules = { __ic_fco_deconstruct = {} }, unrelated = { keep = true } }
                    local saved = { Default = { account = {
                        ["$AccountWide"] = { version = 11, trackedRules = {} },
                    } } }
                    if location == "otherAccount" then
                        saved.Default.other = { inactive = newer }
                    else
                        saved.Default.account[location] = newer
                    end
                    local addon, calls = LoadAddon(saved, 11)
                    assert(addon.SettingsVersion == 11, "Test must load the actual released schema-11 reader")
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "supports version 11")
                    assert(LibTimsUtilities.ValuesEqual(saved, before),
                        "Released schema-11 reader must refuse newer data before any saved-data mutation")
                end
              end
            end,
        },
        {
            name = "Released schema 10 rejects schema 11 profiles before initialization without mutation",
            run = function()
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local newer = { version = 11, itemListInitialized = true, currencyGridColumns = 5,
                        scenePositions = { characterA = { inventory = { tracker = { x = 70, y = 90 } } } },
                        unrelated = { keep = true } }
                    local saved = { Default = { account = {
                        ["$AccountWide"] = { version = 9, trackedRules = { builtin = {} } },
                    } } }
                    if location == "otherAccount" then
                        saved.Default.other = { inactive = newer }
                    else
                        saved.Default.account[location] = newer
                    end
                    local addon, calls = LoadAddon(saved, true)
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "supports version 10")
                    assert(LibTimsUtilities.ValuesEqual(saved, before),
                        "Released reader must not modify any saved data before rejecting a newer schema")
                end
            end,
        },
        {
            name = "Released schema 10 profile copy does not copy unknown feature fields",
            run = function()
                local source = { version = 10, itemListInitialized = true, trackedRules = {}, trackedItems = {},
                    currencyGridColumns = 6, scenePositions = { sourceCharacter = { inventory = { x = 7 } } } }
                local destination = { version = 10, itemListInitialized = true, useCharacterItemList = true,
                    trackedRules = {}, trackedItems = {}, currencyGridColumns = 2,
                    scenePositions = { destinationCharacter = { inventory = { x = 19 } } } }
                local addon, calls = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = source, character = destination,
                } } }, true)
                calls.initialize()
                assert(addon.CopyProfile("$AccountWide"))
                assert(destination.currencyGridColumns == 2 and destination.scenePositions.destinationCharacter
                    and destination.scenePositions.sourceCharacter == nil,
                    "Unknown source fields are not copied or used to replace destination fields")
                local firstUseAddon, firstUseCalls = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = source,
                } } }, true)
                firstUseCalls.initialize()
                firstUseAddon.SetUseCharacterItemList(true)
                assert(firstUseAddon.character.currencyGridColumns == nil
                    and firstUseAddon.character.scenePositions == nil,
                    "First-use character initialization also omits unknown account fields")
            end,
        },
        {
            name = "Full profile copy replaces every preference map and preserves destination metadata and account controls",
            run = function()
                local source = { version = 11, itemListInitialized = true, trackedRules = { source = {} },
                    trackedItems = {}, PanelSettings = {
                        Tracker = { trackerMaxRows = 24, Layout_NoScene = { offsetX = 77, offsetY = 50 },
                            Layout_FurnitureVaultScene = { sourceCharacter = { offsetX = 31, offsetY = 42 } },
                            Layout_BankScene = { sourceCharacter = { offsetX = 71, offsetY = 82 } } },
                        Currency = { currencyPreferences = {}, capacityPreferences = {},
                            Layout_NoScene = { offsetX = 50, offsetY = 150 } },
                        ["capacity:bag"] = { showBar = true,
                            Layout_NoScene = { offsetX = 50, offsetY = 90 } },
                    },
                    bankItemDelay = 999, autoCategoryIntegrationEnabled = true }
                local destination = { version = 11, useCharacterItemList = true, itemListInitialized = true,
                    trackedRules = { destination = {} }, trackedItems = {}, PanelSettings = {
                        Tracker = { Layout_NoScene = { offsetX = 9, offsetY = 8 },
                            Layout_BankScene = { destinationCharacter = { offsetX = 19, offsetY = 18 } } },
                        Currency = { currencyPreferences = { [2] = { showCompact = false } },
                            capacityPreferences = {}, Layout_NoScene = { offsetX = 20, offsetY = 30 } },
                        ["capacity:bank"] = { showBar = false,
                            Layout_NoScene = { offsetX = 50, offsetY = 130 } },
                    },
                    ["$LastCharacterName"] = "Destination", unrelated = { keep = true } }
                local account = { version = 11, bankItemDelay = 321, autoCategoryIntegrationEnabled = false }
                local addon, calls = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = account, character = destination, source = source,
                } } })
                calls.initialize()
                source.PanelSettings.Currency.currencyGridColumns = nil
                local sourceBefore = addon.CopySavedValue(source)
                assert(addon.CopyProfile("source"))
                assert(LibTimsUtilities.ValuesEqual(source, sourceBefore),
                    "Defaulting copied preferences must not mutate the source")
                assert(destination.PanelSettings.Currency.currencyGridColumns == 3,
                    "Copying a profile must default a missing column count")
                assert(destination.PanelSettings.Tracker.Layout_FurnitureVaultScene.sourceCharacter.offsetX == 31,
                    "Full copying must preserve character-owned vault positions")
                assert(destination.trackedRules.source and not destination.trackedRules.destination
                    and next(destination.PanelSettings.Currency.currencyPreferences) == nil
                    and destination.PanelSettings["capacity:bank"] == nil
                    and destination.PanelSettings["capacity:bag"].showBar)
                assert(destination.PanelSettings.Tracker.Layout_NoScene.offsetX == 77
                    and destination.PanelSettings.Tracker.Layout_BankScene.sourceCharacter.offsetX == 71
                    and destination.PanelSettings.Tracker.Layout_BankScene.destinationCharacter == nil
                    and destination["$LastCharacterName"] == "Destination"
                    and destination.version == 17 and destination.useCharacterItemList and destination.unrelated.keep)
                assert(destination.bankItemDelay == nil and destination.autoCategoryIntegrationEnabled == nil
                    and account.bankItemDelay == 321 and account.autoCategoryIntegrationEnabled == false)
                source.PanelSettings.Currency.currencyPreferences[1] = { showCompact = false }
                assert(destination.PanelSettings.Currency.currencyPreferences[1] == nil)
                local before = addon.CopySavedValue(destination)
                source.PanelSettings["capacity:bag"].showBar = "yes"
                sourceBefore = addon.CopySavedValue(source)
                assert(not pcall(addon.CopyProfile, "source"))
                assert(LibTimsUtilities.ValuesEqual(destination, before), "Invalid import must not partially replace any fields")
                assert(LibTimsUtilities.ValuesEqual(source, sourceBefore),
                    "A rejected copy must leave its source unchanged")
            end,
        },
        {
            name = "Schema 11 profile preparation defaults missing columns and rejects explicit invalid values",
            run = function()
                local addon = LoadAddon(nil)
                local profile = { PanelSettings = { Currency = {} } }
                addon.PrepareProfilePreferences(profile)
                assert(profile.PanelSettings.Currency.currencyGridColumns == 3)
                assert(profile.PanelSettings.Tracker.Layout_NoScene)
                profile.PanelSettings.Currency.currencyGridColumns = 99
                addon.PrepareProfilePreferences(profile)
                assert(profile.PanelSettings.Currency.currencyGridColumns == 99,
                    "Preparation must preserve explicit above-cap choices")
                for _, invalid in ipairs({ 0, -1, 1.5, "3", math.huge }) do
                    profile.PanelSettings.Currency.currencyGridColumns = invalid
                    assert(not pcall(addon.PrepareProfilePreferences, profile),
                        "Explicit invalid column counts must not be defaulted")
                end
            end,
        },
        {
            name = "Schema 10 migration maps panel fields and preserves sparse resource state",
            run = function()
                local currencyPreferences = {
                    [1] = {
                        showCompact = false,
                        order = 4,
                        locations = { [2] = { hidden = true, showCompact = false, notify = false } },
                    },
                }
                local capacityPreferences = { backpack = { showBar = true, order = 3 } }
                local alertColors = {
                    warning = { r = 0.9, g = 0.6, b = 0.2, a = 1 },
                    danger = { r = 0.8, g = 0.1, b = 0.1, a = 1 },
                }
                local account = {
                    version = 10, itemListInitialized = true, trackedRules = {}, trackedItems = {},
                    showTrackedItemsPanel = false, showEmptyTrackedItems = false, wrapTrackedItemNames = true,
                    trackerGroupThreshold = 6, trackerMaxRows = 31, trackerTitleSize = 24,
                    trackerOffsetX = -45.5, trackerOffsetY = 220.25,
                    showEmptyCurrencies = false, currencyGridColumns = 5,
                    currencyOffsetX = -20.5, currencyOffsetY = 180.25,
                    currencyPreferences = currencyPreferences, capacityPreferences = capacityPreferences,
                    progressBarPreferences = {
                        ["capacity:bag"] = {
                            showBar = false, warningThreshold = 0.96, dangerThreshold = 0.8,
                            offsetX = 17.5, normalColor = { r = 0.1, g = 0.2, b = 0.3, a = 1 },
                            customSetting = { preserve = true },
                        },
                        ["currency:42"] = { showBar = false, offsetY = 240.5, customFlag = "keep" },
                    },
                    progressBarAlertColors = alertColors,
                    currencyNamesById = { [1] = "Known Currency" },
                    filterShow = false, filterNotify = false, filterCraftbag = true,
                    filterMute = false, filterUntracked = true,
                    unrelatedMetadata = { preserve = true },
                }
                local inactive = {
                    version = 10, itemListInitialized = true, useCharacterItemList = false,
                    trackedRules = {}, trackedItems = {}, trackerOffsetX = 99,
                    currencyPreferences = { [2] = { showCompact = false } },
                }
                local saved = { Default = { account = {
                    ["$AccountWide"] = account, inactive = inactive,
                }, otherAccount = { ["$AccountWide"] = { version = 10, itemListInitialized = true,
                    trackedRules = {}, trackedItems = {}, trackerOffsetY = 71 } } } }
                local addon = LoadAddon(saved)
                addon.PrepareSavedVariables()

                assert(account.version == 17 and inactive.version == 17
                    and saved.Default.otherAccount["$AccountWide"].version == 17)
                assert(account.PanelSettings.Tracker.showTrackedItemsPanel == false
                    and account.PanelSettings.Tracker.showEmptyTrackedItems == false
                    and account.PanelSettings.Tracker.wrapTrackedItemNames
                    and account.PanelSettings.Tracker.trackerGroupThreshold == 6
                    and account.PanelSettings.Tracker.trackerMaxRows == 31
                    and account.PanelSettings.Tracker.trackerTitleSize == 24)
                assert(account.PanelSettings.Tracker.Layout_NoScene.offsetX == -45.5
                    and account.PanelSettings.Tracker.Layout_NoScene.offsetY == 220.25)
                assert(account.PanelSettings.Currency.showEmptyCurrencies == false
                    and account.PanelSettings.Currency.currencyGridColumns == 5
                    and account.PanelSettings.Currency.Layout_NoScene.offsetX == -20.5
                    and account.PanelSettings.Currency.Layout_NoScene.offsetY == 180.25)
                assert(account.PanelSettings.Currency.currencyPreferences ~= currencyPreferences
                    and account.PanelSettings.Currency.currencyPreferences[1] ~= currencyPreferences[1]
                    and account.PanelSettings.Currency.currencyPreferences[1].locations[2].notify == false)
                assert(account.PanelSettings.Currency.capacityPreferences ~= capacityPreferences
                    and account.PanelSettings.Currency.capacityPreferences.backpack.order == 3)
                local bag = account.PanelSettings["capacity:bag"]
                assert(bag.showBar == false and bag.warningThreshold == 0.75 and bag.dangerThreshold == 0.90
                    and bag.Layout_NoScene.offsetX == 17.5 and bag.Layout_NoScene.offsetY == nil
                    and bag.normalColor.r == 0.1 and bag.customSetting.preserve)
                local currencyBar = account.PanelSettings["currency:42"]
                assert(currencyBar.showBar == false and currencyBar.Layout_NoScene.offsetX == nil
                    and currencyBar.Layout_NoScene.offsetY == 240.5 and currencyBar.customFlag == "keep")
                assert(account.progressBarAlertColors == alertColors
                    and account.currencyNamesById[1] == "Known Currency"
                    and not account.filterShow and not account.filterNotify and account.filterCraftbag
                    and not account.filterMute and account.filterUntracked
                    and account.unrelatedMetadata.preserve)
                assert(inactive.PanelSettings.Tracker.Layout_NoScene.offsetX == 99
                    and inactive.PanelSettings.Tracker.Layout_NoScene.offsetY == 50)
                assert(account.trackerOffsetX == nil and account.progressBarPreferences == nil
                    and account.currencyPreferences == nil and account.capacityPreferences == nil
                    and account.currencyOffsetX == nil and account.currencyGridColumns == nil)
                local first = addon.CopySavedValue(account.PanelSettings)
                addon.PrepareSavedVariables()
                assert(LibTimsUtilities.ValuesEqual(account.PanelSettings, first),
                    "Schema-11 preparation must preserve the complete converted panel tree")
            end,
        },
        {
            name = "Schema 11 panel layout helpers preserve sparse scenes and reset only known layouts",
            run = function()
                local profile = {
                    version = 11, itemListInitialized = true, trackedRules = {}, trackedItems = {},
                    PanelSettings = {
                        Tracker = {
                            trackerMaxRows = 20,
                            Layout_NoScene = { offsetX = -123.5, offsetY = 800.25 },
                            Layout_BankScene = { characterA = { offsetX = -50.5, offsetY = 5000 } },
                            Layout_Custom = { retain = true },
                        },
                        Currency = { Layout_NoScene = { offsetX = 12.5, offsetY = 250.25 } },
                        FuturePanel = { futureSetting = { preserve = true } },
                    },
                }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                calls.initialize()

                local absent = addon.GetPanelLayout("Tracker", "Layout_SettingsScene", "current-character")
                assert(absent == nil and profile.PanelSettings.Tracker.Layout_SettingsScene == nil,
                    "Reading an absent scene layout must not create it")
                addon.SavePanelLayout("Tracker", "Layout_BankScene", "characterB", -8.25, 3900.5)
                assert(addon.GetPanelLayout("Tracker", "Layout_BankScene", "characterA").offsetX == -50.5
                    and addon.GetPanelLayout("Tracker", "Layout_BankScene", "characterB").offsetY == 3900.5
                    and addon.GetPanelLayout("Tracker", "Layout_NoScene").offsetX == -123.5)
                addon.SavePanelLayout("Currency", "Layout_NoScene", nil, -44.25, 901.5)
                addon.SavePanelLayout("Tracker", "Layout_FurnitureVaultScene", "characterA", 600, 300)
                addon.SavePanelLayout("Currency", "Layout_FurnitureVaultScene", "characterB", 650, 400)
                addon.PrepareSavedVariables()
                assert(addon.GetPanelLayout("Tracker", "Layout_FurnitureVaultScene", "characterA").offsetX == 600,
                    "Same-schema preparation must preserve vault positions")
                assert(addon.GetPanelLayout("Currency", "Layout_NoScene").offsetX == -44.25)
                assert(not pcall(addon.GetPanelSettings, "FuturePanel"))
                assert(not pcall(addon.GetPanelLayout, "Tracker", "Layout_BankScene", ""))
                assert(not pcall(addon.SavePanelLayout, "Tracker", "Layout_BankScene", "characterC", 1, nil))

                assert(profile.PanelSettings.Tracker.Layout_Custom.retain)
            end,
        },
        {
            name = "Malformed schema-11 scenes abort every account migration without mutation",
            run = function()
                local malformedTrees = {
                    { Tracker = { Layout_FurnitureVaultScene = { characterA = { offsetX = 10 } } } },
                    { Tracker = { Layout_BankScene = { characterA = { offsetX = 10 } } } },
                    { Tracker = { Layout_BankScene = { [42] = { offsetX = 10, offsetY = 20 } } } },
                    { Tracker = { Layout_SettingsScene = { characterA = { offsetX = math.huge, offsetY = 20 } } } },
                    { Currency = { Layout_NoScene = { offsetX = math.huge, offsetY = 20 } } },
                    { ["capacity:bag"] = { Layout_NoScene = { offsetX = -1, offsetY = 20 } } },
                    { Tracker = false },
                }
                for caseIndex, panelSettings in ipairs(malformedTrees) do
                    local legacy = {
                        version = 10, itemListInitialized = true, trackedRules = {}, trackerOffsetX = 75,
                    }
                    local invalid = {
                        version = 11, itemListInitialized = true, trackedRules = {},
                        PanelSettings = panelSettings,
                    }
                    local saved = { Default = { account = {
                        ["$AccountWide"] = legacy, inactive = invalid,
                    } } }
                    local addon = LoadAddon(saved)
                    local before = addon.CopySavedValue(saved)
                    local ok = pcall(addon.PrepareSavedVariables)
                    assert(not ok and LibTimsUtilities.ValuesEqual(saved, before),
                        "Malformed layout case " .. tostring(caseIndex)
                            .. " must not partially publish another profile's schema migration")
                end
            end,
        },
        {
            name = "Schema boundary rejects overlapping old and new panel fields without mutation",
            run = function()
                for _, fixture in ipairs({
                    { version = 10, itemListInitialized = true, trackedRules = {}, trackerOffsetX = 12,
                        PanelSettings = { FuturePanel = { preserve = true } } },
                    { version = 11, itemListInitialized = true, trackedRules = {}, trackerOffsetX = 12 },
                }) do
                    local saved = { Default = { account = { ["$AccountWide"] = fixture } } }
                    local addon = LoadAddon(saved)
                    local before = addon.CopySavedValue(saved)
                    assert(not pcall(addon.PrepareSavedVariables)
                        and LibTimsUtilities.ValuesEqual(saved, before),
                        "A schema collision must not overwrite data or partially publish a migration")
                end
            end,
        },
        {
            name = "Built-in names colliding with current or future virtual groups stop before saved data changes",
            run = function()
                for _, fixture in ipairs({
                    { virtualKey = "miscellaneous", name = "Miscellaneous", builtInKey = "new_miscellaneous" },
                    { virtualKey = "future_virtual", name = "Future Virtual Group", builtInKey = "new_future_group" },
                }) do
                    local profile = { version = 11, itemListInitialized = true, trackedRules = {} }
                    local saved = { Default = { account = { ["$AccountWide"] = profile } } }
                    local addon, calls = LoadAddon(saved)
                    local function Rule(displayName, isVirtual)
                        return {
                            displayName = displayName, isVirtual = isVirtual,
                            patterns = {}, display = {
                                show = true, notify = false, bank = false, group = true,
                                isExpanded = true, isHidden = false,
                            },
                        }
                    end
                    addon.preLoadedRulesets = {
                        [fixture.virtualKey] = Rule(fixture.name, true),
                        [fixture.builtInKey] = Rule(fixture.name, false),
                    }
                    local before = addon.CopySavedValue(saved)
                    AssertStopped(addon, calls, "collides with virtual group")
                    assert(LibTimsUtilities.ValuesEqual(saved, before) and profile.version == 11,
                        "A built-in/virtual name conflict must not alter any saved data or version")
                end
            end,
        },
        {
            name = "Schema 11 repairs exact-name collisions in all initialized profiles",
            run = function()
                local addon = LoadAddon(nil)
                addon.preLoadedRulesets = {
                    furniture_materials = {
                        displayName = "Furniture Materials",
                        patterns = { "Mundane Rune", "Heartwood", "Regulus", "Bast", "Clean Pelt",
                            "Alchemical Resin", "Decorative Wax", "Ochre" },
                        display = {
                        show = false, notify = false, bank = false, group = true,
                            isExpanded = true, isHidden = false,
                        },
                    },
                    miscellaneous = {
                        displayName = "Miscellaneous", patterns = {},
                        isVirtual = true,
                        display = {
                            show = true, notify = false, bank = false, group = true,
                            isExpanded = true, isHidden = false,
                        },
                    },
                }
                local function Profile(useCharacter)
                    return {
                        version = 11, itemListInitialized = true, useCharacterItemList = useCharacter,
                        trackedRules = NewCollisionRules(), autoCategoryOrder = NewCollisionOrder(),
                    }
                end
                local account = Profile(false)
                local character = Profile(true)
                local inactive = Profile(true)
                local otherAccount = Profile(false)
                local caseOnly = {
                    version = 11, itemListInitialized = true,
                    trackedRules = { uppercase_collision = {
                        displayName = "FURNITURE MATERIALS", patterns = { "leave me unchanged" },
                    } },
                }
                local caseOnlyRules = addon.CopySavedValue(caseOnly.trackedRules)
                local saved = { Default = {
                    account = { ["$AccountWide"] = account, character = character, inactive = inactive, caseOnly = caseOnly },
                    other = { ["$AccountWide"] = otherAccount },
                } }
                _G[addon.SettingsName] = saved
                addon.PrepareSavedVariables()
                assert(account.version == 17 and character.version == 17 and inactive.version == 17
                    and otherAccount.version == 17 and caseOnly.version == 17)
                for _, profile in ipairs({ account, character, inactive, otherAccount }) do
                    local rules = profile.trackedRules
                    local promoted = rules.furniture_materials
                    assert(promoted and promoted.displayName == nil and promoted.autoCategoryEnabled == true
                        and rules.custom_collision == nil and rules.uppercase_collision.displayName == "FURNITURE MATERIALS"
                        and rules.custom_miscellaneous.displayName == "Miscellaneous"
                        and rules.custom_miscellaneous.patterns[1] == "custom miscellaneous item")
                    assert(table.concat(promoted.addedPatterns, ",") == "*test item *"
                        and table.concat(promoted.removedPatterns, ",") ==
                            "Alchemical Resin,Bast,Clean Pelt,Decorative Wax,Heartwood,Ochre,Regulus")
                    local resolved = addon.GetRuntimeRules(rules).furniture_materials
                    assert(table.concat(resolved.patterns, ",") == "*test item *,Mundane Rune")
                    assert(resolved.display.notifyChat and resolved.display.notifyHud
                        and not resolved.display.showBackpack and resolved.display.showBank
                        and not resolved.display.group and not resolved.display.isExpanded
                        and resolved.display.isHidden == false)
                    local order = profile.autoCategoryOrder.contexts.backpack
                    assert(table.concat(order.display, ",")
                            == "ic:furniture_materials,ic:custom_miscellaneous,ic:__ic_other"
                        and table.concat(order.matching, ",")
                            == "ic:furniture_materials,ic:custom_miscellaneous")
                    assert(order.hidden["ic:furniture_materials"] == true
                        and order.hidden["ic:custom_collision"] == nil
                        and order.displayPositions["ic:furniture_materials"] == 7
                        and order.displayPositions["ic:custom_collision"] == nil
                        and order.displayPositions["ic:custom_miscellaneous"] == 4)
                end
                assert(LibTimsUtilities.ValuesEqual(caseOnly.trackedRules, caseOnlyRules)
                    and caseOnly.trackedRules.uppercase_collision.displayName == "FURNITURE MATERIALS")
            end,
        },
        {
            name = "Collision promotion keeps the custom order position when the built-in reference comes first",
            run = function()
                local addon = LoadAddon(nil)
                addon.preLoadedRulesets = {
                    furniture_materials = {
                        displayName = "Furniture Materials",
                        patterns = { "Mundane Rune", "Heartwood" },
                        display = {
                            show = false, notify = false, bank = false, group = true,
                            isExpanded = true, isHidden = false,
                        },
                    },
                }
                local profile = {
                    version = 11, itemListInitialized = true, useCharacterItemList = false,
                    trackedRules = NewCollisionRules(), autoCategoryOrder = NewCollisionOrder(),
                }
                local order = profile.autoCategoryOrder.contexts.backpack
                order.display = {
                    "ic:custom_miscellaneous", "ic:furniture_materials", "ic:custom_collision", "ic:__ic_other",
                }
                order.matching = {
                    "ic:custom_miscellaneous", "ic:furniture_materials", "ic:custom_collision",
                }
                profile.autoCategoryOrder.contexts.bank = {
                    display = { "ic:furniture_materials" },
                    matching = { "ic:furniture_materials" },
                    hidden = { ["ic:furniture_materials"] = false },
                    displayPositions = { ["ic:furniture_materials"] = 9 },
                }
                profile.autoCategoryOrder.contexts.guild_bank = {
                    display = { "ic:custom_collision" },
                    matching = { "ic:custom_collision" },
                    hidden = { ["ic:custom_collision"] = false },
                    displayPositions = { ["ic:custom_collision"] = 11 },
                }
                _G[addon.SettingsName] = {
                    Default = { account = { ["$AccountWide"] = profile } },
                }

                addon.PrepareSavedVariables()

                local promotedOrder = profile.autoCategoryOrder.contexts.backpack
                local displayed = table.concat(promotedOrder.display, ",")
                local matching = table.concat(promotedOrder.matching, ",")
                assert(displayed == "ic:custom_miscellaneous,ic:furniture_materials,ic:__ic_other"
                    and matching == "ic:custom_miscellaneous,ic:furniture_materials",
                    "Unexpected remapped order: display=" .. displayed .. "; matching=" .. matching)
                assert(promotedOrder.hidden["ic:furniture_materials"] == true
                    and promotedOrder.hidden["ic:custom_collision"] == nil
                    and promotedOrder.displayPositions["ic:furniture_materials"] == 7
                    and promotedOrder.displayPositions["ic:custom_collision"] == nil)
                local targetOnly = profile.autoCategoryOrder.contexts.bank
                assert(targetOnly.hidden["ic:furniture_materials"] == false
                    and targetOnly.displayPositions["ic:furniture_materials"] == 9)
                local sourceOnly = profile.autoCategoryOrder.contexts.guild_bank
                assert(sourceOnly.hidden["ic:furniture_materials"] == false
                    and sourceOnly.hidden["ic:custom_collision"] == nil
                    and sourceOnly.displayPositions["ic:furniture_materials"] == 11
                    and sourceOnly.displayPositions["ic:custom_collision"] == nil)
            end,
        },
        {
            name = "Ambiguous exact-name collisions fail before publishing any profile migration",
            run = function()
                local addon = LoadAddon(nil)
                addon.preLoadedRulesets = {
                    furniture_materials = {
                        displayName = "Furniture Materials",
                        patterns = { "Mundane Rune", "Heartwood" },
                        display = {
                            show = false, notify = false, bank = false, group = true,
                            isExpanded = true, isHidden = false,
                        },
                    },
                    miscellaneous = {
                        displayName = "Miscellaneous", patterns = {},
                        isVirtual = true,
                        display = {
                            show = true, notify = false, bank = false, group = true,
                            isExpanded = true, isHidden = false,
                        },
                    },
                }
                local colliding = {
                    version = 11, itemListInitialized = true,
                    trackedRules = NewCollisionRules(), autoCategoryOrder = NewCollisionOrder(),
                }
                colliding.trackedRules.second_collision = {
                    displayName = "Furniture Materials", patterns = { "second" },
                }
                local other = {
                    version = 11, itemListInitialized = true,
                    trackedRules = NewCollisionRules(), autoCategoryOrder = NewCollisionOrder(),
                }
                local savedRules, savedOrder = colliding.trackedRules, colliding.autoCategoryOrder
                local otherRules, otherOrder = other.trackedRules, other.autoCategoryOrder
                _G[addon.SettingsName] = { Default = { account = {
                    ["$AccountWide"] = colliding, inactive = other,
                } } }
                local ok, failure = pcall(addon.PrepareSavedVariables)
                assert(not ok and tostring(failure):find("multiple custom groups named Furniture Materials", 1, true))
                assert(colliding.version == 11 and colliding.trackedRules == savedRules
                    and colliding.autoCategoryOrder == savedOrder and other.version == 11
                    and other.trackedRules == otherRules and other.autoCategoryOrder == otherOrder)
            end,
        },
        {
            name = "Guild-bank partial withdrawal setting defaults on and validates saved booleans before constructors",
            run = function()
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = { version = 11 } } } })
                calls.initialize()
                assert(addon.accountWide.guildBankPartialWithdrawEnabled == true)

                local disabledAddon, disabledCalls = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = { version = 11, guildBankPartialWithdrawEnabled = false },
                } } })
                disabledCalls.initialize()
                assert(disabledAddon.accountWide.guildBankPartialWithdrawEnabled == false)

                local invalidAddon, invalidCalls = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = { version = 11, guildBankPartialWithdrawEnabled = "yes" },
                } } })
                AssertStopped(invalidAddon, invalidCalls, "guildBankPartialWithdrawEnabled must be boolean")
            end,
        },
        {
            name = "Schema 11 upgrades every supported source and preserves settings on unused character stubs",
            run = function()
                for version = 1, 9 do
                    local account = { version = version, trackerOffsetX = 87, trackedRules = { shared = {} },
                        currencyPreferences = { [1] = { showCompact = false } } }
                    local active = { version = version, useCharacterItemList = true,
                        trackedRules = { personal = {} }, trackerOffsetY = 63 }
                    local unused = { version = version, useCharacterItemList = false,
                        trackedRules = { discarded = {} }, trackerOffsetX = 91, unrelated = "keep" }
                    local addon = LoadAddon({ Default = { account = {
                        ["$AccountWide"] = account, character = active, unused = unused,
                    } } })
                    addon.PrepareSavedVariables()
                    assert(account.version == 17 and active.version == 17 and unused.version == 17)
                    assert(active.itemListInitialized and active.trackedRules.personal
                        and active.PanelSettings.Tracker.Layout_NoScene.offsetX == 87
                        and active.PanelSettings.Tracker.Layout_NoScene.offsetY == 63)
                    assert(active.PanelSettings.Currency.currencyPreferences ~= account.PanelSettings.Currency.currencyPreferences
                        and active.PanelSettings.Currency.currencyPreferences[1]
                            ~= account.PanelSettings.Currency.currencyPreferences[1])
                    assert(unused.trackedRules == nil and unused.trackerOffsetX == nil
                        and unused.PanelSettings.Tracker.Layout_NoScene.offsetX == 91
                        and unused.itemListInitialized == false and unused.unrelated == "keep")
                    unused.itemListInitialized, unused.trackedRules, unused.trackedItems = true, { retained = {} }, {}
                    unused.PanelSettings.Tracker.Layout_NoScene.offsetX = 92
                    addon.PrepareSavedVariables()
                    assert(unused.itemListInitialized and unused.trackedRules.retained
                        and unused.PanelSettings.Tracker.Layout_NoScene.offsetX == 92,
                        "A later reload must retain initialized inactive schema-11 content")
                end
            end,
        },
        {
            name = "Full profile first-use copy and later resume preserve account-only controls and isolation",
            run = function()
                local account = { version = 9, trackedRules = { shared = {} }, trackerOffsetX = 72,
                    bankItemDelay = 321, autoCategoryIntegrationEnabled = false,
                    currencyPreferences = { [1] = { locations = { [1] = { hidden = true } } } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                calls.initialize()
                addon.SetUseCharacterItemList(true)
                local character = addon.character
                assert(character.itemListInitialized
                    and character.PanelSettings.Tracker.Layout_NoScene.offsetX == 72
                    and character.bankItemDelay == nil and character.autoCategoryIntegrationEnabled == nil)
                character.PanelSettings.Tracker.Layout_NoScene.offsetX = 99
                character.PanelSettings.Currency.currencyPreferences[1].locations[1].hidden = false
                addon.SetUseCharacterItemList(false)
                assert(addon.GetSettingsProfile() == account
                    and account.PanelSettings.Tracker.Layout_NoScene.offsetX == 72
                    and account.PanelSettings.Currency.currencyPreferences[1].locations[1].hidden)
                account.PanelSettings.Tracker.Layout_NoScene.offsetX = 120
                addon.SetUseCharacterItemList(true)
                assert(addon.GetSettingsProfile() == character
                    and character.PanelSettings.Tracker.Layout_NoScene.offsetX == 99
                    and character.PanelSettings.Currency.currencyPreferences[1].locations[1].hidden == false)
                assert(account.bankItemDelay == 321 and account.autoCategoryIntegrationEnabled == false)
            end,
        },
        {
            name = "Malformed inactive full-profile preferences abort every migration before constructors",
            run = function()
                for _, bad in ipairs({
                    { currencyPreferences = { [1] = { locations = { [1] = { hidden = "yes" } } } } },
                    { progressBarPreferences = { ["capacity:bag"] = { warningThreshold = 2 } } },
                    { progressBarAlertColors = { warning = { r = 2, g = 0, b = 0, a = 1 } } },
                    { trackerOffsetX = 0 / 0 },
                }) do
                    local account = { version = 1, trackedRules = { builtin = { patterns = { "b" } } } }
                    bad.version, bad.itemListInitialized = 10, true
                    local saved = { Default = { account = { ["$AccountWide"] = account, inactive = bad } } }
                    local addon, calls = LoadAddon(saved)
                    local rules = account.trackedRules
                    AssertStopped(addon, calls)
                    assert(account.version == 1 and account.trackedRules == rules
                        and rules.builtin.patterns[1] == "b" and bad.version == 10)
                end
            end,
        },
        {
            name = "Actual schema-9 build rejects schema-10 full profiles in every location without mutation",
            run = function()
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local profile = { version = 10, itemListInitialized = true, trackerOffsetX = 83,
                        currencyPreferences = { [1] = { showCompact = false } }, trackedRules = { keep = {} } }
                    local saved = { Default = { account = {} } }
                    if location == "otherAccount" then
                        saved.Default.other = { inactive = profile }
                    else
                        saved.Default.account[location] = profile
                    end
                    local addon, calls = LoadAddon(saved)
                    local before, equal = addon.CopySavedValue(saved), LibTimsUtilities.ValuesEqual
                    assert(loadstring(Schema9InitSource))()
                    assert(loadstring(Schema9ConstantsSource))()
                    assert(loadstring(Schema9DatabaseSource))()
                    local old = InventoryCompanion
                    _G[old.SettingsName] = saved
                    assert(old.SettingsVersion == 9)
                    local ok, message = pcall(old.PrepareSavedVariables)
                    assert(not ok and tostring(message):find("supports version 9", 1, true))
                    assert(calls.constructors == 0 and equal(saved, before),
                        "Downgrade refusal must leave the entire saved tree unchanged")
                end
            end,
        },
        {
            name = "Schema 9 migrates all profiles non-destructively and preserves moved Other on reload",
            run = function()
                local function Profile()
                    return {
                        version = 8, unrelated = { keep = true }, useCharacterItemList = true,
                        trackedRules = {
                            custom = { autoCategoryEnabled = true, addedPatterns = { "*" } },
                            dormant = { displayName = "Dormant", display = { notifyChat = true } },
                        },
                        autoCategoryOrder = { contexts = { bank = {
                            display = { "ic:custom", "ac:Sets", "ac:Maps" },
                            matching = { "ac:Sets", "ic:custom", "ac:Maps" },
                            hidden = { ["ac:Maps"] = true }, displayPositions = { ["ac:Maps"] = 2 },
                        } } },
                    }
                end
                local account, character, inactive = Profile(), Profile(), Profile()
                local addon, calls = LoadAddon({ Default = {
                    account = { ["$AccountWide"] = account, character = character },
                    other = { inactive = inactive },
                } })
                local rules, unrelated = addon.CopySavedValue(account.trackedRules),
                    addon.CopySavedValue(account.unrelated)
                addon.PrepareSavedVariables()
                assert(calls.constructors == 0 and LibTimsUtilities.ValuesEqual(account.trackedRules, rules)
                    and LibTimsUtilities.ValuesEqual(account.unrelated, unrelated))
                for _, profile in ipairs({ account, character, inactive }) do
                    assert(profile.version == 17)
                    for _, context in ipairs(addon.AutoCategoryIntegration.GetContexts()) do
                        local order = profile.autoCategoryOrder.contexts[context.key]
                        assert(not order.hidden["ic:custom"] and order.hidden["ic:dormant"] and order.hidden["ic:builtin"])
                        assert(order.display[1] == "ic:custom")
                        assert(order.display[#order.display] == "ic:dormant"
                            and order.matching[#order.matching] == "ic:dormant")
                    end
                    local bank = profile.autoCategoryOrder.contexts.bank
                    assert(table.concat(bank.display, ",") ==
                        "ic:custom,ac:Sets,ic:__ic_other,ac:Maps,ic:builtin,ic:dormant")
                    assert(table.concat(bank.matching, ",") ==
                        "ac:Sets,ic:custom,ac:Maps,ic:builtin,ic:dormant")
                    assert(bank.hidden["ac:Maps"] and bank.displayPositions["ac:Maps"] == 2)
                end
                local bank = account.autoCategoryOrder.contexts.bank
                table.remove(bank.display, 3)
                table.insert(bank.display, 1, "ic:__ic_other")
                bank.hidden["ic:custom"] = true
                addon.PrepareSavedVariables()
                assert(account.autoCategoryOrder.contexts.bank.display[1] == "ic:__ic_other"
                    and account.autoCategoryOrder.contexts.bank.hidden["ic:custom"])
                calls.initialize()
                assert(addon.state.isLoaded and LibTimsUtilities.ValuesEqual(account.trackedRules, rules))
            end,
        },
        {
            name = "Actual schema 4 through 8 builds reject schema 9 before constructors or migration",
            run = function()
                for _, sources in ipairs({
                    { LegacySavedVariablesInitSource, LegacySavedVariablesConstantsSource, LegacySavedVariablesDatabaseSource, 4 },
                    { Schema5InitSource, SavedVariablesConstantsSource, Schema5DatabaseSource, 5 },
                    { Schema6InitSource, Schema6ConstantsSource, Schema6DatabaseSource, 6 },
                    { Schema7InitSource, Schema7ConstantsSource, Schema7DatabaseSource, 7 },
                    { Schema8InitSource, Schema8ConstantsSource, Schema8DatabaseSource, 8 },
                }) do
                    for _, location in ipairs({ "$AccountWide", "character", "inactive", "otherAccount" }) do
                        local order = { contexts = { backpack = {
                            display = { "ic:__ic_other", "ac:Maps", "ic:custom" }, matching = { "ac:Maps", "ic:custom" },
                            hidden = { ["ac:Maps"] = true, ["ic:custom"] = true }, displayPositions = { ["ac:Maps"] = 4 },
                        } } }
                        local future = { version = 9, trackedRules = { custom = {} },
                            autoCategoryOrder = order, itemListInitialized = true }
                        local legacy = { version = 1, trackedRules = { builtin = { patterns = { "Keep*" } } } }
                        local saved = { Default = { account = { legacy = legacy } } }
                        if location == "otherAccount" then saved.Default.other = { character = future }
                        else saved.Default.account[location] = future end
                        local _, calls = LoadAddon(saved)
                        assert(loadstring(sources[1]))()
                        local old = InventoryCompanion
                        assert(loadstring(sources[2]))()
                        assert(loadstring(sources[3]))()
                        assert(old.SettingsVersion == sources[4])
                        local ok, message = pcall(old.PrepareSavedVariables)
                        assert(not ok and tostring(message):find("supports version " .. sources[4], 1, true))
                        assert(calls.constructors == 0 and future.version == 9 and future.autoCategoryOrder == order)
                        assert(order.contexts.backpack.hidden["ac:Maps"] and order.contexts.backpack.displayPositions["ac:Maps"] == 4)
                        assert(order.contexts.backpack.hidden["ic:custom"]
                            and order.contexts.backpack.display[1] == "ic:__ic_other")
                        assert(legacy.version == 1 and legacy.trackedRules.builtin.patterns[1] == "Keep*")
                    end
                end
            end,
        },
        {
            name = "The upgrade isolates invalid exclusions and remembered positions",
            run = function()
                local valid = { version = 7, trackedRules = { custom = {} }, unrelated = { keep = true } }
                for _, bad in ipairs({
                    { hidden = "bad" }, { hidden = { ["ic:missing"] = true } },
                    { hidden = { ["ac:Maps"] = 1 } }, { displayPositions = { ["ac:Maps"] = 0 } },
                    { displayPositions = { ["ic:missing"] = 2 } }, { displayPositions = { ["ac:Maps"] = math.huge } },
                    { hidden = { ["ic:__ic_other"] = true } },
                    { matching = { "ic:__ic_other" } },
                    { display = { "ic:__ic_other", "ic:__ic_other" } },
                }) do
                    bad.display, bad.matching = bad.display or {}, bad.matching or {}
                    local broken = { version = 7, useCharacterItemList = true, trackedRules = { custom = {} },
                        autoCategoryOrder = { contexts = { backpack = bad } } }
                    local order = broken.autoCategoryOrder
                    local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = valid },
                        other = { inactive = broken } } })
                    addon.PrepareSavedVariables()
                    assert(addon.AutoCategoryIntegration.IsFaulted() and calls.constructors == 0)
                    assert(broken.autoCategoryOrder == order and order.contexts.backpack == bad)
                    assert(broken.version == 17 and valid.version == 17 and valid.unrelated.keep)
                end
            end,
        },
        {
            name = "First-time IC scope switches copy complete profiles once and preserve initialized destinations",
            run = function()
                for _, characterSource in ipairs({ false }) do
                    local source = {
                        version = 7, trackedRules = { custom = { autoCategoryEnabled = true, addedPatterns = { "*" },
                            display = { notify = true, notifyChat = false, notifyHud = true, showBackpack = false, showBank = true } } },
                        trackedItems = { [10] = { link = "item", display = { isExpanded = false, notifyHud = true }, extra = "keep" } },
                        autoCategoryIntegrationEnabled = true, autoCategorySetupComplete = true,
                        autoCategoryOrder = { contexts = { backpack = {
                            display = { "ic:custom", "ac:Maps" }, matching = { "ic:custom", "ac:Maps" },
                            hidden = { ["ac:Maps"] = true }, displayPositions = { ["ac:Maps"] = 4 },
                        } } },
                    }
                    local account = {}
                    if characterSource then
                        source.useCharacterItemList = true
                        account.character = source
                    else
                        account["$AccountWide"] = source
                    end
                    local addon, calls = LoadAddon({ Default = { account = account } })
                    calls.initialize()
                    local sourceProfile = addon.GetSettingsProfile()
                    local destination = characterSource and addon.accountWide or addon.character
                    destination.unrelated = "preserved"
                    addon.SetUseCharacterItemList(not characterSource)
                    assert(addon.GetSettingsProfile() == destination and destination.itemListInitialized)
                    assert(destination.trackedRules.custom.autoCategoryEnabled and destination.autoCategorySetupComplete)
                    local display = addon.GetRuntimeRules().custom.display
                    assert(display.notifyChat == false and display.notifyHud == true)
                    assert(destination.trackedItems[10].display.isExpanded == false
                        and destination.trackedItems[10].extra == "keep" and destination.unrelated == "preserved")
                    local order = destination.autoCategoryOrder.contexts.backpack
                    assert(order.hidden["ac:Maps"] and order.displayPositions["ac:Maps"] == 4)
                    order.hidden["ac:Maps"] = nil
                    destination.trackedRules.custom.addedPatterns[1] = "changed"
                    assert(sourceProfile.autoCategoryOrder.contexts.backpack.hidden["ac:Maps"]
                        and sourceProfile.trackedRules.custom.addedPatterns[1] == "*")
                    addon.SetUseCharacterItemList(characterSource)
                    addon.SetUseCharacterItemList(not characterSource)
                    assert(destination.trackedRules.custom.addedPatterns[1] == "changed",
                        "Switching back must not copy over an initialized destination")
                end
                local addon, calls = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = { version = 7, trackedRules = { source = {} } },
                    character = { version = 7, trackedRules = { destination = {} }, useCharacterItemList = false },
                } } })
                calls.initialize()
                addon.SetUseCharacterItemList(true)
                assert(addon.character.trackedRules.source and not addon.character.trackedRules.destination
                    and addon.character.autoCategorySetupComplete == nil,
                    "This release clears unused account-mode character content before first-use copying")
            end,
        },
        {
            name = "AutoCategory saved-data slash test requests confirmation for mutations and verifies directly",
            run = function()
                local addon = LoadAddon(nil)
                local injected, removed, verified = 0, 0, 0
                local scenarios = {}
                addon.AutoCategoryIntegration.ShowTestMutation = function(action, scenario)
                    if action == "inject" then
                        injected = injected + 1
                        if scenario then scenarios[#scenarios + 1] = scenario end
                    else
                        assert(action == "remove")
                        removed = removed + 1
                    end
                end
                addon.AutoCategoryIntegration.InjectTestAssignment = function() error("Unconfirmed injection") end
                addon.AutoCategoryIntegration.RemoveTestAssignment = function() error("Unconfirmed removal") end
                addon.AutoCategoryIntegration.ShowTestVerification = function() verified = verified + 1 end
                SLASH_COMMANDS["/icactest"](" INJECT ")
                for index = 1, 4 do SLASH_COMMANDS["/icactest"]("inject" .. index) end
                SLASH_COMMANDS["/icactest"]("inject5")
                SLASH_COMMANDS["/icactest"]("remove")
                SLASH_COMMANDS["/icactest"]("verify")
                SLASH_COMMANDS["/icactest"]("")
                assert(injected == 5 and table.concat(scenarios, ",") == "1,2,3,4"
                    and removed == 1 and verified == 1)
            end,
        },
        {
            name = "Fresh logging defaults off and explicit enabled settings survive initialization",
            run = function()
                local addon, calls = LoadAddon(nil)
                assert(addon.Name == "InventoryCompanion"
                    and addon.SettingsName == "InventoryCompanion_SavedVariables")
                assert(addon.defaultsAccount.diagnosticLoggingEnabled == false)
                calls.initialize()
                assert(addon.accountWide.diagnosticLoggingEnabled == false)
                addon, calls = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = { version = 15, trackedRules = {},
                        diagnosticLoggingEnabled = true },
                } } })
                calls.initialize()
                assert(addon.accountWide.diagnosticLoggingEnabled == true,
                    "Changing a default must not disable an existing saved choice")
            end,
        },
        {
            name = "Schema 5 migration preserves configured profiles and leaves unused profiles ready for setup",
            run = function()
                local configured = { version = 5, trackedRules = { custom = { autoCategoryEnabled = true } },
                    autoCategoryIntegrationEnabled = true, unrelated = { keep = true } }
                local ordered = { version = 5, useCharacterItemList = true, trackedRules = { custom = {} }, autoCategoryOrder = { contexts = {
                    backpack = { display = { "ic:custom" }, matching = { "ic:custom" } },
                } } }
                local unused = { version = 5, trackedRules = {}, autoCategoryIntegrationEnabled = true,
                    autoCategoryOrder = { contexts = {
                        backpack = { display = { "ac:New" }, matching = { "ac:New" } },
                    } } }
                local addon = LoadAddon({ Default = { account = {
                    ["$AccountWide"] = configured, inactive = unused,
                }, other = { character = ordered } } })
                local rules = addon.CopySavedValue(configured.trackedRules)
                addon.PrepareSavedVariables()
                assert(configured.version == 17 and configured.autoCategorySetupComplete == true)
                assert(ordered.version == 17 and ordered.autoCategorySetupComplete == true)
                assert(LibTimsUtilities.ValuesEqual(configured.trackedRules, rules) and configured.unrelated.keep)
                assert(unused.version == 17 and unused.autoCategorySetupComplete == nil
                    and unused.autoCategoryOrder == nil and unused.itemListInitialized == false)
            end,
        },
        {
            name = "Malformed AutoCategory recovery log is rejected before SavedVariables constructors",
            run = function()
                local log = {
                    {
                        timestamp = 1793641920,
                        dateTime = "2026-11-02 17:52:00",
                        context = "backpack",
                        bagType = 1,
                        index = 4,
                        restored = true,
                        line = { icOwned = true, icRuleKey = "custom_missing" },
                    },
                }
                local profile = { version = 7, debug = { autoCategoryRemovedLines = log } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                local ok, message = pcall(calls.initialize)
                assert(not ok and tostring(message):find(".line must be an IC-owned assignment", 1, true))
                assert(calls.constructors == 0 and profile.version == 7
                    and profile.debug.autoCategoryRemovedLines == log,
                    "Malformed recovery data must stop before constructors and remain unchanged")
            end,
        },
        {
            name = "Actual schema-6 build rejects schema-7 list backups without mutation",
            run = function()
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local backup = {
                        formatVersion = 1, trackedRules = { custom = {} }, trackedItems = {},
                        autoCategoryOrder = { contexts = {} },
                    }
                    local profile = { version = 7, trackedRules = { keep = {} },
                        accountWideListBackup = backup, unrelated = { keep = true } }
                    local saved = { Default = { account = {} } }
                    if location == "otherAccount" then
                        saved.Default.other = { character = profile }
                    else
                        saved.Default.account[location] = profile
                    end
                    local _, calls = LoadAddon(saved)
                    assert(loadstring(Schema6InitSource))()
                    local old = InventoryCompanion
                    _G[old.SettingsName] = saved
                    assert(loadstring(Schema6ConstantsSource))()
                    assert(loadstring(Schema6DatabaseSource))()
                    assert(old.SettingsVersion == 6)
                    local ok, message = pcall(old.PrepareSavedVariables)
                    assert(not ok and tostring(message):find("supports version 6", 1, true))
                    assert(calls.constructors == 0 and profile.version == 7
                        and profile.accountWideListBackup == backup and profile.unrelated.keep,
                        "Schema-6 build must leave schema-7 saved data unchanged")
                end
            end,
        },
        {
            name = "Actual schema-5 build rejects schema-6 setup data before any mutation",
            run = function()
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local rules = { custom = { autoCategoryEnabled = true } }
                    local order = { contexts = {
                        backpack = { display = { "ic:custom" }, matching = { "ic:custom" } },
                    } }
                    local profile = { version = 6, trackedRules = rules, autoCategoryOrder = order,
                        autoCategorySetupComplete = true, unrelated = { keep = true } }
                    local saved = { Default = { account = {} } }
                    if location == "otherAccount" then
                        saved.Default.other = { character = profile }
                    else
                        saved.Default.account[location] = profile
                    end
                    local _, calls = LoadAddon(saved)
                    assert(loadstring(Schema5InitSource))()
                    local old = InventoryCompanion
                    _G[old.SettingsName] = saved
                    assert(loadstring(SavedVariablesConstantsSource))()
                    assert(loadstring(Schema5DatabaseSource))()
                    assert(old.SettingsVersion == 5)
                    local ok, message = pcall(old.PrepareSavedVariables)
                    assert(not ok and tostring(message):find("supports version 5", 1, true))
                    assert(calls.constructors == 0 and profile.version == 6 and profile.trackedRules == rules
                        and profile.autoCategoryOrder == order and profile.autoCategorySetupComplete
                        and profile.unrelated.keep)
                end
            end,
        },
        {
            name = "Version 2 upgrades every profile without rewriting saved settings before ZOS loading",
            run = function()
                local rules = { builtin = { display = { notify = true, notifyHud = false } } }
                local items = { [10] = { link = "item", display = { show = false, showBank = true }, keep = true } }
                local account = { version = 2, trackedRules = rules, trackedItems = items, keep = { value = 42 } }
                local inactive = { version = 2, trackedRules = {}, bankItemDelay = 456 }
                local other = { version = 2, trackedRules = {} }
                local saved = { Default = { account = { ["$AccountWide"] = account, inactive = inactive },
                    other = { ["$AccountWide"] = other } } }
                local addon, calls = LoadAddon(saved)
                local expectedRules, expectedItems = addon.CopySavedValue(rules), addon.CopySavedValue(items)
                addon.PrepareSavedVariables()
                assert(calls.constructors == 0, "Preparation must precede ZOS loading")
                for _, profile in ipairs({ account, inactive, other }) do
                    assert(profile.version == 17, "Inactive profiles and accounts must upgrade")
                end
                assert(LibTimsUtilities.ValuesEqual(account.trackedRules, expectedRules)
                    and LibTimsUtilities.ValuesEqual(account.trackedItems, expectedItems),
                    "Version-only migration must preserve saved tables")
                assert(rules.builtin.display.notify and rules.builtin.display.notifyHud == false)
                assert(items[10].display.show == false and items[10].display.showBank and items[10].keep)
                assert(account.keep.value == 42 and inactive.bankItemDelay == 456)
                calls.initialize()
                assert(addon.state.isLoaded and LibTimsUtilities.ValuesEqual(account.trackedItems, expectedItems)
                    and account.keep.value == 42,
                    "ZOS constructors must not erase upgraded profiles")
                local display = addon.ResolveItemDisplay(items[10].display)
                assert(not display.showBackpack and display.showBank, "Independent bank-only setting must survive")
            end,
        },
        {
            name = "Schema-4 build rejects schema 5 ordering before constructors without mutation",
            run = function()
                local rules = {
                    custom = {
                        display = { notifyChat = true, notifyHud = false },
                        autoCategoryEnabled = true,
                    },
                }
                local order = { contexts = {
                    backpack = { display = { "ic:custom" }, matching = { "ic:custom" } },
                } }
                local profile = {
                    version = 5,
                    trackedRules = rules,
                    autoCategoryIntegrationEnabled = true,
                    autoCategoryOrder = order,
                    keep = true,
                }
                for _, location in ipairs({ "$AccountWide", "inactive", "otherAccount" }) do
                    local saved = { Default = { account = {} } }
                    if location == "otherAccount" then
                        saved.Default.otherAccount = { ["$AccountWide"] = profile }
                    else
                        saved.Default.account[location] = profile
                    end
                    local _, calls = LoadAddon(saved)
                    assert(loadstring(LegacySavedVariablesInitSource))()
                    local old = InventoryCompanion
                    _G[old.SettingsName] = saved
                    assert(loadstring(LegacySavedVariablesConstantsSource))()
                    assert(loadstring(LegacySavedVariablesDatabaseSource))()
                    assert(old.SettingsVersion == 4, "Regression fixture must be the actual pre-feature build")
                    local ok, message = pcall(old.PrepareSavedVariables)
                    assert(not ok and tostring(message):find("supports version 4", 1, true),
                        "Schema-4 build must reject schema 5 before encountering new fields")
                    assert(calls.constructors == 0 and profile.version == 5 and profile.trackedRules == rules
                        and profile.trackedRules.custom.autoCategoryEnabled and profile.autoCategoryOrder == order and profile.keep,
                        "Older build must leave newer saved data untouched")
                end
            end,
        },
        {
            name = "Schema 3 migration initializes independent context orders without completing setup",
            run = function()
                local rules = { custom = { addedPatterns = { "Keep*" } } }
                local profile = { version = 3, trackedRules = rules, keep = { value = 7 } }
                local addon = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                local expectedRules = addon.CopySavedValue(rules)
                addon.PrepareSavedVariables()
                assert(profile.version == 17 and LibTimsUtilities.ValuesEqual(profile.trackedRules, expectedRules)
                    and profile.keep.value == 7)
                assert(profile.autoCategorySetupComplete == nil)
                assert(profile.autoCategoryIntegrationEnabled == nil and profile.autoCategoryOrder.contexts.backpack,
                    "Migration must initialize context order without enabling the integration")
                assert(profile.autoCategoryOrder.contexts.backpack.display[1] == "ic:__ic_other"
                    and profile.autoCategoryOrder.contexts.backpack.hidden["ic:custom"]
                    and profile.autoCategoryOrder.contexts.backpack.hidden["ic:builtin"])
            end,
        },
        {
            name = "The upgrade isolates unsafe schema 4 AutoCategory data",
            run = function()
                local rules = { custom = { autoCategoryEnabled = true, autoCategoryAnchor = "top", autoCategoryRank = 100 } }
                local order = { headingVisibility = { ["heading:test"] = false } }
                local profile = {
                    version = 4, trackedRules = rules, autoCategoryIntegrationEnabled = true,
                    autoCategoryInitialized = true, autoCategoryOrder = order, unrelated = { keep = true },
                }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                calls.initialize()
                assert(addon.state.isLoaded and calls.constructors == 2 and calls.modules == 10)
                assert(addon.AutoCategoryIntegration.IsFaulted() and not addon.GetAutoCategoryState().enabled)
                assert(calls.warnings[1]:find("WARNING", 1, true)
                    and calls.warnings[1]:find("cannot migrate safely", 1, true))
                assert(profile.version == 17 and LibTimsUtilities.ValuesEqual(profile.trackedRules, rules)
                    and profile.autoCategoryOrder == order and profile.unrelated.keep,
                    "Invalid integration settings must be preserved while core schema upgrades safely")
                assert(addon.GetRuntimeRules().custom, "Core rules must remain usable")
                local _, message = addon.AutoCategoryIntegration.GetStatus()
                assert(message:find("cannot migrate safely", 1, true))
                local reloaded, reloadCalls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                reloadCalls.initialize()
                assert(reloaded.state.isLoaded and reloaded.AutoCategoryIntegration.IsFaulted())
                assert(profile.autoCategoryOrder == order and LibTimsUtilities.ValuesEqual(profile.trackedRules, rules),
                    "Repeated startup must retain quarantined AutoCategory data")
            end,
        },
        {
            name = "The upgrade isolates malformed AutoCategory fields across profiles",
            run = function()
                local malformedProfiles = {
                    { version = 3, trackedRules = { bad = { autoCategoryEnabled = 1 } } },
                    { version = 3, trackedRules = { bad = { autoCategoryAnchor = "top" } } },
                    { version = 3, trackedRules = {
                        a = { autoCategoryAnchor = "top", autoCategoryRank = 100 },
                        b = { autoCategoryAnchor = "heading:x", autoCategoryRank = 100 },
                    } },
                    { version = 3, autoCategoryOrder = {
                        overrides = { unknown_context = { headings = {} } },
                    } },
                    { version = 3, autoCategoryOrder = {
                        headingVisibility = { ["heading:x"] = "hidden" },
                    } },
                    { version = 6, autoCategorySetupComplete = "yes" },
                }
                for _, broken in ipairs(malformedProfiles) do
                    broken.useCharacterItemList = true
                    local untouched = { version = 3, useCharacterItemList = true,
                        trackedRules = { keep = { addedPatterns = { "Keep*" } } } }
                    local saved = { Default = { account = { invalid = broken, untouched = untouched } } }
                    local addon, calls = LoadAddon(saved)
                    calls.initialize()
                    assert(addon.state.isLoaded and calls.constructors == 2)
                    assert(addon.AutoCategoryIntegration.IsFaulted())
                    assert(broken.version == 17 and untouched.version == 17
                        and untouched.trackedRules.keep.addedPatterns[1] == "Keep*",
                        "Integration errors must not erase unrelated profile data")
                end
            end,
        },
        {
            name = "Incompatible AutoCategory at load warns while core modules finish initializing",
            run = function()
                local previousAutoCategory = AutoCategory
                AutoCategory = {}
                local addon, calls = LoadAddon(nil)
                calls.initialize()
                AutoCategory = previousAutoCategory
                assert(addon.state.isLoaded and calls.constructors == 2 and calls.modules == 10)
                assert(addon.AutoCategoryIntegration.IsFaulted() and not addon.GetAutoCategoryState().enabled)
                assert(calls.warnings[1]:find("AutoCategory", 1, true)
                    and calls.warnings[1]:find("synchronization stopped", 1, true)
                    and calls.warnings[1]:find("IC Settings > Integrations > AutoCategory > Settings", 1, true))
                assert(addon.GetRuntimeRules().builtin)
            end,
        },
        {
            name = "Currency editor undo restores owned fields and preserves unrelated profile data",
            run = function()
                local saved = { Default = { account = { ["$AccountWide"] = {
                    version = 16, PanelSettings = { Currency = {
                        currencyPreferences = { [1] = { notify = true, locations = { [1] = { hidden = true } } } },
                        capacityPreferences = {},
                    } },
                } } } }
                local addon, calls = LoadAddon(saved)
                calls.initialize()
                addon.SeedCurrencyNotificationBaselines = function() end
                addon.RefreshCurrencyPanel = function() end
                local snapshot = addon.CaptureEditorState("currencies")
                local settings = addon.accountWide.PanelSettings.Currency
                settings.currencyPreferences[1].notifyChat = false
                settings.currencyPreferences[1].locations[1].hidden = nil
                settings.currencyPreferences[1].unrelated = "preserve"
                settings.currencyPreferences[2] = { notifyChat = true, notifyHud = false, notify = true }
                settings.currencyGridColumns = 2
                assert(addon.RestoreEditorState("currencies", snapshot))
                assert(settings.currencyPreferences[1].notifyChat and settings.currencyPreferences[1].notifyHud)
                assert(settings.currencyPreferences[1].locations[1].hidden)
                assert(settings.currencyPreferences[1].unrelated == "preserve")
                assert(settings.currencyPreferences[2] == nil and settings.currencyGridColumns == 2)
                assert(LibTimsUtilities.ValuesEqual(snapshot, addon.CaptureEditorState("currencies")))
            end,
        },
        {
            name = "Currency destination migration preserves every profile and rejects malformed pairs atomically",
            run = function()
                local account = {
                    version = 16,
                    PanelSettings = { Currency = {
                        currencyPreferences = { [1] = { notify = true, extra = "keep" } },
                        capacityPreferences = { bag = { notify = false } },
                    } },
                }
                local character = {
                    version = 16, itemListInitialized = true, useCharacterItemList = true,
                    PanelSettings = { Currency = {
                        currencyPreferences = { [2] = { notify = true, notifyChat = true, notifyHud = false } },
                    } },
                }
                local saved = { Default = { account = { ["$AccountWide"] = account, character = character } } }
                local addon = LoadAddon(saved)
                addon.PrepareSavedVariables()
                local currency = account.PanelSettings.Currency.currencyPreferences[1]
                local bag = account.PanelSettings.Currency.capacityPreferences.bag
                local other = character.PanelSettings.Currency.currencyPreferences[2]
                assert(currency.notifyChat and currency.notifyHud and currency.extra == "keep")
                assert(bag.notifyChat == false and bag.notifyHud == false)
                assert(other.notifyChat and other.notifyHud == false)
                assert(account.hideAllPanels == false)

                character.PanelSettings.Currency.currencyPreferences[2].notifyHud = nil
                local before = addon.CopySavedValue(saved)
                local ok = pcall(addon.PrepareSavedVariables)
                assert(not ok and LibTimsUtilities.ValuesEqual(saved, before),
                    "Malformed destinations must not partly migrate other profiles")
            end,
        },
        {
            name = "First-run defaults seed only a genuinely new installation",
            run = function()
                local previousMoney, previousTelVar, previousBank = CURT_MONEY, CURT_TELVAR_STONES, CURRENCY_LOCATION_BANK
                CURT_MONEY, CURT_TELVAR_STONES, CURRENCY_LOCATION_BANK = 1, 2, 3
                local ok, err = pcall(function()
                    local addon, calls = LoadAddon(nil)
                    for _, key in ipairs({ "motifs", "crafting_recipes", "rare_mats", "harvested_materials" }) do
                        addon.preLoadedRulesets[key] = addon.CopySavedValue(addon.preLoadedRulesets.builtin)
                    end
                    addon.GetCurrencyList = function() return { 1, 2, 4 } end
                    addon.ApplyFirstRunDefaults = calls.applyFirstRunDefaults
                    calls.initialize()
                    local rules = addon.GetRuntimeRules()
                    assert(rules.motifs.display.show and not rules.motifs.display.notify)
                    assert(rules.crafting_recipes.display.show and not rules.crafting_recipes.display.notify)
                    assert(not rules.rare_mats.display.show and rules.rare_mats.display.notifyChat
                        and rules.rare_mats.display.notifyHud)
                    assert(not rules.harvested_materials.display.show and rules.harvested_materials.display.notify)
                    assert(not rules.builtin.display.show and not rules.builtin.display.notify)
                    local panels = addon.accountWide.PanelSettings
                    assert(panels.Tracker.trackerMaxRows == 5 and not panels.Tracker.showEmptyTrackedItems)
                    assert(panels.Tracker.Layout_NoScene.offsetX == 257 and panels.Tracker.Layout_NoScene.offsetY == 67)
                    assert(panels.Currency.Layout_NoScene.offsetX == 261 and panels.Currency.Layout_NoScene.offsetY == 0)
                    assert(panels["capacity:bag"].Layout_NoScene.offsetY == 1054)
                    assert(panels["capacity:bank"].Layout_NoScene.offsetX == 244)
                    local prefs = panels.Currency.currencyPreferences
                    assert(prefs[1].notifyChat and not prefs[1].notifyHud)
                    assert(prefs[2].locations[3].hidden and prefs[4].showCompact == false)

                    local existing, existingCalls = LoadAddon({})
                    local seeded = false
                    existing.ApplyFirstRunDefaults = function() seeded = true end
                    existingCalls.initialize()
                    assert(not seeded and existing.state.isLoaded)
                end)
                CURT_MONEY, CURT_TELVAR_STONES, CURRENCY_LOCATION_BANK = previousMoney, previousTelVar, previousBank
                assert(ok, err)
            end,
        },
        {
            name = "Fresh installations initialize schema version 17",
            run = function()
                for _, fixture in ipairs({ {}, { Default = {} }, { Default = { account = {} } } }) do
                    local addon, calls = LoadAddon(fixture)
                    calls.initialize()
                    assert(addon.SettingsVersion == 17 and addon.accountWide.version == 17 and addon.character.version == 17)
                    assert(addon.accountWide.autoCategoryOrder.contexts.backpack
                        and addon.character.itemListInitialized == false and addon.character.trackedRules == nil)
                    assert(type(addon.accountWide.PanelSettings.Currency.summaryOrder) == "table")
                    assert(addon.state.isLoaded and calls.constructors == 2 and calls.modules == 10)
                end
                local addon, calls = LoadAddon(nil)
                calls.initialize()
                assert(addon.state.isLoaded and addon.accountWide.version == 17 and addon.character.version == 17)
            end,
        },
        {
            name = "Retired account-wide list backup command is not registered",
            run = function()
                local _, calls = LoadAddon(nil)
                calls.initialize()
                assert(SLASH_COMMANDS["/iclistbackup"] == nil)
            end,
        },
        {
            name = "Schema 17 removes retired list backups atomically across profiles",
            run = function()
                local account = { version = 16, trackedRules = {}, accountWideListBackup = "obsolete",
                    unrelated = { keep = true } }
                local character = { version = 15, trackedRules = {}, accountWideListBackup = { malformed = true } }
                local other = { version = 14, trackedRules = {}, accountWideListBackup = false }
                local inactive = { version = 1, accountWideListBackup = { arbitrary = true } }
                local saved = { Default = { account = { ["$AccountWide"] = account, character = character },
                    otherAccount = { ["$AccountWide"] = other, inactive = inactive } } }
                local addon, calls = LoadAddon(saved)
                local newAccountWide = ZO_SavedVars.NewAccountWide
                ZO_SavedVars.NewAccountWide = function(...)
                    assert(account.accountWideListBackup == nil and character.accountWideListBackup == nil
                        and other.accountWideListBackup == nil and inactive.accountWideListBackup == nil,
                        "Retired data must be removed from every profile before constructors")
                    return newAccountWide(...)
                end
                calls.initialize()
                assert(account.accountWideListBackup == nil and character.accountWideListBackup == nil
                    and other.accountWideListBackup == nil and inactive.accountWideListBackup == nil
                    and account.unrelated.keep)

                local first = { version = 16, trackedRules = {}, accountWideListBackup = { keep = true } }
                local invalid = { version = 16, trackedRules = false, accountWideListBackup = "obsolete" }
                local failing = { Default = { account = { ["$AccountWide"] = first, character = invalid } } }
                addon, calls = LoadAddon(failing)
                AssertStopped(addon, calls)
                assert(first.version == 16 and first.accountWideListBackup.keep
                    and invalid.version == 16 and invalid.accountWideListBackup == "obsolete")

                first = { version = 16, trackedRules = {}, accountWideListBackup = { keep = true } }
                invalid = { version = 16, itemListInitialized = true, trackedRules = {}, autoCategoryOrder = false }
                failing = { Default = { account = { ["$AccountWide"] = first, character = invalid } } }
                addon, calls = LoadAddon(failing)
                local failure
                addon.AutoCategoryIntegration.Fail = function(message) failure = message end
                calls.initialize()
                assert(tostring(failure):find(".autoCategoryOrder must be a table", 1, true)
                    and addon.state.isLoaded and first.version == 17 and invalid.version == 17
                    and invalid.autoCategoryOrder == false,
                    "Malformed AutoCategory data must stop only its integration, as in the 1.10.0 release")
            end,
        },
        {
            name = "Actual schema 16 release and DEV readers reject schema 17 in both globals without mutation",
            run = function()
                for _, reader in ipairs({ "release16", 16 }) do
                    for _, global in ipairs({
                        "InventoryCompanion_SavedVariables", "InventoryCompanion_SavedVariables_dev",
                    }) do
                        local saved = { Default = { account = {
                            ["$AccountWide"] = { version = 16, trackedRules = {}, unrelated = { keep = true } },
                            inactive = { version = 17, trackedRules = {
                                custom = { patterns = { "*" }, display = { displayMode = "headingOnly" } },
                            } },
                        } } }
                        local addon, calls = LoadAddon(saved, reader, reader == 16)
                        addon.SettingsName = global
                        _G[global] = saved
                        local before = addon.CopySavedValue(saved)
                        assert(addon.SettingsVersion == 16)
                        AssertStopped(addon, calls, "uses saved-variable version 17")
                        assert(LibTimsUtilities.ValuesEqual(saved, before),
                            "Older reader must reject schema 17 without changing either global")
                    end
                end
            end,
        },
        {
            name = "Actual older readers safely reject TTC conditions without changing profiles",
            run = function()
                for _, reader in ipairs({ "release16", 17 }) do
                    for _, filter in ipairs({ "ttcTrash", "ttcTreasure", "ttcJackpot", "ttcUnknown" }) do
                        local saved = { Default = { account = {
                            ["$AccountWide"] = { version = 17, trackedRules = {},
                                ttcIntegration = { state = "enabled", trashMaximum = 50, treasureMinimum = 1000,
                                    priceChoice = "suggested", unrelated = true } },
                            inactive = { version = 17, itemListInitialized = true, trackedRules = {
                                custom = { patterns = {}, itemFilters = { include = { { id = filter } }, exclude = {} } },
                            }, unrelated = { keep = true } },
                        } } }
                        local addon, calls = LoadAddon(saved, reader, reader == 17)
                        local before = addon.CopySavedValue(saved)
                        AssertStopped(addon, calls, reader == 17 and "unknown filter ID"
                            or "uses saved-variable version 17")
                        assert(LibTimsUtilities.ValuesEqual(saved, before),
                            "Older reader must reject TTC data before changing any profile")
                    end
                end
            end,
        },
        {
            name = "Actual earlier schema 17 DEV reader preserves TTC price choices without filter conditions",
            run = function()
                for _, choice in ipairs({ "suggestedUpper", "minimum", "maximum", "average", "saleAverage" }) do
                    local settings = { state = "suspended", priceChoice = choice,
                        trashMaximum = 35, treasureMinimum = 2000, jackpotMinimum = 123456, unrelated = "keep" }
                    local saved = { Default = { account = {
                        ["$AccountWide"] = { version = 17, trackedRules = {}, ttcIntegration = settings },
                        character = { version = 17, itemListInitialized = true, trackedRules = {},
                            useCharacterItemList = false },
                    } } }
                    local addon, calls = LoadAddon(saved, 17, true)
                    local before = addon.CopySavedValue(settings)
                    calls.initialize()
                    assert(LibTimsUtilities.ValuesEqual(settings, before),
                        "Earlier same-schema initialization must preserve TTC settings without TTC group filters")
                end
            end,
        },
        {
            name = "Schema 17 migrates group modes and rejects invalid saved modes atomically",
            run = function()
                local account = { version = 16, itemListInitialized = true, trackedRules = {
                    builtin = { display = { show = false } },
                    custom = { patterns = { "*" }, display = { group = false, notify = true } },
                    other = { patterns = { "other" }, display = { group = true } },
                }, unrelated = { keep = true } }
                local character = { version = 15, itemListInitialized = true, trackedRules = {
                    custom = { patterns = { "*" }, display = { group = false } },
                } }
                local saved = { Default = { account = { ["$AccountWide"] = account, character = character } } }
                local addon, calls = LoadAddon(saved)
                addon.preLoadedRulesets.builtin.display.group = false
                calls.initialize()
                assert(account.trackedRules.custom.display.group == nil
                    and account.trackedRules.custom.display.displayMode == "ungrouped"
                    and account.trackedRules.custom.display.notify == true and account.unrelated.keep)
                assert(character.trackedRules.custom.display.group == nil
                    and character.trackedRules.custom.display.displayMode == "ungrouped")
                local rules = addon.GetRuntimeRules()
                assert(rules.builtin.display.displayMode == "ungrouped"
                    and rules.custom.display.displayMode == "ungrouped"
                    and rules.other.display.displayMode == "grouped")
                addon.AutoCategoryIntegration.OnRuleMutation = function() end
                addon.SetRuleDisplayMode("custom", "headingOnly")
                assert(addon.GetRuntimeRules().custom.display.displayMode == "headingOnly"
                    and account.trackedRules.custom.display.group == nil)
                addon.SetRuleDisplayMode("custom", "grouped")
                assert(addon.GetRuntimeRules().custom.display.displayMode == "grouped")

                for _, display in ipairs({
                    { displayMode = "invalid" },
                    { displayMode = "grouped", group = true },
                    { group = false },
                }) do
                    local first = { version = 16, trackedRules = {}, accountWideListBackup = { keep = true } }
                    local invalid = { version = 17, trackedRules = { custom = { display = display } } }
                    local failing = { Default = { account = { ["$AccountWide"] = first, character = invalid } } }
                    addon, calls = LoadAddon(failing)
                    local before = addon.CopySavedValue(failing)
                    AssertStopped(addon, calls)
                    assert(LibTimsUtilities.ValuesEqual(failing, before), "Invalid modes must not change any profile")
                end
            end,
        },
        {
            name = "Schema 17 preserves grouping from every supported older schema",
            run = function()
                for _, version in ipairs({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 14, 15, 16 }) do
                    local account = { version = version, itemListInitialized = true, unrelated = "keep",
                        trackedRules = { custom = { patterns = { "*" }, display = { group = false } } } }
                    local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                    calls.initialize()
                    assert(account.version == 17 and account.unrelated == "keep"
                        and account.trackedRules.custom.display.group == nil
                        and addon.GetRuntimeRules().custom.display.displayMode == "ungrouped",
                        "Grouping must survive migration from schema " .. version)
                end
            end,
        },
        {
            name = "Schema 17 validates and preserves group presentation settings",
            run = function()
                local account = { version = 17, itemListInitialized = true, trackedRules = {
                    custom = { patterns = { "*" }, icon = "Custom/Icons/other.dds",
                        iconColor = { 0, 0.3, 1, 1 }, summary = { show = "both" } },
                } }
                local saved = { Default = { account = { ["$AccountWide"] = account } } }
                local addon, calls = LoadAddon(saved)
                calls.initialize()
                local rule = addon.GetActiveTrackedRules().custom
                assert(rule.icon == "Custom/Icons/other.dds" and rule.summary.show == "both"
                    and rule.iconColor[2] == 0.3)
                rule.iconColor[2], rule.summary.show = 0.7, "bag"
                assert(account.trackedRules.custom.iconColor[2] == 0.3
                    and account.trackedRules.custom.summary.show == "both")
                local color = { 1, 0.5, 0, 1 }
                addon.SetRuleIcon("custom", "Other/icon.dds", color)
                addon.SetRuleSummaryShow("custom", "bank")
                color[2] = 0
                assert(addon.GetRuntimeRules().custom.iconColor[2] == 0.5
                    and addon.GetRuntimeRules().custom.summary.show == "bank")
                addon.SetRuleIconAutomatic("custom", true)
                assert(account.trackedRules.custom.iconAutomatic == true
                    and addon.GetRuntimeRules().custom.iconAutomatic
                    and addon.GetActiveTrackedRules().custom.icon == "Other/icon.dds")
                addon, calls = LoadAddon(saved)
                calls.initialize()
                assert(addon.GetRuntimeRules().custom.iconAutomatic
                    and addon.GetRuntimeRules().custom.icon == "Other/icon.dds"
                    and addon.GetRuntimeRules().custom.iconColor[2] == 0.5)
                addon.SetRuleIcon("custom", "Other/icon.dds", { 1, 0.5, 0, 1 })
                assert(not addon.GetRuntimeRules().custom.iconAutomatic
                    and account.trackedRules.custom.iconAutomatic == nil)
                account.trackedRules.custom.iconAutomatic = false
                addon.InvalidateRuleCache()
                addon.ValidateSavedRuleProfiles()
                assert(not addon.GetRuntimeRules().custom.iconAutomatic)
                addon.SetRuleIcon("custom", nil, nil)
                account.trackedRules.custom.iconAutomatic = false
                addon.InvalidateRuleCache()
                addon.ValidateSavedRuleProfiles()
                assert(addon.GetRuntimeRules().custom.iconAutomatic)
                assert(not pcall(addon.SetRuleIconAutomatic, "custom", false))
                addon.SetRuleIcon("custom", "Other/icon.dds", { 1, 0.5, 0, 1 })
                addon.SetRuleSummaryShow("custom", nil)
                assert(addon.GetRuntimeRules().custom.summary == nil
                    and addon.GetRuntimeRules().custom.icon == "Other/icon.dds")
                local before = addon.CopySavedValue(account.trackedRules)
                assert(not pcall(addon.SetRuleIcon, "custom", "invalid", { 1, 1, 1, 1 })
                    and LibTimsUtilities.ValuesEqual(account.trackedRules, before))

                for _, presentation in ipairs({
                    { icon = "not-a-texture" },
                    { iconColor = { 0, 1, 1 } },
                    { iconColor = { 0, 1, 1, math.huge } },
                    { iconColor = { 0, 1, 1, 1, 1 } },
                    { iconAutomatic = "true" },
                    { summary = { show = "none" } },
                    { summary = { show = "bag", unknown = true } },
                }) do
                    local first = { version = 16, trackedRules = {}, accountWideListBackup = { keep = true } }
                    local invalid = { version = 17, trackedRules = { custom = presentation } }
                    local failing = { Default = { account = { ["$AccountWide"] = first, character = invalid } } }
                    addon, calls = LoadAddon(failing)
                    before = addon.CopySavedValue(failing)
                    AssertStopped(addon, calls)
                    assert(LibTimsUtilities.ValuesEqual(failing, before), "Invalid presentation must not change any profile")
                end
            end,
        },
        {
            name = "Schema 17 validates mixed Summary order without mutating rejected profiles",
            run = function()
                local order = { "currency:1", "group:custom", "capacity:bank", "capacity:bag" }
                local account = { version = 17, trackedRules = { custom = { patterns = { "*" } } },
                    PanelSettings = { Currency = { summaryOrder = order } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                calls.initialize()
                assert(LibTimsUtilities.ValuesEqual(account.PanelSettings.Currency.summaryOrder, order))
                for _, badOrder in ipairs({
                    { "currency:1", "currency:1" },
                    { [1] = "capacity:bag", [3] = "capacity:bank" },
                    { "currency:01" }, { "capacity:other" }, { "group:" }, { 1 },
                }) do
                    local first = { version = 16, trackedRules = {}, accountWideListBackup = { keep = true } }
                    local invalid = { version = 17, trackedRules = {},
                        PanelSettings = { Currency = { summaryOrder = badOrder } } }
                    local failing = { Default = { account = { ["$AccountWide"] = first, character = invalid } } }
                    addon, calls = LoadAddon(failing)
                    local before = addon.CopySavedValue(failing)
                    AssertStopped(addon, calls)
                    assert(LibTimsUtilities.ValuesEqual(failing, before), "Invalid Summary order must not change profiles")
                end
            end,
        },
        {
            name = "Schema 17 drops deleted groups from the Summary order and still loads",
            run = function()
                local account = { version = 17, trackedRules = { custom = { patterns = { "*" } } },
                    PanelSettings = { Currency = { summaryOrder = { "group:missing", "currency:1", "group:custom" } } } }
                local character = { version = 17, itemListInitialized = true, trackedRules = {},
                    PanelSettings = { Currency = { summaryOrder = { "capacity:bag", "group:custom", "group:builtin" } } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account, character = character } } })
                calls.initialize()
                assert(addon.state.isLoaded)
                assert(LibTimsUtilities.ValuesEqual(account.PanelSettings.Currency.summaryOrder, { "currency:1", "group:custom" }))
                assert(LibTimsUtilities.ValuesEqual(character.PanelSettings.Currency.summaryOrder, { "capacity:bag", "group:builtin" }))
            end,
        },
        {
            name = "Clear-overrides command removes custom groups from the Summary and AutoCategory orders",
            run = function()
                local account = { version = 17, itemListInitialized = true,
                    trackedRules = { custom = { patterns = { "*" } }, builtin = { displayName = "Renamed" } },
                    PanelSettings = { Currency = { summaryOrder = { "group:custom", "currency:1", "group:builtin" } } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                calls.initialize()
                assert(loadstring(SavedVariablesFCOSource))()
                addon.AutoCategoryIntegration.OnRuleMutation = function() end
                for _, method in ipairs({ "RefreshTrackedItemsEditor", "RefreshGroupsEditor",
                    "RefreshAutoCategoryEditor", "RefreshItemTrackerPanel" }) do addon[method] = function() end end
                account.autoCategoryOrder.contexts.backpack.display = { "ic:custom", "ic:builtin" }
                SLASH_COMMANDS["/icclearoverrides"]()
                assert(next(account.trackedRules) == nil)
                assert(LibTimsUtilities.ValuesEqual(account.PanelSettings.Currency.summaryOrder, { "currency:1", "group:builtin" }))
                assert(LibTimsUtilities.ValuesEqual(account.autoCategoryOrder.contexts.backpack.display, { "ic:builtin" }))
                for _, damaged in ipairs({ false, {}, { contexts = { backpack = { display = { "ic:one" } } } } }) do
                    account.trackedRules = { one = { patterns = { "*" } }, two = { patterns = { "*" } } }
                    account.autoCategoryOrder = damaged
                    SLASH_COMMANDS["/icclearoverrides"]()
                    assert(next(account.trackedRules) == nil, "A damaged AutoCategory order must not stop the command")
                end
            end,
        },
        {
            name = "Schema 17 collision promotion preserves group presentation and Summary position",
            run = function()
                local account = { version = 17, itemListInitialized = true, trackedRules = {
                    custom = { displayName = "Built-in", patterns = { "*test*" },
                        display = { displayMode = "headingOnly" }, icon = "Custom/icon.dds",
                        summary = { show = "bag" } },
                }, PanelSettings = { Currency = {
                    summaryOrder = { "group:builtin", "currency:1", "group:custom" },
                } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                calls.initialize()
                local rule = addon.GetRuntimeRules().builtin
                assert(account.trackedRules.custom == nil and rule.display.displayMode == "headingOnly"
                    and rule.icon == "Custom/icon.dds" and rule.summary.show == "bag")
                assert(LibTimsUtilities.ValuesEqual(account.PanelSettings.Currency.summaryOrder,
                    { "currency:1", "group:builtin" }))
            end,
        },
        {
            name = "Schema 17 group deletion and Undo restore Summary position without changing resources",
            run = function()
                local account = { version = 17, itemListInitialized = true, trackedRules = {
                    custom = { patterns = { "*" }, icon = "Custom/icon.dds", summary = { show = "bag" } },
                    other = { patterns = { "other" }, summary = { show = "bank" } },
                }, PanelSettings = { Currency = {
                    summaryOrder = { "currency:1", "group:custom", "capacity:bag", "group:other", "currency:2" },
                    currencyPreferences = { [1] = { notify = true } },
                } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                calls.initialize()
                addon.AutoCategoryIntegration.OnRuleMutation = function() end
                addon.AutoCategoryIntegration.IsEditorActive = function() return false end
                addon.RefreshItemTrackerPanel = function() end
                addon.RefreshCurrencyPanel = function() end
                local snapshot = addon.CaptureEditorState("groups")
                addon.DeleteCustomRule("custom")
                assert(account.trackedRules.custom == nil and LibTimsUtilities.ValuesEqual(
                    account.PanelSettings.Currency.summaryOrder,
                    { "currency:1", "capacity:bag", "group:other", "currency:2" }))
                account.PanelSettings.Currency.summaryOrder =
                    { "currency:2", "capacity:bag", "group:other", "currency:1" }
                account.PanelSettings.Currency.currencyPreferences[1].notifyChat = false
                assert(addon.RestoreEditorState("groups", snapshot))
                assert(account.trackedRules.custom.icon == "Custom/icon.dds"
                    and account.trackedRules.custom.summary.show == "bag")
                assert(LibTimsUtilities.ValuesEqual(account.PanelSettings.Currency.summaryOrder,
                    { "currency:2", "group:custom", "capacity:bag", "group:other", "currency:1" }))
                assert(account.PanelSettings.Currency.currencyPreferences[1].notifyChat == false)
            end,
        },
        {
            name = "Schema 17 Summary Undo restores group membership without changing icons",
            run = function()
                local account = { version = 17, itemListInitialized = true, trackedRules = {
                    custom = { patterns = { "*" }, icon = "Custom/icon.dds", summary = { show = "bag" } },
                    other = { patterns = { "other" } },
                }, PanelSettings = { Currency = {
                    summaryOrder = { "currency:1", "group:custom", "capacity:bag" },
                    currencyPreferences = { [1] = { notify = true } },
                } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                calls.initialize()
                addon.SeedCurrencyNotificationBaselines = function() end
                addon.RefreshCurrencyPanel = function() end
                local snapshot = addon.CaptureEditorState("currencies")
                addon.SetRuleSummaryShow("custom", nil)
                addon.SetRuleSummaryShow("other", "both")
                addon.SetRuleIcon("custom", "Custom/new.dds", { 1, 1, 1, 1 })
                account.PanelSettings.Currency.summaryOrder = { "group:other", "capacity:bag", "currency:1" }
                account.PanelSettings.Currency.currencyPreferences[1].notifyChat = false
                assert(addon.RestoreEditorState("currencies", snapshot))
                assert(account.trackedRules.custom.summary.show == "bag"
                    and account.trackedRules.other.summary == nil
                    and account.trackedRules.custom.icon == "Custom/new.dds")
                assert(LibTimsUtilities.ValuesEqual(account.PanelSettings.Currency.summaryOrder,
                    { "currency:1", "group:custom", "capacity:bag" }))
                assert(account.PanelSettings.Currency.currencyPreferences[1].notifyChat == true)
            end,
        },
        {
            name = "Schema 17 profile copy preserves group settings and mixed order independently",
            run = function()
                local account = { version = 17, itemListInitialized = true, trackedRules = {
                    custom = { patterns = { "*" }, display = { displayMode = "headingOnly" },
                        icon = "Custom/icon.dds", summary = { show = "both" } },
                }, PanelSettings = { Currency = { summaryOrder = { "group:custom", "currency:1" } } } }
                local character = { version = 17, itemListInitialized = false, useCharacterItemList = false }
                local saved = { Default = { account = { ["$AccountWide"] = account, character = character } } }
                local addon, calls = LoadAddon(saved)
                calls.initialize()
                addon.AutoCategoryIntegration.OnProfileChanged = function() end
                addon.SetUseCharacterItemList(true)
                assert(character.trackedRules.custom.display.displayMode == "headingOnly"
                    and character.trackedRules.custom.icon == "Custom/icon.dds"
                    and character.trackedRules.custom.summary.show == "both")
                character.PanelSettings.Currency.summaryOrder[1] = "currency:1"
                assert(account.PanelSettings.Currency.summaryOrder[1] == "group:custom")
                assert(addon.CopyProfile("$AccountWide"))
                assert(LibTimsUtilities.ValuesEqual(character.PanelSettings.Currency.summaryOrder,
                    { "group:custom", "currency:1" }))
                local before = addon.CopySavedValue(character)
                account.PanelSettings.Currency.summaryOrder = { "group:missing" }
                assert(not pcall(addon.CopyProfile, "$AccountWide"))
                assert(LibTimsUtilities.ValuesEqual(character, before), "Invalid source must not modify the destination")
            end,
        },
        {
            name = "Schema 17 migrates resource ordering without losing preferences",
            run = function()
                local account = { version = 16, trackedRules = {}, PanelSettings = { Currency = {
                    currencyPreferences = {
                        [1] = { order = 3, notify = true },
                        [2] = { showCompact = false, locations = { [1] = { order = 2 }, [2] = { order = 4 } } },
                        [4] = { order = 2 },
                        [99] = { order = 1, unrelated = "keep" },
                    },
                    capacityPreferences = { bag = { order = 4, showCompact = false }, bank = {} },
                } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = account } } })
                addon.GetDiscoverableCurrencyTypes = function() return { 1, 2, 3, 4 } end
                local previousCharacter, previousBank, previousAccount =
                    CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT
                local previousLocation, previousBankSupport = GetCurrencyPlayerStoredLocation, CanCurrencyBeStoredInLocation
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = 1, 2, 3
                GetCurrencyPlayerStoredLocation = function() return CURRENCY_LOCATION_CHARACTER end
                CanCurrencyBeStoredInLocation = function() return true end
                local ok, failure = pcall(calls.initialize)
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT =
                    previousCharacter, previousBank, previousAccount
                GetCurrencyPlayerStoredLocation, CanCurrencyBeStoredInLocation = previousLocation, previousBankSupport
                assert(ok, tostring(failure))
                local panel = account.PanelSettings.Currency
                assert(LibTimsUtilities.ValuesEqual(panel.summaryOrder, {
                    "currency:99", "currency:2", "currency:4", "currency:1",
                    "capacity:bag", "currency:3", "capacity:bank",
                }))
                assert(panel.currencyPreferences[1].order == nil
                    and panel.currencyPreferences[2].locations[1].order == nil
                    and panel.currencyPreferences[2].locations[2].order == nil
                    and panel.capacityPreferences.bag.order == nil)
                assert(panel.currencyPreferences[1].notify and panel.currencyPreferences[2].showCompact == false
                    and panel.currencyPreferences[99].unrelated == "keep"
                    and panel.capacityPreferences.bag.showCompact == false)
            end,
        },
        {
            name = "Startup migrates all version 1 profiles before destructive ZOS loading",
            run = function()
                local items = { [123] = { link = "item" } }
                local bank = { version = 1, trackedItems = items, bankItemDelay = 321, unrelated = { keep = true },
                    trackedRules = { builtin = { displayName = "Renamed", patterns = { "b", "c" }, display = { notify = true, show = true } } } }
                local character = { version = 1, useCharacterItemList = true, trackedRules = {
                    custom = { displayName = "Custom", patterns = { "Custom*" } },
                    builtin = { displayName = "Built-in", patterns = { "a", "b" } },
                } }
                local inactive = { version = 1, trackedRules = { custom = { patterns = { "Other*" } } }, ["$LastCharacterName"] = "Other" }
                local otherAccount = { version = 1, trackedRules = {} }
                local saved = { Default = { account = { ["$AccountWide"] = bank, character = character, other = inactive },
                    otherAccount = { ["$AccountWide"] = otherAccount } }, unrelatedNamespace = { keep = true } }
                local addon, calls = LoadAddon(saved)
                calls.initialize()
                assert(addon.state.isLoaded and calls.constructors == 2 and calls.modules == 10)
                for _, profile in ipairs({ bank, character, inactive, otherAccount }) do
                    assert(profile.version == 17, "Every account/character profile must be upgraded")
                end
                local rule = bank.trackedRules.builtin
                assert(rule.patterns == nil and table.concat(rule.addedPatterns, ",") == "c" and table.concat(rule.removedPatterns, ",") == "a")
                assert(rule.displayName == "Renamed" and rule.display.notify and rule.display.show == nil)
                assert(character.trackedRules.builtin == nil and character.trackedRules.custom.addedPatterns[1] == "Custom*")
                assert(inactive.trackedRules == nil and inactive.itemListInitialized == false
                    and inactive["$LastCharacterName"] == "Other")
                assert(bank.trackedItems == items and bank.bankItemDelay == 321 and bank.unrelated.keep and saved.unrelatedNamespace.keep)
                assert(addon.GetRuntimeRules().custom.patterns[1] == "Custom*", "Selected character must resolve migrated patterns")
                addon.SetUseCharacterItemList(false)
                assert(table.concat(addon.GetRuntimeRules().builtin.patterns, ",") == "b,c", "Account effective patterns must survive")
                local migratedRules = addon.CopySavedValue(bank.trackedRules)
                addon.PrepareSavedVariables()
                assert(LibTimsUtilities.ValuesEqual(bank.trackedRules, migratedRules),
                    "Repeated preparation must preserve current rules")
                local reloaded, reloadCalls = LoadAddon(saved)
                reloadCalls.initialize()
                assert(reloaded.state.isLoaded and LibTimsUtilities.ValuesEqual(bank.trackedRules, migratedRules),
                    "A reload must preserve migrated values")
            end,
        },
        {
            name = "Already converted development deltas and empty custom groups survive version migration",
            run = function()
                local profile = { version = 1, trackedRules = {
                    builtin = { addedPatterns = { "c" }, removedPatterns = { "a" }, display = { isHidden = true } },
                    empty = {},
                } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                calls.initialize()
                assert(profile.version == 17 and profile.trackedRules.empty and profile.trackedRules.builtin.display.isHidden)
                assert(table.concat(addon.GetRuntimeRules().builtin.patterns, ",") == "b,c")
                assert(#addon.GetRuntimeRules().empty.patterns == 0)
            end,
        },
        {
            name = "Higher saved versions refuse loading even in inactive characters or other accounts",
            run = function()
                for _, location in ipairs({ "$AccountWide", "character", "inactive", "otherAccount" }) do
                    local originalRules = { builtin = { patterns = { "b", "c" }, display = { show = true } } }
                    local legacy = { version = 1, trackedRules = originalRules }
                    local future = { version = 18, trackedRules = { unknownFutureSchema = true }, keep = true }
                    local saved = { Default = { account = { legacy = legacy } } }
                    if location == "otherAccount" then
                        saved.Default.otherAccount = { ["$AccountWide"] = future }
                    else
                        saved.Default.account[location] = future
                    end
                    local addon, calls = LoadAddon(saved)
                    AssertStopped(addon, calls, "supports version 17")
                    assert(future.version == 18 and future.keep and future.trackedRules.unknownFutureSchema)
                    assert(legacy.version == 1 and legacy.trackedRules == originalRules and originalRules.builtin.patterns[1] == "b")
                    assert(originalRules.builtin.display.show, "Downgrade refusal must not partially normalize old data")
                end
            end,
        },
        {
            name = "Throw-away schemas 12 and 13 are rejected before mutating any profile",
            run = function()
                for _, version in ipairs({ 12, 13 }) do
                    local older = { version = version, keep = true, trackedRules = { preserve = {} } }
                    local valid = { version = 11, trackedRules = { existing = {} }, keep = true }
                    local addon, calls = LoadAddon({ Default = { account = {
                        ["$AccountWide"] = valid, character = older,
                    } } })
                    AssertStopped(addon, calls, "no supported migration from version " .. version .. " to version 17")
                    assert(valid.version == 11 and valid.keep and valid.trackedRules.existing)
                    assert(older.version == version and older.keep and older.trackedRules.preserve)
                end
            end,
        },
        {
            name = "Downgrade guard uses the addon's expected version rather than a fixed threshold",
            run = function()
                local profile = { version = 2, trackedRules = { custom = { addedPatterns = { "Keep*" } } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                addon.SettingsVersion = 1
                AssertStopped(addon, calls, "supports version 1")
                assert(profile.version == 2 and profile.trackedRules.custom.addedPatterns[1] == "Keep*")
            end,
        },
        {
            name = "Increasing the expected version cannot silently skip an unimplemented migration",
            run = function()
                local profile = { version = 1, trackedRules = { custom = { patterns = { "Keep*" } } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                addon.SettingsVersion = 12
                AssertStopped(addon, calls, "no supported migration from version 1 to version 12")
                assert(profile.version == 1 and profile.trackedRules.custom.patterns[1] == "Keep*")
            end,
        },
        {
            name = "Malformed saved versions and namespace containers fail without reset",
            run = function()
                for _, version in ipairs({ false, "2", 0, -1, 1.5, math.huge, 0 / 0 }) do
                    local profile = { version = version, keep = true }
                    local addon, calls = LoadAddon({ Default = { account = { character = profile } } })
                    AssertStopped(addon, calls, ".version must be a positive integer")
                    assert(profile.keep and (profile.version == version or version ~= version))
                end
                local profile = { keep = true }
                local addon, calls = LoadAddon({ Default = { account = { character = profile } } })
                AssertStopped(addon, calls, ".version must be a positive integer")
                assert(profile.version == nil and profile.keep, "Existing unversioned data must not be silently erased")
                for _, malformed in ipairs({ false, { Default = false }, { Default = { account = false } },
                    { Default = { account = { character = false } } } }) do
                    addon, calls = LoadAddon(malformed)
                    AssertStopped(addon, calls, "must be a table")
                end
            end,
        },
        {
            name = "Failed migration validates every profile before publishing changes",
            run = function()
                for _, version in ipairs({ 1, 2 }) do
                    local rules = { builtin = { displayName = "Built-in", patterns = { "a", "b" }, display = { show = true } } }
                    local valid = { version = 1, trackedRules = rules }
                    local invalid = { version = version, trackedRules = { custom = { patterns = { [2] = "hole" } } } }
                    local addon, calls = LoadAddon({ Default = { account = { valid = valid, invalid = invalid } } })
                    AssertStopped(addon, calls, "must not contain holes")
                    assert(valid.version == 1 and valid.trackedRules == rules and rules.builtin.patterns[1] == "a")
                    assert(rules.builtin.display.show and rules.builtin.displayName == "Built-in")
                    assert(invalid.version == version and invalid.trackedRules.custom.patterns[2] == "hole")
                end
            end,
        },
        {
            name = "Malformed maintained baselines abort migration without writes",
            run = function()
                local profile = { version = 1, trackedRules = { builtin = { patterns = { "a" } } } }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                addon.preLoadedRulesets.builtin.display.notify = nil
                AssertStopped(addon, calls, ".display.notify must be boolean")
                assert(profile.version == 1 and profile.trackedRules.builtin.patterns[1] == "a")
            end,
        },
        {
            name = "Missing optional legacy rules are initialized without losing unrelated settings",
            run = function()
                local profile = { version = 1, bankItemDelay = 432, keep = true }
                local addon, calls = LoadAddon({ Default = { account = { ["$AccountWide"] = profile } } })
                calls.initialize()
                assert(addon.state.isLoaded and profile.version == 17 and next(profile.trackedRules) == nil)
                assert(profile.bankItemDelay == 432 and profile.keep)
            end,
        },
    }
end
