-- What stands in the house and what is drawn there, read without InventoryCompanion's own search, and whether the two agree
TESTHouseMarkers = { Name = "TESTHouseMarkers", Version = "1.0.0" }
local addon = TESTHouseMarkers
local house = {}
addon.House = house

local IC = InventoryCompanion
local sets = LibTimsUtilities.WorldMarkers.Internal.sets
local PIN_TYPE = "LibTimsUtilities_WorldMarkerPin"
local CM_ABOVE = 45
local OWN_MAP_SHARE = 0.01
local GOLD, GREY, LIGHT_BLUE = { 1, 0.75, 0 }, { 0.55, 0.55, 0.55 }, { 0.4, 0.75, 1 }
house.GREY = GREY

function house.IsOwn()
    return GetCurrentZoneHouseId() ~= 0 and IsOwnerOfCurrentHouse()
end

-- { kind = "chest", "assistant" or "vault", collectibleId, furnitureId, bagId for a chest }. None outside an owned house.
function house.FindThings()
    local things = {}
    if not house.IsOwn() then return things end
    local furnitureId = GetNextPlacedHousingFurnitureId(nil)
    while furnitureId do
        local collectibleId = GetCollectibleIdFromFurnitureId(furnitureId)
        local kind, bagId
        if collectibleId ~= 0 then
            for bag = BAG_HOUSE_BANK_ONE, BAG_HOUSE_BANK_TEN do
                if GetCollectibleForBag(bag) == collectibleId then kind, bagId = "chest", bag end
            end
            if collectibleId == GetCollectibleForBag(BAG_FURNITURE_VAULT) then kind = "vault" end
            if GetCollectibleCategoryType(collectibleId) == COLLECTIBLE_CATEGORY_TYPE_ASSISTANT then kind = "assistant" end
        end
        if kind then things[#things + 1] = { kind = kind, collectibleId = collectibleId, furnitureId = furnitureId, bagId = bagId } end
        furnitureId = GetNextPlacedHousingFurnitureId(furnitureId)
    end
    return things
end

function house.FindChests()
    local chests = {}
    for _, thing in ipairs(house.FindThings()) do
        if thing.kind == "chest" then chests[#chests + 1] = thing end
    end
    return chests
end

function house.NameOf(thing)
    local nickname = GetCollectibleNickname(thing.collectibleId)
    if nickname ~= "" then return nickname end
    return thing.kind == "assistant" and IC.AssistantRoles[thing.collectibleId]
        or zo_strformat(SI_COLLECTIBLE_NAME_FORMATTER, GetCollectibleName(thing.collectibleId))
end

function house.PositionOf(thing)
    local minX, _, minZ, maxX, maxY, maxZ = HousingEditorGetFurnitureWorldBounds(thing.furnitureId)
    return (minX + maxX) / 2, maxY + CM_ABOVE, (minZ + maxZ) / 2
end

-- The marker nearest to a place in cm, if there is one within that distance
function house.FindMarkerAt(x, y, z, withinCm)
    local nearest, nearestCm
    for set in pairs(sets) do
        for marker in pairs(set.markers) do
            local cm = zo_distance3D(x, y, z, marker.x, marker.y, marker.z)
            if cm <= withinCm and (not nearest or cm < nearestCm) then nearest, nearestCm = marker, cm end
        end
    end
    return nearest
end

function house.FindMarker(thing)
    local x, y, z = house.PositionOf(thing)
    return house.FindMarkerAt(x, y, z, thing.kind == "assistant" and 300 or 1) -- An assistant may be walking.
end

function house.CountMarkers()
    local count = 0
    for set in pairs(sets) do
        for _ in pairs(set.markers) do count = count + 1 end
    end
    return count
end

local function Describe(color, text, detail)
    local colorName = "another colour"
    for name, known in pairs({ gold = GOLD, grey = GREY, ["light blue"] = LIGHT_BLUE }) do
        if LibTimsUtilities.ValuesEqual(color, known) then colorName = name end
    end
    return colorName .. ", " .. (text or "no name") .. ", " .. (detail or "no number")
end

function house.DescribeMarker(marker)
    return Describe(marker.color, marker.text, marker.detail)
end

-- Everything that is wrong with the markers now, as texts
function house.FindProblems()
    local settings = IC.accountWide.houseMarkers
    local things, problems = house.FindThings(), {}
    local backpack = IC.ChestMerging.ReadBackpack()
    for _, thing in ipairs(things) do
        local name = house.NameOf(thing)
        local marker = house.FindMarker(thing)
        if not marker then
            problems[#problems + 1] = name .. " has no marker above it"
        else
            local color, detail = LIGHT_BLUE, nil
            if thing.kind == "chest" then
                local count = IC.HouseMarkers.CountDeposits(thing.bagId, backpack)
                color = count > 0 and GOLD or GREY
                if count > 0 and settings.showDepositNumbers then detail = count .. (count == 1 and " deposit" or " deposits") end
            end
            local expected, drawn = Describe(color, settings.showNames and name or nil, detail), house.DescribeMarker(marker)
            if expected ~= drawn then problems[#problems + 1] = name .. " should be " .. expected .. " and is " .. drawn end
        end
    end
    local markerCount = house.CountMarkers()
    if markerCount ~= #things then problems[#problems + 1] = "There are " .. markerCount .. " markers for " .. #things .. " things" end
    return problems
end

-- How many of each item a bag holds, by name, as Auto-Merge matches them
function house.CountItems(bagId)
    local counts = {}
    for slot = 0, GetBagSize(bagId) - 1 do
        if GetItemId(bagId, slot) ~= 0 then
            local name = GetItemLinkName(GetItemLink(bagId, slot))
            counts[name] = (counts[name] or 0) + (GetSlotStackSize(bagId, slot))
        end
    end
    return counts
end

-- Whether this house has its own map, as far as the map that is open now tells. Nil when another map is open.
function house.HasOwnMap(chest)
    if not DoesCurrentMapMatchMapForPlayerLocation() then return nil end
    local zoneId = GetUnitRawWorldPosition("player")
    local x, y, z = house.PositionOf(chest)
    x, y, z = zo_round(x), zo_round(y), zo_round(z)
    local mapX, mapY = GetNormalizedWorldPosition(zoneId, x, y, z)
    local otherX, otherY = GetNormalizedWorldPosition(zoneId, x + 1000, y, z)
    return zo_sqrt((otherX - mapX) ^ 2 + (otherY - mapY) ^ 2) >= OWN_MAP_SHARE
end

function house.HasPin(chest)
    local marker = house.FindMarker(chest)
    return marker ~= nil and LibMapPins:FindCustomPin(PIN_TYPE, marker) ~= nil
end
