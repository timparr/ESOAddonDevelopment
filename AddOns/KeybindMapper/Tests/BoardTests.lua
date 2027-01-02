local function Start() AddExampleActions(); Game.Reload(); return KeybindMapper.Board end
local usNames = Game.Copy(Game.keyNames)
local function Use(layout)
    Game.keyNames = Game.Copy(usNames)
    for key, character in pairs(layout.characters) do Game.keyNames[key] = character end
    Game.Fire(EVENT_INPUT_LANGUAGE_CHANGED)
end
local function Find(id) for _, layout in ipairs(KeybindMapper.LayoutList) do if layout.id == id then return layout end end end

Test("every layout is told apart and has each key once, without overlaps", function()
    local Board, alike = Start(), {}
    for _, layout in ipairs(Board.GetLayouts()) do
        Use(layout)
        local found = Board.GetLayout()
        -- Polish types the same characters as US, but for the order in the list
        local isSame = true
        for key, character in pairs(layout.characters) do if found.characters[key] ~= character then isSame = false end end
        if not isSame then error(layout.id .. " was taken for " .. found.id) end
        if found ~= layout then
            local differences = {}
            if found.shape ~= layout.shape then differences[1] = "shape" end
            for place, key in pairs(layout.keys) do if found.keys[place] ~= key then differences[#differences + 1] = place end end
            alike[#alike + 1] = layout.id .. "=" .. found.id .. (#differences > 0 and " but for " .. table.concat(differences, " ") or "")
        end
        Board.SetLayout(layout.id)
        Equal(Board.GetLayout(), layout)
        local seen, spots = {}, Board.GetSpots()
        for index, spot in ipairs(spots) do
            if seen[spot.key] and not (spot.key == KEY_SHIFT or spot.key == KEY_CTRL or spot.key == KEY_ALT) then error(layout.id .. " has key " .. spot.key .. " twice") end
            seen[spot.key] = true
            if spot.x + spot.width > Board.WIDTH or spot.y + spot.height > Board.HEIGHT then error(spot.place .. " is off the board") end
            for other = 1, index - 1 do
                local b = spots[other]
                if spot.x < b.x + b.width and b.x < spot.x + spot.width and spot.y < b.y + b.height and b.y < spot.y + spot.height then
                    error(layout.id .. ": " .. spot.place .. " lies over " .. b.place)
                end
            end
        end
        for letter = KEY_A, KEY_Z do if not seen[letter] then error(layout.id .. " lacks letter " .. letter) end end
        Equal(#spots, layout.shape == "iso" and 110 or 109, layout.id .. ": keys on the board")
        Board.SetLayout("auto")
    end
    Equal(table.concat(alike, ", "), "", "layouts that can't be told apart")
    Game.keyNames = Game.Copy(usNames)
end)

Test("UK, US and German boards have their keys in the right places", function()
    local Board = Start()
    Use(Find("uk")); Equal(Board.GetLayout().id, "uk")
    Equal(Board.GetLabel(Board.GetKeyAt("HASH")), "#"); Equal(Board.GetLabel(Board.GetKeyAt("ISO")), "\\"); Equal(Board.GetLabel(Board.GetKeyAt("GRAVE")), "`")
    Use(Find("us")); Equal(Board.GetLayout().id, "us"); Equal(Board.GetLabel(Board.GetKeyAt("HASH")), "\\"); Equal(Board.GetKeyAt("ISO"), nil)
    Use(Find("german")); Equal(Board.GetLayout().id, "german")
    Equal(Board.GetKeyAt("Y"), KEY_Z, "where US has Y"); Equal(Board.GetLabel(Board.GetKeyAt("SEMICOLON")), "ö")
    Game.keyNames = Game.Copy(usNames)
end)

Test("names, moved keys, hidden parts and the layout are there after a reload", function()
    local Board = Start()
    Board.SetLayout("uk"); Board.PutKeyAt("Q", KEY_W); Board.PutKeyAt("NUM_5", KEY_F13); Board.SetPartHidden("numpad", true)
    Board.SetName(KEY_F16, "G6"); Board.Remember(KEY_F16); Board.Remember(KEY_A); Board.Remember(KEY_GAMEPAD_BUTTON_1)
    Game.Reload(); Board = KeybindMapper.Board
    Equal(Board.GetLayout().id, "uk"); Equal(Board.GetKeyAt("Q"), KEY_W); Equal(Board.GetKeyAt("W"), KEY_Q, "the key it changed places with")
    Equal(Board.GetKeyAt("NUM_5"), KEY_F13)
    for _, spot in ipairs(Board.GetSpots()) do if spot.part == "numpad" then error("the number pad still shows") end end
    local others = Board.GetOtherKeys({ [KEY_NUMPAD5] = true, [KEY_Q] = true, [KEY_GAMEPAD_BUTTON_1] = true })
    Equal(#others, 2, "other keys"); Equal(others[1], KEY_NUMPAD5); Equal(Board.GetLabel(others[2]), "G6")
    Board.ForgetMovedKeys(); Equal(Board.GetKeyAt("Q"), KEY_Q); Equal(#Game.chat, 0)
end)
