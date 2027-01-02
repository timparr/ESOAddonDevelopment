local Editor, Window, Usage
local function Open(character)
    AddExampleActions()
    Game.Reload(character)
    Editor, Window, Usage = KeybindMapper.Editor, KeybindMapper.Window, KeybindMapper.Usage
    Window.Toggle()
end
local function Side() return KeybindMapper_Side end
local function List() return KeybindMapper_Actions end
local function PressKey(key, held)
    Game.heldKeys = held or {}
    Window.OnUpdate(); Window.OnKeyDown(key)
end
local function Said(text) local message = Editor.GetMessage(); if not message:find(text, 1, true) then error("It says: " .. message, 2) end end
local function NotSaid(text) local message = Editor.GetMessage(); if message:find(text, 1, true) then error("It says: " .. message, 2) end end
-- Clicks a button in the row of this combination
local function ClickIn(rowText, button)
    local row
    local function Find(control)
        if control.hidden then return end
        if control.kind == CT_LABEL and control.text == rowText and Game.GetRect(control).x < Game.GetRect(Side()).x + 20 then row = row or Game.GetRect(control) end
        for _, child in ipairs(control.children) do Find(child) end
    end
    Find(Side())
    assert(row, "No row for " .. rowText)
    for _, control in ipairs(KeybindMapper_SideScrollChild.children) do
        local rect = not control.hidden and Game.GetRect(control)
        if rect and control.kind == CT_LABEL and control.text == button and rect.y >= row.y and rect.y + rect.height <= row.y + row.height + 1 then
            for _, panel in ipairs(KeybindMapper_SideScrollChild.children) do
                local box = not panel.hidden and Game.GetRect(panel)
                if box and panel.kind == CT_BACKDROP and panel.onClick and box.y == rect.y and box.x <= rect.x and box.x + box.width >= rect.x + rect.width then
                    return panel.handlers.OnMouseUp(panel, MOUSE_BUTTON_INDEX_LEFT, true)
                end
            end
        end
    end
    error("No " .. button .. " in the row of " .. rowText, 2)
end
local function PickInList(text) Game.Click("All", KeybindMapper_Finder); Game.Click(text, List()) end

