-- Steps about how world markers are drawn (issue 277): whether a dot faces the camera, which of two overlapping markers is on
-- top, and what 600 dots cost. Everything is drawn here in the ways that the library has or may get, in the library's own window.
-- All texts go through Describe(), so that they show in the test window and nowhere else.
local addon = TESTHouseMarkers
addon.WorldMarkerSteps = {}

local WorldMarkers = LibTimsUtilities.WorldMarkers
local ROOT_NAME = "LibTimsUtilities_WorldMarkersRoot"
local DOT_TEXTURE = "EsoUI/Art/Miscellaneous/Gamepad/pip_active.dds"
local GOLD, GREY = { 1, 0.75, 0 }, { 0.55, 0.55, 0.55 }
local NORMAL_LEVEL, PRIORITY_LEVEL = 1, 10 -- as in the library
local NAME = addon.Name .. "Drawing"
local OUT_OF_SIGHT_CM = 100000
local MOVED_CM = 50

local camera, markerSet

-- The camera's place in cm, its three directions, and how it is turned
local function ReadCamera()
    Set3DRenderSpaceToCurrentCamera(camera:GetName())
    local view = {}
    view.x, view.y, view.z = GuiRender3DPositionToWorldPosition(camera:Get3DRenderSpaceOrigin())
    view.forwardX, view.forwardY, view.forwardZ = camera:Get3DRenderSpaceForward()
    view.rightX, view.rightY, view.rightZ = camera:Get3DRenderSpaceRight()
    view.upX, view.upY, view.upZ = camera:Get3DRenderSpaceUp()
    view.pitch, view.yaw, view.roll = camera:Get3DRenderSpaceOrientation()
    return view
end

-- The library makes its window with its first marker, and shows it only while there is one. So one is kept, too far away to be seen.
local function KeepWindow()
    if not camera then
        camera = WINDOW_MANAGER:CreateTopLevelWindow(addon.Name .. "Camera")
        camera:SetHidden(true)
        camera:Create3DRenderSpace()
    end
    if markerSet then return end
    markerSet = WorldMarkers.CreateSet({ visibleUpTo = 100, startFadingAt = 100, showTextWithin = 0, growth = 0, textSize = 100,
        detailSize = 100, showPins = false, minMapShare = 0 })
    local _, x, y, z = GetUnitRawWorldPosition("player")
    markerSet.AddMarker({ look = WorldMarkers.Looks.Place, x = x + OUT_OF_SIGHT_CM, y = y, z = z, color = GREY, hasPriority = false })
end

local function RemoveSet()
    markerSet.Remove()
    markerSet = nil
end

local function IsPlaying()
    return SCENE_MANAGER:IsShowing("hud") or SCENE_MANAGER:IsShowing("hudui")
end

local function HasMoved(from)
    local _, x, y, z = GetUnitRawWorldPosition("player")
    return zo_distance3D(x, y, z, from.x, from.y, from.z) > MOVED_CM
end

local function PlaceDot(control, x, y, z)
    control:Set3DRenderSpaceOrigin(WorldPositionToGuiRender3DPosition(zo_round(x), zo_round(y), zo_round(z)))
end

local function CreateDot(parent, metres, color, level)
    local control = WINDOW_MANAGER:CreateControl(nil, parent, CT_TEXTURE)
    control:Create3DRenderSpace()
    control:SetTexture(DOT_TEXTURE)
    control:SetColor(color[1], color[2], color[3], 1)
    control:Set3DLocalDimensions(metres, metres)
    control:Set3DRenderSpaceUsesDepthBuffer(false)
    control:SetDrawLevel(level)
    control:SetHidden(true)
    return control
end

-- Turning a dot to the camera ---------------------------------------------------------------------------------------------

local TURNS = {
    { name = "forward only", Turn = function(dot, view) dot:Set3DRenderSpaceForward(view.forwardX, view.forwardY, view.forwardZ) end },
    { name = "orientation", Turn = function(dot, view) dot:Set3DRenderSpaceOrientation(view.pitch, view.yaw, view.roll) end },
    { name = "three directions", Turn = function(dot, view)
        dot:Set3DRenderSpaceForward(view.forwardX, view.forwardY, view.forwardZ)
        dot:Set3DRenderSpaceRight(view.rightX, view.rightY, view.rightZ)
        dot:Set3DRenderSpaceUp(view.upX, view.upY, view.upZ)
    end },
}
local OLD_TURN, GOOD_TURNS = TURNS[1], { TURNS[2], TURNS[3] }
local turn = TURNS[2] -- the one in use
local SAME_DIRECTION = 0.9995 -- within 2 degrees

