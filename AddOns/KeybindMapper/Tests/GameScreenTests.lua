local Editor, GameScreen
local function Open(character, prepare)
    AddExampleActions(); Game.Reload(character, true)
    if prepare then prepare() end
    Game.Reload(character)
    Editor, GameScreen = KeybindMapper.Editor, KeybindMapper.GameScreen
    KEYBINDINGS_FRAGMENT:Show(true)
end
local function Screen() return ZO_Keybindings end
local function Rows()
    local names = {}
    for _, item in ipairs(ZO_KeybindingsList.data) do if item.typeId == 3 then names[#names + 1] = item.data.localizedActionName end end
    return table.concat(names, ", ")
end
local function Headers()
    local names = {}
    for _, item in ipairs(ZO_KeybindingsList.data) do if item.typeId == 2 then names[#names + 1] = item.data.categoryName end end
    return table.concat(names, ", ")
end
local function MenuText()
    local lines = {}
    for _, item in ipairs(KeybindMapper_GameMenu.data) do lines[#lines + 1] = (item.data.isSection and "  " or "") .. item.data.text .. " " .. item.data.count end
    return table.concat(lines, ", ")
end

Test("the game's box takes Shift, goes past the limit, and the change reaches our copy", function()
    Open()
    Game.limit = 2
    local box = Game.OpenBox("TOGGLE_MAIL", 1)
    box:OnKeyDown(KEY_K, false, false, true, false); Equal(BIND_KEY_DIALOG.control.bindButton.enabled, true); box:OnBindClicked()
    for index, name in ipairs({ "LOOT_OPEN", "LOOT_DEBUG", "QH_DEBUG" }) do
        box = Game.OpenBox(name, 1); box:OnKeyDown(KEY_F1 + index, true, false, false, false)
        Equal(box.control.bindButton.enabled, true, "Bind past the limit"); Equal(box.control.overwriteWarning1.text, ""); box:OnBindClicked()
    end
    Game.Advance(100)
    Equal(KeybindMapper.Store.GetKeys("TOGGLE_MAIL"), "S42,,,"); Equal(KeybindMapper.Store.GetKeys("QH_DEBUG"), "C78,,,")
    box = Game.OpenBox("QH_DEBUG", 1); Equal(box.control.unbindButton.enabled, true); box:OnUnbindClicked(); Game.Advance(100); Equal(Game.Keys("QH_DEBUG"), ",,,")
    Game.Reload(); Equal(Game.Keys("LOOT_DEBUG"), "C77,,,", "after a reload"); Equal(Game.Keys("QH_DEBUG"), ",,,")
end)

Test("the game's box names the heading of what has the key, and refuses a fixed key", function()
    Open(nil, function() Game.PlayerBinds("LOOT_DEBUG", 2, "42") end)
    local box, control = Game.OpenBox("QH_DEBUG", 1)
    box:OnKeyDown(KEY_K, false, false, false, false)
    Equal(control.overwriteWarning1.text, "Already bound to Secondary of Debug Key (Loot Log - Windows)"); Equal(control.overwriteWarning2.text, "This unbinds Debug Key (Loot Log - Windows)")
    box:OnKeyDown(KEY_ESCAPE, false, false, false, false)
    Equal(control.overwriteWarning1.text, "Menu (User Interface) is fixed"); Equal(control.bindButton.enabled, false)
    box:OnKeyDown(KEY_L, false, false, false, false); Equal(control.overwriteWarning1.hidden, true); Equal(control.bindButton.enabled, true)
    box = Game.OpenBox("LOOT_DEBUG", 2); Equal(control.bindButton.enabled, false, "Bind for the key that it has"); box:OnDefaultClicked(); Equal(control.bindButton.enabled, true)
    box:OnBindClicked(); Equal(Game.Keys("LOOT_DEBUG"), ",,,")
end)

Test("the menu, the search and the filters show the right rows and counts together", function()
    Open(nil, function() Game.PlayerBinds("LOOT_OPEN", 1, "S54") end)
    Equal(MenuText(), "Everything 13, The game 7, Keybind Mapper 2, Loot Log 2, QuestHelper 1, No heading 1")
    Game.Click("The game", KeybindMapper_GameMenu)
    Equal(MenuText(), "Everything 13, The game 7,   Movement 2,   User Interface 3,   General 2, Keybind Mapper 2, Loot Log 2, QuestHelper 1, No heading 1")
    Game.Click("Movement", KeybindMapper_GameMenu); Equal(Rows(), "Move Forward, Move Backward"); Equal(Headers(), "The game - Movement")
    Game.Click("Everything", KeybindMapper_GameMenu)
    KeybindMapper_GameSearch:SetText("debug"); Equal(Rows(), "Debug Key, Debug Key, Debug Key"); Equal(MenuText(), "Everything 3, Keybind Mapper 1, Loot Log 1, QuestHelper 1")
    KeybindMapper_GameSearch:SetText("log linktrade"); Equal(Rows(), "Link"); KeybindMapper_GameSearch:SetText("")
    Game.Click("Without a key", Screen()); Equal(Rows(), "Mail, Open Keybind Mapper, Debug Key, Debug Key, Debug Key, Link")
    Game.Click("Find by key", Screen()); Equal(KeybindMapper_KeyCatcher:IsHidden(), false); GameScreen.OnKeyDown(KEY_W)
    Equal(Rows(), "Move Forward, Negative, Open", "what is on W with any modifier, without the other filter"); Equal(KeybindMapper_KeyCatcher:IsHidden(), true)
    KeybindMapper_GameSearch:SetText("open"); Equal(Rows(), "Open"); KeybindMapper_GameSearch:SetText("")
    Game.Click("On W (click to clear)", Screen()); Equal(#ZO_KeybindingsList.data > 13, true)
    KeybindMapper.Sync.Apply(KeybindMapper.Store.Untick({ "TOGGLE_MAP", "QH_DEBUG" })); Game.Click("Only this character", Screen()); Equal(Rows(), "Map, Debug Key")
    Game.Click("Find by key", Screen()); GameScreen.OnMouseDown(MOUSE_BUTTON_INDEX_LEFT); Equal(Rows(), "Map, Debug Key"); Equal(KeybindMapper_KeyCatcher:IsHidden(), true)
end)

Test("the ticks on the game's screen share and unshare the rows shown", function()
    Open()
    local Store = KeybindMapper.Store
    KeybindMapper_GameSearch:SetText("debug key")
    local function GetTick(parent)
        for _, control in ipairs(parent.children) do if control.kind == CT_BACKDROP and control.width == 24 and not control.hidden and control.onClick then return control end end
        error("no tick")
    end
    local function Click(control) control.handlers.OnMouseUp(control, MOUSE_BUTTON_INDEX_LEFT, true) end
    Click(GetTick(Screen())); Equal(Store.GetState("LOOT_DEBUG"), "only"); Equal(Store.GetState("QH_DEBUG"), "only"); Equal(Store.GetState("TOGGLE_MAP"), "shared")
    for _, row in ipairs(ZO_KeybindingsList.rows) do if not row.hidden and row.kind == CT_CONTROL then Click(GetTick(row)) break end end
    Equal(Store.GetState("KEYBINDMAPPER_DEBUG_KEY"), "shared"); Equal(Store.GetState("LOOT_DEBUG"), "only")
    Click(GetTick(Screen())); Equal(Store.GetState("LOOT_DEBUG"), "shared")
end)

Test("modifiers are on only while the screen shows, and only collectibles with a key are listed", function()
    Open()
    Equal(KEYBINDINGS_MANAGER:IsChordingAlwaysEnabled(), true); KEYBINDINGS_FRAGMENT:Show(false); Equal(KEYBINDINGS_MANAGER:IsChordingAlwaysEnabled(), false)
    KeybindMapper.Window.Toggle(); Editor.PickCollectible("c901"); Editor.SelectKey(KEY_K); Editor.Do("bind", "42"); KeybindMapper.Window.Toggle()
    KEYBINDINGS_FRAGMENT:Show(true); Game.Click("Collectibles", KeybindMapper_GameMenu); Equal(Rows(), "Lantern")
end)

Test("with Votan's on the game's screen gets only our button", function()
    AddExampleActions(); VOTANS_KEYBINDER, Game.forbidWrites = { account = { Keybindings = {} } }, true; Game.Reload()
    KEYBINDINGS_FRAGMENT:Show(true)
    Equal(KeybindMapper_GameSearch, nil); Equal(KEYBINDINGS_MANAGER:IsChordingAlwaysEnabled(), false); Equal(Game.GetRect(ZO_KeybindingsList).x, 310)
    Game.Click("Open Keybind Mapper", ZO_Keybindings); Equal(KeybindMapper.Window.IsShowing(), true)
end)
