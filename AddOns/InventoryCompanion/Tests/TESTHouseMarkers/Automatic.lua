-- The automatic part. The tester's button runs what can be seen anywhere. The first step in the house runs the rest: markers
-- against furniture, every setting changed and put back, and the time that counting takes.
local addon = TESTHouseMarkers
local house = addon.House
local IC = InventoryCompanion

local COUNTS, MOST_MS = 10, 10
local WATCH_SECONDS = 10
-- Each setting with two values, of which one differs from the player's, and the library's option that it becomes
local NUMBERS = {
    { key = "visibleUpTo", option = "visibleUpTo", values = { 50, 45 } },
    { key = "startFadingAt", option = "startFadingAt", values = { 50, 45 } },
    { key = "showTextWithin", option = "showTextWithin", values = { 50, 45 } },
    { key = "nameSize", option = "textSize", values = { 50, 60 } },
    { key = "depositNumberSize", option = "detailSize", values = { 50, 60 } },
}

local function CheckThat(isTrue, problem)
    if not isTrue then error(problem, 0) end
end

local function CheckMarkers()
    CheckThat(#house.FindProblems() == 0, table.concat(house.FindProblems(), "; "))
end

-- Runs a check with one setting changed, and puts the setting back whatever happens.
local function WithSetting(key, value, check)
    local settings = IC.accountWide.houseMarkers
    local before = settings[key]
    local passed, failure = pcall(function()
        IC.HouseMarkers.ChangeSetting(key, value)
        check()
    end)
    local isRestored, restoreFailure = pcall(IC.HouseMarkers.ChangeSetting, key, before)
    settings[key] = before -- Also when ChangeSetting failed before it saved
    CheckThat(passed, failure)
    CheckThat(isRestored, restoreFailure)
    CheckMarkers()
end

local function OptionsOf(chest)
    return house.FindMarker(chest).set.options
end

local function LogEverything()
    for _, thing in ipairs(house.FindThings()) do
        local marker = house.FindMarker(thing)
        addon.Log("THING", thing.kind, thing.collectibleId, "nickname '" .. GetCollectibleNickname(thing.collectibleId) .. "'",
            "game's name " .. GetCollectibleName(thing.collectibleId), marker and house.DescribeMarker(marker) or "NO MARKER")
    end
end

-- Whether the bounds follow an assistant that walks. Looks once a second for a while.
local function WatchAssistants(secondsLeft)
    local hasAssistant = false
    for _, thing in ipairs(house.FindThings()) do
        if thing.kind == "assistant" then
            hasAssistant = true
            addon.Log("ASSISTANT", house.NameOf(thing), "path nodes " .. HousingEditorGetNumPathNodesForFurniture(thing.furnitureId),
                "path state " .. HousingEditorGetFurniturePathState(thing.furnitureId),
                "bounds", HousingEditorGetFurnitureWorldBounds(thing.furnitureId))
            addon.Log("ASSISTANT POSITION", HousingEditorGetFurnitureWorldPosition(thing.furnitureId))
        end
    end
    if not hasAssistant then return addon.Log("ASSISTANT", "none placed here") end
    if secondsLeft > 0 then zo_callLater(function() WatchAssistants(secondsLeft - 1) end, 1000) end
end

local houseTests = {
    { name = "A marker for each chest, assistant and the vault", run = CheckMarkers },
    { name = "Counting takes " .. MOST_MS .. " ms at most", run = function()
        local chests = house.FindChests()
        local startedAt = GetGameTimeMilliseconds()
        for _ = 1, COUNTS do
            local backpack = IC.ChestMerging.ReadBackpack()
            for _, chest in ipairs(chests) do IC.HouseMarkers.CountDeposits(chest.bagId, backpack) end
        end
        local ms = (GetGameTimeMilliseconds() - startedAt) / COUNTS
        addon.Log("COUNT TIME", ms .. " ms", #chests .. " chests")
        CheckThat(ms <= MOST_MS, "One count took " .. ms .. " ms")
    end },
    { name = "Names and numbers can be turned off", run = function()
        local settings = IC.accountWide.houseMarkers
        for _, key in ipairs({ "showNames", "showDepositNumbers" }) do WithSetting(key, not settings[key], CheckMarkers) end
    end },
    { name = "Pins can be turned off", run = function()
        local chest, wanted = house.FindChests()[1], not IC.accountWide.houseMarkers.showMapPins
        WithSetting("showMapPins", wanted, function()
            CheckThat(OptionsOf(chest).showPins == wanted, "The chests' pins didn't change")
            CheckThat(wanted or not house.FindPin(chest), "A pin stayed on the map")
        end)
    end },
    { name = "Distances and sizes change at once", run = function()
        local chest = house.FindChests()[1]
        for _, number in ipairs(NUMBERS) do
            local value = IC.accountWide.houseMarkers[number.key] == number.values[1] and number.values[2] or number.values[1]
            WithSetting(number.key, value, function()
                CheckThat(OptionsOf(chest)[number.option] == value, number.key .. " didn't change")
            end)
        end
    end },
    { name = "The whole feature can be turned off", run = function()
        WithSetting("enabled", false, function() CheckThat(house.CountMarkers() == 0, "Markers stayed") end)
    end },
}

local anywhereTests = {
    { name = "The library draws markers, and Master Merchant adds its menu lines", run = function()
        CheckThat(LibTimsUtilities.WorldMarkers ~= nil, "LibTimsUtilities has no world markers")
        CheckThat(MasterMerchant ~= nil and GetString(MM_STATS_TO_CHAT) ~= "", "Master Merchant isn't running")
    end },
    { name = "Outside your own house no markers are drawn", run = function()
        CheckThat(house.IsOwn() or house.CountMarkers() == 0, "There are " .. house.CountMarkers() .. " markers")
    end },
}

local function RunAll(tests)
    local passed, failures = 0, {}
    for _, test in ipairs(tests) do
        local isPassed, failure = pcall(test.run)
        if isPassed then passed = passed + 1 else failures[#failures + 1] = test.name .. ": " .. tostring(failure) end
    end
    return passed, #tests, failures
end

function addon.RunUnitTests()
    return RunAll(anywhereTests)
end

-- Needs the player's own house with a chest and the markers turned on. Returns what failed, as texts.
function addon.RunHouseTests()
    LogEverything()
    local passed, total, failures = RunAll(houseTests)
    addon.Log("HOUSE TESTS", passed, total, table.concat(failures, "; "))
    WatchAssistants(WATCH_SECONDS)
    return failures
end
