-- Tests for TESTHouseMarkers, the walkthrough for the game: its steps and its automatic part with the house of HouseMarkersTests.lua,
-- the real house markers and the Test Project's real guided tests.
local world = HouseMarkersWorld
local Advance, Put = world.Advance, world.Put
EVENT_ADD_ON_LOADED, EVENT_OPEN_BANK, EVENT_LUA_ERROR, EVENT_PLAYER_DEACTIVATED = "loaded", "bank opened", "lua error", "left"
EVENT_SCREENSHOT_SAVED, DT_MEDIUM = "shot", 1
TEXT_WRAP_MODE_WORD, TOPLEFT, DT_HIGH = 1, 1, 2
ITEMTYPE_FOOD, ITEMTYPE_DRINK, ITEM_FUNCTIONAL_QUALITY_ARCANE = 4, 12, 3
MM_STATS_TO_CHAT, MM_POPUP_ITEM_DATA, MasterMerchant = "MM Price to Chat", "Popup Item Data", {}
SETTING_TYPE_GRAPHICS, GRAPHICS_SETTING_VSYNC = 1, 2

function GetTimeString() return "12:00:00" end
function GetTimeStamp() return 1 end
function d(text) error("Written to the chat: " .. text) end -- All that Tim reads stands in the window.
function GetString(id) return id end
function ZO_PreHook(name, hook)
    local original = _G[name]
    _G[name] = function(...) if not hook(...) then return original(...) end end
end
function ZO_PostHook(owner, name, hook)
    local original = owner[name]
    owner[name] = function(...) original(...); hook(...) end
end

-- What is known about an item for the steps about the menu: { itemType, quality, level, isCrown, isLocked, isUnusable }
local facts
local function FactsAt(bagId, slot) return facts[GetItemLink(bagId, slot)] or {} end
function GetItemType(bagId, slot) return FactsAt(bagId, slot).itemType or 0 end
function GetItemFunctionalQuality(bagId, slot) return FactsAt(bagId, slot).quality or 1 end
function IsItemUsable(bagId, slot) return not FactsAt(bagId, slot).isUnusable end
function GetItemRequiredLevel(bagId, slot) return FactsAt(bagId, slot).level or 1 end
function GetItemRequiredChampionPoints() return 0 end
function GetUnitLevel() return 50 end
function GetUnitEffectiveChampionPoints() return 160 end
function IsItemFromCrownStore(bagId, slot) return FactsAt(bagId, slot).isCrown == true end
function IsItemPlayerLocked(bagId, slot) return FactsAt(bagId, slot).isLocked == true end
function GetNextVirtualBagSlotId(slot)
    local nextSlot
    for other in pairs(world.GetGame().bags[BAG_VIRTUAL] or {}) do
        if (not slot or other > slot) and (not nextSlot or other < nextSlot) then nextSlot = other end
    end
    return nextSlot
end
function ZO_Inventory_GetBagAndIndex(slotControl) return slotControl.bagId, slotControl.slot end

-- The camera for the steps on markers, 5 m behind the player and looking along z
local view
function GuiRender3DPositionToWorldPosition() return view.x, 1100, view.z end
function GetWorldDimensionsOfViewFrustumAtDepth(depth) return depth * 1.6, depth * 0.9 end
function zo_clamp(value, low, high) return math.max(low, math.min(high, value)) end
SCENE_MANAGER = SCENE_MANAGER or {}
function SCENE_MANAGER:IsShowing() return true end
function GetNumBagFreeSlots(bagId) return world.GetGame().fullBag == bagId and 0 or 5 end
function DoesCurrentMapMatchMapForPlayerLocation() return not world.GetGame().isOtherMap end
function ZO_WorldMap_IsWorldMapShowing() return world.GetGame().isMapOpen == true end
function HousingEditorGetNumPathNodesForFurniture() return 2 end
function HousingEditorGetFurniturePathState() return 1 end
function HousingEditorGetFurnitureWorldPosition(id)
    local thing = world.GetGame().furniture[ReadId(id)]
    return thing.walkedTo or thing.x, 1000, thing.z
end

