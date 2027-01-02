-- Tests for WorldMarkers.lua and WorldMarkerPins.lua, with stand-ins for the game and for LibMapPins. Each test loads both files anew.
CT_CONTROL, CT_TEXTURE, CT_LABEL = "control", "texture", "label"
CENTER, TOP, BOTTOM, TEXT_ALIGN_CENTER = "center", "top", "bottom", "center"
SPACE_WORLD, DL_BACKGROUND, DEFAULT_SCENE_TRANSITION_TIME = "world", 0, 200
ZO_MAP_TOOLTIP_MODE = { INFORMATION = 1 }
GuiRoot = {}
zo_sqrt, zo_atan2 = math.sqrt, math.atan2
function zo_round(value) return math.floor(value + 0.5) end
function zo_distance3D(x1, y1, z1, x2, y2, z2) return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2 + (z1 - z2) ^ 2) end
function ZO_ShallowTableCopy(source)
    local copy = {}
    for key, value in pairs(source) do copy[key] = value end
    return copy
end

local PIN_TYPE = "LibTimsUtilities_WorldMarkerPin"
local game -- what the stand-ins know, made anew for each test

local function CreateControl(kind, parent)
    local control = { kind = kind, parent = parent, children = {}, calls = 0, hidden = false }
    if parent then parent.children[#parent.children + 1] = control end
    game.controls[#game.controls + 1] = control
    function control:GetName() return self.name end
    function control:IsHidden() return self.hidden end
    function control:SetHidden(value) self.calls, self.hidden = self.calls + 1, value end
    function control:Get3DRenderSpaceOrigin() return game.camera[1], game.camera[2], game.camera[3] end
    for _, name in ipairs({ "Font", "HorizontalAlignment", "Space", "Dimensions", "Anchor", "Scale", "TransformNormalizedOriginPoint",
        "TransformRotation", "TransformRotationZ", "TransformOffset", "TransformScale", "Color", "Text", "DrawLevel", "DrawLayer", "Alpha" }) do
        control["Set" .. name] = function(self, ...)
            self.calls = self.calls + 1
            self[name] = { ... }
            if name == "TransformRotation" then self.turns = (self.turns or 0) + 1 end
        end
    end
    function control:ClearAnchors() self.calls, self.Anchor = self.calls + 1, nil end
    function control:Create3DRenderSpace() end
    return control
end

WINDOW_MANAGER = {}
function WINDOW_MANAGER:CreateControl(_, parent, kind) return CreateControl(kind, parent) end
function WINDOW_MANAGER:CreateTopLevelWindow(name)
    local control = CreateControl("window")
    control.name = name
    game.windows[name] = control
    return control
end

EVENT_MANAGER = {}
function EVENT_MANAGER:RegisterForUpdate(name, _, callback)
    assert(not game.updates[name], "registered twice")
    game.updates[name] = callback
end
function EVENT_MANAGER:UnregisterForUpdate(name) game.updates[name] = nil end
function EVENT_MANAGER:RegisterForEvent() error("no events expected") end

ZO_HUDFadeSceneFragment = {}
function ZO_HUDFadeSceneFragment:New(control) return { control = control } end
local function CreateScene(name)
    local scene = {}
    function scene:AddFragment(fragment)
        game.fragmentChanges = game.fragmentChanges + 1
        game.scenes[name] = fragment
        if game.scene == name then fragment.control.hidden = false end
    end
    function scene:RemoveFragment(fragment)
        game.fragmentChanges = game.fragmentChanges + 1
        game.scenes[name] = nil
        if game.scene == name then fragment.control.hidden = true end
    end
    return scene
end
HUD_SCENE, HUD_UI_SCENE = CreateScene("hud"), CreateScene("hudui")
HOUSING_EDITOR_HUD_SCENE, HOUSING_EDITOR_HUD_UI_SCENE = CreateScene("editor"), CreateScene("editorui")

local function GoToScene(name)
    game.scene = name
    local root = game.windows.LibTimsUtilities_WorldMarkersRoot
    if root then root.hidden = game.scenes[name] == nil end
end

function GetGameTimeMilliseconds() return game.now end
function GetUnitRawWorldPosition() return game.zoneId, game.player[1], game.player[2], game.player[3] end
function WorldPositionToGuiRender3DPosition(x, y, z)
    assert(x % 1 == 0 and y % 1 == 0 and z % 1 == 0, "the game wants whole cm")
    return x / 100 + game.origin, y / 100 + game.origin, z / 100 + game.origin
end
function Set3DRenderSpaceToCurrentCamera(name) assert(name == "LibTimsUtilities_WorldMarkersCamera") end
function GetCameraForward() return game.forward[1], game.forward[2], game.forward[3] end
-- The map shows the square from 0 to mapSize cm of zone 1.
function GetNormalizedWorldPosition(zoneId, x, _, z)
    if zoneId ~= game.mapZoneId then return 0, 0 end
    return x / game.mapSize, z / game.mapSize
end
function IsInGamepadPreferredMode() return game.isGamepad end
InformationTooltip = {}
function SetTooltipText(tooltip, text)
    assert(tooltip == InformationTooltip)
    if not text or text == "" then game.tooltip = {} else game.tooltip[#game.tooltip + 1] = text end
end
ZO_MapLocationTooltip_Gamepad = { tooltip = { GetStyle = function(_, name) return name end } }
function ZO_MapLocationTooltip_Gamepad:LayoutIconStringLine(base, icon, text, style)
    assert(base == self.tooltip and icon == nil and style == "mapLocationTooltipContentName")
    game.gamepadTooltip[#game.gamepadTooltip + 1] = text
end
ZO_ColorDef = {}
function ZO_ColorDef:New(...) return { ... } end

-- As the game's pin manager: a pin is found again only by its marker, so a second pin for a marker hides the first one from removal.
local pinManager = {}
function ZO_WorldMap_GetPinManager() return pinManager end
function pinManager:SetCustomPinEnabled(id, value)
    assert(id == _G[PIN_TYPE])
    game.pinType.enabled = value
end
local function RemoveKnownPin(marker)
    if game.pinOf[marker] then game.pins[game.pinOf[marker]] = nil end
    game.pinOf[marker] = nil
end
local function CreateLibMapPins()
    local pins = {}
    function pins:AddPinType(name, layout, resize, look, tooltip)
        assert(name == PIN_TYPE and not _G[name] and resize == nil)
        _G[name] = 77
        game.pinType = { layout = layout, look = look, tooltip = tooltip, enabled = true }
        self:RefreshPins(name)
    end
    function pins:CreatePin(name, marker, x, y)
        assert(name == PIN_TYPE)
        if not game.pinType.enabled then return end
        game.pinsCreated = game.pinsCreated + 1
        local pin = { x = x, y = y, marker = marker, GetPinTypeAndTag = function() return 77, marker end }
        game.pins[pin] = true
        game.pinOf[marker] = pin
    end
    function pins:RemoveCustomPin(name, marker)
        assert(name == PIN_TYPE and marker)
        RemoveKnownPin(marker)
    end
    function pins:RefreshPins(name)
        assert(name == PIN_TYPE)
        for marker in pairs(game.pinOf) do RemoveKnownPin(marker) end
        if game.pinType.enabled then game.pinType.layout() end
    end
    return pins
end

local function Load(withPins)
    game = { controls = {}, windows = {}, updates = {}, scenes = {}, scene = "hud", fragmentChanges = 0, now = 1000, zoneId = 1, origin = 0,
        player = { 10000, 1000, 10000 }, camera = { 100, 12, 105 }, forward = { 0, 0, -1 }, pins = {}, pinOf = {}, pinsCreated = 0,
        mapZoneId = 1, mapSize = 20000, tooltip = {}, gamepadTooltip = {} }
    _G[PIN_TYPE] = nil
    LibMapPins = withPins and CreateLibMapPins() or nil
    LibTimsUtilities = {}
    assert(loadstring(WorldMarkersSource, "WorldMarkers.lua"))()
    assert(loadstring(WorldMarkerPinsSource, "WorldMarkerPins.lua"))()
    return LibTimsUtilities.WorldMarkers
end

local function Frame(ms)
    game.now = game.now + (ms or 10)
    for _, callback in pairs(game.updates) do callback() end
end

local function Options(changes)
    local options = { visibleUpTo = 200, startFadingAt = 5, showTextWithin = 20, growth = 50, textSize = 100, detailSize = 100,
        showPins = false, minMapShare = 0 }
    for name, value in pairs(changes or {}) do options[name] = value end
    return options
end

-- A marker some metres in front of the player, who looks north
local function Spec(metres, changes)
    local spec = { look = "place", x = 10000, y = 1000, z = 10000 - metres * 100, color = { 1, 0.5, 0 }, hasPriority = false }
    for name, value in pairs(changes or {}) do spec[name] = value end
    return spec
end

-- The controls of place markers, in the order they were made
local function PlaceControls()
    local list = {}
    for _, control in ipairs(game.controls) do
        if control.kind == CT_CONTROL then
            list[#list + 1] = { control = control, diamond = control.children[1], detail = control.children[2], text = control.children[3] }
        end
    end
    return list
end

local function CountPins()
    local count = 0
    for _ in pairs(game.pins) do count = count + 1 end
    return count
end

local function OnlyPin()
    assert(CountPins() == 1, "expected one pin, got " .. CountPins())
    return (next(game.pins))
end

local function Near(actual, expected) return math.abs(actual - expected) < 1e-9 end

local function IsOff()
    return next(game.updates) == nil and next(game.scenes) == nil
end

-- What a marker looks like now, to compare later
local function LookOf(place)
    local parts = {}
    for _, name in ipairs({ "control", "diamond", "text", "detail" }) do
        local control = place[name]
        parts[#parts + 1] = tostring(control.hidden)
        for _, field in ipairs({ "TransformOffset", "TransformScale", "Color", "Text", "DrawLevel", "Alpha", "Scale" }) do
            for _, value in ipairs(control[field] or {}) do parts[#parts + 1] = field .. tostring(value) end
        end
    end
    return table.concat(parts, " ")
end

local function FailsAt(run, expected)
    local ok, message = pcall(run)
    assert(not ok, "expected an error with: " .. expected)
    assert(tostring(message):find(expected, 1, true), message)
    return message
end

function GetWorldMarkerTests()
    local tests = {}
    local function Add(name, run) tests[#tests + 1] = { name = "world markers: " .. name, run = run } end

    Add("nothing is switched on without markers to show (AC7)", function()
        local markers = Load(true)
        assert(IsOff() and #game.controls == 0)
        local set = markers.CreateSet(Options({ showPins = true }))
        assert(IsOff() and #game.controls == 0 and game.pinType == nil)
        set.Hide()
        local marker = set.AddMarker(Spec(10))
        assert(IsOff() and game.pinType == nil, "a hidden set is off")
        set.Show()
        local scenes = 0
        for _ in pairs(game.scenes) do scenes = scenes + 1 end
        assert(next(game.updates) and scenes == 4 and game.pinType.enabled and CountPins() == 1)
        marker.Remove()
        assert(CountPins() == 0 and not game.pinType.enabled)
        Frame()
        assert(IsOff() and not markers.Internal.IsActive())
        set.AddMarker(Spec(10))
        Frame()
        assert(not IsOff() and game.pinType.enabled and CountPins() == 1)
        set.Hide()
        Frame()
        assert(IsOff() and not game.pinType.enabled and CountPins() == 0)
        set.Show()
        set.Remove()
        Frame()
        assert(IsOff() and not game.pinType.enabled and CountPins() == 0)
    end)

    Add("replacing the last marker doesn't make the others blink, and menus don't keep it on", function()
        local markers = Load()
        local set = markers.CreateSet(Options())
        local marker = set.AddMarker(Spec(10))
        Frame()
        local changes = game.fragmentChanges
        marker.Remove()
        marker = set.AddMarker(Spec(10))
        Frame()
        assert(game.fragmentChanges == changes)
        GoToScene("menu")
        marker.Remove()
        Frame()
        assert(IsOff(), "it also switches off while a menu is open")
    end)

    Add("markers show while playing and in the housing editor, and not in menus (AC9)", function()
        local markers = Load()
        GoToScene("bank")
        local set = markers.CreateSet(Options())
        set.AddMarker(Spec(10))
        local root = game.windows.LibTimsUtilities_WorldMarkersRoot
        assert(root.hidden, "made at a bank, it stays hidden")
        Frame()
        assert(PlaceControls()[1].control.turns == nil, "no work while hidden")
        for _, name in ipairs({ "hud", "hudui", "editor", "editorui" }) do
            GoToScene(name)
            assert(not root.hidden, name)
        end
        GoToScene("bank")
        assert(root.hidden and root.DrawLayer[1] == DL_BACKGROUND)
    end)

    Add("growth and fading are what the specification says (AC2)", function()
        local internal = Load().Internal
        assert(internal.GrowthAt(5, 100) == 1 and internal.GrowthAt(12, 100) == 1)
        assert(Near(internal.GrowthAt(24, 100), 2) and Near(internal.GrowthAt(24, 50), 1.5) and internal.GrowthAt(24, 0) == 1)
        assert(internal.AlphaAt(5, 5, 105) == 1 and Near(internal.AlphaAt(55, 5, 105), 0.5) and internal.AlphaAt(105, 5, 105) == 0)
        assert(internal.AlphaAt(99, 100, 100) == 1 and internal.AlphaAt(99, 150, 100) == 1, "no fading")
    end)

    Add("a marker never gets smaller on the screen as the player approaches (AC3)", function()
        local internal = Load().Internal
        for percent = 0, 100, 5 do
            local previous = 0
            for step = 2000, 10, -1 do
                local metres = step / 10
                local size = internal.GrowthAt(metres, percent) / metres
                assert(size >= previous * (1 - 1e-9), percent .. "% at " .. metres .. " m")
                previous = size
            end
        end
        for percent = 0, 100, 25 do
            local markers = Load()
            markers.CreateSet(Options({ growth = percent, startFadingAt = 200 })).AddMarker(Spec(150))
            local control, previous = nil, 0
            for step = 0, 1400 do
                local ahead = step / 10
                game.player[3], game.camera[3] = 10000 - ahead * 100, 105 - ahead
                Frame(7)
                control = control or PlaceControls()[1].control
                local size = control.TransformScale[1] / (game.camera[3] + 50)
                assert(size >= previous * (1 - 1e-9), "on the screen at " .. ahead)
                previous = size
            end
        end
    end)

    Add("the distances, sizes and growth work, and a change shows on the next frame (AC2)", function()
        local markers = Load()
        local set = markers.CreateSet(Options({ visibleUpTo = 100, startFadingAt = 100 }))
        set.AddMarker(Spec(30, { text = "One", detail = "Two" }))
        Frame()
        local place = PlaceControls()[1]
        assert(not place.control.hidden and place.control.Alpha[1] == 1 and place.text.hidden and place.detail.hidden)
        assert(Near(place.text.Scale[1], 0.765) and Near(place.detail.Scale[1], 0.6))
        local distance = math.sqrt(35 ^ 2 + 2 ^ 2)
        assert(Near(place.control.TransformScale[1], 1 + (distance / 12 - 1) / 2))
        set.ChangeOptions({ showTextWithin = 30, textSize = 200, detailSize = 50, growth = 0, startFadingAt = 10 })
        Frame()
        assert(not place.text.hidden and not place.detail.hidden)
        assert(Near(place.text.Scale[1], 1.53) and Near(place.detail.Scale[1], 0.3))
        assert(place.control.TransformScale[1] == 1 and Near(place.control.Alpha[1], 1 - 20 / 90))
        set.ChangeOptions({ visibleUpTo = 29 })
        Frame()
        assert(place.control.hidden)
        game.player[3] = 9900
        Frame(10)
        assert(place.control.hidden, "the distance is looked at every 200 ms")
        Frame(200)
        assert(not place.control.hidden)
    end)

    Add("either line of text can be alone, or none", function()
        local markers = Load()
        local set = markers.CreateSet(Options())
        local marker = set.AddMarker(Spec(10, { detail = "Two" }))
        Frame()
        local place = PlaceControls()[1]
        assert(place.text.hidden and not place.detail.hidden and place.detail.Text[1] == "Two")
        marker.SetText("One", nil)
        Frame()
        assert(not place.text.hidden and place.detail.hidden and place.text.Anchor[2] == place.control)
        marker.SetText("One", "Two")
        Frame()
        assert(not place.text.hidden and not place.detail.hidden and place.text.Anchor[2] == place.detail)
        marker.SetText(nil, nil)
        Frame()
        assert(place.text.hidden and place.detail.hidden and not place.control.hidden)
    end)

    Add("changing one marker leaves the others as they were (AC4)", function()
        local markers = Load()
        local set = markers.CreateSet(Options())
        local handles = {}
        for i = 1, 3 do handles[i] = set.AddMarker(Spec(5 * i, { text = "Marker " .. i })) end
        Frame()
        local places = PlaceControls()
        local first, third = LookOf(places[1]), LookOf(places[3])
        local function Changes(run)
            local calls = {}
            for i = 1, 3 do calls[i] = places[i].control.calls + places[i].diamond.calls + places[i].text.calls + places[i].detail.calls end
            run()
            for _, i in ipairs({ 1, 3 }) do
                assert(calls[i] == places[i].control.calls + places[i].diamond.calls + places[i].text.calls + places[i].detail.calls,
                    "marker " .. i .. " was touched")
            end
            Frame(300)
            assert(LookOf(places[1]) == first and LookOf(places[3]) == third)
        end
        Changes(function() handles[2].Move(10100, 1000, 9000) end)
        assert(places[2].control.TransformOffset[1] == 101 and places[2].control.TransformOffset[3] == 90)
        Changes(function() handles[2].SetColor({ 0, 0, 1 }) end)
        assert(places[2].diamond.Color[3] == 1 and places[2].diamond.Color[1] == 0)
        Changes(function() handles[2].SetText("New", nil) end)
        assert(places[2].text.Text[1] == "New")
        Changes(function() handles[2].SetPriority(true) end)
        assert(places[2].control.DrawLevel[1] > places[1].control.DrawLevel[1])
        assert(places[2].diamond.DrawLevel[1] > places[1].diamond.DrawLevel[1] and places[2].text.DrawLevel[1] > places[1].text.DrawLevel[1])
        Changes(function() handles[2].Remove() end)
        assert(places[2].control.hidden)
        Changes(function() set.AddMarker(Spec(12)) end)
    end)

    Add("two sets don't affect each other (AC5)", function()
        local markers = Load()
        local a, b = markers.CreateSet(Options()), markers.CreateSet(Options({ textSize = 150 }))
        a.AddMarker(Spec(10, { text = "A" }))
        b.AddMarker(Spec(12, { text = "B" }))
        Frame()
        local places = PlaceControls()
        local before = LookOf(places[2])
        for _, step in ipairs({ a.Hide, a.Show, function() a.ChangeOptions({ textSize = 300, visibleUpTo = 20 }) end, a.Remove }) do
            step()
            assert(LookOf(places[2]) == before)
            Frame(300)
            assert(LookOf(places[2]) == before)
        end
        assert(places[1].control.hidden and not places[2].control.hidden)
        a = markers.CreateSet(Options())
        a.AddMarker(Spec(10))
        b.Hide()
        Frame()
        assert(not places[1].control.hidden and places[2].control.hidden)
    end)

    Add("controls are used again, with nothing left of the last marker", function()
        local markers = Load()
        local set = markers.CreateSet(Options())
        set.AddMarker(Spec(150, { text = "Old", detail = "Older", hasPriority = true })).Remove()
        set.AddMarker(Spec(150, { text = "Old", detail = "Older", hasPriority = true }))
        Frame()
        local count = #game.controls
        set.Remove()
        game.forward = { 1, 0, 0 }
        game.player, game.camera = { 9000, 1000, 9000 }, { 85, 12, 90 }
        local fresh = markers.CreateSet(Options({ textSize = 100 }))
        fresh.AddMarker(Spec(10, { color = { 0, 1, 0 } }))
        Frame()
        assert(#game.controls == count, "nothing new was made")
        local place = PlaceControls()[1]
        assert(not place.control.hidden and place.text.hidden and place.detail.hidden and place.text.Text[1] == "" and place.detail.Text[1] == "")
        assert(place.control.DrawLevel[1] == 1 and place.text.DrawLevel[1] == 1 and place.diamond.Color[2] == 1)
        assert(Near(place.control.TransformRotation[2], math.pi / 2 - math.pi))
        assert(Near(place.control.TransformScale[1], 1 + (math.sqrt(15 ^ 2 + 2 ^ 2) / 12 - 1) / 2))
        assert(place.control.Alpha[1] > 0.9)
    end)

    Add("markers face the camera, and are turned only when needed", function()
        local markers = Load()
        local set = markers.CreateSet(Options())
        set.AddMarker(Spec(10))
        set.AddMarker(Spec(-20))
        Frame()
        local front, behind = PlaceControls()[1].control, PlaceControls()[2].control
        assert(front.turns == 1 and behind.turns == nil and not behind.hidden)
        assert(Near(front.TransformRotation[1], 0) and Near(front.TransformRotation[2], 0))
        for _ = 1, 50 do Frame() end
        assert(front.turns == 1, "the camera stood still")
        game.forward = { 0, -0.6, 0.8 }
        Frame()
        assert(front.turns == 1 and behind.turns == 1, "now the other one is in front")
        assert(Near(behind.TransformRotation[1], math.atan2(-0.6, 0.8)) and Near(behind.TransformRotation[2], -math.pi))
    end)

    Add("markers belong to their zone, and are in the right place when the player comes back", function()
        local markers = Load()
        local a, b = markers.CreateSet(Options()), markers.CreateSet(Options())
        a.AddMarker(Spec(10))
        b.AddMarker(Spec(12))
        Frame()
        local places = PlaceControls()
        b.Hide()
        game.zoneId = 2
        Frame(300)
        assert(places[1].control.hidden)
        game.zoneId, game.origin = 1, 500
        Frame(300)
        assert(not places[1].control.hidden and places[1].control.TransformOffset[1] == 600)
        b.Show()
        Frame()
        assert(not places[2].control.hidden and places[2].control.TransformOffset[1] == 600, "also a set that was hidden")
    end)

    Add("a marker is in the right place when the drawing origin moved and came back unseen", function()
        local markers = Load()
        local shown, hidden = markers.CreateSet(Options()), markers.CreateSet(Options())
        shown.AddMarker(Spec(10))
        hidden.Hide()
        local marker = hidden.AddMarker(Spec(12))
        Frame()
        shown.Hide()
        Frame()
        assert(IsOff())
        game.origin = 500
        marker.Move(10000, 1000, 9000)
        hidden.AddMarker(Spec(14))
        game.origin = 0
        shown.Show()
        hidden.Show()
        Frame()
        for number, place in ipairs(PlaceControls()) do assert(place.control.TransformOffset[1] == 100, "marker " .. number) end
    end)

    Add("the camera is left alone while no marker is visible", function()
        local markers = Load()
        markers.CreateSet(Options()).AddMarker(Spec(10))
        Frame()
        game.zoneId = 2
        Frame(300)
        local original, reads = GetCameraForward, 0
        GetCameraForward = function(...) reads = reads + 1 return original(...) end
        for _ = 1, 50 do Frame() end
        local readsElsewhere = reads
        game.zoneId = 1
        Frame(300)
        GetCameraForward = original
        assert(readsElsewhere == 0 and reads == 1 and not PlaceControls()[1].control.hidden)
    end)

    Add("positions between whole cm are rounded", function()
        local markers = Load()
        markers.CreateSet(Options()).AddMarker(Spec(10, { x = 10000.6 }))
        assert(PlaceControls()[1].control.TransformOffset[1] == 100.01)
    end)

    Add("wrong input is refused at the line that called", function()
        local markers = Load()
        FailsAt(function() markers.CreateSet() end, "Expected a table")
        FailsAt(function() markers.CreateSet(Options({ colour = 1 })) end, "no option colour")
        FailsAt(function() markers.CreateSet(Options({ growth = 101 })) end, "Wrong value for growth")
        for name in pairs(Options()) do
            local options = Options()
            options[name] = nil
            FailsAt(function() markers.CreateSet(options) end, "needs the option " .. name)
        end
        local set = markers.CreateSet(Options())
        FailsAt(function() set.ChangeOptions({ showPins = 1 }) end, "Wrong value for showPins")
        FailsAt(function() set.AddMarker(Spec(1, { look = "square" })) end, "WorldMarkers.Looks")
        FailsAt(function() set.AddMarker(Spec(1, { x = "1" })) end, "needs a position")
        for _, value in ipairs({ 0 / 0, 1 / 0, -1 / 0 }) do
            FailsAt(function() set.AddMarker(Spec(1, { z = value })) end, "needs a position")
        end
        FailsAt(function() set.AddMarker(Spec(1, { color = { 1, 2, 3 } })) end, "needs a colour")
        game.zoneId = 0
        FailsAt(function() set.AddMarker(Spec(1)) end, "once the player has arrived")
        game.zoneId = 1
        FailsAt(function() set.AddMarker(Spec(1, { text = "" })) end, "isn't empty")
        FailsAt(function() set.AddMarker(Spec(1, { hasPriority = 1 })) end, "priority")
        FailsAt(function() set.AddMarker(Spec(1, { size = 1 })) end, "no field size")
        assert(IsOff() and #game.controls == 0, "nothing was made")
        local marker = set.AddMarker(Spec(1))
        FailsAt(function() marker.Move(1, 2, 0 / 0) end, "needs a position")
        local caller = assert(loadstring("local marker = ...\nmarker.Move(1, 2)", "@Caller.lua"))
        assert(FailsAt(function() caller(marker) end, "needs a position"):find("Caller.lua:2:", 1, true))
        marker.Remove()
        for _, name in ipairs({ "Move", "SetColor", "SetText", "SetPriority", "Remove" }) do FailsAt(marker[name], "has been removed") end
        set.Remove()
        for _, name in ipairs({ "AddMarker", "ChangeOptions", "Show", "Hide", "Remove" }) do FailsAt(set[name], "has been removed") end
    end)

    Add("the set keeps its own copy of what it was given", function()
        local markers = Load()
        local options, spec = Options(), Spec(10)
        local set = markers.CreateSet(options)
        set.AddMarker(spec)
        options.visibleUpTo, spec.x, spec.color[1] = 1, 0, 0
        Frame()
        assert(not PlaceControls()[1].control.hidden)
    end)

    Add("pins have the colour and the text of their marker (AC8)", function()
        local markers = Load(true)
        assert(markers.ArePinsPossible())
        local set = markers.CreateSet(Options({ showPins = true }))
        local marker = set.AddMarker(Spec(10, { text = "One", detail = "Two" }))
        local pin = OnlyPin()
        assert(game.pinsCreated == 1, "the first marker gets one pin")
        assert(Near(pin.x, 0.5) and Near(pin.y, 0.45))
        local look, tooltip = game.pinType.look, game.pinType.tooltip
        assert(look.tint(pin)[1] == 1 and look.tint(pin)[2] == 0.5)
        assert(tooltip.hasTooltip(pin))
        tooltip.creator(pin)
        assert(table.concat(game.tooltip, "|") == "One|Two")
        game.isGamepad = true
        tooltip.creator(pin)
        assert(table.concat(game.gamepadTooltip, "|") == "One|Two" and #game.tooltip == 2)
        game.isGamepad = false
        for _, line in ipairs({ "text", "detail" }) do
            game.tooltip = {}
            marker.SetText(line == "text" and "Alone" or nil, line == "detail" and "Alone" or nil)
            tooltip.creator(OnlyPin())
            assert(table.concat(game.tooltip, "|") == "Alone")
        end
        marker.SetText(nil, nil)
        assert(not tooltip.hasTooltip(OnlyPin()))
        marker.SetColor({ 0, 0, 1 })
        assert(look.tint(OnlyPin())[3] == 1)
        marker.Move(5000, 1000, 5000)
        assert(Near(OnlyPin().x, 0.25))
        marker.Remove()
        assert(CountPins() == 0)
    end)

    Add("a change to one marker touches only its own pin", function()
        local markers = Load(true)
        local set = markers.CreateSet(Options({ showPins = true }))
        local first = set.AddMarker(Spec(10))
        for i = 2, 5 do set.AddMarker(Spec(10 * i)) end
        assert(CountPins() == 5 and game.pinsCreated == 5)
        first.SetColor({ 0, 0, 0 })
        assert(CountPins() == 5 and game.pinsCreated == 6)
        first.SetText("Text", nil)
        assert(game.pinsCreated == 6, "the text is read when it is pointed at")
        first.Remove()
        assert(CountPins() == 4 and game.pinsCreated == 6)
    end)

    Add("a change that doesn't concern pins leaves them alone", function()
        local markers = Load(true)
        local with, without = markers.CreateSet(Options({ showPins = true })), markers.CreateSet(Options())
        for i = 1, 5 do with.AddMarker(Spec(i)) end
        without.AddMarker(Spec(10))
        local created = game.pinsCreated
        with.ChangeOptions(Options({ showPins = true, textSize = 110 }))
        without.ChangeOptions(Options({ textSize = 110 }))
        without.ChangeOptions({ minMapShare = 0.5 })
        without.Hide()
        without.Show()
        without.Remove()
        assert(game.pinsCreated == created and CountPins() == 5)
        with.ChangeOptions({ minMapShare = 0.001 })
        assert(game.pinsCreated == created + 5 and CountPins() == 5)
    end)

    Add("pins show only where their place is on the map, in the player's zone, on detailed maps", function()
        local markers = Load(true)
        local set = markers.CreateSet(Options({ showPins = true, minMapShare = 0.01 }))
        local marker = set.AddMarker(Spec(10))
        assert(CountPins() == 1)
        local function MapChanges() LibMapPins:RefreshPins(PIN_TYPE) end
        game.mapSize = 200000
        MapChanges()
        assert(CountPins() == 0, "10 m is 0.5% of this map")
        set.ChangeOptions({ minMapShare = 0.004 })
        assert(CountPins() == 1)
        set.ChangeOptions({ minMapShare = 0 })
        game.mapSize = 9000
        MapChanges()
        assert(CountPins() == 0, "outside the map")
        game.mapSize = 20000
        MapChanges()
        assert(CountPins() == 1)
        game.mapZoneId = 2
        MapChanges()
        assert(CountPins() == 0, "a map where the game can't place it")
        game.mapZoneId, game.zoneId = 1, 2
        MapChanges()
        marker.Move(10000, 1000, 9000)
        assert(CountPins() == 0, "the player is in another zone")
    end)

    Add("only sets that want pins have them", function()
        local markers = Load(true)
        local with, without = markers.CreateSet(Options({ showPins = true })), markers.CreateSet(Options())
        without.AddMarker(Spec(10))
        assert(game.pinType == nil)
        with.AddMarker(Spec(20))
        assert(CountPins() == 1)
        without.ChangeOptions({ showPins = true })
        assert(CountPins() == 2)
        with.Hide()
        assert(CountPins() == 1 and OnlyPin())
        with.ChangeOptions({ showPins = false })
        with.Show()
        without.Remove()
        assert(CountPins() == 0 and not game.pinType.enabled)
    end)

    Add("without LibMapPins there are no pins and no error (AC8)", function()
        local markers = Load(false)
        assert(not markers.ArePinsPossible())
        local set = markers.CreateSet(Options({ showPins = true }))
        local marker = set.AddMarker(Spec(10, { text = "One" }))
        marker.Move(10000, 1000, 9500)
        marker.SetColor({ 0, 0, 0 })
        marker.SetText("Two", nil)
        set.ChangeOptions({ minMapShare = 0.5 })
        set.Hide()
        set.Show()
        Frame()
        assert(not PlaceControls()[1].control.hidden and game.pinType == nil)
        marker.Remove()
        set.Remove()
        Frame()
        assert(IsOff())
    end)

    Add("the library knows nothing of what its markers mean", function()
        local source = (WorldMarkersSource .. WorldMarkerPinsSource):gsub("HOUSING_EDITOR", ""):gsub("housing editor", ""):lower()
        for _, word in ipairs({ "house", "chest", "path", "deposit" }) do assert(not source:find(word, 1, true), word) end
    end)

    return tests
end
