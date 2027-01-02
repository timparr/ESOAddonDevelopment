-- What Tim does by hand, in the house, and how every step runs. A step has a part: Describe() gives the text for how things stand
-- now, and is asked again twice a second while the step is open; nil leaves the text as it is. Check() returns what is wrong.
-- Optional: Begin() and End() when the step opens and closes, Watch() before each Describe(), and GetSubjects() with controls
-- that the window may not cover. Nothing here moves an item, and only the checks at the start change settings, and put them back.
local addon = TESTHouseMarkers
local house = addon.House
local IC = InventoryCompanion

local LOOK_MS = 500
local MERGE_MS = 1500 -- Auto-Merge has started by then, and its work tells when it has ended.
local MARKER_MS = 2000 -- More than a marker needs to follow a change
local ARRIVAL_MS = 5000 -- By then the markers of a house are there, or something is wrong.
local SETTINGS = { enabled = "Enable House Markers", showNames = "Show Names", showDepositNumbers = "Show Deposit Numbers",
    showMapPins = "Show Map Pins" }

-- The chest that step 3 had put away, if it still is, also after a reload: { houseId, bagId, name, position }
local function GetChestPutAway()
    local chest = TESTHouseMarkers_Log.chestPutAway
    if not chest or not house.IsOwn() or chest.houseId ~= GetCurrentZoneHouseId() then return nil end
    for _, placed in ipairs(house.FindChests()) do
        if placed.bagId == chest.bagId then
            TESTHouseMarkers_Log.chestPutAway = nil
            return nil
        end
    end
    return chest
end

-- What has to be put right before a step or the automatic part makes sense
function addon.FindMissing(settingKeys)
    if not house.IsOwn() then
        return "Go to your Grand Gallery of Tamriel: in Collections, under Housing, choose it and travel to it."
    end
    local chest = GetChestPutAway()
    if chest then return "Place " .. chest.name .. " back where it stood. An earlier run had you put it away." end
    for _, key in ipairs(settingKeys) do
        if not IC.accountWide.houseMarkers[key] then
            return "Turn on " .. SETTINGS[key] .. " in InventoryCompanion's settings, under House Markers."
        end
    end
    if #house.FindChests() == 0 then return "Place a storage chest in this house." end
end

local function Plural(count, singular, plural)
    return count .. " " .. (count == 1 and singular or plural)
end

local function FindChestInBag(bagId)
    for _, chest in ipairs(house.FindChests()) do
        if chest.bagId == bagId then return chest end
    end
end

-- Step 1: looking, after the automatic checks of the house
local look = {}
local readySince, failures

function look.Begin()
    readySince, failures = nil, nil
end

function look.Watch()
    if failures then return end
    if addon.FindMissing({ "enabled" }) then
        readySince = nil
        return
    end
    readySince = readySince or GetGameTimeMilliseconds()
    local waited = GetGameTimeMilliseconds() - readySince
    if waited >= ARRIVAL_MS or waited >= LOOK_MS and #house.FindProblems() == 0 then failures = addon.RunHouseTests() end
end

function look.Describe()
    local missing = addon.FindMissing({ "enabled", "showNames" })
    if missing then return missing end
    if not failures then return "Wait a moment. The house is being checked, and the markers may blink." end
    local counts = { chest = 0, assistant = 0, vault = 0 }
    for _, thing in ipairs(house.FindThings()) do counts[thing.kind] = counts[thing.kind] + 1 end
    return "Walk past your " .. Plural(counts.chest, "storage chest", "storage chests")
        .. (counts.assistant > 0 and ", " .. Plural(counts.assistant, "assistant", "assistants") or "")
        .. (counts.vault > 0 and ", and the furnishing vault" or "")
        .. ". Chests are gold or grey, and the others light blue. The names show from 20 metres, unless you changed that."
        .. " Does each have a marker just above it, with the right name?"
end

local function FindWrongMarkers()
    local missing = addon.FindMissing({ "enabled", "showNames" })
    if missing then return missing end
    local problems = house.FindProblems()
    if #problems > 0 then return table.concat(problems, "; ") end
end

function look.Check()
    local problem = FindWrongMarkers()
    if problem then return problem end
    if not failures then return "The house is still being checked" end
    if #failures > 0 then return table.concat(failures, "; ") end
