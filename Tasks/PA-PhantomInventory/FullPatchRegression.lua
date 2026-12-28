BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK, BAG_HOUSE_BANK_ONE = 1, 3, 4, 5
for i, name in ipairs({ "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN" }) do
    _G["BAG_HOUSE_BANK_" .. name] = 5 + i
end
MOUSE_CONTENT_EMPTY, MOUSE_CONTENT_INVENTORY_ITEM = 0, 1

local banking = {
    AddonName = "PAB",
    debugln = function() end,
    println = function() test.printed = test.printed + 1 end,
    KeybindStrip = {
        updateBankKeybindStrip = function() test.keybind = test.keybind + 1 end,
        onBankCloseHideKeybindStrip = function() end,
    },
}
PersonalAssistant = {
    Banking = banking, ProfileManager = { PABanking = {} }, WindowStates = {},
    Constants = { STACKING = { FULL = 1, ONESTACK = 2 } }, MenuFunctions = {},
    HelperFunctions = {
        getFormattedItemLink = function() return "formatted" end,
        getIconExtendedItemLink = function(link) return link end,
        getBagName = tostring,
    },
}
function d(message) test.messages[#test.messages + 1] = message end
function ZO_ShallowTableCopy(original)
    local copy = {}
    for k, v in pairs(original) do copy[k] = v end
    return copy
end
function zo_callLater(callback) test.later[#test.later + 1] = callback end
local function item(bag, slot) return test.bags[bag] and test.bags[bag][slot] end
function GetBagSize() return 8 end
function GetItemId(bag, slot) local x = item(bag, slot); return x and x.id or 0 end
function GetItemLink(bag, slot) local x = item(bag, slot); return x and x.link or "" end
function GetItemUniqueId(bag, slot) local x = item(bag, slot); return x and x.uid end
function Id64ToString(id) return tostring(id) end
function IsItemLinkUnique() return false end
function IsItemFromCrownStore(bag, slot) local x = item(bag, slot); return x and x.crown or false end
function GetSlotStackSize(bag, slot) local x = item(bag, slot); return x and x.count or 0, 200 end
function IsBankOpen() return test.bankOpen end
function IsGuildBankOpen() return test.guild end
function GetBankingBag() return test.bankBag end
function IsESOPlusSubscriber() return true end
function IsHouseBankBag(bag) return bag == BAG_HOUSE_BANK_ONE end
function GetGameTimeMilliseconds() return test.clock end
function GetCursorContentType() return test.cursor end
function GetCursorBagId() return test.cursorBag end
function GetCursorSlotIndex() return test.cursorSlot end
function ClearCursor()
    test.clears = test.clears + 1
    if test.clearFails then return false end
    test.cursor = MOUSE_CONTENT_EMPTY
    return true
end
function FindFirstEmptySlotInBag(bag)
    for slot = 0, 7 do if not item(bag, slot) then return slot end end
end
function IsProtectedFunction() return false end
function RequestMoveItem(...) test.requests[#test.requests + 1] = { ... } end

function CallSecureProtected(name, bag, slot, amount)
    test.calls[#test.calls + 1] = { name, bag, slot, amount }
    if name == "PickupInventoryItem" then
        if test.mode == "pickupReject" then return false, "rejected" end
        test.cursor = MOUSE_CONTENT_INVENTORY_ITEM
        test.cursorBag, test.cursorSlot = bag, test.mode == "pickupOther" and 7 or slot
        if test.closeDuringPickup then banking.OnBankClose() end
        return true
    end
    assert(name == "PlaceInTransfer")
    if test.mode == "placeReject" then return false, "rejected" end
    if test.mode == "placeOther" then test.cursorSlot = 7; return true end
    test.cursor = MOUSE_CONTENT_EMPTY
    test.target = bag
    return true
end
EVENT_MANAGER = {
    RegisterForUpdate = function(_, id, _, callback) test.updates[id] = callback end,
    UnregisterForUpdate = function(_, id) test.updates[id] = nil end,
}

assert(loadfile(assert(EVENT_MANAGER_PATH)))()
assert(loadfile(assert(COMMON_PATH)))()
assert(loadfile(assert(BANKING_PATH)))()
local events = PersonalAssistant.EventManager

local function getUpvalue(fn, name)
    for index = 1, 100 do
        local key, value = debug.getupvalue(fn, index)
        if key == name then return value end
        if not key then break end
    end
    error("missing upvalue: " .. name)
end
local move = getUpvalue(banking.doGenericItemTransactions, "_moveSecureItemsFromTo")
local stack = getUpvalue(banking.doGenericItemTransactions, "_stackInTargetBagAndPopulateNotMovedItemsTable")
local newQueue = getUpvalue(banking.doGenericItemTransactions, "_newTransferQueue")
local function reset()
    test = { bags = { [1] = {}, [3] = {}, [4] = {}, [5] = {} }, updates = {}, later = {},
        calls = {}, requests = {}, messages = {}, printed = 0, keybind = 0, clears = 0,
        cursor = MOUSE_CONTENT_EMPTY, bankOpen = true, bankBag = BAG_BANK, clock = 0 }
    banking.currentBankBag = BAG_BANK
    banking.isBankItemTransferBlocked = true
    banking.pendingCursorTransferUpdate = nil
    PersonalAssistant.WindowStates.isBankClosed = false
    events.clearFunctionQueue("PAB")
end
local function put(bag, slot, uid, count, link, crown)
    test.bags[bag][slot] = { id = 55, uid = uid, count = count or 1, link = link or "writ", crown = crown or false }
end
local function run(bag, slot, uid, amount)
    bag, slot = bag or BAG_BANK, slot or 2
    move({ { bagId = bag, slotIndex = slot, uniqueId = uid or "uid",
        customStackToMove = amount, paStackPlan = newQueue().paStackPlan } }, 1, {})
end
local function callback()
    local _, fn = next(test.updates)
    assert(fn, "missing transfer callback")
    fn()
end
local function queueMarker()
    events.addFunctionToQueue(function() test.advanced = true end, "PAB")
end
local function assertQueueCleared()
    events.executeNextFunctionInQueue("PAB")
    assert(#test.later == 0, "queue should be cleared")
end
local function complete(sourceBag, sourceSlot, targetBag, targetSlot)
    local source = test.bags[sourceBag][sourceSlot]
    local dest = item(targetBag, targetSlot)
    if dest then dest.count = dest.count + source.count
    else test.bags[targetBag][targetSlot] = source end
    test.bags[sourceBag][sourceSlot] = nil
end

-- Full-stack withdrawal confirms the actual destination, not the preselected slot.
reset(); put(BAG_BANK, 2, "uid", 2); queueMarker(); run()
assert(#test.calls == 2 and test.calls[1][1] == "PickupInventoryItem" and test.calls[2][1] == "PlaceInTransfer")
callback(); assert(test.printed == 0 and not test.advanced)
complete(BAG_BANK, 2, BAG_BACKPACK, 6); callback()
assert(test.printed == 1 and #test.later == 1); test.later[1](); assert(test.advanced)

-- A second queued item is not picked up until the first is confirmed.
reset(); put(BAG_BANK, 2, "first"); put(BAG_BANK, 3, "second")
local noStackPlan = newQueue().paStackPlan
move({ { bagId = BAG_BANK, slotIndex = 2, uniqueId = "first", paStackPlan = noStackPlan },
    { bagId = BAG_BANK, slotIndex = 3, uniqueId = "second", paStackPlan = noStackPlan } }, 1, {})
assert(#test.calls == 2); callback(); assert(#test.calls == 2)
complete(BAG_BANK, 2, BAG_BACKPACK, 0); callback()
assert(#test.calls == 4 and test.calls[3][3] == 3)
complete(BAG_BANK, 3, BAG_BACKPACK, 1); callback(); assert(test.printed == 2)

-- Existing matching stacks may be merged; both source and total must agree.
reset(); put(BAG_BANK, 2, "uid", 2); put(BAG_BACKPACK, 4, "other", 3); run()
test.bags[BAG_BANK][2] = nil; callback(); assert(test.printed == 0)
put(BAG_BACKPACK, 4, "other", 5); callback(); assert(test.printed == 1)

-- Deposits can be placed in either normal-bank bag.
reset(); put(BAG_BACKPACK, 2, "uid", 3); run(BAG_BACKPACK)
assert(test.target == BAG_BANK)
complete(BAG_BACKPACK, 2, BAG_SUBSCRIBER_BANK, 5); callback(); assert(test.printed == 1)
reset(); put(BAG_BACKPACK, 2, "uid")
for slot = 0, 7 do put(BAG_BANK, slot, "bank" .. slot, 1, "other") end
run(BAG_BACKPACK)
assert(test.target == BAG_BANK)
complete(BAG_BACKPACK, 2, BAG_SUBSCRIBER_BANK, 5); callback(); assert(test.printed == 1)

-- Partial new-stack moves use cursor placement and verify source identity and both quantities.
reset(); put(BAG_BANK, 2, "uid", 3); run(BAG_BANK, 2, "uid", 2)
assert(#test.calls == 2 and #test.requests == 0 and test.calls[1][4] == 2)
put(BAG_BANK, 2, "different", 1); put(BAG_BACKPACK, 6, "destination", 2)
callback(); assert(test.printed == 0)
put(BAG_BANK, 2, "uid", 1); callback(); assert(test.printed == 1)

-- House bank remains on RequestMoveItem.
reset(); test.bankBag = BAG_HOUSE_BANK_ONE; banking.currentBankBag = BAG_HOUSE_BANK_ONE
put(BAG_HOUSE_BANK_ONE, 2, "uid"); run(BAG_HOUSE_BANK_ONE)
assert(#test.calls == 0 and #test.requests == 1)

-- A busy cursor or stale identity fails before pickup, releases the block and cancels the queue.
reset(); put(BAG_BANK, 2, "uid"); queueMarker(); test.cursor = MOUSE_CONTENT_INVENTORY_ITEM; run()
assert(#test.calls == 0 and test.clears == 0 and not banking.isBankItemTransferBlocked and test.keybind == 1)
assertQueueCleared()
reset(); put(BAG_BANK, 2, "changed"); queueMarker(); run()
assert(#test.calls == 0 and not banking.isBankItemTransferBlocked); assertQueueCleared()

-- A queued full stack must not fall back to RequestMoveItem if its slot is replaced.
reset(); put(BAG_BANK, 2, "original")
local original = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "original", itemInstanceId = 55, stackCount = 1 }
local queued = newQueue()
stack({ original }, {}, 1, queued)
put(BAG_BANK, 2, "replacement", 5); queueMarker(); move(queued, 1, {})
assert(#test.calls == 0 and #test.requests == 0 and not next(test.updates))
assert(not banking.isBankItemTransferBlocked and #test.messages == 1); assertQueueCleared()

-- An amount larger than the current source quantity must abort.
reset(); put(BAG_BANK, 2, "original", 3); original.stackCount = 3
queued = newQueue(); stack({ original }, {}, 1, queued)
put(BAG_BANK, 2, "original", 2); queueMarker(); move(queued, 1, {})
assert(#test.calls == 0 and #test.requests == 0 and not next(test.updates))
assert(not banking.isBankItemTransferBlocked and #test.messages == 1); assertQueueCleared()

-- A replaced item is rejected even when the queued amount was partial.
reset(); put(BAG_BANK, 2, "original", 3)
original.stackCount = 3
queued = newQueue(); stack({ original }, {}, 1, queued, 2)
put(BAG_BANK, 2, "replacement", 5); queueMarker(); move(queued, 1, {})
assert(#test.calls == 0 and #test.requests == 0 and not next(test.updates))
assert(not banking.isBankItemTransferBlocked and #test.messages == 1); assertQueueCleared()

-- Coalesced new stacks use cursor placement for full and partial moves.
for _, intendedFull in ipairs({ true, false }) do
    reset()
    local firstCount = intendedFull and 1 or 2
    put(BAG_BANK, 2, "first", firstCount); put(BAG_BANK, 3, "second")
    local first = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "first", itemInstanceId = 55, stackCount = firstCount }
    local second = { bagId = BAG_BANK, slotIndex = 3, uniqueId = "second", itemInstanceId = 55, stackCount = 1 }
    local override
    if not intendedFull then override = 1 end
    queued = newQueue(); stack({ first, second }, {}, 1, queued, override)
    assert(#queued == 1 and queued[1].customStackToMove == 2 and queued[1].customStackToMoveOriginal == nil)
    put(BAG_BANK, 2, "first", firstCount + 1); test.bags[BAG_BANK][3] = nil; test.requests = {}
    move(queued, 1, {})
    assert(#test.calls == 2 and #test.requests == 0 and test.calls[1][4] == 2)
end

-- The same-bag merge is asynchronous; do not pick up before it settles.
reset(); put(BAG_BANK, 2, "first"); put(BAG_BANK, 3, "second")
local delayedFirst = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "first", itemInstanceId = 55, stackCount = 1 }
local delayedSecond = { bagId = BAG_BANK, slotIndex = 3, uniqueId = "second", itemInstanceId = 55, stackCount = 1 }
queued = newQueue(); stack({ delayedFirst, delayedSecond }, {}, 1, queued); queueMarker()
assert(#queued == 1 and queued[1].customStackToMove == 2 and #test.requests == 1)
move(queued, 1, {})
assert(#test.calls == 0 and next(test.updates) and #test.messages == 0 and banking.isBankItemTransferBlocked)
callback(); assert(#test.calls == 0 and not test.advanced)
put(BAG_BANK, 2, "first", 2); test.bags[BAG_BANK][3] = nil
callback(); assert(#test.calls == 2 and test.calls[1][4] == 2)
complete(BAG_BANK, 2, BAG_BACKPACK, 6); callback()
assert(test.printed == 1 and #test.later == 1); test.later[1](); assert(test.advanced)

-- A partial move must wait even if the current recipient already contains the requested amount.
reset(); put(BAG_BANK, 2, "first", 2); put(BAG_BANK, 3, "second")
delayedFirst.stackCount = 2
queued = newQueue(); stack({ delayedFirst, delayedSecond }, {}, 1, queued, 1)
assert(#queued == 1 and queued[1].customStackToMove == 2)
move(queued, 1, {}); assert(#test.calls == 0 and next(test.updates))
put(BAG_BANK, 2, "first", 3); test.bags[BAG_BANK][3] = nil
callback(); assert(#test.calls == 2 and test.calls[1][4] == 2)

-- An intermediate stack's unchanged count cannot prove its updates have settled.
reset(); put(BAG_BANK, 2, "first", 3); put(BAG_BANK, 3, "second"); put(BAG_BACKPACK, 4, "destination", 199)
delayedFirst.stackCount = 3
local existing = { bagId = BAG_BACKPACK, slotIndex = 4, uniqueId = "destination", itemInstanceId = 55, stackCount = 199 }
queued = newQueue(); stack({ delayedFirst, delayedSecond }, { existing }, 1, queued)
assert(#queued == 1 and queued[1].customStackToMove == 3 and #test.requests == 2)
put(BAG_BACKPACK, 4, "destination", 200); test.bags[BAG_BANK][3] = nil
queueMarker(); move(queued, 1, {})
assert(#test.calls == 0 and not next(test.updates) and banking.isBankItemTransferBlocked)
assert(#test.messages == 1); assertQueueCleared()

-- A transitive merge has the same ambiguity and must not proceed.
reset(); put(BAG_BANK, 2, "first", 199); put(BAG_BANK, 3, "second", 3); put(BAG_BANK, 4, "third")
delayedFirst.stackCount, delayedSecond.stackCount = 199, 3
local delayedThird = { bagId = BAG_BANK, slotIndex = 4, uniqueId = "third", itemInstanceId = 55, stackCount = 1 }
queued = newQueue(); stack({ delayedFirst, delayedSecond, delayedThird }, {}, 1, queued)
assert(#queued == 2 and queued[1].customStackToMove == 200 and queued[2].customStackToMove == 3)
queueMarker(); move(queued, 1, {})
assert(#test.calls == 0 and not next(test.updates) and banking.isBankItemTransferBlocked)
assert(#test.messages == 1); assertQueueCleared()

local function waitForDelayedMerge()
    reset(); put(BAG_BANK, 2, "first"); put(BAG_BANK, 3, "second")
    delayedFirst.stackCount, delayedSecond.stackCount = 1, 1
    local items = newQueue(); stack({ delayedFirst, delayedSecond }, {}, 1, items); queueMarker()
    move(items, 1, {}); assert(next(test.updates) and #test.calls == 0)
end

-- A replaced contributor, timeout, or bank close cancels the wait without a pickup.
waitForDelayedMerge(); put(BAG_BANK, 3, "replacement"); callback()
assert(not next(test.updates) and #test.calls == 0 and banking.isBankItemTransferBlocked)
assert(#test.messages == 1); assertQueueCleared()
reset(); put(BAG_BANK, 2, "first"); put(BAG_BANK, 3, "second")
delayedSecond.uniqueId = nil
queued = newQueue(); stack({ delayedFirst, delayedSecond }, {}, 1, queued); queueMarker(); move(queued, 1, {})
assert(#test.calls == 0 and not next(test.updates) and banking.isBankItemTransferBlocked)
assert(#test.messages == 1); assertQueueCleared(); delayedSecond.uniqueId = "second"
waitForDelayedMerge(); test.clock = 10000; callback()
assert(not next(test.updates) and #test.calls == 0 and banking.isBankItemTransferBlocked)
assert(#test.messages == 1); assertQueueCleared()
waitForDelayedMerge(); local _, staleWait = next(test.updates)
banking.OnBankClose(); assert(not next(test.updates) and not banking.isBankItemTransferBlocked)
assertQueueCleared(); staleWait(); assert(#test.calls == 0)

-- A remainder after filling an existing destination stack uses cursor placement.
for _, intendedFull in ipairs({ true, false }) do
    reset(); put(BAG_BANK, 2, "first", 3); put(BAG_BACKPACK, 4, "destination", 199)
    local first = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "first", itemInstanceId = 55, stackCount = 3 }
    local dest = { bagId = BAG_BACKPACK, slotIndex = 4, uniqueId = "destination", itemInstanceId = 55, stackCount = 199 }
    local override
    if not intendedFull then override = 2 end
    queued = newQueue(); stack({ first }, { dest }, 1, queued, override)
    assert(#queued == 1 and #test.requests == 1 and test.requests[1][3] == BAG_BACKPACK
        and test.requests[1][4] == 4)
    put(BAG_BANK, 2, "first", 2); put(BAG_BACKPACK, 4, "destination", 200); test.requests = {}
    move(queued, 1, {})
    assert(#test.calls == 2 and #test.requests == 0)
end

-- A pending existing-stack fill must settle on both sides before cursor snapshotting.
for _, sourceFirst in ipairs({ true, false }) do
    reset(); put(BAG_BANK, 2, "first", 3); put(BAG_BACKPACK, 4, "destination", 199)
    local first = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "first", itemInstanceId = 55, stackCount = 3 }
    local dest = { bagId = BAG_BACKPACK, slotIndex = 4, uniqueId = "destination", itemInstanceId = 55, stackCount = 199 }
    queued = newQueue(); stack({ first }, { dest }, 1, queued); queueMarker()
    assert(#queued == 1 and #test.requests == 1 and queued[1].customStackToMove == 2)
    move(queued, 1, {})
    assert(#test.calls == 0 and next(test.updates))
    if sourceFirst then put(BAG_BANK, 2, "first", 2) else put(BAG_BACKPACK, 4, "destination", 200) end
    callback(); assert(#test.calls == 0)
    if sourceFirst then put(BAG_BACKPACK, 4, "destination", 200) else put(BAG_BANK, 2, "first", 2) end
    callback(); assert(#test.calls == 2 and test.calls[1][4] == 2)
    complete(BAG_BANK, 2, BAG_BACKPACK, 6); callback()
    assert(#test.later == 1); test.later[1](); assert(test.advanced)
end

-- A later fill of the same destination item must settle before an earlier queued transfer.
for _, sourceFirst in ipairs({ true, false }) do
    reset(); put(BAG_BANK, 2, "first", 1); put(BAG_BANK, 3, "second", 1); put(BAG_BACKPACK, 4, "destination", 199)
    local first = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "first", itemInstanceId = 55, stackCount = 1 }
    local second = { bagId = BAG_BANK, slotIndex = 3, uniqueId = "second", itemInstanceId = 55, stackCount = 1 }
    local dest = { bagId = BAG_BACKPACK, slotIndex = 4, uniqueId = "destination", itemInstanceId = 55, stackCount = 199 }
    queued = newQueue(); stack({ first }, {}, 1, queued); stack({ second }, { dest }, 1, queued)
    assert(#queued == 1 and #test.requests == 1); queueMarker(); move(queued, 1, {})
    assert(#test.calls == 0 and next(test.updates))
    if sourceFirst then test.bags[BAG_BANK][3] = nil else put(BAG_BACKPACK, 4, "destination", 200) end
    callback(); assert(#test.calls == 0)
    if sourceFirst then put(BAG_BACKPACK, 4, "destination", 200) else test.bags[BAG_BANK][3] = nil end
    callback(); assert(#test.calls == 2)
    complete(BAG_BANK, 2, BAG_BACKPACK, 6); callback()
    assert(#test.later == 1); test.later[1](); assert(test.advanced)
end

-- Replacing an existing-stack destination during the wait cancels without a pickup.
reset(); put(BAG_BANK, 2, "first", 3); put(BAG_BACKPACK, 4, "destination", 199)
local fillSource = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "first", itemInstanceId = 55, stackCount = 3 }
local fillTarget = { bagId = BAG_BACKPACK, slotIndex = 4, uniqueId = "destination", itemInstanceId = 55, stackCount = 199 }
queued = newQueue(); stack({ fillSource }, { fillTarget }, 1, queued); queueMarker(); move(queued, 1, {})
put(BAG_BACKPACK, 4, "replacement", 200); callback()
assert(#test.calls == 0 and not next(test.updates) and banking.isBankItemTransferBlocked)
assert(#test.messages == 1); assertQueueCleared()

-- Cyclic stack moves can have unchanged counts before settling and must not be accepted.
reset(); put(BAG_BANK, 2, "first"); put(BAG_BACKPACK, 4, "second"); put(BAG_BANK, 6, "third")
local cycleFirst = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "first", itemInstanceId = 55, stackCount = 1 }
local cycleSecond = { bagId = BAG_BACKPACK, slotIndex = 4, uniqueId = "second", itemInstanceId = 55, stackCount = 1 }
local cycleThird = { bagId = BAG_BANK, slotIndex = 6, uniqueId = "third", itemInstanceId = 55, stackCount = 1 }
queued = newQueue()
stack({ cycleThird }, {}, 1, queued)
stack({ cycleFirst }, { cycleSecond }, 1, queued)
stack({ cycleSecond }, { cycleFirst }, 1, queued)
assert(#queued == 1 and #test.requests == 2); queueMarker(); move(queued, 1, {})
assert(#test.calls == 0 and not next(test.updates) and banking.isBankItemTransferBlocked)
assert(#test.messages == 1 and string.find(test.messages[1], "cyclic", 1, true)); assertQueueCleared()

-- Uncertain pickup or placement remains blocked; another cursor is never cleared.
for _, mode in ipairs({ "pickupReject", "pickupOther", "placeReject", "placeOther" }) do
    reset(); put(BAG_BANK, 2, "uid"); queueMarker(); test.mode = mode; run()
    assert(banking.isBankItemTransferBlocked and test.keybind == 0 and #test.messages == 1)
    assert(test.clears == (mode == "placeReject" and 1 or 0)); assertQueueCleared()
end
reset(); put(BAG_BANK, 2, "uid"); test.mode = "placeReject"; test.clearFails = true; run()
assert(test.clears == 1 and banking.isBankItemTransferBlocked and test.cursor == MOUSE_CONTENT_INVENTORY_ITEM)

-- Timeout and bank close cancel queue/update, without advancing.
reset(); put(BAG_BANK, 2, "uid"); queueMarker(); run(); test.clock = 10000; callback()
assert(banking.isBankItemTransferBlocked and test.printed == 0 and not next(test.updates)); assertQueueCleared()
reset(); put(BAG_BANK, 2, "uid"); queueMarker(); run(); local _, stale = next(test.updates)
banking.OnBankClose(); assert(not next(test.updates) and not banking.isBankItemTransferBlocked)
assertQueueCleared(); stale(); assert(test.printed == 0)
reset(); put(BAG_BANK, 2, "uid"); queueMarker(); test.closeDuringPickup = true; run()
assert(test.clears == 1 and #test.calls == 1 and not next(test.updates)); assertQueueCleared()
reset(); queueMarker(); banking.OnBankClose(); assertQueueCleared()

-- Cancelled delayed queue entries cannot run after a new queue is created.
reset(); queueMarker(); events.executeNextFunctionInQueue("PAB"); local delayed = test.later[1]
events.clearFunctionQueue("PAB"); queueMarker(); delayed(); assert(not test.advanced)
events.executeNextFunctionInQueue("PAB"); test.later[2](); assert(test.advanced)

-- Queued slot identity is copied for both full and one-stack modes.
for _, mode in ipairs({ 1, 2 }) do
    reset(); put(BAG_BANK, 2, "uid")
    local data = { bagId = BAG_BANK, slotIndex = 2, uniqueId = "uid", itemInstanceId = 55, stackCount = 1 }
    local queued = newQueue()
    stack({ data }, {}, mode, queued)
    data.uniqueId = "reused"
    assert(#queued == 1 and queued[1].uniqueId == "uid")
end
print("PASS: cursor transfers, confirmations, unchanged paths, aborts, cancellation and queued snapshots")
