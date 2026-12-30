-- Runs AutoNomNom outside the game, with the game's own ZO_SavedVars and NAME_CHANGE, and made-up saved settings.
local passed, failures = 0, {}
local function Test(name, callback)
    local ok, detail = pcall(callback)
    if ok then passed = passed + 1 else failures[#failures + 1] = name .. ": " .. tostring(detail) end
end
local function Equal(actual, expected, what)
    if actual ~= expected then
        error((what or "value") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
    end
end

local FOOD, OTHER_FOOD, NOT_FOOD = "|H0:item:1|h|h", "|H0:item:2|h|h", "|H0:item:3|h|h"
local ACCOUNT = "@Test"
local ITEMTYPES = { [FOOD] = 1, [OTHER_FOOD] = 1, [NOT_FOOD] = 9 }

-- One login. `file` stands for the settings files on disk and is changed in place, as the game would.
local function Login(file, name, id, options)
    options = options or {}
    local game = {
        now = 1000, chat = {}, used = {}, updates = {}, menu = {}, menuCallbacks = {}, handlers = {},
        bag = options.bag or { [0] = { link = FOOD, count = 5 } },
        buff = options.buff or { false, 0, nil }, libraries = {},
    }
    _G.AutoNomNom_SavedVariables = file.addon
    _G.ZO_Ingame_SavedVariables = file.game
    _G.AutoNomNom_Diagnostics = nil
    _G.AutoNomNom, _G.NAME_CHANGE = nil, nil

    EVENT_ADD_ON_LOADED = 1
    EVENT_MANAGER = {
        RegisterForEvent = function(_, _, _, handler) game.handlers[#game.handlers + 1] = handler end,
        UnregisterForEvent = function() end,
        RegisterForUpdate = function(_, updateName, interval, callback)
            if options.isTimerRefused then return false end
            game.updates[#game.updates + 1] = { name = updateName, interval = interval, callback = callback }
            return true
        end,
    }
    ZO_Object = {}
    function ZO_Object:Subclass() return setmetatable({}, { __index = self }) end
    function ZO_Object.New(class) return setmetatable({}, { __index = class }) end
    GetNumCharacters = function() return 0 end
    zo_strformat = function(_, text) return text end
    GetDisplayName = function() return ACCOUNT end
    GetUnitName = function() return name end
    GetCurrentCharacterId = function() return id end
    SOUNDS, SLASH_COMMANDS = {}, {}
    GetFrameTimeSeconds = function() return game.now end
    GetGameTimeMilliseconds = function() return 0 end
    GetTimeStamp = function() return 1 end
    d = function(text) game.chat[#game.chat + 1] = text end
    PlaySound = function() end
    ZO_CreateStringId = function() end
    zo_callLater = function() end
    ZO_PreHook = function(target) game.hook = target end
    ShowMenu = function() error("the game shows the menu, not the addon") end
    BAG_BACKPACK, ITEMTYPE_FOOD, ITEMTYPE_DRINK, MENU_ADD_OPTION_LABEL = 1, 1, 2, 7
    GetBagSize = function() return 3 end
    GetItemLink = function(_, slot) return game.bag[slot] and game.bag[slot].link or "" end
    GetItemLinkName = function(link) return link end
    GetItemTotalCount = function(_, slot) return game.bag[slot].count end
    GetItemId = function() return 1 end
    GetItemType = function(_, slot) return game.bag[slot] and ITEMTYPES[game.bag[slot].link] or 0 end
    IsItemUsable = function() return true, false end
    CanInteractWithItem = function() return true end
    CallSecureProtected = function(_, _, slot) game.used[#game.used + 1] = slot return true end
    for _, check in ipairs({ "IsUnitInCombat", "IsUnitDeadOrReincarnating", "IsUnitSwimming",
        "IsPlayerInteractingWithObject", "IsScryingInProgress", "IsDiggingGameActive" }) do
        _G[check] = function() return false end
    end
    ZO_Inventory_GetBagAndIndex = function(slot) return slot.bagId, slot.slotIndex end
    CENTER_SCREEN_ANNOUNCE = {
        CreateMessageParams = function()
            return { SetText = function() end, SetCSAType = function() end, MarkSuppressIconFrame = function() end }
        end,
        DisplayMessage = function() end,
    }
    LIB_FOOD_DRINK_BUFF = { IsFoodBuffActiveAndGetTimeLeft = function() return unpack(game.buff, 1, 3) end }
    LibAddonMenu2 = { RegisterAddonPanel = function() end, RegisterOptionControls = function() end }
    LibCustomMenu = {
        CATEGORY_LATE = 6,
        RegisterContextMenu = function(_, callback, category)
            game.menuCallbacks[#game.menuCallbacks + 1] = { callback = callback, category = category }
        end,
    }
    AddCustomMenuItem = function(text, callback) game.menu[#game.menu + 1] = { text = text, callback = callback } end

    assert(loadstring(TableUtilsSource))()
    assert(loadstring(SavedVarsSource, "zo_savedvars.lua"))()
    assert(loadstring(NameChangeSource, "namechange.lua"))()
    if options.isGameOnly then
        for _, handler in ipairs(game.handlers) do handler(EVENT_ADD_ON_LOADED, "ZO_Ingame") end
        file.game = _G.ZO_Ingame_SavedVariables
        return
    end
    local before = {}
    for key in pairs(_G) do before[key] = true end
    assert(loadstring(MainSource, "AutoNomNom.lua"))()
    assert(loadstring(UnitTestsSource, "AutoNomNom_UnitTests.lua"))()
    assert(loadstring(UtilsSource, "Utils.lua"))()
    game.newGlobals = {}
    for key in pairs(_G) do
        if not before[key] then game.newGlobals[#game.newGlobals + 1] = key end
    end
    for _, addonName in ipairs({ "ZO_Ingame", "AutoNomNom" }) do
        for _, handler in ipairs(game.handlers) do handler(EVENT_ADD_ON_LOADED, addonName) end
    end
    file.addon, file.game = _G.AutoNomNom_SavedVariables, _G.ZO_Ingame_SavedVariables
    function game.Tick() game.now = game.now + 1 game.updates[1].callback() end
    return AutoNomNom, game
end

-- What the version of 2026-09-30 does with the settings at login.
local function LoginWithOldVersion(file, name, id)
    Login(file, name, id, { isGameOnly = true })
    return ZO_SavedVars:NewCharacterNameSettings("AutoNomNom_SavedVariables", 1.0, "Character",
        { isAutoEatFood = true, foodLink = "" })
end

local function OldFile(names)
    local account = { ["$AccountWide"] = { ["Account"] = { version = 1, foodBufferSeconds = 120 } } }
    for name, link in pairs(names) do
        account[name] = { ["Character"] = { version = 1, isAutoEatFood = false, foodLink = link, foodBufferSeconds = 300 } }
    end
    return { addon = { ["Default"] = { [ACCOUNT] = account } } }
end

Test("the first login keeps the settings", function()
    local addon = Login(OldFile({ Alice = FOOD }), "Alice", "101")
    Equal(addon.character.foodLink, FOOD)
    Equal(addon.character.isAutoEatFood, false)
    Equal(addon.accountWide.foodBufferSeconds, 120)
end)

Test("later logins keep the newer settings", function()
    local file = OldFile({ Alice = FOOD })
    Login(file, "Alice", "101").character.foodLink = OTHER_FOOD
    for _ = 1, 3 do Equal(Login(file, "Alice", "101").character.foodLink, OTHER_FOOD) end
end)

Test("a character that logs in much later keeps its settings", function()
    local file = OldFile({ Alice = FOOD, Bob = OTHER_FOOD })
    for _ = 1, 5 do Login(file, "Alice", "101") end
    Equal(Login(file, "Bob", "102").character.foodLink, OTHER_FOOD)
    Equal(Login(file, "Alice", "101").character.foodLink, FOOD)
end)

Test("two characters with one name on two servers both keep the settings, then go their own way", function()
    local file = OldFile({ Alice = FOOD })
    Login(file, "Alice", "101").character.foodLink = OTHER_FOOD
    Equal(Login(file, "Alice", "999").character.foodLink, FOOD, "second server")
    Equal(Login(file, "Alice", "101").character.foodLink, OTHER_FOOD, "first server")
end)

Test("a character renamed before its first login keeps its settings", function()
    local file = OldFile({ Alice = FOOD, Carol = OTHER_FOOD })
    file.game = { ["Default"] = { [ACCOUNT] = { ["$AccountWide"] = { ["NameChange"] = { version = 1, ["101"] = "Alice" } } } } }
    Equal(Login(file, "Carol", "101").character.foodLink, FOOD)
    Equal(Login(file, "Carol", "101").character.foodLink, FOOD, "second login")
end)

Test("a character renamed later keeps its settings", function()
    local file = OldFile({ Alice = FOOD })
    Login(file, "Alice", "101").character.foodLink = OTHER_FOOD
    Equal(Login(file, "Carol", "101").character.foodLink, OTHER_FOOD)
end)

Test("a new character and a new player start with the defaults", function()
    Equal(Login(OldFile({ Alice = FOOD }), "Dave", "104").character.foodLink, "")
    local addon = Login({}, "Eve", "105")
    Equal(addon.character.foodLink, "")
    Equal(addon.character.isAutoEatFood, true)
end)

Test("going back to the old version finds the settings, and coming again keeps the newer ones", function()
    local file = OldFile({ Alice = FOOD })
    Login(file, "Alice", "101").character.foodLink = OTHER_FOOD
    Equal(LoginWithOldVersion(file, "Alice", "101").foodLink, FOOD, "old version")
    Equal(Login(file, "Alice", "101").character.foodLink, OTHER_FOOD, "new version")
end)

Test("the old version can go on using a file the new one has written, for a character new to it", function()
    local file = {}
    Login(file, "Alice", "101").character.foodLink = FOOD
    Equal(LoginWithOldVersion(file, "Alice", "101").foodLink, "")
    Equal(Login(file, "Alice", "101").character.foodLink, FOOD)
end)

Test("damaged settings are reported and not used", function()
    local file = OldFile({ Alice = FOOD })
    file.addon["Default"][ACCOUNT]["Alice"]["Character"] = "damaged"
    local addon, game = Login(file, "Alice", "101")
    Equal(addon.character.foodLink, "")
    assert(game.chat[1]:find("damaged"), "not reported")
end)

Test("only the addon's own global names are added", function()
    local _, game = Login({}, "Alice", "101")
    table.sort(game.newGlobals)
    Equal(table.concat(game.newGlobals, " "), "AutoNomNom")
    for _, name in ipairs({ "DebugMessage", "UserMessage", "UserError", "UserWarning", "ShowSnapshot" }) do
        Equal(rawget(_G, name), nil, name)
    end
end)

Test("the timer is registered once under the addon's name", function()
    local _, game = Login({}, "Alice", "101")
    Equal(#game.updates, 1)
    Equal(game.updates[1].name, "AutoNomNom")
    Equal(game.updates[1].interval, 1000)
end)

Test("a refused timer is reported", function()
    local ok, detail = pcall(Login, {}, "Alice", "101", { isTimerRefused = true })
    Equal(ok, false)
    assert(tostring(detail):find("could not start its timer"), detail)
end)

for _, isDebug in ipairs({ false, true }) do
    Test("food is eaten when the buff runs out, debug " .. tostring(isDebug), function()
        local file = OldFile({ Alice = FOOD })
        file.addon["Default"][ACCOUNT]["Alice"]["Character"].isAutoEatFood = true
        file.addon["Default"][ACCOUNT]["$AccountWide"]["Account"].debugEnabled = isDebug
        local _, game = Login(file, "Alice", "101")
        game.Tick()
        Equal(#game.used, 0, "waits one tick")
        game.Tick()
        Equal(#game.used, 1, "then eats")
        for _, line in ipairs(game.chat) do assert(not line:find("LOOP:"), "the timer prints its steps") end
    end)
end

Test("debug mode doesn't fill the chat when the food has run out", function()
    local file = OldFile({ Alice = FOOD })
    file.addon["Default"][ACCOUNT]["Alice"]["Character"].isAutoEatFood = true
    file.addon["Default"][ACCOUNT]["$AccountWide"]["Account"].debugEnabled = true
    local _, game = Login(file, "Alice", "101", { bag = {} })
    for _ = 1, 20 do game.Tick() end
    Equal(#game.chat, 1, "only the warning that the food has run out")
end)

Test("/autonomnomloop shows its steps in debug mode", function()
    local file = OldFile({ Alice = FOOD })
    file.addon["Default"][ACCOUNT]["$AccountWide"]["Account"].debugEnabled = true
    local _, game = Login(file, "Alice", "101")
    SLASH_COMMANDS["/autonomnomloop"]("")
    assert(table.concat(game.chat, "\n"):find("LOOP: GetState"), "no steps shown")
end)

Test("the food menu entry is added through LibCustomMenu and chooses the food", function()
    local addon, game = Login({}, "Alice", "101", { bag = { [0] = { link = FOOD, count = 2 }, [1] = { link = NOT_FOOD, count = 1 } } })
    Equal(game.hook, nil, "hook")
    Equal(#game.menuCallbacks, 1)
    Equal(game.menuCallbacks[1].category, 6)
    local callback = game.menuCallbacks[1].callback
    callback({ bagId = 1, slotIndex = 1 }, {})
    callback({}, {})
    Equal(#game.menu, 0, "entries for other things")
    callback({ bagId = 1, slotIndex = 0 }, {})
    Equal(#game.menu, 1)
    Equal(game.menu[1].text, "NomNom Next")
    game.menu[1].callback()
    Equal(addon.character.foodLink, FOOD)
end)

Test("the in-game suite passes and changes no settings", function()
    local addon, game = Login(OldFile({ Alice = FOOD }), "Alice", "101")
    game.Tick()
    local result, total = addon.UnitTests.ReleaseSuite()
    Equal(result, total)
    Equal(addon.character.foodLink, FOOD)
    Equal(#game.used, 0)
end)

print(passed .. " passed, " .. #failures .. " failed")
if #failures > 0 then error(table.concat(failures, "\n"), 0) end
