local addon = TESTKeybindWindow

function addon.Log(...)
    local parts = {}
    for index = 1, select("#", ...) do parts[index] = tostring((select(index, ...))) end
    local lines = TESTKeybindWindow_Log.lines
    -- The game drops a saved text of more than 2000 characters.
    lines[#lines + 1] = (GetTimeString() .. " " .. table.concat(parts, " | ")):sub(1, 1900)
end

EVENT_MANAGER:RegisterForEvent(addon.Name, EVENT_ADD_ON_LOADED, function(_, name)
    if name ~= addon.Name then return end
    EVENT_MANAGER:UnregisterForEvent(addon.Name, EVENT_ADD_ON_LOADED)
    if type(TESTKeybindWindow_Log) ~= "table" or TESTKeybindWindow_Log.version ~= addon.Version then
        TESTKeybindWindow_Log = { version = addon.Version, lines = {} }
    end
    TESTWalkthrough_Create(addon)
    addon.reviewtests.Initialize()
    addon.StartListening()
    EVENT_MANAGER:RegisterForEvent(addon.Name, EVENT_LUA_ERROR, function(_, text)
        addon.Log("LUA ERROR", text)
        addon.OnLuaError(text)
    end)
end)
