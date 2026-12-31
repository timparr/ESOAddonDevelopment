-- Run-RuleTests.py adds this to the end of Tracking/ItemTrackerPanel.lua, so that it reaches that file's locals.
function this.RunTrackerAcceptanceTests()
        local savedSnapshot = snapshotState.snapshot
        local savedSnapshotTrackedItems = snapshotState.snapshotTrackedItems
        local savedIndex, savedPending, savedScheduled, savedHandle =
            snapshotState.trackerSlotIndex, snapshotState.pendingSlotUpdates, snapshotState.slotUpdateScheduled, snapshotState.slotUpdateHandle
        local savedPendingLayout = snapshotState.pendingSlotLayout
        local savedJob, savedGeneration, savedRender, savedIncremental =
            snapshotState.slicedTrackerJob, snapshotState.trackerRefreshGeneration, snapshotState.pendingTrackerRender, snapshotState.pendingIncrementalRender
        local savedLayout, savedLastRender, savedTrace = previousLayout, snapshotState.lastInventoryRenderAt, snapshotState.inventoryTrace
        local savedWatchRevision, savedWatchSignature, savedWatchMismatch =
            priorityWatchRevision, priorityWatchSignature, priorityWatchHadMismatch
        local oldClock, oldLater, oldRemove = GetGameTimeMilliseconds, zo_callLater, zo_removeCallLater
        local oldBank, oldSubscriber, oldItemId, oldStack, oldName =
            IsBankOpen, IsESOPlusSubscriber, GetItemId, GetSlotStackSize, GetItemLinkName
        local oldLog, oldAlert, oldRender, oldAccount =
            this.DiagnosticLog, LibTimsUtilities.Messages.UserError, RenderTrackerDisplayList, this.accountWide
        local oldContents, oldRead = this.InventoryScanner.GetBagContents, this.InventoryScanner.ReadSlot
        local oldContext, oldRuntime, oldItems, oldRules, oldSettings, oldBags, oldMaster, oldRefresh, oldDisplay =
            this.GetTrackerContext, this.GetRuntimeRules, this.GetActiveTrackedItems, this.GetActiveTrackedRules,
            this.GetPanelSettings, this.GetTrackerBagIdList, this.GetMasterItemList,
            this.RefreshItemTrackerPanel, this.ResolveItemDisplay
        local oldMarkerIds, oldMarkerKey = this.FCOItemSaver.GetActiveMarkerIds, this.FCOItemSaver.ReadSlotMarkerKey
        local results = {}
        local ok, failure = pcall(function()
            local clock, serial, queue, count, enabled, events, alerts, yieldNext, yielded
            local profile, runtime, rules = {}, {}, {}
            local tracked = { [12345] = { link = "acceptance", icon = "acceptance" } }
            local settings = { showTrackedItemsPanel = true, showEmptyTrackedItems = false }
            local function read(bag, slot)
                if bag ~= BAG_BACKPACK or slot ~= 0 or count <= 0 then return nil end
                return { bagId = bag, slotIndex = slot, itemId = 12345, link = "acceptance",
                    icon = "acceptance", count = count, maxCount = 200 }
            end
            GetGameTimeMilliseconds = function() return clock end
            IsBankOpen, IsESOPlusSubscriber = function() return false end, function() return false end
            GetItemId = function(bag, slot) local item = read(bag, slot); return item and item.itemId or 0 end
            GetSlotStackSize = function(bag, slot) local item = read(bag, slot); return item and item.count or 0 end
            GetItemLinkName = function() return "acceptance" end
            zo_callLater = function(callback, delay)
                serial = serial + 1
                queue[serial] = { callback = callback, due = clock + delay }
                return serial
            end
            zo_removeCallLater = function(handle) queue[handle] = nil end
            this.GetTrackerContext = function() return profile, 1 end
            this.GetRuntimeRules = function() return runtime end
            this.GetActiveTrackedItems, this.GetActiveTrackedRules = function() return tracked end, function() return rules end
            this.GetPanelSettings = function() return settings end
            this.GetTrackerBagIdList = function() return { BAG_BACKPACK } end
            this.ResolveItemDisplay = function() return { show = false } end
            this.FCOItemSaver.GetActiveMarkerIds = function() return {}, {} end
            this.FCOItemSaver.ReadSlotMarkerKey = function() return "" end
            this.InventoryScanner.ReadSlot = read
            this.InventoryScanner.GetBagContents = function(bags, _, checkpoint)
                if yieldNext and checkpoint then
                    yieldNext, yielded = false, true
                    coroutine.yield()
                end
                local item = read(bags[1], 0)
                return item and { item } or {}
            end
            this.GetMasterItemList = function(items, active, bags)
                return this.TrackingSnapshot.GetPreparedMasterItemList(items, active, bags)
            end
            this.DiagnosticLog = {
                IsEnabled = function() return enabled end,
                GetEnableRevision = function() return 1 end,
                Sample = function() end,
                Event = function(kind, _, details)
                    if not enabled then return false end
                    events[#events + 1] = { kind = kind, details = details }
                    return true
                end,
            }
            this.accountWide = { fcoIntegrationState = "off" }
            LibTimsUtilities.Messages.UserError = function() alerts = alerts + 1 end
            RenderTrackerDisplayList = function() end
            this.RefreshItemTrackerPanel = function(reason)
                assert(reason == "inventory")
                if snapshotState.slicedTrackerJob then return end
                this.CancelSlicedTrackerRefresh()
                StartSlicedTrackerRefresh(reason)
            end
            local function drain(limit)
                local steps = 0
                while next(queue) do
                    steps = steps + 1
                    assert(steps < 1000, "Synthetic tracker timer queue did not drain")
                    local key
                    for candidate, work in pairs(queue) do
                        if not key or work.due < queue[key].due
                            or work.due == queue[key].due and candidate < key then key = candidate end
                    end
                    local work = queue[key]
                    queue[key], clock = nil, work.due
                    work.callback()
                    if limit and steps == limit then break end
                end
            end
            local function reset()
                clock, serial, queue, count, enabled, events, alerts, yieldNext, yielded =
                    0, 0, {}, 1, true, {}, 0, false, false
                snapshotState.trackerSlotIndex, snapshotState.pendingSlotUpdates, snapshotState.slotUpdateScheduled, snapshotState.slotUpdateHandle = nil, {}, false, nil
                snapshotState.pendingSlotLayout = nil
                snapshotState.snapshotTrackedItems = nil
                snapshotState.slicedTrackerJob, snapshotState.pendingTrackerRender, snapshotState.pendingIncrementalRender = nil, nil, nil
                snapshotState.trackerRefreshGeneration, snapshotState.lastInventoryRenderAt, previousLayout, snapshotState.inventoryTrace = 0, nil, nil, nil
                priorityWatchRevision, priorityWatchSignature, priorityWatchHadMismatch = nil, nil, nil
                this.GetTrackerDisplayList()
            end
            local function update(value)
                count = value
                this.QueueTrackerSlotUpdate(BAG_BACKPACK, 0)
                drain()
            end
            local function drift()
                update(3)
                count = 4
                this.RefreshItemTrackerPanel("inventory")
                drain()
                assert(events[#events].kind == "trackerMismatch" and alerts == 1, "Genuine drift did not alert")
                assert(snapshotState.trackerSlotIndex.bags[BAG_BACKPACK].slots[0].itemData.count == 4)
            end
            local function check(name, run)
                local passed, err = pcall(function() reset(); run() end)
                results[#results + 1] = (passed and "PASS" or "FAIL") .. " Acceptance F16: " .. name
                    .. (passed and "" or " - " .. tostring(err))
            end
            check("bulk differences quiet then drift alerts", function()
                update(2)
                count = 1
                this.NoteTrackerFullInventoryUpdate()
                drain()
                assert(#events == 1 and events[1].kind == "trackerResync" and alerts == 0)
                assert(table.concat(events[1].details, "\n"):find("count differences=1", 1, true))
                drift()
            end)
            check("zero difference bulk resync", function()
                this.NoteTrackerFullInventoryUpdate()
                drain()
                assert(#events == 1 and events[1].kind == "trackerResync" and alerts == 0)
                assert(table.concat(events[1].details, "\n"):find("count differences=0", 1, true))
            end)
            check("cancel and synchronous replacement", function()
                update(2)
                count = 1
                this.NoteTrackerFullInventoryUpdate()
                this.CancelSlicedTrackerRefresh()
                this.GetTrackerDisplayList()
                drain()
                assert(#events == 1 and events[1].kind == "trackerResync" and alerts == 0)
                assert(snapshotState.trackerSlotIndex.bags[BAG_BACKPACK].slots[0].itemData.count == 1)
                drift()
            end)
            check("yielded bulk rerun rearms canary", function()
                update(2)
                yieldNext = true
                this.RefreshItemTrackerPanel("inventory")
                drain(1)
                assert(yielded and snapshotState.slicedTrackerJob and snapshotState.slicedTrackerJob.handle, "Scan did not yield")
                count = 1
                this.NoteTrackerFullInventoryUpdate()
                drain()
                assert(#events == 2 and events[1].kind == "trackerResync"
                    and events[2].kind == "trackerResync" and alerts == 0)
                drift()
            end)
            check("disabled logging still corrects baseline", function()
                update(2)
                enabled, count = false, 1
                this.NoteTrackerFullInventoryUpdate()
                drain()
                assert(#events == 0 and alerts == 0)
                assert(snapshotState.trackerSlotIndex.bags[BAG_BACKPACK].slots[0].itemData.count == 1)
            end)
        end)
        snapshotState.trackerSlotIndex, snapshotState.pendingSlotUpdates, snapshotState.slotUpdateScheduled, snapshotState.slotUpdateHandle =
            savedIndex, savedPending, savedScheduled, savedHandle
        snapshotState.pendingSlotLayout = savedPendingLayout
        snapshotState.slicedTrackerJob, snapshotState.trackerRefreshGeneration, snapshotState.pendingTrackerRender, snapshotState.pendingIncrementalRender =
            savedJob, savedGeneration, savedRender, savedIncremental
        snapshotState.snapshot = savedSnapshot
        snapshotState.snapshotTrackedItems = savedSnapshotTrackedItems
        previousLayout, snapshotState.lastInventoryRenderAt, snapshotState.inventoryTrace = savedLayout, savedLastRender, savedTrace
        priorityWatchRevision, priorityWatchSignature, priorityWatchHadMismatch =
            savedWatchRevision, savedWatchSignature, savedWatchMismatch
        GetGameTimeMilliseconds, zo_callLater, zo_removeCallLater = oldClock, oldLater, oldRemove
        IsBankOpen, IsESOPlusSubscriber, GetItemId, GetSlotStackSize, GetItemLinkName =
            oldBank, oldSubscriber, oldItemId, oldStack, oldName
        this.DiagnosticLog, LibTimsUtilities.Messages.UserError, RenderTrackerDisplayList, this.accountWide =
            oldLog, oldAlert, oldRender, oldAccount
        this.InventoryScanner.GetBagContents, this.InventoryScanner.ReadSlot = oldContents, oldRead
        this.GetTrackerContext, this.GetRuntimeRules, this.GetActiveTrackedItems, this.GetActiveTrackedRules,
            this.GetPanelSettings, this.GetTrackerBagIdList, this.GetMasterItemList,
            this.RefreshItemTrackerPanel, this.ResolveItemDisplay =
            oldContext, oldRuntime, oldItems, oldRules, oldSettings, oldBags, oldMaster, oldRefresh, oldDisplay
        this.FCOItemSaver.GetActiveMarkerIds, this.FCOItemSaver.ReadSlotMarkerKey = oldMarkerIds, oldMarkerKey
        if not ok then results[#results + 1] = "FAIL Acceptance F16: setup - " .. tostring(failure) end
        return results
end
