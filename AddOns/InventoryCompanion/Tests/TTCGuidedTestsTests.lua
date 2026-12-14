local function Copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, entry in pairs(value) do result[key] = Copy(entry) end
    return result
end

local function Fixture()
    local f = { reports = {}, messages = {}, hud = {}, timers = {}, view = false, bank = false,
        showing = true, consent = true, moves = 0, scans = 0 }
    InventoryCompanion = { Name = "InventoryCompanion_Test", Version = "test", SettingsVersion = 17 }
    local addon = InventoryCompanion
    assert(loadstring(GuidedConstantsSource))()
    assert(loadstring(GuidedAdapterSource))()
    assert(loadstring(GuidedFiltersSource))()
    assert(loadstring(GuidedDatabaseSource))()
    addon.accountWide = { ttcIntegration = addon.TamrielTradeCentre.PrepareSettings(nil, "TTC") }
    addon.accountWide.ttcIntegration.state = "enabled"
    addon.Utils = {
        UserMessage = function(chat, hud) f.messages[#f.messages + 1], f.hud[#f.hud + 1] = chat, hud end,
        UserWarning = function(message) error(message) end,
        UserError = function(message) f.error = message end,
    }
    addon.GetAutoCategoryState = function() return { enabled = true, configuredEnabled = true } end
    for _, name in ipairs({ "InvalidateRuleCache", "ResetPriorityWatch", "InvalidateEditorHistory",
        "RefreshTrackedItemsEditor", "RefreshGroupsEditor", "RefreshAutoCategoryEditor", "UpdateEventRegistry" }) do
        addon[name] = function() end
    end
    addon.TrackingSnapshot = { UpdateConsumers = function() end }
    EVENT_MANAGER = { RegisterForUpdate = function() end, UnregisterForUpdate = function() end }
    addon.IsItemTransferWorkBusy = function() return f.busy == true end
    f.profile = { autoCategoryOrder = { contexts = { backpack = { display = { "ic:normal" } } } }, trackedRules = {} }
    addon.GetAutoCategoryProfile = function() return f.profile end
    addon.DiagnosticLog = {
        IsAvailable = function() return true end,
        RecordTestReport = function(lines)
            if f.saveFailure then return nil, "injected save failure" end
            f.reports[#f.reports + 1] = Copy(lines)
            return { sequence = #f.reports }
        end,
    }
    BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK, BAG_VIRTUAL = 1, 2, 3, 4
    INVENTORY_BACKPACK, INVENTORY_BANK, INVENTORY_CRAFT_BAG = 1, 2, 3
    SLASH_COMMANDS = {}
    function d(message) f.chat = message end
    function IsBankOpen() return f.bank end
    function IsGuildBankOpen() return false end
    function HasCraftBagAccess() return true end
    function CanItemBeVirtual() return true end
    function IsItemStolen() return false end
    MOUSE_CONTENT_EMPTY = 0
    function GetCursorContentType() return f.cursorItem and 1 or MOUSE_CONTENT_EMPTY end
    SHARED_INVENTORY = { GenerateSingleSlotData = function() return { isGemmable = f.gemmable } end }
    function IsInGamepadPreferredMode() return f.gamepad == true end
    function GetNumBagFreeSlots() return f.full and 0 or 10 end
    function IsItemPlayerLocked() return false end
    function RequestMoveItem() error("Guided tests must never move inventory") end
    function CallSecureProtected() error("Guided tests must never move inventory") end
    function GetItemLinkName(link) return link end
    SCENE_MANAGER = { Show = function(_, scene) assert(scene == "inventory"); f.showing = true end }
    function EndInteraction() f.bank = false end
    function ReloadUI() f.reloaded = true end
    function zo_callLater(callback) f.timers[#f.timers + 1] = callback end
    function ZO_Dialogs_RegisterCustomDialog(_, dialog) f.dialog = dialog end
    function ZO_Dialogs_ShowDialog()
        if f.consent then f.dialog.buttons[1].callback() end
    end
    INVENTORY_FRAGMENT = { IsShowing = function() return f.showing end }
    addon.GetItemTransferContext = function() return f.bank and { key = "bank" } or nil end
    f.items = {
        { bagId = 1, slotIndex = 0, link = "cheap", count = 1, maxCount = 200 },
        { bagId = 1, slotIndex = 1, link = "middle", count = 100, maxCount = 200 },
        { bagId = 4, slotIndex = 100, link = "craft", count = 2500, maxCount = 200 },
        { bagId = 2, slotIndex = 0, link = "bank", count = 3, maxCount = 200 },
        { bagId = 1, slotIndex = 2, link = "missing", count = 1, maxCount = 1 },
    }
    local function Find(bag, slot)
        for _, item in ipairs(f.items) do
            if item.bagId == bag and item.slotIndex == slot then return item end
        end
    end
    function GetSlotStackSize(bag, slot)
        local item = assert(Find(bag, slot))
        return item.count, item.maxCount
    end
    addon.InventoryScanner = {
        ReadSlot = Find,
        GetBagContents = function(bags)
            f.scans = f.scans + 1
            local result = {}
            for _, bag in ipairs(bags) do
                for _, item in ipairs(f.items) do
                    if item.bagId == bag then result[#result + 1] = Copy(item) end
                end
            end
            return result
        end,
    }
    TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function(_, link)
        if link == "missing" then return nil end
        local unit = link == "cheap" and 1 or 10
        return { SuggestedPrice = unit, Min = unit * 0.8, Max = unit * 1.2, Avg = unit, SaleAvg = unit * 0.9 }
    end }
    addon.TamrielTradeCentre.BuildTTCBands()
    local function Name(band) return band == "noData" and "No Data" or "TTC " .. band end
    addon.AutoCategoryIntegration = {
        GetStatus = function() return f.status or "available", "Synthetic integration status" end,
        OnProfileChanged = function()
            if addon.accountWide.ttcIntegration.state ~= "enabled" then f.view = false end
        end,
        SetTTCViewEnabled = function(enabled) f.view = enabled end,
        IsAvailable = function() return true end,
        IsTTCViewEnabled = function() return f.view end,
        BuildTTCViewGroups = function()
            local result = {}
            for _, band in ipairs({ "trash", "treasure", "jackpot", "noData", "middle:1", "middle:2", "middle:3" }) do
                local suffix = band == "noData" and "no_data" or band:gsub(":", "_")
                result[#result + 1] = { key = "__ic_ttc_view_" .. suffix, rule = { displayName = Name(band) } }
            end
            return result
        end,
    }
    AutoCategory = { Inited = true, Enabled = true, MatchCategoryRules = function(_, bag, slot)
        local item = assert(Find(bag, slot))
        return true, f.wrongCategory and "Wrong" or Name(addon.TamrielTradeCentre.ClassifyItem(item.link, bag, slot)) .. "|cFFFFFF|r"
    end }
    PLAYER_INVENTORY = { inventories = {} }
    for inventoryType = 1, 3 do
        PLAYER_INVENTORY.inventories[inventoryType] = {
            listView = { IsHidden = function() return false end },
        }
    end
    function ZO_ScrollList_GetDataList()
        local result = {}
        for _, item in ipairs(f.items) do
            if item.bagId ~= BAG_BANK or f.bank then
                local data = Copy(item)
                data.itemLink = item.link
                data.AC_categoryName = Name(addon.TamrielTradeCentre.ClassifyItem(item.link, item.bagId, item.slotIndex))
                result[#result + 1] = { data = data }
            end
        end
        return result
    end
    addon.TransferContextItem = function(bag, slot, amount, count, link)
        assert(bag == BAG_VIRTUAL and amount == 1 and count == 2500 and link == "craft")
        f.moves = f.moves + 1
        if f.rejectMove then return end
        f.busy = true
        local remaining = f.moveDelay or 0
        local function Apply()
            if remaining > 0 then
                remaining = remaining - 1
                zo_callLater(Apply)
                return
            end
            assert(Find(bag, slot).count == count)
            Find(bag, slot).count = count - 1
            f.items[#f.items + 1] = { bagId = BAG_BACKPACK, slotIndex = 3, link = link, count = 1, maxCount = 200 }
            f.busy = false
        end
        zo_callLater(Apply)
    end
    addon.StowContextItem = function(slot, amount, count, link)
        assert(slot == 3 and amount == 1 and count == 1 and link == "craft")
        f.moves = f.moves + 1
        f.busy = true
        zo_callLater(function()
            for index, item in ipairs(f.items) do
                if item.bagId == BAG_BACKPACK and item.slotIndex == slot then table.remove(f.items, index); break end
            end
            f.items[3].count = f.items[3].count + 1
            f.busy = false
        end)
    end
    assert(loadstring(TTCGuidedSource))()
    f.guide, f.addon = addon.TTCGuidedTests, addon
    function f.Press() return f.guide.Press() end
    function f.Flush()
        local count = 0
        while #f.timers > 0 do
            count = count + 1
            assert(count < 100, "Unexpected timer loop")
            table.remove(f.timers, 1)()
        end
    end
    function f.ToMove()
        f.Press()
        f.Press()
        f.bank, f.showing = true, false
        f.Press()
        assert(not f.bank and f.showing, "Bank and inventory navigation must be automatic")
        f.Press()
    end
    function f.Report() return table.concat(f.reports[#f.reports], "\n") end
    return f
end

function GetTTCGuidedTests()
    return {
        {
            name = "TTC guided startup reports only actual blockers and stops rather than repeating instructions",
            run = function()
                local cases = {
                    { function(f) f.gamepad = true end, "controller interface" },
                    { function() AutoCategory.Enabled = false end, "own categorization toggle is off" },
                    { function() TamrielTradeCentrePrice.PriceTable = nil end, "price table is not ready" },
                    { function(f)
                        f.status = "pending"
                        f.addon.AutoCategoryIntegration.IsAvailable = function() return false end
                    end, "integration status: pending" },
                }
                for _, case in ipairs(cases) do
                    local f = Fixture()
                    case[1](f)
                    f.Press()
                    assert(f.error and f.error:find("BLOCKED", 1, true))
                    assert(f.error:find(case[2], 1, true), f.error)
                    assert(not f.error:find("enable TTC", 1, true))
                    assert(f.Report():find("PENDING Guided tests did not start", 1, true))
                    assert(f.Report():find("TTC=enabled", 1, true))
                    assert(not f.view and f.moves == 0 and f.addon.accountWide.ttcIntegration.trashMaximum == 50)
                    assert(f.Press() == false, "The next Debug press must run normal diagnostics, not repeat the blocker")
                end
            end,
        },
        {
            name = "TTC guided automation requires confirmation before changing live settings",
            run = function()
                local f = Fixture()
                f.consent = false
                f.Press()
                assert(#f.reports == 0 and not f.view and f.moves == 0)
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50)
                f.dialog.buttons[1].callback()
                assert(not f.error, f.error)
                assert(f.view and f.addon.accountWide.ttcIntegration.trashMaximum == 1)
            end,
        },
        {
            name = "TTC guided cancellation restores the original active mode and preserves unrelated settings",
            run = function()
                local f = Fixture()
                f.view = true
                f.addon.accountWide.ttcIntegration.extra = { keep = true }
                f.Press()
                SLASH_COMMANDS["/icttcguide"]("cancel")
                f.Flush()
                assert(not f.error, f.error)
                assert(f.view and f.reloaded and f.moves == 0)
                assert(f.addon.accountWide.ttcIntegration.extra.keep == true)
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50)
            end,
        },
        {
            name = "TTC guided failures restore changed price settings without concealing the failure",
            run = function()
                local f = Fixture()
                local getValue = f.addon.TamrielTradeCentre.GetSlotValue
                f.addon.TamrielTradeCentre.GetSlotValue = function(...)
                    if f.addon.accountWide.ttcIntegration.priceChoice == "minimum" then return 999, "value" end
                    return getValue(...)
                end
                f.Press()
                f.Flush()
                assert(f.error and f.Report():find("FAIL", 1, true))
                assert(f.addon.accountWide.ttcIntegration.priceChoice == "suggested")
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50 and not f.view)
                assert(f.reloaded, "A safely restored failure report must also be persisted automatically")
            end,
        },
        {
            name = "TTC guided automatic moves stop on timeout without retrying or claiming restoration",
            run = function()
                local f = Fixture()
                f.rejectMove = true
                f.ToMove()
                f.Flush()
                assert(f.error and f.error:find("did not settle", 1, true), f.error)
                assert(f.moves == 1 and not f.reloaded)
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50 and not f.view)
                assert(not f.Report():find("PASS withdraw exact", 1, true))
            end,
        },
        {
            name = "TTC guided moves keep monitoring a busy transfer beyond the old four-second limit",
            run = function()
                local f = Fixture()
                f.moveDelay = 30
                f.ToMove()
                f.Flush()
                assert(not f.error, f.error)
                assert(f.moves == 1 and f.items[3].count == 2499)
                f.Press()
                f.Flush()
                f.Press()
                f.Press()
                f.Flush()
                assert(not f.error, f.error)
                assert(f.moves == 2 and f.items[3].count == 2500 and f.reloaded)
            end,
        },
        {
            name = "TTC guided candidate selection does not rescan inventory per Craft Bag item",
            run = function()
                local f = Fixture()
                for index = 1, 200 do
                    f.items[#f.items + 1] = {
                        bagId = BAG_VIRTUAL, slotIndex = 1000 + index,
                        link = "resource_" .. index, count = 2500, maxCount = 200,
                    }
                end
                f.Press()
                local before = f.scans
                f.Press()
                f.bank, f.showing = true, false
                f.Press()
                f.Press()
                assert(not f.error, f.error)
                assert(f.scans - before <= 6, "Candidate selection must use the existing scan, not 200 extra scans")
                assert(f.moves == 1)
            end,
        },
        {
            name = "TTC guided automation leaves unsafe movement cases pending",
            run = function()
                for _, reason in ipairs({ "full", "gemmable", "cursorItem" }) do
                    local f = Fixture()
                    f[reason] = true
                    f.ToMove()
                    assert(not f.error, f.error)
                    assert(f.moves == 0 and not f.view)
                    assert(f.Report():find("PENDING", 1, true))
                    assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50)
                end
            end,
        },
        {
            name = "TTC guided failures after withdrawal automatically return the known-safe test item",
            run = function()
                local f = Fixture()
                f.ToMove()
                f.Flush()
                f.wrongCategory = true
                f.Press()
                f.Flush()
                assert(f.error and f.Report():find("FAIL", 1, true))
                assert(f.moves == 2 and f.items[3].count == 2500 and f.reloaded)
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50 and not f.view)
            end,
        },
        {
            name = "TTC guided checks automate setup on the first press and restore settings and items",
            run = function()
                local f = Fixture()
                local original = Copy(f.addon.accountWide.ttcIntegration)
                f.Press()
                assert(not f.error, f.error)
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 1)
                assert(f.addon.accountWide.ttcIntegration.treasureMinimum == 1000)
                assert(f.addon.accountWide.ttcIntegration.jackpotMinimum == 2000)
                assert(f.Report():find("Check 7 price choice saleAverage", 1, true))
                assert(f.Report():find("threshold crossings", 1, true))
                assert(f.Report():find("Suspend/Resume exercised automatically", 1, true))
                assert(f.view and f.showing)
                assert(f.messages[#f.messages - 1]:find("Samples: cheap / middle / craft", 1, true))
                f.Press()
                f.Press()
                assert(f.messages[#f.messages]:find("PERSONAL bank", 1, true))
                f.bank, f.showing = true, false
                f.Press()
                assert(not f.bank and f.showing)
                f.Press()
                assert(f.moves == 1)
                f.Press()
                assert(f.moves == 1, "A waiting press must not send a duplicate move")
                f.Flush()
                f.Press()
                f.Flush()
                f.Press()
                f.Press()
                f.Flush()
                assert(not f.error, f.error)
                assert(f.Report():find("PASS withdraw exact", 1, true) and f.Report():find("PASS replace exact", 1, true))
                assert(f.Report():find("PASS withdraw affected inventory row category", 1, true))
                assert(f.Report():find("PASS replace affected inventory row category", 1, true))
                assert(f.Report():find("PENDING End checks:", 1, true) and f.Report():find("RECOVERY", 1, true))
                assert(f.Report():find("Original TTC settings and mode restored automatically.", 1, true))
                assert(f.moves == 2 and f.items[3].count == 2500)
                assert(f.reloaded and not f.view)
                for key, value in pairs(original) do assert(f.addon.accountWide.ttcIntegration[key] == value, key) end
                assert(f.Press() == false, "Finished guides must give the Debug Key back to normal tests")
                assert(#f.messages == #f.hud, "Every instruction must reach chat and HUD")
            end,
        },
        {
            name = "TTC guided checks fail on an independent valuation mismatch and retain recovery",
            run = function()
                local f = Fixture()
                f.addon.TamrielTradeCentre.GetSlotValue = function() return 999, "value" end
                f.Press()
                assert(f.error and f.Report():find("FAIL", 1, true))
                assert(f.Report():find("Independent capped slot valuation", 1, true))
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50 and not f.view)
                assert(f.Press() == false)
            end,
        },
        {
            name = "TTC guided checks do not mistake AutoCategory API agreement for row data agreement",
            run = function()
                local f = Fixture()
                f.Press()
                ZO_ScrollList_GetDataList = function()
                    return { { data = { bagId = 1, slotIndex = 0, itemLink = "cheap", AC_categoryName = "Wrong row" } } }
                end
                f.Press()
                assert(f.error and f.Report():find("Displayed inventory row category", 1, true))
            end,
        },
        {
            name = "TTC guided cancellation restores settings and an in-flight automatic item move",
            run = function()
                local f = Fixture()
                f.ToMove()
                SLASH_COMMANDS["/icttcguide"]("cancel")
                f.Flush()
                assert(not f.error, f.error)
                assert(f.Report():find("Cancelled by author", 1, true))
                assert(f.moves == 2 and f.items[3].count == 2500)
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50 and not f.view)
                assert(f.reloaded)
                assert(f.Press() == false)
            end,
        },
        {
            name = "TTC guided checks leave unavailable real-band calibration pending",
            run = function()
                local f = Fixture()
                AutoCategory.Enabled = false
                f.Press()
                assert(f.Report():find("PENDING Guided tests did not start", 1, true))
                assert(f.Press() == false, "Blocked guides must stop intercepting normal diagnostics")
                AutoCategory.Enabled = true
                f.error = nil
                SLASH_COMMANDS["/icttcguide"]("start")
                f.items = { f.items[1] }
                f.Press()
                assert(not f.error, f.error)
                assert(f.Report():find("PENDING Three real bands", 1, true))
                assert(f.messages[#f.messages]:find("opened automatically", 1, true))
                assert(f.addon.accountWide.ttcIntegration.trashMaximum == 50,
                    "Unavailable calibration must preserve the original thresholds")
            end,
        },
        {
            name = "TTC guided checks stop explicitly when diagnostic reports cannot be saved",
            run = function()
                local f = Fixture()
                f.saveFailure = true
                f.Press()
                assert(f.error and f.error:find("could not be saved", 1, true))
                assert(f.messages[#f.messages]:find("STOP:", 1, true))
                assert(f.Press() == false)
            end,
        },
        {
            name = "TTC guided price choices remain pending without usable preferred-price samples",
            run = function()
                for _, fallback in ipairs({ false, true }) do
                    local f = Fixture()
                    f.items = { f.items[1] }
                    TamrielTradeCentrePrice.GetPriceInfo = function() return fallback and { Avg = 10 } or nil end
                    f.Press()
                    for _, choice in ipairs({ "suggested", "suggestedUpper", "minimum", "maximum", "average", "saleAverage" }) do
                        if choice ~= "average" or not fallback then
                            assert(f.Report():find("PENDING Check 7 price choice " .. choice, 1, true))
                            assert(not f.Report():find("PASS Check 7 price choice " .. choice, 1, true))
                        end
                    end
                    assert(not f.error, f.error)
                    if fallback then assert(f.Report():find("PASS Check 7 Average fallback for suggested", 1, true)) end
                end
            end,
        },
        {
            name = "TTC guided moves leave the affected row pending when only quantities and APIs were checked",
            run = function()
                local f = Fixture()
                f.ToMove()
                f.Flush()
                ZO_ScrollList_GetDataList = function() return {} end
                f.Press()
                assert(not f.error, f.error)
                assert(f.Report():find("PASS withdraw exact source/destination quantities", 1, true))
                assert(f.Report():find("PENDING withdraw affected inventory row category", 1, true))
                assert(not f.Report():find("PASS withdraw affected inventory row category", 1, true))
            end,
        },
        {
            name = "TTC guided moved rows require matching item identity before category evidence",
            run = function()
                for _, stale in ipairs({ false, true }) do
                    local f = Fixture()
                    f.ToMove()
                    f.Flush()
                    local rows = ZO_ScrollList_GetDataList
                    ZO_ScrollList_GetDataList = function(...)
                        local result = rows(...)
                        for _, row in ipairs(result) do
                            if row.data.bagId == 1 and row.data.slotIndex == 3 then
                                row.data.itemLink = stale and "cheap" or nil
                            end
                        end
                        return result
                    end
                    f.Press()
                    if stale then
                        assert(f.error and f.error:find("Inventory row item identity", 1, true), f.error)
                    else
                        assert(not f.error, f.error)
                        assert(f.Report():find("PENDING withdraw affected inventory row category", 1, true))
                    end
                    assert(not f.Report():find("PASS withdraw affected inventory row category", 1, true))
                end
            end,
        },
    }
end
