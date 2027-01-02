local passed, failed = 0, 0
function Test(name, run)
    if Only ~= "" and not name:lower():find(Only, 1, true) then return end
    Game.Start()
    local ok, reason = xpcall(run, function(text) return debug.traceback(tostring(text), 2) end)
    if ok then passed = passed + 1 else failed = failed + 1; print("FAILED  " .. name .. "\n        " .. reason) end
end
function Finish() print(passed .. " passed, " .. failed .. " failed"); return passed, failed end
function Equal(found, expected, what)
    if found ~= expected then error((what or "") .. " is " .. tostring(found) .. ", and not " .. tostring(expected), 2) end
end
function Said(text) for _, line in ipairs(Game.chat) do if line:find(text, 1, true) then return true end end return false end

-- Invented actions. A..Z are 32 to 57, so M is 44 and W is 54.
GENERAL, MENUS = GetString(SI_KEYBINDINGS_LAYER_GENERAL), GetString(SI_KEYBINDINGS_LAYER_USER_INTERFACE_SHORTCUTS)
function AddExampleActions()
    Game.AddActions(GENERAL, "Movement", {
        { "MOVE_FORWARD", "Move Forward", defaults = { "54" } }, { "MOVE_BACKWARD", "Move Backward", defaults = { "50" } },
        { "HIDDEN_JUMP", "Hidden", defaults = { "130" }, hidden = true } })
    Game.AddActions(GENERAL, "User Interface", {
        { "TOGGLE_MAP", "Map", defaults = { "44", "131" } }, { "TOGGLE_MAIL", "Mail" }, { "TOGGLE_SYSTEM", "Menu", defaults = { "12" }, fixed = true } })
    Game.AddActions(MENUS, "General", { { "UI_SHORTCUT_PRIMARY", "Primary", defaults = { "36" } }, { "UI_SHORTCUT_NEGATIVE", "Negative", defaults = { "54" } } })
    Game.AddActions(GENERAL, "Loot Log - Windows", { { "LOOT_OPEN", "Open" }, { "LOOT_DEBUG", "Debug Key" } })
    Game.AddActions(GENERAL, "QuestHelper", { { "QH_DEBUG", "Debug Key" } })
    Game.AddActions(GENERAL, "", { { "LOOTLOG_LINKTRADE", "Link" } })
    AddOurActions()
end