end

-- Step 2: a chest with deposits is opened
local open = {}
local OPEN_NEEDS = { "enabled", "showNames", "showDepositNumbers" }
local closedChests, opened, suggestion

function open.Begin()
    closedChests, opened, suggestion = {}, nil, nil
end

-- How each chest with deposits is before it is opened: what its marker says and what is in it
local function RememberClosedChests()
    closedChests = {}
    for _, chest in ipairs(house.FindChests()) do
        local marker = house.FindMarker(chest)
        if marker and marker.detail then
            closedChests[chest.bagId] = { bagId = chest.bagId, name = house.NameOf(chest), detail = marker.detail,
                items = house.CountItems(chest.bagId) }
        end
    end
end

local function CountMoved(chest)
    local moved = 0
    for name, count in pairs(house.CountItems(chest.bagId)) do
        if count > (chest.items[name] or 0) then
            moved = moved + 1
            addon.Log("MOVED", name, count - (chest.items[name] or 0))
        end
    end
    return moved
end

function open.Watch()
    if opened and not opened.moved then
        local isDone = GetGameTimeMilliseconds() - opened.at >= MERGE_MS and IC.ChestMerging.GetChestTransferWork() == nil
        if isDone then
            opened.moved = CountMoved(opened)
            addon.Log("OPENED", opened.name, "marker said " .. opened.detail, "moved " .. opened.moved)
        end
    elseif not opened then
        RememberClosedChests()
    end
end

function addon.OnBankOpened(bagId)
    if addon.openStep and addon.openStep.part == open and not opened and closedChests[bagId] then
        opened = closedChests[bagId]
        opened.at = GetGameTimeMilliseconds()
    end
end

local function ItemAt(bagId, slot)
    return GetItemLinkName(GetItemLink(bagId, slot))
end

-- One move that gives a chest something to add, or that makes room for it in a full backpack:
-- { bagId, chest, item, action, name, count }, where count is how many the chest holds before the move
local function CreateSuggestion(chest, bagId, slot, action)
    local name = ItemAt(bagId, slot)
    return { bagId = chest.bagId, chest = house.NameOf(chest), item = zo_strformat("<<t:1>>", name), action = action, name = name,
        count = house.CountItems(chest.bagId)[name] or 0 }
end

local function FindStack(bagId, smallest)
    for slot = 0, GetBagSize(bagId) - 1 do
        if GetItemId(bagId, slot) ~= 0 and GetSlotStackSize(bagId, slot) >= smallest and not IsItemStolen(bagId, slot) then return slot end
    end
end

local function FindSuggestion()
    local chests = house.FindChests()
    local isBackpackFull = GetNumBagFreeSlots(BAG_BACKPACK) == 0
    if not isBackpackFull then
        for _, chest in ipairs(chests) do
            local slot = FindStack(chest.bagId, 2)
            if slot then return CreateSuggestion(chest, chest.bagId, slot, "Withdraw 1") end
        end
    end
    for _, chest in ipairs(chests) do
        if GetNumBagFreeSlots(chest.bagId) > 0 then
            local slot = FindStack(BAG_BACKPACK, 2)
            if slot then return CreateSuggestion(chest, BAG_BACKPACK, slot, "Deposit 1") end
            slot = isBackpackFull and FindStack(BAG_BACKPACK, 1)
            if slot then return CreateSuggestion(chest, BAG_BACKPACK, slot, "Deposit") end
        end
    end
end

-- One action at a time: open the chest, move the item, close the chest
local function DescribeSuggestion()
    if suggestion and suggestion.movedAt and not IsBankOpen() then
        if GetGameTimeMilliseconds() - suggestion.movedAt < MARKER_MS then return "Wait a moment." end
        suggestion = nil
    end
    suggestion = suggestion or FindSuggestion()
    if not suggestion then return "Nothing in your chests or backpack fits this step. Press Fail." end
    if not IsBankOpen() then return "No chest has anything to add yet. Open " .. suggestion.chest .. "." end
    if GetBankingBag() ~= suggestion.bagId then return "This isn't " .. suggestion.chest .. ". Close it." end
    if (house.CountItems(suggestion.bagId)[suggestion.name] or 0) ~= suggestion.count then
        suggestion.movedAt = suggestion.movedAt or GetGameTimeMilliseconds()
        return "Close " .. suggestion.chest .. "."
    end
    return "Right-click " .. suggestion.item .. " and choose " .. suggestion.action .. "."
