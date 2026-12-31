local function Environment(markerAvailable)
    BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK, BAG_VIRTUAL = 1, 2, 3, 4
    EVENT_INVENTORY_SINGLE_SLOT_UPDATE, EVENT_INVENTORY_FULL_UPDATE, REGISTER_FILTER_BAG_ID = 1, 2, 3
    local env = { callbacks = {}, listeners = {}, scans = {}, marker = false, time = 0 }
    env.profile = { trackedRules = { existing = { patterns = { "keep" } } }, trackedItems = {} }
    env.rules = { existing = { compiledPatterns = {}, compiledExcludedPatterns = {} } }
    local function Copy(value)
        if type(value) ~= "table" then return value end
        local result = {}
        for key, entry in pairs(value) do result[key] = Copy(entry) end
        return result
    end
    local function Equal(a, b)
        if type(a) ~= type(b) then return false end
        if type(a) ~= "table" then return a == b end
        for key, value in pairs(a) do if not Equal(value, b[key]) then return false end end
        for key in pairs(b) do if a[key] == nil then return false end end
        return true
    end
    InventoryCompanion = {
        Name = "PerformanceTests",
        accountWide = { fcoIntegrationState = markerAvailable and "enabled" or "off" },
        CopySavedValue = Copy,
        GetSettingsProfile = function() return env.profile end,
        GetActiveTrackedRules = function() return env.rules end,
        GetActiveTrackedItems = function() return env.profile.trackedItems end,
        ItemFilters = {
            GetCharacterNames = function() return { "Crafter" } end,
            GetDefinitions = function() return {
                { id = "junk", name = "Junk" },
                { id = "craftedByCharacter", name = "Selected character", characterParameter = true },
            } end,
        },
        FCOItemSaver = {
            IsReady = function() return markerAvailable end,
            GetAvailableMarkerChoices = function() return { { id = 5, name = "Marker" } } end,
            GetActiveMarkerIds = function(rules)
                for _, rule in pairs(rules) do if rule.markerConditions then return { 5 }, {} end end
                return {}, {}
            end,
            GetAvailabilitySignature = function() return markerAvailable and "ready" or "off" end,
            ReadMarkers = function() return env.marker, { [5] = env.marker } end,
        },
        InventoryScanner = {
            GetBagContents = function(bags)
                if bags[1] == BAG_BACKPACK then
                    return { { bagId = BAG_BACKPACK, slotIndex = 0, itemId = 101, link = "item", count = 1 } }
                end
                return {}
            end,
        },
    }
    function InventoryCompanion.GetMasterItemList(_, rules)
        local groups, mode, count = {}, "absent", 0
        for key, rule in pairs(rules) do
            if key ~= "existing" then
                count = count + 1
                if rule.itemFilters then mode = "filters"
                elseif rule.markerConditions then mode = "markers"
                elseif mode == "absent" then mode = "unconditioned" end
                groups[key] = { items = { [101] = true } }
            end
        end
        env.scans[mode] = (env.scans[mode] or 0) + 1
        env.groupCounts = env.groupCounts or {}
        env.groupCounts[mode] = count
        return { groups = groups, items = {} }
    end
    SLASH_COMMANDS = {}
    EVENT_MANAGER = {
        RegisterForEvent = function(_, name, code, callback) env.listeners[name] = { code = code, callback = callback } end,
        UnregisterForEvent = function(_, name) env.listeners[name] = nil end,
        AddFilterForEvent = function(_, name, code, filter, bagId)
            local listener = assert(env.listeners[name], "A filter needs its listener")
            assert(listener.code == code and filter == REGISTER_FILTER_BAG_ID and listener.bagId == nil)
            listener.bagId = bagId
        end,
    }
    zo_callLater = function(callback) env.callbacks[#env.callbacks + 1] = callback end
    d = function() end
    GetGameTimeMilliseconds = function() env.time = env.time + 1; return env.time end
    IsESOPlusSubscriber = function() return false end
    IsBankOpen = function() return false end
    GetUnitAlliance = function() return 1 end
    GetUnitName = function() return "Crafter" end
    GetBagSize = function() return 100 end
    GetItemCreatorName = function() return "" end
    IsItemJunk = function() return false end
    IsItemStolen = function() return false end
    IsItemPlayerLocked = function() return false end
    IsItemLinkBound = function() return false end
    GetItemLinkBindType = function() return 1 end
    IsItemBoPAndTradeable = function() return false end
    assert(loadstring(ScanPerformanceSource, "Core\\ScanPerformance.lua"))()
    function env.step()
        local callback = table.remove(env.callbacks, 1)
        assert(callback, "Expected scheduled performance scan")
        callback()
    end
    function env.drain()
        local steps = 0
        while #env.callbacks > 0 do
            steps = steps + 1
            assert(steps <= 18000, "Unexpected performance callback loop")
            env.step()
        end
    end
    function env.start()
        InventoryCompanion.RunFilterPerformanceComparison(function(report) env.report = report end)
    end
    return env
end

function GetScanPerformanceTests()
    return {
        {
            name = "Filter timing compares three isolated group variants and reports marker limitations",
            run = function()
                local env = Environment(false)
                env.start()
                env.drain()
                assert(env.scans.filters > 1 and env.scans.filters == env.scans.unconditioned
                    and env.scans.unconditioned == env.scans.absent)
                assert(env.groupCounts.filters == 2 and env.groupCounts.unconditioned == 2 and env.groupCounts.absent == 0)
                assert(env.report:find("markers are available; marker comparison skipped", 1, true))
                assert(env.report:find("no pass/fail timing threshold", 1, true))
                assert(next(env.listeners) == nil and env.profile.trackedRules.existing.patterns[1] == "keep")
                assert(next(env.rules, "existing") == nil, "Temporary groups must not change active rules")
            end,
        },
        {
            name = "Filter timing command records its complete report in diagnostics",
            run = function()
                local env = Environment(false)
                InventoryCompanion.DiagnosticLog = {
                    RecordTestReport = function(lines) env.recorded = lines; return { sequence = 1 } end,
                }
                LibTimsUtilities.Messages.UserError = function(_, message) error(message) end
                SLASH_COMMANDS["/icfilterperf"]()
                env.drain()
                assert(type(env.recorded) == "table" and #env.recorded > 2)
                assert(env.recorded[#env.recorded]:find("no pass/fail timing threshold", 1, true))
                assert(next(env.listeners) == nil)
            end,
        },
        {
            name = "Filter timing detects inventory events and cleans up listeners",
            run = function()
                local env = Environment(false)
                env.start()
                for _, listener in pairs(env.listeners) do
                    if listener.code == EVENT_INVENTORY_SINGLE_SLOT_UPDATE then listener.callback() end
                end
                env.drain()
                assert(env.report:find("Aborted: inventory changed", 1, true))
                assert(next(env.listeners) == nil and next(env.scans) == nil)
            end,
        },
        {
            name = "Filter timing listens only to the bags that it measures",
            run = function()
                for _, subscriber in ipairs({ false, true }) do
                    local env = Environment(false)
                    IsESOPlusSubscriber = function() return subscriber end
                    env.start()
                    local bags, count = {}, 0
                    for _, listener in pairs(env.listeners) do
                        if listener.code == EVENT_INVENTORY_SINGLE_SLOT_UPDATE then
                            count = count + 1
                            bags[assert(listener.bagId, "A slot listener without a bag")] = true
                        end
                    end
                    assert(count == (subscriber and 4 or 3))
                    assert(bags[BAG_BACKPACK] and bags[BAG_BANK] and bags[BAG_SUBSCRIBER_BANK])
                    assert((bags[BAG_VIRTUAL] == true) == subscriber)
                    env.drain()
                    assert(next(env.listeners) == nil)
                end
            end,
        },
        {
            name = "Marker timing compares conditioned unconditioned and absent temporary groups",
            run = function()
                local env = Environment(true)
                env.start()
                env.drain()
                assert(env.scans.filters > 1 and env.scans.markers == env.scans.filters)
                assert(env.scans.unconditioned == env.scans.filters * 2
                    and env.scans.absent == env.scans.filters * 2)
                assert(env.groupCounts.markers == 1 and env.report:find("markers median", 1, true))
                assert(next(env.listeners) == nil)
            end,
        },
        {
            name = "Marker timing aborts when marker state changes without an inventory event",
            run = function()
                local env = Environment(true)
                env.start()
                while not env.scans.markers do env.step() end
                env.marker = true
                env.drain()
                assert(env.report:find("inventory, markers or storage context changed", 1, true))
                assert(next(env.listeners) == nil)
            end,
        },
        {
            name = "Filter timing ends, reports and can start again after a failure at any step",
            run = function()
                local function FailCall(owner, name, failingCall)
                    local original, calls = owner[name], 0
                    owner[name] = function(...)
                        calls = calls + 1
                        if calls == failingCall then error("simulated failure") end
                        return original(...)
                    end
                    return function() return calls end
                end
                local steps = {
                    { "first look at the bags", function() return FailCall(_G, "GetUnitAlliance", 1) end, 1 },
                    { "scan", function() return FailCall(InventoryCompanion, "GetMasterItemList", 2) end, 2 },
                    { "later look at the bags", function() return FailCall(_G, "GetUnitAlliance", 2) end, 2 },
                }
                for _, step in ipairs(steps) do
                    local env = Environment(false)
                    local GetCalls = step[2]()
                    env.start()
                    env.drain()
                    assert(GetCalls() == step[3], step[1] .. ": the comparison must stop at the failure")
                    assert(env.report:find("simulated failure", 1, true), step[1])
                    assert(next(env.listeners) == nil, step[1] .. ": listeners must be removed")
                    env.report = nil
                    env.start()
                    env.drain()
                    assert(env.report:find("no pass/fail timing threshold", 1, true), step[1] .. ": it must start again")

                    -- The chat command has no callback, so its report is recorded.
                    env = Environment(false)
                    InventoryCompanion.DiagnosticLog = {
                        RecordTestReport = function(lines) env.recorded = lines; return { sequence = 1 } end,
                    }
                    LibTimsUtilities.Messages.UserError = function(_, message) error(message) end
                    step[2]()
                    SLASH_COMMANDS["/icfilterperf"]()
                    env.drain()
                    assert(env.recorded[#env.recorded]:find("simulated failure", 1, true), step[1])
                    assert(next(env.listeners) == nil, step[1])
                end
            end,
        },
    }
end