-- A picture is spanned by its right and up, so these two have to be the camera's.
local function FacesCamera(dot, view)
    local rightX, rightY, rightZ = dot:Get3DRenderSpaceRight()
    local upX, upY, upZ = dot:Get3DRenderSpaceUp()
    return rightX * view.rightX + rightY * view.rightY + rightZ * view.rightZ > SAME_DIRECTION
        and upX * view.upX + upY * view.upY + upZ * view.upZ > SAME_DIRECTION
end

local trials = {} -- a hidden dot for each way of turning

local function DoesTurn(way, view)
    trials[way] = trials[way] or CreateDot(GetControl(ROOT_NAME), 0.2, GREY, NORMAL_LEVEL)
    way.Turn(trials[way], view)
    return FacesCamera(trials[way], view)
end

-- Takes the first way that the game itself says is right.
local function ChooseTurn()
    local view = ReadCamera()
    for _, way in ipairs(GOOD_TURNS) do
        if DoesTurn(way, view) then turn = way break end
    end
    addon.Log("TURNING", turn.name, "faces the camera " .. tostring(DoesTurn(turn, view)), "forward only " .. tostring(DoesTurn(OLD_TURN, view)),
        string.format("camera %.3f %.3f %.3f", view.pitch, view.yaw, view.roll))
end

-- Step 1: one dot ---------------------------------------------------------------------------------------------------------

local ONE_DOT_METRES, ONE_DOT_AHEAD_CM, ONE_DOT_UP_CM, TOO_FAR_CM = 0.5, 300, 120, 2000
local SIDES, SIDES_NEEDED = 8, 5
local oneDot -- kept, as the game can't destroy it
local one

local function PlaceOneDot()
    local view = ReadCamera()
    local _, x, y, z = GetUnitRawWorldPosition("player")
    local level = zo_sqrt(view.forwardX ^ 2 + view.forwardZ ^ 2)
    one.x, one.y, one.z = x + view.forwardX / level * ONE_DOT_AHEAD_CM, y + ONE_DOT_UP_CM, z + view.forwardZ / level * ONE_DOT_AHEAD_CM
    PlaceDot(oneDot, one.x, one.y, one.z)
    oneDot:SetHidden(false)
end

local function TurnOneDot()
    turn.Turn(oneDot, ReadCamera())
end

local dotStep = {}

function dotStep.Begin()
    KeepWindow()
    oneDot = oneDot or CreateDot(GetControl(ROOT_NAME), ONE_DOT_METRES, GOLD, NORMAL_LEVEL)
    one = { sides = {}, sideCount = 0 }
    ChooseTurn()
    PlaceOneDot()
    TurnOneDot()
    EVENT_MANAGER:RegisterForUpdate(NAME, 0, TurnOneDot)
end

-- From which sides the dot has been seen, and whether it faced the camera each time
function dotStep.Watch()
    local _, x, y, z = GetUnitRawWorldPosition("player")
    if zo_distance3D(x, y, z, one.x, one.y, one.z) > TOO_FAR_CM then PlaceOneDot() end
    local view = ReadCamera()
    local side = math.floor((zo_atan2(view.x - one.x, view.z - one.z) / (2 * math.pi) + 1) * SIDES) % SIDES
    if one.sides[side] then return end
    one.sides[side], one.sideCount = true, one.sideCount + 1
    ChooseTurn()
    TurnOneDot()
    if not FacesCamera(oneDot, view) then one.hasFailed = true end
end

function dotStep.Describe()
    return "A single gold dot stands in front of you. Walk once round it, and keep looking at it."
        .. " Is it a round dot that faces you, from every side?"
end

function dotStep.Check()
    if one.hasFailed then return "The dot wasn't turned to the camera" end
    if one.sideCount < SIDES_NEEDED then return "Walk further round the dot first" end
end

function dotStep.End()
    EVENT_MANAGER:UnregisterForUpdate(NAME)
    if not one then return end
    one = nil
    oneDot:SetHidden(true)
    RemoveSet()
end

addon.WorldMarkerSteps[1] = { text = "Walk round one dot.", part = dotStep }

-- Step 2: pictures of pairs, for Claude to judge --------------------------------------------------------------------------
-- One picture for each mix of looks, with sixteen pairs in four rows of four.
-- Columns: gold behind and made first, gold behind and made last, gold in front and made first, gold in front and made last.
-- Rows: gold has a higher draw level from the start; gold began as grey and was changed while it was shown; gold is also in a second
-- window with a higher level; the same with a higher draw tier.
-- In the first two rows, two diamonds are real markers of the library, made and changed as InventoryCompanion does, with text.

