-- A stand-in for the parts of the game that Keybind Mapper uses. Everything in it is invented: no player's keys.
-- Time moves only in Advance. Game.Reload saves and loads as the game does, with its limit on changed keys.
Game = { now = 1000, clock = 1798840000, chat = {}, limit = 100, writes = 0, character = "char1", characters = {}, layers = {}, saved = {}, names = {} }

local keyCodes = { KEY_INVALID = 0, KEY_BACKSPACE = 1, KEY_TAB = 2, KEY_ENTER = 3, KEY_CTRL = 4, KEY_ALT = 5, KEY_COMMAND = 6, KEY_SHIFT = 7,
    KEY_LWINDOWS = 8, KEY_RWINDOWS = 9, KEY_PAUSE = 10, KEY_CAPSLOCK = 11, KEY_ESCAPE = 12, KEY_SPACEBAR = 13, KEY_PAGEUP = 14, KEY_PAGEDOWN = 15,
    KEY_END = 16, KEY_HOME = 17, KEY_INSERT = 18, KEY_DELETE = 19, KEY_PRINTSCREEN = 20, KEY_SCROLLLOCK = 21, KEY_NUMLOCK = 68, KEY_NUMPAD_STAR = 69,
    KEY_NUMPAD_MINUS = 70, KEY_NUMPAD_SLASH = 71, KEY_NUMPAD_DOT = 72, KEY_NUMPAD_ADD = 73, KEY_NUMPAD_ENTER = 74, KEY_OEM_MINUS = 99, KEY_OEM_PLUS = 100,
    KEY_OEM_4_LEFT_SQUARE_BRACKET = 101, KEY_OEM_6_RIGHT_SQUARE_BRACKET = 102, KEY_OEM_5_BACK_SLASH = 103, KEY_OEM_1_SEMICOLON = 104,
    KEY_OEM_7_SINGLE_QUOTE = 105, KEY_OEM_COMMA = 106, KEY_OEM_PERIOD = 107, KEY_OEM_2_FORWARD_SLASH = 108, KEY_OEM_3_TICK = 109, KEY_LEFTARROW = 110,
    KEY_RIGHTARROW = 111, KEY_UPARROW = 112, KEY_DOWNARROW = 113, KEY_MOUSE_LEFT = 114, KEY_MOUSE_RIGHT = 115, KEY_MOUSE_MIDDLE = 116, KEY_MOUSE_4 = 117,
    KEY_MOUSE_5 = 118, KEY_MOUSE_LEFTRIGHT = 119, KEY_MOUSEWHEEL_DOWN = 120, KEY_MOUSEWHEEL_UP = 121, KEY_OEM_102_GERMAN_LESS_THAN = 122,
    KEY_GAMEPAD_BUTTON_1 = 130, KEY_GAMEPAD_BUTTON_2 = 131, KEY_OEM_8_BACK_TICK = 193 }
for digit = 0, 9 do keyCodes["KEY_" .. digit] = 22 + digit; keyCodes["KEY_NUMPAD" .. digit] = 58 + digit end
for letter = 0, 25 do keyCodes["KEY_" .. string.char(65 + letter)] = 32 + letter end
for number = 1, 24 do keyCodes["KEY_F" .. number] = 74 + number end
Game.keyNames = {}
for name, code in pairs(keyCodes) do _G[name] = code; Game.keyNames[code] = name:sub(5) end
Game.keyNames[4], Game.keyNames[5], Game.keyNames[7] = "Ctrl", "Alt", "Shift"
function GetKeyName(key) return Game.keyNames[key] or ("Key " .. key) end
function IsKeyCodeGamepadKey(key) return key >= 130 and key < 193 end
function IsKeyCodeMouseKey(key) return key >= 114 and key <= 121 end
function IsKeyCodeKeyboardKey(key) return not IsKeyCodeGamepadKey(key) and not IsKeyCodeMouseKey(key) end
function GetKeyboardLayout() return "English" end

