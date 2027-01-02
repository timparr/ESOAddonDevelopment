-- Tests for Banking/HouseMarkers.lua with the real Auto-Merge and the library's real markers, pins and refresh queue.
-- The runner gives MakeId and ReadId: a furniture ID is "not a number" here, as in the game, so using one as a key fails.
BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK, BAG_VIRTUAL, BAG_GUILDBANK = 1, 2, 6, 5, 3
for index, name in ipairs({ "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN" }) do
    _G["BAG_HOUSE_BANK_" .. name] = 6 + index
end
BAG_FURNITURE_VAULT = 17
COLLECTIBLE_CATEGORY_TYPE_ASSISTANT, COLLECTIBLE_CATEGORY_TYPE_HOUSE_BANK = 1, 2
EVENT_PLAYER_ACTIVATED, EVENT_HOUSING_FURNITURE_PLACED, EVENT_HOUSING_FURNITURE_REMOVED = "arrived", "placed", "removed"
EVENT_HOUSING_FURNITURE_MOVED, EVENT_INVENTORY_SINGLE_SLOT_UPDATE, EVENT_INVENTORY_FULL_UPDATE = "moved", "slot", "all items"
REGISTER_FILTER_BAG_ID = "bag"
MOUSE_CONTENT_EMPTY, MOUSE_CONTENT_INVENTORY_ITEM = 0, 1
CT_CONTROL, CT_TEXTURE, CT_LABEL, CENTER, TOP, BOTTOM, TEXT_ALIGN_CENTER = 1, 2, 3, 4, 5, 6, 7
SPACE_WORLD, DL_BACKGROUND, DEFAULT_SCENE_TRANSITION_TIME, GuiRoot = 1, 0, 200, {}
ZO_MAP_TOOLTIP_MODE = { INFORMATION = 1 }
ZO_ColorDef = { New = function(_, ...) return { ... } end }
SI_COLLECTIBLE_NAME_FORMATTER = "<<1>>"
function zo_strformat(format, text) assert(format == "<<1>>" or format == "<<t:1>>"); return (text:gsub("%^.*", "")) end
zo_sqrt, zo_atan2 = math.sqrt, math.atan2
function zo_round(value) return math.floor(value + 0.5) end
function zo_distance3D(x1, y1, z1, x2, y2, z2) return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2 + (z1 - z2) ^ 2) end
function ZO_ShallowTableCopy(source)
    local copy = {}
    for key, value in pairs(source) do copy[key] = value end
    return copy
end

local GOLD, GREY, BLUE = { 1, 0.75, 0 }, { 0.55, 0.55, 0.55 }, { 0.4, 0.75, 1 }
local PIN_TYPE = "LibTimsUtilities_WorldMarkerPin"
local CHEST, SECOND_CHEST, VAULT, BANKER, RENAMED, UNKNOWN = 4673, 4674, 9000, 267, 301, 99999
local game, this

-- Controls and scenes: only what the library asks of them
local function CreateControl()
    return setmetatable({}, { __index = function(control, name)
        if name == "GetName" then return function() return "camera" end end
        if name == "IsHidden" then return function() return false end end
        if name == "Get3DRenderSpaceOrigin" then return function() return 0, 0, 0 end end
        return function(_, value) rawset(control, "last" .. name, value) end
    end })
end
WINDOW_MANAGER = { CreateControl = CreateControl, CreateTopLevelWindow = CreateControl }
ZO_HUDFadeSceneFragment = { New = function() return {} end }
HUD_SCENE = { AddFragment = function() end, RemoveFragment = function() end }
HUD_UI_SCENE, HOUSING_EDITOR_HUD_SCENE, HOUSING_EDITOR_HUD_UI_SCENE = HUD_SCENE, HUD_SCENE, HUD_SCENE
function Set3DRenderSpaceToCurrentCamera() end
function GetCameraForward() return 0, 0, -1 end
function WorldPositionToGuiRender3DPosition(x, y, z) return x / 100, y / 100, z / 100 end
function GetUnitRawWorldPosition() return game.zoneId, 10000, 1000, 10000 end
function GetNormalizedWorldPosition(_, x, _, z) return x / game.mapSize, z / game.mapSize end
function IsInGamepadPreferredMode() return false end

