-- Who is told to redraw when something changes, how often, and in which order. All of the addon's files are loaded, in
-- the order of the manifest. Only what draws is replaced, by a function that notes its name.
local this = InventoryCompanion
local told = {}

local function Note(name)
    return function() told[#told + 1] = name end
end

-- The names that the lists below use.
local drawing = {
    RefreshResourceProgressBars = "bars", RefreshCurrencyPanel = "summary", InitializeCurrencyGridColumns = "summary entries",
    RefreshItemTrackerPanel = "tracker", ResetPriorityWatch = "tracker forgets",
    RefreshCurrenciesEditor = "currencies tab", RefreshTrackedItemsEditor = "items tab", RefreshGroupsEditor = "groups tab",
    RefreshAutoCategoryEditor = "autocategory tab", InvalidateEditorHistory = "editor forgets",
    RefreshItemTransferStatus = "transfer progress", UpdateEventRegistry = "events",
}

local UpdateEventRegistry = this.UpdateEventRegistry

local function Start()
    for name, label in pairs(drawing) do
        assert(type(this[name]) == "function", name)
        this[name] = Note(label)
    end
    for _, name in ipairs({ "InitResourceProgressBars", "InitItemTrackerPanel", "InitCurrencyPanel",
        "InitializeItemTransfersPanel" }) do
        assert(type(this[name]) == "function", name)
        this[name] = function() end
    end
    this.PanelLayout.CompleteInitialization = function() end
    this.PanelLayout.UpdateVisibility = Note("layout")
    this.PanelLayout.OnProfileChanged = Note("layout")
    this.RenderTrackerSnapshot = function(...) told[#told + 1] = "tracker counts"; told.render = { n = select("#", ...), ... } end
    this.RefreshItemTransfersPanel = function(contents) told[#told + 1] = "transfers"; told.contents = contents end
    this.GetCurrencyGridColumnLimit = function() return 3 end
    CALLBACK_MANAGER = { RegisterCallback = function() end, FireCallbacks = function(_, name)
        assert(name == "LAM-RefreshPanel")
        told[#told + 1] = "settings page"
    end }
    BeforeStart()  -- Kept by the runner: the addon's start-up.
end

local function Expect(what, ...)
    local expected, actual = table.concat({ ... }, ", "), table.concat(told, ", ")
    assert(actual == expected, what .. ":\n  told     " .. actual .. "\n  expected " .. expected)
end

local function Reset()
    for key in pairs(told) do told[key] = nil end
end

local started
local tests = {}
local function Add(name, run)
    tests[#tests + 1] = { name = name, run = function()
        if not started then Start(); started = true end
        local profile = this.GetSettingsProfile()
        profile.trackedItems, profile.trackedRules = {}, {}
        this.accountWide.fcoIntegrationState, this.accountWide.ttcIntegration.state = "off", "off"
        this.autoCategoryFailure, this.autoCategoryFailureTraceback = nil, nil
        this.InvalidateRuleCache()
        Reset()
        run(profile)
    end }
end

-- Puts stand-ins in place for one test.
local function With(owner, values, run)
    local previous = {}
    for name, value in pairs(values) do previous[name] = owner[name]; owner[name] = value end
    local ok, failure = pcall(run)
    for name in pairs(values) do owner[name] = previous[name] end
    if not ok then error(failure, 0) end
end

Add("Change of settings redraws every panel and the settings page once, before the events", function()
    With(this, { SeedCurrencyNotificationBaselines = Note("notifications") }, function()
        this.RefreshProfileSettings()
    end)
    Expect("Another profile", "notifications", "bars", "summary", "tracker",
        "settings page", "currencies tab", "autocategory tab", "items tab", "groups tab", "layout", "events")
end)

Add("Change of the FCO ItemSaver integration forgets first, then redraws the tabs and the tracker", function()
    With(this.AutoCategoryIntegration, { OnProfileChanged = Note("autocategory"), OnFCOAvailabilityChanged = Note("autocategory") }, function()
        With(this, { StartTrackerMarkerPolling = Note("polling") }, function()
            With(this.FCOItemSaver, { IsReady = function() return true end }, this.FCOItemSaver.Enable)
            Expect("Turned on", "editor forgets", "tracker forgets", "autocategory", "autocategory",
                "items tab", "groups tab", "autocategory tab", "tracker", "events", "polling")
        end)
    end)
end)

Add("Change of the Tamriel Trade Centre integration redraws the tabs, and leaves the tracker to its scan", function()
    With(this.AutoCategoryIntegration, { OnProfileChanged = Note("autocategory") }, function()
        With(this.TrackingSnapshot, { UpdateConsumers = Note("scan") }, function()
            With(this.TamrielTradeCentre, { IsReady = function() return true end, UpdateAvailabilityPolling = function() end },
                this.TamrielTradeCentre.Enable)
        end)
    end)
    Expect("Turned on", "editor forgets", "tracker forgets", "autocategory", "items tab", "groups tab", "autocategory tab", "scan", "events")
end)

Add("Change of all groups by the clear command redraws the tabs and the tracker", function()
    With(this.AutoCategoryIntegration, { OnRuleMutation = function() end }, function()
        SLASH_COMMANDS["/icclearoverrides"]()
    end)
    Expect("Cleared", "items tab", "groups tab", "autocategory tab", "tracker")
end)

Add("Change of a tracked item in the item menu redraws the tracker once", function(profile)
    local choose
    With(_G, { ZO_Inventory_GetBagAndIndex = function() return BAG_BACKPACK, 1 end, GetItemId = function() return 7 end,
        GetItemLink = function() return "link" end, GetItemLinkIcon = function() return "icon" end,
        IsBankOpen = function() return false end, IsGuildBankOpen = function() return false end,
        AddCustomMenuItem = function(_, callback) choose = choose or callback end }, function()
        ItemMenu({})
        choose()
    end)
    assert(profile.trackedItems[7], "The item must be tracked before the tracker is told")
    Expect("Tracked", "tracker", "events")
end)

Add("Change undone in the Currencies tab redraws the Summary panel once", function()
    local snapshot = this.CaptureEditorState("currencies")
    With(this.TrackingSnapshot, { UpdateConsumers = Note("scan") }, function()
        With(this, { SeedCurrencyNotificationBaselines = Note("notifications") }, function()
            assert(this.RestoreEditorState("currencies", snapshot))
        end)
    end)
    Expect("Undone", "scan", "notifications", "summary", "events")
end)

Add("Change undone in the other tabs redraws the tracker, and the Summary panel only for groups", function(profile)
    With(this.TrackingSnapshot, { UpdateConsumers = Note("scan") }, function()
        for _, panel in ipairs({ "items", "groups", "autocategory" }) do
            if panel == "autocategory" then
                profile.autoCategoryOrder.contexts.backpack = profile.autoCategoryOrder.contexts.backpack
                    or { display = {}, matching = {}, hidden = {}, displayPositions = {} }
            end
            local snapshot = this.CaptureEditorState(panel, "backpack", "display")
            Reset()
            assert(this.RestoreEditorState(panel, snapshot, "backpack", "display"))
            local expected = { "scan", "summary entries", "tracker" }
            if panel == "groups" then expected[#expected + 1] = "summary" end
            expected[#expected + 1] = "events"
            Expect("Undone in " .. panel, unpack(expected))
        end
    end)
end)

Add("Change of what the Summary panel shows redraws it once", function(profile)
    for key, rule in pairs(this.GetRuntimeRules()) do
        if not rule.display.isHidden and not rule.isInactive then
            profile.PanelSettings.Currency.summaryOrder = { "group:" .. key }
            break
        end
    end
    With(this.TrackingSnapshot, { UpdateConsumers = Note("scan") }, function()
        local group, capacity
        local rows = this.GetCurrencyEditorRows()
        for _, row in ipairs(rows) do
            if row.kind == "group" then group = group or row elseif row.kind == "capacity" then capacity = capacity or row end
        end
        Reset()
        this.SetCurrencyEditorShow(assert(group, "No group"), "both")
        Expect("A group", "scan", "summary", "events")
        Reset()
        this.SetCurrencyEditorShow(assert(capacity), "none")
        Expect("Bag space", "summary", "events")
        Reset()
        this.SaveCurrencyEditorOrder(rows)
        Expect("The order", "summary", "events")
    end)
end)

Add("Change of the counts tells only the panels that show them", function(profile)
    local later = {}
    local function Finish()
        for _ = 1, 50 do
            local callback = table.remove(later, 1)
            if not callback then return end
            callback()
        end
        error("The scan doesn't end")
    end
    local tracker = this.GetPanelSettings("Tracker")
    local item = { bagId = BAG_BACKPACK, slotIndex = 1, itemId = 7, link = "link", count = 2, icon = "icon" }
    With(_G, { zo_callLater = function(callback) later[#later + 1] = callback; return #later end,
        zo_removeCallLater = function() end, IsBankOpen = function() return false end,
        IsESOPlusSubscriber = function() return false end, GetItemId = function() return 0 end,
        GetBagSize = function() return 0 end }, function()
        With(this.InventoryScanner, { GetBagContents = function() return {} end }, function()
            for _, case in ipairs({ { true, false }, { true, true }, { false, true } }) do
                tracker.showTrackedItemsPanel = case[1]
                With(this.TrackingSnapshot, { HasSummaryConsumer = function() return case[2] end }, function()
                    local expected = {}
                    if case[1] then expected[1] = "tracker counts" end
                    if case[2] then expected[#expected + 1] = "summary" end
                    Reset()
                    this.TrackingSnapshot.RequestRefresh()
                    Finish()
                    Expect("A whole scan", unpack(expected))
                    if case[1] then
                        assert(told.render.n == 8 and told.render[1] and told.render[3] == profile.trackedItems
                            and told.render[4] == true and told.render[5] == "inventory" and told.render[7] == true,
                            "The tracker must get all that it draws")
                    end
                    Reset()
                    this.TrackingSnapshot.QueueSlotUpdate(BAG_BACKPACK, 1)
                    Finish()
                    Expect("One slot", unpack(expected))
                    if case[1] then
                        assert(told.render.n == 8 and told.render[3] == profile.trackedItems and told.render[4] == true
                            and told.render[5] == "inventory" and told.render[7] == false, "The tracker must get all that it draws")
                    end
                end)
            end
        end)
    end)
    tracker.showTrackedItemsPanel = nil
end)

Add("Change of FCO ItemSaver's markers redraws the Groups and AutoCategory tabs, not the Items tab", function()
    this.accountWide.fcoIntegrationState = "enabled"
    With(this.FCOItemSaver, { IsReady = function() return false end, GetAvailabilitySignature = function() return "other" end }, function()
        With(this.AutoCategoryIntegration, { OnFCOAvailabilityChanged = Note("autocategory") }, function()
            With(this.TrackingSnapshot, { RequestRefresh = Note("scan") }, function()
                this.PollTrackerMarkers()
                Expect("Another marker", "autocategory", "groups tab", "autocategory tab", "scan", "events")
                Reset()
                this.PollTrackerMarkers()
                Expect("The same markers")
            end)
        end)
    end)
end)

Add("Change of AutoCategory's state redraws the settings page and the tabs once, and only a real change", function()
    local all = { "settings page", "currencies tab", "autocategory tab", "items tab", "groups tab" }
    local state = this.AutoCategoryState
    state.SetStatus("available", "test")
    Expect("Another state", unpack(all))
    Reset()
    state.SetStatus("available", "test")
    Expect("The same state")
    With(this, { RefreshGroupsEditor = function() error("drawing failed") end }, function()
        this.AutoCategoryIntegration.Fail("test")
    end)
    Expect("A failure, with a tab that fails too", "settings page", "currencies tab", "autocategory tab", "items tab")
    assert(this.AutoCategoryIntegration.IsFaulted())
    Reset()
    this.autoCategoryFailure, this.autoCategoryFailureTraceback = nil, nil
    state.SetStatus("absent", "test")
    Expect("After that failure", unpack(all))
end)

Add("Change of currency limits makes their new list first, then redraws the bars as often as before, and the Summary panel once", function()
    local queued, limitsChanged
    With(this, { HasVisibleCurrencyResources = function() return true end, HasVisibleCappedProgressBars = function() return true end,
        RefreshProgressBarResourceDiscovery = Note("list of bars") }, function()
        With(EVENT_MANAGER, { RegisterForEvent = function(_, _, event, callback)
            if event == EVENT_CURRENCY_CAPS_CHANGED then limitsChanged = callback end
        end }, UpdateEventRegistry)
        With(_G, { zo_callLater = function(callback) queued = callback; return 1 end }, function() limitsChanged() end)
        queued()
    end)
    Expect("Other limits", "list of bars", "bars", "summary", "bars", "events")
end)

Add("Change of all panels' visibility by key redraws only the settings page", function()
    this.ToggleAllPanels()
    Expect("Hidden", "layout", "settings page")
    this.ToggleAllPanels()
end)

Add("Change announced under an unknown name, or signed up for without a function, stops at once", function()
    assert(not pcall(this.Changes.Announce, "Grups"))
    assert(not pcall(this.Changes.SignUp, "Grups", function() end))
    assert(not pcall(this.Changes.SignUp, "Groups", nil))
end)

-- None of the panels is registered with PanelLayout here, as when the addon starts and the check is asked first.
Add("Change of markers is looked for only while a panel that shows counts is visible", function()
    this.accountWide.fcoIntegrationState = "enabled"
    local state = this.TrackingSnapshot.state
    local hidden, groups = {}, false
    local function Window(key) return { IsHidden = function() return hidden[key] end } end
    With(_G, { InventoryCompanion_ItemTrackerFloat = Window("tracker"), InventoryCompanion_CurrencyFloat = Window("summary") }, function()
        With(this.FCOItemSaver, { IsReady = function() return true end, GetAvailabilitySignature = function() return "same" end }, function()
            With(this.TrackingSnapshot, { RequestRefresh = Note("scan"), HasSummaryConsumer = function() return groups end }, function()
                -- With an index that is out of date, a check that runs asks for a scan.
                With(state, { trackerSlotIndex = {}, markerAvailabilitySignature = "same" }, function()
                    for _, trackerHidden in ipairs({ true, false }) do
                        for _, summaryHidden in ipairs({ true, false }) do
                            for _, shown in ipairs({ true, false }) do
                                hidden.tracker, hidden.summary, groups = trackerHidden, summaryHidden, shown
                                Reset()
                                this.StartTrackerMarkerPolling()
                                this.PollTrackerMarkers()
                                local what = string.format("Tracker hidden %s, Summary hidden %s, groups in it %s",
                                    tostring(trackerHidden), tostring(summaryHidden), tostring(shown))
                                if not trackerHidden or shown and not summaryHidden then Expect(what, "scan") else Expect(what) end
                            end
                        end
                    end
                end)
            end)
        end)
    end)
    this.StopTrackerMarkerPolling()
end)

Add("Change announced once redraws the settings page once, as it signs up only once", function()
    local all = { "settings page", "currencies tab", "autocategory tab", "items tab", "groups tab" }
    this.Changes.Announce("AutoCategoryStatus")
    Expect("AutoCategory's state", unpack(all))
    Reset()
    this.Changes.Announce("AllPanelsHidden")
    Expect("All panels", "settings page")
    Reset()
    this.Changes.Announce("ProfileSettings")
    Expect("The profile", "bars", "summary", "tracker", unpack(all))
end)

Add("Change before the settings page exists redraws neither that page nor any tab of the editor", function()
    Expect("Nothing yet")
    assert(StatusBeforeSettings == "", StatusBeforeSettings)
end)

function GetChangesTests() return tests end
function ToldSoFar() local all = table.concat(told, ", "); Reset(); return all end
