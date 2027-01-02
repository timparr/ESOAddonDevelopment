local function Votans(keys)
    local all = {}
    for name, packed in pairs(keys) do
        local slots = {}
        for combination in (packed .. ","):gmatch("([^,]*),") do
            local letters, key = combination:match("^(%a*)(%d+)$")
            local function Mod(letter, code) return letters and letters:find(letter) and code or 0 end
            slots[#slots + 1] = { keyCode = tonumber(key) or 0, mod1 = Mod("C", KEY_CTRL), mod2 = Mod("A", KEY_ALT), mod3 = Mod("S", KEY_SHIFT), mod4 = 0 }
        end
        all[name] = slots
    end
    return { account = { Keybindings = all } }
end
local function AddTim()
    timCollectibles = { collectibles = { [101] = "Asst_First", [901] = "Tool_Lantern" } }
    Game.AddActions(GENERAL, "|cff0055-tim's Keybinds - Tools-|r", { { "Asst_First", "First" }, { "Tool_Lantern", "Lantern" }, { "tmC_Mount_Random", "Random mount" } })
end
local function SlotKeys(token) return Game.Keys(KeybindMapper.Slots.GetId(KeybindMapper.Slots.Find(token))) end

-- As with Votan's on: it has put its shared keys into the game on this character.
local function BeginWithVotans()
    AddExampleActions(); AddTim()
    Game.Reload("char2", true); Game.PlayerBinds("TOGGLE_MAIL", 1, "70"); Game.PlayerBinds("LOOT_OPEN", 1, "71"); Game.PlayerBinds("Tool_Lantern", 1, "72"); Game.PlayerBinds("Asst_First", 1, "C66")
    Game.Reload("char1", true)
    for name, key in pairs({ TOGGLE_MAIL = "60", Asst_First = "C60", Tool_Lantern = "C61", tmC_Mount_Random = "C62", LOOT_DEBUG = "S63", TOGGLE_MAP = "44" }) do Game.PlayerBinds(name, 1, key) end
    VOTANS_KEYBINDER = Votans({ TOGGLE_MAIL = "60,,,", Asst_First = "C60,,,", tmC_Mount_Random = "C62,,,", TOGGLE_MAP = "44,131,,", OFF_ADDON = "S64,,,", OTHER_OFF = "S63,,," })
    Game.forbidWrites = true
end

Test("while Votan's is on, nothing is changed or recorded", function()
    BeginWithVotans(); Game.Reload()
    Equal(Game.writes, 0); Equal(next(KeybindMapper_SavedVariables.Default["@Example"]["$AccountWide"].shared), nil)
    assert(KeybindMapper.Sync.WhyReadOnly():find("Votan")); assert(KeybindMapper.Import.IsOffered())
    Equal(KeybindMapper.Sync.GetKeys("TOGGLE_MAIL"), "60,,,"); Game.PlayerBinds("TOGGLE_MAIL", 1, "61"); Game.Advance(200); Equal(KeybindMapper.Sync.GetKeys("TOGGLE_MAIL"), "61,,,")
    Equal(Game.writes, 0)
end)

Test("moving over gives the same keys on both characters", function()
    BeginWithVotans(); Game.limit = 2; Game.Reload()
    -- Votan's puts back at its load what the limit dropped.
    for name, key in pairs({ TOGGLE_MAIL = "60", Asst_First = "C60", tmC_Mount_Random = "C62", Tool_Lantern = "C61", LOOT_DEBUG = "S63" }) do Game.PlayerBinds(name, 1, key) end
    Game.Advance(200)
    local before = Game.Copy(VOTANS_KEYBINDER)
    local summary = KeybindMapper.Import.Run()
    Equal(#summary.left, 1); Equal(summary.left[1].name, "tmC_Mount_Random"); Equal(summary.collectibles, 2); Equal(Game.writes, 0)
    Equal(VOTANS_KEYBINDER.account.Keybindings.TOGGLE_MAIL[1].keyCode, before.account.Keybindings.TOGGLE_MAIL[1].keyCode)
    VOTANS_KEYBINDER, timCollectibles, Game.forbidWrites = nil, nil, nil; Game.RemoveActions("|cff0055-tim's Keybinds - Tools-|r")
    Game.Reload()
    Equal(Game.Keys("TOGGLE_MAIL"), "60,,,"); Equal(Game.Keys("LOOT_DEBUG"), "S63,,,"); Equal(KeybindMapper.Store.GetState("LOOT_DEBUG"), "only")
    Equal(SlotKeys("c101"), "C60,,,"); Equal(SlotKeys("c901"), "C61,,,"); Equal(#Game.chat, 0, table.concat(Game.chat, "; "))
    Game.Reload("char2")
    Equal(Game.Keys("TOGGLE_MAIL"), "60,,,", "an old key of Votan's"); Equal(Game.Keys("LOOT_OPEN"), "71,,,", "a key of its own"); Equal(SlotKeys("c101"), "C60,,,")
    Game.Reload("char1"); Equal(Game.Keys("TOGGLE_MAIL"), "60,,,", "still shared")
    Game.AddActions(GENERAL, "Was off", { { "OFF_ADDON", "Was off" } }); Game.Reload(); Equal(Game.Keys("OFF_ADDON"), "S64,,,", "an addon that was off")
end)

Test("with TimCollectibles still on, the keys do ours and it has none", function()
    BeginWithVotans(); Game.Reload(); KeybindMapper.Import.Run()
    VOTANS_KEYBINDER, Game.forbidWrites = nil, nil; Game.Reload()
    Equal(Game.Keys("Asst_First") .. Game.Keys("Tool_Lantern"), ",,,,,,"); Equal(SlotKeys("c101"), "C60,,,"); Equal(SlotKeys("c901"), "C61,,,")
    Game.Reload("char2")
    Equal(Game.Keys("Asst_First") .. Game.Keys("Tool_Lantern"), ",,,,,,"); Equal(SlotKeys("c901"), "72,,,", "this character's own"); Equal(SlotKeys("c101"), "C60,,,")
end)

Test("moving from TimCollectibles alone", function()
    AddExampleActions(); AddTim(); Game.Reload()
    Equal(KeybindMapper.Import.IsOffered(), false)
    Game.PlayerBinds("Asst_First", 1, "C60"); Game.Advance(100); Game.Reload("char2")
    KeybindMapper.Sync.Apply(KeybindMapper.Store.Untick({ "Asst_First" })); KeybindMapper.Sync.Apply(KeybindMapper.Store.Assign("Asst_First", 1, "C61"))
    Game.Reload("char1"); assert(KeybindMapper.Import.IsOffered())
    Equal(KeybindMapper.Import.Run().collectibles, 1); Equal(SlotKeys("c101"), "C60,,,"); Equal(Game.Keys("Asst_First"), ",,,"); Equal(KeybindMapper.Import.IsOffered(), false)
    Game.Reload("char2"); Equal(SlotKeys("c101"), "C61,,,"); Equal(Game.Keys("Asst_First"), ",,,")
end)
