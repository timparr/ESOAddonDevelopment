Test("the tests in the game pass, put everything back, and check the reload", function()
    AddExampleActions(); Game.Reload()
    for index, name in ipairs({ "TOGGLE_MAIL", "LOOT_OPEN", "LOOT_DEBUG" }) do Game.PlayerBinds(name, 1, "C" .. (75 + index)) end
    Game.Advance(100); Game.limit = 1
    KeybindMapper.Tests.OnDebugKey(); Equal(KeybindMapper_Diagnostics.tests, nil, "the first press"); KeybindMapper.Tests.OnDebugKey()
    local results = KeybindMapper_Diagnostics.tests
    Equal(table.concat(results.failed, "; "), ""); Equal(results.passed, 12); Equal(Game.Keys("KEYBINDMAPPER_COLLECTIBLE_100"), ",,,"); Equal(GetNumSavedKeybindings(), 3)
    Game.Reload(); Game.Advance(6000)
    Equal(KeybindMapper_Diagnostics.reload.keptByGame, 1); Equal(KeybindMapper_Diagnostics.reload.now, 3); Equal(KeybindMapper_Diagnostics.reload.differences, "")
    if not Said("All are as they were") then error("chat doesn't say it") end
    Equal(Game.CountTimers(), 0)
end)

Test("the look runs once with Votan's on, and changes nothing", function()
    AddExampleActions(); VOTANS_KEYBINDER, Game.forbidWrites = { account = { Keybindings = {} } }, true
    GetESOVersionString = function() return "12.1.6" end; GetAPIVersion = function() return 101051 end; zo_insecurePairs = pairs
    GetCollectibleDescription = function() return string.rep("x", 3000) end; GetCollectibleBlockReason = function() return 0 end
    Game.Reload(); Game.Advance(5000); KeybindMapper.Window.Toggle()
    local look = KeybindMapper_Diagnostics.look
    Equal(look.isDone, true); Equal(#look.assistants[101] <= 2000, true); Equal(#look.draws > 0, true); Equal(Game.writes, 0)
    KeybindMapper.Tests.OnDebugKey(); if not Said("have to wait") then error("the tests don't say that they wait") end
    Game.Reload(); Game.Advance(5000); Equal(KeybindMapper_Diagnostics.look, look, "the look of the first load")
end)