end

function open.Describe()
    if opened then
        if not opened.moved then return "Auto-Merge is filling " .. opened.name .. ". Wait a moment." end
        if IsBankOpen() then return "Close " .. opened.name .. "." end
        return "The marker of " .. opened.name .. " said " .. opened.detail .. ", and Auto-Merge put in "
            .. Plural(opened.moved, "different item", "different items") .. ". Is its marker grey now, without a number?"
    end
    local missing = addon.FindMissing(OPEN_NEEDS)
    if missing then return missing end
    if not IC.accountWide.autoMergeChests then return "Turn on Auto-Merge Chest Stacks in InventoryCompanion's settings." end
    if not IsBankOpen() then
        for _, chest in ipairs(house.FindChests()) do -- In the order of the house, so that the name doesn't jump about
            local closed = closedChests[chest.bagId]
            if closed then return "Open " .. closed.name .. ". Its marker says " .. closed.detail .. ", which Auto-Merge then puts in." end
        end
    end
    return DescribeSuggestion()
end

function open.Check()
    if not opened then return "No chest with deposits was opened" end
    if not opened.moved then return "Auto-Merge was still busy" end
    local said = tonumber(opened.detail:match("^%d+"))
    if said ~= opened.moved then return "The marker said " .. opened.detail .. ", and " .. opened.moved .. " went in" end
    local chest = FindChestInBag(opened.bagId)
    local marker = chest and house.FindMarker(chest)
    if not marker then return opened.name .. " has no marker" end
    if marker.detail or not LibTimsUtilities.ValuesEqual(marker.color, house.GREY) then
        return "The marker of " .. opened.name .. " is still " .. house.DescribeMarker(marker)
    end
end

-- Step 3: a chest is put away and placed again
local move = {}
local moving

function move.Begin()
    moving = nil
end

function move.Watch()
    if not house.IsOwn() then return end
    if moving and moving.houseId ~= GetCurrentZoneHouseId() then moving = nil end
    if not moving then
        if GetChestPutAway() then return end -- From an earlier run. Describe asks for it first.
        local chest = house.FindChests()[1]
        if not chest then return end
        moving = { houseId = GetCurrentZoneHouseId(), bagId = chest.bagId, name = house.NameOf(chest), position = { house.PositionOf(chest) } }
    end
    local placed = FindChestInBag(moving.bagId)
    moving.isPlaced = placed ~= nil
    moving.hasMarker = placed ~= nil and house.FindMarker(placed) ~= nil
    if placed then
        moving.placedAt = moving.placedAt or GetGameTimeMilliseconds()
    else
        moving.wasAway, moving.placedAt = true, nil
        TESTHouseMarkers_Log.chestPutAway = moving
        local x, y, z = unpack(moving.position)
        if not house.FindMarkerAt(x, y, z, 1) then moving.wasMarkerGone = true end
    end
end

function move.Describe()
    if not moving then return addon.FindMissing({ "enabled", "showNames" }) end
    if not house.IsOwn() then return addon.FindMissing({}) end
    if not moving.wasAway then return "In the housing editor, put " .. moving.name .. " away. What is in it stays in it." end
    if not moving.isPlaced then
        return "The marker of " .. moving.name .. " should be gone. Now place it back where it stood."
    end
    if not moving.hasMarker and GetGameTimeMilliseconds() - moving.placedAt < MARKER_MS then return "Wait a moment." end
    return "Is there a marker above " .. moving.name .. " again?"
end

function move.Check()
    if not moving or not moving.wasAway then return "No chest was put away" end
    if not moving.wasMarkerGone then return "The marker stayed while " .. moving.name .. " was away" end
    if not moving.isPlaced then return moving.name .. " hasn't been placed again" end
    if not moving.hasMarker and GetGameTimeMilliseconds() - moving.placedAt < MARKER_MS then
        return "Pass was pressed before the marker had time to come back"
    end
    return FindWrongMarkers()