local UNITS_PER_METRE, DIAMOND_METRES, PAIR_DOT_METRES = 100, 0.28, 0.32
local NEAREST_CM, FARTHEST_CM, HALF_DEPTH_CM, HALF_ASIDE_CM = 500, 1500, 30, 8
local CELL_METRES = 0.95 -- the room that a pair with its text needs
local STAND_MS, SHOW_MS, ALERT_MS, SAVE_MS = 3000, 1000, 4000, 8000 -- ALERT_MS: until the game's own message is off the screen
local COLUMNS = { { isNearer = false, isFirst = true }, { isNearer = false, isFirst = false }, { isNearer = true, isFirst = true }, { isNearer = true, isFirst = false } }
local ROWS = { { name = "level" }, { name = "changed", isChanged = true }, { name = "window" }, { name = "tier" } }
local MIXES = { { gold = "diamond", grey = "diamond" }, { gold = "dot", grey = "dot" }, { gold = "dot", grey = "diamond" }, { gold = "diamond", grey = "dot" } }
local windows
local pairsOf = {} -- for each mix, kept
local shoot

local function CreateDiamond(parent, color, level)
    local control = WINDOW_MANAGER:CreateControl(nil, parent, CT_CONTROL)
    control:SetHidden(true)
    control:SetSpace(SPACE_WORLD)
    control:SetDimensions(UNITS_PER_METRE, UNITS_PER_METRE)
    control:SetAnchor(CENTER, GuiRoot, CENTER)
    control:SetScale(1 / UNITS_PER_METRE)
    control:SetTransformNormalizedOriginPoint(0.5, 0.5)
    control:SetDrawLevel(level)
    local shape = WINDOW_MANAGER:CreateControl(nil, control, CT_TEXTURE)
    shape:SetAnchor(CENTER, control, CENTER)
    shape:SetDimensions(DIAMOND_METRES * UNITS_PER_METRE, DIAMOND_METRES * UNITS_PER_METRE)
    shape:SetTransformNormalizedOriginPoint(0.5, 0.5)
    shape:SetTransformRotationZ(math.pi / 4)
    shape:SetColor(color[1], color[2], color[3], 1)
    shape:SetDrawLevel(level)
    return control, shape
end

-- What a pair consists of: Place(x, y, z) in cm also shows it, Paint(color, level) changes it, Turn(view, pitch, yaw) and Hide()
local function CreateMarker(look, parent, color, level)
    if look == "dot" then
        local control = CreateDot(parent, PAIR_DOT_METRES, color, level)
        return {
            control = control,
            Place = function(x, y, z) PlaceDot(control, x, y, z) control:SetHidden(false) end,
            Paint = function(newColor, newLevel) control:SetColor(newColor[1], newColor[2], newColor[3], 1) control:SetDrawLevel(newLevel) end,
            Turn = function(view) turn.Turn(control, view) end,
            Hide = function() control:SetHidden(true) end,
        }
    end
    local control, shape = CreateDiamond(parent, color, level)
    return {
        control = control,
        Place = function(x, y, z)
            control:SetTransformOffset(WorldPositionToGuiRender3DPosition(zo_round(x), zo_round(y), zo_round(z)))
            control:SetHidden(false)
        end,
        Paint = function(newColor, newLevel)
            shape:SetColor(newColor[1], newColor[2], newColor[3], 1)
            control:SetDrawLevel(newLevel)
            shape:SetDrawLevel(newLevel)
        end,
        Turn = function(_, pitch, yaw) control:SetTransformRotation(pitch, yaw, 0) end,
        Hide = function() control:SetHidden(true) end,
    }
end

-- The place of a control among those of the library's window, which are in the order in which they were made
local function GetAge(control)
    local root = GetControl(ROOT_NAME)
    for index = 1, root:GetNumChildren() do
        if root:GetChild(index) == control then return index end
    end
end

local librarySet
local nextX = 0

local function AddLibraryMarker(color, hasPriority, text)
    local _, x, y, z = GetUnitRawWorldPosition("player")
    nextX = nextX + 1
    x = x + nextX -- to find this marker's control by
    local handle = librarySet.AddMarker({ look = WorldMarkers.Looks.Place, x = x, y = y, z = z, color = color, hasPriority = hasPriority, text = text })
    local control
    for set in pairs(WorldMarkers.Internal.sets) do
        for marker in pairs(set.markers) do
            if marker.x == x then control = marker.controls.control end
        end
    end
    return {
        isLibrary = true, control = control, Place = handle.Move, Hide = handle.Remove, Turn = function() end,
        Paint = function(newColor, newLevel)
            handle.SetColor(newColor)
            handle.SetPriority(newLevel == PRIORITY_LEVEL)
            handle.SetText("Gold", nil)
        end,
    }
