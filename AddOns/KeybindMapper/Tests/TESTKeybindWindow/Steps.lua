-- The steps that Tim does by hand, with Votan's Keybinder on, so that no key can change. A step has a part: Check() returns what is
-- wrong. opensWindow: Keybind Mapper's window opens by itself when the step begins.
TESTKeybindWindow = { Name = "TESTKeybindWindow", Version = "1.0.1" }
local addon = TESTKeybindWindow
local mapper = KeybindMapper

local OPEN_MS = 300 -- After the Test Project has given the cursor back
local EDGE = 20

-- What the addon saw since the step began
local seen = {}
local isPlaced, keysBefore = false, nil
local current

local look = { opensWindow = true }
function look.Check() if not mapper.Window.IsShowing() then return "Keybind Mapper's window isn't open. Type /kbmap to open it." end end

local press = { opensWindow = true }
function press.Check() if not seen.pressedW then return "The window hasn't noticed W. Click on an empty part of it, and press W." end end

local hold = { opensWindow = true }
function hold.Check() if not seen.heldShift then return "The window hasn't noticed Shift. Hold it for a second while the window is open." end end

local search = { opensWindow = true }
function search.Check()
    if not KeybindMapper_Search or KeybindMapper_Search:GetText():lower() ~= "map" then return "The box \"Find an action\" doesn't hold just the word map." end
end

local close = { opensWindow = true }
function close.Check() if mapper.Window.IsShowing() then return "The window is still open." end end

local screen = {}
function screen.Check()
    if not seen.gameScreen then return "The game's Keybindings screen hasn't been open yet." end
    if not seen.openedFromScreen then return "Keybind Mapper's window hasn't been opened from there yet." end
end

addon.Lists = {
    { id = "window", label = "Window", steps = {
        { part = look, text = "Keybind Mapper's window has opened. Look it over. This box covers a part of it: drag the box away to see what is behind.\n"
            .. "Is all the text easy to read, with nothing cut off, overlapping or hidden?" },
        { part = press, text = "Press W on your keyboard.\nDoes W light up on the picture, and does the right side show what W does for you?" },
        { part = hold, text = "Hold Shift for a second, and let go.\nDo the colours on the picture change to the keys that you use with Shift, and change back when you let go?" },
        { part = search, text = "Click in the box \"Find an action\" and type: map\nDo the letters go only into the box, and does the list below show only actions that have to do with \"map\"?" },
        { part = close, text = "Press Esc. If you are still in the search box, the first press leaves the box, and the next one closes the window.\nDoes the window close?" },
        { part = screen, text = "Press Esc for the game's menu, choose Controls and then Keybindings. Click \"Open Keybind Mapper\" at the bottom.\n"
            .. "Did that screen look as it always does, apart from the new button, and does the window open?" },
    } },
}

local function ReadKeys()
    local keys = {}
    for _, entry in ipairs(mapper.Actions.GetAll()) do keys[entry.id] = mapper.Actions.ReadKeys(entry) end
    return keys
end

local function FindChangedKeys()
    local changed = {}
    for id, keys in pairs(ReadKeys()) do
        if keysBefore[id] ~= keys then changed[#changed + 1] = id end
    end
    return changed
end

-- At the bottom left, where it hides the least: the lists go on below, and the buttons at the bottom right stay free.
local function PlaceStepWindow()
    isPlaced = true
    local window = TimsPrivateTestSuiteMinimized
    window:ClearAnchors()
    window:SetAnchor(BOTTOMLEFT, GuiRoot, BOTTOMLEFT, EDGE, -EDGE)
end

local function OpenWindow()
    local start = GetGameTimeMilliseconds()
    mapper.Window.Toggle()
    addon.Log("WINDOW OPENED", (GetGameTimeMilliseconds() - start) .. " ms", "scale " .. KeybindMapper_Window:GetScale())
end

function addon.BeforeStep(step)
    current, seen = step, {}
    if not isPlaced then PlaceStepWindow() end
    if not keysBefore then keysBefore = ReadKeys() end
    if not step.part.opensWindow then return end
    zo_callLater(function()
        if current == step and not mapper.Window.IsShowing() then OpenWindow() end
    end, OPEN_MS)
end

function addon.CheckStep(step)
    return seen.luaError and "An error came up: " .. seen.luaError or step.part.Check()
end

function addon.AfterList()
    current = nil
    addon.Log("KEYS CHANGED", table.concat(FindChangedKeys(), ", "))
end

function addon.OnLuaError(text)
    if text:find("KeybindMapper", 1, true) or text:find(addon.Name, 1, true) then seen.luaError = text end
end

-- "Move over" would change no key now, but it would fill Keybind Mapper's saved data, which sets the keys at the next load without Votan's.
local function BlockMoveOver()
    function mapper.Editor.MoveOver()
        addon.Log("MOVE OVER BLOCKED")
        if current then
            addon.reviewtests.ShowStepText("Moving over is switched off in this test, and nothing was moved. Please go on with the step:\n" .. current.text)
        end
    end
end

-- Watches what the window gets, without changing it, and keeps the test from moving any keys.
function addon.StartListening()
    BlockMoveOver()
    local onKeyDown, setHeld = mapper.Window.OnKeyDown, mapper.Editor.SetHeld
    function mapper.Window.OnKeyDown(key)
        local isTyping = WINDOW_MANAGER:GetFocusControl() ~= nil
        addon.Log("KEY", key, isTyping and "while typing" or "")
        onKeyDown(key)
        if key == KEY_W and not isTyping and mapper.Editor.GetKey() == KEY_W then seen.pressedW = true end
    end
    function mapper.Editor.SetHeld(letters)
        if letters:find("S", 1, true) then seen.heldShift = true end
        return setHeld(letters)
    end
    KEYBINDINGS_FRAGMENT:RegisterCallback("StateChange", function(_, newState)
        if newState == SCENE_FRAGMENT_SHOWING then seen.gameScreen = true end
    end)
    KeybindMapper_Window:SetHandler("OnEffectivelyShown", function()
        addon.Log("WINDOW SHOWS")
        if seen.gameScreen then seen.openedFromScreen = true end
    end, addon.Name)
    KeybindMapper_Window:SetHandler("OnEffectivelyHidden", function()
        addon.Log("WINDOW HIDDEN")
        -- The cursor goes with the window, and Tim needs it for Pass and Fail.
        if current and current.part == close then TimsPrivateTestSuite.SetGuidedMode(true, true) end
    end, addon.Name)
end

function addon.RunUnitTests()
    local passed, total, failures = 0, 0, {}
    local function Check(isRight, text)
        total = total + 1
        if isRight then passed = passed + 1 else failures[#failures + 1] = text end
    end
    Check(mapper.Sync.IsVotansOn() and mapper.Sync.WhyReadOnly() ~= nil, "Votan's Keybinder is off, so keys could change")
    Check(type(SLASH_COMMANDS["/kbmap"]) == "function", "/kbmap isn't there")
    local unknown = {}
    for index = 1, GetTotalCollectiblesByCategoryType(COLLECTIBLE_CATEGORY_TYPE_ASSISTANT) do
        local id = GetCollectibleIdFromType(COLLECTIBLE_CATEGORY_TYPE_ASSISTANT, index)
        if not mapper.Catalogue.ASSISTANTS[id] then unknown[#unknown + 1] = id .. " " .. GetCollectibleName(id) end
    end
    Check(#unknown == 0, "Assistants without a job: " .. table.concat(unknown, ", "))
    Check(#mapper.Actions.GetAll() > 100, "Only " .. #mapper.Actions.GetAll() .. " actions were read")
    return passed, total, failures
end
