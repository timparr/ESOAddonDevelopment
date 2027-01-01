local this = InventoryCompanion
local integration = this.AutoCategoryIntegration
this.StartTrackerMarkerPolling = function() end
this.DiagnosticLog = { Event = function() return false end }

local contexts = {
    { key = "backpack", bag = 1 },
    { key = "bank", bag = 2 },
    { key = "guild_bank", bag = 3 },
    { key = "house_bank", bag = 4 },
    { key = "crafting_station", bag = 5 },
    { key = "craft_bag", bag = 6 },
    { key = "furniture_vault", bag = 7 },
}
local icCategoryNameMarkupSuffix = "|cFFFFFF|r"
local originalOnRuleMutation = integration.OnRuleMutation
local originalOnEnablementChanged = integration.OnEnablementChanged

local function IsIncluded(reference, contextKey)
    return this.accountWide.autoCategoryOrder.contexts[contextKey].hidden[reference] ~= true
end

local function SetIncludedEverywhere(reference, included)
    for _, context in ipairs(contexts) do
        assert(integration.SetEntryIncluded(reference, context.key, included))
    end
end

local function ApplyOrder(backpackOrder)
    return integration.ProjectAutoCategory(assert(integration.PreflightAutoCategory({ backpack = backpackOrder })))
end

AC_BAG_TYPE_BACKPACK, AC_BAG_TYPE_BANK, AC_BAG_TYPE_GUILDBANK = 1, 2, 3
AC_BAG_TYPE_HOUSEBANK, AC_BAG_TYPE_CRAFTSTATION, AC_BAG_TYPE_CRAFTBAG = 4, 5, 6
AC_BAG_TYPE_FURNVAULT = 7
INVENTORY_BACKPACK, INVENTORY_BANK, INVENTORY_GUILD_BANK = 11, 12, 13
INVENTORY_HOUSE_BANK, INVENTORY_CRAFT_BAG, INVENTORY_FURNITURE_VAULT = 14, 15, 16
-- Distinct IDs and strings: insertion must resolve AutoCategory's localized New heading, never ESO's filter label.
SI_ITEMFILTERTYPE_NEW = 999
SI_AC_DEFAULT_CATEGORY_NEW = 998
local localizedStrings = { [SI_ITEMFILTERTYPE_NEW] = "Filter New", [SI_AC_DEFAULT_CATEGORY_NEW] = "New" }
function GetString(stringId)
    return assert(localizedStrings[stringId], "GetString mock received an unexpected string ID")
end

local fakeClock = 0
function GetGameTimeMilliseconds() return fakeClock end
function GetTimeStamp() return 1793641920 end
function GetDateStringFromTimestamp(timestamp)
    assert(timestamp == 1793641920)
    return "2026-11-02"