local function CreateControl()
    return setmetatable({ children = {} }, { __index = function(_, name)
        if name == "GetNamedChild" then
            return function(control, child)
                control.children[child] = control.children[child] or CreateControl()
                return control.children[child]
            end
        end
        if name == "SetText" then return function(control, text) control.text = text end end
        if name == "GetText" then return function(control) return control.text end end
        if name == "SetHandler" then return function(control, _, handler) control.handler = handler end end
        if name == "IsControlHidden" then return function() return true end end
        if name == "IsHidden" then return function(control) return control.isHidden == true end end
        -- As in the game: one more child than GetChild gives, for a part that addons may not have
        if name == "GetNumChildren" then
            return function(control)
                local count = 1
                for _ in pairs(control.children) do count = count + 1 end
                return count
            end
        end
        if name == "GetChild" then
            return function(control, index)
                local names = {}
                for child in pairs(control.children) do names[#names + 1] = child end
                table.sort(names, function(one, other) return tostring(one) < tostring(other) end)
                return control.children[names[index - 1]]
            end
        end
        if name == "SetDimensions" then return function(control, width, height) control.width, control.height = width, height end end
        if name == "GetDimensions" then return function(control) return control.width, control.height end end
        if name == "GetWidth" then return function(control) return control.width end end
        if name == "GetHeight" then return function(control) return control.height end end
        if name == "GetLeft" then return function(control) return control.x end end
        if name == "GetTop" then return function(control) return control.y end end
        if name == "GetRight" then return function(control) return control.x + control.width end end
        if name == "GetBottom" then return function(control) return control.y + control.height end end
        if name == "GetScreenRect" then
            return function(control) return control.x, control.y, control.x + control.width, control.y + control.height end
        end
        if name == "SetAnchor" then
            return function(control, _, _, _, x, y) if control.x then control.x, control.y = x, y end end
        end
        if name == "SetDrawTier" then return function(control, tier) control.tier = tier end end
        if name == "Get3DRenderSpaceOrigin" then return function() return 0, 0, 0 end end
        -- Every control has the camera's own turn until it is turned itself.
        if name == "Get3DRenderSpaceOrientation" then return function() return 0, view.yaw, 0 end end
        if name == "Set3DRenderSpaceOrientation" then return function(control, _, yaw) control.yaw = yaw end end
        if name == "Get3DRenderSpaceForward" then return function() return math.sin(view.yaw), 0, math.cos(view.yaw) end end
        if name == "Get3DRenderSpaceRight" then
            return function(control)
                local yaw = rawget(control, "yaw") or view.yaw
                return -math.cos(yaw), 0, math.sin(yaw)
            end
        end
        if name == "Get3DRenderSpaceUp" then return function() return 0, 1, 0 end end
        if name == "GetName" then return function() return "a control" end end
        return function() end
    end })
end

-- A control on the screen
local function CreateWindow(x, y, width, height, isHidden)
    local control = CreateControl()
    control.x, control.y, control.width, control.height, control.isHidden = x, y, width, height, isHidden
    return control
end

local addon, suite, isMouseOnWindow
function MouseIsOver() return isMouseOnWindow end

-- The player's own house with two chests, an assistant and the vault, and a review that has started
local function Start()
    local named = {}
    view = { x = 10000, z = 9500, yaw = 0 }
    WINDOW_MANAGER = {
        CreateTopLevelWindow = function(_, name)
            local window = CreateControl()
            if name then named[name] = window end
            return window
        end,
        CreateControl = function(_, _, parent)
            local control = CreateControl()
            local children = parent.children
            if children then children[string.format("%05d", parent:GetNumChildren())] = control end -- In the order of making
            return control
        end,
    }
    GetControl = function(name) return named[name] end
    world.Start()
    local game = world.GetGame()
    game.pinControl = CreateWindow(300, 100, 20, 20, true)
    world.Place(world.CHEST, 1000, 2000); world.Place(world.SECOND_CHEST, 3000, 4000)
    world.Place(world.BANKER, 5000, 3000); world.Place(world.VAULT, 7000, 7000)
    TESTHouseMarkers_Diagnostics, TESTHouseMarkers_Log, TESTHouseMarkers_Speed = nil, nil, nil
    TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized = CreateControl(), CreateWindow(20, 30, 720, 125)
    facts, isMouseOnWindow = {}, false
    GuiRoot = CreateWindow(0, 0, 1920, 1080)
    ZO_Menu, ZO_PlayerInventory = CreateWindow(0, 0, 200, 300, true), CreateWindow(1300, 100, 565, 800, true)
    ZO_CraftBag, ZO_HouseBank = CreateWindow(1300, 100, 565, 800, true), CreateWindow(1300, 100, 565, 800, true)
    ZO_Menu.items = {}
    ZO_InventorySlot_ShowContextMenu = function() end
    TimsPrivateTestSuite = { SetGuidedMode = function() end, ShowWindow = function() end, SetSelectedTestTarget = function() end, reviewId = "r" }
    assert(loadstring(GuidedTestsSource, "GuidedTests.lua"))()
    TimsPrivateTestSuite.InitializeGuidedTests()
    for _, source in ipairs(WalkthroughSources) do assert(loadstring(source, "TESTHouseMarkers"))() end
    addon = TESTHouseMarkers
    world.Fire(EVENT_ADD_ON_LOADED, "TESTHouseMarkers")
    suite = TESTHouseMarkers_Diagnostics.releaseSuite
    assert(TimsPrivateTestSuite.ValidateGuidedTestEntries(suite.testEntries))
    local context = { provider = addon.reviewtests, entries = suite.testEntries, suite = suite, report = { reviewId = "r", state = "in-progress" } }
    TimsPrivateTestSuite.GetActiveTestContext = function() return context end
    addon.reviewtests.SetRemote({ advanceTestEntry = function(id)
        if id ~= "unitTests" then TimsPrivateTestSuite.GetGuidedTestState(id:match("^[^.]+")).advance("r", id) end
    end })
    addon.reviewtests.beginReviewProgress("r", 1)
    TimsPrivateTestSuite.SetReviewRoundActive(true)
    world.Arrive()
    Advance(1000)
    return game
end

local function Text() return TimsPrivateTestSuiteMinimized:GetNamedChild("Instructions").text end
local function Says(part) assert(Text():find(part, 1, true), "Expected '" .. part .. "' in: " .. Text()); assert(#Text() <= 400, Text()) end
local function Press(button) TimsPrivateTestSuiteMinimized:GetNamedChild(button).handler() end
-- Goes to a step without doing the ones before it
local openList
local function StartList(id)
    openList = id
    TimsPrivateTestSuite.StartGuidedTestList(id)
end
local function GoTo(number, id)
    id = id or "house"
    local total
    for _, list in ipairs(addon.Lists) do if list.id == id then total = #list.steps end end
    suite.guidedTestLists[id] = { reviewId = "r", passed = number - 1, total = total, failures = {}, nextStepNumber = number }
    StartList(id)
end
local function CheckPass()
    local result = suite.guidedTestLists[openList]
    local passed = result.passed
    Press("Pass")
    assert(result.passed == passed + 1, Text())
end
-- Pass doesn't count and the window says why. Fail then goes on, and saves the reason.
local function CheckRefusal(reason)
    local result = suite.guidedTestLists[openList]
    local passed, count = result.passed, #result.failures
    Press("Pass")
    assert(result.passed == passed and #result.failures == count, "It went on")
    Says("This can't pass yet: "); Says(reason); Says("press Fail to go on")
    Press("Fail")
    assert(#result.failures == count + 1 and result.failures[count + 1]:find(reason, 1, true), result.failures[count + 1])
end
-- A right-click on an item: the game's lines, InventoryCompanion's, and Master Merchant's in the next frame
local function RightClick(bagId, slot, lines)
    ZO_Menu.items, ZO_Menu.isHidden = {}, false
    ZO_Menu.x, ZO_Menu.y = 1400, 200
    for index, text in ipairs(lines or { "Use", "-", "Popup Item Data", "MM Price to Chat", "Add to Tracked Items", "Stow 1 (of 5)" }) do
        ZO_Menu.items[index] = { item = text == "-" and { isDivider = true, nameLabel = {} } or { nameLabel = { GetText = function() return text end } } }
    end
    ZO_InventorySlot_ShowContextMenu({ bagId = bagId, slot = slot })
    Advance(600)
    ZO_Menu.isHidden = true
end
local function OpenBank(bagId)
    world.GetGame().openBag = bagId
    InventoryCompanion.OnBankOpened(EVENT_OPEN_BANK, bagId)
    world.Fire(EVENT_OPEN_BANK, bagId)
end
local function CloseBank() world.GetGame().openBag = nil end
local function FindChestSet()
    for set in pairs(LibTimsUtilities.WorldMarkers.Internal.sets) do
        for marker in pairs(set.markers) do
            if marker.x == 1000 and marker.z == 2000 then return set, marker end
        end
    end
end

local tests = {}
local function Add(name, run) tests[#tests + 1] = { name = "House markers walkthrough: " .. name, run = run } end

Add("the button's tests run anywhere, and say what is wrong", function()
    local game = Start()
    for _, houseId in ipairs({ 30, 0 }) do
        game.houseId = houseId
        world.Arrive()
        Advance(1000)
        local passed, total, failures = addon.RunUnitTests()
        assert(passed == 2 and total == 2, table.concat(failures, "; "))
    end
    addon.House.CountMarkers = function() return 3 end
    local _, _, failures = addon.RunUnitTests()
    assert(#failures == 1 and failures[1]:find("There are 3 markers", 1, true), failures[1])
end)

Add("the checks of the house pass, and leave the settings as they were", function()
    Start()
    local settings = InventoryCompanion.accountWide.houseMarkers
    for _, changed in ipairs({ false, true }) do
        if changed then
            for key, value in pairs({ visibleUpTo = 50, nameSize = 50, showNames = false, showMapPins = false }) do
                InventoryCompanion.HouseMarkers.ChangeSetting(key, value)
            end
        end
        local before = ZO_ShallowTableCopy(settings)
        local failures = addon.RunHouseTests()
        assert(#failures == 0, table.concat(failures, "; "))
        assert(LibTimsUtilities.ValuesEqual(settings, before))
        Advance(12000)
    end
end)

Add("the checks of the house notice what is wrong, and puts the settings back even then", function()
    Start()
    local settings = InventoryCompanion.accountWide.houseMarkers
    local before = ZO_ShallowTableCopy(settings)
    local _, marker = FindChestSet()
    marker.text = "Wrong"
    local failures = addon.RunHouseTests()
    assert(#failures > 0 and failures[1]:find("Storage Chest should be grey, Storage Chest, no number and is grey, Wrong", 1, true), failures[1])
    assert(LibTimsUtilities.ValuesEqual(settings, before))
    marker.text = "Storage Chest"
    local set = FindChestSet()
    local extra = ZO_ShallowTableCopy(marker)
    extra.x = 90000
    set.markers[extra] = true
    failures = addon.RunHouseTests()
    assert(failures[1]:find("There are 5 markers for 4 things", 1, true), failures[1])
    local ChangeSetting = InventoryCompanion.HouseMarkers.ChangeSetting
    for _, failsAlways in ipairs({ false, true }) do
        InventoryCompanion.HouseMarkers.ChangeSetting = function(key, value)
            if failsAlways and value == before[key] then error("Broken before it saved") end
            settings[key] = value
            if failsAlways or value ~= before[key] then error("Broken") end
            ChangeSetting(key, value)
        end
        failures = addon.RunHouseTests()
        assert(table.concat(failures):find("Broken", 1, true) and LibTimsUtilities.ValuesEqual(settings, before))
    end
    InventoryCompanion.HouseMarkers.ChangeSetting = ChangeSetting
    InventoryCompanion.HouseMarkers.CountDeposits = function() Advance(20); return 0 end
    failures = addon.RunHouseTests()
    assert(table.concat(failures):find("One count took", 1, true))
end)

Add("all steps of the house can be passed in one house, in order", function()
    local game = Start()
    Put(BAG_HOUSE_BANK_TWO, 0, "Ore", 50); Put(BAG_BACKPACK, 0, "Ore", 5); Put(BAG_BACKPACK, 1, "Ore", 6)
    Advance(600)
    StartList("house")
    Says("Wait a moment. The house is being checked")
    Advance(1100)
    Says("2 storage chests, 1 assistant, and the furnishing vault")
    CheckPass()
    Says("Open Maps. Its marker says 1 deposit")
    OpenBank(BAG_HOUSE_BANK_TWO)
    Advance(600)
    Says("Wait a moment")
    Advance(4000)
    Says("Close Maps.")
    CloseBank()
    Advance(600)
    Says("said 1 deposit, and Auto-Merge put in 1 different item. Is its marker grey now")
    CheckPass()
    Says("Open Maps.")
    OpenBank(BAG_HOUSE_BANK_TWO)
    Advance(600)
    Says("In Maps, right-click Ore. Watch whether")
    RightClick(BAG_HOUSE_BANK_TWO, 0)
    Says("In the menu of Ore, InventoryCompanion's lines are at the bottom")
    CheckPass()
    CloseBank()
    Says("put Storage Chest away")
    world.PutAway(1)
    Advance(1500)
    Says("should be gone. Now place it back where it stood")
    world.Place(world.CHEST, 1010, 2010)
    Advance(1500)
    Says("Is there a marker above Storage Chest again?")
    CheckPass()
    Says("Open the map, and point at the pin of Maps. It is one of 2 pins")
    game.isMapOpen = true
    Advance(600)
    CheckPass()
    assert(suite.guidedTestLists.house.passed == 5)
    assert(game.updates.TESTHouseMarkers == nil, "It goes on looking after the last step")
end)

Add("a step says what is missing first: the house, a setting, a chest, and something to add", function()
    local game = Start()
    game.isOwner = false
    GoTo(1); Says("Grand Gallery of Tamriel")
    CheckRefusal("Grand Gallery of Tamriel")
    Says("Grand Gallery of Tamriel")
    game.isOwner = true
    world.Arrive()
    InventoryCompanion.HouseMarkers.ChangeSetting("showDepositNumbers", false)
    Advance(1000)
    Says("Turn on Show Deposit Numbers")
    InventoryCompanion.HouseMarkers.ChangeSetting("showDepositNumbers", true)
    InventoryCompanion.accountWide.autoMergeChests = false
    Advance(600); Says("Turn on Auto-Merge Chest Stacks")
    InventoryCompanion.accountWide.autoMergeChests = true
    Advance(600); Says("Nothing in your chests or backpack fits")
    Put(BAG_HOUSE_BANK_ONE, 4, "Ore", 20)
    Advance(600)
    GoTo(2); Says("Open Storage Chest."); assert(not Text():find("Withdraw", 1, true))
    OpenBank(BAG_HOUSE_BANK_TWO)
    Advance(600); Says("This isn't Storage Chest. Close it.")
    CloseBank()
    Advance(600); Says("Open Storage Chest.")
    OpenBank(BAG_HOUSE_BANK_ONE)
    Advance(600); Says("Right-click Ore and choose Withdraw 1.")
    Put(BAG_HOUSE_BANK_ONE, 4, "Ore", 19); Put(BAG_BACKPACK, 3, "Ore", 1)
    Advance(600); Says("Close Storage Chest.")
    CloseBank()
    Advance(1000); Says("Open Storage Chest. Its marker says 1 deposit")
    OpenBank(BAG_HOUSE_BANK_ONE)
    Advance(4000); Says("Close Storage Chest.")
    CloseBank()
    Advance(600); Says("put in 1 different item.")
    CheckPass()
end)

Add("with nothing to take out of a chest, a stack of the backpack is named, and a full backpack first gets room", function()
    local game = Start()
    Put(BAG_BACKPACK, 0, "Stolen", 9, true); Put(BAG_BACKPACK, 1, "Ore", 5)
    GoTo(2); Says("Open Storage Chest.")
    OpenBank(BAG_HOUSE_BANK_ONE)
    Advance(600); Says("Right-click Ore and choose Deposit 1.")
    Put(BAG_BACKPACK, 1, "Ore", 4); Put(BAG_HOUSE_BANK_ONE, 0, "Ore", 1)
    Advance(600); Says("Close Storage Chest.")
    CloseBank()
    Advance(1000); Says("Its marker says 1 deposit")

    game = Start()
    game.fullBag = BAG_BACKPACK
    Put(BAG_HOUSE_BANK_ONE, 0, "Ore", 9); Put(BAG_BACKPACK, 0, "Sword", 1)
    GoTo(2)
    OpenBank(BAG_HOUSE_BANK_ONE)
    Advance(600); Says("Right-click Sword and choose Deposit.")
    game.fullBag = nil
    Put(BAG_BACKPACK, 0, "Sword", 0); Put(BAG_HOUSE_BANK_ONE, 1, "Sword", 1)
    Advance(600); Says("Close Storage Chest.")
    CloseBank()
    Advance(3000); Says("Open Storage Chest.")
    OpenBank(BAG_HOUSE_BANK_ONE)
    Advance(600); Says("Right-click Ore and choose Withdraw 1.")
end)

Add("a chest that an earlier run left put away is asked for first, also after a reload", function()
    Start()
    GoTo(4)
    world.PutAway(1)
    Advance(1000)
    Says("Now place it back")
    -- As a reload does: the addon's files run again, and its log comes back from disk.
    addon.AfterList()
    for _, source in ipairs(WalkthroughSources) do
        if source:find("-- What Tim does by hand", 1, true) then assert(loadstring(source, "Steps.lua"))() end
    end
    for number = 1, 5 do
        GoTo(number); Says("Place Storage Chest back where it stood")
    end
    GoTo(4)
    world.Place(world.CHEST, 1000, 2000)
    Advance(1500)
    Says("In the housing editor, put ")
    assert(TESTHouseMarkers_Log.chestPutAway == nil)
end)

Add("the marker of a chest gets time to come back, and not for ever", function()
    Start()
    GoTo(4)
    world.PutAway(1)
    Advance(1000)
    world.Place(world.CHEST, 1000, 2000)
    CheckRefusal("before the marker had time")
    GoTo(4)
    Advance(1000)
    local name = Text():match("put (.+) away")
    world.PutAway(name == "Maps" and 2 or 5)
    Advance(1000)
    InventoryCompanion.HouseMarkers.ChangeSetting("enabled", false)
    world.Place(name == "Maps" and world.SECOND_CHEST or world.CHEST, 1000, 2000)
    Advance(600); Says("Wait a moment.")
    Advance(3000); Says("Is there a marker above " .. name .. " again?")
end)

Add("opening a chest fails the step when nothing was opened, the number was wrong or the marker stays gold", function()
    Start()
    Put(BAG_HOUSE_BANK_ONE, 0, "Ore", 50); Put(BAG_BACKPACK, 0, "Ore", 5)
    Advance(600)
    GoTo(2); CheckRefusal("No chest with deposits was opened")

    GoTo(2)
    local _, marker = FindChestSet()
    marker.detail = "2 deposits"
    Advance(600)
    OpenBank(BAG_HOUSE_BANK_ONE)
    CheckRefusal("Auto-Merge was still busy")
    GoTo(2); CloseBank()
    Put(BAG_BACKPACK, 0, "Ore", 5)
    Advance(600)
    _, marker = FindChestSet()
    marker.detail = "2 deposits"
    Advance(500)
    OpenBank(BAG_HOUSE_BANK_ONE)
    Advance(4000)
    CheckRefusal("The marker said 2 deposits, and 1 went in")

    GoTo(2); CloseBank()
    Put(BAG_BACKPACK, 0, "Ore", 5)
    Advance(1200)
    OpenBank(BAG_HOUSE_BANK_ONE)
    Advance(4000)
    _, marker = FindChestSet()
    marker.color = { 1, 0.75, 0 }
    CheckRefusal("is still gold")
end)

Add("moving a chest fails the step when it wasn't put away, its marker stayed, or it isn't back", function()
    Start()
    GoTo(4); CheckRefusal("No chest was put away")
    GoTo(4)
    world.PutAway(1)
    CheckRefusal("The marker stayed")
    world.Place(world.CHEST, 1000, 2000)
    Advance(1000)
    GoTo(4)
    Says("put Maps away")
    world.PutAway(2)
    Advance(1500)
    CheckRefusal("hasn't been placed again")
    world.Place(world.SECOND_CHEST, 3000, 4000)
    Advance(1000)
    GoTo(4)
    Says("put Storage Chest away")
    world.PutAway(5)
    Advance(1000)
    Says("Now place it back")
    world.GetGame().houseId = 31
    Advance(1000)
    Says("put Maps away")
end)

Add("the map fails the step without its own map, unopened or with a pin missing", function()
    local game = Start()
    GoTo(5); CheckRefusal("wasn't opened")
    GoTo(5)
    game.isMapOpen = true
    local _, marker = FindChestSet()
    game.pins[marker] = nil
    CheckRefusal("1 of 2 chests had a pin")
    game.mapSize = 1000 / 0.0025
    GoTo(5); Says("only has the map of the land around it")
    CheckRefusal("no map of its own")
    GoTo(5)
    game.isOtherMap, game.mapSize = true, 20000
    Advance(1000); Says("only has the map of the land around it")
    game.isOtherMap = false
    Advance(1000); Says("Open the map")
end)

Add("the house's first step waits for the markers, and says what its checks found", function()
    local game = Start()
    game.houseId = 0
    StartList("house"); Says("Grand Gallery of Tamriel")
    game.houseId = 30
    Advance(600); Says("Wait a moment")
    CheckRefusal("still being checked")
    GoTo(1)
    local RunHouseTests = addon.RunHouseTests
    addon.RunHouseTests = function() return { "One count took 20 ms" } end
    world.Arrive()
    Advance(1500); Says("2 storage chests")
    CheckRefusal("One count took 20 ms")
    addon.RunHouseTests = RunHouseTests
end)

Add("the menu steps name an item that is there, and a stack before a single item", function()
    Start()
    Put(BAG_BACKPACK, 0, "Apple", 1); Put(BAG_BACKPACK, 1, "Ore", 5); Put(BAG_BACKPACK, 2, "Bread", 3, true); Put(BAG_BACKPACK, 3, "Iron", 2)
    Put(BAG_VIRTUAL, 4000, "Silk", 900); Put(BAG_VIRTUAL, 70, "Ruby", 4)
    facts.Bread = { itemType = ITEMTYPE_FOOD }
    facts.Apple = { itemType = ITEMTYPE_FOOD }
    StartList("menu"); Says("Open your backpack and right-click Iron. Watch")
    RightClick(BAG_VIRTUAL, 70)
    Says("right-click Iron. Watch")
    RightClick(BAG_BACKPACK, 1)
    Says("In the menu of Ore, InventoryCompanion's lines are at the bottom")
    CheckPass()
    Says("Open your craft bag and right-click Ruby. Watch")
    RightClick(BAG_BACKPACK, 1)
    CheckRefusal("No item was right-clicked in the craft bag")
    GoTo(2, "menu")
    RightClick(BAG_VIRTUAL, 70)
    CheckPass()
    Says("right-click Apple and choose Use. That uses up one of your 1")
    RightClick(BAG_BACKPACK, 0)
    CheckRefusal("Apple wasn't used")
    GoTo(3, "menu")
    RightClick(BAG_BACKPACK, 0)
    Put(BAG_BACKPACK, 0, "Apple", 0)
    Advance(600); Says("One Apple is gone.")
    CheckPass()
    assert(world.GetGame().updates.TESTHouseMarkers == nil)
end)

Add("a menu with lines in the wrong order, or without one of the two addons, can't pass", function()
    Start()
    Put(BAG_BACKPACK, 0, "Ore", 5)
    for reason, lines in pairs({
        ["'MM Price to Chat' comes below"] = { "Use", "Add to Tracked Items", "Stow 1 (of 5)", "Popup Item Data", "MM Price to Chat" },
        ["'Junk' comes below"] = { "Popup Item Data", "Add to Tracked Items", "Junk", "Stow 1 (of 5)" },
        ["InventoryCompanion has no lines"] = { "Use", "Popup Item Data" },
        ["Master Merchant has no lines"] = { "Use", "Remove from Tracked Items" },
    }) do
        GoTo(1, "menu")
        RightClick(BAG_BACKPACK, 0, lines)
        RightClick(BAG_BACKPACK, 0) -- A good menu afterwards doesn't make up for it.
        Says(reason)
        CheckRefusal(reason)
    end
end)

Add("nothing to try passes with its reason, and only plain food is picked", function()
    Start()
    for number, reason in ipairs({ "Your backpack is empty.", "Your craft bag is empty.", "no plain food or drink" }) do
        GoTo(number, "menu"); Says(reason); Says("Press Pass to go on"); CheckPass()
    end
    GoTo(3); Says("Your storage chests are empty."); CheckPass()
    local food = { Gold = { quality = 5 }, Crown = { isCrown = true }, Locked = { isLocked = true }, High = { level = 51 }, Never = { isUnusable = true },
        Blue = { quality = 3 }, Few = { quality = 2 }, Many = { quality = 2 } }
    local slot = 0
    for name, fact in pairs(food) do
        fact.itemType = ITEMTYPE_DRINK
        facts[name], slot = fact, slot + 1
        Put(BAG_BACKPACK, slot, name, name == "Many" and 9 or 8)
    end
    GoTo(3, "menu"); Says("right-click Many and choose Use. That uses up one of your 9")
    for other = 1, slot do
        if GetItemLink(BAG_BACKPACK, other) ~= "Gold" then Put(BAG_BACKPACK, other, "x", 0) end
    end
    GoTo(3, "menu"); Says("no plain food or drink")
end)

Add("using the food fails the step after an error, or without its menu", function()
    Start()
    facts.Apple = { itemType = ITEMTYPE_FOOD }
    Put(BAG_BACKPACK, 0, "Apple", 5)
    GoTo(3, "menu")
    Put(BAG_BACKPACK, 0, "Apple", 4)
    Advance(600)
    CheckRefusal("without its right-click menu")
    GoTo(3, "menu")
    RightClick(BAG_BACKPACK, 0)
    world.Fire(EVENT_LUA_ERROR, "Attempt to access a private function 'UseItem'\nstack traceback")
    Advance(600); Says("private function 'UseItem'. Press Fail.")
    CheckRefusal("private function")
end)

Add("the window makes room for what a step is about, and never under the mouse", function()
    Start()
    local window = TimsPrivateTestSuiteMinimized
    for _, name in ipairs({ "Instructions", "FailureNote", "FailureNoteBackdrop", "Pass", "Fail" }) do
        assert(window:GetNamedChild(name).tier == DT_HIGH, name .. " stays behind the game's windows")
    end
    assert(window.tier == DT_HIGH and window.width == 720 and window.height == 215)
    Put(BAG_BACKPACK, 0, "Ore", 5)
    GoTo(1, "menu")
    ZO_PlayerInventory.isHidden = false
    Advance(600)
    assert(window.x == 20 and window.y == 30, "It moved without need")
    window.x, window.y = 1200, 400
    isMouseOnWindow = true
    Advance(600); assert(window.x == 1200)
    isMouseOnWindow = false
    Advance(600); assert(window.x == 20 and window.y == 20, window.x .. ", " .. window.y)
    -- On the map, the pins of the chests
    local game = world.GetGame()
    GoTo(5)
    game.pinControl.isHidden = false
    Advance(600); assert(window.x == 20 and window.y == 845, window.x .. ", " .. window.y)
end)

Add("the steps on markers run in the window, and clean up whenever one closes", function()
    local game = Start()
    local function CountSets()
        local count = 0
        for _ in pairs(LibTimsUtilities.WorldMarkers.Internal.sets) do count = count + 1 end
        return count
    end
    local before = CountSets()
    local function CheckClean()
        assert(CountSets() == before and game.updates.TESTHouseMarkersDrawing == nil and not game.events["TESTHouseMarkersDrawing shot"], "Something was left")
    end
    StartList("markers")
    Says("A single gold dot")
    CheckRefusal("Walk further round the dot first")
    GoTo(1, "markers")
    for side = 0, 7 do -- Round the dot, which stands 3 m in front of the player
        local angle = (side + 0.5) * math.pi / 4
        view.x, view.z, view.yaw = 10000 + 800 * math.sin(angle), 10300 + 800 * math.cos(angle), angle + math.pi
        Advance(600)
    end
    CheckPass()
    view.x, view.z, view.yaw = 10000, 9500, 0
    Says("Picture 1 of 4")
    local shots = 0
    function TakeScreenshot()
        shots = shots + 1
        zo_callLater(function() world.Fire(EVENT_SCREENSHOT_SAVED, "Screenshots", shots .. ".png") end, 300)
    end
    Advance(30000)
    Says("Done, the 4 pictures are made")
    CheckPass()
    local pictures = TESTHouseMarkers_Speed.pictures
    assert(shots == 4 and #pictures == 4 and pictures[4].fileName == "4.png" and pictures[1].ordersRight == "8 of 8", pictures[1].ordersRight)
    local cvars = { ["MinFrameTime.2"] = "0.01" }
    local vsync = "1"
    function GetCVar(name) return cvars[name] end
    function SetCVar(name, value) cvars[name] = value end
    function GetSetting() return vsync end
    function SetSetting(_, _, value) vsync = value end
    function ApplySettings() end
    function GetUnitZone() return "Somewhere" end
    for _, close in ipairs({ function() Press("Fail") end, function() GoTo(1, "menu") end,
        function() TimsPrivateTestSuite.SetReviewRoundActive(false) end }) do
        for number = 1, 2 do
            GoTo(number, "markers")
            Advance(3600)
            TimsPrivateTestSuite.SetReviewRoundActive(false)
            CheckClean()
            TimsPrivateTestSuite.SetReviewRoundActive(true)
        end
        GoTo(3, "markers"); Says("The speed test starts by itself")
        Advance(6000); Says("Getting ready")
        assert(vsync == "0" and CountSets() == before + 1)
        close()
        assert(vsync == "1" and cvars["MinFrameTime.2"] == "0.01")
        CheckClean()
        TimsPrivateTestSuite.SetReviewRoundActive(true)
    end
end)

Add("assistants are written down when they are placed, renamed and walking, and not otherwise", function()
    local game = Start()
    local function Count(text)
        local count = 0
        for _, line in ipairs(TESTHouseMarkers_Log.lines) do if line:find(text, 1, true) then count = count + 1 end end
        return count
    end
    Advance(5000)
    assert(Count(" ASSISTANT |") == 1 and Count(" ASSISTANT AT |") == 1, "Once for one that stands still")
    assert(Count("nickname '' | game's name Tythis Andromo, the Banker | role Banker | label Banker") == 1)
    local number = world.Place(301, 6000, 6000)
    Advance(3000)
    assert(Count(" ASSISTANT | 301 | nickname 'Nuz' |") > 0 and Count("| label Nuz |") == 1, "One that is placed later")
    -- The position moves and the bounds stay
    game.furniture[number].walkedTo = 6500
    Advance(3000)
    assert(Count("position 6500 1000 6000 | bounds 6000 1145 6000 | marker 6000 1145 6000") == 1)
    -- Both move, and the marker follows
    game.furniture[number].walkedTo, game.furniture[number].x = nil, 7000
    Advance(3000)
    assert(Count("position 7000 1000 6000 | bounds 7000 1145 6000 | marker 7000 1145 6000") == 1)
    for step = 1, 150 do
        game.furniture[number].x = 7000 + step * 20
        Advance(1000)
    end
    assert(Count(" ASSISTANT AT | 301 |") == 100, "No end to the lines")
    game.houseId = 0
    Advance(1100)
    assert(game.updates.TESTHouseMarkersAssistants == nil)
    world.Arrive()
end)

function GetHouseMarkersWalkthroughTests() return tests end
