local function CreateGroupTransferEnvironment()
    BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK = 1, 2, 3
    BAG_HOUSE_BANK_ONE, BAG_HOUSE_BANK_TWO, BAG_HOUSE_BANK_THREE = 4, 5, 6
    BAG_HOUSE_BANK_FOUR, BAG_HOUSE_BANK_FIVE, BAG_HOUSE_BANK_SIX = 7, 8, 9
    BAG_HOUSE_BANK_SEVEN, BAG_HOUSE_BANK_EIGHT, BAG_HOUSE_BANK_NINE, BAG_HOUSE_BANK_TEN = 10, 11, 12, 13
    BAG_GUILDBANK, BAG_VIRTUAL, BAG_FURNITURE_VAULT = 14, 15, 16
    MOUSE_CONTENT_EMPTY, MOUSE_CONTENT_INVENTORY_ITEM = 0, 1
    local env = {
        bags = {}, callbacks = {}, messages = {}, warnings = {}, calls = {},
        bankOpen = true, guildOpen = false, bank = BAG_BANK,
        cursor = MOUSE_CONTENT_EMPTY, placement = "full", refreshes = 0, capacityClears = 0,
        scans = 0, scanCursors = {}, delays = {}, diagnosticEvents = {}, time = 1000,
    }
    for bag = 1, 16 do env.bags[bag] = {} end
    env.profile = { trackedRules = { group = {} } }
    env.rule = { transferEnabled = true, patterns = { "test" }, display = { isHidden = true } }
    env.profileNow = env.profile
    function env.put(bag, slot, count, link, unique)
        env.bags[bag][slot] = {
            bagId = bag, slotIndex = slot, itemId = 100, link = link or "variant-a",
            count = count, unique = unique or tostring(bag) .. ":" .. tostring(slot),
        }
    end
    function env.step()
        assert(#env.callbacks > 0, "Expected scheduled callback")
        local nextIndex = 1
        for index = 2, #env.callbacks do
            if env.callbacks[index].due < env.callbacks[nextIndex].due then nextIndex = index end
        end
        local scheduled = table.remove(env.callbacks, nextIndex)
        env.time = math.max(env.time, scheduled.due)
        scheduled.callback()
    end
    function env.drain()
        local iterations = 0
        while #env.callbacks > 0 do
            iterations = iterations + 1
            assert(iterations < 300, "Unexpected callback loop")
            env.step()
        end
    end
    local function item(bag, slot) return env.bags[bag][slot] end
    InventoryCompanion = {
        accountWide = { bankItemDelay = 20, houseBankNames = {}, autoMergeChests = false },
        preLoadedRulesets = {},
        DiagnosticLog = {
            IsEnabled = function() return env.diagnosticEnabled == true end,
            Event = function(kind, message, details)
                env.diagnosticEvents[#env.diagnosticEvents + 1] = {
                    kind = kind, message = message, details = details, time = env.time,
                }
            end,
        },
        GetSettingsProfile = function() return env.profileNow end,
        GetRuntimeRules = function() return env.rules or { group = env.rule } end,
        ItemMatchesRuntimeRule = function(link, rule, bag, slot)
            assert(rule == env.rule and bag and slot ~= nil, "Matcher needs runtime rule and slot")
            return link ~= "nonmatch"
        end,
        InventoryScanner = {
            GetBagContents = function(bags)
                env.scans = env.scans + 1
                env.scanCursors[#env.scanCursors + 1] = env.cursor
                local result = {}
                for _, bag in ipairs(bags) do
                    for slot = 0, 199 do
                        local entry = item(bag, slot)
                        if entry then result[#result + 1] = entry end
                    end
                end
                return result
            end,
        },
        RefreshItemTransfersPanel = function() env.refreshes = env.refreshes + 1 end,
        RefreshItemTransferStatus = function()
            local progress = env.addon.GetSharedItemTransferProgress()
            if progress then env.progress = progress end
        end,
        ShowAutomaticItemTransfers = function()
            env.autoOpens = (env.autoOpens or 0) + 1
            return env.allowAutoOpen ~= false
        end,
        ClearPendingCapacityNotifications = function()
            assert(env.addon.IsItemTransferNotificationSuppressed(), "Quiet before clearing pending notices")
            env.capacityClears = env.capacityClears + 1
        end,
    }
    LibTimsUtilities.Messages.UserMessage = function(_, message) env.messages[#env.messages + 1] = message end
    LibTimsUtilities.Messages.UserWarning = function(_, message) env.warnings[#env.warnings + 1] = message end
    LibTimsUtilities.Messages.UserError = function(_, message) error(message) end
    IsBankOpen = function() return env.bankOpen end
    GetGameTimeMilliseconds = function() return env.time end
    IsGuildBankOpen = function() return env.guildOpen end
    GetBankingBag = function() return env.bank end
    IsHouseBankBag = function(bag) return bag >= 4 and bag <= 13 end
    IsItemStolen = function(bag, slot) return item(bag, slot).stolen == true end
    GetItemId = function(bag, slot) local entry = item(bag, slot); return entry and entry.itemId end
    GetItemLink = function(bag, slot) local entry = item(bag, slot); return entry and entry.link or "" end
    GetItemInfo = function(bag, slot) local entry = item(bag, slot); return nil, entry and entry.count or 0 end
    GetItemUniqueId = function(bag, slot) return item(bag, slot).unique end
    Id64ToString = function(id) return id end
    GetCursorContentType = function() return env.cursor end
    GetCursorBagId = function() return env.cursorBag end
    GetCursorSlotIndex = function() return env.cursorSlot end
    ClearCursor = function()
        env.cleared = (env.cleared or 0) + 1
        if env.clearFails then return false end
        env.cursor = MOUSE_CONTENT_EMPTY
        return true
    end
    zo_callLater = function(callback, delay)
        env.callbacks[#env.callbacks + 1] = { callback = callback, due = env.time + delay }
        env.delays[#env.delays + 1] = delay
        assert(delay >= 0)
    end
    CallSecureProtected = function(name, ...)
        local args = { ... }
        env.calls[#env.calls + 1] = { name, ... }
        if name == "PickupInventoryItem" then
            if env.pickup == "reject" then return false end
            env.cursor = MOUSE_CONTENT_INVENTORY_ITEM
            env.cursorBag, env.cursorSlot = args[1], args[2]
            env.cursorAmount = args[3]
            if env.pickup == "other" then env.cursorSlot = 9 end
            if env.onPickup then env.onPickup() end
            return true
        end
        if name == "PlaceInTransfer" then
            if env.placement == "reject-empty" then
                env.cursor = MOUSE_CONTENT_EMPTY
                return false, "simulated placement failure"
            end
            if env.placement == "reject" then return false end
            if env.placement == "other" then env.cursorSlot = 9; return true end
            local source = item(env.cursorBag, env.cursorSlot)
            local quantity = env.placement == "partial" and math.min(2, env.cursorAmount) or env.cursorAmount
            if env.placement ~= "unknown" then
                local target = args[1]
                local targetSlot = 0
                while item(target, targetSlot) do targetSlot = targetSlot + 1 end
                env.put(target, targetSlot, quantity,
                    env.placement == "wrongVariant" and "variant-b" or source.link, "destination")
                source.count = source.count - quantity
                if source.count == 0 then env.bags[env.cursorBag][env.cursorSlot] = nil end
            end
            env.cursor = MOUSE_CONTENT_EMPTY
            if env.onPlace then env.onPlace() end
            return true
        end
        error("Unexpected protected call " .. name)
    end
    AddChanges(InventoryCompanion)
    assert(loadstring(BankTransfersSource, "Banking\\BankTransfers.lua"))()
    env.addon = InventoryCompanion
    env.context = function() return env.addon.GetItemTransferContext() end
    env.queue = function(direction)
        return env.addon.QueueGroupItemTransfers(env.profile, "group", direction or "deposit", env.context())
    end
    return env
end

-- Starts each kind of storage transfer in an open house chest, and leaves it running.
local function CreateOverlapEnvironment()
    local e = CreateGroupTransferEnvironment()
    e.bank, e.addon.Name = BAG_HOUSE_BANK_ONE, "TransferTests"
    e.addon.accountWide.autoMergeChests = true
    e.addon.accountWide.guildBankPartialWithdrawEnabled = true
    for bag, count in pairs({ [BAG_BACKPACK] = 3, [BAG_HOUSE_BANK_ONE] = 4, [BAG_VIRTUAL] = 5, [BAG_GUILDBANK] = 6 }) do
        e.put(bag, 0, count)
        e.bags[bag][0].maxCount = 10
    end
    GetCollectibleForHouseBankBag = function() return 0 end
    GetItemLinkName = function(link) return link end
    d = function() end
    GetBagSize = function() return 200 end
    GetSlotStackSize = function(bag, slot) return e.bags[bag][slot].count, 10 end
    FindFirstEmptySlotInBag = function(bag)
        local slot = 0
        while e.bags[bag][slot] do slot = slot + 1 end
        return slot
    end
    GetNumBagFreeSlots = function() return 100 end
    DoesBagHaveSpaceFor = function() return true end
    GetSelectedGuildBankId = function() return 1 end
    DoesPlayerHaveGuildPermission = function() return true end
    DoesGuildHavePrivilege = function() return true end
    IsProtectedFunction = function() return true end
    HasCraftBagAccess = function() return true end
    CanItemBeVirtual = function() return true end
    SHARED_INVENTORY = { GenerateSingleSlotData = function() return {} end }
    EVENT_MANAGER = { RegisterForEvent = function() end, AddFilterForEvent = function() end, UnregisterForEvent = function() end }
    SOUNDS = {}
    PlaySound = function() end
    local callProtected = CallSecureProtected
    CallSecureProtected = function(name, ...)
        if name == "PickupInventoryItem" or name == "PlaceInTransfer" then return callProtected(name, ...) end
        e.calls[#e.calls + 1] = { name, ... }
        if name == "PlaceInInventory" then e.cursor = MOUSE_CONTENT_EMPTY end
        return true
    end
    e.start = {
        group = function() e.queue() end,
        chest = function() e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE) end,
        menuMove = function() e.addon.TransferContextItem(BAG_BACKPACK, 0, 3, 3, "variant-a") end,
        craftBagWithdrawal = function() e.addon.TransferContextItem(BAG_VIRTUAL, 0, 2, 5, "variant-a") end,
        stow = function() e.addon.StowContextItem(0, 1, 3, "variant-a") end,
        guildDeposit = function() e.addon.DepositGuildBankPartial(0, 1, 3) end,
        guildWithdrawal = function() e.addon.WithdrawGuildBankPartial(0, 1, 6) end,
    }
    return e
end

function GetGroupTransferTests()
    return {
        {
            name = "Group transfers and chest merging tell Quick Transfers about each step, and pass what was just read",
            run = function()
                local function Record(e)
                    local told = {}
                    e.addon.RefreshItemTransfersPanel = function(contents)
                        told[#told + 1] = contents == nil and "redraw" or type(contents) == "table" and "redraw with contents"
                            or error("Wrong contents")
                    end
                    e.addon.RefreshItemTransferStatus = function() told[#told + 1] = "progress" end
                    return told
                end
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 5)
                e.put(BAG_BACKPACK, 1, 2)
                local told = Record(e)
                assert(e.queue())
                e.drain()
                local actual = table.concat(told, ", ")
                assert(actual == "redraw, redraw, redraw, redraw with contents", actual)
                e = CreateOverlapEnvironment()
                told = Record(e)
                e.start.chest()
                e.drain()
                actual = table.concat(told, ", ")
                assert(actual == "redraw, progress, redraw with contents", actual)
            end,
        },
        {
            name = "Chest merging that is cancelled or loses its chest doesn't tell Quick Transfers at its end",
            run = function()
                for how, expected in pairs({ cancel = "redraw, progress", close = "redraw, progress", pickup = "redraw" }) do
                    local e = CreateOverlapEnvironment()
                    e.put(BAG_BACKPACK, 1, 2)
                    e.bags[BAG_BACKPACK][1].maxCount = 10
                    e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 20
                    local told = {}
                    e.addon.RefreshItemTransfersPanel = function() told[#told + 1] = "redraw" end
                    e.addon.RefreshItemTransferStatus = function() told[#told + 1] = "progress" end
                    if how == "pickup" then e.onPickup = e.addon.CancelSharedTransferWork end
                    e.start.chest()
                    if how == "cancel" then e.addon.CancelSharedTransferWork()
                    elseif how == "close" then e.bankOpen = false end
                    e.drain()
                    assert(e.addon.GetLastItemTransferResult().notAttemptedCount > 0, how .. " must stop it halfway")
                    local actual = table.concat(told, ", ")
                    assert(actual == expected, how .. ": " .. actual)
                end
            end,
        },
        {
            name = "Group transfers have left a move before they tell Quick Transfers about it",
            run = function()
                for _, rejected in ipairs({ false, true }) do
                    local e = CreateGroupTransferEnvironment()
                    e.put(BAG_BACKPACK, 0, 5)
                    e.put(BAG_BACKPACK, 1, 2)
                    if rejected then e.pickup = "reject" end
                    local stopped
                    e.addon.RefreshItemTransfersPanel = function()
                        if stopped ~= nil or #e.calls == 0 then return end
                        stopped = false
                        -- During a move a cancelled transfer waits for the cursor. After it, it ends at once.
                        e.addon.CancelGroupItemTransfers("cancelled")
                        stopped = not e.addon.IsGroupItemTransferRunning()
                    end
                    e.queue()
                    e.drain()
                    assert(stopped == true, "The transfer must end as soon as it is cancelled")
                end
            end,
        },
        {
            name = "Group transfer results persist with direction and clear when another run starts",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 5)
                assert(e.queue())
                assert(e.addon.GetLastItemTransferResult() == nil)
                e.drain()
                local result = e.addon.GetLastItemTransferResult()
                assert(result.direction == "deposit" and result.transferredCount == 5)
                assert(result.failedCount == 0 and result.unconfirmedCount == 0 and result.notAttemptedCount == 0)
                assert(e.addon.GetLastItemTransferResult() == result)
                assert(e.queue("withdraw"))
                assert(e.addon.GetLastItemTransferResult() == nil)
                e.drain()
                result = e.addon.GetLastItemTransferResult()
                assert(result.direction == "withdraw" and result.transferredCount == 5)
            end,
        },
        {
            name = "Group candidates count quantities and ignore visibility",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 10)
                e.put(BAG_BACKPACK, 1, 5)
                e.put(BAG_BACKPACK, 2, 7, "nonmatch")
                e.put(BAG_BACKPACK, 3, 9); e.bags[BAG_BACKPACK][3].stolen = true
                local list, count = e.addon.CollectGroupTransferCandidates(e.profile, "group", "deposit", e.context())
                assert(#list == 2 and count == 15 and list[1].uniqueId == "1:0")
                e.rule.transferEnabled = false
                list, count = e.addon.CollectGroupTransferCandidates(e.profile, "group", "deposit", e.context())
                assert(#list == 0 and count == 0)
                assert(not e.queue() and e.capacityClears == 0)
                assert(not e.addon.IsItemTransferNotificationSuppressed())
            end,
        },
        {
            name = "Group transfers use the configured delay and scan only at the end",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 10); e.put(BAG_BACKPACK, 1, 5)
                assert(e.queue())
                assert(e.addon.IsItemTransferNotificationSuppressed() and e.capacityClears == 1)
                local progress = e.addon.GetGroupItemTransferProgress()
                assert(progress.totalCount == 15 and progress.attemptedCount == 10 and progress.profile == e.profile)
                assert(e.scans == 1 and #e.warnings == 0)
                e.step()
                assert(e.scans == 1 and e.addon.GetGroupItemTransferProgress().attemptedCount == 15)
                e.drain()
                assert(e.scans == 2 and e.delays[1] == 20 and e.delays[2] == 20)
                assert(not e.addon.IsGroupItemTransferRunning())
                assert(e.addon.GetGroupItemTransferProgress() == nil)
                assert(#e.messages == 0 and not e.addon.IsItemTransferNotificationSuppressed())
                assert(e.bags[BAG_BANK][0].count == 10 and e.bags[BAG_BANK][1].count == 5)
                assert(next(e.bags[BAG_BACKPACK]) == nil)
                assert(#e.warnings == 0 and e.refreshes > 0)
            end,
        },
        {
            name = "Group final scan waits for delayed inventory updates to settle",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.placement = "unknown"
                e.put(BAG_BACKPACK, 0, 5)
                assert(e.queue() and e.scans == 1)
                e.step()
                assert(e.time == 1020 and e.scans == 1 and e.addon.IsGroupItemTransferRunning())
                e.time = 1300
                e.bags[BAG_BACKPACK][0] = nil
                e.put(BAG_BANK, 0, 5)
                e.addon.NoteItemTransferInventoryUpdate(BAG_BACKPACK)
                e.time = 1400
                e.addon.NoteItemTransferInventoryUpdate(BAG_GUILDBANK)
                e.step()
                assert(e.time == 1500 and e.scans == 1 and #e.warnings == 0)
                e.step()
                assert(e.time == 1550 and e.scans == 2 and #e.warnings == 0)
                assert(not e.addon.IsGroupItemTransferRunning())
            end,
        },
        {
            name = "Group unsettled inventory times out as unconfirmed rather than failed",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.placement = "unknown"
                e.put(BAG_BACKPACK, 0, 5)
                e.queue(); e.step()
                e.time = 2900
                e.addon.NoteItemTransferInventoryUpdate(BAG_BACKPACK)
                e.step()
                assert(e.scans == 1 and e.addon.IsGroupItemTransferRunning())
                e.step()
                local result = e.addon.GetLastItemTransferResult()
                assert(e.time == 3000 and e.scans == 2 and #e.warnings == 1)
                assert(result.failedCount == 0 and result.unconfirmedCount == 5)
            end,
        },
        {
            name = "Group settlement limit includes the configured final delay",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.addon.accountWide.bankItemDelay = 2000
                e.placement = "unknown"
                e.put(BAG_BACKPACK, 0, 5)
                e.queue()
                e.time = 2900
                e.addon.NoteItemTransferInventoryUpdate(BAG_BACKPACK)
                e.step()
                local result = e.addon.GetLastItemTransferResult()
                assert(e.time == 3000 and e.scans == 2 and #e.warnings == 1)
                assert(result.failedCount == 0 and result.unconfirmedCount == 5)
            end,
        },
        {
            name = "Group invalidation leaves unsettled submissions unconfirmed",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.placement = "unknown"
                e.put(BAG_BACKPACK, 0, 5)
                e.queue(); e.step()
                e.time = 1300
                e.addon.NoteItemTransferInventoryUpdate(BAG_BACKPACK)
                e.rule.transferEnabled = false
                e.step()
                local result = e.addon.GetLastItemTransferResult()
                assert(result.failedCount == 0 and result.unconfirmedCount == 5)
                assert(e.scans == 2 and not e.addon.IsGroupItemTransferRunning())
            end,
        },
        {
            name = "Group cancellation does not call unsettled submissions failures",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.placement = "unknown"
                e.put(BAG_BACKPACK, 0, 5)
                e.queue()
                e.addon.CancelGroupItemTransfers("cancelled")
                local result = e.addon.GetLastItemTransferResult()
                assert(result.failedCount == 0 and result.unconfirmedCount == 5)
                assert(e.scans == 2 and not e.addon.IsGroupItemTransferRunning())
                e.drain()
                assert(e.scans == 2)
            end,
        },
        {
            name = "Group rejects clear owned cursor and issue one summary",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 5); e.put(BAG_BACKPACK, 1, 4)
                e.placement = "reject"
                e.queue(); e.drain()
                assert(e.cleared == 2 and #e.messages == 0 and #e.warnings == 1)
                assert(e.warnings[1]:find("9 failed", 1, true))
                assert(e.addon.GetLastItemTransferResult().failedCount == 9)
                assert(not e.addon.IsItemTransferNotificationSuppressed())
            end,
        },
        {
            name = "Group stops when placement fails after the cursor becomes empty",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 5); e.put(BAG_BACKPACK, 1, 4)
                e.placement = "reject-empty"
                e.queue(); e.drain()
                assert(#e.calls == 2 and #e.warnings == 1)
                assert(e.warnings[1]:find("PlaceInTransfer failed: simulated placement failure", 1, true))
                local result = e.addon.GetLastItemTransferResult()
                assert(result.transferredCount == 0 and result.failedCount == 0)
                assert(result.unconfirmedCount == 5 and result.notAttemptedCount == 4)
                assert(e.bags[BAG_BACKPACK][0].count == 5 and e.bags[BAG_BACKPACK][1].count == 4)
                assert(not e.addon.IsItemTransferNotificationSuppressed())
            end,
        },
        {
            name = "Group partial and unchanged moves are reported after all attempts",
            run = function()
                for _, mode in ipairs({ "partial", "unknown" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.put(BAG_BACKPACK, 0, 5); e.put(BAG_BACKPACK, 1, 4)
                    e.placement = mode
                    e.queue()
                    assert(#e.warnings == 0 and e.scans == 1)
                    e.step()
                    assert(#e.warnings == 0 and e.scans == 1)
                    e.drain()
                    assert(#e.calls == 4 and #e.warnings == 1 and e.scans == 2)
                    assert(#e.messages == 0 and not e.addon.IsItemTransferNotificationSuppressed())
                    local result = e.addon.GetLastItemTransferResult()
                    assert(result.failedCount == (mode == "partial" and 5 or 9))
                    assert(result.transferredCount == (mode == "partial" and 4 or 0))
                end
            end,
        },
        {
            name = "Group transfer diagnostics observe a reported failure without extra bag scans",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.diagnosticEnabled = true
                e.placement = "unknown"
                e.put(BAG_BACKPACK, 0, 5)
                assert(e.queue() and e.scans == 1)
                e.bags[BAG_BACKPACK][4] = e.bags[BAG_BACKPACK][0]
                e.bags[BAG_BACKPACK][4].slotIndex = 4
                e.bags[BAG_BACKPACK][0] = nil
                e.time = 1020
                e.step()
                assert(e.scans == 1)
                e.step()
                assert(e.scans == 2 and #e.diagnosticEvents == 1)
                local final = e.diagnosticEvents[1]
                assert(final.kind == "groupTransfer" and final.message:find("failed=5", 1, true))
                assert(final.details[1]:find("submittedMs=1000 finalSource=1:4 finalSourceCount=5", 1, true))
                e.bags[BAG_BACKPACK][4] = nil
                e.step()
                assert(e.diagnosticEvents[2].kind == "groupTransferObservation")
                assert(e.diagnosticEvents[2].message:find("after=250ms", 1, true))
                assert(e.diagnosticEvents[2].details[1]:find("source=1:4", 1, true))
                assert(e.diagnosticEvents[2].details[1]:find("currentItem=nil", 1, true))
                e.bankOpen = false
                e.step()
                assert(e.diagnosticEvents[3].message:find("after=1000ms storage changed", 1, true))
                assert(e.scans == 2 and #e.warnings == 1)

                local success = CreateGroupTransferEnvironment()
                success.diagnosticEnabled = true
                success.put(BAG_BACKPACK, 0, 3)
                success.queue(); success.drain()
                assert(success.scans == 2 and #success.diagnosticEvents == 1)
                assert(success.diagnosticEvents[1].message:find("failed=0", 1, true))
                assert(success.diagnosticEvents[1].message:find("lastSubmittedMs=1000", 1, true))
                assert(success.diagnosticEvents[1].time == 1500)
            end,
        },
        {
            name = "Group transfer diagnostic probes are bounded",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.diagnosticEnabled, e.placement = true, "unknown"
                for slot = 0, 100 do e.put(BAG_BACKPACK, slot, 1) end
                e.queue(); e.drain()
                assert(e.scans == 2 and #e.diagnosticEvents == 3)
                assert(e.diagnosticEvents[1].message:find("observedStacks=100 omittedStacks=1", 1, true))
                assert(#e.diagnosticEvents[1].details == 100)
                assert(#e.diagnosticEvents[2].details == 100 and #e.diagnosticEvents[3].details == 100)
            end,
        },
        {
            name = "Group never clears or places unrelated cursor contents",
            run = function()
                for _, mode in ipairs({ "busy", "pickup", "placement" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.put(BAG_BACKPACK, 0, 5)
                    if mode == "busy" then e.cursor = 8 end
                    if mode == "pickup" then e.pickup = "other" end
                    if mode == "placement" then e.placement = "other" end
                    e.queue(); e.drain()
                    assert(not e.cleared and #e.warnings == 1)
                    assert(#e.calls == (mode == "busy" and 0 or mode == "pickup" and 1 or 2))
                end
            end,
        },
        {
            name = "Group stops when a rejected cursor cannot be returned",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 5); e.put(BAG_BACKPACK, 1, 4)
                e.placement = "reject"; e.clearFails = true
                e.queue(); e.drain()
                assert(#e.calls == 2 and e.cleared == 1 and #e.warnings == 1)
                assert(e.warnings[1]:find("could not return", 1, true))
            end,
        },
        {
            name = "Group validates slot identity and membership before each move",
            run = function()
                for _, change in ipairs({ "identity", "link", "count", "profile", "disabled", "deleted",
                    "membership", "filter", "filterParameter" }) do
                    local e = CreateGroupTransferEnvironment()
                    if change == "filter" or change == "filterParameter" then
                        e.rule.itemFilters = { include = { { id = "craftedByCharacter", characterName = "Crafter" } },
                            exclude = {} }
                    end
                    e.put(BAG_BACKPACK, 0, 5); e.put(BAG_BACKPACK, 1, 4)
                    e.queue()
                    if change == "identity" then e.bags[BAG_BACKPACK][1].unique = "replacement"
                    elseif change == "link" then e.bags[BAG_BACKPACK][1].link = "other"
                    elseif change == "count" then e.bags[BAG_BACKPACK][1].count = 3
                    elseif change == "profile" then e.profileNow = { trackedRules = {} }
                    elseif change == "disabled" then e.rule.transferEnabled = false
                    elseif change == "deleted" then e.rules = {}
                    elseif change == "filter" then e.rule.itemFilters.include[1].id = "stolen"
                    elseif change == "filterParameter" then e.rule.itemFilters.include[1].characterName = "Other"
                    else e.rule.patterns[1] = "changed" end
                    e.drain()
                    assert(#e.calls == 2 and #e.warnings == 1, change)
                    assert(#e.messages == 0 and e.warnings[1]:find("4 not attempted", 1, true), change)
                end
            end,
        },
        {
            name = "Group uses exact chest context and excludes guild and virtual bags",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.bank = BAG_HOUSE_BANK_TWO
                e.put(BAG_HOUSE_BANK_ONE, 0, 7)
                e.put(BAG_HOUSE_BANK_TWO, 0, 3)
                local context = e.context()
                assert(context.key == "houseBank" and context.bagId == BAG_HOUSE_BANK_TWO)
                local list, total = e.addon.CollectGroupTransferCandidates(e.profile, "group", "withdraw", context)
                assert(#list == 1 and total == 3 and list[1].sourceBag == BAG_HOUSE_BANK_TWO)
                assert(e.queue("withdraw")); e.bank = BAG_HOUSE_BANK_ONE; e.drain()
                assert(#e.calls == 2 and #e.warnings == 1 and #e.messages == 0)
                e.guildOpen = true; assert(e.context() == nil)
                e.guildOpen = false; e.bank = BAG_FURNITURE_VAULT; assert(e.context() == nil)
            end,
        },
        {
            name = "Group withdrawal includes both normal-bank bags",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BANK, 0, 2)
                e.put(BAG_SUBSCRIBER_BANK, 1, 3)
                local list, total = e.addon.CollectGroupTransferCandidates(e.profile, "group", "withdraw", e.context())
                assert(#list == 2 and total == 5)
                e.queue("withdraw"); e.drain()
                assert(#e.messages == 0 and #e.warnings == 0)
                assert(e.bags[BAG_BACKPACK][0].count == 2 and e.bags[BAG_BACKPACK][1].count == 3)
            end,
        },
        {
            name = "Chest merge opens panel, shows progress and quiets notifications until updates settle",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.bank = BAG_HOUSE_BANK_ONE
                e.addon.accountWide.autoMergeChests = true
                e.put(BAG_BACKPACK, 0, 3)
                e.put(BAG_HOUSE_BANK_ONE, 0, 4)
                e.bags[BAG_BACKPACK][0].maxCount = 10
                e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 10
                GetCollectibleForHouseBankBag = function() return 0 end
                GetItemLinkName = function() return "Test" end
                d = function() end
                e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                assert(e.addon.IsSharedTransferWorkRunning())
                assert(e.autoOpens == 1 and e.capacityClears == 1)
                assert(e.addon.IsItemTransferNotificationSuppressed())
                assert(e.progress.attemptedCount == 3 and e.progress.totalCount == 3)
                assert(not e.queue())
                assert(#e.messages == 0, "Chest merging must not announce each move")
                e.time = e.time + 400
                e.addon.NoteItemTransferInventoryUpdate(BAG_HOUSE_BANK_ONE)
                e.step()
                assert(e.addon.IsItemTransferNotificationSuppressed(), "Wait for relevant inventory quiet")
                e.drain()
                assert(not e.addon.IsSharedTransferWorkRunning())
                assert(not e.addon.IsItemTransferNotificationSuppressed() and e.time >= 1650)
                assert(next(e.bags[BAG_BACKPACK]) == nil and e.bags[BAG_HOUSE_BANK_ONE][1].count == 3)
                local result = e.addon.GetLastItemTransferResult()
                assert(result.direction == "deposit" and result.transferredCount == 3 and result.failedCount == 0)
            end,
        },
        {
            name = "Chest merge skips stolen items and moves only what the chest's stacks have room for",
            run = function()
                local function Merge(backpack, chestStacks, chestSize)
                    local e = CreateOverlapEnvironment()
                    e.bags[BAG_BACKPACK], e.bags[BAG_HOUSE_BANK_ONE] = {}, {}
                    for slot, stack in ipairs(backpack) do
                        e.put(BAG_BACKPACK, slot, stack.count, stack.link)
                        e.bags[BAG_BACKPACK][slot].maxCount = 200
                        e.bags[BAG_BACKPACK][slot].stolen = stack.stolen
                    end
                    for slot, stack in ipairs(chestStacks) do
                        e.put(BAG_HOUSE_BANK_ONE, slot, stack.count, stack.link)
                        e.bags[BAG_HOUSE_BANK_ONE][slot].maxCount = 200
                    end
                    -- The check gives the same answer with the chest closed, and changes nothing.
                    e.bankOpen, e.bank = false, nil
                    local planned = 0
                    for _, entry in ipairs(e.addon.ChestMerging.BuildChestMergePlan(
                        BAG_HOUSE_BANK_ONE, e.addon.ChestMerging.ReadBackpack())) do
                        for _, target in ipairs(entry.targets) do planned = planned + target.transferAmount end
                    end
                    assert(#e.calls == 0 and #e.callbacks == 0 and not e.addon.IsSharedTransferWorkRunning())
                    for slot, stack in ipairs(backpack) do
                        assert(e.bags[BAG_BACKPACK][slot].count == stack.count)
                    end
                    for slot, stack in ipairs(chestStacks) do
                        assert(e.bags[BAG_HOUSE_BANK_ONE][slot].count == stack.count)
                    end
                    e.bankOpen, e.bank = true, BAG_HOUSE_BANK_ONE
                    e.scans = 0
                    e.start.chest()
                    assert(e.scans == 2, "Opening a chest reads each of the two bags once")
                    e.drain()
                    local moved = {}
                    for _, call in ipairs(e.calls) do
                        if call[1] == "PickupInventoryItem" then moved[call[3]] = (moved[call[3]] or 0) + call[4] end
                    end
                    local total = 0
                    for _, amount in pairs(moved) do total = total + amount end
                    assert(total == planned, "The run moves something else than the check says")
                    assert(#e.warnings == 0)
                    return moved, e
                end

                local moved, e = Merge({ { count = 5, link = "a", stolen = true }, { count = 6, link = "a" }, { count = 7, link = "b" } },
                    { { count = 10, link = "a" }, { count = 10, link = "b" } })
                assert(moved[1] == nil and moved[2] == 6 and moved[3] == 7, "A stolen stack moves, or stops the others")
                assert(e.bags[BAG_BACKPACK][1].count == 5)

                moved = Merge({ { count = 50, link = "a" }, { count = 50, link = "a" } }, { { count = 150, link = "a" } })
                assert(moved[1] == 50 and moved[2] == nil, "Two stacks: more moves than there is room for")
                moved = Merge({ { count = 30, link = "a" }, { count = 30, link = "a" }, { count = 30, link = "a" } },
                    { { count = 180, link = "a" }, { count = 180, link = "a" } })
                assert(moved[1] == 30 and moved[2] == 10 and moved[3] == nil, "Three stacks: wrong amounts")

                moved, e = Merge({ { count = 50, link = "a" } }, { { count = 200, link = "a" } })
                assert(next(moved) == nil and e.autoOpens == nil, "A full chest stack still starts a merge")
            end,
        },
        {
            name = "Chest merge names a chest by its nickname, or else by its own name without grammar codes",
            run = function()
                local e = CreateOverlapEnvironment()
                local nickname = ""
                GetCollectibleForHouseBankBag = function() return 4673 end
                GetCollectibleNickname = function(id) assert(id == 4673); return nickname end
                GetCollectibleName = function(id) assert(id == 4673); return "Truhe^f" end
                SI_COLLECTIBLE_NAME_FORMATTER = "<<1>>"
                zo_strformat = function(format, text) assert(format == "<<1>>"); return (text:gsub("%^.*", "")) end
                e.start.chest()
                assert(e.addon.accountWide.houseBankNames[BAG_HOUSE_BANK_ONE] == "Truhe")
                e.drain()
                nickname = "Maps"
                e.start.chest()
                assert(e.addon.accountWide.houseBankNames[BAG_HOUSE_BANK_ONE] == "Maps")
            end,
        },
        {
            name = "Chest merge final source check reports partial and failed moves",
            run = function()
                for _, mode in ipairs({ "full", "partial", "unknown" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.bank = BAG_HOUSE_BANK_ONE
                    e.addon.accountWide.autoMergeChests = true
                    e.put(BAG_BACKPACK, 0, 10)
                    e.put(BAG_HOUSE_BANK_ONE, 0, 7)
                    e.bags[BAG_BACKPACK][0].maxCount = 10
                    e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 10
                    GetCollectibleForHouseBankBag = function() return 0 end
                    GetItemLinkName = function() return "Test" end
                    d = function() end
                    e.placement = mode
                    e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                    e.drain()
                    local result = e.addon.GetLastItemTransferResult()
                    local expected = mode == "full" and 3 or mode == "partial" and 2 or 0
                    assert(result.transferredCount == expected and result.failedCount == 3 - expected)
                    assert(result.unconfirmedCount == 0 and result.notAttemptedCount == 0)
                end
            end,
        },
        {
            name = "Chest merge leaves ambiguous and unsettled quantities unconfirmed",
            run = function()
                for _, mode in ipairs({ "missing-identity", "timeout" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.bank = BAG_HOUSE_BANK_ONE
                    e.addon.accountWide.autoMergeChests = true
                    e.put(BAG_BACKPACK, 0, 3)
                    e.put(BAG_HOUSE_BANK_ONE, 0, 4)
                    e.bags[BAG_BACKPACK][0].maxCount = 10
                    e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 10
                    GetCollectibleForHouseBankBag = function() return 0 end
                    GetItemLinkName = function() return "Test" end
                    d = function() end
                    if mode == "missing-identity" then
                        e.bags[BAG_BACKPACK][0].unique = ""
                    else
                        e.placement = "unknown"
                    end
                    e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                    if mode == "timeout" then
                        while e.addon.IsSharedTransferWorkRunning() do
                            e.time = math.min(e.time + 200, 3000)
                            e.addon.NoteItemTransferInventoryUpdate(BAG_BACKPACK)
                            e.step()
                        end
                    else
                        e.drain()
                    end
                    local result = e.addon.GetLastItemTransferResult()
                    assert(result.transferredCount == 0 and result.failedCount == 0 and result.unconfirmedCount == 3)
                end
            end,
        },
        {
            name = "Chest merge reconciles multiple instructions for one source stack",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.bank = BAG_HOUSE_BANK_ONE
                e.addon.accountWide.autoMergeChests = true
                e.put(BAG_BACKPACK, 0, 8)
                e.put(BAG_HOUSE_BANK_ONE, 0, 8)
                e.put(BAG_HOUSE_BANK_ONE, 1, 7)
                e.bags[BAG_BACKPACK][0].maxCount = 10
                e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 10
                e.bags[BAG_HOUSE_BANK_ONE][1].maxCount = 10
                GetCollectibleForHouseBankBag = function() return 0 end
                GetItemLinkName = function() return "Test" end
                d = function() end
                e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                e.drain()
                local result = e.addon.GetLastItemTransferResult()
                assert(result.transferredCount == 5 and result.failedCount == 0 and result.unconfirmedCount == 0)
                assert(e.bags[BAG_BACKPACK][0].count == 3)
            end,
        },
        {
            name = "Chest merge only opens for work and reports protected-call failures",
            run = function()
                for _, failure in ipairs({ "pickup", "place" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.bank = BAG_HOUSE_BANK_ONE
                    e.addon.accountWide.autoMergeChests = true
                    GetCollectibleForHouseBankBag = function() return 0 end
                    GetItemLinkName = function() return "Test" end
                    d = function() end
                    e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                    assert(e.autoOpens == nil and not e.addon.IsSharedTransferWorkRunning())
                    e.put(BAG_BACKPACK, 0, 3)
                    e.put(BAG_HOUSE_BANK_ONE, 0, 4)
                    e.bags[BAG_BACKPACK][0].maxCount = 10
                    e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 10
                    if failure == "pickup" then e.pickup = "reject" else e.placement = "reject" end
                    e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                    assert(e.autoOpens == 1 and #e.warnings == 1 and #e.messages == 0)
                    assert(not e.addon.IsSharedTransferWorkRunning())
                    assert(e.warnings[1]:find(failure == "pickup" and "PickupInventoryItem" or "PlaceInTransfer", 1, true))
                    local result = e.addon.GetLastItemTransferResult()
                    assert(result.transferredCount == 0)
                    assert(result.failedCount == 3 and result.unconfirmedCount == 0)
                    if failure == "place" then assert(e.cleared == 1 and e.cursor == MOUSE_CONTENT_EMPTY) end
                end
            end,
        },
        {
            name = "Chest merge never clears an unrelated cursor and reports an unreturned item",
            run = function()
                for _, mode in ipairs({ "busy", "other", "clear-fails" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.bank = BAG_HOUSE_BANK_ONE
                    e.addon.accountWide.autoMergeChests = true
                    e.put(BAG_BACKPACK, 0, 3)
                    e.put(BAG_HOUSE_BANK_ONE, 0, 4)
                    e.bags[BAG_BACKPACK][0].maxCount = 10
                    e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 10
                    GetCollectibleForHouseBankBag = function() return 0 end
                    GetItemLinkName = function() return "Test" end
                    d = function() end
                    if mode == "busy" then
                        e.cursor, e.cursorBag, e.cursorSlot = MOUSE_CONTENT_INVENTORY_ITEM, BAG_BACKPACK, 9
                    elseif mode == "other" then
                        e.pickup = "other"
                    else
                        e.placement, e.clearFails = "reject", true
                    end
                    e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                    e.drain()
                    local result = e.addon.GetLastItemTransferResult()
                    assert(result.transferredCount == 0 and result.failedCount == 0)
                    assert(result.notAttemptedCount == (mode == "busy" and 3 or 0))
                    assert(result.unconfirmedCount == (mode == "busy" and 0 or 3))
                    assert(e.cursor == MOUSE_CONTENT_INVENTORY_ITEM and #e.warnings == 1)
                    assert(e.cleared == (mode == "clear-fails" and 1 or nil))
                end
            end,
        },
        {
            name = "Chest merge cancellation and storage changes stop queued moves",
            run = function()
                for _, reason in ipairs({ "cancel", "change" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.bank = BAG_HOUSE_BANK_ONE
                    e.addon.accountWide.autoMergeChests = true
                    e.put(BAG_BACKPACK, 0, 3)
                    e.put(BAG_BACKPACK, 1, 2)
                    e.put(BAG_HOUSE_BANK_ONE, 0, 4)
                    for _, item in pairs(e.bags[BAG_BACKPACK]) do item.maxCount = 10 end
                    e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 20
                    GetCollectibleForHouseBankBag = function() return 0 end
                    GetItemLinkName = function() return "Test" end
                    d = function() end
                    e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                    assert(e.addon.IsSharedTransferWorkRunning() and #e.calls == 2)
                    assert(e.progress.attemptedCount == 3 and e.progress.totalCount == 5)
                    if reason == "cancel" then e.addon.CancelSharedTransferWork()
                    else e.bank = BAG_HOUSE_BANK_TWO end
                    e.drain()
                    assert(#e.calls == 2 and e.autoOpens == 1)
                    assert(not e.addon.IsSharedTransferWorkRunning() and not e.addon.IsItemTransferNotificationSuppressed())
                    assert(e.bags[BAG_BACKPACK][1].count == 2)
                    local result = e.addon.GetLastItemTransferResult()
                    assert(result.notAttemptedCount == 2)
                    assert(result.transferredCount == (reason == "cancel" and 3 or 0))
                    assert(result.unconfirmedCount == (reason == "change" and 3 or 0))
                end
            end,
        },
        {
            name = "Chest merge cancellation during protected calls preserves cursor and final result",
            run = function()
                for _, phase in ipairs({ "pickup", "place" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.bank = BAG_HOUSE_BANK_ONE
                    e.addon.accountWide.autoMergeChests = true
                    e.put(BAG_BACKPACK, 0, 3)
                    e.put(BAG_HOUSE_BANK_ONE, 0, 4)
                    e.bags[BAG_BACKPACK][0].maxCount = 10
                    e.bags[BAG_HOUSE_BANK_ONE][0].maxCount = 10
                    GetCollectibleForHouseBankBag = function() return 0 end
                    GetItemLinkName = function() return "Test" end
                    d = function() end
                    if phase == "pickup" then e.onPickup = e.addon.CancelSharedTransferWork
                    else e.onPlace = e.addon.CancelSharedTransferWork end
                    e.addon.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
                    e.drain()
                    assert(e.cursor == MOUSE_CONTENT_EMPTY)
                    assert(#e.calls == (phase == "pickup" and 1 or 2))
                    local result = e.addon.GetLastItemTransferResult()
                    assert(result.transferredCount == (phase == "place" and 3 or 0))
                    assert(result.notAttemptedCount == (phase == "pickup" and 3 or 0))
                end
            end,
        },
        {
            name = "Group cancellation during protected calls reconciles after cursor handling",
            run = function()
                for _, phase in ipairs({ "pickup", "place" }) do
                    local e = CreateGroupTransferEnvironment()
                    e.put(BAG_BACKPACK, 0, 5); e.put(BAG_BACKPACK, 1, 4)
                    local function Cancel()
                        e.addon.CancelGroupItemTransfers("cancelled")
                        assert(e.addon.IsGroupItemTransferRunning())
                    end
                    if phase == "pickup" then e.onPickup = Cancel else e.onPlace = Cancel end
                    e.queue(); e.drain()
                    assert(e.scans == 2 and e.scanCursors[2] == MOUSE_CONTENT_EMPTY)
                    assert(not e.addon.IsGroupItemTransferRunning() and #e.warnings == 1)
                    local result = e.addon.GetLastItemTransferResult()
                    assert(result.notAttemptedCount == (phase == "pickup" and 9 or 4))
                    assert(result.transferredCount == (phase == "pickup" and 0 or 5))
                    assert(result.unconfirmedCount == 0 and result.failedCount == 0)
                    assert(e.cleared == (phase == "pickup" and 1 or nil))
                end
            end,
        },
        {
            name = "Group cancelled pickup remains unconfirmed if its cursor cannot be returned",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 5); e.put(BAG_BACKPACK, 1, 4)
                e.clearFails = true
                e.onPickup = function() e.addon.CancelGroupItemTransfers("cancelled") end
                e.queue(); e.drain()
                local result = e.addon.GetLastItemTransferResult()
                assert(result.unconfirmedCount == 5 and result.notAttemptedCount == 4)
                assert(result.transferredCount == 0 and result.failedCount == 0)
                assert(e.cursor == MOUSE_CONTENT_INVENTORY_ITEM)
            end,
        },
        {
            name = "Group cancellation stops remaining attempts",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 5); e.put(BAG_BACKPACK, 1, 4)
                e.queue()
                assert(not e.queue())
                assert(e.capacityClears == 1)
                e.addon.CancelGroupItemTransfers("cancelled")
                e.addon.CancelGroupItemTransfers("cancelled")
                assert(not e.addon.IsItemTransferNotificationSuppressed())
                e.drain()
                assert(#e.calls == 2 and #e.messages == 0 and #e.warnings == 2)
                assert(not e.addon.IsGroupItemTransferRunning())
                assert(not e.addon.IsItemTransferNotificationSuppressed())
            end,
        },
        {
            name = "Only one storage transfer runs at a time, whichever kind came first",
            run = function()
                local isGuildBank = { guildDeposit = true, guildWithdrawal = true }
                local fromItemMenu = { menuMove = true, craftBagWithdrawal = true, stow = true }
                local another = "Another storage transfer is already in progress."
                local function Refusal(first, second)
                    if fromItemMenu[second] and first == "craftBagWithdrawal" then
                        return "A storage withdrawal is already in progress."
                    elseif isGuildBank[second] and isGuildBank[first] then
                        return first == "guildDeposit" and "A guild-bank partial deposit is already in progress."
                            or "A guild-bank partial withdrawal is already in progress."
                    end
                    return another
                end
                for first in pairs(CreateOverlapEnvironment().start) do
                    for second in pairs(CreateOverlapEnvironment().start) do
                        local label = second .. " during " .. first
                        local e = CreateOverlapEnvironment()
                        e.guildOpen = isGuildBank[first] == true
                        e.start[first]()
                        assert(#e.calls > 0 and #e.warnings == 0, "Did not start: " .. first)
                        e.guildOpen = false
                        -- The first transfer may have taken the stack, and the second has to find one.
                        e.put(BAG_BACKPACK, 0, 3)
                        e.bags[BAG_BACKPACK][0].maxCount = 10
                        local calls, warnings = #e.calls, #e.warnings
                        e.start[second]()
                        -- The item menu doesn't ask for the guild bank, which can't be open beside a chest.
                        if fromItemMenu[second] and isGuildBank[first] then
                            assert(#e.calls > calls and #e.warnings == warnings, label .. " is refused")
                        else
                            assert(#e.calls == calls, label .. " is not refused")
                            -- Opening a chest merges nothing then, without a message.
                            assert(#e.warnings == warnings + (second == "chest" and 0 or 1), label .. " is refused differently")
                            if second ~= "chest" then
                                assert(e.warnings[#e.warnings] == Refusal(first, second),
                                    label .. " is refused with: " .. tostring(e.warnings[#e.warnings]))
                            end
                        end
                    end
                end
            end,
        },
        {
            name = "A chest merge ends when something asks for it after its chest has closed, but not by an inventory update",
            run = function()
                local function MergeWithAnotherChestOpen()
                    local e = CreateOverlapEnvironment()
                    e.start.chest()
                    assert(e.addon.IsSharedTransferWorkRunning() and e.addon.GetLastItemTransferResult() == nil)
                    e.bank = BAG_HOUSE_BANK_TWO
                    e.put(BAG_BACKPACK, 0, 3)
                    return e
                end
                local e = MergeWithAnotherChestOpen()
                e.addon.NoteItemTransferInventoryUpdate(BAG_BACKPACK)
                assert(e.addon.GetLastItemTransferResult() == nil, "An inventory update ended the merge")
                assert(not e.addon.IsItemTransferNotificationSuppressed(), "Notices are still held back")
                assert(e.addon.GetLastItemTransferResult().unconfirmedCount == 3, "The merge didn't end")
                for _, kind in ipairs({ "group", "menuMove", "craftBagWithdrawal", "stow", "guildDeposit", "guildWithdrawal" }) do
                    e = MergeWithAnotherChestOpen()
                    e.guildOpen = kind == "guildDeposit" or kind == "guildWithdrawal"
                    local calls = #e.calls
                    e.start[kind]()
                    assert(#e.warnings == 0 and #e.calls > calls, kind .. " is refused: " .. tostring(e.warnings[1]))
                    -- A group transfer clears the result of the merge when it starts.
                    assert(kind == "group" and e.addon.IsGroupItemTransferRunning()
                        or e.addon.GetLastItemTransferResult().unconfirmedCount == 3, kind .. " didn't end the merge")
                end
            end,
        },
        {
            name = "A chest merge clears the last transfer result when it starts",
            run = function()
                local e = CreateOverlapEnvironment()
                e.start.group()
                e.drain()
                assert(e.addon.GetLastItemTransferResult() ~= nil)
                e.put(BAG_BACKPACK, 0, 3)
                for _, bag in ipairs({ BAG_BACKPACK, BAG_HOUSE_BANK_ONE }) do
                    for _, item in pairs(e.bags[bag]) do item.maxCount = 10 end
                end
                e.start.chest()
                assert(e.addon.IsSharedTransferWorkRunning() and e.addon.GetLastItemTransferResult() == nil)
            end,
        },
        {
            name = "A chest merge writes nothing to the chat while Debug Mode is off",
            run = function()
                local e = CreateOverlapEnvironment()
                e.addon.accountWide.debugEnabled = false
                local chat = {}
                d = function(text) chat[#chat + 1] = tostring(text) end
                e.start.chest()
                assert(e.addon.IsSharedTransferWorkRunning(), "The merge didn't start")
                e.drain()
                assert(e.addon.GetLastItemTransferResult().transferredCount == 3, "The merge didn't finish")
                assert(#chat == 0, #chat .. " lines in the chat, first: " .. tostring(chat[1]))
                assert(#e.messages == 0 and #e.warnings == 0, "The merge showed a message")
            end,
        },
        {
            name = "A group transfer waits until the inventory is quiet before it reports",
            run = function()
                local e = CreateGroupTransferEnvironment()
                e.put(BAG_BACKPACK, 0, 5)
                assert(e.queue())
                e.time = e.time + 400
                e.addon.NoteItemTransferInventoryUpdate(BAG_BACKPACK)
                e.drain()
                assert(e.time >= 1650 and e.addon.GetLastItemTransferResult().transferredCount == 5)
            end,
        },
    }
end
