local this = InventoryCompanion

local function Setup()
    this.Name = "InventoryCompanion_TTCTests"
    EVENT_MANAGER = { RegisterForUpdate = function() end, UnregisterForUpdate = function() end }
    this.accountWide = { ttcIntegration = this.TamrielTradeCentre.PrepareSettings(nil, "settings") }
    this.Utils = OldUtils() -- For the addon as it was before the move onto LibTimsUtilities.
    LibTimsUtilities.Messages.UserWarning = function(_, message) this.lastTTCWarning = message end
    this.InvalidateRuleCache = function() end
    this.ResetPriorityWatch = function() end
    this.InvalidateEditorHistory = function() end
    this.AutoCategoryIntegration = { OnProfileChanged = function() end }
    this.RefreshTrackedItemsEditor = function() end
    this.RefreshGroupsEditor = function() end
    this.RefreshAutoCategoryEditor = function() end
    this.TrackingSnapshot = { UpdateConsumers = function() end }
    this.UpdateEventRegistry = function() end
    this.lastTTCWarning = nil
    TamrielTradeCentrePrice = {
        PriceTable = { Data = {} },
        GetPriceInfo = function() return { SuggestedPrice = 2, Avg = 3 } end,
    }
    GetSlotStackSize = function() return 200, 200 end
    this.TamrielTradeCentre.BuildTTCBands()
end

