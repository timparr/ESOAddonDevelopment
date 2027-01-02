-- The steps about the right-click menu: InventoryCompanion's lines come last, also below those that Master Merchant adds late
-- (timparr/Issues#280). Only the last of these steps uses anything up: one cheap food or drink, which Tim uses himself.
local addon = TESTHouseMarkers
local house = addon.House
local menu = {}
addon.Menu = menu

local READ_MS = 100 -- Master Merchant adds its lines in the next frame.
local opened -- What was seen since the step began: { bagId, name, problem }

local function NameAt(bagId, slot)
    return zo_strformat("<<t:1>>", GetItemLinkName(GetItemLink(bagId, slot)))
end

local function IsOwnLine(text)
    return text:find("Tracked Items", 1, true) ~= nil or text:find("%(of %d") ~= nil or text:find("(one stack)", 1, true) ~= nil
end

local function IsMasterMerchantLine(text)
    return text == GetString(MM_STATS_TO_CHAT) or text == GetString(MM_POPUP_ITEM_DATA)
end

-- What is wrong with the menu that is open now, or nil
local function FindProblem()
    local lines, ownCount, masterMerchantCount, lastOther = {}, 0, 0, nil
    for index, line in ipairs(ZO_Menu.items) do
        local text = line.item.isDivider and "-" or line.item.nameLabel:GetText() -- A divider of LibCustomMenu has no text.
        lines[index] = text
        if IsOwnLine(text) then
            ownCount = ownCount + 1
        else
            lastOther = index
            if IsMasterMerchantLine(text) then masterMerchantCount = masterMerchantCount + 1 end
        end
    end
    addon.Log("MENU", opened.bagId, opened.name, table.concat(lines, " / "))
    if ownCount == 0 then return "InventoryCompanion has no lines in the menu of " .. opened.name end
    if masterMerchantCount == 0 then return "Master Merchant has no lines in the menu of " .. opened.name end
    if lastOther > #lines - ownCount then
        return "In the menu of " .. opened.name .. ", '" .. lines[lastOther] .. "' comes below a line of InventoryCompanion"
    end
end

local function ReadMenu(bagId, slot)
    if not addon.openStep or ZO_Menu:IsHidden() then return end
    local earlierProblem = opened and opened.bagId == bagId and opened.problem
    opened = { bagId = bagId, name = NameAt(bagId, slot) }
    opened.problem = FindProblem() or earlierProblem or nil -- One wrong menu is enough to fail the step.
end

function menu.StartListening()
    ZO_PreHook("ZO_InventorySlot_ShowContextMenu", function(slotControl)
        local bagId, slot = ZO_Inventory_GetBagAndIndex(slotControl)
        if bagId and slot then zo_callLater(function() ReadMenu(bagId, slot) end, READ_MS) end
    end)
end

-- The item that comes first by name, as a player's bag shows them. Stacks go first, as they get more lines.
local function FindItem(bagId, GetNextSlot)
    local best, isBestStack
    local slot = GetNextSlot(nil)
    while slot do
        if GetItemId(bagId, slot) ~= 0 and not IsItemStolen(bagId, slot) then
            local name, isStack = NameAt(bagId, slot), GetSlotStackSize(bagId, slot) > 1
            if not best or (isStack and not isBestStack) or (isStack == isBestStack and name < best) then
                best, isBestStack = name, isStack
            end
        end
        slot = GetNextSlot(slot)
    end
    return best
end

local function SlotsOf(bagId)
    local size = GetBagSize(bagId)
    return function(slot)
        local nextSlot = slot and slot + 1 or 0
        return nextSlot < size and nextSlot or nil
    end
end

local function FindBackpackItem() return FindItem(BAG_BACKPACK, SlotsOf(BAG_BACKPACK)) end
local function FindCraftBagItem() return FindItem(BAG_VIRTUAL, GetNextVirtualBagSlotId) end

local function NothingToTry(reason)
    return reason .. " There is nothing to try here. Press Pass to go on."
end

-- A step that asks for one right-click. isBag(bagId) tells whether a menu counts, and describe() says what to do before there
-- is one, or returns false with the reason why nothing can be tried.
local function CreatePart(place, isBag, describe)
    local part = {}
    local skippedBecause

    function part.Begin() opened, skippedBecause = nil, nil end

    function part.Describe()
        if opened and isBag(opened.bagId) then
            if opened.problem then return opened.problem .. ". Press Fail." end
            return "In the menu of " .. opened.name .. ", InventoryCompanion's lines are at the bottom, as they should be. Right-click it"
                .. " again if you want another look.\nPress Pass if the lines stayed where they were while the menu opened, or Fail if you saw them jump."
        end
        local text, reason = describe()
        skippedBecause = reason
        return text or NothingToTry(reason)
    end

    function part.Check()
        if opened and isBag(opened.bagId) then return opened.problem end
        if skippedBecause then
            addon.Log("SKIPPED", place, skippedBecause)
            return nil
        end
        return "No item was right-clicked in " .. place
    end
    return part
end

local WATCH = ". Watch whether the lines in its menu jump while it opens."

menu.backpack = CreatePart("the backpack", function(bagId) return bagId == BAG_BACKPACK end, function()
    local item = FindBackpackItem()
    if not item then return false, "Your backpack is empty." end
    return "Open your backpack and right-click " .. item .. WATCH
end)

menu.craftBag = CreatePart("the craft bag", function(bagId) return bagId == BAG_VIRTUAL end, function()
    local item = FindCraftBagItem()
    if not item then return false, "Your craft bag is empty." end
    return "Open your craft bag and right-click " .. item .. WATCH
end)

menu.chest = CreatePart("a storage chest", IsHouseBankBag, function()
    local missing = addon.FindMissing({})
    if missing then return missing end
    for _, chest in ipairs(house.FindChests()) do
        local item = FindItem(chest.bagId, SlotsOf(chest.bagId))
        if item then
            if not IsBankOpen() then return "Open " .. house.NameOf(chest) .. "." end
            if GetBankingBag() == chest.bagId then return "In " .. house.NameOf(chest) .. ", right-click " .. item .. WATCH end
            return "This isn't " .. house.NameOf(chest) .. ". Close it."
        end
    end
    return false, "Your storage chests are empty."
end)

-- The game's own Use, from a menu whose lines were moved
local use = {}
menu.use = use
local food, usedFrom, errorText

-- The lowest quality first, and then the biggest stack. Nothing better than blue, from the Crown Store, locked or stolen.
local function FindFood()
    local best
    for slot = 0, GetBagSize(BAG_BACKPACK) - 1 do
        local itemType = GetItemType(BAG_BACKPACK, slot)
        if itemType == ITEMTYPE_FOOD or itemType == ITEMTYPE_DRINK then
            local quality, count = GetItemFunctionalQuality(BAG_BACKPACK, slot), GetSlotStackSize(BAG_BACKPACK, slot)
            local isFit = quality <= ITEM_FUNCTIONAL_QUALITY_ARCANE and IsItemUsable(BAG_BACKPACK, slot)
                and GetItemRequiredLevel(BAG_BACKPACK, slot) <= GetUnitLevel("player")
                and GetItemRequiredChampionPoints(BAG_BACKPACK, slot) <= GetUnitEffectiveChampionPoints("player")
                and not IsItemFromCrownStore(BAG_BACKPACK, slot) and not IsItemPlayerLocked(BAG_BACKPACK, slot)
                and not IsItemStolen(BAG_BACKPACK, slot)
            if isFit and (not best or quality < best.quality or (quality == best.quality and count > best.stack)) then
                best = { quality = quality, stack = count, name = NameAt(BAG_BACKPACK, slot),
                    linkName = GetItemLinkName(GetItemLink(BAG_BACKPACK, slot)) }
            end
        end
    end
    if best then best.count = house.CountItems(BAG_BACKPACK)[best.linkName] end
    return best
end

function use.Begin()
    opened, food, usedFrom, errorText = nil, nil, nil, nil
end

function use.Watch()
    food = food or FindFood()
    if not food or usedFrom then return end
    if (house.CountItems(BAG_BACKPACK)[food.linkName] or 0) < food.count then
        usedFrom = opened and opened.name == food.name and "menu" or "elsewhere"
        addon.Log("USED", food.name, usedFrom)
    end
end

-- The game raises this when it refuses one of its own functions to an addon.
function menu.OnLuaError(text)
    if addon.openStep and addon.openStep.part == use then errorText = errorText or text end
end

function use.Describe()
    if not food then
        return NothingToTry("Your backpack has no plain food or drink (up to blue) that you can use.")
    end
    if errorText then return "An error came up: " .. errorText:match("^[^\n]*"):sub(1, 200) .. ". Press Fail." end
    if usedFrom then return "One " .. food.name .. " is gone. Did you eat or drink it, without an error message on the screen?" end
    return "In your backpack, right-click " .. food.name .. " and choose Use. That uses up one of your " .. food.count
        .. ", and it replaces the food or drink that works now."
end

function use.Check()
    if not food then
        addon.Log("SKIPPED", "No food or drink to use")
        return nil
    end
    if errorText then return "An error came up: " .. errorText:match("^[^\n]*") end
    if not usedFrom then return food.name .. " wasn't used" end
    if usedFrom ~= "menu" then return food.name .. " was used without its right-click menu" end
    return opened.problem
end
