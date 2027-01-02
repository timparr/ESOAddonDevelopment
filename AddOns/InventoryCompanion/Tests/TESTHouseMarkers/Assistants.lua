-- Writes down what the game gives for each assistant in the player's own house, whenever something about it changes: its names and
-- the marker's text, and while it walks where its bounds, its position and its marker are. Tim has nothing to do for it.
local addon = TESTHouseMarkers
local house = addon.House

local UPDATE_NAME, LOOK_MS = addon.Name .. "Assistants", 1000
local MOVED_CM, MOST_PLACES = 10, 100 -- Each assistant gets this many lines of places in a visit at most.
local seen -- By collectible ID: { names, x, y, z, boundsX, boundsY, boundsZ, pathState, places }

local function LogNames(thing, known)
    local id, marker = thing.collectibleId, house.FindMarker(thing)
    local names = table.concat({ "nickname '" .. GetCollectibleNickname(id) .. "'", "game's name " .. GetCollectibleName(id),
        "role " .. (InventoryCompanion.AssistantRoles[id] or "unknown"), "label " .. (marker and (marker.text or "no text") or "NO MARKER"),
        "path nodes " .. HousingEditorGetNumPathNodesForFurniture(thing.furnitureId) }, " | ")
    if names == known.names then return end
    known.names = names
    addon.Log("ASSISTANT", id, names)
end

local function LogPlaces(thing, known)
    local x, y, z = HousingEditorGetFurnitureWorldPosition(thing.furnitureId)
    local boundsX, boundsY, boundsZ = house.PositionOf(thing) -- Where its marker belongs
    local pathState = HousingEditorGetFurniturePathState(thing.furnitureId)
    local hasMoved = not known.x or zo_distance3D(x, y, z, known.x, known.y, known.z) > MOVED_CM
        or zo_distance3D(boundsX, boundsY, boundsZ, known.boundsX, known.boundsY, known.boundsZ) > MOVED_CM
    if not hasMoved and pathState == known.pathState or known.places >= MOST_PLACES then return end
    known.x, known.y, known.z, known.boundsX, known.boundsY, known.boundsZ = x, y, z, boundsX, boundsY, boundsZ
    known.pathState, known.places = pathState, known.places + 1
    local marker = house.FindMarker(thing)
    addon.Log("ASSISTANT AT", thing.collectibleId, "path state " .. pathState, string.format("position %d %d %d", x, y, z),
        string.format("bounds %d %d %d", boundsX, boundsY, boundsZ),
        marker and string.format("marker %d %d %d", marker.x, marker.y, marker.z) or "no marker within 3 m of the bounds")
end

local function Look()
    if not house.IsOwn() then return EVENT_MANAGER:UnregisterForUpdate(UPDATE_NAME) end
    for _, thing in ipairs(house.FindThings()) do
        if thing.kind == "assistant" then
            local known = seen[thing.collectibleId] or { places = 0 }
            seen[thing.collectibleId] = known
            LogNames(thing, known)
            LogPlaces(thing, known)
        end
    end
end

function addon.WatchAssistants()
    seen = {}
    EVENT_MANAGER:UnregisterForUpdate(UPDATE_NAME)
    EVENT_MANAGER:RegisterForUpdate(UPDATE_NAME, LOOK_MS, Look)
end