end
function GetTimeString() return "17:52:00" end
local frameUpdates = {}
EVENT_MANAGER = EVENT_MANAGER or {}
function EVENT_MANAGER:RegisterForUpdate(name, _, callback) frameUpdates[name] = callback end
function EVENT_MANAGER:UnregisterForUpdate(name) frameUpdates[name] = nil end
this.AutoCategoryTestClock = {
    Advance = function(ms) fakeClock = fakeClock + ms end,
    RunFrame = function()
        local callbacks = {}
        for _, callback in pairs(frameUpdates) do callbacks[#callbacks + 1] = callback end
        for _, callback in ipairs(callbacks) do callback() end
        return #callbacks
    end,
    Reset = function()
        frameUpdates = {}
        this.accountWide.debugEnabled = true
        this.accountWide.autoCategoryTimingThresholdMs = 100
        integration.Timing.lastSlowReport = nil
    end,
}

local function NewOrder()
    local order = { contexts = {} }
    for _, context in ipairs(contexts) do
        order.contexts[context.key] = { display = {}, matching = {} }
    end
    return order
end

local function Assignment(name, runpriority, showpriority, extra)
    local assignment = {
        name = name, runpriority = runpriority, showpriority = showpriority,
        isHidden = false,
    }
    for key, value in pairs(extra or {}) do assignment[key] = value end
    return assignment
end

local function NewFixture(headingLists)
    ZO_PreHook = function() end
    this.autoCategoryFailure = nil
    this.autoCategoryFailureTraceback = nil
    AutoCategory = nil
    integration.Initialize()
    local function Display()
        return { show = true, notify = false, bank = false, group = true, isExpanded = true, isHidden = false }
    end
    this.preLoadedRulesets = {
        alpha = { displayName = "Alpha", patterns = { "alpha" }, display = Display() },
        beta = { displayName = "Beta", patterns = { "beta" }, display = Display() },
        gamma = { displayName = "Gamma", patterns = { "gamma" }, display = Display() },
        miscellaneous = { displayName = "Miscellaneous", patterns = {}, display = Display() },
    }
    this.accountWide = {
        trackedRules = {}, trackedItems = {}, debug = { autoCategoryRemovedLines = {} },
        autoCategoryOrder = NewOrder(),
    }
    this.character = { trackedRules = {}, trackedItems = {}, useCharacterItemList = false, autoCategoryOrder = NewOrder() }
    this.InvalidateRuleCache()
    this.ValidateSavedRuleProfiles()
    AutoCategory = { saved = { bags = {} } }
    local defaults = { "New", "Selling", "Low level" }
    for _, context in ipairs(contexts) do
        local names = headingLists and headingLists[context.key] or defaults
        local assignments = {}
        for index, name in ipairs(names) do
            assignments[#assignments + 1] = Assignment(name,
                (#names - index + 1) * 100, (#names - index + 1) * 100)
        end
        AutoCategory.saved.bags[context.bag] = { rules = assignments }
    end
    integration.OnRuleMutation = function() end
    integration.OnEnablementChanged = function() end
end
this.NewAutoCategoryTestFixture = NewFixture

local function NewStartupAutoCategory()
    local registry = { ruleList = {}, ruleNames = {}, compiled = {} }
    local characterBags = {}
    for _, context in ipairs(contexts) do characterBags[context.bag] = { rules = {} } end
    registry.AddRule = function(self, rule, overwrite)
        local index = self.ruleNames[rule.name]
        if index then
            if overwrite then self.ruleList[index] = rule end
        else
            self.ruleList[#self.ruleList + 1] = rule
            self.ruleNames[rule.name] = #self.ruleList
        end
    end
    local ac = {
        Inited = false,
        saved = AutoCategory.saved,
        acctSaved = { bags = AutoCategory.saved.bags, rules = {} },
        charSaved = { bags = characterBags, rules = {} },
        Plugins = {},
        RulesW = registry,
        RuleList = {},
        predefinedRules = {},
        RefreshList = function() end,
        RefreshCurrentList = function() end,
        UpdateCurrentSavedVars = function() end,
        cacheInitBag = function() end,
        cacheInitialize = function() end,
        cacheRuleInitialize = function()
            registry.ruleNames = {}
            for index, rule in ipairs(registry.ruleList) do registry.ruleNames[rule.name] = index end
        end,
        AddRuleFunc = function(_, predicate) registry.predicate = predicate end,
        renameBagRule = function() end,
    }
    ac.RuleList.removeRuleByName = function(self, name)
        local index = self.ruleNames[name]
        if index then
            self.ruleNames[name] = nil
            table.remove(self.ruleList, index)
        end
    end
    ac.GetRuleByName = function(name)
        local index = registry.ruleNames[name]
        return index and registry.ruleList[index]
    end
    ac.RulesW.CompileAll = function() end
    ac.RegisterPlugin = function(name, initialize, definitions)
        ac.Plugins[name] = { initialize = initialize, predef = definitions }
    end
    ac.RefreshList = function() end
    AutoCategory = ac
    return ac
end

local function PrepareCollisionStartup()
    NewFixture()
    this.preLoadedRulesets = {
        furniture_materials = {
            displayName = "Furniture Materials",
            patterns = { "Mundane Rune", "Heartwood", "Regulus", "Bast", "Clean Pelt",
                "Alchemical Resin", "Decorative Wax", "Ochre" },
            display = { show = false, notify = false, bank = false, group = true, isExpanded = true, isHidden = false },
        },
        miscellaneous = this.preLoadedRulesets.miscellaneous,
    }
    this.InvalidateRuleCache()
    this.ValidateSavedRuleProfiles()
    return NewStartupAutoCategory()
end

local function PrepareActive(rules)
    NewFixture()
    local bags = AutoCategory.saved.bags
    NewStartupAutoCategory()
    integration.Initialize()
    AutoCategory.saved.bags = bags
    AutoCategory.Inited = true
    AutoCategory.Plugins["Inventory Companion"] = { predef = {} }
    this.accountWide.trackedRules = rules or {}
    this.accountWide.autoCategoryIntegrationEnabled = true
    this.ValidateSavedRuleProfiles()
    for _, context in ipairs(contexts) do
        local order = this.accountWide.autoCategoryOrder.contexts[context.key]
        for key in pairs(this.preLoadedRulesets) do
            if key ~= "miscellaneous" then
                order.hidden["ic:" .. key] = not (rules and rules[key] and rules[key].autoCategoryEnabled) and true or nil
            end
        end
    end
    this.InvalidateRuleCache()
    d = function() end
end
this.NewActiveAutoCategoryTestFixture = PrepareActive

local function Names(sequence)
    local names = {}
    for _, reference in ipairs(sequence) do
        if reference ~= "ic:__ic_other" then names[#names + 1] = reference:sub(4) end
    end
    return table.concat(names, ",")
end

local function FindAssignment(contextKey, name)
    local bag = AutoCategory.saved.bags[contexts[1].bag]
    for _, context in ipairs(contexts) do
        if context.key == contextKey then bag = AutoCategory.saved.bags[context.bag]; break end
    end
    for _, assignment in ipairs(bag.rules) do
        if assignment.name == name then return assignment end
    end
end

local function InstallHooks()
    local hooks = {}
    ZO_PreHook = function(target, name, callback)
        assert(target == AutoCategory)
        hooks["before_" .. name] = callback
    end
    ZO_PostHook = function(target, name, callback)
        assert(target == AutoCategory)
        hooks[name] = callback or true
    end
    local scheduled = {}
    zo_callLater = function(callback) scheduled[#scheduled + 1] = callback end
    return hooks, scheduled
end

local setupDialogs, shownSetup = {}, nil
GAMEPAD_DIALOGS = { BASIC = 1 }
SI_DIALOG_CONFIRM = "Confirm"
SI_DIALOG_CANCEL = "Cancel"
function ZO_Dialogs_RegisterCustomDialog(name, definition) setupDialogs[name] = definition end
function ZO_Dialogs_ShowDialog(name, data)
    local definition = assert(setupDialogs[name])
    if name == "InventoryCompanion_AUTOCATEGORY_REPAIR" or name == "InventoryCompanion_AUTOCATEGORY_RESET"
        or name == "InventoryCompanion_AUTOCATEGORY_TEST_MUTATION" then
        assert(#definition.buttons == 2 and type(definition.mainText.text) == "function")
        shownSetup = { definition = definition, data = data }
        return
    end
    assert(type(definition.radioButtons) == "table" and #definition.radioButtons == 2,
        "Setup must offer exactly two radio arrangement choices")
    assert(#definition.buttons == 2 and definition.buttons[1].text == SI_DIALOG_CONFIRM
        and definition.buttons[2].text == SI_DIALOG_CANCEL,
        "Setup must use exactly Confirm and Cancel action buttons")
    -- ESO's radio dialog preselects the first choice; GetClickedButton returns the clicked button control.
    local clicked = { data = definition.radioButtons[1].data }
    shownSetup = {
        definition = definition, data = data,
        radioButtonGroup = { GetClickedButton = function() return clicked end },
        SelectRadio = function(index) clicked = { data = assert(definition.radioButtons[index]).data } end,
        ClearRadio = function() clicked = nil end,
    }
end

local function ConfirmSetup(radioIndex)
    assert(shownSetup, "AutoCategory setup dialog was not shown")
    if radioIndex then shownSetup.SelectRadio(radioIndex) end
    shownSetup.definition.buttons[1].callback(shownSetup)
end

local function CancelSetup()
    assert(shownSetup, "AutoCategory setup dialog was not shown")
    shownSetup.definition.buttons[2].callback(shownSetup)
end

local function PrepareInitialSetup()
    NewFixture()
    NewStartupAutoCategory()
    d = function() end
    this.RefreshAutoCategoryUI = function() end
    integration.Initialize()
    assert(integration.IsAvailable())
    AutoCategory.Inited = true
    shownSetup = nil
end

local function CopyFixtureValue(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, entry in pairs(value) do copy[key] = CopyFixtureValue(entry) end
    return copy
end

local function NativeProfile(names)
    local profile = { bags = {}, unrelated = { keep = true } }
    for _, context in ipairs(contexts) do
        local assignments = {}
        for index, name in ipairs(names) do
            assignments[index] = Assignment(name, 1000 - index, 1000 - index, { external = "preserved" })
        end
        profile.bags[context.bag] = { rules = assignments }
    end
    return profile
end

local function SourceProfile(keys, mapsFirst)
    local profile = {
        trackedRules = {}, trackedItems = {}, itemListInitialized = true,
        autoCategoryIntegrationEnabled = true, autoCategorySetupComplete = true, autoCategoryOrder = NewOrder(),
    }
    for _, key in ipairs(keys) do
        profile.trackedRules[key] = { displayName = key, addedPatterns = { key }, autoCategoryEnabled = true }
    end
    for _, context in ipairs(contexts) do
        local sequence = { "ac:New" }
        if mapsFirst then table.insert(sequence, 1, "ac:Maps") end
        for _, key in ipairs(keys) do sequence[#sequence + 1] = "ic:" .. key end
        if not mapsFirst then sequence[#sequence + 1] = "ac:Maps" end
        profile.autoCategoryOrder.contexts[context.key] = { display = sequence, matching = CopyFixtureValue(sequence) }
    end
    return profile
end

local function AssertManagedKeys(expected)
    expected = CopyFixtureValue(expected)
    expected.__ic_other = true
    for key in pairs(this.preLoadedRulesets) do
        if key ~= "miscellaneous" then expected[key] = true end
    end
    for _, context in ipairs(contexts) do
        local seen = {}
        for _, row in ipairs(AutoCategory.saved.bags[context.bag].rules) do
            if row.icOwned then
                assert(expected[row.icRuleKey] and not seen[row.icRuleKey], "Unexpected or duplicate managed identity")
                seen[row.icRuleKey] = true
            else
                assert(row.external == "preserved")
            end
        end
        for key in pairs(expected) do assert(seen[key], "Missing managed identity: " .. key) end
    end
end

-- Loads the integration again, as after /reloadui. Returns it, and a function that puts the one before back.
local function ReloadIntegration()
    local previous = {}
    for name, value in pairs(this) do
        if name:find("^AutoCategory") then previous[name] = value end
    end
    assert(loadstring(AutoCategoryIntegrationSource))()
    return this.AutoCategoryIntegration, function()
        for name, value in pairs(previous) do this[name] = value end
    end
end

function this.GetAutoCategoryIntegrationTests()
    return {
        {
            name = "TTC view generates ordered groups using shared filter conditions",
            run = function()
                NewFixture()
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                local groups = integration.BuildTTCViewGroups()
                assert(#groups == 7 and groups[1].rule.displayName == "TTC: Jackpot")
                assert(groups[2].rule.displayName == "TTC: Valuable")
                assert(groups[3].rule.itemFilters.include[1].band == "middle:3")
                assert(groups[5].rule.itemFilters.include[1].band == "middle:1")
                assert(groups[6].rule.displayName == "Trash" and groups[7].rule.displayName == "No Data")
                assert(groups[3].rule.displayName:find("(per slot)", 1, true))
                assert(groups[1].rule.itemFilters.include[1].id == "ttcJackpot")
                assert(groups[2].rule.itemFilters.include[1].id == "ttcTreasure")
                assert(groups[7].rule.itemFilters.include[1].id == "ttcUnknown")
            end,
        },
        {
            name = "TTC view projects first and restores normal AutoCategory orders",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                AutoCategory.Enabled = true
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
                assert(integration.ProjectAutoCategory())
                local normalOrder = this.CopySavedValue(this.accountWide.autoCategoryOrder)
                local alpha = FindAssignment("backpack", "Alpha" .. icCategoryNameMarkupSuffix)
                alpha.customSetting = "keep"
                integration.SetTTCViewEnabled(true)
                assert(integration.IsTTCViewEnabled())
                assert(LibTimsUtilities.ValuesEqual(normalOrder, this.accountWide.autoCategoryOrder))
                for _, context in ipairs(contexts) do
                    local bag = AutoCategory.saved.bags[context.bag]
                    local temporary, maxNormalPriority = {}, 0
                    for _, assignment in ipairs(bag.rules) do
                        if assignment.icTTCViewOwned then
                            temporary[assignment.icRuleKey] = assignment
                        else
                            maxNormalPriority = math.max(maxNormalPriority, assignment.runpriority)
                        end
                    end
                    assert(temporary.__ic_ttc_view_treasure.runpriority > temporary.__ic_ttc_view_middle_3.runpriority)
                    assert(temporary.__ic_ttc_view_jackpot.runpriority > temporary.__ic_ttc_view_treasure.runpriority)
                    assert(temporary.__ic_ttc_view_no_data.runpriority > maxNormalPriority)
                    for key in pairs(bag.icAssignmentTemplates) do
                        assert(not key:find("__ic_ttc_view_", 1, true))
                    end
                end
                integration.SetTTCViewEnabled(false)
                assert(not integration.IsTTCViewEnabled())
                assert(LibTimsUtilities.ValuesEqual(normalOrder, this.accountWide.autoCategoryOrder))
                assert(alpha.customSetting == "keep")
                for _, context in ipairs(contexts) do
                    for _, assignment in ipairs(AutoCategory.saved.bags[context.bag].rules) do
                        assert(not assignment.icTTCViewOwned)
                    end
                end
                TamrielTradeCentrePrice = nil
            end,
        },
        {
            name = "TTC view gives way to user groups with the same names",
            run = function()
                PrepareActive({ alpha = { displayName = "Trash", autoCategoryEnabled = true } })
                AutoCategory.Enabled = true
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
                assert(integration.ProjectAutoCategory())
                integration.SetTTCViewEnabled(true)
                local own = assert(FindAssignment("backpack", "Trash" .. icCategoryNameMarkupSuffix))
                local view = assert(FindAssignment("backpack", "Trash (TTC)" .. icCategoryNameMarkupSuffix))
                assert(not own.icTTCViewOwned and view.icTTCViewOwned)
                -- The user renames the group to a collapsed heading's name while the view is on.
                local oldName = "No Data" .. icCategoryNameMarkupSuffix
                AutoCategory.saved.collapses = { [1] = { [oldName] = true } }
                this.accountWide.trackedRules.alpha.displayName = "No Data"
                this.InvalidateRuleCache()
                assert(integration.ProjectAutoCategory())
                assert(FindAssignment("backpack", oldName).icRuleKey == "alpha"
                    and FindAssignment("backpack", "No Data (TTC)" .. icCategoryNameMarkupSuffix)
                    and AutoCategory.saved.collapses[1][oldName] == nil)
                this.accountWide.trackedRules.alpha.displayName = "Trash"
                this.InvalidateRuleCache()
                assert(integration.ProjectAutoCategory())
                integration.SetTTCViewEnabled(false)
                assert(FindAssignment("backpack", "Trash" .. icCategoryNameMarkupSuffix)
                    and not FindAssignment("backpack", "Trash (TTC)" .. icCategoryNameMarkupSuffix))
                TamrielTradeCentrePrice = nil
            end,
        },
        {
            name = "TTC view responds to threshold changes and dependency loss",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                AutoCategory.Enabled = true
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
                assert(integration.ProjectAutoCategory())
                integration.SetTTCViewEnabled(true)
                local oldName = "TTC: 0 - 9g (per slot)" .. icCategoryNameMarkupSuffix
                assert(FindAssignment("backpack", oldName))
                AutoCategory.saved.collapses = { [1] = { [oldName] = true, unrelated = true } }
                this.accountWide.ttcIntegration.treasureMinimum = 10
                this.TamrielTradeCentre.BuildTTCBands()
                integration.OnProfileChanged()
                assert(FindAssignment("backpack", "TTC: 0 - 10g (per slot)" .. icCategoryNameMarkupSuffix))
                assert(not FindAssignment("backpack", "TTC: 99 - 1000g (per slot)" .. icCategoryNameMarkupSuffix))
                assert(AutoCategory.saved.collapses[1][oldName] == nil
                    and AutoCategory.saved.collapses[1].unrelated)
                TamrielTradeCentrePrice = nil
                integration.OnProfileChanged()
                assert(not integration.IsTTCViewEnabled())
                for _, assignment in ipairs(AutoCategory.saved.bags[1].rules) do
                    assert(not assignment.icTTCViewOwned)
                end
            end,
        },
        {
            name = "TTC view cleans interrupted assignments templates and collapse state",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                AutoCategory.saved.collapses = {}
                for _, context in ipairs(contexts) do
                    local bag = AutoCategory.saved.bags[context.bag]
                    local row = Assignment("TTC: Treasure" .. icCategoryNameMarkupSuffix, 999, 999, {
                        icOwned = true, icRuleKey = "__ic_ttc_view_treasure", icTTCViewOwned = true,
                    })
                    bag.rules[#bag.rules + 1] = row
                    bag.icAssignmentTemplates[row.icRuleKey] = this.CopySavedValue(row)
                    AutoCategory.saved.collapses[context.bag] = { [row.name] = true, unrelated = true }
                end
                assert(integration.ProjectAutoCategory())
                for _, context in ipairs(contexts) do
                    local bag = AutoCategory.saved.bags[context.bag]
                    for _, row in ipairs(bag.rules) do assert(not row.icTTCViewOwned) end
                    assert(not bag.icAssignmentTemplates.__ic_ttc_view_treasure)
                    local collapse = AutoCategory.saved.collapses[context.bag]
                    assert(collapse["TTC: Treasure" .. icCategoryNameMarkupSuffix] == nil and collapse.unrelated)
                end
            end,
        },
        {
            name = "TTC view rolls back assignments and definitions after refresh failure",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                AutoCategory.Enabled = true
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
                assert(integration.ProjectAutoCategory())
                local before = this.CopySavedValue(AutoCategory.saved.bags)
                AutoCategory.RefreshList = function() error("synthetic refresh failure") end
                local ok, failure = pcall(integration.SetTTCViewEnabled, true)
                assert(not ok and tostring(failure):find("synthetic refresh failure", 1, true), tostring(failure))
                assert(not integration.IsTTCViewEnabled() and LibTimsUtilities.ValuesEqual(before, AutoCategory.saved.bags))
                for _, definition in ipairs(AutoCategory.Plugins["Inventory Companion"].predef) do
                    assert(not definition.icRuleKey:find("__ic_ttc_view_", 1, true))
                end
                TamrielTradeCentrePrice = nil
            end,
        },
        {
            name = "TTC view pre-switch hook restores the departing AutoCategory profile",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited, AutoCategory.Enabled = false, true
                AutoCategory.Plugins = {}
                AutoCategory.saved.collapses = {}
                AutoCategory.acctSaved.collapses = AutoCategory.saved.collapses
                AutoCategory.charSaved.collapses = {}
                for _, context in ipairs(contexts) do
                    AutoCategory.acctSaved.collapses[context.bag] = {}
                    AutoCategory.charSaved.collapses[context.bag] = {}
                end
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
                local hooks, scheduled = InstallHooks()
                reloaded.Initialize()
                AutoCategory.Plugins["Inventory Companion"].initialize()
                AutoCategory.Inited = true
                scheduled[1]()
                for _, target in ipairs({ AutoCategory.charSaved, AutoCategory.acctSaved }) do
                    local departing = AutoCategory.saved.bags
                    reloaded.SetTTCViewEnabled(true)
                    local row = FindAssignment("backpack", "TTC: Valuable" .. icCategoryNameMarkupSuffix)
                    AutoCategory.saved.collapses[1][row.name] = true
                    assert(hooks.before_UpdateCurrentSavedVars() == false)
                    assert(not reloaded.IsTTCViewEnabled() and AutoCategory.saved.collapses[1][row.name] == nil)
                    for _, bag in pairs(departing) do
                        for _, assignment in ipairs(bag.rules) do assert(not assignment.icTTCViewOwned) end
                    end
                    AutoCategory.saved.bags, AutoCategory.saved.collapses = target.bags, target.collapses
                    hooks.UpdateCurrentSavedVars()
                    scheduled[#scheduled]()
                end
                RestoreIntegration()
                TamrielTradeCentrePrice = nil
            end,
        },
        {
            name = "TTC view observes AutoCategory toggle through its current-list refresh",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited, AutoCategory.Enabled = false, true
                AutoCategory.Plugins = {}
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
                local hooks, scheduled = InstallHooks()
                reloaded.Initialize()
                AutoCategory.Plugins["Inventory Companion"].initialize()
                AutoCategory.Inited = true
                scheduled[1]()
                reloaded.SetTTCViewEnabled(true)
                AutoCategory.Enabled = false
                hooks.RefreshCurrentList()
                assert(not reloaded.IsTTCViewEnabled())
                for _, context in ipairs(contexts) do
                    for _, row in ipairs(AutoCategory.saved.bags[context.bag].rules) do
                        assert(not row.icTTCViewOwned)
                    end
                end
                RestoreIntegration()
                TamrielTradeCentrePrice = nil
            end,
        },
        {
            name = "TTC view invalidates independent scroll rows and refreshes all crafting lists",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                AutoCategory.Enabled = true
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
                assert(integration.ProjectAutoCategory())
                local previousInventory, previousSmithing = PLAYER_INVENTORY, SMITHING
                local previousUniversal, previousGetList = UNIVERSAL_DECONSTRUCTION, ZO_ScrollList_GetDataList
                local rows = { { data = { AC_hash = "old", other = true } } }
                local craftRows = { { data = { AC_hash = "old craft" } } }
                PLAYER_INVENTORY = { inventories = { { listView = rows } } }
                SMITHING = { deconstructionPanel = { inventory = { list = craftRows } } }
                ZO_ScrollList_GetDataList = function(list) return list end
                local refreshed = {}
                AutoCategory.RefreshList = function(inventoryType)
                    assert(rows[1].data.AC_hash == nil and craftRows[1].data.AC_hash == nil)
                    refreshed[inventoryType] = true
                end
                integration.SetTTCViewEnabled(true)
                assert(refreshed[880] and refreshed[881] and refreshed[882] and rows[1].data.other)
                integration.SetTTCViewEnabled(false)
                PLAYER_INVENTORY, SMITHING = previousInventory, previousSmithing
                UNIVERSAL_DECONSTRUCTION, ZO_ScrollList_GetDataList = previousUniversal, previousGetList
                TamrielTradeCentrePrice = nil
            end,
        },
        {
            name = "TTC view categories use the ordinary AutoCategory predicate and item filter matcher",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local previousStackSize, previousItemName = GetSlotStackSize, GetItemLinkName
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited, AutoCategory.Enabled = false, true
                AutoCategory.Plugins = {}
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = {
                    PriceTable = { Data = {} },
                    GetPriceInfo = function(_, link)
                        if link == "missing" then return nil end
                        return { SuggestedPrice = 50 }
                    end,
                }
                local quantity, maximum = 1, 10
                GetSlotStackSize = function() return quantity, maximum end
                GetItemLinkName = function() return "Test item" end
                local _, scheduled = InstallHooks()
                reloaded.Initialize()
                AutoCategory.Plugins["Inventory Companion"].initialize()
                AutoCategory.Inited = true
                scheduled[1]()
                reloaded.SetTTCViewEnabled(true)
                AutoCategory.checkingItemLink, AutoCategory.checkingItemBagId, AutoCategory.checkingItemSlotIndex =
                    "priced", 1, 1
                assert(AutoCategory.RulesW.predicate("__ic_ttc_view_middle_2"))
                assert(not AutoCategory.RulesW.predicate("__ic_ttc_view_treasure"))
                quantity, maximum = 2500, 200
                AutoCategory.checkingItemBagId = 4
                assert(AutoCategory.RulesW.predicate("__ic_ttc_view_treasure"))
                assert(not AutoCategory.RulesW.predicate("__ic_ttc_view_jackpot"))
                quantity = 1
                assert(AutoCategory.RulesW.predicate("__ic_ttc_view_middle_2"))
                AutoCategory.checkingItemLink = "missing"
                assert(AutoCategory.RulesW.predicate("__ic_ttc_view_no_data"))
                reloaded.SetTTCViewEnabled(false)
                RestoreIntegration()
                TamrielTradeCentrePrice = nil
                GetSlotStackSize, GetItemLinkName = previousStackSize, previousItemName
            end,
        },
        {
            name = "TTC view preserves explicit normal AutoCategory edits",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                AutoCategory.Enabled = true
                this.accountWide.ttcIntegration = {
                    state = "enabled", priceChoice = "suggested", trashMaximum = 0, treasureMinimum = 1000, jackpotMinimum = 100000,
                }
                this.TamrielTradeCentre.BuildTTCBands()
                TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
                assert(integration.ProjectAutoCategory())
                integration.SetTTCViewEnabled(true)
                assert(integration.SetEntryIncluded("ic:alpha", "backpack", false))
                assert(this.accountWide.autoCategoryOrder.contexts.backpack.hidden["ic:alpha"])
                integration.SetTTCViewEnabled(false)
                assert(this.accountWide.autoCategoryOrder.contexts.backpack.hidden["ic:alpha"])
                TamrielTradeCentrePrice = nil
            end,
        },
        {
            name = "AutoCategory test mutations require confirmation and reject either profile changing",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local bag = AutoCategory.saved.bags[1].rules
                local before = this.CopySavedValue(bag)
                integration.ShowTestMutation("inject")
                assert(shownSetup.definition.mainText.text(shownSetup):find("malformed", 1, true))
                assert(LibTimsUtilities.ValuesEqual(before, bag), "Preview must not mutate assignments")
                assert(shownSetup.definition.buttons[2].text == SI_DIALOG_CANCEL
                    and shownSetup.definition.buttons[2].callback == nil)
                shownSetup = nil
                assert(LibTimsUtilities.ValuesEqual(before, bag), "Declining must leave assignments unchanged")
                integration.ShowTestMutation("inject")
                ConfirmSetup()
                assert(#bag == #before + 1 and integration.NeedsRecovery())
                integration.ShowTestMutation("remove")
                assert(#bag == #before + 1, "Removal preview must not mutate assignments")
                local characterMode = this.character.useCharacterItemList
                this.character.useCharacterItemList = true
                local ok, err = pcall(ConfirmSetup)
                this.character.useCharacterItemList = characterMode
                assert(not ok and tostring(err):find("IC profile changed", 1, true) and #bag == #before + 1)
                integration.ShowTestMutation("remove")
                local saved = AutoCategory.saved
                AutoCategory.saved = {}
                ok, err = pcall(ConfirmSetup)
                AutoCategory.saved = saved
                assert(not ok and tostring(err):find("AC profile changed", 1, true) and #bag == #before + 1)
                integration.ShowTestMutation("remove")
                ConfirmSetup()
                assert(#bag == #before and not integration.NeedsRecovery())
                local verification = integration.VerifyTestAssignment()
                assert(verification and #bag == #before, "Verification remains read-only")
            end,
        },
        {
            name = "AutoCategory debug report identifies duplicate saved and runtime group names",
            run = function()
                NewFixture()
                this.accountWide.trackedRules.custom_alpha = {
                    displayName = "Alpha",
                    patterns = { "custom alpha" },
                }
                this.InvalidateRuleCache()

                local report = integration.BuildDebugReport()
                assert(report:find("Duplicate profile group name: Alpha [alpha, custom_alpha]", 1, true))
                assert(report:find("Duplicate runtime group name: Alpha [alpha, custom_alpha]", 1, true))
                assert(report:find("Active IC profile: account-wide", 1, true))
                assert(report:find("Category collision preflight: incomplete;", 1, true))
                local saved = this.accountWide.trackedRules.custom_alpha
                assert(saved.displayName == "Alpha" and saved.patterns[1] == "custom alpha"
                    and saved.addedPatterns == nil,
                    "Diagnostic collection must not normalize or otherwise change saved rules")
            end,
        },
        {
            name = "AutoCategory debug report never reports a clear collision preflight before initialization",
            run = function()
                NewFixture()
                local report = integration.BuildDebugReport()
                assert(report:find("Category collision preflight: incomplete;", 1, true))
                assert(not report:find("Category collision preflight: clear.", 1, true))
            end,
        },
        {
            name = "Group undo removes newly generated definitions without changing native assignments",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                this.UpdateEventRegistry, this.RefreshItemTrackerPanel = function() end, function() end
                this.RefreshCurrencyPanel = function() end
                local baseline = this.CaptureEditorState("groups")
                for _, context in ipairs(contexts) do
                    for _, row in ipairs(AutoCategory.saved.bags[context.bag].rules) do
                        if not row.icOwned then row.undoNativeMarker = "keep" end
                    end
                end
                this.CreateCustomRule("new_undo_group", "New undo group")
                assert(integration.ProjectAutoCategory())
                assert(this.GetRuntimeRules().new_undo_group)
                assert(this.RestoreEditorState("groups", baseline), this.autoCategoryFailure)
                assert(this.GetRuntimeRules().new_undo_group == nil)
                for _, context in ipairs(contexts) do
                    for _, row in ipairs(AutoCategory.saved.bags[context.bag].rules) do
                        assert(row.icRuleKey ~= "new_undo_group")
                        if not row.icOwned then assert(row.undoNativeMarker == "keep") end
                    end
                end
            end,
        },
        {
            name = "AutoCategory undo restores current page and shared inclusion without rewinding other pages",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true }, beta = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                this.UpdateEventRegistry, this.RefreshItemTrackerPanel = function() end, function() end
                local baseline = this.CaptureEditorState("autocategory", "backpack", "display")
                integration.MoveEntries({ ["ic:alpha"] = true }, "backpack", "display", "bottom")
                integration.MoveEntries({ ["ic:beta"] = true }, "bank", "matching", "top")
                local bank = this.CopySavedValue(this.accountWide.autoCategoryOrder.contexts.bank)
                integration.MoveEntries({ ["ic:beta"] = true }, "backpack", "matching", "top")
                local priority = this.CopySavedValue(this.accountWide.autoCategoryOrder.contexts.backpack.matching)
                assert(this.RestoreEditorState("autocategory", baseline, "backpack", "display"))
                assert(LibTimsUtilities.ValuesEqual(this.accountWide.autoCategoryOrder.contexts.bank, bank))
                assert(LibTimsUtilities.ValuesEqual(this.accountWide.autoCategoryOrder.contexts.backpack.matching, priority))
                assert(LibTimsUtilities.ValuesEqual(this.CaptureEditorState("autocategory", "backpack", "display"), baseline))
                integration.SetEntryIncluded("ic:alpha", "backpack", false)
                assert(this.RestoreEditorState("autocategory", baseline, "backpack", "display"))
                assert(IsIncluded("ic:alpha", "backpack"))
            end,
        },
        {
            name = "Undo rejects externally deleted categories without partially restoring saved or native state",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                local baseline = this.CaptureEditorState("autocategory", "backpack", "display")
                local bag = AutoCategory.saved.bags[contexts[1].bag].rules
                for index = #bag, 1, -1 do
                    if bag[index].name == "Selling" then table.remove(bag, index) end
                end
                local saved = this.CopySavedValue(this.accountWide)
                local native = this.CopySavedValue(AutoCategory.saved)
                local reported = false
                LibTimsUtilities.Messages.UserError = function() reported = true end
                assert(not this.RestoreEditorState("autocategory", baseline, "backpack", "display"))
                assert(reported and LibTimsUtilities.ValuesEqual(this.accountWide, saved)
                    and LibTimsUtilities.ValuesEqual(AutoCategory.saved, native))
            end,
        },
        {
            name = "Reset preserves per-area IC inclusion while replacing native exclusions and saved positions",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                assert(integration.SetEntryIncluded("ic:alpha", "bank", false))
                assert(integration.SetEntryIncluded("ic:beta", "craft_bag", true))
                assert(integration.SetEntryIncluded("ac:Selling", "bank", false))
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ShowIntegrationReset())
                ConfirmSetup()
                ConfirmSetup()
                assert(not integration.NeedsRecovery())
                assert(not IsIncluded("ic:alpha", "bank")
                    and IsIncluded("ic:alpha", "craft_bag")
                    and IsIncluded("ic:beta", "craft_bag")
                    and not IsIncluded("ic:beta", "bank"))
                local bank = this.accountWide.autoCategoryOrder.contexts.bank
                assert(not bank.hidden["ac:Selling"] and next(bank.displayPositions) == nil)
            end,
        },
        {
            name = "Context inclusion retains assignments and classifies Rare Mats in Craft Bag but not Bank after reload",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                local rule = this.accountWide.trackedRules.alpha
                local bankAssignment = FindAssignment("bank", "Alpha" .. icCategoryNameMarkupSuffix)
                bankAssignment.custom = { keep = true }
                assert(integration.SetEntryIncluded("ic:alpha", "bank", false))
                assert(not IsIncluded("ic:alpha", "bank")
                    and IsIncluded("ic:alpha", "craft_bag"))
                assert(this.accountWide.trackedRules.alpha == rule and rule.autoCategoryEnabled == true)
                assert(FindAssignment("bank", bankAssignment.name) == bankAssignment and bankAssignment.custom.keep)
                local function Classify(context)
                    local candidates = {}
                    for _, assignment in ipairs(AutoCategory.saved.bags[context].rules) do
                        candidates[#candidates + 1] = assignment
                    end
                    table.sort(candidates, function(a, b) return a.runpriority > b.runpriority end)
                    for _, assignment in ipairs(candidates) do
                        if assignment.icRuleKey == "__ic_other" then
                            return assignment.icRuleKey
                        end
                        if assignment.icRuleKey == "alpha" then
                            local previous = GetItemLinkName
                            GetItemLinkName = function(link) return link end
                            local matches = this.ItemMatchesRuntimeRule("alpha", this.GetRuntimeRules().alpha)
                            GetItemLinkName = previous
                            if matches then return assignment.icRuleKey end
                        end
                    end
                end
                assert(Classify(2) == "__ic_other" and Classify(6) == "alpha")
                this.InvalidateRuleCache()
                this.ValidateSavedRuleProfiles()
                assert(integration.ProjectAutoCategory())
                assert(Classify(2) == "__ic_other" and Classify(6) == "alpha")
                for _, context in ipairs(contexts) do
                    assert(integration.SetEntryIncluded("ic:alpha", context.key, false))
                    assert(FindAssignment(context.key, bankAssignment.name))
                end
                assert(this.accountWide.trackedRules.alpha == rule)
                assert(integration.SetEntryIncluded("ic:alpha", "craft_bag", true))
                assert(Classify(6) == "alpha" and Classify(2) == "__ic_other")
            end,
        },
        {
            name = "Other moves independently survives reload and copy and brackets new groups in every context",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true }, beta = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                local reference = "ic:__ic_other"
                for _, context in ipairs(contexts) do
                    local included = integration.GetIncludedSequence(context.key, "display")
                    assert(included[#included] == reference)
                    assert(integration.MoveEntries({ [reference] = true }, context.key, "display", "top"))
                end
                local other = FindAssignment("bank", "Other" .. icCategoryNameMarkupSuffix)
                local matching = other.runpriority
                assert(FindAssignment("bank", "Alpha" .. icCategoryNameMarkupSuffix).runpriority > matching)
                assert(FindAssignment("bank", "Gamma" .. icCategoryNameMarkupSuffix).runpriority < matching)
                this.ValidateSavedRuleProfiles()
                assert(integration.ProjectAutoCategory())
                assert(this.accountWide.autoCategoryOrder.contexts.bank.display[1] == reference)
                this.CreateCustomRule("new_group", "New Group")
                assert(integration.ProjectAutoCategory())
                for _, context in ipairs(contexts) do
                    local order = this.accountWide.autoCategoryOrder.contexts[context.key]
                    assert(order.display[1] == "ic:new_group" and order.display[2] == reference)
                    local priority = integration.GetIncludedSequence(context.key, "matching")
                    assert(priority[#priority] == "ic:new_group")
                end
                for _, value in ipairs(this.accountWide.autoCategoryOrder.contexts.bank.matching) do
                    assert(value ~= reference)
                end
                assert(integration.MoveEntries({ [reference] = true, ["ic:new_group"] = true },
                    "bank", "display", "bottom"))
                assert(integration.CopyBothOrders("bank", "craft_bag"))
                local source = integration.GetIncludedSequence("bank", "display")
                local destination = integration.GetIncludedSequence("craft_bag", "display")
                assert(table.concat(source, ",") == table.concat(destination, ","))
                local prepared = integration.PreflightAutoCategory({ bank = { matching = { reference } } })
                assert(prepared == nil and integration.NeedsRecovery())
            end,
        },
        {
            name = "AutoCategory numbered injections replace prior scenarios and exercise few repeated many and cutoff rows",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local groups = this.accountWide.trackedRules
                local savedOrder = this.accountWide.autoCategoryOrder
                local expectedCounts = { 3, 7, 30, 5 }
                local inactiveRows = { Assignment("Inactive", 91, 92,
                    { icOwned = true, icRuleKey = "other_character" }) }
                AutoCategory.charSaved.bags = { [1] = { rules = inactiveRows } }
                for _, scenario in ipairs({ 3, 1, 4, 2, 3, 3, 1 }) do
                    integration.InjectTestAssignment(scenario)
                    local counts = integration.VerifyTestAssignment()
                    assert(counts.test == expectedCounts[scenario]
                        and counts.unavailable == expectedCounts[scenario],
                        "A new scenario must replace, not accumulate, previous test rows")
                    local keys = {}
                    local preview = integration.GetProblemRowsMessage()
                    for _, record in ipairs(integration.unavailableAssignments) do
                        keys[record.ruleKey] = true
                        assert(record.ruleKey:find("_scenario" .. scenario .. "_", 1, true))
                        assert(preview:find(record.ruleKey, 1, true),
                            "Every scenario row must appear in the scrollable panel")
                    end
                    local unique = 0
                    for _ in pairs(keys) do unique = unique + 1 end
                    assert(unique == (scenario == 2 and 1 or expectedCounts[scenario]))
                    assert(integration.ShowAssignmentRepair())
                    local summary = shownSetup.data.summary
                    local shown = 0
                    for line in summary:gmatch("[^\n]+") do
                        if line:find(": IC DEV recovery test", 1, true) then shown = shown + 1 end
                    end
                    assert(shown == (expectedCounts[scenario] <= 5 and expectedCounts[scenario] or 3))
                    if scenario == 2 then
                        assert(preview:find("Furniture Vault:", 1, true)
                            and summary:find("4 more", 1, true))
                    elseif scenario == 3 then
                        assert(preview:find("Group 30", 1, true) and summary:find("27 more", 1, true))
                    end
                    assert(this.accountWide.trackedRules == groups and #inactiveRows == 1
                        and inactiveRows[1].icRuleKey == "other_character")
                    for _, context in ipairs(contexts) do
                        for _, mode in ipairs({ "display", "matching" }) do
                            assert(table.concat(this.accountWide.autoCategoryOrder.contexts[context.key][mode], ",")
                                == table.concat(savedOrder.contexts[context.key][mode], ","))
                        end
                    end
                end
                ConfirmSetup()
                assert(not integration.NeedsRecovery() and integration.VerifyTestAssignment().test == 0)
                integration.InjectTestAssignment(2)
                assert(integration.RemoveTestAssignment() == 7)
                assert(not integration.NeedsRecovery() and integration.VerifyTestAssignment().test == 0)
            end,
        },
        {
            name = "AutoCategory scenario replacement does not delete genuine mismatches",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.InjectTestAssignment(3)
                local bag = AutoCategory.saved.bags[1].rules
                local real = Assignment("Real malformed row", "invalid priority", 43,
                    { icOwned = true, icRuleKey = "real_missing_group" })
                bag[#bag + 1] = real
                assert(not pcall(integration.InjectTestAssignment, 1),
                    "Unrelated real failures must not be bypassed to install a scenario")
                local counts = integration.VerifyTestAssignment()
                assert(counts.test == 0 and counts.unavailable == 1 and bag[#bag] == real)
                assert(not pcall(integration.InjectTestAssignment, 9))
            end,
        },
        {
            name = "AutoCategory recovery scrollable lists every escaped row and confirmation bounds its preview",
            run = function()
                PrepareActive({})
                local previousRows = integration.unavailableAssignments
                integration.Fail("synthetic preview failure")
                integration.unavailableAssignments = {}
                assert(integration.GetProblemRowsMessage():find("No specific", 1, true))
                local records = integration.unavailableAssignments
                for index = 1, 21 do
                    records[index] = {
                        context = "backpack", ruleKey = "missing_" .. index,
                        line = { name = "Category " .. index .. "|cFFFFFF|r" },
                    }
                end
                local preview = integration.GetProblemRowsMessage()
                assert(preview:find("Problematic assignments (21)", 1, true)
                    and preview:find("Backpack: Category 1||cFFFFFF||r [key=missing_1]", 1, true)
                    and preview:find("[key=missing_20]", 1, true)
                    and preview:find("[key=missing_21]", 1, true))
                local bag = AutoCategory.saved.bags[1].rules
                for index = 1, 21 do
                    bag[#bag + 1] = Assignment("Category " .. index, "invalid priority", 43,
                        { icOwned = true, icRuleKey = "missing_" .. index })
                end
                this.RefreshAutoCategoryUI = function() end
                assert(not integration.RetrySynchronization())
                assert(integration.ShowAssignmentRepair())
                local summary = shownSetup.data.summary
                assert(summary:find("Remove 21 affected", 1, true)
                    and summary:find("Backpack: Category 3", 1, true)
                    and not summary:find("Backpack: Category 4", 1, true)
                    and summary:find("18 more", 1, true)
                    and summary:find("cancel and review", 1, true))
                local previousLog, recordedLines = this.DiagnosticLog
                this.DiagnosticLog = { Event = function(kind, _, lines, force)
                    assert(kind == "acFailure" and force == true)
                    recordedLines = lines
                    return true
                end }
                assert(integration.LogRecoveryDetails())
                assert(table.concat(recordedLines, "\n"):find("run priority is invalid", 1, true))
                this.DiagnosticLog = previousLog
                while #bag > 8 do table.remove(bag) end
                assert(not integration.RetrySynchronization())
                assert(integration.ShowAssignmentRepair())
                summary = shownSetup.data.summary
                assert(summary:find("Remove 5 affected", 1, true)
                    and summary:find("Backpack: Category 5", 1, true)
                    and not summary:find("more.", 1, true))
                integration.unavailableAssignments = previousRows
            end,
        },
        {
            name = "AutoCategory failures automatically record safe trace details only with logging enabled",
            run = function()
                for _, scenario in ipairs({ { true, false }, { false, false }, { true, true }, { false, true } }) do
                    local enabled, early = scenario[1], scenario[2]
                    local messages = {}
                    local addon = { accountWide = { diagnosticLoggingEnabled = enabled } }
                    local environment = setmetatable({
                        InventoryCompanion = addon,
                        GetTimeStamp = function() return 1 end,
                        GetGameTimeMilliseconds = function() return 2 end,
                        GetAPIVersion = function() return 101051 end,
                        IsESOPlusSubscriber = function() return true end,
                        GetUnitName = function() return "Synthetic" end,
                        GetCurrentCharacterId = function() return "1" end,
                        d = function(message) messages[#messages + 1] = message end,
                    }, { __index = _G })
                    for _, source in ipairs({ DiagnosticLogSource, AutoCategoryIntegrationSource }) do
                        setfenv(assert(loadstring(source)), environment)()
                    end
                    local log, ac = addon.DiagnosticLog, addon.AutoCategoryIntegration
                    log.Initialize()
                    local profile = addon.accountWide
                    if early then addon.accountWide = nil else log.Start() end
                    local before = enabled and 1 or 0
                    local trace = "synthetic failure\n" .. string.rep("x", 4001) .. "\nframe"
                    ac.Fail("synthetic failure", trace)
                    if early then
                        addon.accountWide = profile
                        log.Start()
                    end
                    ac.Fail("duplicate must not overwrite")
                    local events = log.GetStore().events
                    assert(#events == before + (enabled and 1 or 0),
                        "The initial failure must be logged exactly once, only when enabled")
                    assert(ac.IsFaulted() and addon.autoCategoryFailure == "synthetic failure")
                    if enabled then
                        local event = events[#events]
                        assert(event.kind == "acFailure" and table.concat(event.details, "") == trace:gsub("\n", ""))
                        for _, line in ipairs(event.details) do assert(#line <= 1900) end
                    end
                    local recorded, feedback = ac.LogRecoveryDetails()
                    assert(recorded and feedback:find("log out", 1, true))
                    assert(#events == before + (enabled and 2 or 1)
                        and addon.accountWide.diagnosticLoggingEnabled == enabled)
                end
            end,
        },
        {
            name = "AutoCategory Log error records the fault traceback and reports an unavailable log",
            run = function()
                PrepareActive({})
                this.RefreshAutoCategoryUI = function() end
                integration.Fail("synthetic marker failure", "synthetic marker failure\nstack traceback:\nframe")
                local previousLog, recordedLines = this.DiagnosticLog
                this.DiagnosticLog = { Event = function(kind, _, lines, force)
                    assert(kind == "acFailure" and force == true)
                    recordedLines = lines
                    return true
                end }
                assert(integration.LogRecoveryDetails())
                assert(table.concat(recordedLines, "\n")
                    == "synthetic marker failure\nstack traceback:\nframe")
                assert(integration.IsFaulted() and this.autoCategoryFailure == "synthetic marker failure")
                this.DiagnosticLog.Event = function() return nil, "malformed diagnostics" end
                local recorded, feedback = integration.LogRecoveryDetails()
                assert(not recorded and feedback:find("malformed diagnostics", 1, true))
                this.DiagnosticLog = previousLog
            end,
        },
        {
            name = "AutoCategory verification reports real mismatches separately and throws a copyable read-only report",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                AutoCategory.acctSaved.bags = AutoCategory.saved.bags
                local order, groups = this.accountWide.autoCategoryOrder, this.accountWide.trackedRules
                for _, context in ipairs(contexts) do
                    local rows = AutoCategory.saved.bags[context.bag].rules
                    rows[#rows + 1] = Assignment("Treasure Maps", 42, 43,
                        { icOwned = true, icRuleKey = "real_missing_group" })
                end
                local counts, report = integration.VerifyTestAssignment()
                assert(counts.test == 0 and counts.unavailable == 7 and counts.managed > 7)
                assert(report:find("AC profile: account-wide", 1, true)
                    and report:find("Reserved test row result: item gone", 1, true)
                    and report:find("Real assignment check: 7 unavailable", 1, true)
                    and report:find("real_missing_group", 1, true)
                    and report:find("does not prove a real repair succeeded", 1, true))
                local ok, thrown = pcall(integration.ShowTestVerification)
                assert(not ok and thrown == report and integration.lastVerificationReport == report)
                assert(not integration.NeedsRecovery() and this.accountWide.autoCategoryOrder == order
                    and this.accountWide.trackedRules == groups,
                    "Verification must not reconcile, build plans or fault integration")
                for _, context in ipairs(contexts) do
                    local rows = AutoCategory.saved.bags[context.bag].rules
                    assert(rows[#rows].icRuleKey == "real_missing_group")
                end
            end,
        },
        {
            name = "AutoCategory saved-data verification distinguishes repair from confirmed reset and setup again",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local messages = {}
                d = function(message) messages[#messages + 1] = message end
                local function Verify(expected)
                    messages = {}
                    local counts = integration.VerifyTestAssignment()
                    assert(messages[#messages - 1]:find(expected, 1, true))
                    return counts
                end
                integration.InjectTestAssignment()
                assert(Verify("test item still present").test == 1)
                assert(integration.ShowAssignmentRepair())
                ConfirmSetup()
                local repaired = Verify("item gone")
                assert(repaired.test == 0 and repaired.managed > 0)
                integration.InjectTestAssignment()
                local profile = this.accountWide
                local groups, order, items = profile.trackedRules, profile.autoCategoryOrder, profile.trackedItems
                local characterOrder = this.character.autoCategoryOrder
                local nativeRows = {}
                for _, context in ipairs(contexts) do
                    nativeRows[context.key] = {}
                    for _, row in ipairs(AutoCategory.saved.bags[context.bag].rules) do
                        if row.icOwned ~= true then
                            nativeRows[context.key][#nativeRows[context.key] + 1] = {
                                row = row, name = row.name, runpriority = row.runpriority,
                                showpriority = row.showpriority, isHidden = row.isHidden,
                            }
                        end
                    end
                end
                local inactive = { bags = { [1] = { rules = {
                    Assignment("Inactive", 91, 92, { icOwned = true, icRuleKey = "other_character" }),
                } } } }
                AutoCategory.charSaved = inactive
                assert(integration.ShowIntegrationReset())
                assert(shownSetup.data.summary:find("Custom integration ordering WILL BE LOST", 1, true))
                assert(profile.autoCategoryOrder == order and profile.autoCategoryIntegrationEnabled == true,
                    "Reset preview must not change saved data")
                ConfirmSetup()
                assert(shownSetup.definition.radioButtons ~= nil, "Reset must ask for the new arrangement before writing")
                assert(profile.autoCategoryOrder == order and profile.autoCategoryIntegrationEnabled == true)
                CancelSetup()
                assert(profile.autoCategoryOrder == order, "Cancelling arrangement must preserve the previous setup")
                assert(integration.ShowIntegrationReset())
                ConfirmSetup()
                ConfirmSetup(2)
                assert(not integration.NeedsRecovery() and integration.IsEditorActive())
                local reset = Verify("item gone")
                assert(reset.test == 0 and reset.managed > 0 and reset.native == repaired.native)
                assert(profile.trackedRules == groups and profile.trackedItems == items
                    and profile.trackedRules.alpha.autoCategoryEnabled == true
                    and profile.autoCategoryIntegrationEnabled == true and profile.autoCategorySetupComplete == true
                    and this.character.autoCategoryOrder == characterOrder
                    and AutoCategory.charSaved == inactive and #inactive.bags[1].rules == 1)
                for _, context in ipairs(contexts) do
                    assert(not profile.autoCategoryOrder.contexts[context.key].hidden["ic:alpha"]
                        and profile.autoCategoryOrder.contexts[context.key].hidden["ic:beta"]
                        and profile.autoCategoryOrder.contexts[context.key].hidden["ic:gamma"]
                        and next(profile.autoCategoryOrder.contexts[context.key].displayPositions) == nil)
                    for index, previous in ipairs(nativeRows[context.key]) do
                        local row = AutoCategory.saved.bags[context.bag].rules[index]
                        assert(row == previous.row and row.name == previous.name and row.isHidden == previous.isHidden,
                            "Reset must preserve native assignments and unrelated fields")
                    end
                end
                assert(integration.lastResetBackup.fields.autoCategoryOrder == order)
                assert(profile.autoCategorySetupComplete and integration.IsEditorActive()
                    and not integration.IsAwaitingSetup())
            end,
        },
        {
            name = "AutoCategory retry, repair, reset and setup redraw the settings page and the editor as often as they should",
            run = function()
                local redraws
                local function Expect(what, expected, action)
                    redraws = 0
                    this.RefreshAutoCategoryUI = function() redraws = redraws + 1 end
                    action()
                    assert(redraws == expected, what .. " redraws " .. redraws .. " times, not " .. expected)
                end
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.Fail("Synthetic failure")
                Expect("A retry that works", 2, function() assert(integration.RetrySynchronization()) end)
                integration.InjectTestAssignment()
                assert(integration.ShowAssignmentRepair())
                Expect("A repair", 2, ConfirmSetup)
                assert(integration.ShowIntegrationReset())
                Expect("The question before a reset", 0, ConfirmSetup)
                Expect("A reset", 2, ConfirmSetup)
                PrepareInitialSetup()
                Expect("The setup window", 0, function() this.SetAutoCategoryIntegrationEnabled(true) end)
                Expect("Cancel in the setup window", 1, CancelSetup)
                Expect("Closing the setup window", 1, function() shownSetup.definition.noChoiceCallback(shownSetup) end)
                this.character.useCharacterItemList = true
                Expect("A choice for a profile that is no longer in use", 1, ConfirmSetup)
                this.character.useCharacterItemList = false
                Expect("The setup", 2, ConfirmSetup)
                assert(this.accountWide.autoCategorySetupComplete)
            end,
        },
        {
            name = "AutoCategory reset rolls back assignments and settings if cache refresh fails",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.InjectTestAssignment()
                local profile = this.accountWide
                local order, bag = profile.autoCategoryOrder, AutoCategory.saved.bags[1].rules
                local count, injected = #bag, bag[#bag]
                assert(integration.ShowIntegrationReset())
                AutoCategory.cacheInitBag = function() error("synthetic reset cache failure") end
                ConfirmSetup()
                ConfirmSetup()
                assert(integration.NeedsRecovery() and not integration.IsAwaitingSetup()
                    and profile.autoCategoryOrder == order and profile.autoCategoryIntegrationEnabled == true
                    and #bag == count and bag[#bag] == injected)
            end,
        },
        {
            name = "AutoCategory reset refuses sparse assignment lists instead of silently dropping unidentified rows",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.Fail("synthetic failure")
                local bag = AutoCategory.saved.bags[1].rules
                local row = bag[2]
                bag[2] = nil
                assert(not integration.ShowIntegrationReset())
                assert(bag[2] == nil and bag[3] ~= nil and this.accountWide.autoCategoryIntegrationEnabled)
                bag[2] = row
            end,
        },
        {
            name = "AutoCategory reset refuses profile changes after confirmation without deleting assignments",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.Fail("synthetic failure")
                assert(integration.ShowIntegrationReset())
                local bag = AutoCategory.saved.bags[1].rules
                local count = #bag
                shownSetup.data.profile = this.character
                ConfirmSetup()
                assert(not pcall(ConfirmSetup))
                assert(#bag == count and this.accountWide.autoCategoryIntegrationEnabled)
            end,
        },
        {
            name = "AutoCategory orphan survives plugin startup again and can be repaired from reloaded saved tables",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.InjectTestAssignment()
                local previousRepairDialog = setupDialogs["InventoryCompanion_AUTOCATEGORY_REPAIR"]
                local reloaded, RestoreIntegration = ReloadIntegration()
                this.autoCategoryFailure = nil
                this.autoCategoryFailureTraceback = nil
                AutoCategory.Inited = false
                AutoCategory.Plugins = {}
                local _, scheduled = InstallHooks()
                reloaded.Initialize()
                AutoCategory.Plugins["Inventory Companion"].initialize()
                AutoCategory.Inited = true
                assert(#scheduled == 1)
                scheduled[1]()
                assert(reloaded.NeedsRecovery() and reloaded.IsPanelAvailable()
                    and this.GetAutoCategoryState().configuredEnabled and not this.GetAutoCategoryState().enabled)
                assert(reloaded.ShowAssignmentRepair())
                ConfirmSetup()
                assert(not reloaded.NeedsRecovery() and reloaded.IsEditorActive())
                RestoreIntegration()
                setupDialogs["InventoryCompanion_AUTOCATEGORY_REPAIR"] = previousRepairDialog
            end,
        },
        {
            name = "AutoCategory injected saved assignment is removed by confirmed repair without touching other data",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local ac, profile = AutoCategory, this.accountWide
                local order, groups = profile.autoCategoryOrder, profile.trackedRules
                local before = {}
                for _, context in ipairs(contexts) do
                    before[context.key] = {}
                    for index, row in ipairs(ac.saved.bags[context.bag].rules) do
                        before[context.key][index] = {
                            row = row, name = row.name, runpriority = row.runpriority,
                            showpriority = row.showpriority, isHidden = row.isHidden,
                        }
                    end
                end
                local inactive = { bags = { [1] = { rules = {
                    Assignment("Inactive", 91, 92, { icOwned = true, icRuleKey = "other_character" }),
                } } } }
                ac.charSaved = inactive
                integration.InjectTestAssignment()
                local bag = ac.saved.bags[1].rules
                local injected = bag[#bag]
                assert(#bag == #before.backpack + 1 and injected.icOwned == true
                    and this.GetRuntimeRules()[injected.icRuleKey] == nil)
                assert(integration.CanRepairAssignments() and integration.NeedsRecovery())
                assert(profile.autoCategoryOrder == order and profile.trackedRules == groups
                    and profile.autoCategoryIntegrationEnabled == true)
                assert(not integration.RetrySynchronization(), "Retry must not remove damaged saved assignments")
                assert(bag[#bag] == injected)
                local previousInventory, previousShared = PLAYER_INVENTORY, SHARED_INVENTORY
                local cached = { AC_hash = "stale bank classification", AC_categoryName = "Old category",
                    bagId = 2, slotIndex = 155, stackCount = 17 }
                local shared = { AC_hash = "stale detached bank classification", stackCount = 3 }
                SHARED_INVENTORY = { GetBagCache = function(_, bagId)
                    assert(bagId == 2)
                    return { [156] = shared }
                end }
                PLAYER_INVENTORY = { inventories = {
                    [12] = { backingBags = { 2 }, slots = { [2] = { [155] = cached } } },
                } }
                ac.RefreshList = function()
                    assert(cached.AC_hash == nil and shared.AC_hash == nil,
                        "Repair must invalidate item classifications before refreshing AC")
                end
                assert(integration.ShowAssignmentRepair())
                assert(shownSetup.definition.mainText.text(shownSetup):find(injected.name, 1, true))
                assert(bag[#bag] == injected and profile.autoCategoryOrder == order
                    and cached.AC_hash ~= nil and shared.AC_hash ~= nil,
                    "Preview must not edit assignments or order")
                ConfirmSetup()
                assert(cached.AC_hash == nil and cached.AC_categoryName == "Old category"
                    and cached.bagId == 2 and cached.slotIndex == 155 and cached.stackCount == 17
                    and shared.AC_hash == nil and shared.stackCount == 3,
                    "Confirmed repair must invalidate only the cached item hash")
                PLAYER_INVENTORY, SHARED_INVENTORY = previousInventory, previousShared
                assert(not integration.NeedsRecovery() and integration.IsEditorActive())
                assert(#integration.lastRepairBackup.rows == 1
                    and integration.lastRepairBackup.rows[1].line.icRuleKey == injected.icRuleKey
                    and integration.lastRepairBackup.rows[1].line ~= injected)
                for _, context in ipairs(contexts) do
                    local rows = ac.saved.bags[context.bag].rules
                    assert(#rows == #before[context.key], "Only the injected row should be removed")
                    for index, previous in ipairs(before[context.key]) do
                        local row = rows[index]
                        assert(row == previous.row and row.name == previous.name
                            and row.runpriority == previous.runpriority and row.showpriority == previous.showpriority
                            and row.isHidden == previous.isHidden, "Existing assignments must be unchanged")
                    end
                    for _, mode in ipairs({ "display", "matching" }) do
                        assert(table.concat(profile.autoCategoryOrder.contexts[context.key][mode], ",")
                            == table.concat(order.contexts[context.key][mode], ","))
                    end
                end
                assert(profile.trackedRules == groups and ac.charSaved == inactive
                    and inactive.bags[1].rules[1].icRuleKey == "other_character")
            end,
        },
        {
            name = "AutoCategory saved-data test cleanup removes only its own row and retries recovery",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local bag = AutoCategory.saved.bags[1].rules
                local count = #bag
                integration.InjectTestAssignment()
                integration.InjectTestAssignment()
                assert(#bag == count + 1, "Repeated injection must replace the prior row without accumulating rows")
                assert(integration.RemoveTestAssignment() == 1)
                assert(#bag == count and not integration.NeedsRecovery())
                assert(integration.RemoveTestAssignment() == 0 and #bag == count)
            end,
        },
        {
            name = "AutoCategory assignment repair rolls back when synchronization fails and refuses incomplete runtime",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.InjectTestAssignment()
                local bag = AutoCategory.saved.bags[1].rules
                local injected = bag[#bag]
                local count, order = #bag, this.accountWide.autoCategoryOrder
                local originalRules = this.GetRuntimeRules
                this.GetRuntimeRules = function() return {} end
                assert(not integration.ShowAssignmentRepair())
                this.GetRuntimeRules = originalRules
                assert(#bag == count and bag[#bag] == injected and this.accountWide.autoCategoryOrder == order)
                assert(integration.ShowAssignmentRepair())
                local cacheInit = AutoCategory.cacheInitBag
                AutoCategory.cacheInitBag = function() error("synthetic repair refresh failure") end
                ConfirmSetup()
                AutoCategory.cacheInitBag = cacheInit
                assert(integration.NeedsRecovery() and #bag == count and bag[#bag] == injected
                    and this.accountWide.autoCategoryOrder == order,
                    "Failed repair must restore assignments and retain saved order")
            end,
        },
        {
            name = "AutoCategory assignment repair restores data when post-projection UI refresh fails",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.InjectTestAssignment()
                local bag = AutoCategory.saved.bags[1].rules
                local count, injected, order = #bag, bag[#bag], this.accountWide.autoCategoryOrder
                assert(integration.ShowAssignmentRepair())
                this.RefreshAutoCategoryUI = function()
                    if not integration.NeedsRecovery() then error("synthetic post-projection UI failure") end
                end
                ConfirmSetup()
                assert(integration.NeedsRecovery() and #bag == count and bag[#bag] == injected
                    and this.accountWide.autoCategoryOrder == order)
                this.RefreshAutoCategoryUI = function() end
            end,
        },
        {
            name = "AutoCategory assignment repair refuses a changed profile or candidate after confirmation",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                integration.InjectTestAssignment()
                assert(integration.ShowAssignmentRepair())
                local bag = AutoCategory.saved.bags[1].rules
                local count = #bag
                local row = bag[count]
                row.showpriority = 17
                assert(not pcall(ConfirmSetup), "Changed candidates must require a fresh confirmation")
                assert(#bag == count and bag[count] == row and row.showpriority == 17)
                assert(integration.ShowAssignmentRepair())
                shownSetup.data.profile = this.character
                assert(not pcall(ConfirmSetup), "A changed profile must prevent repair")
                assert(#bag == count and bag[count] == row)
            end,
        },
        {
            name = "AutoCategory recovery invalidates shared bank records absent from UI slot tables",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local previousInventory, previousShared = PLAYER_INVENTORY, SHARED_INVENTORY
                local bank = { AC_hash = "unchanged item hash", AC_categoryName = "Other", stackCount = 17 }
                local subscriber = { AC_hash = "unchanged subscriber hash", AC_matched = false, stackCount = 3 }
                local caches = { [2] = { [155] = bank }, [6] = { [0] = subscriber } }
                local requested = {}
                SHARED_INVENTORY = {
                    GetBagCache = function(_, bagId)
                        requested[bagId] = true
                        return caches[bagId]
                    end,
                    GetOrCreateBagCache = function() error("Recovery must not populate inventory caches") end,
                }
                PLAYER_INVENTORY = { inventories = {
                    [12] = { backingBags = { 2, 6 }, slots = { [2] = {}, [6] = {} } },
                    [13] = { backingBags = { 3 }, slots = {} },
                } }
                local refreshes = 0
                AutoCategory.RefreshList = function()
                    assert(bank.AC_hash == nil and subscriber.AC_hash == nil,
                        "Recovery must invalidate shared records before a bank rebuild can reuse them")
                    refreshes = refreshes + 1
                end
                integration.Fail("Synthetic bank cache recovery")
                assert(integration.RetrySynchronization(), this.autoCategoryFailure)
                assert(refreshes == #contexts and requested[2] and requested[6] and requested[3])
                assert(caches[3] == nil and bank.AC_categoryName == "Other" and bank.stackCount == 17
                    and subscriber.AC_matched == false and subscriber.stackCount == 3)
                PLAYER_INVENTORY.inventories[12].slots[2] = SHARED_INVENTORY:GetBagCache(2)
                assert(PLAYER_INVENTORY.inventories[12].slots[2][155].AC_hash == nil,
                    "The bank must receive invalidated data immediately, without waiting for AC's timeout")
                PLAYER_INVENTORY, SHARED_INVENTORY = previousInventory, previousShared
            end,
        },
        {
            name = "AutoCategory retry clears visible and hidden item caches before refresh without changing priorities",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local order = this.accountWide.autoCategoryOrder
                local before = {}
                for _, context in ipairs(contexts) do
                    before[context.key] = { display = table.concat(order.contexts[context.key].display, ","),
                        matching = table.concat(order.contexts[context.key].matching, ","), priorities = {} }
                    for index, row in ipairs(AutoCategory.saved.bags[context.bag].rules) do
                        before[context.key].priorities[index] = { row.runpriority, row.showpriority }
                    end
                end
                local previousInventory = PLAYER_INVENTORY
                local bank = { AC_hash = "stale bank result", AC_matched = false, stackCount = 17 }
                local backpack = { AC_hash = "stale backpack result", AC_categoryName = "Old category", slotIndex = 0 }
                local hidden = { AC_hash = "stale hidden result", unrelated = true }
                PLAYER_INVENTORY = { inventories = {
                    [11] = { slots = { [1] = { [0] = backpack, metadata = false }, [2] = { [155] = bank } } },
                    [12] = { slots = { [2] = { [155] = bank } } },
                    [13] = { slots = { [3] = { [4] = hidden }, metadata = "not a bag" } },
                    [14] = { unrelated = true }, metadata = 42,
                } }
                local refreshes = 0
                AutoCategory.RefreshList = function(_, evenIfHidden)
                    assert(bank.AC_hash == nil and backpack.AC_hash == nil and hidden.AC_hash == nil,
                        "All cached item hashes must be invalidated before the first AC refresh")
                    assert(evenIfHidden == false, "Recovery must not force hidden inventories to rebuild")
                    refreshes = refreshes + 1
                end
                integration.Fail("Synthetic cached classification failure")
                this.accountWide.autoCategorySetupComplete = "malformed"
                assert(not integration.RetrySynchronization())
                assert(bank.AC_hash ~= nil and refreshes == 0,
                    "An invalid recovery must not touch the item cache")
                this.accountWide.autoCategorySetupComplete = true
                assert(integration.RetrySynchronization(), this.autoCategoryFailure)
                assert(refreshes == #contexts and bank.AC_matched == false and bank.stackCount == 17
                    and backpack.AC_categoryName == "Old category" and backpack.slotIndex == 0
                    and hidden.unrelated == true, "Only classification hashes may be changed")
                for _, context in ipairs(contexts) do
                    local saved = this.accountWide.autoCategoryOrder.contexts[context.key]
                    local original = before[context.key]
                    assert(table.concat(saved.display, ",") == original.display
                        and table.concat(saved.matching, ",") == original.matching)
                    for index, row in ipairs(AutoCategory.saved.bags[context.bag].rules) do
                        assert(row.runpriority == original.priorities[index][1]
                            and row.showpriority == original.priorities[index][2])
                    end
                end
                PLAYER_INVENTORY = previousInventory
            end,
        },
        {
            name = "AutoCategory failed state preserves boolean enablement and blocks writes until retry succeeds",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                InstallHooks()
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local prepared = integration.PreflightAutoCategory()
                local profile = this.accountWide
                local order, rules = profile.autoCategoryOrder, profile.trackedRules
                local bag = AutoCategory.saved.bags[1].rules
                local count = #bag
                integration.Fail("Synthetic dependency failure")
                local status, message = integration.GetStatus()
                assert(status == "error"
                    and message:find("IC Settings > Integrations > AutoCategory > Settings.", 1, true),
                    "Recovery guidance must point to the remaining Settings button")
                local state = this.GetAutoCategoryState()
                assert(state.configuredEnabled == true and state.enabled == false and state.failed == true)
                assert(type(state.enabled) == "boolean" and type(state.failed) == "boolean")
                assert(profile.autoCategoryIntegrationEnabled == true and profile.autoCategoryOrder == order
                    and profile.trackedRules == rules and #bag == count,
                    "Forced failure must not edit saved data")
                assert(integration.IsPanelAvailable() and not integration.IsEditorActive())
                assert(integration.ProjectAutoCategory(prepared) == false and #bag == count,
                    "A prepared plan must not bypass failure gating")
                assert(integration.SetEntryIncluded("ic:alpha", "backpack", false) == false)
                assert(profile.trackedRules.alpha.autoCategoryEnabled == true)
                assert(integration.RetrySynchronization(), this.autoCategoryFailure)
                state = this.GetAutoCategoryState()
                assert(state.configuredEnabled and state.enabled and not state.failed)
                assert(integration.IsEditorActive() and integration.IsPanelAvailable())
                assert(profile.trackedRules == rules and profile.trackedRules.alpha.autoCategoryEnabled)
                assert(integration.ForceTestFailure == nil, "Production must not expose a failure simulator")
                profile.autoCategoryIntegrationEnabled = nil
                state = this.GetAutoCategoryState()
                assert(not state.enabled and not state.configuredEnabled and not state.failed)
                assert(integration.IsPanelAvailable() and not integration.IsEditorActive(),
                    "Loaded but off retains the enablement panel")
            end,
        },
        {
            name = "AutoCategory retry retains recovery UI and data when validation still fails",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                InstallHooks()
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local profile = this.accountWide
                local order = profile.autoCategoryOrder
                local count = #AutoCategory.saved.bags[1].rules
                profile.autoCategorySetupComplete = "malformed"
                integration.Fail("Saved integration data needs validation")
                assert(not integration.RetrySynchronization())
                assert(integration.IsFaulted() and integration.NeedsRecovery() and integration.IsPanelAvailable())
                assert(this.autoCategoryFailure:find("autoCategorySetupComplete must be boolean", 1, true))
                assert(profile.autoCategorySetupComplete == "malformed" and profile.autoCategoryOrder == order
                    and profile.autoCategoryIntegrationEnabled == true and #AutoCategory.saved.bags[1].rules == count,
                    "An unsuccessful retry must not normalize away or overwrite damaged data")
                profile.autoCategorySetupComplete = true
                assert(integration.RetrySynchronization(), this.autoCategoryFailure)
            end,
        },
        {
            name = "AutoCategory stale assignments synchronize automatically and restore AC-side settings on return",
            run = function()
                PrepareActive({})
                InstallHooks()
                this.RefreshAutoCategoryUI = function() end
                local bag = AutoCategory.saved.bags[1].rules
                local orphan = Assignment("Missing", 42, 43, { icOwned = true, icRuleKey = "custom_missing" })
                bag[#bag + 1] = orphan
                orphan.customSetting = { preserve = "AC-side value" }
                assert(integration.ProjectAutoCategory())
                assert(not integration.NeedsRecovery() and integration.IsEditorActive())
                assert(AutoCategory.saved.bags[1].icAssignmentTemplates.custom_missing.customSetting.preserve == "AC-side value")
                for _, row in ipairs(bag) do assert(row ~= orphan) end
                this.accountWide.trackedRules.custom_missing = {
                    displayName = "Missing", addedPatterns = { "missing" }, autoCategoryEnabled = true,
                }
                this.InvalidateRuleCache()
                assert(integration.ProjectAutoCategory())
                local restored = FindAssignment("backpack", "Missing" .. icCategoryNameMarkupSuffix)
                assert(restored and restored.customSetting.preserve == "AC-side value")
            end,
        },
        {
            name = "AutoCategory bulk movement preserves contiguous blocks and separated selections",
            run = function()
                local sequence = { "ac:A", "ic:alpha", "ic:beta", "ac:B", "ac:C" }
                local block = { ["ic:alpha"] = true, ["ic:beta"] = true }
                local moved, changed = LibTimsUtilities.MoveSelected(sequence, block, -1)
                assert(changed and Names(moved) == "alpha,beta,A,B,C", Names(moved))
                moved = LibTimsUtilities.MoveSelected(sequence, block, 1)
                assert(Names(moved) == "A,B,alpha,beta,C", Names(moved))
                local separated = { ["ic:alpha"] = true, ["ac:B"] = true }
                moved = LibTimsUtilities.MoveSelected(sequence, separated, -1)
                assert(Names(moved) == "alpha,A,B,beta,C", Names(moved))
                moved = LibTimsUtilities.MoveSelected(sequence, separated, "top")
                assert(Names(moved) == "alpha,B,A,beta,C")
                moved = LibTimsUtilities.MoveSelected(sequence, separated, "bottom")
                assert(Names(moved) == "A,beta,C,alpha,B")
                assert(Names(sequence) == "A,alpha,beta,B,C", "Movement must not mutate its input")
                local ok = pcall(LibTimsUtilities.MoveSelected, sequence, { missing = true }, 1)
                assert(not ok, "Missing selected references must fail")
            end,
        },
        {
            name = "AutoCategory bulk jumps equal repeated single steps for every selection including merging and boundaries",
            run = function()
                local sequence = { "ac:1", "ic:2", "ac:3", "ic:4", "ac:5", "ic:6", "ac:7" }
                for mask = 0, 127 do
                    local selection = {}
                    for index, reference in ipairs(sequence) do
                        if math.floor(mask / 2 ^ (index - 1)) % 2 == 1 then selection[reference] = true end
                    end
                    for _, movement in ipairs({ -10, -5, -1, 1, 5, 10, "top", "bottom" }) do
                        local moved = LibTimsUtilities.MoveSelected(sequence, selection, movement)
                        local selectedBefore, otherBefore, selectedAfter, otherAfter = {}, {}, {}, {}
                        for _, reference in ipairs(sequence) do
                            local target = selection[reference] and selectedBefore or otherBefore
                            target[#target + 1] = reference
                        end
                        for _, reference in ipairs(moved) do
                            local target = selection[reference] and selectedAfter or otherAfter
                            target[#target + 1] = reference
                        end
                        assert(#moved == #sequence and Names(selectedBefore) == Names(selectedAfter)
                            and Names(otherBefore) == Names(otherAfter), "Movement changed membership or relative order")
                        if type(movement) == "number" then
                            local repeated = sequence
                            for _ = 1, math.abs(movement) do
                                repeated = LibTimsUtilities.MoveSelected(repeated, selection, movement < 0 and -1 or 1)
                            end
                            assert(Names(moved) == Names(repeated), "Jump differs from repeated steps")
                        end
                    end
                end
                local moved = LibTimsUtilities.MoveSelected(sequence, { ["ac:1"] = true, ["ac:3"] = true }, -1)
                assert(Names(moved) == "1,3,2,4,5,6,7", "Only the boundary run should remain pinned")
            end,
        },
        {
            name = "AutoCategory bulk operations apply immediately once and isolate context and mode",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true }, beta = { autoCategoryEnabled = true } })
                local _, scheduled = InstallHooks()
                assert(integration.ProjectAutoCategory(), this.autoCategoryFailure)
                local saved = this.accountWide.autoCategoryOrder
                local oldMatching = Names(saved.contexts.backpack.matching)
                local oldBank = Names(saved.contexts.bank.display)
                local callbacks = #scheduled
                local selection = { ["ic:alpha"] = true, ["ic:beta"] = true }
                assert(integration.MoveEntries(selection, "backpack", "display", -10), this.autoCategoryFailure)
                assert(#scheduled == callbacks, "Bulk movement must apply without scheduling a deferred apply")
                local orders = this.accountWide.autoCategoryOrder.contexts
                assert(Names(orders.backpack.display) == "alpha,beta,New,Selling,Low level,gamma")
                assert(Names(orders.backpack.matching) == oldMatching and Names(orders.bank.display) == oldBank)
                local bag
                for _, context in ipairs(contexts) do
                    if context.key == "backpack" then bag = AutoCategory.saved.bags[context.bag] end
                end
                local alpha
                for _, assignment in ipairs(bag.rules) do
                    if assignment.icRuleKey == "alpha" then alpha = assignment end
                end
                assert(alpha.showpriority == 1000, "AutoCategory must receive the moved order immediately")
                assert(not integration.MoveEntries(selection, "backpack", "display", -1))
            end,
        },
        {
            name = "Renaming a participating group updates its AutoCategory heading",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local _, scheduled = InstallHooks()
                integration.OnRuleMutation = originalOnRuleMutation
                assert(integration.ProjectAutoCategory(), this.autoCategoryFailure)
                local oldName = "Alpha" .. icCategoryNameMarkupSuffix
                assert(FindAssignment("backpack", oldName), "Initial AutoCategory heading is missing")

                this.UpdateRuleProperty("alpha", "displayName", "Alpha Prime")
                assert(#scheduled == 1, "Group rename must schedule AutoCategory reconciliation")
                scheduled[1]()

                assert(not integration.IsFaulted(), this.autoCategoryFailure)
                assert(FindAssignment("backpack", "Alpha Prime" .. icCategoryNameMarkupSuffix),
                    "Renamed group must update its AutoCategory heading")
                assert(not FindAssignment("backpack", oldName), "Old AutoCategory heading must be removed")
            end,
        },
        {
            name = "AutoCategory timing reports a slow move with phases without disabling integration",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true }, beta = { autoCategoryEnabled = true } })
                this.AutoCategoryTestClock.Reset()
                InstallHooks()
                assert(integration.ProjectAutoCategory(), this.autoCategoryFailure)
                local refreshList = AutoCategory.RefreshList
                local forcedRefreshes = 0
                AutoCategory.RefreshList = function(inventoryType, evenIfHidden)
                    if evenIfHidden ~= false then forcedRefreshes = forcedRefreshes + 1 end
                    this.AutoCategoryTestClock.Advance(150)
                    return refreshList(inventoryType, evenIfHidden)
                end
                local ok, report = pcall(integration.TimeAction, "editor", "move", integration.TimingSnapshot,
                    integration.MoveEntries, { ["ic:beta"] = true }, "backpack", "display", -1)
                AutoCategory.RefreshList = refreshList
                assert(ok, "A slow move must report to chat without raising: " .. tostring(report))
                assert(forcedRefreshes == 0, "Projection must not force hidden inventories to rebuild")
                report = tostring(integration.Timing.lastSlowReport)
                assert(report:find("editor: move took 150 ms synchronously", 1, true), report)
                assert(report:find("\n  MoveEntries: 150 ms", 1, true), report)
                assert(report:find("ProjectPlans: 150 ms", 1, true), report)
                assert(report:find("AutoCategory RefreshList backpack: 150 ms", 1, true), report)
                assert(not integration.IsFaulted(), "Timing reports must not disable integration")
            end,
        },
        {
            name = "AutoCategory timing reports an integration failure caught during a slow action",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.AutoCategoryTestClock.Reset()
                local ok, failure = pcall(integration.TimeAction, "editor", "failing click", integration.TimingSnapshot,
                    integration.Run, function()
                        this.AutoCategoryTestClock.Advance(150)
                        error("simulated editor defect")
                    end)
                assert(ok, "Run absorbs the failure and the timing report goes to chat: " .. tostring(failure))
                local report = tostring(integration.Timing.lastSlowReport)
                assert(report:find("Integration failed during this action: ", 1, true)
                    and report:find("simulated editor defect", 1, true), report)
                assert(integration.IsFaulted())
            end,
        },
        {
            name = "AutoCategory timing raises integration failures with a traceback next frame only in Debug Mode",
            run = function()
                local function FailingDefect() error("simulated integration defect") end
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.AutoCategoryTestClock.Reset()
                this.AutoCategoryTestClock.RunFrame()
                assert(integration.Run(FailingDefect) == false, "The failing caller must still get false")
                assert(integration.IsFaulted(), "Debug Mode must still disable the integration")
                local ok, report = pcall(this.AutoCategoryTestClock.RunFrame)
                report = tostring(report)
                assert(not ok and report:find("synchronization stopped after this failure", 1, true)
                    and report:find("simulated integration defect", 1, true)
                    and report:find("stack traceback", 1, true), report)
                assert(this.AutoCategoryTestClock.RunFrame() == 0, "The failure report must unregister before raising")
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.Run(FailingDefect) == false and integration.IsFaulted())
                assert(this.AutoCategoryTestClock.RunFrame() == 0, "Debug Mode off must only warn in chat")
            end,
        },
        {
            name = "AutoCategory profile boundary validation runs at load, not on every matcher rule read",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.accountWide.autoCategorySetupComplete = "not a boolean"
                this.GetRuntimeRules()
                assert(not integration.IsFaulted(), "Hot-path rule reads must not repeat boundary validation")
                this.ValidateSavedRuleProfiles()
                assert(integration.IsFaulted() and this.autoCategoryFailure:find("autoCategorySetupComplete", 1, true),
                    "Load-boundary validation must still catch malformed saved data")
            end,
        },
        {
            name = "First enable prompts with IC first and cancellation leaves all saved choices unchanged",
            run = function()
                PrepareInitialSetup()
                local profile = this.accountWide
                local rules, order = profile.trackedRules, profile.autoCategoryOrder
                assert(this.SetAutoCategoryIntegrationEnabled(true) == false)
                assert(not integration.IsFaulted(), this.autoCategoryFailure)
                assert(shownSetup, "Enabling must open the setup dialog instead of publishing enablement")
                local radios = shownSetup.definition.radioButtons
                assert(radios[1].text == "Near the top (default)" and radios[1].data == "ic")
                assert(radios[2].text == "At the bottom" and radios[2].data == "ac")
                assert(shownSetup.radioButtonGroup:GetClickedButton().data == "ic",
                    "Near the top must be the preselected default")
                CancelSetup()
                shownSetup.definition.noChoiceCallback(shownSetup)
                shownSetup.ClearRadio()
                local ok, failure = pcall(shownSetup.definition.buttons[1].callback, shownSetup)
                assert(not ok and tostring(failure):find("no selected arrangement", 1, true),
                    "Confirm without a selected radio choice must fail explicitly")
                assert(profile.autoCategoryIntegrationEnabled == nil and profile.autoCategorySetupComplete == nil)
                assert(profile.trackedRules == rules and next(rules) == nil and profile.autoCategoryOrder == order)
                assert(#AutoCategory.saved.bags[1].rules == 3)
            end,
        },
        {
            name = "Prefer IC seeds all Show and Notify destinations once and places groups after New in seven contexts",
            run = function()
                PrepareInitialSetup()
                local off = { showBackpack = false, showBank = false, notifyChat = false, notifyHud = false }
                this.accountWide.trackedRules = {
                    alpha = { display = { showBackpack = false, showBank = true } },
                    beta = { display = { showBackpack = false, showBank = false, notifyChat = true } },
                    gamma = { display = { showBackpack = false, showBank = false, notifyHud = true, isHidden = true } },
                    dormant = { displayName = "Dormant", display = off },
                    backpack = { displayName = "Backpack", display = { showBackpack = true } },
                    miscellaneous = {},
                }
                -- Individually tracked items must never be exported as definitions or order entries.
                this.accountWide.trackedItems = { [10] = { link = "item", icon = "icon" } }
                this.InvalidateRuleCache()
                assert(this.SetAutoCategoryIntegrationEnabled(true) == false)
                ConfirmSetup()
                assert(not integration.IsFaulted(), this.autoCategoryFailure)
                local profile = this.accountWide
                assert(profile.autoCategoryIntegrationEnabled and profile.autoCategorySetupComplete)
                local rules = this.GetRuntimeRules()
                assert(rules.alpha.autoCategoryEnabled and rules.beta.autoCategoryEnabled
                    and rules.gamma.autoCategoryEnabled and rules.backpack.autoCategoryEnabled)
                assert(not rules.dormant.autoCategoryEnabled and not rules.miscellaneous.autoCategoryEnabled)
                for _, context in ipairs(contexts) do
                    for _, mode in ipairs({ "display", "matching" }) do
                        assert(Names(profile.autoCategoryOrder.contexts[context.key][mode])
                            == "New,alpha,backpack,beta,gamma,Selling,Low level,dormant")
                    end
                end
                SetIncludedEverywhere("ic:alpha", false)
                local order = profile.autoCategoryOrder
                this.SetAutoCategoryIntegrationEnabled(false)
                shownSetup = nil
                this.SetAutoCategoryIntegrationEnabled(true)
                assert(shownSetup == nil and profile.autoCategoryOrder == order
                    and profile.autoCategoryOrder.contexts.backpack.hidden["ic:alpha"],
                    "Re-enable must preserve orders and manual participation, not reseed from Show")
                this.character.useCharacterItemList = true
                this.SetAutoCategoryIntegrationEnabled(true)
                assert(shownSetup and shownSetup.data.profile == this.character,
                    "First-time setup must follow the selected profile")
            end,
        },
        {
            name = "Prefer AutoCategory puts IC groups last in both orders without copying between native orders",
            run = function()
                PrepareInitialSetup()
                AutoCategory.saved.bags[1].rules[1].showpriority = 0
                this.SetAutoCategoryIntegrationEnabled(true)
                ConfirmSetup(2)
                assert(not integration.IsFaulted(), this.autoCategoryFailure)
                local order = this.accountWide.autoCategoryOrder.contexts.backpack
                assert(Names(order.matching) == "New,Selling,Low level,alpha,beta,gamma")
                assert(Names(order.display) == "Selling,Low level,New,alpha,beta,gamma")
                for _, context in ipairs(contexts) do
                    assert(Names(this.accountWide.autoCategoryOrder.contexts[context.key].matching)
                        == "New,Selling,Low level,alpha,beta,gamma")
                end
            end,
        },
        {
            name = "Fresh AutoCategory projection preserves the saved order without a runtime snapshot",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local savedOrder = { "ic:alpha", "ac:New", "ac:Selling", "ac:Low level" }
                for _, context in ipairs(contexts) do
                    for _, orderMode in ipairs({ "display", "matching" }) do
                        this.accountWide.autoCategoryOrder.contexts[context.key][orderMode] =
                            { unpack(savedOrder) }
                    end
                end
                assert(integration.ProjectAutoCategory(), this.autoCategoryFailure)
                for _, context in ipairs(contexts) do
                    for _, orderMode in ipairs({ "display", "matching" }) do
                        assert(Names(this.accountWide.autoCategoryOrder.contexts[context.key][orderMode])
                            == "alpha,New,Selling,Low level,beta,gamma")
                    end
                end
                assert(FindAssignment("backpack", "Alpha" .. icCategoryNameMarkupSuffix).showpriority == 1000)
            end,
        },
        {
            name = "Prefer IC uses the top when New is hidden or missing",
            run = function()
                PrepareInitialSetup()
                AutoCategory.saved.bags[1].rules[1].isHidden = true
                table.remove(AutoCategory.saved.bags[2].rules, 1)
                assert(integration.CompleteInitialSetup("ic", this.accountWide))
                for _, mode in ipairs({ "display", "matching" }) do
                    assert(Names(this.accountWide.autoCategoryOrder.contexts.backpack[mode])
                        == "alpha,beta,gamma,New,Selling,Low level")
                    assert(Names(this.accountWide.autoCategoryOrder.contexts.bank[mode])
                        == "alpha,beta,gamma,Selling,Low level")
                end
                assert(AutoCategory.saved.bags[1].rules[1].isHidden)
            end,
        },
        {
            name = "Setup with no participating groups is remembered across re-enable",
            run = function()
                PrepareInitialSetup()
                for _, key in ipairs({ "alpha", "beta", "gamma" }) do
                    this.accountWide.trackedRules[key] = { display = {
                        showBackpack = false, showBank = false, notifyChat = false, notifyHud = false,
                    } }
                end
                this.InvalidateRuleCache()
                assert(integration.CompleteInitialSetup("ic", this.accountWide))
                assert(this.accountWide.autoCategorySetupComplete)
                assert(Names(this.accountWide.autoCategoryOrder.contexts.backpack.display) == "New,Selling,Low level,alpha,beta,gamma")
                this.SetAutoCategoryIntegrationEnabled(false)
                shownSetup = nil
                this.SetAutoCategoryIntegrationEnabled(true)
                assert(shownSetup == nil)
            end,
        },
        {
            name = "Setup preflight failure leaves participation enablement and order untouched",
            run = function()
                PrepareInitialSetup()
                local profile = this.accountWide
                local rules, order = profile.trackedRules, profile.autoCategoryOrder
                local assignments = AutoCategory.saved.bags[7].rules
                for index = 4, 1000 do assignments[index] = Assignment("Native " .. index, index, index) end
                d = function() end
                assert(integration.CompleteInitialSetup("ic", profile) == false)
                assert(integration.IsFaulted())
                assert(this.autoCategoryFailure:find("at most 999", 1, true),
                    "Expected the capacity preflight error, got: " .. tostring(this.autoCategoryFailure))
                assert(profile.autoCategoryIntegrationEnabled == nil and profile.autoCategorySetupComplete == nil)
                assert(profile.trackedRules == rules and next(rules) == nil and profile.autoCategoryOrder == order)
                assert(#AutoCategory.saved.bags[1].rules == 3)
            end,
        },
        {
            name = "Changing profile while setup is open cancels without applying to either profile",
            run = function()
                PrepareInitialSetup()
                this.SetAutoCategoryIntegrationEnabled(true)
                this.character.useCharacterItemList = true
                local warning
                d = function(message) warning = message end
                ConfirmSetup()
                assert(warning:find("profile changed", 1, true))
                assert(not this.accountWide.autoCategorySetupComplete and not this.character.autoCategorySetupComplete)
                assert(not this.accountWide.autoCategoryIntegrationEnabled and not this.character.autoCategoryIntegrationEnabled)
                assert(not integration.IsFaulted())
            end,
        },
        {
            name = "Legacy Show and Notify flags seed participation during setup",
            run = function()
                PrepareInitialSetup()
                this.accountWide.trackedRules = {
                    alpha = { display = { show = false, notify = true } },
                    beta = { display = { show = true, bank = true, showBackpack = false } },
                    gamma = { display = { show = false, notify = false } },
                }
                this.InvalidateRuleCache()
                assert(integration.CompleteInitialSetup("ic", this.accountWide), this.autoCategoryFailure)
                local rules = this.GetRuntimeRules()
                assert(rules.alpha.autoCategoryEnabled, "Legacy notify must resolve to chat and HUD participation")
                assert(rules.beta.autoCategoryEnabled, "Legacy bank flag must resolve to Show Bank participation")
                assert(not rules.gamma.autoCategoryEnabled, "Groups with no effective destination must not participate")
            end,
        },
        {
            name = "Missing or empty AutoCategory New string fails setup without publishing anything",
            run = function()
                PrepareInitialSetup()
                local profile = this.accountWide
                local savedId = SI_AC_DEFAULT_CATEGORY_NEW
                SI_AC_DEFAULT_CATEGORY_NEW = nil
                local completed = integration.CompleteInitialSetup("ic", profile)
                SI_AC_DEFAULT_CATEGORY_NEW = savedId
                assert(completed == false and integration.IsFaulted())
                assert(this.autoCategoryFailure:find("default New category string is unavailable", 1, true),
                    this.autoCategoryFailure)
                assert(profile.autoCategoryIntegrationEnabled == nil and profile.autoCategorySetupComplete == nil)
                assert(next(profile.trackedRules) == nil, "A failed preflight must not publish participation")
                PrepareInitialSetup()
                profile = this.accountWide
                localizedStrings[SI_AC_DEFAULT_CATEGORY_NEW] = ""
                completed = integration.CompleteInitialSetup("ic", profile)
                localizedStrings[SI_AC_DEFAULT_CATEGORY_NEW] = "New"
                assert(completed == false and integration.IsFaulted())
                assert(this.autoCategoryFailure:find("default New category name is unavailable", 1, true),
                    this.autoCategoryFailure)
                assert(profile.autoCategorySetupComplete == nil and next(profile.trackedRules) == nil)
            end,
        },
        {
            name = "Setup contract violations and projection failures fail explicitly without completing setup",
            run = function()
                PrepareInitialSetup()
                assert(integration.CompleteInitialSetup("sideways", this.accountWide) == false)
                assert(integration.IsFaulted()
                    and this.autoCategoryFailure:find("Unknown AutoCategory starting preset", 1, true))
                PrepareInitialSetup()
                assert(integration.CompleteInitialSetup("ic", this.character) == false)
                assert(integration.IsFaulted()
                    and this.autoCategoryFailure:find("setup profile changed", 1, true))
                assert(this.accountWide.autoCategorySetupComplete == nil
                    and this.character.autoCategorySetupComplete == nil)
                PrepareInitialSetup()
                local profile = this.accountWide
                AutoCategory.cacheRuleInitialize = function() error("synthetic projection failure") end
                assert(integration.CompleteInitialSetup("ic", profile) == false)
                assert(integration.IsFaulted()
                    and this.autoCategoryFailure:find("synthetic projection failure", 1, true),
                    this.autoCategoryFailure)
                assert(profile.autoCategorySetupComplete == nil, "A projection failure must not mark setup complete")
                assert(not this.GetAutoCategoryState().enabled, "A faulted integration must not remain enabled")
            end,
        },
        {
            name = "Startup imports the native fractional display key independently from matching priority",
            run = function()
                PrepareActive({
                    alpha = { autoCategoryEnabled = true },
                    beta = {}, gamma = {},
                })
                AutoCategory.saved.bags[1].rules = {
                    Assignment("New", 100, 100),
                    Assignment("Set", 100, 100, { isHidden = true, externalMetadata = "preserved" }),
                    Assignment("Utility", 99.94, 99.94, { icOwned = true, icRuleKey = "alpha" }),
                    Assignment("Test group", 99.89, 99.89),
                }
                assert(integration.ProjectAutoCategory())
                local orders = this.accountWide.autoCategoryOrder.contexts.backpack
                assert(Names(orders.display) == "New,Set,Test group,alpha,beta,gamma", Names(orders.display))
                assert(Names(orders.matching) == "New,Set,alpha,Test group,beta,gamma", Names(orders.matching))
                local unique = {}
                for _, assignment in ipairs(AutoCategory.saved.bags[1].rules) do
                    assert(assignment.showpriority >= 2 and assignment.showpriority <= 1000
                        and assignment.showpriority == math.floor(assignment.showpriority))
                    assert(assignment.runpriority >= 2 and assignment.runpriority <= 1000
                        and assignment.runpriority == math.floor(assignment.runpriority))
                    unique[assignment.showpriority] = true
                end
                assert(#AutoCategory.saved.bags[1].rules == 7)
                assert(FindAssignment("backpack", "Set").isHidden == true)
                assert(FindAssignment("backpack", "Set").externalMetadata == "preserved")
            end,
        },
        {
            name = "Display and matching moves update only their own context sequence",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                integration.ProjectAutoCategory()
                local contextOrder = this.accountWide.autoCategoryOrder.contexts.backpack
                local bankDisplay = Names(this.accountWide.autoCategoryOrder.contexts.bank.display)
                local oldMatching, oldRun = Names(contextOrder.matching), {}
                for _, assignment in ipairs(AutoCategory.saved.bags[1].rules) do
                    oldRun[assignment.name] = assignment.runpriority
                end
                assert(integration.MoveEntries({ ["ic:alpha"] = true }, "backpack", "display", -1))
                contextOrder = this.accountWide.autoCategoryOrder.contexts.backpack
                assert(Names(contextOrder.matching) == oldMatching)
                for name, priority in pairs(oldRun) do
                    assert(FindAssignment("backpack", name).runpriority == priority)
                end
                local oldDisplay = Names(contextOrder.display)
                assert(integration.MoveEntries({ ["ic:alpha"] = true }, "backpack", "matching", -1))
                contextOrder = this.accountWide.autoCategoryOrder.contexts.backpack
                assert(Names(contextOrder.display) == oldDisplay)
                assert(Names(contextOrder.matching) ~= oldMatching)
                assert(Names(this.accountWide.autoCategoryOrder.contexts.bank.display) == bankDisplay)
            end,
        },
        {
            name = "Synchronized moves skip registry rebuilds and refresh only the changed bag",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true }, beta = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                local ac = AutoCategory
                local registryRebuilds, compiles, cacheInits, refreshes, uiRefreshes = 0, 0, {}, {}, 0
                local originalCacheRuleInitialize = ac.cacheRuleInitialize
                ac.cacheRuleInitialize = function(...)
                    registryRebuilds = registryRebuilds + 1
                    return originalCacheRuleInitialize(...)
                end
                ac.RulesW.CompileAll = function() compiles = compiles + 1 end
                ac.cacheInitBag = function(bagType) cacheInits[#cacheInits + 1] = bagType end
                ac.RefreshList = function(inventoryType) refreshes[#refreshes + 1] = inventoryType end
                this.RefreshAutoCategoryUI = function() uiRefreshes = uiRefreshes + 1 end
                assert(integration.MoveEntries({ ["ic:alpha"] = true }, "backpack", "display", "top"))
                assert(table.concat(cacheInits, ",") == "1" and table.concat(refreshes, ",") == "11",
                    "A backpack display move must rebuild and refresh only the backpack")
                assert(integration.MoveEntries({ ["ic:alpha"] = true }, "backpack", "matching", -1))
                assert(integration.CopyBothOrders("backpack", "bank"))
                assert(table.concat(cacheInits, ",") == "1,1,2" and table.concat(refreshes, ",") == "11,11,12",
                    "Each move must refresh exactly its own changed bag: "
                        .. table.concat(cacheInits, ",") .. " / " .. table.concat(refreshes, ","))
                assert(registryRebuilds == 0 and compiles == 0,
                    "Moves with synchronized definitions must not rebuild or recompile the rule registry")
                local priorities = {}
                for index, assignment in ipairs(ac.saved.bags[1].rules) do
                    priorities[index] = assignment.showpriority .. ":" .. assignment.runpriority
                end
                assert(integration.MoveEntries({ ["ic:alpha"] = true }, "backpack", "display", "top") == false)
                for index, assignment in ipairs(ac.saved.bags[1].rules) do
                    assert(priorities[index] == assignment.showpriority .. ":" .. assignment.runpriority,
                        "A boundary move must not rewrite native priorities")
                end
                assert(#cacheInits == 3 and #refreshes == 3, "A no-op move must not refresh any bag")
                -- Externally deleted owned definitions must resynchronize on the next projection.
                ac.RuleList.removeRuleByName(ac.RulesW, "Alpha" .. icCategoryNameMarkupSuffix)
                assert(integration.MoveEntries({ ["ic:beta"] = true }, "backpack", "display", "top"))
                assert(registryRebuilds > 0 and compiles > 0,
                    "An externally removed owned definition must trigger resynchronization")
                assert(not integration.IsFaulted(), this.autoCategoryFailure)
                assert(uiRefreshes == 0,
                    "Moves with unchanged status must not rebuild hidden editors or refresh the settings panel")
                this.accountWide.autoCategoryIntegrationEnabled = nil
                integration.OnProfileChanged()
                assert(uiRefreshes == 1, "A real status transition must refresh the UI immediately")
            end,
        },
        {
            name = "Cross-context copy preserves destination-only slots and never changes participation",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                AutoCategory.saved.bags[2].rules[#AutoCategory.saved.bags[2].rules + 1] =
                    Assignment("Bank only", 50, 50)
                integration.ProjectAutoCategory()
                integration.MoveEntries({ ["ac:New"] = true }, "backpack", "display", 1)
                local sourceBefore = Names(this.accountWide.autoCategoryOrder.contexts.backpack.display)
                local alphaParticipation = this.accountWide.trackedRules.alpha.autoCategoryEnabled
                assert(integration.CopyBothOrders("backpack", "bank"))
                local bankOrder = this.accountWide.autoCategoryOrder.contexts.bank
                assert(Names(bankOrder.display) == "Selling,New,Low level,Bank only,alpha,beta,gamma", Names(bankOrder.display))
                assert(this.accountWide.trackedRules.alpha.autoCategoryEnabled == alphaParticipation)
                assert(Names(this.accountWide.autoCategoryOrder.contexts.backpack.display) == sourceBefore)
                assert(integration.CopyBothOrders("bank", "bank") == false)
            end,
        },
        {
            name = "Legacy all-area inclusion changes retain excluded assignments behind Other",
            run = function()
                PrepareActive({})
                integration.OnRuleMutation = originalOnRuleMutation
                SetIncludedEverywhere("ic:alpha", true)
                local reference = "ic:alpha"
                for _, context in ipairs(contexts) do
                    local order = this.accountWide.autoCategoryOrder.contexts[context.key]
                    assert(not order.hidden[reference])
                    assert(FindAssignment(context.key, "Alpha" .. icCategoryNameMarkupSuffix))
                end
                local managed = FindAssignment("backpack", "Alpha" .. icCategoryNameMarkupSuffix)
                assert(managed and managed.icRuleKey == "alpha")
                SetIncludedEverywhere("ic:alpha", false)
                local savedAlpha = this.accountWide.trackedRules.alpha or {}
                assert(savedAlpha.autoCategoryAnchor == nil and savedAlpha.autoCategoryRank == nil)
                assert(FindAssignment("backpack", managed.name) == managed
                    and managed.runpriority < FindAssignment("backpack", "Other" .. icCategoryNameMarkupSuffix).runpriority,
                    "Excluded IC assignments must remain behind the matching barrier")
                assert(select(1, integration.GetStatus()) == "available" and not integration.IsFaulted())
            end,
        },
        {
            name = "Projection round-trip is idempotent and disabling preserves native assignments",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                integration.ProjectAutoCategory()
                local nativeBefore = {}
                for _, assignment in ipairs(AutoCategory.saved.bags[1].rules) do
                    if assignment.icOwned ~= true then
                        nativeBefore[assignment.name] = {
                            runpriority = assignment.runpriority,
                            showpriority = assignment.showpriority,
                            isHidden = assignment.isHidden,
                        }
                    end
                end
                integration.ProjectAutoCategory()
                for name, previous in pairs(nativeBefore) do
                    local assignment = FindAssignment("backpack", name)
                    assert(assignment.runpriority == previous.runpriority)
                    assert(assignment.showpriority == previous.showpriority)
                    assert(assignment.isHidden == previous.isHidden)
                end

                integration.OnEnablementChanged = originalOnEnablementChanged
                this.SetAutoCategoryIntegrationEnabled(false)
                for _, assignment in ipairs(AutoCategory.saved.bags[1].rules) do
                    assert(assignment.icOwned ~= true)
                    local previous = nativeBefore[assignment.name]
                    assert(previous ~= nil, "Disabling must leave native assignments intact")
                    assert(assignment.runpriority == previous.runpriority)
                    assert(assignment.showpriority == previous.showpriority)
                    assert(assignment.isHidden == previous.isHidden)
                end
            end,
        },
        {
            name = "FCO availability refresh clears AutoCategory item caches and refreshes all contexts",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                local previousInventory = PLAYER_INVENTORY
                local item = { AC_hash = "stale", unrelated = true }
                PLAYER_INVENTORY = { inventories = { { slots = { { item } } } } }
                local refreshes = 0
                AutoCategory.RefreshList = function()
                    assert(item.AC_hash == nil, "FCO cache must be cleared before refresh")
                    refreshes = refreshes + 1
                end
                integration.OnFCOAvailabilityChanged()
                assert(item.AC_hash == nil and item.unrelated and refreshes == #contexts)
                PLAYER_INVENTORY = previousInventory
            end,
        },
        {
            name = "FCO cleanup removes only deleted group templates and assignments in both AC profiles",
            run = function()
                PrepareActive({})
                for _, profileName in ipairs({ "acctSaved", "charSaved" }) do
                    for _, context in ipairs(contexts) do
                        local bag = AutoCategory[profileName].bags[context.bag]
                        bag.rules = {
                            Assignment("Delete", 100, 100, { icOwned = true, icRuleKey = "removed" }),
                            Assignment("Survive", 90, 90, { icOwned = true, icRuleKey = "survives" }),
                            Assignment("Native", 80, 80),
                        }
                        bag.icAssignmentTemplates = {
                            removed = { icOwned = true, icRuleKey = "removed" },
                            survives = { icOwned = true, icRuleKey = "survives", extra = true },
                        }
                    end
                end
                local removals = integration.PreflightDeletedFCOGroups({ removed = true })
                integration.ApplyDeletedFCOGroups(removals)
                for _, profileName in ipairs({ "acctSaved", "charSaved" }) do
                    for _, context in ipairs(contexts) do
                        local bag = AutoCategory[profileName].bags[context.bag]
                        assert(#bag.rules == 2 and bag.rules[1].icRuleKey == "survives"
                            and bag.rules[2].name == "Native")
                        assert(bag.icAssignmentTemplates.removed == nil
                            and bag.icAssignmentTemplates.survives.extra)
                    end
                end
            end,
        },
        {
            name = "Turn Off cleans up when a character's AutoCategory data has no Furniture Vault list",
            run = function()
                PrepareActive({})
                for _, profileName in ipairs({ "acctSaved", "charSaved" }) do
                    for _, context in ipairs(contexts) do
                        AutoCategory[profileName].bags[context.bag] = { rules = {
                            Assignment("Delete", 100, 100, { icOwned = true, icRuleKey = "removed" }),
                            Assignment("Native", 80, 80),
                        } }
                    end
                end
                local vault = AC_BAG_TYPE_FURNVAULT
                AutoCategory.charSaved.bags[vault] = nil
                integration.ApplyDeletedFCOGroups(integration.PreflightDeletedFCOGroups({ removed = true }))
                assert(AutoCategory.charSaved.bags[vault] == nil, "Cleanup must not create the missing list")
                for _, profileName in ipairs({ "acctSaved", "charSaved" }) do
                    for _, bag in pairs(AutoCategory[profileName].bags) do
                        assert(#bag.rules == 1 and bag.rules[1].name == "Native")
                    end
                end
                AutoCategory.charSaved.bags[vault] = { rules = "damaged" }
                assert(not pcall(integration.PreflightDeletedFCOGroups, { removed = true }),
                    "Malformed lists must still stop the cleanup")
            end,
        },
        {
            name = "Reconciliation removes deleted native rows and imports newly assigned categories",
            run = function()
                PrepareActive({})
                integration.ProjectAutoCategory()
                local bank = AutoCategory.saved.bags[2].rules
                table.remove(bank, 2)
                bank[#bank + 1] = Assignment("New native", 75, 75)
                integration.ProjectAutoCategory()
                local order = this.accountWide.autoCategoryOrder.contexts.bank
                assert(not table.concat(order.display, ","):find("ac:Selling", 1, true))
                assert(table.concat(order.display, ","):find("ac:New native", 1, true))
                assert(#order.display == 7 and #order.matching == 6)
            end,
        },
        {
            name = "Integer projection reserves one of 999 assignments for Other and rejects overflow without writes",
            run = function()
                PrepareActive({})
                local backpack = AutoCategory.saved.bags[1]
                backpack.rules = {}
                for index = 1, 995 do
                    backpack.rules[index] = Assignment(string.format("Native %03d", index), 1000 - index, 1000 - index,
                        { filter = "preserved" })
                end
                assert(integration.ProjectAutoCategory())
                assert(#backpack.rules == 999)
                for index, assignment in ipairs(backpack.rules) do
                    assert(assignment.showpriority >= 2 and assignment.runpriority >= 2)
                    assert(assignment.filter == "preserved" or assignment.icOwned)
                end
                local beforeOrder = table.concat(this.accountWide.autoCategoryOrder.contexts.backpack.display, ",")
                backpack.rules[1000] = Assignment("Native 1000", 1, 1)
                local beforeFirst, beforeLast = backpack.rules[1].showpriority, backpack.rules[1000].showpriority
                local prepared = integration.PreflightAutoCategory()
                assert(prepared == nil, "1000 assignments must fail preflight")
                assert(table.concat(this.accountWide.autoCategoryOrder.contexts.backpack.display, ",") == beforeOrder)
                assert(backpack.rules[1].showpriority == beforeFirst and backpack.rules[1000].showpriority == beforeLast)
                assert(integration.IsFaulted() and not this.GetAutoCategoryState().enabled)
            end,
        },
        {
            name = "AutoCategory empty links do not fault and preserve diagnostics and contract checks",
            run = function()
                local function StartPredicate()
                    PrepareActive({ alpha = { autoCategoryEnabled = true } })
                    AutoCategory.Inited = false
                    AutoCategory.Plugins["Inventory Companion"] = nil
                    this.accountWide.autoCategoryIntegrationEnabled = nil
                    integration.Initialize()
                    AutoCategory.Plugins["Inventory Companion"].initialize()
                    this.accountWide.autoCategoryIntegrationEnabled = true
                    AutoCategory.checkingItemBagId, AutoCategory.checkingItemSlotIndex = 2, 207
                    return AutoCategory.RulesW.predicate
                end

                local previousLog = this.DiagnosticLog
                local previousMatcher = this.ItemMatchesRuntimeRule
                local events, matches = {}, 0
                this.DiagnosticLog = { Event = function(kind, _, details)
                    events[#events + 1] = { kind = kind, details = details }
                    return true
                end }
                this.ItemMatchesRuntimeRule = function()
                    matches = matches + 1
                    return true
                end
                local predicate = StartPredicate()
                this.AutoCategoryTestClock.Advance(2000)
                AutoCategory.checkingItemLink = ""
                assert(predicate("alpha") == false and predicate("__ic_other") == false)
                assert(not integration.IsFaulted() and matches == 0)
                assert(#events == 1 and events[1].kind == "acEmptyItemLink"
                    and events[1].details[1]:find("bag=2 slot=207 rule=alpha", 1, true))
                this.AutoCategoryTestClock.Advance(1000)
                assert(predicate("alpha") == false and #events == 2,
                    "A later empty-link incident must remain observable")
                AutoCategory.checkingItemLink = "valid link"
                assert(predicate("alpha") == true and matches == 1)

                AutoCategory.checkingItemLink = false
                assert(predicate("alpha") == false and integration.IsFaulted())
                assert(this.autoCategoryFailure:find("checkingItemLink must be a string", 1, true))

                predicate = StartPredicate()
                AutoCategory.checkingItemLink = ""
                assert(predicate("missing") == false and integration.IsFaulted())
                assert(this.autoCategoryFailure:find("unknown Inventory Companion group", 1, true))

                this.DiagnosticLog = previousLog
                this.ItemMatchesRuntimeRule = previousMatcher
            end,
        },
        {
            name = "AutoCategory marker predicates receive the current bank bag and slot without faulting",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.preLoadedRulesets.alpha.patterns = {}
                local queried = {}
                this.preLoadedRulesets.alpha.slotMatcher = function(bagId, slotIndex)
                    queried[#queried + 1] = { bagId, slotIndex }
                    return (bagId == 2 and slotIndex == 155) or (bagId == 6 and slotIndex == 0)
                end
                this.InvalidateRuleCache()
                AutoCategory.Inited = false
                AutoCategory.Plugins["Inventory Companion"] = nil
                this.accountWide.autoCategoryIntegrationEnabled = nil
                integration.Initialize()
                AutoCategory.Plugins["Inventory Companion"].initialize()
                this.accountWide.autoCategoryIntegrationEnabled = true
                AutoCategory.checkingItemLink = "synthetic link"
                local previousName = GetItemLinkName
                GetItemLinkName = function() return "master blacksmithing writ" end
                local predicate = AutoCategory.RulesW.predicate
                for _, item in ipairs({
                    { 2, 155, true }, { 2, 156, false }, { 1, 155, false }, { 6, 0, true },
                }) do
                    AutoCategory.checkingItemBagId, AutoCategory.checkingItemSlotIndex = item[1], item[2]
                    assert(predicate("alpha") == item[3], "Marker predicate must classify the current slot")
                    local last = queried[#queried]
                    assert(last[1] == item[1] and last[2] == item[2] and not integration.IsFaulted())
                end
                GetItemLinkName = function() return "beta item" end
                AutoCategory.checkingItemBagId, AutoCategory.checkingItemSlotIndex = nil, nil
                assert(predicate("beta") and not integration.IsFaulted(),
                    "Name-only predicates must retain their existing link-only behavior")
                GetItemLinkName = previousName
            end,
        },
        {
            name = "AutoCategory classifier failure disables the predicate and preserves core rules",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                AutoCategory.Inited = false
                AutoCategory.Plugins["Inventory Companion"] = nil
                this.accountWide.autoCategoryIntegrationEnabled = nil
                integration.Initialize()
                AutoCategory.Plugins["Inventory Companion"].initialize()
                this.accountWide.autoCategoryIntegrationEnabled = true
                AutoCategory.checkingItemLink = "synthetic link"
                local match = this.ItemMatchesRuntimeRule
                this.ItemMatchesRuntimeRule = function() error("synthetic matching failure") end
                local predicate = AutoCategory.RulesW.predicate
                local ok, result = pcall(predicate, "alpha")
                this.ItemMatchesRuntimeRule = match
                assert(ok and result == false and integration.IsFaulted())
                assert(predicate("alpha") == false)
                assert(this.GetRuntimeRules().alpha, "IC core rule resolution must remain available")
            end,
        },
        {
            name = "AutoCategory startup errors disable integration without escaping to core startup",
            run = function()
                PrepareActive({})
                AutoCategory.Inited = false
                AutoCategory.Plugins["Inventory Companion"] = nil
                AutoCategory.RegisterPlugin = function() error("synthetic registration failure") end
                local warnings = {}
                d = function(message) warnings[#warnings + 1] = message end
                assert(pcall(integration.Initialize))
                assert(integration.IsFaulted() and not integration.IsAvailable())
                assert(not this.GetAutoCategoryState().enabled)
                assert(select(1, integration.GetStatus()) == "error")
                assert(warnings[1]:find("synthetic registration failure", 1, true))
                assert(this.accountWide.autoCategoryIntegrationEnabled,
                    "Session disable must preserve the saved enablement choice")
            end,
        },
        {
            name = "Mismatched profile assignments are replaced without changing source profiles",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local profile = this.accountWide
                this.character.trackedRules.custom_missing = {
                    displayName = "Saved only in character list",
                    addedPatterns = { "synthetic missing group" },
                }
                this.ValidateSavedRuleProfiles()
                local savedOrder = profile.autoCategoryOrder
                local savedRules = profile.trackedRules
                local previousState = this.state
                this.state = { isLoaded = false }
                local orphan = Assignment("Orphan", 42, 43, { icOwned = true, icRuleKey = "custom_missing" })
                local backpack = AutoCategory.saved.bags[1].rules
                backpack[#backpack + 1] = orphan
                this.accountWide.debugEnabled = false

                local prepared = integration.PreflightAutoCategory()
                assert(prepared ~= nil and not integration.IsFaulted())
                assert(backpack[#backpack] == orphan and orphan.runpriority == 42 and orphan.showpriority == 43,
                    "A profile mismatch must preserve AutoCategory assignments and priorities")
                assert(profile.trackedRules == savedRules and profile.autoCategoryOrder == savedOrder
                    and profile.autoCategoryIntegrationEnabled,
                    "A profile mismatch must preserve IC saved rules, order, and enablement")
                assert(#profile.debug.autoCategoryRemovedLines == 0,
                    "Do not archive or remove a mismatch that can be ignored without changing saved data")
                assert(integration.ProjectAutoCategory(prepared))
                for _, row in ipairs(backpack) do assert(row ~= orphan) end
                assert(AutoCategory.saved.bags[1].icAssignmentTemplates.custom_missing.icRuleKey == "custom_missing")
                assert(this.character.trackedRules.custom_missing.addedPatterns[1] == "synthetic missing group")
                assert(not integration.NeedsRecovery() and #integration.unavailableAssignments == 0)
                this.state = previousState
            end,
        },
        {
            name = "Legacy global flags no longer remove account-wide assignments",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local previousState = this.state
                this.state = { isLoaded = true }
                this.accountWide.trackedRules.custom_missing = {
                    displayName = "Character-specific group",
                    addedPatterns = { "synthetic character-specific group" },
                    autoCategoryEnabled = false,
                }
                this.character.trackedRules.custom_missing = {
                    displayName = "Character-specific group",
                    addedPatterns = { "synthetic character-specific group" },
                    autoCategoryEnabled = true,
                }
                this.ValidateSavedRuleProfiles()
                local assignment = Assignment("Character-specific group", 42, 43,
                    { icOwned = true, icRuleKey = "custom_missing" })
                local backpack = AutoCategory.saved.bags[1].rules
                backpack[#backpack + 1] = assignment

                local prepared = integration.PreflightAutoCategory()
                assert(prepared ~= nil and not integration.IsFaulted())
                assert(backpack[#backpack] == assignment and assignment.runpriority == 42
                    and assignment.showpriority == 43,
                    "The account-wide assignment and its priorities must remain untouched")
                assert(integration.ProjectAutoCategory(prepared))
                assert(FindAssignment("backpack", "Character-specific group" .. icCategoryNameMarkupSuffix) == assignment)
                assert(this.character.trackedRules.custom_missing.autoCategoryEnabled == true)
                assert(not integration.NeedsRecovery())
                this.state = previousState
            end,
        },
        {
            name = "Historical AutoCategory recovery archives remain intact without being replayed into the active profile",
            run = function()
                PrepareActive({})
                local previousState = this.state
                this.state = { isLoaded = true }
                local originalIndices = {}
                for _, context in ipairs(contexts) do
                    local bag = AutoCategory.saved.bags[context.bag]
                    local orphan = Assignment("Orphan", 42, 43,
                        { icOwned = true, icRuleKey = "custom_missing" })
                    originalIndices[context.key] = #bag.rules + 1
                    this.accountWide.debug.autoCategoryRemovedLines[#this.accountWide.debug.autoCategoryRemovedLines + 1] = {
                        timestamp = 1793641920,
                        dateTime = "2026-11-02 17:52:00",
                        context = context.key,
                        bagType = context.bag,
                        index = originalIndices[context.key],
                        line = orphan,
                    }
                end

                local prepared, failure = integration.PreflightAutoCategory()
                assert(prepared ~= nil, tostring(failure))
                assert(not integration.IsFaulted())
                local archived = this.accountWide.debug.autoCategoryRemovedLines
                assert(#archived == #contexts, "Keep every historical archive row")
                for index, context in ipairs(contexts) do
                    local record = archived[index]
                    assert(record.dateTime == "2026-11-02 17:52:00"
                        and record.context == context.key and record.bagType == context.bag
                        and record.index == originalIndices[context.key]
                        and record.line.name == "Orphan" and record.line.icRuleKey == "custom_missing"
                        and record.line.runpriority == 42 and record.line.showpriority == 43
                        and record.restored == nil,
                        "Historical recovery rows must be preserved without replay or mutation")
                end
                local summary = integration.GetOrphanedAssignmentReport(false)
                assert(#summary == 2 and summary[1]:find("7", 1, true)
                    and summary[1]:find("restored: 0", 1, true),
                    "Normal debug report must retain the historical archive summary")
                local detailed = integration.GetOrphanedAssignmentReport(true)
                assert(#detailed == #contexts + 2
                    and detailed[3]:find("context=backpack", 1, true)
                    and detailed[3]:find("custom_missing", 1, true),
                    "Very verbose report must retain historical assignment details")
                assert(integration.ProjectAutoCategory(prepared) and not integration.IsFaulted())
                for _, context in ipairs(contexts) do
                    local rules = AutoCategory.saved.bags[context.bag].rules
                    local matches = 0
                    for _, assignment in ipairs(rules) do
                        if assignment.icRuleKey == "custom_missing" then matches = matches + 1 end
                    end
                    assert(matches == 0, "Historical recovery rows must not create active assignments")
                end
                this.state = previousState
            end,
        },
        {
            name = "Failed AutoCategory projection rolls assignment lists and priorities back",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                local backpack = AutoCategory.saved.bags[1].rules
                local original = {}
                for index, assignment in ipairs(backpack) do
                    original[index] = {
                        assignment = assignment, name = assignment.name, icOwned = assignment.icOwned,
                        icRuleKey = assignment.icRuleKey, runpriority = assignment.runpriority,
                        showpriority = assignment.showpriority,
                    }
                end
                local savedOrder = table.concat(this.accountWide.autoCategoryOrder.contexts.backpack.display, ",")
                AutoCategory.cacheInitBag = function() error("synthetic refresh failure") end

                assert(integration.MoveEntries({ ["ic:alpha"] = true }, "backpack", "display", "top") == false)
                assert(integration.IsFaulted())
                assert(#backpack == #original, "A failed projection must not add or delete saved assignments")
                for index, entry in ipairs(original) do
                    local assignment = backpack[index]
                    assert(assignment == entry.assignment and assignment.name == entry.name
                        and assignment.icOwned == entry.icOwned and assignment.icRuleKey == entry.icRuleKey
                        and assignment.runpriority == entry.runpriority and assignment.showpriority == entry.showpriority,
                        "A failed projection must restore assignment values and ordering")
                end
                assert(table.concat(this.accountWide.autoCategoryOrder.contexts.backpack.display, ",") == savedOrder,
                    "A failed projection must not save its proposed order")
            end,
        },
        {
            name = "Plugin registration leaves AutoCategory collision assignments and templates unchanged",
            run = function()
                local ac = PrepareCollisionStartup()
                local categoryName = "Furniture Materials" .. icCategoryNameMarkupSuffix
                local snapshots = {}
                for _, profileName in ipairs({ "acctSaved", "charSaved" }) do
                    local profile = ac[profileName]
                    for _, context in ipairs(contexts) do
                        local bag = profile.bags[context.bag]
                        local assignment = Assignment(categoryName, 71, 72,
                            { icOwned = true, icRuleKey = "custom_collision" })
                        local template = {
                            name = categoryName, icOwned = true, icRuleKey = "custom_collision",
                            runpriority = 71, showpriority = 72, isHidden = true,
                        }
                        bag.rules[#bag.rules + 1] = assignment
                        bag.icAssignmentTemplates = bag.icAssignmentTemplates or {}
                        bag.icAssignmentTemplates.custom_collision = template
                        snapshots[#snapshots + 1] = {
                            bag = bag, rules = bag.rules, assignment = assignment,
                            templates = bag.icAssignmentTemplates, template = template,
                        }
                    end
                end

                integration.Initialize()
                assert(ac.Plugins["Inventory Companion"] ~= nil and not integration.IsFaulted(),
                    "Normal plugin registration should not attempt collision migration")
                for _, snapshot in ipairs(snapshots) do
                    assert(snapshot.bag.rules == snapshot.rules and snapshot.assignment.icRuleKey == "custom_collision",
                        "Plugin registration must not rekey AutoCategory assignments")
                    assert(snapshot.bag.icAssignmentTemplates == snapshot.templates
                        and snapshot.templates.custom_collision == snapshot.template,
                        "Plugin registration must not rekey AutoCategory templates")
                end
            end,
        },
        {
            name = "AutoCategory collision checking examines later sources after omitted optional sources",
            run = function()
                local ac = PrepareCollisionStartup()
                local categoryName = "Furniture Materials" .. icCategoryNameMarkupSuffix
                ac.acctRules = { rules = { { name = categoryName } } }
                local accountRows = ac.saved.bags[1].rules
                integration.Initialize()
                assert(integration.IsFaulted() and this.autoCategoryFailure:find("collision", 1, true))
                assert(ac.Plugins["Inventory Companion"] == nil and ac.saved.bags[1].rules == accountRows)
            end,
        },
        {
            name = "AutoCategory hooks are installed once, also when the integration is turned off and on again",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited = false
                AutoCategory.Plugins = {}
                InstallHooks()
                local order = {}
                ZO_PreHook = function(_, name) order[#order + 1] = "before " .. name end
                ZO_PostHook = function(_, name) order[#order + 1] = name end
                reloaded.Initialize()
                for _ = 1, 2 do
                    reloaded.OnEnablementChanged(false)
                    reloaded.OnEnablementChanged(true)
                end
                local failure = this.autoCategoryFailure
                RestoreIntegration()
                assert(failure == nil, failure)
                assert(table.concat(order, ",") == "before UpdateCurrentSavedVars,UpdateCurrentSavedVars,"
                    .. "RefreshCurrentList,cacheInitBag,cacheInitialize,renameBagRule", table.concat(order, ","))
            end,
        },
        {
            name = "AutoCategory without its rename function stops the integration, and turning it on again adds only that hook",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited = false
                AutoCategory.Plugins = {}
                InstallHooks()
                local counts = {}
                ZO_PreHook = function(_, name) counts["before " .. name] = (counts["before " .. name] or 0) + 1 end
                ZO_PostHook = function(_, name) counts[name] = (counts[name] or 0) + 1 end
                local rename = AutoCategory.renameBagRule
                AutoCategory.renameBagRule = nil
                reloaded.Initialize()
                local stopped, lifecycle, renamed = this.autoCategoryFailure, counts.cacheInitBag, counts.renameBagRule
                this.autoCategoryFailure = nil
                AutoCategory.renameBagRule = rename
                reloaded.OnEnablementChanged(true)
                local failure = this.autoCategoryFailure
                RestoreIntegration()
                assert(stopped and stopped:find("renameBagRule", 1, true), stopped)
                assert(lifecycle == 1 and renamed == nil)
                assert(failure == nil, failure)
                for _, name in ipairs({ "before UpdateCurrentSavedVars", "UpdateCurrentSavedVars", "RefreshCurrentList",
                    "cacheInitBag", "cacheInitialize", "renameBagRule" }) do
                    assert(counts[name] == 1, name .. " was hooked " .. tostring(counts[name]) .. " times")
                end
            end,
        },
        {
            name = "AutoCategory hooks that an error left out are installed when the integration is turned on again",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited = false
                AutoCategory.Plugins = {}
                InstallHooks()
                local counts, broken = {}, true
                ZO_PostHook = function(_, name)
                    if broken and name == "cacheInitBag" then error("synthetic hook failure") end
                    counts[name] = (counts[name] or 0) + 1
                end
                reloaded.Initialize()
                local stopped, early = this.autoCategoryFailure, counts.cacheInitialize
                this.autoCategoryFailure, broken = nil, false
                reloaded.OnEnablementChanged(true)
                local failure = this.autoCategoryFailure
                RestoreIntegration()
                assert(stopped and stopped:find("synthetic hook failure", 1, true), stopped)
                assert(early == nil and failure == nil, failure)
                for _, name in ipairs({ "cacheInitBag", "cacheInitialize", "renameBagRule" }) do
                    assert(counts[name] == 1, name .. " was hooked " .. tostring(counts[name]) .. " times")
                end
            end,
        },
        {
            name = "AutoCategory without its refresh function stops the integration with a message",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited = false
                AutoCategory.Plugins = {}
                InstallHooks()
                AutoCategory.RefreshCurrentList = nil
                reloaded.Initialize()
                local failure = this.autoCategoryFailure
                RestoreIntegration()
                assert(failure and failure:find("refresh hook target is unavailable", 1, true), failure)
            end,
        },
        {
            name = "AutoCategory renaming a category with wrong names stops the integration and raises nothing",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited = false
                AutoCategory.Plugins = {}
                local hooks = InstallHooks()
                reloaded.Initialize()
                AutoCategory.Inited = true
                local before = this.autoCategoryFailure
                local ok, raised = pcall(hooks.renameBagRule, "Selling", "")
                local failure = this.autoCategoryFailure
                RestoreIntegration()
                assert(before == nil, before)
                assert(ok, raised)
                assert(failure and failure:find("rename hook supplied invalid names", 1, true), failure)
            end,
        },
        {
            name = "AutoCategory renaming a category changes the order of the list in use, and not the other one",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                local reloaded, RestoreIntegration = ReloadIntegration()
                AutoCategory.Inited = false
                AutoCategory.Plugins = {}
                local hooks = InstallHooks()
                reloaded.Initialize()
                AutoCategory.Inited = true
                for _, profile in ipairs({ this.accountWide, this.character }) do
                    for _, context in ipairs(contexts) do
                        profile.autoCategoryOrder.contexts[context.key] = { display = { "ac:Selling" },
                            matching = { "ac:Selling" }, hidden = { ["ac:Selling"] = true }, displayPositions = {} }
                    end
                end
                this.character.useCharacterItemList = true
                hooks.renameBagRule("Selling", "Sale")
                this.character.useCharacterItemList = false
                local failure = this.autoCategoryFailure
                RestoreIntegration()
                assert(failure == nil, failure)
                for _, context in ipairs(contexts) do
                    for profile, reference in pairs({ [this.character] = "ac:Sale", [this.accountWide] = "ac:Selling" }) do
                        local order = profile.autoCategoryOrder.contexts[context.key]
                        assert(order.display[1] == reference and order.matching[1] == reference
                            and order.hidden[reference] == true, context.key .. " should have " .. reference)
                    end
                end
            end,
        },
        {
            name = "AutoCategory setup reports a failure instead of raising it, and only a reset opens it after one",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                shownSetup = nil
                local available = integration.IsAvailable
                integration.IsAvailable = function() return false end
                local ok, result = pcall(integration.ShowInitialSetup)
                integration.IsAvailable = available
                assert(ok and result == false and shownSetup == nil)
                assert(integration.IsFaulted()
                    and this.autoCategoryFailure:find("AutoCategory integration is unavailable", 1, true))
                assert(integration.ShowInitialSetup() == false and shownSetup == nil)
                local data = {}
                assert(integration.ShowInitialSetup(data) == false)
                assert(shownSetup and shownSetup.data.resetExpected == data)
                local showDialog = ZO_Dialogs_ShowDialog
                ZO_Dialogs_ShowDialog = function() error("synthetic dialog failure") end
                this.autoCategoryFailure = nil
                local raised, failure = pcall(integration.ShowInitialSetup, data)
                ZO_Dialogs_ShowDialog = showDialog
                assert(not raised and tostring(failure):find("synthetic dialog failure", 1, true)
                    and not integration.IsFaulted())
            end,
        },
        {
            name = "AutoCategory plugin registers before assignments initialize and projects after activation",
            run = function()
                NewFixture()
                NewStartupAutoCategory()
                integration.Initialize()
                assert(AutoCategory.Plugins["Inventory Companion"] ~= nil)
                assert(select(1, integration.GetStatus()) == "disabled")

                PrepareActive({})
                AutoCategory.Inited = false
                AutoCategory.Plugins["Inventory Companion"] = nil
                local hooks, scheduled = InstallHooks()
                integration.Initialize()
                assert(select(1, integration.GetStatus()) == "pending")
                assert(hooks.UpdateCurrentSavedVars and hooks.cacheInitBag and hooks.cacheInitialize and hooks.renameBagRule)
                AutoCategory.Plugins["Inventory Companion"].initialize()
                AutoCategory.Inited = true
                assert(#scheduled == 1)
                scheduled[1]()
                assert(select(1, integration.GetStatus()) == "available")
                for _, context in ipairs(contexts) do
                    for _, assignment in ipairs(AutoCategory.saved.bags[context.bag].rules) do
                        if assignment.name == "Selling" then assignment.name = "Sale" end
                    end
                end
                hooks.renameBagRule("Selling", "Sale")
                for _, context in ipairs(contexts) do
                    local order = this.accountWide.autoCategoryOrder.contexts[context.key]
                    for _, mode in ipairs({ "display", "matching" }) do
                        for _, reference in ipairs(order[mode]) do
                            assert(reference ~= "ac:Selling")
                        end
                    end
                end
                assert(#scheduled == 2)
                scheduled[2]()
                for _, context in ipairs(contexts) do
                    local order = this.accountWide.autoCategoryOrder.contexts[context.key]
                    assert(table.concat(order.display, ","):find("ac:Sale", 1, true))
                    assert(table.concat(order.matching, ","):find("ac:Sale", 1, true))
                end
                local warnings = {}
                d = function(message) warnings[#warnings + 1] = message end
                hooks.cacheInitBag()
                assert(#scheduled == 3)
                local rebuilds = 0
                local originalCacheRuleInitialize = AutoCategory.cacheRuleInitialize
                AutoCategory.cacheRuleInitialize = function(...)
                    rebuilds = rebuilds + 1
                    return originalCacheRuleInitialize(...)
                end
                scheduled[3]()
                assert(rebuilds == 0 and not integration.IsFaulted(),
                    "Reconciling unchanged definitions must not rebuild the rule registry")
                -- Renaming a group changes its exported definition; participation alone does not.
                this.accountWide.trackedRules.alpha = { displayName = "Alpha Prime" }
                this.InvalidateRuleCache()
                hooks.cacheInitBag()
                assert(#scheduled == 4)
                AutoCategory.cacheRuleInitialize = function() error("synthetic cache failure") end
                assert(pcall(scheduled[4]), "Deferred integration errors must not escape")
                assert(integration.IsFaulted() and not this.GetAutoCategoryState().enabled)
                assert(warnings[1]:find("synthetic cache failure", 1, true))
                local warningCount = #warnings
                hooks.cacheInitBag()
                assert(#scheduled == 4 and #warnings == warningCount,
                    "A failed session must stop scheduling and avoid repeated warnings")
            end,
        },
        {
            name = "Synchronization covers all four IC AC scopes and A B A with distinct identities and saved orders",
            run = function()
                for _, characterIC in ipairs({ false, true }) do
                    for _, characterAC in ipairs({ false, true }) do
                        PrepareActive({})
                        local sharedIC = SourceProfile({ "shared_maps", "shared_surveys" }, true)
                        local a = SourceProfile({ "a_maps", "a_treasure" }, false)
                        local b = SourceProfile({ "b_materials" }, false)
                        for _, context in ipairs(contexts) do
                            sharedIC.autoCategoryOrder.contexts[context.key].hidden = { ["ac:New"] = true }
                            a.autoCategoryOrder.contexts[context.key].hidden = { ["ac:Maps"] = true }
                        end
                        a.useCharacterItemList, b.useCharacterItemList = characterIC, characterIC
                        local sharedAC, aAC, bAC = NativeProfile({ "New", "Maps" }),
                            NativeProfile({ "New", "Maps" }), NativeProfile({ "New", "Maps" })
                        this.accountWide, this.character = sharedIC, a
                        AutoCategory.acctSaved, AutoCategory.charSaved = sharedAC, aAC
                        AutoCategory.saved = characterAC and aAC or sharedAC
                        this.ValidateSavedRuleProfiles()
                        this.InvalidateRuleCache()
                        assert(integration.ProjectAutoCategory(), this.autoCategoryFailure)
                        AssertManagedKeys(characterIC and { a_maps = true, a_treasure = true }
                            or { shared_maps = true, shared_surveys = true })
                        local helper = FindAssignment("backpack", "Other" .. icCategoryNameMarkupSuffix)
                        assert(FindAssignment("backpack", characterIC and "Maps" or "New").runpriority < helper.runpriority)
                        local aOrder = a.autoCategoryOrder
                        local sharedOrder = sharedIC.autoCategoryOrder
                        local aOutput = CopyFixtureValue(aAC)
                        local desired = characterIC and a or sharedIC
                        local managed = FindAssignment("backpack", (characterIC and "a_treasure" or "shared_maps")
                            .. icCategoryNameMarkupSuffix)
                        managed.custom = { value = "AC-side setting" }
                        managed.isHidden = true
                        this.character = b
                        AutoCategory.charSaved = bAC
                        AutoCategory.saved = characterAC and bAC or sharedAC
                        this.ValidateSavedRuleProfiles()
                        this.InvalidateRuleCache()
                        assert(integration.ProjectAutoCategory(), this.autoCategoryFailure)
                        AssertManagedKeys(characterIC and { b_materials = true }
                            or { shared_maps = true, shared_surveys = true })
                        if characterIC then
                            assert(FindAssignment("backpack", "Maps").runpriority
                                > FindAssignment("backpack", "Other" .. icCategoryNameMarkupSuffix).runpriority)
                        end
                        assert(a.autoCategoryOrder == aOrder and a.trackedRules.a_treasure.autoCategoryEnabled)
                        if characterIC then
                            assert(table.concat(sharedIC.autoCategoryOrder.contexts.backpack.display, ",")
                                == table.concat(sharedOrder.contexts.backpack.display, ","))
                        end
                        if characterAC then
                            assert(#aAC.bags[1].rules == #aOutput.bags[1].rules
                                and managed.custom.value == "AC-side setting")
                        end
                        this.character = a
                        AutoCategory.charSaved = aAC
                        AutoCategory.saved = characterAC and aAC or sharedAC
                        this.ValidateSavedRuleProfiles()
                        this.InvalidateRuleCache()
                        assert(integration.ProjectAutoCategory(), this.autoCategoryFailure)
                        AssertManagedKeys(characterIC and { a_maps = true, a_treasure = true }
                            or { shared_maps = true, shared_surveys = true })
                        local restored = FindAssignment("backpack", (characterIC and "a_treasure" or "shared_maps")
                            .. icCategoryNameMarkupSuffix)
                        assert(restored.custom.value == "AC-side setting" and restored.isHidden == true)
                        local display = desired.autoCategoryOrder.contexts.backpack.display
                        assert(display[characterIC and #display or 1] == "ac:Maps")
                        assert(sharedAC.unrelated.keep and aAC.unrelated.keep and bAC.unrelated.keep)
                    end
                end
            end,
        },
        {
            name = "Synchronization applies Maps order across both mode switches without losing dormant native references",
            run = function()
                PrepareActive({})
                this.accountWide = SourceProfile({ "shared" }, false)
                this.character = SourceProfile({ "character" }, false)
                this.character.useCharacterItemList = false
                local sharedAC, charAC = NativeProfile({ "New", "Maps" }), NativeProfile({ "New", "Maps" })
                AutoCategory.saved, AutoCategory.acctSaved, AutoCategory.charSaved = sharedAC, sharedAC, charAC
                this.ValidateSavedRuleProfiles()
                this.InvalidateRuleCache()
                assert(integration.ProjectAutoCategory())
                assert(integration.MoveEntries({ ["ac:Maps"] = true }, "backpack", "display", -1))
                assert(integration.MoveEntries({ ["ac:Maps"] = true }, "backpack", "display", -1))
                assert(this.accountWide.autoCategoryOrder.contexts.backpack.display[1] == "ac:Maps")
                local _, scheduled = InstallHooks()
                local function Drain()
                    local pending = {}
                    for index, callback in ipairs(scheduled) do pending[index] = callback end
                    for index = #scheduled, 1, -1 do scheduled[index] = nil end
                    for _, callback in ipairs(pending) do callback() end
                    assert(not integration.NeedsRecovery(), this.autoCategoryFailure)
                end
                this.SetUseCharacterItemList(true)
                Drain()
                assert(this.character.autoCategoryOrder.contexts.backpack.display[6] == "ac:Maps",
                    table.concat(this.character.autoCategoryOrder.contexts.backpack.display, ","))
                assert(FindAssignment("backpack", "Maps").showpriority < FindAssignment("backpack", "New").showpriority)
                this.SetUseCharacterItemList(false)
                Drain()
                assert(FindAssignment("backpack", "Maps").showpriority > FindAssignment("backpack", "New").showpriority)
                local sharedOrder = this.accountWide.autoCategoryOrder
                local sharedMapsPriority = sharedAC.bags[1].rules[2].showpriority
                AutoCategory.saved = charAC
                integration.OnProfileChanged()
                Drain()
                assert(this.accountWide.autoCategoryOrder.contexts.backpack.display[1] == "ac:Maps")
                assert(FindAssignment("backpack", "Maps").showpriority > FindAssignment("backpack", "New").showpriority)
                assert(sharedAC.bags[1].rules[2].showpriority == sharedMapsPriority)
                local withoutMaps = NativeProfile({ "New" })
                AutoCategory.saved = withoutMaps
                integration.OnProfileChanged()
                Drain()
                assert(this.accountWide.autoCategoryOrder.contexts.backpack.display[1] == "ac:Maps")
                for _, row in ipairs(integration.ResolveAutoCategoryOrder("backpack")) do
                    assert(row.reference ~= "ac:Maps", "Dormant native categories must not be shown in another AC profile")
                end
                AutoCategory.saved = sharedAC
                integration.OnProfileChanged()
                Drain()
                assert(FindAssignment("backpack", "Maps").showpriority > FindAssignment("backpack", "New").showpriority)
                assert(sharedOrder.contexts.backpack.display[1] == "ac:Maps")
            end,
        },
        {
            name = "Native exclusion uses an enablement-gated Other predicate without deleting native Other or settings",
            run = function()
                PrepareInitialSetup()
                local ac = AutoCategory
                local _, scheduled = InstallHooks()
                this.accountWide.autoCategoryIntegrationEnabled = true
                this.accountWide.autoCategorySetupComplete = true
                ac.Plugins["Inventory Companion"].initialize()
                for _, callback in ipairs(scheduled) do callback() end
                local nativeOther = Assignment("Other", 90, 90, { external = "Other remains native" })
                ac.saved.bags[1].rules[#ac.saved.bags[1].rules + 1] = nativeOther
                assert(integration.ProjectAutoCategory())
                local native = FindAssignment("backpack", "Selling")
                local isHidden = native.isHidden
                assert(integration.SetEntryIncluded("ac:Selling", "backpack", false))
                local helper = FindAssignment("backpack", "Other" .. icCategoryNameMarkupSuffix)
                assert(helper and helper.icOwned and helper.icRuleKey == "__ic_other")
                assert(FindAssignment("backpack", "New").runpriority > helper.runpriority
                    and helper.runpriority > native.runpriority)
                assert(FindAssignment("backpack", "Other") == nativeOther and native.isHidden == isHidden)
                local previousGetName = GetItemLinkName
                GetItemLinkName = function(link) return link end
                ac.checkingItemLink = "uncategorized synthetic item"
                assert(ac.RulesW.predicate("__ic_other") == true)
                for _, row in ipairs(integration.ResolveAutoCategoryOrder("backpack", { mode = "matching" })) do
                    assert(row.reference ~= "ic:__ic_other")
                end
                assert(this.GetRuntimeRules().__ic_other == nil)
                local priority = native.runpriority
                integration.OnEnablementChanged = originalOnEnablementChanged
                assert(this.SetAutoCategoryIntegrationEnabled(false))
                assert(ac.RulesW.predicate("__ic_other") == false)
                assert(FindAssignment("backpack", helper.name) == nil and native.runpriority == priority)
                assert(this.accountWide.autoCategoryOrder.contexts.backpack.hidden["ac:Selling"])
                assert(this.SetAutoCategoryIntegrationEnabled(true))
                assert(integration.ProjectAutoCategory())
                assert(FindAssignment("backpack", helper.name).runpriority > native.runpriority)
                GetItemLinkName = previousGetName
            end,
        },
        {
            name = "Re-inclusion restores display insertion and initializes matching from the restored display number",
            run = function()
                for _, reference in ipairs({ "ac:Selling", "ic:alpha" }) do
                    PrepareActive({ alpha = { autoCategoryEnabled = true }, beta = { autoCategoryEnabled = true },
                        gamma = { autoCategoryEnabled = true } })
                    assert(integration.ProjectAutoCategory())
                    local remaining = { "ac:New", "ic:beta", "ic:gamma", "ac:Low level",
                        reference == "ic:alpha" and "ac:Selling" or "ic:alpha" }
                    local display = CopyFixtureValue(remaining)
                    table.insert(display, 4, reference)
                    display[#display + 1] = "ic:__ic_other"
                    local matching = CopyFixtureValue(remaining)
                    table.insert(matching, 1, reference)
                    assert(ApplyOrder({ display = display }))
                    assert(ApplyOrder({ matching = matching }))
                    assert(integration.SetEntryIncluded(reference, "backpack", false))
                    local order = this.accountWide.autoCategoryOrder.contexts.backpack
                    assert(order.displayPositions[reference] == 4)
                    assert(integration.SetEntryIncluded(reference, "backpack", true))
                    local restored = this.accountWide.autoCategoryOrder.contexts.backpack
                    assert(restored.display[5] == reference and restored.matching[6] == reference,
                        "Matching must use restored display number 5, not old matching number 1")
                    assert(#restored.display == 7 and #restored.matching == 6)
                    this.ValidateAutoCategoryRecoveryData()
                end
            end,
        },
        {
            name = "Failed exclusion rolls back assignments templates and proposed profile state",
            run = function()
                for _, reference in ipairs({ "ac:Selling", "ic:alpha" }) do
                    PrepareActive({ alpha = { autoCategoryEnabled = true } })
                    assert(integration.ProjectAutoCategory())
                    local order = this.accountWide.autoCategoryOrder
                    local bag = AutoCategory.saved.bags[1]
                    local rows, templates = CopyFixtureValue(bag.rules), bag.icAssignmentTemplates
                    AutoCategory.cacheInitBag = function() error("synthetic exclusion cache failure") end
                    assert(integration.SetEntryIncluded(reference, "backpack", false) == false)
                    assert(integration.IsFaulted() and this.accountWide.autoCategoryOrder == order)
                    assert(this.accountWide.trackedRules.alpha.autoCategoryEnabled)
                    assert(bag.icAssignmentTemplates == templates and #bag.rules == #rows)
                    for index, row in ipairs(bag.rules) do
                        assert(row.name == rows[index].name and row.runpriority == rows[index].runpriority
                            and row.showpriority == rows[index].showpriority)
                    end
                    assert(not order.contexts.backpack.hidden[reference]
                        and next(order.contexts.backpack.displayPositions) == nil)
                end
            end,
        },
        {
            name = "Synchronization rejects incomplete runtime malformed templates and ownership collisions before deleting stale rows",
            run = function()
                for _, scenario in ipairs({ "runtime", "runtime-fields", "runtime-extra", "templates", "collision", "sparse" }) do
                    PrepareActive({ alpha = { autoCategoryEnabled = true } })
                    local bag = AutoCategory.saved.bags[1]
                    local orphan = Assignment("Stale", 42, 43, { icOwned = true, icRuleKey = "other_profile" })
                    bag.rules[#bag.rules + 1] = orphan
                    local order = this.accountWide.autoCategoryOrder
                    local originalRuntime = this.GetRuntimeRules
                    if scenario == "runtime" then this.GetRuntimeRules = function() return {} end
                    elseif scenario == "runtime-fields" or scenario == "runtime-extra" then
                        local incomplete = CopyFixtureValue(originalRuntime())
                        if scenario == "runtime-fields" then incomplete.alpha.display = nil
                        else
                            incomplete.unexpected = CopyFixtureValue(incomplete.alpha)
                            incomplete.unexpected.isPreloaded = false
                        end
                        this.GetRuntimeRules = function() return incomplete end
                    elseif scenario == "templates" then bag.icAssignmentTemplates = { other_profile = { custom = true } }
                    elseif scenario == "collision" then
                        bag.rules[#bag.rules + 1] = Assignment("Other" .. icCategoryNameMarkupSuffix, 40, 40)
                    else bag.rules[2] = nil end
                    assert(integration.ProjectAutoCategory() == false and integration.IsFaulted(), scenario)
                    this.GetRuntimeRules = originalRuntime
                    assert(bag.rules[4] == orphan and orphan.runpriority == 42 and orphan.showpriority == 43
                        and this.accountWide.autoCategoryOrder == order)
                end
            end,
        },
        {
            name = "Explicit profile copying includes exclusions restoration references and complete item preferences by value",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                assert(integration.ProjectAutoCategory())
                assert(integration.SetEntryIncluded("ac:Selling", "backpack", false))
                local source = CopyFixtureValue(this.accountWide)
                source.trackedItems[99] = { link = "item", display = { isHidden = true, isExpanded = false,
                    notifyChat = false, notifyHud = true }, extra = { keep = true } }
                _G[this.SettingsName] = { Default = { account = { source = source } } }
                local _, scheduled = InstallHooks()
                assert(this.CopyProfile("source"))
                assert(#scheduled == 1, "Profile copy must schedule its deferred reconciliation")
                for _, callback in ipairs(scheduled) do callback() end
                local destination = this.accountWide
                local order = destination.autoCategoryOrder.contexts.backpack
                assert(order.hidden["ac:Selling"] and order.displayPositions["ac:Selling"] == 2)
                assert(destination.trackedItems[99].display.isExpanded == false
                    and destination.trackedItems[99].display.notifyChat == false
                    and destination.trackedItems[99].extra.keep)
                order.hidden["ac:Selling"] = nil
                destination.trackedItems[99].extra.keep = false
                assert(source.autoCategoryOrder.contexts.backpack.hidden["ac:Selling"]
                    and source.trackedItems[99].extra.keep)
            end,
        },
        {
            name = "Cold startup and reload-equivalent deferred projection use IC saved order and remove stale assignments",
            run = function()
                NewFixture()
                this.accountWide.trackedRules.alpha = { autoCategoryEnabled = true }
                this.accountWide.autoCategoryIntegrationEnabled = true
                this.accountWide.autoCategorySetupComplete = true
                for _, context in ipairs(contexts) do
                    this.accountWide.autoCategoryOrder.contexts[context.key] = {
                        display = { "ac:Low level", "ic:alpha", "ac:New", "ac:Selling" },
                        matching = { "ic:alpha", "ac:Low level", "ac:Selling", "ac:New" },
                    }
                    local bag = AutoCategory.saved.bags[context.bag]
                    bag.rules[#bag.rules + 1] = Assignment("Stale", 200, 200,
                        { icOwned = true, icRuleKey = "previous_character", custom = { keep = true } })
                end
                this.ValidateSavedRuleProfiles()
                this.InvalidateRuleCache()
                local ac = NewStartupAutoCategory()
                local _, scheduled = InstallHooks()
                integration.Initialize()
                ac.Plugins["Inventory Companion"].initialize()
                assert(select(1, integration.GetStatus()) == "pending")
                ac.Inited = true
                scheduled[1]()
                assert(integration.IsEditorActive() and not integration.NeedsRecovery())
                local order = this.accountWide.autoCategoryOrder.contexts.backpack
                assert(order.display[1] == "ac:Low level" and order.matching[1] == "ic:alpha")
                assert(FindAssignment("backpack", "Stale") == nil)
                assert(ac.saved.bags[1].icAssignmentTemplates.previous_character.custom.keep)
                local before = table.concat(order.display, ",")
                this.InvalidateRuleCache()
                integration.OnProfileChanged()
                scheduled[#scheduled]()
                assert(table.concat(this.accountWide.autoCategoryOrder.contexts.backpack.display, ",") == before)
            end,
        },
        {
            name = "Synthetic inventory-style burst coalesces 100 pattern updates across 128 groups and seven contexts",
            run = function()
                local rules = {}
                for index = 1, 128 do
                    rules["burst_" .. index] = {
                        displayName = "Burst " .. index, addedPatterns = { "synthetic*" }, autoCategoryEnabled = true,
                    }
                end
                PrepareActive(rules)
                assert(integration.ProjectAutoCategory())
                integration.OnRuleMutation = originalOnRuleMutation
                local _, scheduled = InstallHooks()
                local refreshes, caches = 0, 0
                AutoCategory.RefreshList = function() refreshes = refreshes + 1 end
                AutoCategory.cacheInitBag = function() caches = caches + 1 end
                local order, sourceRules = this.accountWide.autoCategoryOrder, this.accountWide.trackedRules
                local started = os.clock()
                for _ = 1, 100 do integration.OnRuleMutation("patterns", "burst_1") end
                assert(#scheduled == 100)
                for _, callback in ipairs(scheduled) do callback() end
                assert(refreshes == 7 and caches == 0 and not integration.NeedsRecovery(),
                    string.format("Expected seven refreshes, zero cache rebuilds and no recovery; got %d/%d/%s",
                        refreshes, caches, tostring(integration.NeedsRecovery())))
                assert(this.accountWide.autoCategoryOrder == order and this.accountWide.trackedRules == sourceRules)
                for _, context in ipairs(contexts) do
                    assert(#AutoCategory.saved.bags[context.bag].rules == 135)
                end
                return string.format("Synthetic only: 100 updates, 128 groups, seven contexts; %.2f ms CPU; seven refreshes, zero cache rebuilds.",
                    (os.clock() - started) * 1000)
            end,
        },
        {
            name = "Group additions renames and deletions reconcile active output and preserve inactive profiles",
            run = function()
                PrepareActive({})
                assert(integration.ProjectAutoCategory())
                integration.OnRuleMutation = originalOnRuleMutation
                local _, scheduled = InstallHooks()
                local inactive = NativeProfile({ "Inactive" })
                AutoCategory.charSaved = inactive
                this.CreateCustomRule("lifecycle", "Original")
                this.UpdateRulePatterns("lifecycle", { "synthetic*" })
                scheduled[#scheduled]()
                assert(FindAssignment("backpack", "Original" .. icCategoryNameMarkupSuffix))
                this.UpdateRuleProperty("lifecycle", "displayName", "Renamed")
                scheduled[#scheduled]()
                assert(FindAssignment("backpack", "Original" .. icCategoryNameMarkupSuffix) == nil)
                assert(FindAssignment("backpack", "Renamed" .. icCategoryNameMarkupSuffix))
                this.DeleteCustomRule("lifecycle")
                scheduled[#scheduled]()
                assert(FindAssignment("backpack", "Renamed" .. icCategoryNameMarkupSuffix) == nil)
                assert(not integration.NeedsRecovery() and this.GetRuntimeRules().lifecycle == nil)
                for _, context in ipairs(contexts) do
                    local orders = this.accountWide.autoCategoryOrder.contexts[context.key]
                    assert(orders.displayPositions["ic:lifecycle"] == nil)
                    for _, mode in ipairs({ "display", "matching" }) do
                        for _, reference in ipairs(orders[mode]) do assert(reference ~= "ic:lifecycle") end
                    end
                    assert(#inactive.bags[context.bag].rules == 1
                        and inactive.bags[context.bag].rules[1].name == "Inactive")
                end
            end,
        },
        {
            name = "AutoCategory operations omit global FCO baselines from profiles without created test groups",
            run = function()
                NewFixture()
                local fcoKey = "__ic_fco_deconstruct"
                this.preLoadedRulesets[fcoKey] = {
                    displayName = "Deconstruct", patterns = {}, isFCOGroup = true,
                    markerKey = fcoKey,
                    display = { show = true, notify = false, bank = false, group = true,
                        isExpanded = true, isHidden = false },
                }
                this.character.itemListInitialized = true
                this.accountWide.fcoTestGroupsCreated = false
                this.character.fcoTestGroupsCreated = false
                this.accountWide.autoCategoryOrder.contexts.backpack = {
                    display = { "ic:alpha" }, matching = { "ic:alpha" }, hidden = {},
                }
                this.character.autoCategoryOrder.contexts.backpack = {
                    display = { "ic:beta" }, matching = { "ic:beta" }, hidden = {},
                }
                this.InvalidateRuleCache()
                local accountRows = integration.ResolveAutoCategoryOrder("backpack", { mode = "display" })
                assert(#accountRows == 1 and accountRows[1].ruleKey == "alpha")
                assert(this.GetRuntimeRules()[fcoKey] == nil,
                    "Unconfigured profile must not enumerate the global FCO identity")
                this.SetUseCharacterItemList(true)
                local characterRows = integration.ResolveAutoCategoryOrder("backpack", { mode = "display" })
                assert(#characterRows == 1 and characterRows[1].ruleKey == "beta")
                assert(this.GetRuntimeRules()[fcoKey] == nil,
                    "Profile switch must not make unrelated FCO baselines required")
            end,
        },
        {
            name = "AutoCategory status tells what a retry, a repair and a reset are doing, and how they ended",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                assert(integration.ProjectAutoCategory())
                local during
                AutoCategory.cacheInitBag = function() during = { integration.GetStatus() } end
                local function CheckStatus(message)
                    assert(during and during[1] == "pending" and during[2] == message, during and during[2])
                    local state, ended = integration.GetStatus()
                    assert(state == "available" and ended ~= message, ended)
                    during = nil
                end
                integration.Fail("synthetic failure")
                assert(integration.RetrySynchronization(), this.autoCategoryFailure)
                CheckStatus("Retrying AutoCategory synchronization.")
                integration.InjectTestAssignment()
                integration.Fail("synthetic failure")
                assert(integration.ShowAssignmentRepair())
                during = nil
                ConfirmSetup()
                CheckStatus("Repairing AutoCategory assignments.")
                assert(integration.ShowIntegrationReset())
                ConfirmSetup()
                ConfirmSetup()
                CheckStatus("Rebuilding AutoCategory integration.")
            end,
        },
        {
            name = "An error in any function that changes the AutoCategory integration stops it, and doesn't reach the caller",
            run = function()
                local state = this.GetAutoCategoryState
                local function NoState() error("synthetic state failure") end
                for _, case in ipairs({
                    { "Initialize", integration.Initialize, "synthetic state failure", NoState },
                    { "OnRuleMutation", originalOnRuleMutation, "synthetic state failure", NoState, "rename", "alpha" },
                    { "OnProfileChanged", integration.OnProfileChanged, "synthetic state failure", NoState },
                    { "OnEnablementChanged", originalOnEnablementChanged, "enablement must be boolean", state, "yes" },
                    { "ProjectAutoCategory", integration.ProjectAutoCategory, "Active profiles changed", state, {} },
                    { "MoveEntries", integration.MoveEntries, "Unknown AutoCategory context", state, {}, "nowhere" },
                    { "CopyBothOrders", integration.CopyBothOrders, "Unknown AutoCategory copy context", state, "nowhere", "bank" },
                    { "CompleteInitialSetup", integration.CompleteInitialSetup, "Unknown AutoCategory starting preset", state, "nowhere" },
                    { "SetEntryIncluded", integration.SetEntryIncluded, "Invalid AutoCategory inclusion change", state },
                }) do
                    local name, operation, expected = case[1], case[2], case[3]
                    PrepareActive({ alpha = { autoCategoryEnabled = true } })
                    if name == "Initialize" then
                        AutoCategory.Inited = false
                        AutoCategory.Plugins = {}
                    end
                    assert(not integration.IsFaulted(), this.autoCategoryFailure)
                    this.GetAutoCategoryState = case[4]
                    local ok, result = pcall(operation, case[5], case[6])
                    this.GetAutoCategoryState = state
                    assert(ok and result == false, name .. " passes its error on: " .. tostring(result))
                    assert(integration.IsFaulted() and this.autoCategoryFailure:find(expected, 1, true),
                        name .. ": " .. tostring(this.autoCategoryFailure))
                end
            end,
        },
        {
            name = "AutoCategory counts as being brought in line only until its refresh ends or fails",
            run = function()
                PrepareActive({ alpha = { autoCategoryEnabled = true } })
                this.RefreshAutoCategoryUI = function() end
                local during, afterFailure
                AutoCategory.cacheInitBag = function()
                    if during ~= nil then return end
                    during = integration.TimingSnapshot().reconciling
                    integration.Fail("synthetic failure")
                    afterFailure = integration.TimingSnapshot().reconciling
                end
                integration.ProjectAutoCategory()
                assert(during == true and afterFailure == false)
                assert(integration.TimingSnapshot().reconciling == false)
                this.autoCategoryFailure, this.autoCategoryFailureTraceback = nil, nil
            end,
        },
        {
            name = "A failure and a reset cancel the AutoCategory synchronization that was still waiting",
            run = function()
                local previousCallLater, project = zo_callLater, integration.ProjectAutoCategory
                local waiting, projections = {}, 0
                local ok, err = pcall(function()
                    for _, stop in ipairs({
                        function() end,
                        function()
                            integration.Fail("synthetic failure")
                            -- A repair clears the failure like this, and doesn't cancel anything itself.
                            this.autoCategoryFailure, this.autoCategoryFailureTraceback = nil, nil
                        end,
                        function()
                            assert(integration.ShowIntegrationReset())
                            ConfirmSetup()
                            ConfirmSetup()
                        end,
                    }) do
                        integration.ProjectAutoCategory = project
                        PrepareActive({ alpha = { autoCategoryEnabled = true } })
                        this.RefreshAutoCategoryUI = function() end
                        assert(integration.ProjectAutoCategory())
                        waiting = {}
                        zo_callLater = function(callback) waiting[#waiting + 1] = callback end
                        integration.OnRuleMutation = originalOnRuleMutation
                        integration.OnRuleMutation("rename", "alpha")
                        local callback = assert(waiting[1], "Nothing is waiting")
                        stop()
                        integration.ProjectAutoCategory = function() projections = projections + 1 end
                        callback()
                        assert(projections == 1, "Only the one that nothing stopped may run")
                    end
                end)
                zo_callLater, integration.ProjectAutoCategory = previousCallLater, project
                assert(ok, err)
            end,
        },
    }
end
