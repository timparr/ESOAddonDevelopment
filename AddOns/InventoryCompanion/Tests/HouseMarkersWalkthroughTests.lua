-- Tests for TESTHouseMarkers, the walkthrough for the game: its steps and its automatic part with the house of HouseMarkersTests.lua,
-- the real house markers and the Test Project's real guided tests.
local world = HouseMarkersWorld
local Advance, Put = world.Advance, world.Put
EVENT_ADD_ON_LOADED, EVENT_OPEN_BANK, EVENT_LUA_ERROR = "loaded", "bank opened", "lua error"
TEXT_WRAP_MODE_WORD, TOPLEFT = 1, 1

function GetTimeString() return "12:00:00" end
function GetTimeStamp() return 1 end
function d(text) world.GetGame().chat = text end
function GetNumBagFreeSlots(bagId) return world.GetGame().fullBag == bagId and 0 or 5 end
function DoesCurrentMapMatchMapForPlayerLocation() return not world.GetGame().isOtherMap end
function ZO_WorldMap_IsWorldMapShowing() return world.GetGame().isMapOpen == true end
function HousingEditorGetNumPathNodesForFurniture() return 2 end
function HousingEditorGetFurniturePathState() return 1 end
function HousingEditorGetFurnitureWorldPosition() return 1, 2, 3 end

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
        return function() end
    end })
end

local addon, suite

-- The player's own house with two chests, an assistant and the vault, and a review that has started
local function Start()
    world.Start()
    local game = world.GetGame()
    world.Place(world.CHEST, 1000, 2000); world.Place(world.SECOND_CHEST, 3000, 4000)
    world.Place(world.BANKER, 5000, 3000); world.Place(world.VAULT, 7000, 7000)
    TESTHouseMarkers_Diagnostics, TESTHouseMarkers_Log = nil, nil
    TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized = CreateControl(), CreateControl()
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
        if id ~= "unitTests" then TimsPrivateTestSuite.GetGuidedTestState("house").advance("r", id) end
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
local function GoTo(number)
    suite.guidedTestLists.house = { reviewId = "r", passed = number - 1, total = 4, failures = {}, nextStepNumber = number }
    TimsPrivateTestSuite.StartGuidedTestList("house")
