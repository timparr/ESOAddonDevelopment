-- Offline tests, run by Run-FlobotsBlameGameTests.py. It loads this file, then the addon, then calls RunTests.
-- The death events are made up. Only the game can show that it sends them this way.

EVENT_ADD_ON_LOADED = 1
EVENT_UNIT_DEATH_STATE_CHANGED = 2
REGISTER_FILTER_UNIT_TAG = 10
REGISTER_FILTER_UNIT_TAG_PREFIX = 11
SI_UNIT_NAME = "<<1>>"
CSA_CATEGORY_SMALL_TEXT = 1
CENTER_SCREEN_ANNOUNCE_TYPE_DISPLAY_ANNOUNCEMENT = 1
SOUNDS = { NONE = 0 }

local units = {}          -- unit tag -> name; two tags of the same unit have the same name
local groupTags = {}
local chat, alerts = {}, {}

function GetGroupSize() return #groupTags end
function GetGroupUnitTagByIndex(index) return groupTags[index] end
function DoesUnitExist(unitTag) return units[unitTag] ~= nil end
function GetUnitName(unitTag) return units[unitTag] or "" end
function AreUnitsEqual(first, second) return units[first] ~= nil and units[first] == units[second] end
function IsGroupCompanionUnitTag(unitTag) return unitTag:find("^group%d+companion$") ~= nil end
function GetTimeStamp() return 1700000000 end
function GetGameTimeMilliseconds() return 0 end
function ZO_CreateStringId() end
function zo_strformat(format, text) return (format:gsub("<<1>>", function() return text end)) end
function d(message) chat[#chat + 1] = message end

CENTER_SCREEN_ANNOUNCE = {}
function CENTER_SCREEN_ANNOUNCE:CreateMessageParams()
    local params = {}
    function params:SetText(text) self.text = text end
    function params:SetCSAType() end
    function params:MarkSuppressIconFrame() end
    return params
end
function CENTER_SCREEN_ANNOUNCE:DisplayMessage(params) alerts[#alerts + 1] = params.text end

-- A registration belongs to a name and an event, and is called only when all its filters match. The game
-- documents the filters but not what happens to two on one registration: that they must all match is taken
-- from the game's own code, which combines a power type and a unit tag.
local registrations = {}
EVENT_MANAGER = {}
function EVENT_MANAGER:RegisterForEvent(name, event, callback)
    local key = name .. "|" .. event
    if registrations[key] then return false end
    registrations[key] = { event = event, callback = callback, filters = {} }
    return true
end
function EVENT_MANAGER:UnregisterForEvent(name, event)
    registrations[name .. "|" .. event] = nil
end
function EVENT_MANAGER:AddFilterForEvent(name, event, filterType, value)
    local filters = registrations[name .. "|" .. event].filters
    filters[#filters + 1] = { type = filterType, value = value }
end

local function Matches(filter, unitTag)
    if filter.type == REGISTER_FILTER_UNIT_TAG then return unitTag == filter.value end
    if filter.type == REGISTER_FILTER_UNIT_TAG_PREFIX then return unitTag:sub(1, #filter.value) == filter.value end
    error("Unexpected filter type " .. tostring(filter.type))
end

local function Fire(event, ...)
    local called = {}
    for _, registration in pairs(registrations) do
        if registration.event == event then
            local isMatch = true
            for _, filter in ipairs(registration.filters) do
                isMatch = isMatch and Matches(filter, (...))
            end
            if isMatch then called[#called + 1] = registration.callback end
        end
    end
    for _, callback in ipairs(called) do callback(event, ...) end
end

local function CheckEqual(actual, expected, what)
    if actual ~= expected then
        error(string.format("%s: expected %s, got %s", what, tostring(expected), tostring(actual)), 2)
    end
end

local function SetAlone()
    units = { player = "Flo", companion = "Bastian", reticleover = "A Mudcrab" }
    groupTags = {}
end

local function SetInGroup()
    units = {
        player = "Flo", companion = "Bastian", reticleover = "Ann",
        group1 = "Ann", group2 = "Flo", group3 = "Bob",
        group1companion = "Mirri", group2companion = "Bastian",
    }
    groupTags = { "group1", "group2", "group3" }
end

-- Fires one event for each tag, and checks who was announced, in chat and on screen.
local function CheckDeaths(what, isDead, unitTags, expectedNames)
    chat, alerts = {}, {}
    for _, unitTag in ipairs(unitTags) do Fire(EVENT_UNIT_DEATH_STATE_CHANGED, unitTag, isDead) end
    CheckEqual(#chat, #expectedNames, what .. ", messages in chat")
    CheckEqual(#alerts, #expectedNames, what .. ", messages on screen")
    for index, name in ipairs(expectedNames) do
        local text = name .. " died because of "
        CheckEqual(chat[index]:find(text, 1, true) ~= nil, true, what .. ", chat names " .. name)
        CheckEqual(alerts[index]:find(text, 1, true) ~= nil, true, what .. ", screen names " .. name)
    end
end

function RunTests()
    -- Loading: no ZO_SavedVars here, so using it would stop the test.
    Fire(EVENT_ADD_ON_LOADED, "SomeOtherAddon")
    CheckEqual(FlobotsBlameGame_Diagnostics, nil, "nothing starts for another addon")
    Fire(EVENT_ADD_ON_LOADED, "FlobotsBlameGame")
    CheckEqual(type(FlobotsBlameGame_Diagnostics), "table", "diagnostics exist after loading")

    SetAlone()
    CheckDeaths("the player dies alone", true, { "player" }, { "Flo" })
    CheckDeaths("the player is revived alone", false, { "player" }, {})
    CheckDeaths("others die near a player alone", true, { "companion", "reticleover", "boss1" }, {})

    SetInGroup()
    CheckDeaths("the player dies in a group, player tag first", true, { "player", "group2" }, { "Flo" })
    CheckDeaths("the player dies in a group, group tag first", true, { "group2", "player" }, { "Flo" })
    CheckDeaths("the player is revived in a group", false, { "player", "group2" }, {})
    CheckDeaths("a group member dies", true, { "group1" }, { "Ann" })
    CheckDeaths("a group member dies while targeted", true, { "group1", "reticleover" }, { "Ann" })
    CheckDeaths("everyone dies", true, { "group1", "group2", "player", "group3" }, { "Ann", "Flo", "Bob" })
    CheckDeaths("companions die", true, { "companion", "group1companion", "group2companion" }, {})
    CheckDeaths("the same member dies twice", true, { "group3", "group3" }, { "Bob", "Bob" })

    -- The Blame key still works, and names nobody as dead.
    chat, alerts = {}, {}
    FlobotsBlameGame.BlameKey()
    CheckEqual(#chat, 1, "Blame key, messages in chat")
    CheckEqual(chat[1]:find("That happened because of ", 1, true) ~= nil, true, "Blame key text")

    -- The in-game suite, alone and in a group.
    for _, setUp in ipairs({ SetAlone, SetInGroup }) do
        setUp()
        FlobotsBlameGame.Debug()
        CheckEqual(FlobotsBlameGame_Diagnostics.releaseSuite.testReports,
            "1700000000 | " .. FlobotsBlameGame.Version .. " | 7/7 tests passed", "in-game suite")
    end

    -- The suite's own test notices a player who would be announced twice.
    local isAnnouncedUnit = FlobotsBlameGame.IsAnnouncedUnit
    FlobotsBlameGame.IsAnnouncedUnit = function() return true end
    FlobotsBlameGame.Debug()
    FlobotsBlameGame.IsAnnouncedUnit = isAnnouncedUnit
    CheckEqual(FlobotsBlameGame_Diagnostics.releaseSuite.testReports:find("6/7", 1, true) ~= nil, true,
        "in-game suite notices a double announcement")

    print("Flobot's Blame Game offline tests: all passed")
end