-- texts
function internalassert(condition, text) assert(condition, text) end
EsoStrings = {}
function ZO_CreateStringId(name, text) assert(_G[name] == nil, name .. " is there already"); EsoStrings[#EsoStrings + 1] = text; _G[name] = #EsoStrings end
function SafeAddString(id, text) EsoStrings[id] = text end
function GetString(id, context)
    if type(id) == "string" then id = _G[id .. tostring(context)] end
    return EsoStrings[id] or ""
end
function zo_strlower(text) return text:lower() end
function zo_strupper(text) return text:upper() end
function zo_strformat(format, ...)
    local values = { ... }
    if type(format) == "number" then format = GetString(format) end
    return (format:gsub("<<[%a:]*(%d)>>", function(index) return tostring(values[tonumber(index)]) end))
end
function zo_max(a, b) return math.max(a, b) end
function zo_min(a, b) return math.min(a, b) end
function zo_floor(a) return math.floor(a) end
function zo_ceil(a) return math.ceil(a) end
function d(text) Game.chat[#Game.chat + 1] = text end
CHAT_ROUTER = { AddSystemMessage = function(_, text) Game.chat[#Game.chat + 1] = text end }
for _, name in ipairs({ "LAYER_GENERAL", "LAYER_NOTIFICATIONS", "LAYER_USER_INTERFACE_SHORTCUTS", "LAYER_DIALOG", "LAYER_HOUSING_EDITOR",
    "LAYER_HOUSING_EDITOR_PLACEMENT_MODE", "LAYER_HUD_HOUSING", "LAYER_SIEGE", "LAYER_BATTLEGROUNDS", "CATEGORY_CAMERA", "CATEGORY_COMBAT",
    "CATEGORY_GENERAL", "CATEGORY_INTERACTION", "CATEGORY_MOVEMENT", "CATEGORY_TARGETING", "CATEGORY_USER_INTERFACE",
    "CATEGORY_USER_INTERFACE_GAMEPAD", "CATEGORY_UTILITY_WHEEL_GAMEPAD", "CATEGORY_UTILITY_WHEEL_KEYBOARD" }) do
    ZO_CreateStringId("SI_KEYBINDINGS_" .. name, (name:gsub("^%u+_", ""):gsub("_", " "):lower():gsub("^%l", string.upper)))
end

-- time and events
local calls, events, updates = {}, {}, {}
function GetFrameTimeMilliseconds() return Game.now end
function GetGameTimeMilliseconds() return Game.now end
function GetTimeStamp() return Game.clock + math.floor(Game.now / 1000) end
function zo_callLater(run, delay) calls[#calls + 1] = { at = Game.now + delay, run = run }; return #calls end
EVENT_MANAGER = {
    RegisterForEvent = function(_, name, event, run) events[event] = events[event] or {}; events[event][name] = run end,
    UnregisterForEvent = function(_, name, event) if events[event] then events[event][name] = nil end end,
    AddFilterForEvent = function() end,
    RegisterForUpdate = function(_, name, _, run) assert(not updates[name], name .. " runs already"); updates[name] = run end,
    UnregisterForUpdate = function(_, name) updates[name] = nil end,
}
for number, name in ipairs({ "ADD_ON_LOADED", "PLAYER_ACTIVATED", "PLAYER_COMBAT_STATE", "KEYBINDING_SET", "KEYBINDING_CLEARED", "KEYBINDINGS_LOADED",
    "INPUT_LANGUAGE_CHANGED", "COLLECTIBLE_USE_RESULT", "COLLECTION_UPDATED", "COLLECTIBLE_UPDATED", "COLLECTIBLES_UNLOCK_STATE_CHANGED" }) do
    _G["EVENT_" .. name] = number
end
function Game.Fire(event, ...)
    local runs = {}
    for _, run in pairs(events[event] or {}) do runs[#runs + 1] = run end
    for _, run in ipairs(runs) do run(event, ...) end
end
function Game.Advance(duration)
    local stop = Game.now + duration
    while Game.now < stop do
        Game.now = Game.now + 50
        local due, later = {}, {}
        for _, call in ipairs(calls) do if call.at <= Game.now then due[#due + 1] = call else later[#later + 1] = call end end
        calls = later
        for _, call in ipairs(due) do call.run() end
        local running = {}
        for _, run in pairs(updates) do running[#running + 1] = run end
        for _, run in ipairs(running) do run() end
        if Game.OnTime then Game.OnTime() end
    end
end
function Game.CountTimers() local count = #calls; for _ in pairs(updates) do count = count + 1 end; return count end
function IsUnitInCombat() return Game.inCombat == true end
function Game.SetCombat(inCombat) Game.inCombat = inCombat; Game.Fire(EVENT_PLAYER_COMBAT_STATE, inCombat) end
function GetCurrentCharacterId() return Game.character end
function GetDisplayName() return "@Example" end

-- actions and their keys. A key is written as in the addon: "CS35".
local modifierKeys = { C = KEY_CTRL, A = KEY_ALT, S = KEY_SHIFT, M = KEY_COMMAND }
local function Binds() return Game.characters[Game.character] end
local function ToGame(combination)
    if combination == nil or combination == "" then return 0, 0, 0, 0, 0 end
    local letters, key = combination:match("^(%a*)(%d+)$")
    local found = {}
    for letter in letters:gmatch(".") do found[#found + 1] = modifierKeys[letter] end
    return tonumber(key), found[1] or 0, found[2] or 0, found[3] or 0, found[4] or 0
end
local function FromGame(key, ...)
    local has = {}
    for _, modifier in ipairs({ ... }) do has[modifier] = true end
    local letters = ""
    for _, letter in ipairs({ "C", "A", "S", "M" }) do if has[modifierKeys[letter]] then letters = letters .. letter end end
    return key == 0 and "" or letters .. key
end
-- actions: a list of { name, text, defaults = { "35" }, hidden =, fixed = }
function Game.AddActions(layerName, heading, actions)
    local layer
    for _, other in ipairs(Game.layers) do if other.name == layerName then layer = other end end
    if not layer then layer = { name = layerName, categories = {} }; Game.layers[#Game.layers + 1] = layer end
    local category
    for _, other in ipairs(layer.categories) do if other.heading == heading then category = other end end
    if not category then category = { heading = heading, actions = {} }; layer.categories[#layer.categories + 1] = category end
    for _, action in ipairs(actions) do
        category.actions[#category.actions + 1] = action
        action.defaults = action.defaults or {}
        action.id = layerName .. "/" .. action[1]
    end
end
function Game.RemoveActions(heading)
    for _, layer in ipairs(Game.layers) do
        for index = #layer.categories, 1, -1 do if layer.categories[index].heading == heading then table.remove(layer.categories, index) end end
    end
end
local function Find(l, c, a) return Game.layers[l].categories[c].actions[a] end
function GetNumActionLayers() return #Game.layers end
function GetActionLayerInfo(l) return Game.layers[l].name, #Game.layers[l].categories end
function GetActionLayerCategoryInfo(l, c) return Game.layers[l].categories[c].heading, #Game.layers[l].categories[c].actions end
function GetActionInfo(l, c, a) local action = Find(l, c, a); return action[1], not action.fixed, action.hidden == true end
function GetMaxBindingsPerAction() return 4 end
function GetActionDefaultBindingInfo(l, c, a, slot) return ToGame(Find(l, c, a).defaults[slot]) end
-- The stored value of a slot is missing while it is at the default, and "" when the key was taken off.
local function Current(action, slot)
    local own = Binds()[action.id .. "/" .. slot]
    if own ~= nil then return own end
    return action.defaults[slot] or ""
end
function GetActionBindingInfo(l, c, a, slot) return ToGame(Current(Find(l, c, a), slot)) end
function GetActionIndicesFromName(name)
    for l, layer in ipairs(Game.layers) do for c, category in ipairs(layer.categories) do for a, action in ipairs(category.actions) do
        if action[1] == name then return l, c, a end
    end end end
end
function GetBindingIndicesFromKeys(l, ...)
    local wanted = FromGame(...)
    for c, category in ipairs(Game.layers[l].categories) do for a, action in ipairs(category.actions) do for slot = 1, 4 do
        if Current(action, slot) == wanted and wanted ~= "" and not action.hidden then return c, a, slot end
    end end end
end
function IsCurrentBindingDefault(name, slot)
    local action = Find(GetActionIndicesFromName(name))
    return Current(action, slot) == (action.defaults[slot] or "")
end
function GetNumSavedKeybindings() local count = 0; for _ in pairs(Binds()) do count = count + 1 end; return count end
function GetMaxNumSavedKeybindings() return Game.limit end
local function Set(action, slot, combination)
    Binds()[action.id .. "/" .. slot] = combination ~= (action.defaults[slot] or "") and combination or nil
end
local function Bind(l, c, a, slot, ...)
    local combination = FromGame(...)
    local otherC, otherA, otherSlot = GetBindingIndicesFromKeys(l, ...)
    if otherC then
        Set(Find(l, otherC, otherA), otherSlot, "")
        Game.Fire(EVENT_KEYBINDING_CLEARED, l, otherC, otherA, otherSlot)
    end
    Set(Find(l, c, a), slot, combination)
    Game.Fire(EVENT_KEYBINDING_SET, l, c, a, slot, ...)
end
local function Unbind(l, c, a, slot)
    Set(Find(l, c, a), slot, "")
    Game.Fire(EVENT_KEYBINDING_CLEARED, l, c, a, slot)
end
function CallSecureProtected(name, ...)
    assert(not (VOTANS_KEYBINDER and Game.forbidWrites), "A key was changed while Votan's Keybinder is on")
    if Game.inCombat or (Game.writesLeft and Game.writesLeft <= 0) then return false end
    if Game.writesLeft then Game.writesLeft = Game.writesLeft - 1 end
    Game.writes = Game.writes + 1
    local l, c, a = ...
    assert(not Find(l, c, a).fixed, "A fixed key was changed")
    if name == "BindKeyToAction" then Bind(...)
    elseif name == "UnbindKeyFromAction" then Unbind(...)
    else error("Not expected: " .. name) end
    return true
end
-- What the player does on the game's own screen
function Game.PlayerBinds(name, slot, combination)
    local l, c, a = GetActionIndicesFromName(name)
    Bind(l, c, a, slot, ToGame(combination))
end
function Game.PlayerClears(name, slot) local l, c, a = GetActionIndicesFromName(name); Unbind(l, c, a, slot) end
function Game.Keys(name)
    local action, keys = Find(GetActionIndicesFromName(name)), {}
    for slot = 1, 4 do keys[slot] = Current(action, slot) end
    return table.concat(keys, ",")
end
local function Reset(isGamepad)
    for _, layer in ipairs(Game.layers) do for _, category in ipairs(layer.categories) do for _, action in ipairs(category.actions) do
        for slot = 1, 4 do
            local key, default = ToGame(Current(action, slot)), ToGame(action.defaults[slot])
            if IsKeyCodeGamepadKey(key ~= 0 and key or default) == isGamepad then Binds()[action.id .. "/" .. slot] = nil end
        end
    end end end
    Game.Fire(EVENT_KEYBINDINGS_LOADED)
end
function ResetKeyboardBindsToDefault() Reset(false) end
function ResetGamepadBindsToDefault() Reset(true) end
function ClearBindsForUnknownActions() end
KEYBINDINGS_MANAGER = {
    SetChordingAlwaysEnabled = function(self, on) self.chording = on end,
    InitializeKeybindData = function(self) self.reads = (self.reads or 0) + 1 end,
    RegisterCallback = function() end,
}

-- saving and loading
ZO_SavedVars = { NewAccountWide = function(_, name, version, _, defaults)
    _G[name] = _G[name] or {}
    local root = _G[name]
    root.Default = root.Default or {}
    root.Default["@Example"] = root.Default["@Example"] or {}
    local all = root.Default["@Example"]
    if not all["$AccountWide"] or all["$AccountWide"].version ~= version then all["$AccountWide"] = { version = version } end
    for key, value in pairs(defaults) do if all["$AccountWide"][key] == nil then all["$AccountWide"][key] = Game.Copy(value) end end
    return all["$AccountWide"]
end }
function Game.Copy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, item in pairs(value) do copy[key] = Game.Copy(item) end
    return copy
end
-- The game keeps only so many changed keys, and which ones go isn't up to anyone. Here it is the first ones by name.
local function CutToLimit()
    local ids = {}
    for id in pairs(Binds()) do ids[#ids + 1] = id end
    table.sort(ids)
    for index = 1, #ids - Game.limit do Binds()[ids[index]] = nil end
end
ZO_Hooks = {}
function ZO_PreHook(object, name, run)
    if type(object) == "string" then object, name, run = _G, object, name end
    local original = object[name]
    ZO_Hooks[#ZO_Hooks + 1] = { object, name, original }
    object[name] = function(...) if not run(...) then return original(...) end end
end
function ZO_PostHook(object, name, run)
    if type(object) == "string" then object, name, run = _G, object, name end
    local original = object[name]
    ZO_Hooks[#ZO_Hooks + 1] = { object, name, original }
    object[name] = function(...) local result = original(...); run(...); return result end
end
SLASH_COMMANDS = {}
-- Logs out and in again, with another character if one is given. off: our addon is not loaded.
function Game.Reload(character, off)
    if Binds() then CutToLimit() end
    KeybindMapper_SavedVariables = Game.Copy(KeybindMapper_SavedVariables)
    for index = #ZO_Hooks, 1, -1 do local hook = ZO_Hooks[index]; hook[1][hook[2]] = hook[3] end
    ZO_Hooks, calls, events, updates, KeybindMapper = {}, {}, {}, {}, nil
    for name in pairs(_G) do if type(name) == "string" and name:find("^SI_BINDING_NAME_KEYBINDMAPPER_") then _G[name] = nil end end
    Game.character = character or Game.character
    Game.characters[Game.character] = Game.characters[Game.character] or {}
    Game.chat, Game.writes = {}, 0
    for _, layer in ipairs(Game.layers) do for _, category in ipairs(layer.categories) do for _, action in ipairs(category.actions) do
        if action[2] and _G["SI_BINDING_NAME_" .. action[1]] == nil then ZO_CreateStringId("SI_BINDING_NAME_" .. action[1], action[2]) end
    end end end
    if off then return end
    LoadAddon()
    Game.Fire(EVENT_ADD_ON_LOADED, "KeybindMapper")
    Game.Fire(EVENT_PLAYER_ACTIVATED, true)
    Game.Advance(200)
end
function Game.Start()
    Game.layers, Game.characters, Game.character, Game.limit, Game.inCombat, Game.writesLeft = {}, {}, "char1", 100, false, nil
    KeybindMapper_SavedVariables, KeybindMapper_Diagnostics, VOTANS_KEYBINDER, timCollectibles, Game.forbidWrites = nil, nil, nil, nil, nil
end

-- collectibles: 101 and 102 are assistants, 201 and 202 companions (202 isn't this character's), 901 a memento, 401 a hat
for number, kind in ipairs({ "ASSISTANT", "COMPANION", "MEMENTO", "HAT", "EMOTE", "VANITY_PET", "COSTUME", "HAIR", "FACIAL_HAIR_HORNS", "HEAD_MARKING", "BODY_MARKING",
    "FACIAL_ACCESSORY", "PIERCING_JEWELRY", "SKIN", "POLYMORPH", "PERSONALITY" }) do
    _G["COLLECTIBLE_CATEGORY_TYPE_" .. kind] = number
    ZO_CreateStringId("SI_COLLECTIBLECATEGORYTYPE" .. number, kind:sub(1, 1) .. kind:sub(2):lower():gsub("_", " "))
end
ZO_CreateStringId("SI_COLLECTIBLE_NAME_FORMATTER", "<<1>>")
GAMEPLAY_ACTOR_CATEGORY_PLAYER, COLLECTIBLE_USAGE_BLOCK_REASON_NOT_BLOCKED = 0, 0
COLLECTIBLE_ASSOCIATED_QUEST_STATE_ACCEPTED, COLLECTIBLE_ASSOCIATED_QUEST_STATE_COMPLETED, COLLECTIBLE_ASSOCIATED_QUEST_STATE_INACTIVE = 1, 2, 3
Game.collectibles = { [101] = { "First Helper, the Banker", 1 }, [102] = { "Second Helper", 1 }, [201] = { "Friend", 2 }, [202] = { "Stranger", 2 }, [901] = { "Lantern", 3 },
    [401] = { "Hat", 4 }, [402] = { "Locked Hat", 4, locked = true }, [6376] = { "Ezabi the Banker", 1 } }
function Game.ResetCollectibles()
    Game.out, Game.uses, Game.arrives, Game.change, Game.slow, Game.noDismissUntil, Game.refuseSummon = { [1] = 0, [2] = 0 }, {}, nil, nil, nil, nil, nil
    for _, collectible in pairs(Game.collectibles) do collectible.cooldown = nil end
end
local start = Game.Start
function Game.Start() start(); Game.ResetCollectibles() end
local function IdsOf(kind)
    local ids = {}
    for id, collectible in pairs(Game.collectibles) do if collectible[2] == kind then ids[#ids + 1] = id end end
    table.sort(ids)
    return ids
end
function GetTotalCollectiblesByCategoryType(kind) return #IdsOf(kind) end
function GetCollectibleIdFromType(kind, index) return IdsOf(kind)[index] end
function IsCollectibleUnlocked(id) return not Game.collectibles[id].locked end
function IsCollectibleUsable() return true end
function GetCollectibleName(id) return Game.collectibles[id] and Game.collectibles[id][1] or ("Collectible " .. id) end
function GetCollectibleCategoryType(id) return Game.collectibles[id] and Game.collectibles[id][2] or 3 end
function GetCategoryInfoFromCollectibleId() return 1 end
function GetCollectibleCategoryInfo() return "Tools" end
function GetCollectibleAssociatedQuestState(id) return id == 202 and COLLECTIBLE_ASSOCIATED_QUEST_STATE_INACTIVE or COLLECTIBLE_ASSOCIATED_QUEST_STATE_COMPLETED end
function GetCollectibleCooldownAndDuration(id) return Game.collectibles[id].cooldown or 0, 10000 end
function GetActiveCollectibleByType(kind) return Game.out[kind] end
function HasPendingCompanion() return Game.arrives ~= nil end
function GetNumEmotes() return 2 end
function GetEmoteInfo(index) return "/wave", 1, 180 + index, index == 1 and "Wave" or "Bow", true end
function GetEmoteIndex(id) return id > 180 and id <= 182 and id - 180 or nil end
function GetEmoteCollectibleId() return nil end
function PlayEmoteByIndex(index) Game.emote = index end
function Game.SendCompanion(id, duration) Game.arrives = { at = Game.now + duration, id = id } end
function UseCollectible(id)
    Game.uses[#Game.uses + 1] = id
    local kind = Game.collectibles[id][2]
    if kind == 2 then Game.SendCompanion(id, 3000)
    elseif kind ~= 1 then return
    elseif Game.arrives or (Game.out[1] == id and Game.now < (Game.noDismissUntil or 0)) or (Game.out[1] ~= id and Game.refuseSummon) then
        Game.Fire(EVENT_COLLECTIBLE_USE_RESULT, 9, false)
    else
        Game.change = { at = Game.now + (Game.slow or 90), out = Game.out[1] == id and 0 or id }
        Game.Fire(EVENT_COLLECTIBLE_USE_RESULT, 0, true)
    end
end
function Game.OnTime()
    if Game.change and Game.now >= Game.change.at then Game.out[1], Game.change = Game.change.out, nil end
    if Game.arrives and Game.now > Game.arrives.at then Game.out[2], Game.arrives = Game.arrives.id, nil end
end