end
local function CheckPass() 
    local result = suite.guidedTestLists.house
    local passed = result.passed
    Press("Pass")
    assert(result.passed == passed + 1, result.failures[#result.failures])
end
local function CheckRefusal(reason)
    local failures = suite.guidedTestLists.house.failures
    local count = #failures
    Press("Pass")
    assert(#failures == count + 1 and failures[#failures]:find(reason, 1, true), "Expected '" .. reason .. "', got " .. tostring(failures[#failures]))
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

Add("the automatic part passes, and leaves the settings as they were", function()
    local game = Start()
    local settings = InventoryCompanion.accountWide.houseMarkers
    for _, changed in ipairs({ false, true }) do
        if changed then
            for key, value in pairs({ visibleUpTo = 50, nameSize = 50, showNames = false, showMapPins = false }) do
                InventoryCompanion.HouseMarkers.ChangeSetting(key, value)
            end
        end
        local before = ZO_ShallowTableCopy(settings)
        local passed, total, failures = addon.RunUnitTests()
        assert(passed == total and total == 6, table.concat(failures, "; "))
        assert(LibTimsUtilities.ValuesEqual(settings, before))
        Advance(12000)
    end
    game.houseId = 0
    local passed, _, failures = addon.RunUnitTests()
    assert(passed == 0 and failures[1]:find("Grand Gallery") and game.chat:find("Unit Tests"))
end)

Add("the automatic part notices what is wrong, and puts the settings back even then", function()
    Start()
    local settings = InventoryCompanion.accountWide.houseMarkers
    local before = ZO_ShallowTableCopy(settings)
    local _, marker = FindChestSet()
    marker.text = "Wrong"
    local _, _, failures = addon.RunUnitTests()
    assert(#failures > 0 and failures[1]:find("Storage Chest should be grey, Storage Chest, no number and is grey, Wrong", 1, true), failures[1])
    assert(LibTimsUtilities.ValuesEqual(settings, before))
    marker.text = "Storage Chest"
    local set = FindChestSet()
    local extra = ZO_ShallowTableCopy(marker)
    extra.x = 90000
    set.markers[extra] = true
    _, _, failures = addon.RunUnitTests()
    assert(failures[1]:find("There are 5 markers for 4 things", 1, true), failures[1])
    local ChangeSetting = InventoryCompanion.HouseMarkers.ChangeSetting
    for _, failsAlways in ipairs({ false, true }) do
        InventoryCompanion.HouseMarkers.ChangeSetting = function(key, value)
            if failsAlways and value == before[key] then error("Broken before it saved") end
            settings[key] = value
            if failsAlways or value ~= before[key] then error("Broken") end
            ChangeSetting(key, value)
        end
        _, _, failures = addon.RunUnitTests()
        assert(table.concat(failures):find("Broken", 1, true) and LibTimsUtilities.ValuesEqual(settings, before))
    end
    InventoryCompanion.HouseMarkers.ChangeSetting = ChangeSetting
    InventoryCompanion.HouseMarkers.CountDeposits = function() Advance(20); return 0 end
    _, _, failures = addon.RunUnitTests()
    assert(table.concat(failures):find("One count took", 1, true))
end)

Add("all four steps can be passed in one house, in order", function()
    local game = Start()
    Put(BAG_HOUSE_BANK_TWO, 0, "Ore", 50); Put(BAG_BACKPACK, 0, "Ore", 5); Put(BAG_BACKPACK, 1, "Ore", 6)
    Advance(600)
    TimsPrivateTestSuite.StartGuidedTestList("house")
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
    assert(suite.guidedTestLists.house.passed == 4)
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
    GoTo(3)
    world.PutAway(1)
    Advance(1000)
    Says("Now place it back")
    -- As a reload does: the addon's files run again, and its log comes back from disk.
    addon.AfterList()
    for _, source in ipairs(WalkthroughSources) do
        if source:find("-- What Tim does by hand", 1, true) then assert(loadstring(source, "Steps.lua"))() end
    end
    for number = 1, 4 do
        GoTo(number); Says("Place Storage Chest back where it stood")
    end
    assert(addon.RunUnitTests() == 0)
    GoTo(3)
    world.Place(world.CHEST, 1000, 2000)
    Advance(1500)
    Says("In the housing editor, put ")
    assert(TESTHouseMarkers_Log.chestPutAway == nil)
end)

Add("the marker of a chest gets time to come back, and not for ever", function()
    Start()
    GoTo(3)
    world.PutAway(1)
    Advance(1000)
    world.Place(world.CHEST, 1000, 2000)
    CheckRefusal("before the marker had time")
    GoTo(3)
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
    GoTo(3); CheckRefusal("No chest was put away")
    GoTo(3)
    world.PutAway(1)
    CheckRefusal("The marker stayed")
    world.Place(world.CHEST, 1000, 2000)
    Advance(1000)
    GoTo(3)
    Says("put Maps away")
    world.PutAway(2)
    Advance(1500)
    CheckRefusal("hasn't been placed again")
    world.Place(world.SECOND_CHEST, 3000, 4000)
    Advance(1000)
    GoTo(3)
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
    GoTo(4); CheckRefusal("wasn't opened")
    GoTo(4)
    game.isMapOpen = true
    local _, marker = FindChestSet()
    game.pins[marker] = nil
    CheckRefusal("1 of 2 chests had a pin")
    game.mapSize = 1000 / 0.0025
    GoTo(4); Says("only has the map of the land around it")
    CheckRefusal("no map of its own")
    GoTo(4)
    game.isOtherMap, game.mapSize = true, 20000
    Advance(1000); Says("only has the map of the land around it")
    game.isOtherMap = false
    Advance(1000); Says("Open the map")
end)

function GetHouseMarkersWalkthroughTests() return tests end