end

-- The library uses controls again, the last one given back first. So when gold got the wrong one of the two, doing it again swaps them.
local function AddLibraryPair(pair, isChanged, isFirst)
    for _ = 1, 2 do
        pair.gold = AddLibraryMarker(isChanged and GREY or GOLD, not isChanged, isChanged and "Grey" or "Gold")
        pair.grey = AddLibraryMarker(GREY, false, "Grey")
        if (GetAge(pair.gold.control) < GetAge(pair.grey.control)) == isFirst then return end
        pair.gold.Hide()
        pair.grey.Hide()
    end
    error("The library didn't swap its controls")
end

local function CreateWindow(tier, level)
    local window = WINDOW_MANAGER:CreateTopLevelWindow(nil)
    window:SetDrawLayer(DL_BACKGROUND)
    if tier then window:SetDrawTier(tier) end
    window:SetDrawLevel(level)
    return window
end

local function CreatePairs(mix)
    windows = windows or { window = CreateWindow(nil, 100), tier = CreateWindow(DT_MEDIUM, 0) }
    local list = {}
    for rowNumber, row in ipairs(ROWS) do
        for columnNumber, column in ipairs(COLUMNS) do
            local pair = { row = rowNumber, column = columnNumber, isNearer = column.isNearer, isFirst = column.isFirst, isChanged = row.isChanged,
                isLibrary = mix.gold == "diamond" and mix.grey == "diamond" and not windows[row.name] }
            local function CreateGold()
                pair.gold = CreateMarker(mix.gold, windows[row.name] or GetControl(ROOT_NAME), row.isChanged and GREY or GOLD,
                    row.isChanged and NORMAL_LEVEL or PRIORITY_LEVEL)
            end
            if not pair.isLibrary then
                if column.isFirst then CreateGold() end
                pair.grey = CreateMarker(mix.grey, GetControl(ROOT_NAME), GREY, NORMAL_LEVEL)
                if not column.isFirst then CreateGold() end
            end
            list[#list + 1] = pair
        end
    end
    return list
end

local function FaceMarkers(list)
    local view = ReadCamera()
    local pitch = zo_atan2(view.forwardY, zo_sqrt(view.forwardX ^ 2 + view.forwardZ ^ 2))
    local yaw = zo_atan2(view.forwardX, view.forwardZ) - math.pi
    for _, pair in ipairs(list) do
        pair.gold.Turn(view, pitch, yaw)
        pair.grey.Turn(view, pitch, yaw)
    end
end

-- The largest part of the screen beside the test window, as shares of the screen: left, top, right, bottom
local function FindFreeArea()
    local margin = 0.04
    local areas = { { margin, margin, 1 - margin, 1 - margin } }
    local window = TimsPrivateTestSuiteMinimized
    if not window:IsHidden() then
        local width, height = GuiRoot:GetDimensions()
        local left, top, right, bottom = window:GetLeft() / width, window:GetTop() / height, window:GetRight() / width, window:GetBottom() / height
        areas = { { margin, margin, left, 1 - margin }, { right, margin, 1 - margin, 1 - margin }, { margin, margin, 1 - margin, top }, { margin, bottom, 1 - margin, 1 - margin } }
    end
    local best, bestSize = nil, 0
    for _, area in ipairs(areas) do
        local size = math.max(0, area[3] - area[1]) * math.max(0, area[4] - area[2])
        if size > bestSize then best, bestSize = area, size end
    end
    return best
end

local function PlacePairs(list)
    local view = ReadCamera()
    local area = FindFreeArea()
    local areaWidth, areaHeight = area[3] - area[1], area[4] - area[2]
    local width, height = GetWorldDimensionsOfViewFrustumAtDepth(1)
    local depth = 100 * math.max(CELL_METRES * #COLUMNS / (areaWidth * width), CELL_METRES * #ROWS / (areaHeight * height))
    depth = zo_clamp(depth, NEAREST_CM, FARTHEST_CM)
    for _, pair in ipairs(list) do
        -- A little below the middle of its cell, as the text stands above the diamond
        local right = (area[1] + areaWidth * (pair.column - 0.5) / #COLUMNS - 0.5) * width * depth
        local up = (0.5 - area[2] - areaHeight * (pair.row - 0.3) / #ROWS) * height * depth
        local x = view.forwardX * depth + view.rightX * right + view.upX * up
        local y = view.forwardY * depth + view.rightY * right + view.upY * up
        local z = view.forwardZ * depth + view.rightZ * right + view.upZ * up
        local distance = zo_sqrt(x * x + y * y + z * z)
        local function Place(marker, behind, aside)
            local share = 1 + behind / distance
            marker.Place(view.x + x * share + view.rightX * aside, view.y + y * share + view.rightY * aside, view.z + z * share + view.rightZ * aside)
        end
        local goldBehind = pair.isNearer and -HALF_DEPTH_CM or HALF_DEPTH_CM
        Place(pair.gold, goldBehind, -HALF_ASIDE_CM)
        Place(pair.grey, -goldBehind, HALF_ASIDE_CM)
    end
    shoot.forwardX, shoot.forwardY, shoot.forwardZ = view.forwardX, view.forwardY, view.forwardZ
    shoot.area = string.format("%.2f %.2f %.2f %.2f, %.1f m away", area[1], area[2], area[3], area[4], depth / 100)
end

local function HideShownPairs()
    for _, pair in ipairs(shoot.list or {}) do
        pair.gold.Hide()
        pair.grey.Hide()
    end
    shoot.list = nil
end

-- Makes what this showing needs anew: the library's markers, and the grey ones that are to become gold.
local function ShowPairs()
    local list = pairsOf[shoot.number] or CreatePairs(MIXES[shoot.number])
    pairsOf[shoot.number], shoot.list = list, list
    shoot.isChanged, shoot.ordersRight = false, 0
    for _, pair in ipairs(list) do
        if pair.isLibrary then
            AddLibraryPair(pair, pair.isChanged, pair.isFirst)
        elseif pair.isChanged then
            pair.gold.Paint(GREY, NORMAL_LEVEL)
        end
        -- Controls in two windows have no common order, so those are only known from how they were made.
        if pair.row <= 2 and (GetAge(pair.gold.control) < GetAge(pair.grey.control)) == pair.isFirst then shoot.ordersRight = shoot.ordersRight + 1 end
    end
    PlacePairs(list)
    FaceMarkers(list)
end

local function MakeChangedGold()
    shoot.isChanged = true
    for _, pair in ipairs(shoot.list) do
        if pair.isChanged then pair.gold.Paint(GOLD, PRIORITY_LEVEL) end
    end
end

local function GoTo(state)
    shoot.state, shoot.since = state, GetGameTimeMilliseconds()
end

local function HasTurned()
    local view = ReadCamera()
    return view.forwardX * shoot.forwardX + view.forwardY * shoot.forwardY + view.forwardZ * shoot.forwardZ < 0.99999
end

local function OnPictureFrame()
    if shoot.state == "done" then return end
    local waited = GetGameTimeMilliseconds() - shoot.since
    if shoot.state == "saving" then
        -- Left alone until the game has saved the picture, which OnPictureSaved hears
        if waited < SAVE_MS then return FaceMarkers(shoot.list) end
        shoot.problem = "The game didn't save a picture"
        HideShownPairs()
        return GoTo("done")
    end
    if not IsPlaying() or HasMoved(shoot) then
        HideShownPairs()
        local _, x, y, z = GetUnitRawWorldPosition("player")
        shoot.x, shoot.y, shoot.z = x, y, z
        return GoTo("waiting")
    end
    if shoot.state == "waiting" then
        if waited < (shoot.number == 1 and STAND_MS or ALERT_MS) then return end
        ChooseTurn()
        ShowPairs()
        return GoTo("showing")
    end
    FaceMarkers(shoot.list)
    if not shoot.isChanged and waited >= SHOW_MS / 2 then MakeChangedGold() end
    if HasTurned() then
        PlacePairs(shoot.list)
        return GoTo("showing")
    end
    if waited < SHOW_MS or not shoot.isChanged then return end
    GoTo("saving")
    TakeScreenshot()
end

local function OnPictureSaved(_, directory, fileName)
    if not shoot or shoot.state ~= "saving" then return end -- one of the player's own
    local mix = MIXES[shoot.number]
    table.insert(TESTHouseMarkers_Speed.pictures, { directory = directory, fileName = fileName, gold = mix.gold, grey = mix.grey,
        area = shoot.area, turn = turn.name, ordersRight = shoot.ordersRight .. " of 8", time = GetTimeString() })
    addon.Log("PICTURE", shoot.number, "gold " .. mix.gold, "grey " .. mix.grey, directory, fileName)
    HideShownPairs()
    shoot.number = shoot.number + 1
    GoTo(shoot.number > #MIXES and "done" or "waiting")
end

local pictureStep = {}

function pictureStep.Begin()
    KeepWindow()
    local _, x, y, z = GetUnitRawWorldPosition("player")
    shoot = { number = 1, x = x, y = y, z = z }
    -- As InventoryCompanion's markers, without pins
    librarySet = WorldMarkers.CreateSet({ visibleUpTo = 200, startFadingAt = 200, showTextWithin = 200, growth = 50, textSize = 100,
        detailSize = 100, showPins = false, minMapShare = 0 })
    GoTo("waiting")
    EVENT_MANAGER:RegisterForEvent(NAME, EVENT_SCREENSHOT_SAVED, OnPictureSaved)
    EVENT_MANAGER:RegisterForUpdate(NAME, 0, OnPictureFrame)
end

function pictureStep.Describe()
    if shoot.problem then return shoot.problem .. ". Press Fail." end
    if shoot.state == "done" then return "Done, the 4 pictures are made. There is nothing for you to judge: press Pass." end
    return "Stand still and leave the camera alone for about 25 seconds. The game takes 4 pictures of your whole screen, for Claude to look at"
        .. " the gold and grey markers that appear. They stay on this PC, with your other screenshots. Picture " .. shoot.number .. " of 4."
end

function pictureStep.Check()
    if shoot.problem then return shoot.problem end
    if shoot.state ~= "done" then return "The pictures aren't all made yet" end
end

function pictureStep.End()
    if not shoot then return end
    EVENT_MANAGER:UnregisterForUpdate(NAME)
    EVENT_MANAGER:UnregisterForEvent(NAME, EVENT_SCREENSHOT_SAVED)
    HideShownPairs()
    shoot = nil
    librarySet.Remove()
    RemoveSet()
end

addon.WorldMarkerSteps[2] = { text = "Stand still for 4 pictures.", part = pictureStep }

-- Step 3: what 600 dots cost ----------------------------------------------------------------------------------------------

local DOT_COUNT, SPACING_CM, DOT_METRES = 600, 400, 0.2
local VISIBLE_METRES, FADE_METRES = 200, 5
local MADE_PER_FRAME, WARM_UP_MS, SETTLE_MS, STILL_MS, TURNING_MS = 20, 10000, 1000, 5000, 4000
local LOWEST_PERCENT = 90
local LOWEST_TURNING_SHARE = 0.8 -- of the frames, or the part is done again
local LIMIT_CVAR, NO_LIMIT = "MinFrameTime.2", "0.00411111"
-- How the dots are turned in each part: not there, all of them on every frame, or a third of them on each frame
local NONE, ALL, THIRD = "none", "all", "third"
local STILL_PARTS = { NONE, ALL, ALL, NONE, NONE, ALL, ALL, NONE, NONE, ALL }
local TURNING_PARTS = { NONE, ALL, THIRD, THIRD, ALL, NONE, ALL, NONE, THIRD, THIRD, NONE, ALL }
local PARTS = {}
for _, dotsAre in ipairs(STILL_PARTS) do PARTS[#PARTS + 1] = { dots = dotsAre, isTurning = false, ms = STILL_MS } end
for _, dotsAre in ipairs(TURNING_PARTS) do PARTS[#PARTS + 1] = { dots = dotsAre, isTurning = true, ms = TURNING_MS } end
local dots = {}
local run, outcome
local isSpeedOpen = false

local function ReadLimits()
    return { limit = GetCVar(LIMIT_CVAR), vsync = GetSetting(SETTING_TYPE_GRAPHICS, GRAPHICS_SETTING_VSYNC) }
end

local function SetLimits(limits)
    SetCVar(LIMIT_CVAR, limits.limit)
    SetSetting(SETTING_TYPE_GRAPHICS, GRAPHICS_SETTING_VSYNC, limits.vsync)
    ApplySettings()
end

-- The player's own frame limit and vertical sync
local function PutLimitsBack()
    local saved = TESTHouseMarkers_Speed
    if not saved.putBack then return end
    SetLimits(saved.putBack)
    saved.putBack = nil
end

local function ShowDots(areShown)
    for _, dot in ipairs(dots) do dot:SetHidden(not areShown) end
end

local function StopMeasuring()
    if run and run.isStarted then ShowDots(false) end
    run = nil
    PutLimitsBack()
end

-- An even spread around the player in a growing spiral, up to 55 m away
local function MakeDot(index)
    dots[index] = dots[index] or CreateDot(GetControl(ROOT_NAME), DOT_METRES, GOLD, NORMAL_LEVEL)
    local radius, angle = SPACING_CM * zo_sqrt(index / math.pi), index * 2.39996
    local x, y, z = run.x + radius * math.cos(angle), run.y + 50, run.z + radius * math.sin(angle)
    PlaceDot(dots[index], x, y, z)
    local metres = zo_distance3D(run.x, run.y, run.z, x, y, z) / 100
    dots[index]:SetAlpha(1 - zo_clamp((metres - FADE_METRES) / (VISIBLE_METRES - FADE_METRES), 0, 1))
end

-- As the library would do it: only when the camera has turned, and nothing else is read from the camera
local camNow = {}

local function ReadTurn()
    Set3DRenderSpaceToCurrentCamera(camera:GetName())
    local pitch, yaw, roll = camera:Get3DRenderSpaceOrientation()
    if pitch == camNow.pitch and yaw == camNow.yaw and roll == camNow.roll then return false end
    camNow.pitch, camNow.yaw, camNow.roll = pitch, yaw, roll
    if turn == TURNS[3] then
        camNow.forwardX, camNow.forwardY, camNow.forwardZ = camera:Get3DRenderSpaceForward()
        camNow.rightX, camNow.rightY, camNow.rightZ = camera:Get3DRenderSpaceRight()
        camNow.upX, camNow.upY, camNow.upZ = camera:Get3DRenderSpaceUp()
    end
    return true
end

local function TurnAll()
    for _, dot in ipairs(dots) do turn.Turn(dot, camNow) end
end

local function TurnDots(part, hasTurned)
    if part.dots == ALL then
        if hasTurned then TurnAll() end
    elseif part.dots == THIRD then
        if hasTurned then run.thirdsLeft = 3 end
        if run.thirdsLeft == 0 then return end
        run.thirdsLeft, run.third = run.thirdsLeft - 1, run.third % 3 + 1
        for index = run.third, DOT_COUNT, 3 do turn.Turn(dots[index], camNow) end
    end
end

local function CountWrongDots(view)
    local wrong = 0
    for _, dot in ipairs(dots) do
        if not FacesCamera(dot, view) then wrong = wrong + 1 end
    end
    return wrong
end

local function StartPart(number, now)
    run.part, run.since, run.isMeasuring = number, now, false
    run.third, run.thirdsLeft = 1, 3
    ReadTurn()
    if PARTS[number].dots ~= NONE then TurnAll() end
    ShowDots(PARTS[number].dots ~= NONE)
end

-- The percentage of the frame rate without dots, and the ms added, for all parts of one kind together
local function Compare(isTurning, dotsAre)
    local frames, ms = { [NONE] = 0, [dotsAre] = 0 }, { [NONE] = 0, [dotsAre] = 0 }
    for _, result in ipairs(run.results) do
        if result.isTurning == isTurning and frames[result.dots] then
            frames[result.dots], ms[result.dots] = frames[result.dots] + result.frames, ms[result.dots] + result.ms
        end
    end
    local without, with = ms[NONE] / frames[NONE], ms[dotsAre] / frames[dotsAre] -- ms for each frame
    return { percent = 100 * without / with, addedMs = with - without, withoutMs = without, withMs = with }
end

local function FinishMeasuring()
    outcome = { still = Compare(false, ALL), turningAll = Compare(true, ALL), turningThird = Compare(true, THIRD), parts = run.results,
        turn = turn.name, time = GetTimeString(), zone = GetUnitZone("player") }
    table.insert(TESTHouseMarkers_Speed.results, outcome)
    for _, name in ipairs({ "still", "turningAll", "turningThird" }) do
        local result = outcome[name]
        addon.Log("SPEED", name, string.format("%.1f%%, %.2f ms added to %.2f", result.percent, result.addedMs, result.withoutMs))
    end
    StopMeasuring()
end

local function StopForWrongDots(count)
    outcome = { problem = count .. " of " .. DOT_COUNT .. " dots don't face the camera" }
    addon.Log("SPEED STOPPED", outcome.problem, turn.name)
    StopMeasuring()
end

local function FinishPart(part, now)
    if part.isTurning and run.turns < run.frames * LOWEST_TURNING_SHARE then return StartPart(run.part, now) end
    -- Checked after the measuring, as it costs time itself. The thirds are behind by a few frames, which is meant.
    if part.dots == ALL then
        local wrong = CountWrongDots(ReadCamera())
        if wrong > 0 then return StopForWrongDots(wrong) end
    end
    run.results[run.part] = { dots = part.dots, isTurning = part.isTurning, frames = run.frames, ms = now - run.since, turns = run.turns }
    if run.part == #PARTS then return FinishMeasuring() end
    StartPart(run.part + 1, now)
end

-- Waits until the player has stood still for a moment, and waits again when they walk or open a menu.
local function OnSpeedFrame()
    if outcome then return end
    local now = GetGameTimeMilliseconds()
    if not run or not IsPlaying() or HasMoved(run) then
        StopMeasuring()
        local _, x, y, z = GetUnitRawWorldPosition("player")
        run = { x = x, y = y, z = z, since = now, made = 0, turns = 0, results = {}, isStarted = false }
        return
    end
    if not run.isStarted then
        if now - run.since < STAND_MS then return end
        run.isStarted = true
        ChooseTurn()
        TESTHouseMarkers_Speed.putBack = ReadLimits()
        SetLimits({ limit = NO_LIMIT, vsync = "0" })
    elseif run.made < DOT_COUNT then -- Everything is made before the measuring starts, a few at a time.
        for _ = 1, MADE_PER_FRAME do
            run.made = run.made + 1
            MakeDot(run.made)
        end
        run.since = now
    elseif not run.part then
        if now - run.since < WARM_UP_MS then return end
        ReadTurn()
        TurnAll()
        local wrong = CountWrongDots(ReadCamera())
        if wrong > 0 then return StopForWrongDots(wrong) end
        StartPart(1, now)
    else
        local part = PARTS[run.part]
        local hasTurned = ReadTurn() -- also without dots, to know how much the player turns
        TurnDots(part, hasTurned)
        if not run.isMeasuring then
            if now - run.since < SETTLE_MS then return end
            run.isMeasuring, run.since, run.frames, run.turns = true, now, 0, 0
            return
        end
        run.frames = run.frames + 1
        if hasTurned then run.turns = run.turns + 1 end
        if now - run.since >= part.ms then FinishPart(part, now) end
    end
end

local speedStep = {}

function speedStep.Begin()
    KeepWindow()
    outcome, isSpeedOpen = nil, true
    EVENT_MANAGER:RegisterForUpdate(NAME, 0, OnSpeedFrame)
end

function speedStep.Describe()
    if outcome and outcome.problem then return "The speed wasn't measured: " .. outcome.problem .. ". Press Fail." end
    if outcome then
        return string.format("Done, and your video settings are back. With 600 dots the game keeps %.1f%% of its speed standing still,"
            .. " and %.1f%% or %.1f%% while turning. There is nothing for you to judge: press Pass.",
            outcome.still.percent, outcome.turningAll.percent, outcome.turningThird.percent)
    end
    if not run or not run.isStarted then
        return "Stand still and leave the camera alone. The speed test starts by itself after a few seconds and takes a good two minutes."
            .. " In the second half this window asks you to turn. The frame limit and vertical sync are off meanwhile. If you walk, it starts again."
    end
    if not run.part then return "Getting ready. Stand still and leave the camera alone." end
    local progress = "Part " .. run.part .. " of " .. #PARTS .. ". "
    if PARTS[run.part].isTurning then return progress .. "Now keep turning the camera round and round with the mouse, without a pause. Don't walk." end
    return progress .. "Stand still and leave the camera alone."
end

function speedStep.Check()
    if not outcome then return "The speed test wasn't finished" end
    if outcome.problem then return outcome.problem end
    local turning = math.max(outcome.turningAll.percent, outcome.turningThird.percent)
    if outcome.still.percent < LOWEST_PERCENT or turning < LOWEST_PERCENT then
        return string.format("%.1f%% standing still and %.1f%% turning: one is less than %d%%", outcome.still.percent, turning, LOWEST_PERCENT)
    end
end

function speedStep.End()
    if not isSpeedOpen then return end
    isSpeedOpen = false
    EVENT_MANAGER:UnregisterForUpdate(NAME)
    StopMeasuring()
    RemoveSet()
end

addon.WorldMarkerSteps[3] = { text = "Measure what 600 dots cost.", part = speedStep }

-- A reload or a logout in the middle of the speed test. If the game itself stopped, the settings are put back at the next load.
EVENT_MANAGER:RegisterForEvent(NAME, EVENT_PLAYER_DEACTIVATED, StopMeasuring)
EVENT_MANAGER:RegisterForEvent(NAME, EVENT_ADD_ON_LOADED, function(_, name)
    if name ~= addon.Name then return end
    EVENT_MANAGER:UnregisterForEvent(NAME, EVENT_ADD_ON_LOADED)
    TESTHouseMarkers_Speed = TESTHouseMarkers_Speed or { results = {} }
    TESTHouseMarkers_Speed.pictures = TESTHouseMarkers_Speed.pictures or {}
    PutLimitsBack()
end)