Test("the board shows each key's use in every situation and with every modifier", function()
    AddExampleActions(); Game.Reload(nil, true)
    Game.PlayerBinds("TOGGLE_MAIL", 1, "S44"); Game.PlayerBinds("LOOT_OPEN", 1, "CA35"); Game.PlayerBinds("QH_DEBUG", 2, "118")
    Game.Reload(); Window, Usage = KeybindMapper.Window, KeybindMapper.Usage; Window.Toggle()
    local function Check(situation, key, modifiers, isUsed, letters, isElsewhere)
        local use, what = Usage.Describe(situation, key, modifiers), situation .. " " .. modifiers .. key
        Equal(use.isUsed, isUsed, what .. " used"); Equal(use.letters, letters, what .. " letters"); Equal(use.isElsewhere, isElsewhere, what .. " elsewhere")
    end
    Check("normal", KEY_M, "", true, "S", false); Check("normal", KEY_M, "S", true, "", false); Check("normal", KEY_M, "C", false, "", false)
    Check("normal", KEY_D, "", false, "CA", false); Check("normal", KEY_D, "CA", true, "", false); Check("normal", KEY_D, "A", false, "", false)
    Check("normal", KEY_W, "", true, "", true); Check("menus", KEY_W, "", true, "", true); Check("menus", KEY_M, "", false, "", true)
    Check("normal", KEY_W, "S", false, "", false); Check("normal", KEY_MOUSE_5, "", true, "", false); Check("siege", KEY_E, "", false, "", true)
    Equal(#Usage.Get("normal", "44"), 1); Equal(Usage.Get("normal", "44")[1].entry.id, "TOGGLE_MAP")
end)

Test("Bind, Replace, Move here, Add, Swap, Clear and Undo end with the right keys", function()
    Open()
    PickInList("Mail"); Said("Mail (User Interface) has no key")
    PressKey(KEY_K); ClickIn("K", "Bind"); Equal(Game.Keys("TOGGLE_MAIL"), "42,,,"); Said("K now does Mail (User Interface).")
    PickInList("Open"); PressKey(KEY_K); ClickIn("K", "Replace")
    Equal(Game.Keys("LOOT_OPEN"), "42,,,"); Equal(Game.Keys("TOGGLE_MAIL"), ",,,"); Said("Mail (User Interface) lost a key.")
    PickInList("Open"); PressKey(KEY_L); ClickIn("Shift + L", "Move here"); Equal(Game.Keys("LOOT_OPEN"), "S43,,,"); Said("K is free now.")
    PickInList("Open"); PressKey(KEY_L); ClickIn("L", "Add"); Equal(Game.Keys("LOOT_OPEN"), "S43,43,,")
    PickInList("Map"); PressKey(KEY_L); ClickIn("L", "Swap")
    Equal(Game.Keys("TOGGLE_MAP"), "43,131,,"); Equal(Game.Keys("LOOT_OPEN"), "S43,44,,"); Said("Map (User Interface) is on L now, and Open (Loot Log - Windows) on M.")
    PressKey(KEY_L); ClickIn("Shift + L", "Clear"); Equal(Game.Keys("LOOT_OPEN"), ",44,,"); Said("Shift + L is free now.")
    for _, expected in ipairs({ { "43,131,,", "S43,44,,", ",,," }, { "44,131,,", "S43,43,,", ",,," }, { "44,131,,", "S43,,,", ",,," }, { "44,131,,", "42,,,", ",,," },
        { "44,131,,", ",,,", "42,,," }, { "44,131,,", ",,,", ",,," } }) do
        Game.Click("Undo")
        Equal(Game.Keys("TOGGLE_MAP"), expected[1]); Equal(Game.Keys("LOOT_OPEN"), expected[2]); Equal(Game.Keys("TOGGLE_MAIL"), expected[3])
    end
    Equal(Game.FindButton("Undo"), nil, "Undo when there is nothing left")
end)

Test("an action of another set on the same key is listed and left alone", function()
    Open()
    KeybindMapper.Actions.GetAll()
    Game.Click("Menus"); PressKey(KEY_W); ClickIn("W", "Clear")
    Equal(Game.Keys("UI_SHORTCUT_NEGATIVE"), ",,,"); Equal(Game.Keys("MOVE_FORWARD"), "54,,,")
    if not Game.Shows("In other situations", Side()) or not Game.Shows("Move Forward", Side()) then error("the other situation isn't listed") end
end)

Test("fixed keys and hidden actions have no buttons", function()
    AddExampleActions(); Game.AddActions(GENERAL, "Movement", { { "HIDDEN_ALONE", "Secret", defaults = { "36" }, hidden = true }, { "HIDDEN_TWIN", "Twin", defaults = { "54" }, hidden = true } })
    Game.Reload(); Editor, Window = KeybindMapper.Editor, KeybindMapper.Window; Window.Toggle()
    PressKey(KEY_E); if not Game.Shows("HIDDEN_ALONE", Side()) then error("the hidden action isn't named") end
    Equal(Game.FindButton("Clear", Side()), nil); PressKey(KEY_W); if Game.Shows("HIDDEN_TWIN", Side()) then error("a twin shows") end
    PickInList("Mail"); PressKey(KEY_E)
    for _, row in ipairs(Editor.GetRows()) do
        if row.combination == "36" then Equal(#row.buttons, 0); Equal(row.note, "Can't be changed") else Equal(#row.buttons, 1) end
    end
    Window.OnKeyDown(KEY_ESCAPE); Editor.SelectKey(KEY_ESCAPE); Window.Refresh()
    Equal(Game.FindButton("Clear", Side()), nil, "a button for a fixed key"); if not Game.Shows("Menu", Side()) then error("the fixed key isn't shown") end
end)

Test("the clash note names both actions, and only when there is a clash", function()
    Open()
    Game.PlayerBinds("LOOT_OPEN", 1, "7"); Game.Advance(100)
    PickInList("Mail"); PressKey(KEY_W, { S = true })
    Said("Open (Loot Log - Windows) is on Shift, so it will go off too."); Said("While you hold Shift, W won't do Move Forward (Movement).")
    PressKey(KEY_W, { C = true }); NotSaid("go off too")
    PressKey(KEY_K, { S = true }); Said("go off too"); NotSaid("won't do")
    ClickIn("Shift + K", "Bind"); Said("Shift + K now does Mail"); Said("go off too")
end)

Test("two actions with one name can be told apart, and one without a heading shows its internal name", function()
    Open()
    Game.PlayerBinds("LOOT_DEBUG", 1, "60"); Game.PlayerBinds("QH_DEBUG", 1, "S60"); Game.PlayerBinds("LOOTLOG_LINKTRADE", 1, "C60"); Game.Advance(100)
    PressKey(60)
    for _, text in ipairs({ "Loot Log - Windows", "QuestHelper", "LOOTLOG_LINKTRADE" }) do if not Game.Shows(text, Side()) then error(text .. " isn't shown") end end
    KeybindMapper_Search:SetText("questhelper debug"); Equal(#Editor.GetRows(), 8)
    Game.Click("Debug Key", List()); Said("Debug Key (QuestHelper) is on Shift + NUMPAD2")
end)

Test("in a fight and with Votan's on the window shows everything and changes nothing", function()
    Open()
    Game.SetCombat(true); PressKey(KEY_M); Said("in a fight")
    Equal(Game.FindButton("Clear", Side()), nil); Game.Click("Map", Side()); Equal(Game.FindButton("Move here", Side()), nil)
    Game.SetCombat(false); if not Game.FindButton("Clear", Side()) then error("no buttons after the fight") end
    Game.Start(); VOTANS_KEYBINDER, Game.forbidWrites = { account = { Keybindings = {} } }, true
    Open(); PressKey(KEY_M); Said("Votan's Keybinder is on"); Equal(Game.FindButton("Clear", Side()), nil)
    PickInList("Mail"); PressKey(KEY_L); Equal(Game.FindButton("Bind", Side()), nil); Game.Click("Settings"); Equal(Game.FindButton("Undo"), nil)
end)

Test("the button moves everything over and says what to do next", function()
    AddExampleActions(); Game.Reload(nil, true); Game.PlayerBinds("TOGGLE_MAIL", 1, "S35")
    VOTANS_KEYBINDER, Game.forbidWrites = { account = { Keybindings = { TOGGLE_MAIL = { { keyCode = 35, mod1 = 7, mod2 = 0, mod3 = 0, mod4 = 0 } } } } }, true
    Game.Reload(); KeybindMapper.Window.Toggle(); Game.Click("Move over from Votan's")
    if not Game.Shows("Turn off Votan's Keybinder", Side()) then error("it doesn't say what to do") end
    VOTANS_KEYBINDER = nil; Game.Reload(); Equal(Game.Keys("TOGGLE_MAIL"), "S35,,,")
    KeybindMapper.Window.Toggle(); Equal(Game.FindButton("Move over from Votan's"), nil)
end)

Test("a collectible gets a key, the 101st is refused, and Undo frees its action", function()
    Open()
    local Slots = KeybindMapper.Slots
    Game.Click("Ezabi (banker)", List()); Said("Ezabi (banker) (Collectibles) has no key"); PressKey(KEY_K); ClickIn("K", "Bind")
    Equal(Slots.GetToken(1), "c6376"); Equal(Game.Keys(Slots.GetId(1)), "42,,,"); Said("K now does Ezabi (banker) (Collectibles).")
    Game.Click("Undo"); Equal(Slots.GetToken(1), nil); Equal(Game.Keys(Slots.GetId(1)), ",,,")
    KeybindMapper_Search:SetText("hat"); Game.Click("Hat", List()); PressKey(KEY_K); ClickIn("K", "Bind"); PressKey(KEY_K); ClickIn("K", "Clear")
    Equal(Slots.GetToken(1), nil, "the action after its key was cleared")
    for number = 1, 100 do KeybindMapper_SavedVariables.Default["@Example"]["$AccountWide"].collectibles[number] = "c" .. (5000 + number) end
    Game.Click("Hat", List()); PressKey(KEY_K); ClickIn("K", "Bind"); Said("All 100 keys for collectibles are taken"); Equal(Game.Keys(Slots.GetId(1)), ",,,")
end)

Test("the ticks work for one row and for all that show, and Undo covers them", function()
    Open()
    local Store, Filter = KeybindMapper.Store, KeybindMapper.Filter
    KeybindMapper_Search:SetText("debug key")
    local tick
    for _, row in ipairs(List().rows) do
        if not row.hidden and Game.Shows("QuestHelper", row) then for _, control in ipairs(row.children) do if control.kind == CT_BACKDROP and control.width == 24 and not control.hidden then tick = control end end end
    end
    tick.handlers.OnMouseUp(tick, MOUSE_BUTTON_INDEX_LEFT, true)
    Equal(Store.GetState("QH_DEBUG"), "only"); Equal(Store.GetState("LOOT_DEBUG"), "shared"); Said("Debug Key (QuestHelper): changes stay on this character now")
    local ids, isTicking = Filter.GetTickAll({ "QH_DEBUG", "LOOT_DEBUG" }); Equal(#ids, 1); Equal(isTicking, true)
    Game.Click("Undo"); Equal(Store.GetState("QH_DEBUG"), "shared")
end)

Test("the finder searches, filters by area and jumps to what was clicked", function()
    Open()
    KeybindMapper_Search:SetText("LINKTRADE"); if not Game.Shows("Link", List()) then error("the internal name isn't searched") end
    KeybindMapper_Search:SetText(""); Game.Click("Loot Log", KeybindMapper_Areas)
    if Game.Shows("Mail", List()) then error("another group still shows") end
    PressKey(KEY_W); Game.Click("Move Forward", Side()); if not Game.Shows("Move Forward", List()) then error("the list didn't go to it") end
    Said("Move Forward (Movement) is on W")
    Game.Click("Menus"); if Game.Shows("Move Forward", List()) then error("an action of another situation shows") end
end)

Test("real keys, modifiers and mouse buttons choose a key, and Esc cancels before it closes", function()
    Open()
    PressKey(KEY_D, { S = true }); Equal(Editor.GetChosen(), "S35"); PressKey(KEY_SHIFT, { S = true }); Equal(Editor.GetKey(), KEY_D)
    Game.heldKeys = {}; Window.OnUpdate(); Equal(Editor.GetModifiers(), "")
    Game.Click("F5", nil, MOUSE_BUTTON_INDEX_4); Equal(Editor.GetKey(), KEY_MOUSE_4); Game.Click("F5"); Equal(Editor.GetKey(), KEY_F5)
    Editor.SelectKey(KEY_SHIFT, "LEFT_SHIFT"); Equal(#Editor.GetRows(), 4, "combinations of Shift itself")
    PressKey(KEY_F13); Game.Click("F13"); Equal(Editor.GetKey(), KEY_F13)
    PickInList("Mail"); Window.OnKeyDown(KEY_ESCAPE); Equal(Editor.GetPicked(), nil); Equal(Window.IsShowing(), true)
    Window.OnKeyDown(KEY_ESCAPE); Equal(Window.IsShowing(), false)
    Equal(Game.CountTimers(), 0, "timers left")
end)

Test("Rename, Wrong key? and the settings work and stay after a reload", function()
    Open()
    PressKey(KEY_F16); Game.Click("Rename", Side()); KeybindMapper_Rename:SetText(" G6 "); Game.Click("Save", Side())
    if not Game.Shows("G6 in normal play", Side()) then error("the new name doesn't show") end
    Equal(KeybindMapper_RenameBox:IsHidden(), true)
    Game.Click("Q"); Game.Click("Wrong key?", Side()); Said("Press the key"); PressKey(KEY_Y); Equal(KeybindMapper.Board.GetKeyAt("Q"), KEY_Y); Equal(KeybindMapper.Board.GetKeyAt("Y"), KEY_Q)
    Game.Click("Settings"); Game.Click("+", Side()); Game.Click("German", Side()); Equal(KeybindMapper.Board.GetLayout().id, "german")
    Game.Reload(); KeybindMapper.Window.Toggle()
    Equal(KeybindMapper.Board.GetLayout().id, "german"); Equal(KeybindMapper.Board.GetLabel(KEY_F16), "G6"); Equal(KeybindMapper.Window.GetSettings().holdMs, 600)
end)

Test("a change on the game's own screen shows in the window and clears Undo", function()
    Open()
    PickInList("Mail"); PressKey(KEY_K); ClickIn("K", "Bind"); Equal(Editor.CanUndo(), true)
    Game.PlayerBinds("LOOT_OPEN", 1, "43"); Game.Advance(100); Equal(Editor.CanUndo(), false)
    PressKey(KEY_L); if not Game.Shows("Open", Side()) then error("the change doesn't show") end
end)
