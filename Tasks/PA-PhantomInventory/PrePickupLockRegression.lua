BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK = 1, 3, 4
MOUSE_CONTENT_EMPTY, MOUSE_CONTENT_INVENTORY_ITEM = 0, 1

local events = {
    clearFunctionQueue = function() test.cleared = test.cleared + 1 end,
    executeNextFunctionInQueue = function() test.next = test.next + 1 end,
}
local banking = {
    AddonName = "PAB",
    debugln = function() end,
    println = function() test.printed = test.printed + 1 end,
    KeybindStrip = { updateBankKeybindStrip = function() test.keybind = test.keybind + 1 end },
}
PersonalAssistant = {
    Banking = banking,
    EventManager = events,
    WindowStates = {},
    Constants = {},
    MenuFunctions = {},
    HelperFunctions = {
        getFormattedItemLink = function() return "item" end,
        getIconExtendedItemLink = function(link) return link end,
        getBagName = tostring,
    },
}

function d(message) test.message = message end
function GetSlotStackSize() return 1, 200 end
function GetItemId() return 55 end
function GetItemLink() return "item" end
function GetItemUniqueId()
    if test.changeGeneration then
        banking.bankCloseGeneration = banking.bankCloseGeneration + 1
        test.changeGeneration = false
    end
    return "uid"
end
function Id64ToString(id) return id end
function GetBagSize() return 0 end
function IsItemFromCrownStore() return false end
function IsBankOpen() return test.bankOpen end
function IsGuildBankOpen() return false end
function GetBankingBag() return BAG_BANK end
function IsESOPlusSubscriber() return true end
function IsHouseBankBag() return false end
function FindFirstEmptySlotInBag() return 5 end
function GetGameTimeMilliseconds() return test.clock end
function GetCursorContentType() return test.cursor end
function GetCursorBagId() return test.cursorBag end
function GetCursorSlotIndex() return test.cursorSlot end
function ClearCursor()
    test.cursorClears = test.cursorClears + 1
    if test.clearFails then return false end
    test.cursor = MOUSE_CONTENT_EMPTY
    return true
end
function CallSecureProtected(name, bagId, slotIndex)
    test.calls = test.calls + 1
    if name == "PickupInventoryItem" then
        if test.mode == "pickupReject" then return false, "rejected" end
        test.cursor = MOUSE_CONTENT_INVENTORY_ITEM
        test.cursorBag = bagId
        test.cursorSlot = test.mode == "otherPickup" and 9 or slotIndex
        return true
    end
    assert(name == "PlaceInTransfer")
    if test.mode == "placeReject" then return false, "rejected" end
    if test.mode == "otherPlace" then test.cursorSlot = 9; return true end
    test.cursor = MOUSE_CONTENT_EMPTY
    return true
end
EVENT_MANAGER = {
    RegisterForUpdate = function(_, _, _, callback) test.update = callback end,
    UnregisterForUpdate = function() test.update = nil end,
}

assert(loadfile(assert(PA_BANKING_COMMON_PATH)))()

local function getUpvalue(fn, name)
    for index = 1, 100 do
        local key, value = debug.getupvalue(fn, index)
        if key == name then return value end
        if not key then break end
    end
    error("missing upvalue: " .. name)
end

local move = getUpvalue(banking.doGenericItemTransactions, "_moveSecureItemsFromTo")
local newQueue = getUpvalue(banking.doGenericItemTransactions, "_newTransferQueue")
local function reset()
    test = {
        cleared = 0, next = 0, printed = 0, keybind = 0, calls = 0, cursorClears = 0,
        cursor = MOUSE_CONTENT_EMPTY, bankOpen = true, clock = 0,
    }
    banking.currentBankBag = BAG_BANK
    banking.isBankItemTransferBlocked = true
    banking.pendingCursorTransferUpdate = nil
    PersonalAssistant.WindowStates.isBankClosed = false
end
local function run(uid)
    move({ { bagId = BAG_BANK, slotIndex = 2, uniqueId = uid or "uid",
        paStackPlan = newQueue().paStackPlan } }, 1, {})
end
local function assertSafeAbort()
    assert(test.calls == 0 and test.cleared == 1 and test.keybind == 1)
    assert(not banking.isBankItemTransferBlocked and test.next == 0)
end
local function assertBlockedAbort()
    assert(test.cleared == 1 and test.keybind == 0)
    assert(banking.isBankItemTransferBlocked and test.next == 0)
end

reset()
test.cursor = MOUSE_CONTENT_INVENTORY_ITEM
test.cursorBag, test.cursorSlot = BAG_BACKPACK, 9
run()
assertSafeAbort()
assert(test.cursorClears == 0)

reset()
run("stale")
assertSafeAbort()

reset()
test.bankOpen = false
run()
assertSafeAbort()

reset()
test.cursor, test.changeGeneration = MOUSE_CONTENT_INVENTORY_ITEM, true
run()
assert(test.cleared == 0 and test.keybind == 0 and banking.isBankItemTransferBlocked)

reset()
test.mode = "pickupReject"
run()
assertBlockedAbort()

reset()
test.mode = "otherPickup"
run()
assertBlockedAbort()
assert(test.cursorClears == 0)

reset()
test.mode = "placeReject"
run()
assertBlockedAbort()
assert(test.cursorClears == 1)

reset()
test.mode, test.clearFails = "placeReject", true
run()
assertBlockedAbort()
assert(test.cursorClears == 1 and test.cursor == MOUSE_CONTENT_INVENTORY_ITEM)

reset()
test.mode = "otherPlace"
run()
assertBlockedAbort()
assert(test.cursorClears == 0)

reset()
run()
test.clock = 10000
assert(test.update)
test.update()
assertBlockedAbort()
assert(test.printed == 0)

print("PASS: 10 pre-pickup, post-pickup, generation and timeout regression cases")