end

-- Step 4: the pins
local map = {}
local MAP_NEEDS = { "enabled", "showNames", "showMapPins" }
local houseId, hasOwnMap, pinCount, chestCount

function map.Begin()
    houseId, hasOwnMap, pinCount, chestCount = nil, nil, nil, nil
end

function map.Watch()
    local chests = house.FindChests()
    if houseId ~= GetCurrentZoneHouseId() then
        map.Begin()
        houseId = GetCurrentZoneHouseId()
    end
    if #chests == 0 then return end
    local isOwnMap = house.HasOwnMap(chests[1])
    if isOwnMap == nil then return end -- Another map is open.
    hasOwnMap = isOwnMap
    if not ZO_WorldMap_IsWorldMapShowing() then return end
    pinCount, chestCount = 0, #chests
    for _, chest in ipairs(chests) do
        if house.FindPin(chest) then pinCount = pinCount + 1 end
    end
end

function map.Describe()
    local missing = addon.FindMissing(MAP_NEEDS)
    if missing then return missing end
    if hasOwnMap == false then
        return "This house only has the map of the land around it, which shows no pins. Go to your Grand Gallery of Tamriel."
    end
    local chests = house.FindChests()
    return "Open the map, and point at the pin of " .. house.NameOf(chests[1]) .. ". It is one of "
        .. Plural(#chests, "pin", "pins") .. ", gold or grey like the markers. Is it where the chest stands, and does its name show?"
end

function map.Check()
    local missing = addon.FindMissing(MAP_NEEDS)
    if missing then return missing end
    if hasOwnMap == false then return "This house has no map of its own" end
    if not pinCount then return "The map of this house wasn't opened" end
    if pinCount ~= chestCount then return pinCount .. " of " .. chestCount .. " chests had a pin" end
end

function map.GetSubjects()
    local pins = {}
    for _, chest in ipairs(house.FindChests()) do
        local pin = house.FindPin(chest)
        if pin then pins[#pins + 1] = pin:GetControl() end
    end
    return pins
end

-- What can be done anywhere comes first, the house last.
addon.Lists = {
    { id = "colours", label = "Colours", steps = addon.WorldMarkerSteps },
    { id = "speed", label = "Speed", steps = addon.SpeedSteps },
    { id = "menu", label = "Menu", steps = {
        { text = "Right-click an item in the backpack.", part = addon.Menu.backpack },
        { text = "Right-click an item in the craft bag.", part = addon.Menu.craftBag },
        { text = "Eat or drink something from its menu.", part = addon.Menu.use },
    } },
    { id = "house", label = "House", steps = {
        { text = "Look at the markers.", part = look },
        { text = "Open a chest that has deposits.", part = open },
        { text = "Right-click an item in an open chest.", part = addon.Menu.chest },
        { text = "Put a chest away and place it again.", part = move },
        { text = "Look at the pins on the map.", part = map },
    } },
}


local shownText

local function Look()
    local part = addon.openStep.part
    if part.Watch then part.Watch() end
    local subjects = part.GetSubjects and part.GetSubjects() or {}
    for _, control in ipairs({ ZO_Menu, ZO_PlayerInventory, ZO_CraftBag, ZO_HouseBank }) do subjects[#subjects + 1] = control end
    addon.reviewtests.KeepClearOf(subjects)
    return part.Describe()
end

local function OnUpdate()
    local text = Look()
    if text and text ~= shownText then
        shownText = text
        addon.reviewtests.ShowStepText(text)
    end
end

-- Also when the review ends or begins anew, as Main.lua sees to
function addon.CloseStep()
    EVENT_MANAGER:UnregisterForUpdate(addon.Name)
    local step = addon.openStep
    addon.openStep = nil
    if step and step.part.End then step.part.End() end
end

function addon.BeforeStep(step)
    addon.CloseStep()
    addon.openStep = step
    if step.part.Begin then step.part.Begin() end
    shownText = Look()
    EVENT_MANAGER:RegisterForUpdate(addon.Name, LOOK_MS, OnUpdate)
    return shownText
end

function addon.CheckStep(step)
    if step.part.Watch then step.part.Watch() end
    return step.part.Check()
end

addon.AfterList = addon.CloseStep