-- Events, updates and waiting calls, each of which can exist only once
EVENT_MANAGER = {}
function EVENT_MANAGER:RegisterForEvent(name, event, callback)
    assert(event ~= nil and type(callback) == "function")
    local key = name .. " " .. event
    assert(not game.events[key], "registered twice: " .. key)
    game.events[key] = { event = event, callback = callback }
end
function EVENT_MANAGER:AddFilterForEvent(name, event, kind, bagId)
    assert(kind == REGISTER_FILTER_BAG_ID and bagId)
    game.events[name .. " " .. event].bagId = bagId
end
function EVENT_MANAGER:UnregisterForEvent(name, event)
    assert(event ~= nil)
    game.events[name .. " " .. event] = nil
end
function EVENT_MANAGER:RegisterForUpdate(name, ms, callback)
    assert(not game.updates[name], "registered twice: " .. name)
    game.updates[name] = { ms = ms, callback = callback, due = game.now + ms }
end
function EVENT_MANAGER:UnregisterForUpdate(name) game.updates[name] = nil end
function GetGameTimeMilliseconds() return game.now end
function zo_callLater(callback, ms)
    game.lastCall = game.lastCall + 1
    game.calls[game.lastCall] = { callback = callback, due = game.now + ms }
    return game.lastCall
end
function zo_removeCallLater(id) game.calls[id] = nil end