function GetTamrielTradeCentreTests()
    local tests = {}
    local function Add(name, run) tests[#tests + 1] = { name = name, run = run } end

    Add("TTC settings validate boundaries while preserving unrelated fields", function()
        Setup()
        local adapter = this.TamrielTradeCentre
        local settings = adapter.PrepareSettings({ extra = "keep", trashMaximum = 0, treasureMinimum = 1 }, "TTC")
        assert(settings.extra == "keep" and settings.trashMaximum == 0 and settings.treasureMinimum == 1)
        assert(not pcall(adapter.PrepareSettings, { trashMaximum = 10, treasureMinimum = 10 }, "TTC"))
        assert(not pcall(adapter.PrepareSettings, { priceChoice = "invalid" }, "TTC"))
        assert(not pcall(adapter.PrepareSettings, { trashMaximum = 1.5 }, "TTC"))
        assert(not pcall(adapter.PrepareSettings, { treasureMinimum = 1000, jackpotMinimum = 1000 }, "TTC"))
        assert(adapter.PrepareSettings({ treasureMinimum = 200000 }, "TTC").jackpotMinimum == 200001)
    end)

    Add("TTC group availability follows settings and dependency readiness", function()
        Setup()
        local adapter = this.TamrielTradeCentre
        local conditions = { include = { { id = "junk" }, { id = "ttcTrash" } }, exclude = {} }
        assert(adapter.GetConditionsInactiveReason(conditions) == "TTC integration is off")
        this.accountWide.ttcIntegration.state = "suspended"
        assert(adapter.GetConditionsInactiveReason(conditions) == "TTC suspended")
        this.accountWide.ttcIntegration.state = "enabled"
        assert(adapter.GetConditionsInactiveReason(conditions) == nil)
        TamrielTradeCentrePrice.PriceTable = nil
        assert(adapter.GetConditionsInactiveReason(conditions):find("not ready", 1, true))
        assert(adapter.GetConditionsInactiveReason({ include = { { id = "junk" } }, exclude = {} }) == nil)
    end)

    Add("TTC valuation uses actual quantity and preferred price fallback", function()
        Setup()
        local adapter = this.TamrielTradeCentre
        assert(adapter.GetSlotValue("link", 1, 1) == 400)
        this.accountWide.ttcIntegration.priceChoice = "suggestedUpper"
        adapter.ClearCache()
        assert(adapter.GetSlotValue("link", 1, 1) == 500)
        TamrielTradeCentrePrice.GetPriceInfo = function() return { Avg = 3 } end
        assert(adapter.GetSlotValue("link", 1, 1) == 600)
        TamrielTradeCentrePrice.GetPriceInfo = function() return { SuggestedPrice = 0, Avg = 3 } end
        assert(adapter.GetSlotValue("link", 1, 1) == 0)
        GetSlotStackSize = function() return 2217, 200 end
        assert(adapter.GetSlotValue("craft", 4, 1) == 0)
    end)

    Add("TTC caches unit price but classifies current quantities independently", function()
        Setup()
        local adapter, calls = this.TamrielTradeCentre, 0
        local quantities = { 1, 5, 50000, 2217 }
        GetSlotStackSize = function(_, slot) return quantities[slot], 200 end
        TamrielTradeCentrePrice.GetPriceInfo = function() calls = calls + 1; return { SuggestedPrice = 10 } end
        assert(adapter.ClassifyItem("same", 1, 1) == "trash")
        assert(adapter.ClassifyItem("same", 1, 2) == "trash")
        assert(adapter.ClassifyItem("same", 1, 3) == "treasure")
        assert(adapter.ClassifyItem("same", 4, 4) == "treasure")
        quantities[1] = 100
        assert(adapter.ClassifyItem("same", 1, 1) == "treasure" and calls == 1)
        quantities[1] = 0
        local value, state = adapter.GetSlotValue("same", 1, 1)
        assert(value == nil and state == "error")
    end)

    Add("TTC caps valuation at the reported stack maximum without caching quantities or limits", function()
        Setup()
        local adapter, calls = this.TamrielTradeCentre, 0
        local quantity, maximum
        GetSlotStackSize = function() return quantity, maximum end
        TamrielTradeCentrePrice.GetPriceInfo = function()
            calls = calls + 1
            return { SuggestedPrice = 50 }
        end
        for _, case in ipairs({
            { 1, 200, 50, "trash" },
            { 199, 200, 9950, "treasure" },
            { 200, 200, 10000, "treasure" },
            { 2500, 200, 10000, "treasure" },
            { 2500, 100, 5000, "treasure" },
            { 2500, 500, 25000, "treasure" },
            { 3, 1, 50, "trash" },
            { 2500, 5000, 125000, "jackpot" },
        }) do
            quantity, maximum = case[1], case[2]
            local value, state = adapter.GetSlotValue("same", 4, 1)
            assert(value == case[3] and state == "value")
            assert(adapter.ClassifyItem("same", 4, 1) == case[4])
        end
        assert(calls == 1, "Only the unit price should be cached")
    end)

    Add("TTC reports invalid maximum stack sizes instead of guessing a cap", function()
        Setup()
        local adapter = this.TamrielTradeCentre
        for _, case in ipairs({
            {}, { 0 }, { -1 }, { 1.5 }, { "200" }, { false }, { math.huge }, { 0 / 0 },
        }) do
            GetSlotStackSize = function() return 2500, case[1] end
            local value, state, detail = adapter.GetSlotValue("same", 4, 1)
            assert(value == nil and state == "error" and detail:find("maximum stack size", 1, true))
        end
        assert(this.lastTTCWarning and this.lastTTCWarning:find("maximum stack size is invalid", 1, true))
    end)

    Add("TTC price choices use selected prices and fall back to average", function()
        Setup()
        local adapter = this.TamrielTradeCentre
        local record = { SuggestedPrice = 2, Min = 1, Max = 5, Avg = 3, SaleAvg = 4 }
        TamrielTradeCentrePrice.GetPriceInfo = function() return record end
        for _, case in ipairs({
            { "suggested", "SuggestedPrice", 400 },
            { "suggestedUpper", "SuggestedPrice", 500 },
            { "minimum", "Min", 200 },
            { "maximum", "Max", 1000 },
            { "average", "Avg", 600 },
            { "saleAverage", "SaleAvg", 800 },
        }) do
            local choice, field, expected = case[1], case[2], case[3]
            assert(adapter.PrepareSettings({ priceChoice = choice }, "TTC").priceChoice == choice)
            adapter.SetPriceChoice(choice)
            assert(adapter.GetSlotValue("item", 1, 1) == expected, choice)
            local original = record[field]
            record[field] = nil
            adapter.ClearCache()
            local value, state = adapter.GetSlotValue("item", 1, 1)
            if field == "Avg" then
                assert(value == nil and state == "noData")
            else
                assert(value == 600, choice .. " must fall back to Average")
            end
            record[field] = original
            adapter.ClearCache()
        end
        adapter.SetPriceChoice("maximum")
        record.Max = -1
        adapter.ClearCache()
        assert(adapter.GetSlotValue("item", 1, 1) == 600)
        assert(this.lastTTCWarning and this.lastTTCWarning:find("Maximum price is malformed", 1, true))
        record.Max = 0
        adapter.ClearCache()
        assert(adapter.GetSlotValue("item", 1, 1) == 0)
        record.Max, record.Avg = nil, -1
        adapter.ClearCache()
        local value, state = adapter.GetSlotValue("item", 1, 1)
        assert(value == nil and state == "noData")
    end)

    Add("Changing TTC price choice invalidates cached bands", function()
        Setup()
        local adapter = this.TamrielTradeCentre
        TamrielTradeCentrePrice.GetPriceInfo = function() return { Min = 0, Max = 10, Avg = 3 } end
        adapter.SetPriceChoice("minimum")
        assert(adapter.ClassifyItem("item", 1, 1) == "trash")
        adapter.SetPriceChoice("maximum")
        assert(adapter.ClassifyItem("item", 1, 1) == "treasure")
    end)

    Add("TTC classification caches prices and separates missing prices from failures", function()
        Setup()
        local adapter, calls = this.TamrielTradeCentre, 0
        TamrielTradeCentrePrice.GetPriceInfo = function(_, link)
            calls = calls + 1
            if link == "missing" then return nil end
            if link == "bad" then error("lookup failed") end
            return { SuggestedPrice = 2, Avg = 3 }
        end
        assert(adapter.ClassifyItem("known", 1, 1) == "middle:1")
        assert(adapter.ClassifyItem("known", 1, 2) == "middle:1" and calls == 1)
        assert(adapter.ClassifyItem("missing", 1, 1) == "noData")
        assert(adapter.ClassifyItem("missing", 1, 1) == "noData" and calls == 2)
        assert(adapter.ClassifyItem("bad", 1, 1) == nil)
        assert(adapter.ClassifyItem("bad", 1, 1) == nil and calls == 4)
        adapter.ClearCache()
        assert(adapter.ClassifyItem("known", 1, 1) == "middle:1" and calls == 5)
        TamrielTradeCentrePrice.PriceTable = { Data = {} }
        assert(adapter.ClassifyItem("known", 1, 1) == "middle:1" and calls == 6)
        TamrielTradeCentrePrice.PriceTable.Data = {}
        assert(adapter.ClassifyItem("known", 1, 1) == "middle:1" and calls == 7)
        TamrielTradeCentrePrice.GetPriceInfo = function() return { SuggestedPrice = 10 } end
        assert(adapter.ClassifyItem("known", 1, 1) == "treasure")
        TamrielTradeCentrePrice.PriceTable = nil
        local result, reason = adapter.ClassifyItem("known", 1, 1)
        assert(result == nil and reason == "unavailable")
    end)

    Add("TTC bands use inclusive thresholds and assign exact boundaries upward", function()
        Setup()
        local adapter = this.TamrielTradeCentre
        this.accountWide.ttcIntegration.trashMaximum = 0
        this.accountWide.ttcIntegration.treasureMinimum = 1000
        local bands = adapter.BuildTTCBands()
        assert(bands.count == 3 and #bands.boundaries == 2)
        GetSlotStackSize = function() return 1, 1 end
        local current = 0
        TamrielTradeCentrePrice.GetPriceInfo = function() return { SuggestedPrice = current } end
        local function Classify(value)
            current = value
            return adapter.ClassifyItem("item" .. tostring(value), 1, 1)
        end
        assert(Classify(0) == "trash" and Classify(1000) == "treasure")
        assert(Classify(99999) == "treasure" and Classify(100000) == "jackpot")
        assert(Classify(bands.boundaries[1] - 0.1) == "middle:1")
        assert(Classify(bands.boundaries[1]) == "middle:2")
        assert(Classify(bands.boundaries[2]) == "middle:3")
    end)

    Add("TTC lifecycle and threshold crossings update atomically", function()
        Setup()
        local adapter = this.TamrielTradeCentre
        adapter.Enable()
        assert(this.accountWide.ttcIntegration.state == "enabled")
        adapter.Suspend()
        TamrielTradeCentrePrice = nil
        adapter.Suspend()
        assert(not pcall(adapter.Resume))
        TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
        adapter.Resume()
        local settings = this.accountWide.ttcIntegration
        assert(adapter.SetThreshold("trashMaximum", 1000000))
        assert(settings.trashMaximum == 1000000 and settings.treasureMinimum == 1000001)
        assert(adapter.SetThreshold("treasureMinimum", 1))
        assert(settings.trashMaximum == 0 and settings.treasureMinimum == 1)
        assert(adapter.SetThreshold("jackpotMinimum", 2))
        assert(settings.treasureMinimum == 1 and settings.jackpotMinimum == 2)
        assert(adapter.SetThreshold("treasureMinimum", 1500))
        assert(settings.jackpotMinimum == 1501)
        assert(adapter.SetThreshold("jackpotMinimum", 2))
        assert(settings.trashMaximum == 0 and settings.treasureMinimum == 1 and settings.jackpotMinimum == 2)
        assert(not adapter.SetThreshold("trashMaximum", 1.5))
        assert(settings.trashMaximum == 0 and settings.treasureMinimum == 1)
        adapter.SetPriceChoice("suggestedUpper")
        assert(settings.priceChoice == "suggestedUpper")
        assert(not pcall(adapter.SetPriceChoice, "invalid"))
        assert(settings.priceChoice == "suggestedUpper")
        local cleanup
        this.FCOItemSaver = { CleanMatchingGroups = function(match, removeFCO)
            cleanup = match({ itemFilters = { include = { { id = "ttcTrash" } }, exclude = {} } })
                and not match({ itemFilters = { include = { { id = "junk" } }, exclude = {} } })
                and not removeFCO
        end }
        adapter.TurnOff()
        assert(cleanup and settings.state == "off")
    end)

    Add("TTC polling notices dependency loss and recovery", function()
        Setup()
        local adapter, refreshes, poll = this.TamrielTradeCentre, 0, nil
        this.TrackingSnapshot.UpdateConsumers = function() refreshes = refreshes + 1 end
        EVENT_MANAGER = {
            RegisterForUpdate = function(_, _, _, callback) poll = callback end,
            UnregisterForUpdate = function() poll = nil end,
        }
        adapter.Enable()
        assert(poll and refreshes == 1)
        TamrielTradeCentrePrice.PriceTable = nil
        poll()
        assert(refreshes == 2 and not adapter.IsReady())
        TamrielTradeCentrePrice.PriceTable = { Data = {} }
        poll()
        assert(refreshes == 3 and adapter.IsReady())
        adapter.Suspend()
        assert(poll == nil and refreshes == 4)
    end)

    return tests
end
