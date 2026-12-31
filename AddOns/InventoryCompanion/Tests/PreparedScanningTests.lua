local this = InventoryCompanion

function GetPreparedScanningTests()
    return {
        {
            name = "Unfiltered prepared scans do not create item filter facts",
            run = function()
                local previous = this.ItemFilters.NewFacts
                this.ItemFilters.NewFacts = function() error("Unexpected filter fact read") end
                local ok, failure = pcall(function()
                    this.InventoryScanner = {
                        GetBagContents = function() return {
                            { bagId = BAG_BACKPACK, slotIndex = 0, itemId = 101, link = "item", count = 1 },
                        } end,
                    }
                    this.FCOItemSaver = { GetActiveMarkerIds = function() return {}, {} end }
                    this.DiagnosticLog = { Sample = function() end }
                    function GetGameTimeMilliseconds() return 0 end
                    function GetItemLinkName(link) return link end
                    local rules = { group = { compiledPatterns = { "item" }, compiledExcludedPatterns = {} } }
                    local _, index = this.TrackingSnapshot.GetPreparedMasterItemList({}, rules, { BAG_BACKPACK })
                    assert(index.bags[BAG_BACKPACK].slots[0].matchedRules.group)
                end)
                this.ItemFilters.NewFacts = previous
                if not ok then error(failure, 0) end
            end,
        },
        {
            name = "Incremental filter matching refreshes after a metadata-only slot change",
            run = function()
                local junk = false
                local item = { bagId = BAG_BACKPACK, slotIndex = 0, itemId = 101, link = "item", count = 1 }
                this.InventoryScanner = {
                    GetBagContents = function() return { item } end,
                    ReadSlot = function() return item end,
                }
                this.FCOItemSaver = { GetActiveMarkerIds = function() return {}, {} end }
                this.DiagnosticLog = { Sample = function() end }
                function GetGameTimeMilliseconds() return 0 end
                function GetItemLinkName(link) return link end
                IsItemJunk = function() return junk end
                local rules = { junk = {
                    compiledPatterns = {}, compiledExcludedPatterns = {},
                    itemFilters = { include = { { id = "junk" } }, exclude = {} },
                } }
                local _, before = this.TrackingSnapshot.GetPreparedMasterItemList({}, rules, { BAG_BACKPACK })
                assert(not before.bags[BAG_BACKPACK].slots[0].matchedRules.junk)
                junk = true
                local updated = this.EvaluateTrackerSlot(BAG_BACKPACK, 0, rules)
                local _, after = this.TrackingSnapshot.GetPreparedMasterItemList({}, rules, { BAG_BACKPACK })
                assert(updated.matchedRules.junk and after.bags[BAG_BACKPACK].slots[0].matchedRules.junk)
                assert(updated.itemData.count == 1, "The quantity must not change")
            end,
        },
        {
            name = "TTC quantity changes refresh prepared and incremental slot matches",
            run = function()
                local previous = {
                    scanner = this.InventoryScanner, fco = this.FCOItemSaver, diagnostic = this.DiagnosticLog,
                    account = this.accountWide, api = TamrielTradeCentrePrice,
                    stack = GetSlotStackSize, name = GetItemLinkName, clock = GetGameTimeMilliseconds,
                }
                local ok, failure = pcall(function()
                    local items = {
                        { bagId = BAG_BACKPACK, slotIndex = 0, itemId = 101, link = "same", count = 1 },
                        { bagId = BAG_BACKPACK, slotIndex = 1, itemId = 101, link = "same", count = 2500 },
                    }
                    local calls = 0
                    this.accountWide = { ttcIntegration = this.TamrielTradeCentre.PrepareSettings(nil, "TTC") }
                    this.TamrielTradeCentre.BuildTTCBands()
                    TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function()
                        calls = calls + 1
                        return { SuggestedPrice = 50 }
                    end }
                    GetSlotStackSize = function(_, slot) return items[slot + 1].count, 200 end
                    GetItemLinkName = function(link) return link end
                    GetGameTimeMilliseconds = function() return 0 end
                    this.InventoryScanner = {
                        GetBagContents = function() return items end,
                        ReadSlot = function(_, slot) return items[slot + 1] end,
                    }
                    this.FCOItemSaver = { GetActiveMarkerIds = function() return {}, {} end }
                    this.DiagnosticLog = { Sample = function() end }
                    local rules = {
                        valuable = { compiledPatterns = {}, compiledExcludedPatterns = {},
                            itemFilters = { include = { { id = "ttcTreasure" } }, exclude = {} } },
                        jackpot = { compiledPatterns = {}, compiledExcludedPatterns = {},
                            itemFilters = { include = { { id = "ttcJackpot" } }, exclude = {} } },
                    }
                    local _, index = this.TrackingSnapshot.GetPreparedMasterItemList({}, rules, { BAG_BACKPACK })
                    assert(not index.bags[BAG_BACKPACK].slots[0].matchedRules.valuable)
                    assert(index.bags[BAG_BACKPACK].slots[1].matchedRules.valuable)
                    assert(not index.bags[BAG_BACKPACK].slots[1].matchedRules.jackpot)
                    assert(index.bags[BAG_BACKPACK].slots[1].itemData.count == 2500,
                        "Valuation must not cap the tracked item count")
                    items[1].count = 20
                    local updated = this.EvaluateTrackerSlot(BAG_BACKPACK, 0, rules)
                    assert(updated.matchedRules.valuable and calls == 1)
                end)
                this.InventoryScanner, this.FCOItemSaver, this.DiagnosticLog = previous.scanner, previous.fco, previous.diagnostic
                this.accountWide, TamrielTradeCentrePrice = previous.account, previous.api
                GetSlotStackSize, GetItemLinkName, GetGameTimeMilliseconds = previous.stack, previous.name, previous.clock
                this.TamrielTradeCentre.ClearCache()
                if not ok then error(failure, 0) end
            end,
        },
        {
            name = "Prepared and incremental scans share filter facts across matching groups",
            run = function()
                local items = {
                    { bagId = BAG_BACKPACK, slotIndex = 0, itemId = 101, link = "first", count = 1 },
                    { bagId = BAG_BACKPACK, slotIndex = 1, itemId = 102, link = "second", count = 1 },
                }
                local creatorReads = 0
                this.InventoryScanner = {
                    GetBagContents = function() return items end,
                    ReadSlot = function(_, slotIndex) return items[slotIndex + 1] end,
                }
                this.FCOItemSaver = { GetActiveMarkerIds = function() return {}, {} end }
                this.DiagnosticLog = { Sample = function() end }
                function GetGameTimeMilliseconds() return 0 end
                function GetItemLinkName(link) return link end
                function GetUnitName() return "Crafter" end
                function GetItemCreatorName(_, slot)
                    creatorReads = creatorReads + 1
                    return slot == 0 and "Crafter" or "Other"
                end
                local filters = { include = { { id = "craftedByMe" } }, exclude = {} }
                local rules = {
                    first = { compiledPatterns = {}, compiledExcludedPatterns = {}, itemFilters = filters },
                    second = { compiledPatterns = {}, compiledExcludedPatterns = {}, itemFilters = filters },
                }
                local _, index = this.TrackingSnapshot.GetPreparedMasterItemList({}, rules, { BAG_BACKPACK })
                assert(creatorReads == 2, "Prepared scan reads creator once per slot, not once per group")
                for slot = 0, 1 do
                    local record = index.bags[BAG_BACKPACK].slots[slot]
                    local expected = slot == 0
                    assert((record.matchedRules.first == true) == expected
                        and (record.matchedRules.second == true) == expected)
                    creatorReads = 0
                    local incremental = this.EvaluateTrackerSlot(BAG_BACKPACK, slot, rules)
                    assert(creatorReads == 1, "Incremental scan shares creator facts across groups")
                    assert((incremental.matchedRules.first == true) == expected
                        and (incremental.matchedRules.second == true) == expected)
                    assert(this.ItemMatchesRuntimeRule(items[slot + 1].link, rules.first, BAG_BACKPACK, slot) == expected)
                end
            end,
        },
        {
            name = "Prepared and single-slot scans share mixed positive and negative marker matching",
            run = function()
                local items = {
                    { bagId = BAG_BACKPACK, slotIndex = 0, itemId = 101, link = "ordinary writ", count = 1 },
                    { bagId = BAG_BACKPACK, slotIndex = 1, itemId = 102, link = "ordinary helm", count = 1 },
                    { bagId = BAG_BACKPACK, slotIndex = 2, itemId = 103, link = "master writ", count = 1 },
                    { bagId = BAG_BACKPACK, slotIndex = 3, itemId = 104, link = "ordinary writ", count = 1 },
                    { bagId = BAG_BACKPACK, slotIndex = 4, itemId = 105, link = "ordinary helm", count = 1 },
                    { bagId = BAG_VIRTUAL, slotIndex = 0, itemId = 106, link = "ordinary writ", count = 1 },
                }
                local answers = {
                    [0] = { [5] = false, [9] = false, [11] = false, [17] = false },
                    [1] = { [5] = false, [9] = false, [11] = false, [17] = true },
                    [2] = { [5] = false, [9] = true, [11] = false, [17] = false },
                    [3] = { [5] = true, [9] = false, [11] = false, [17] = false },
                    [4] = { [5] = false, [9] = false, [11] = false, [17] = false },
                }
                local reads = 0
                this.InventoryScanner = {
                    GetBagContents = function(bagIds)
                        local found = {}
                        for _, item in ipairs(items) do
                            if item.bagId == bagIds[1] then found[#found + 1] = item end
                        end
                        return found
                    end,
                    ReadSlot = function(bagId, slotIndex)
                        for _, item in ipairs(items) do
                            if item.bagId == bagId and item.slotIndex == slotIndex then return item end
                        end
                    end,
                }
                this.FCOItemSaver = {
                    GetActiveMarkerIds = function() return { 5, 9, 11, 17 }, {} end,
                    ReadMarkers = function(markerIds, bagId, slotIndex)
                        assert(bagId == BAG_BACKPACK)
                        reads = reads + 1
                        local result, any = {}, false
                        for _, id in ipairs(markerIds) do
                            result[id] = answers[slotIndex][id]
                            any = any or result[id]
                        end
                        return any, result
                    end,
                }
                this.DiagnosticLog = { Sample = function() end }
                function GetGameTimeMilliseconds() return 0 end
                function GetItemLinkName(link) return link end
                local rules = {
                    mixed = {
                        compiledPatterns = LibTimsUtilities.Text.PrepareWildcards({ "writ" }),
                        compiledExcludedPatterns = LibTimsUtilities.Text.PrepareWildcards({ "master" }),
                        markerConditions = { include = { 17, 9 }, exclude = { 5, 11 } },
                    },
                    shared = {
                        compiledPatterns = {}, compiledExcludedPatterns = {},
                        markerConditions = { include = { 17 }, exclude = {} },
                    },
                }
                local _, index = this.TrackingSnapshot.GetPreparedMasterItemList(
                    {}, rules, { BAG_BACKPACK, BAG_VIRTUAL })
                assert(reads == 5, "Prepared scanning must batch marker reads once per supported slot")
                local expectedMixed = { true, true, false, false, false }
                for slot = 0, 4 do
                    local record = index.bags[BAG_BACKPACK].slots[slot]
                    assert((record.matchedRules.mixed == true) == expectedMixed[slot + 1])
                    assert((record.matchedRules.shared == true) == (slot == 1))
                    local incremental = this.EvaluateTrackerSlot(BAG_BACKPACK, slot, rules)
                    assert((incremental.matchedRules.mixed == true) == expectedMixed[slot + 1])
                    assert((incremental.matchedRules.shared == true) == (slot == 1))
                    assert(this.ItemMatchesRuntimeRule(items[slot + 1].link, rules.mixed, BAG_BACKPACK, slot)
                        == expectedMixed[slot + 1])
                end
                assert(index.bags[BAG_VIRTUAL].slots[0].matchedRules.mixed,
                    "Name matches must still work in unsupported marker bags, including with marker exclusions")
                assert(not index.bags[BAG_VIRTUAL].slots[0].matchedRules.shared)
                assert(this.EvaluateTrackerSlot(BAG_VIRTUAL, 0, rules).matchedRules.mixed
                    and this.ItemMatchesRuntimeRule("ordinary writ", rules.mixed, BAG_VIRTUAL, 0),
                    "Prepared, incremental and direct matching must preserve unsupported-bag name coverage")
            end,
        },
        {
            name = "Prepared scan keeps empty marker keys for Craft Bag while checking backpack answers",
            run = function()
                local markerReads = 0
                this.InventoryScanner = {
                    GetBagContents = function(bagIds)
                        if bagIds[1] == BAG_BACKPACK then
                            return { {
                                bagId = BAG_BACKPACK, slotIndex = 0, itemId = 101,
                                link = "Marked item", count = 2,
                            } }
                        end
                        assert(bagIds[1] == BAG_VIRTUAL)
                        return { {
                            bagId = BAG_VIRTUAL, slotIndex = 7, itemId = 202,
                            link = "Craft Bag item", count = 3,
                        } }
                    end,
                }
                this.FCOItemSaver = {
                    GetActiveMarkerIds = function()
                        return { 5 }, { [5] = "__ic_fco_deconstruct" }
                    end,
                    ReadMarkers = function(markerIds, bagId, slotIndex)
                        markerReads = markerReads + 1
                        assert(bagId == BAG_BACKPACK and slotIndex == 0 and markerIds[1] == 5)
                        return true, { [5] = true }
                    end,
                }
                this.DiagnosticLog = { Sample = function() end }
                function GetGameTimeMilliseconds() return 0 end
                function GetItemLinkName(link) return link end
                local rule = {
                    compiledPatterns = {}, compiledExcludedPatterns = {},
                    markerId = 5, markerKey = "__ic_fco_deconstruct",
                    slotMatcher = function() return true end,
                }
                local snapshot, slotIndex = this.TrackingSnapshot.GetPreparedMasterItemList(
                    {}, { __ic_fco_deconstruct = rule }, { BAG_BACKPACK, BAG_VIRTUAL })
                assert(markerReads == 1, "Only the supported backpack slot may call the marker API")
                assert(slotIndex.bags[BAG_BACKPACK].slots[0].markerKey == "5",
                    "Supported slots must retain the validated marker answer")
                assert(slotIndex.bags[BAG_VIRTUAL].slots[7].markerKey == "",
                    "Unsupported Craft Bag slots must have an empty marker key")
                assert(snapshot.items[101].bagCount == 2
                    and slotIndex.bags[BAG_VIRTUAL].slots[7].itemData.count == 3)
                this.FCOItemSaver.ReadMarkers = function() return false, {} end
                local ok, failure = pcall(this.TrackingSnapshot.GetPreparedMasterItemList,
                    {}, { __ic_fco_deconstruct = rule }, { BAG_BACKPACK, BAG_VIRTUAL })
                assert(not ok and tostring(failure):find("FCO marker answer must be boolean", 1, true),
                    "Missing answers for supported occupied slots must still fail")
            end,
        },
    }
end
