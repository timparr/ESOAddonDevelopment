local addon = TESTHouseMarkers

function addon.Log(...)
    local parts = {}
    for index = 1, select("#", ...) do parts[index] = tostring((select(index, ...))) end
    local lines = TESTHouseMarkers_Log.lines
    -- The game drops a saved text of more than 2000 characters.
    lines[#lines + 1] = (GetTimeString() .. " " .. table.concat(parts, " | ")):sub(1, 1900)
end

local function Listen(eventCode, callback)
    EVENT_MANAGER:RegisterForEvent(addon.Name, eventCode, callback)
end

local function OnAddOnLoaded(_, name)
    if name ~= addon.Name then return end
    EVENT_MANAGER:UnregisterForEvent(addon.Name, EVENT_ADD_ON_LOADED)
    if type(TESTHouseMarkers_Log) ~= "table" or TESTHouseMarkers_Log.version ~= addon.Version then
        TESTHouseMarkers_Log = { version = addon.Version, lines = {} }
    end
    TESTWalkthrough_Create(addon)
    addon.reviewtests.Initialize()
    addon.Menu.StartListening()
    if TimsPrivateTestSuite then ZO_PostHook(TimsPrivateTestSuite, "SetReviewRoundActive", addon.CloseStep) end
    Listen(EVENT_PLAYER_ACTIVATED, function()
        addon.Log("ARRIVED", "house " .. GetCurrentZoneHouseId(), "own " .. tostring(addon.House.IsOwn()))
        addon.WatchAssistants()
    end)
    Listen(EVENT_OPEN_BANK, function(_, bagId) addon.OnBankOpened(bagId) end)
    Listen(EVENT_HOUSING_FURNITURE_PLACED, function(_, _, collectibleId) addon.Log("PLACED", collectibleId) end)
    Listen(EVENT_HOUSING_FURNITURE_REMOVED, function(_, _, collectibleId) addon.Log("PUT AWAY", collectibleId) end)
    Listen(EVENT_LUA_ERROR, function(_, text)
        addon.Log("LUA ERROR", text)
        addon.Menu.OnLuaError(text)
    end)
end

Listen(EVENT_ADD_ON_LOADED, OnAddOnLoaded)