local function Values(source)
    local values = {}
    for key in pairs(source) do values[#values + 1] = key end
    return values
end
local function Advance(ms)
    local ending = game.now + ms
    repeat
        game.now = math.min(game.now + 20, ending)
        for _, id in ipairs(Values(game.calls)) do
            local call = game.calls[id]
            if call and call.due <= game.now then game.calls[id] = nil; call.callback() end
        end
        for _, name in ipairs(Values(game.updates)) do
            local update = game.updates[name]
            if update and update.due <= game.now then update.due = game.now + update.ms; update.callback() end
        end
    until game.now >= ending
end
local function Fire(event, ...)
    for _, key in ipairs(Values(game.events)) do
        local listener = game.events[key]
        if listener and listener.event == event and (not listener.bagId or listener.bagId == (...)) then listener.callback(event, ...) end
    end
end

-- The house: what is placed, by number. An ID is made of the number each time it is asked for.
function GetCurrentZoneHouseId() return game.houseId end
function IsOwnerOfCurrentHouse() return game.isOwner end
function GetNextPlacedHousingFurnitureId(id)
    game.steps = game.steps + 1
    local nextNumber = (id and ReadId(id) or 0) + 1
    while nextNumber <= game.lastFurniture do
        if game.furniture[nextNumber] then return MakeId(nextNumber) end
        nextNumber = nextNumber + 1
    end
end
function GetCollectibleIdFromFurnitureId(id) return game.furniture[ReadId(id)].collectibleId end
function HousingEditorGetFurnitureWorldBounds(id)
    local thing = game.furniture[ReadId(id)]
    assert(thing, "Asked for the position of something that is gone")
    return thing.x - 50, 1000, thing.z - 100, thing.x + 50, 1100, thing.z + 100
end
function GetCollectibleForBag(bagId) return game.collectibleOfBag[bagId] or 0 end
GetCollectibleForHouseBankBag = GetCollectibleForBag
function GetCollectibleNickname(id) return game.nicknames[id] or "" end
function GetCollectibleName(id) return game.names[id] end
function GetCollectibleCategoryType(id) return game.assistants[id] and COLLECTIBLE_CATEGORY_TYPE_ASSISTANT or COLLECTIBLE_CATEGORY_TYPE_HOUSE_BANK end

local function Place(collectibleId, x, z)
    game.lastFurniture = game.lastFurniture + 1
    game.furniture[game.lastFurniture] = { collectibleId = collectibleId, x = x or 10000, z = z or 9000 }
    Fire(EVENT_HOUSING_FURNITURE_PLACED, MakeId(game.lastFurniture), collectibleId)
    return game.lastFurniture
end
local function PutAway(number)
    local collectibleId = game.furniture[number].collectibleId
    game.furniture[number] = nil
    Fire(EVENT_HOUSING_FURNITURE_REMOVED, MakeId(number), collectibleId)
end
local function MoveThing(number, x, z)
    game.furniture[number].x, game.furniture[number].z = x, z
    Fire(EVENT_HOUSING_FURNITURE_MOVED, MakeId(number))
end

-- Bags, with stacks of up to 200
function GetBagSize(bagId) game.bagReads[bagId] = (game.bagReads[bagId] or 0) + 1; return bagId == BAG_BACKPACK and 210 or 60 end
local function Stack(bagId, slot) return game.bags[bagId] and game.bags[bagId][slot] end
function GetItemId(bagId, slot) return Stack(bagId, slot) and 1 or 0 end
function GetItemLink(bagId, slot) return Stack(bagId, slot) and Stack(bagId, slot).name or "" end
function GetItemLinkName(link) return link end
function GetItemLinkIcon() return "" end
function GetSlotStackSize(bagId, slot) return Stack(bagId, slot).count, 200 end
function IsItemStolen(bagId, slot) return Stack(bagId, slot).stolen == true end
function GetItemUniqueId(bagId, slot) return bagId .. ":" .. slot end
function Id64ToString(id) return id end
local function Put(bagId, slot, name, count, stolen)
    game.bags[bagId] = game.bags[bagId] or {}
    game.bags[bagId][slot] = count > 0 and { name = name, count = count, stolen = stolen } or nil
    Fire(EVENT_INVENTORY_SINGLE_SLOT_UPDATE, bagId, slot)
end

-- The game's side of Auto-Merge: fills the stacks that are there
function IsHouseBankBag(bagId) return bagId >= BAG_HOUSE_BANK_ONE and bagId <= BAG_HOUSE_BANK_TEN end
function IsBankOpen() return game.openBag ~= nil end
function IsGuildBankOpen() return false end
function GetBankingBag() return game.openBag end
function GetCursorContentType() return game.cursor and MOUSE_CONTENT_INVENTORY_ITEM or MOUSE_CONTENT_EMPTY end
function GetCursorBagId() return BAG_BACKPACK end
function GetCursorSlotIndex() return game.cursor.slot end
function ClearCursor() game.cursor = nil; return true end
function CallSecureProtected(name, ...)
    local arguments = { ... }
    if name == "PickupInventoryItem" then game.cursor = { slot = arguments[2], count = arguments[3] }; return true end
    assert(name == "PlaceInTransfer")
    local source, left = Stack(BAG_BACKPACK, game.cursor.slot), game.cursor.count
    game.moved[source.name] = true
    for slot, stack in pairs(game.bags[arguments[1]]) do
        local amount = stack.name == source.name and math.min(left, 200 - stack.count) or 0
        if amount > 0 then
            left = left - amount
            Put(arguments[1], slot, stack.name, stack.count + amount)
        end
    end
    assert(left == 0, "Auto-Merge moves more than there is room for")
    Put(BAG_BACKPACK, game.cursor.slot, source.name, source.count - game.cursor.count)
    game.cursor = nil
    return true
end

-- The map: a pin is found again only by its marker.
local function CreateLibMapPins()
    local library = {}
    function library:AddPinType(name, layout, _, look, tooltip)
        _G[name], game.pinLook, game.pinTooltip, game.layout = 77, look, tooltip, layout
        layout()
    end
    function library:CreatePin(_, marker, x, y)
        assert(not game.pins[marker], "A second pin for a marker")
        game.pins[marker] = { x = x, y = y, GetPinTypeAndTag = function() return 77, marker end,
            GetControl = function() return game.pinControl end }
    end
    function library:RemoveCustomPin(_, marker) game.pins[marker] = nil end
    function library:FindCustomPin(_, marker) return game.pins[marker] end
    function library:RefreshPins()
        game.pins = {}
        if game.pinsEnabled then game.layout() end
    end
    return library
end
function ZO_WorldMap_GetPinManager()
    return { SetCustomPinEnabled = function(_, _, enabled) game.pinsEnabled = enabled end }
end

local function Load(withoutPins)
    game = { now = 1000, lastCall = 0, calls = {}, events = {}, updates = {}, furniture = {}, lastFurniture = 0, steps = 0, bags = {},
        bagReads = {}, moved = {}, pins = {}, pinsEnabled = true, mapSize = 20000, zoneId = 1, houseId = 30, isOwner = true,
        collectibleOfBag = { [BAG_HOUSE_BANK_ONE] = CHEST, [BAG_HOUSE_BANK_TWO] = SECOND_CHEST, [BAG_FURNITURE_VAULT] = VAULT },
        names = { [CHEST] = "Storage Chest^n", [SECOND_CHEST] = "Storage Coffer", [VAULT] = "Furnishing Vault", [BANKER] = "Tythis Andromo, the Banker",
            [RENAMED] = "Nuzhimeh, the Merchant", [UNKNOWN] = "Siluruz^f" },
        nicknames = { [SECOND_CHEST] = "Maps", [RENAMED] = "Nuz" }, assistants = { [BANKER] = true, [RENAMED] = true, [UNKNOWN] = true } }
    _G[PIN_TYPE] = nil
    LibMapPins = not withoutPins and CreateLibMapPins() or nil
    assert(loadstring(WorldMarkersSource, "WorldMarkers.lua"))()
    assert(loadstring(WorldMarkerPinsSource, "WorldMarkerPins.lua"))()
    InventoryCompanion = { Name = "InventoryCompanion", LibraryRegistration = {}, SettingsChecks = {} }
    this = InventoryCompanion
    assert(loadstring(HouseMarkersConstantsSource, "Constants.lua"))()
    AddChanges(this)
    this.accountWide = { houseMarkers = ZO_ShallowTableCopy(this.defaultsAccount.houseMarkers), autoMergeChests = true, bankItemDelay = 20 }
    this.ShowAutomaticItemTransfers = function() return true end
    this.ClearPendingCapacityNotifications = function() end
    local function No() return false end
    this.IsGroupItemTransferRunning = No
    this.ItemMenuTransfers, this.GuildBankTransfers = { IsItemMenuTransferRunning = No }, { IsGuildBankTransferRunning = No }
    this.RefreshItemTransfersPanel, this.RefreshItemTransferStatus = function() end, function() end
    assert(loadstring(HouseMarkersSource, "HouseMarkers"))()
end
local function Arrive()
    Fire(EVENT_PLAYER_ACTIVATED)
end
local function Start(withoutPins)
    Load(withoutPins)
    this.HouseMarkers.Initialize()
end

-- What is drawn, by the name of the thing at that place
local function Drawn()
    local drawn, count = {}, 0
    for set in pairs(LibTimsUtilities.WorldMarkers.Internal.sets) do
        for marker in pairs(set.markers) do
            count = count + 1
            drawn[marker.x .. "," .. marker.z] = { text = marker.text, detail = marker.detail, color = marker.color, y = marker.y, marker = marker,
                options = set.options, hasPriority = marker.controls.control.lastSetDrawLevel == 10 }
        end
    end
    return drawn, count
end
local function At(x, z) return (Drawn())[x .. "," .. z] end
local function Same(a, b) return LibTimsUtilities.ValuesEqual(a, b) end
local function CheckMarker(marker, color, text, detail)
    assert(marker, "No marker here")
    assert(Same(marker.color, color), "Wrong colour")
    assert(marker.text == text and marker.detail == detail, tostring(marker.text) .. " / " .. tostring(marker.detail))
    assert(marker.hasPriority == (color == GOLD), "Only gold has priority")
end
local function CountKeys(source) return #Values(source) end

-- All that is registered or waiting, in words
local function Registered()
    local names = {}
    for key, listener in pairs(game.events) do names[#names + 1] = key .. (listener.bagId and " " .. listener.bagId or "") end
    for name in pairs(game.updates) do names[#names + 1] = name end
    for _ in pairs(game.calls) do names[#names + 1] = "waiting" end
    table.sort(names)
    return table.concat(names, "; ")
end
local ONLY_ARRIVING = "InventoryCompanion_HouseMarkers arrived"

local tests = {}
local function Add(name, run) tests[#tests + 1] = { name = "House markers: " .. name, run = run } end

Add("each chest, assistant and the vault in an owned house has its marker, and nothing else has", function()
    for _, withoutPins in ipairs({ false, true }) do
        Start(withoutPins)
        for index = 1, 30 do Place(0, index, 1) end
        Place(CHEST, 1000, 2000); Place(SECOND_CHEST, 1000, 3000); Place(VAULT, 1000, 4000)
        Place(BANKER, 1000, 5000); Place(RENAMED, 1000, 6000); Place(UNKNOWN, 1000, 7000)
        game.names[555] = "A statue"
        Place(555, 1000, 8000)
        Put(BAG_BACKPACK, 0, "Ore", 5); Put(BAG_HOUSE_BANK_TWO, 3, "Ore", 10)
        Arrive()
        for _ = 1, 2 do
            local _, count = Drawn()
            assert(count == 6, count)
            CheckMarker(At(1000, 2000), GREY, "Storage Chest")
            CheckMarker(At(1000, 3000), GOLD, "Maps", "1 deposit")
            CheckMarker(At(1000, 4000), BLUE, "Furnishing Vault")
            CheckMarker(At(1000, 5000), BLUE, "Banker")
            CheckMarker(At(1000, 6000), BLUE, "Nuz")
            CheckMarker(At(1000, 7000), BLUE, "Siluruz")
            assert(At(1000, 2000).y == 1145)
            Advance(1000)
        end
    end
end)

Add("another player's house, the world and the next house never show markers of the last one", function()
    Start()
    Place(CHEST, 1000, 2000)
    game.isOwner = false
    Arrive()
    assert(select(2, Drawn()) == 0 and Registered() == ONLY_ARRIVING)
    game.isOwner = true
    Arrive()
    assert(select(2, Drawn()) == 1)
    game.furniture, game.houseId, game.zoneId = { { collectibleId = BANKER, x = 500, z = 600 } }, 31, 2
    Arrive()
    assert(select(2, Drawn()) == 1)
    CheckMarker(At(500, 600), BLUE, "Banker")
    game.houseId, game.isOwner = 0, false
    Arrive()
    assert(select(2, Drawn()) == 0)
end)

Add("the number is how many different items Auto-Merge then moves, and the marker is grey afterwards", function()
    local cases = {
        { { { "a", 5, true }, { "a", 6 }, { "b", 7 } }, { { "a", 10 }, { "b", 10 } }, 2 },
        { { { "a", 5, true } }, { { "a", 10 } }, 0 },
        { { { "a", 50 }, { "a", 50 } }, { { "a", 150 } }, 1 },
        { { { "a", 30 }, { "a", 30 }, { "a", 30 } }, { { "a", 180 }, { "a", 180 } }, 1 },
        { { { "a", 50 } }, { { "a", 200 } }, 0 },
        { { { "a", 50 }, { "b", 1 }, { "c", 1 }, { "d", 1 } }, { { "a", 200 }, { "a", 199 }, { "b", 1 }, { "c", 3 } }, 3 },
        { { { "a", 1 } }, { { "b", 1 } }, 0 },
        { {}, { { "b", 1 } }, 0 },
    }
    for index, case in ipairs(cases) do
        Start()
        Place(CHEST, 1000, 2000)
        for slot, stack in ipairs(case[1]) do Put(BAG_BACKPACK, slot, unpack(stack)) end
        for slot, stack in ipairs(case[2]) do Put(BAG_HOUSE_BANK_ONE, slot, unpack(stack)) end
        Arrive()
        local expected = case[3]
        local detail = expected > 0 and expected .. (expected == 1 and " deposit" or " deposits") or nil
        CheckMarker(At(1000, 2000), expected > 0 and GOLD or GREY, "Storage Chest", detail)
        game.openBag = BAG_HOUSE_BANK_ONE
        this.OnBankOpened(0, BAG_HOUSE_BANK_ONE)
        Advance(5000)
        assert(CountKeys(game.moved) == expected, "Case " .. index .. " moved " .. CountKeys(game.moved))
        assert(not this.IsSharedTransferWorkRunning())
        CheckMarker(At(1000, 2000), GREY, "Storage Chest")
    end
end)

Add("a change to the backpack or to one chest shows within a second, in every chest that it concerns", function()
    Start()
    Place(CHEST, 1000, 2000); Place(SECOND_CHEST, 1000, 3000)
    Put(BAG_HOUSE_BANK_ONE, 0, "Ore", 1); Put(BAG_HOUSE_BANK_TWO, 0, "Ore", 1); Put(BAG_HOUSE_BANK_TWO, 1, "Silk", 1)
    Arrive()
    Advance(1000)
    Put(BAG_BACKPACK, 9, "Ore", 1)
    Advance(900)
    CheckMarker(At(1000, 2000), GOLD, "Storage Chest", "1 deposit")
    CheckMarker(At(1000, 3000), GOLD, "Maps", "1 deposit")
    Put(BAG_BACKPACK, 8, "Silk", 1)
    Put(BAG_HOUSE_BANK_ONE, 0, "Ore", 200)
    Advance(900)
    CheckMarker(At(1000, 2000), GREY, "Storage Chest")
    CheckMarker(At(1000, 3000), GOLD, "Maps", "2 deposits")
    game.bags[BAG_BACKPACK] = {}
    Fire(EVENT_INVENTORY_FULL_UPDATE)
    Advance(900)
    CheckMarker(At(1000, 3000), GREY, "Maps")
end)

Add("ten chests need one reading of the backpack, many changes one count, and ordinary furniture nothing", function()
    Start()
    for index = 0, 9 do
        local collectibleId = 5000 + index
        game.collectibleOfBag[BAG_HOUSE_BANK_ONE + index], game.names[collectibleId] = collectibleId, "Chest " .. index
        Place(collectibleId, 1000, 1000 + index)
    end
    Arrive()
    Advance(1000)
    game.bagReads, game.steps = {}, 0
    for slot = 1, 50 do Put(BAG_BACKPACK, slot, "Item " .. slot, 1) end
    Advance(1000)
    assert(game.bagReads[BAG_BACKPACK] == 1, game.bagReads[BAG_BACKPACK])
    for bagId = BAG_HOUSE_BANK_ONE, BAG_HOUSE_BANK_TEN do assert(game.bagReads[bagId] == 1) end
    game.bagReads = {}
    for index = 1, 20 do PutAway(Place(0, index, 1)) end
    assert(next(game.calls) == nil)
    Advance(1000)
    assert(next(game.bagReads) == nil and game.steps == 0)
end)

Add("moving, placing and putting away show without a reload, and change no other marker", function()
    Start()
    local chest, other = Place(CHEST, 1000, 2000), Place(SECOND_CHEST, 1000, 3000)
    Arrive()
    Advance(1000)
    local before = At(1000, 3000).marker
    MoveThing(chest, 1500, 2500)
    Advance(600)
    assert(At(1000, 2000) == nil and At(1000, 3000).marker == before)
    CheckMarker(At(1500, 2500), GREY, "Storage Chest")
    Place(BANKER, 700, 700)
    Advance(600)
    CheckMarker(At(700, 700), BLUE, "Banker")
    PutAway(other)
    Advance(600)
    assert(At(1000, 3000) == nil and select(2, Drawn()) == 2)
    PutAway(chest)
    Advance(600)
    assert(select(2, Drawn()) == 1)
    Place(CHEST, 2000, 2000)
    Advance(600)
    CheckMarker(At(2000, 2000), GREY, "Storage Chest")
    -- Everything at once, in whichever order the queue runs it
    MoveThing(game.lastFurniture, 2100, 2100)
    PutAway(game.lastFurniture)
    Put(BAG_BACKPACK, 1, "Ore", 1)
    Advance(600)
    assert(select(2, Drawn()) == 1)
end)

Add("an assistant that walks takes its marker along", function()
    Start()
    local banker = Place(BANKER, 1000, 2000)
    Arrive()
    for step = 1, 5 do
        game.furniture[banker].x = 1000 + step * 30
        Advance(220)
        CheckMarker(At(1000 + step * 30, 2000), BLUE, "Banker")
    end
end)

Add("nothing is registered while the feature is off, and away from an owned house only arriving is", function()
    Load()
    this.accountWide.houseMarkers.enabled = false
    Place(CHEST, 1000, 2000); Place(BANKER, 1000, 3000)
    this.HouseMarkers.Initialize()
    Arrive()
    assert(Registered() == "" and select(2, Drawn()) == 0)

    this.HouseMarkers.ChangeSetting("enabled", true)
    assert(select(2, Drawn()) == 2, "Doesn't show at once")
    Advance(1000)
    local inHouse = Registered()
    for _, part in ipairs({ "arrived", "placed", "removed", "moved", "all items", "slot 1;", "slot 7;", "Follow" }) do
        assert((inHouse .. ";"):find(part, 1, true), part .. " is missing in " .. inHouse)
    end
    assert(not inHouse:find("slot 8") and not inHouse:find("waiting"))

    -- With a count, a move and a rebuild waiting
    Put(BAG_BACKPACK, 1, "Ore", 1); MoveThing(1, 1100, 2000); PutAway(2)
    assert(Registered():find("waiting"))
    this.HouseMarkers.ChangeSetting("enabled", false)
    Advance(20)
    assert(Registered() == "" and select(2, Drawn()) == 0, Registered())

    this.HouseMarkers.ChangeSetting("enabled", true)
    Put(BAG_BACKPACK, 1, "Ore", 2)
    game.houseId = 0
    Arrive()
    Advance(20)
    assert(Registered() == ONLY_ARRIVING and select(2, Drawn()) == 0, Registered())
    this.HouseMarkers.ChangeSetting("enabled", false)
    assert(Registered() == "")
    this.HouseMarkers.ChangeSetting("enabled", true)
    assert(Registered() == ONLY_ARRIVING)
end)

Add("a house without chests listens for no items, and one without assistants follows nothing", function()
    Start()
    Arrive()
    Advance(1000)
    assert(not Registered():find("slot") and not Registered():find("all items") and not Registered():find("Follow"), Registered())
    local banker = Place(BANKER, 1, 1)
    Advance(600)
    assert(Registered():find("Follow") and not Registered():find("slot"))
    Place(CHEST, 2, 2)
    PutAway(banker)
    Advance(600)
    assert(Registered():find("slot 7") and not Registered():find("Follow"))
end)

Add("each setting shows at once, and only what it is for changes", function()
    Start()
    Place(CHEST, 1000, 2000); Place(BANKER, 1000, 3000)
    Put(BAG_BACKPACK, 0, "Ore", 1); Put(BAG_HOUSE_BANK_ONE, 0, "Ore", 1)
    Arrive()
    local expected = { visibleUpTo = 200, startFadingAt = 5, showTextWithin = 20, textSize = 100, detailSize = 100, growth = 50, minMapShare = 0.01 }
    local function CheckOptions(showPins)
        for z, pins in pairs({ [2000] = showPins, [3000] = false }) do
            expected.showPins = pins
            assert(Same(At(1000, z).options, expected))
        end
    end
    CheckOptions(true)
    for key, option in pairs({ visibleUpTo = "visibleUpTo", startFadingAt = "startFadingAt", showTextWithin = "showTextWithin",
        nameSize = "textSize", depositNumberSize = "detailSize" }) do
        expected[option] = 50
        this.HouseMarkers.ChangeSetting(key, 50)
        CheckOptions(true)
        assert(this.accountWide.houseMarkers[key] == 50)
    end
    this.HouseMarkers.ChangeSetting("showMapPins", false)
    CheckOptions(false)

    this.HouseMarkers.ChangeSetting("showNames", false)
    CheckMarker(At(1000, 2000), GOLD, nil, "1 deposit")
    CheckMarker(At(1000, 3000), BLUE, nil)
    this.HouseMarkers.ChangeSetting("showDepositNumbers", false)
    CheckMarker(At(1000, 2000), GOLD)
    this.HouseMarkers.ChangeSetting("showNames", true)
    CheckMarker(At(1000, 2000), GOLD, "Storage Chest")
    Put(BAG_BACKPACK, 0, "Ore", 0)
    Advance(600)
    CheckMarker(At(1000, 2000), GREY, "Storage Chest")
    assert(not pcall(this.HouseMarkers.ChangeSetting, "nothing", 1) and not pcall(this.HouseMarkers.ChangeSetting, "nameSize", "1"))
end)

Add("settings can change with the feature off or away from a house, and the Defaults button works everywhere", function()
    for _, place in ipairs({ "house", "away" }) do
        for _, enabled in ipairs({ true, false }) do
            Load()
            local settings = this.accountWide.houseMarkers
            settings.enabled = enabled
            Place(CHEST, 1000, 2000)
            if place == "away" then game.houseId = 0 end
            this.HouseMarkers.Initialize()
            Arrive()
            for _, key in ipairs({ "showMapPins", "showNames", "showDepositNumbers" }) do this.HouseMarkers.ChangeSetting(key, false) end
            for _, key in ipairs({ "visibleUpTo", "startFadingAt", "showTextWithin", "nameSize", "depositNumberSize" }) do
                this.HouseMarkers.ChangeSetting(key, 50)
            end
            assert(settings.nameSize == 50 and select(2, Drawn()) == (place == "house" and enabled and 1 or 0))
            for _ = 1, 2 do
                for key, value in pairs(this.defaultsAccount.houseMarkers) do this.HouseMarkers.ChangeSetting(key, value) end
            end
            assert(Same(settings, this.defaultsAccount.houseMarkers))
            assert(select(2, Drawn()) == (place == "house" and 1 or 0))
        end
    end
end)

Add("nothing that was put away is asked for its position, whether it is followed or an update was waiting", function()
    Start()
    Place(CHEST, 1000, 2000)
    Place(BANKER, 1000, 3000)
    Arrive()
    Advance(1000)
    MoveThing(1, 1100, 2000)
    PutAway(2)
    Advance(1000)
    assert(select(2, Drawn()) == 1 and At(1100, 2000) and not game.updates.InventoryCompanion_HouseMarkersFollow)
end)

Add("only chests have pins, in their colour and with their text, and none on a map of the whole zone", function()
    Start()
    Place(CHEST, 1000, 2000); Place(SECOND_CHEST, 3000, 4000); Place(BANKER, 1000, 3000); Place(VAULT, 5, 5)
    Put(BAG_BACKPACK, 0, "Ore", 1); Put(BAG_HOUSE_BANK_ONE, 0, "Ore", 1)
    Arrive()
    Advance(1000)
    assert(CountKeys(game.pins) == 2)
    for marker, pin in pairs(game.pins) do
        assert(pin.x == marker.x / 20000 and pin.y == marker.z / 20000)
        assert(Same(game.pinLook.tint(pin), { marker.color[1], marker.color[2], marker.color[3], 1 }))
        assert(Same(marker.color, marker.x == 1000 and GOLD or GREY))
    end
    this.HouseMarkers.ChangeSetting("showMapPins", false)
    assert(next(game.pins) == nil)
    this.HouseMarkers.ChangeSetting("showMapPins", true)
    assert(CountKeys(game.pins) == 2)
    this.HouseMarkers.ChangeSetting("enabled", false)
    assert(next(game.pins) == nil)

    Start()
    game.mapSize = 1000 / 0.0025
    Place(CHEST, 1000, 2000)
    Arrive()
    Advance(1000)
    assert(select(2, Drawn()) == 1 and next(game.pins) == nil)
end)

-- The same house, for the tests of the walkthrough
HouseMarkersWorld = { Start = Start, Arrive = Arrive, Advance = Advance, Fire = Fire, Place = Place, PutAway = PutAway, Put = Put,
    GetGame = function() return game end, CHEST = CHEST, SECOND_CHEST = SECOND_CHEST, VAULT = VAULT, BANKER = BANKER }

function GetHouseMarkersTests() return tests end
