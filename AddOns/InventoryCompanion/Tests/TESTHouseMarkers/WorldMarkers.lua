-- Steps about how world markers are drawn (issue 277): which of two overlapping markers is on top, and what 600 dots cost.
-- The diamonds come from the library. The dots are drawn here in the way that the library will, in the library's own window.
-- All texts go through Describe(), so that they show in the test window and nowhere else.
local addon = TESTHouseMarkers
addon.WorldMarkerSteps = {}
addon.SpeedSteps = {}

local WorldMarkers = LibTimsUtilities.WorldMarkers
local ROOT_NAME = "LibTimsUtilities_WorldMarkersRoot"
local DOT_TEXTURE = "EsoUI/Art/Miscellaneous/Gamepad/pip_active.dds"
local GOLD, GREY = { 1, 0.75, 0 }, { 0.55, 0.55, 0.55 }
local NORMAL_LEVEL, PRIORITY_LEVEL = 1, 10 -- as in the library
local NAME = addon.Name .. "Drawing"
local OUT_OF_SIGHT_CM = 100000

local camera, markerSet

local function ReadCamera()
    if not camera then
        camera = WINDOW_MANAGER:CreateTopLevelWindow(addon.Name .. "Camera")
        camera:SetHidden(true)
        camera:Create3DRenderSpace()
    end
    Set3DRenderSpaceToCurrentCamera(camera:GetName())
    local x, y, z = GuiRender3DPositionToWorldPosition(camera:Get3DRenderSpaceOrigin())
    local view = { x = x, y = y, z = z }
    view.forwardX, view.forwardY, view.forwardZ = camera:Get3DRenderSpaceForward()
    view.rightX, view.rightY, view.rightZ = camera:Get3DRenderSpaceRight()
    view.upX, view.upY, view.upZ = camera:Get3DRenderSpaceUp()
    return view
end

-- The library makes its window with its first marker, and shows it only while there is one. So one is kept, too far away to be seen.
local function KeepWindow()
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

local function CreateDot(metres, color, level)
    local control = WINDOW_MANAGER:CreateControl(nil, GetControl(ROOT_NAME), CT_TEXTURE)
    control:Create3DRenderSpace()
    control:SetTexture(DOT_TEXTURE)
    control:SetColor(color[1], color[2], color[3], 1)
    control:Set3DLocalDimensions(metres, metres)
    control:Set3DRenderSpaceUsesDepthBuffer(false)
    control:SetDrawLevel(level)
    control:SetHidden(true)
    return control
end

-- Which marker is on top --------------------------------------------------------------------------------------------------

local PAIR_DOT_METRES = 0.32
local BEYOND_PLAYER_CM, HALF_DEPTH_CM, HALF_ASIDE_CM = 200, 30, 8
local ROOM_CM = 60 -- what has to be free around the middle of the pair
-- Where the pair may stand, as shares of the screen from its middle: to the right and up
local PLACES = { { 0, 0 }, { 0, 0.25 }, { 0, -0.25 }, { -0.25, 0 }, { 0.25, 0 }, { -0.25, 0.25 }, { 0.25, 0.25 }, { -0.25, -0.25 }, { 0.25, -0.25 } }
local pairDots = {} -- kept, as the game can't destroy them
local pair -- the two markers of the step that is open

local function CreatePairDot(hasPriority)
    local control = pairDots[hasPriority]
    if not control then
        control = CreateDot(PAIR_DOT_METRES, hasPriority and GOLD or GREY, hasPriority and PRIORITY_LEVEL or NORMAL_LEVEL)
        pairDots[hasPriority] = control
    end
    return {
        Move = function(x, y, z)
            control:Set3DRenderSpaceOrigin(WorldPositionToGuiRender3DPosition(zo_round(x), zo_round(y), zo_round(z)))
            control:SetHidden(false)
        end,
        Face = function(view) control:Set3DRenderSpaceForward(view.forwardX, view.forwardY, view.forwardZ) end,
        Remove = function() control:SetHidden(true) end,
    }
end

local function CreatePairDiamond(hasPriority)
    local _, x, y, z = GetUnitRawWorldPosition("player")
    return markerSet.AddMarker({ look = WorldMarkers.Looks.Place, x = x, y = y, z = z, color = hasPriority and GOLD or GREY, hasPriority = hasPriority })
end

local CREATE = { dot = CreatePairDot, diamond = CreatePairDiamond }

-- right and up: shares of the screen from its middle. depth: cm from the camera
local function IsFree(right, up, depth)
    local width, height = GetWorldDimensionsOfViewFrustumAtDepth(depth / 100)
    local roomX, roomY = ROOM_CM / 100 / width, ROOM_CM / 100 / height
    if math.abs(right) + roomX > 0.5 or math.abs(up) + roomY > 0.5 then return false end
    local window = TimsPrivateTestSuiteMinimized
    if window:IsHidden() then return true end
    local screenWidth, screenHeight = GuiRoot:GetDimensions()
    local x, y = right + 0.5, 0.5 - up
    return x + roomX < window:GetLeft() / screenWidth or x - roomX > window:GetRight() / screenWidth
        or y + roomY < window:GetTop() / screenHeight or y - roomY > window:GetBottom() / screenHeight
end

-- A little further away than the player, where the test window doesn't cover it: one behind the other, and half beside it
local function PlacePair()
    local view = ReadCamera()
    local _, playerX, playerY, playerZ = GetUnitRawWorldPosition("player")
    local depth = zo_distance3D(view.x, view.y, view.z, playerX, playerY, playerZ) + BEYOND_PLAYER_CM
    local place = PLACES[1]
    for _, other in ipairs(PLACES) do
        if IsFree(other[1], other[2], depth) then place = other break end
    end
    local width, height = GetWorldDimensionsOfViewFrustumAtDepth(depth / 100)
    local right, up = place[1] * width * 100, place[2] * height * 100
    local x = view.forwardX * depth + view.rightX * right + view.upX * up
    local y = view.forwardY * depth + view.rightY * right + view.upY * up
    local z = view.forwardZ * depth + view.rightZ * right + view.upZ * up
    local distance = zo_sqrt(x * x + y * y + z * z)
    pair.x, pair.y, pair.z = view.x + x, view.y + y, view.z + z
    pair.sightX, pair.sightY, pair.sightZ = x / distance, y / distance, z / distance
    local function Move(marker, behind, aside)
        marker.Move(pair.x + pair.sightX * behind + view.rightX * aside, pair.y + pair.sightY * behind + view.rightY * aside,
            pair.z + pair.sightZ * behind + view.rightZ * aside)
    end
    local goldBehind = pair.isGoldNearer and -HALF_DEPTH_CM or HALF_DEPTH_CM
    Move(pair.gold, goldBehind, -HALF_ASIDE_CM)
    Move(pair.grey, -goldBehind, HALF_ASIDE_CM)
    addon.Log("PAIR PLACED", pair.name, "metres from the camera " .. zo_round(distance) / 100, "right " .. place[1], "up " .. place[2])
end

-- Whether the two still stand free in the view, seen from the side that is meant
local function IsPairInView()
    local view = ReadCamera()
    local x, y, z = pair.x - view.x, pair.y - view.y, pair.z - view.z
    local distance = zo_sqrt(x * x + y * y + z * z)
    if distance < 150 or distance > 2500 then return false end
    if (x * pair.sightX + y * pair.sightY + z * pair.sightZ) / distance < 0.99 then return false end
    local depth = x * view.forwardX + y * view.forwardY + z * view.forwardZ
    if depth < 100 then return false end
    local width, height = GetWorldDimensionsOfViewFrustumAtDepth(depth / 100)
    local right, up = x * view.rightX + y * view.rightY + z * view.rightZ, x * view.upX + y * view.upY + z * view.upZ
    return IsFree(right / 100 / width, up / 100 / height, depth)
end

local function FacePair()
    local view = ReadCamera()
    if pair.gold.Face then pair.gold.Face(view) end
    if pair.grey.Face then pair.grey.Face(view) end
end

local function AddPairStep(goldLook, greyLook, isGoldNearer)
    local number = #addon.WorldMarkerSteps + 1
    local part = {}
    local name = "gold " .. goldLook .. " " .. (isGoldNearer and "in front of" or "behind") .. " grey " .. greyLook

    function part.Begin()
        KeepWindow()
        pair = { name = name, isGoldNearer = isGoldNearer, gold = CREATE[goldLook](true), grey = CREATE[greyLook](false) }
        PlacePair()
        FacePair()
        EVENT_MANAGER:RegisterForUpdate(NAME, 0, FacePair)
    end

    function part.Watch()
        if not IsPairInView() then PlacePair() end
    end

    function part.Describe()
        return "Pair " .. number .. " of 8. Look at the gold " .. goldLook .. " and the grey " .. greyLook
            .. " that partly cover each other. Gold is meant to cover grey. Press Pass if it does, and Fail if grey covers gold."
            .. " If you can't tell, write that in the note and press Fail. Does gold cover grey?"
    end

    function part.Check()
        if GetControl(ROOT_NAME):IsHidden() then return "The markers weren't on the screen" end
    end

    function part.End()
        EVENT_MANAGER:UnregisterForUpdate(NAME)
        if not pair then return end
        pair.gold.Remove()
        pair.grey.Remove()
        pair = nil
        RemoveSet()
    end

    addon.WorldMarkerSteps[number] = { text = "Look at two markers: " .. name .. ".", part = part }
end

for _, looks in ipairs({ { "diamond", "diamond" }, { "dot", "dot" }, { "dot", "diamond" }, { "diamond", "dot" } }) do
    AddPairStep(looks[1], looks[2], false)
    AddPairStep(looks[1], looks[2], true)
end

-- What 600 dots cost ------------------------------------------------------------------------------------------------------

local DOT_COUNT, SPACING_CM, DOT_METRES = 600, 400, 0.2
local VISIBLE_METRES, FADE_METRES = 200, 5
local STAND_MS, MADE_PER_FRAME, WARM_UP_MS, SETTLE_MS, MEASURE_MS = 4000, 20, 10000, 1000, 5000
local LOWEST_PERCENT, MOVED_CM = 90, 50
local LIMIT_CVAR, NO_LIMIT = "MinFrameTime.2", "0.00411111"
local PARTS = { false, true, true, false, false, true, true, false, false, true } -- with dots or without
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
local function PlaceDot(index)
    dots[index] = dots[index] or CreateDot(DOT_METRES, GOLD, NORMAL_LEVEL)
    local radius, angle = SPACING_CM * zo_sqrt(index / math.pi), index * 2.39996
    local x, y, z = zo_round(run.x + radius * math.cos(angle)), run.y + 50, zo_round(run.z + radius * math.sin(angle))
    dots[index]:Set3DRenderSpaceOrigin(WorldPositionToGuiRender3DPosition(x, y, z))
    local metres = zo_distance3D(run.x, run.y, run.z, x, y, z) / 100
    dots[index]:SetAlpha(1 - zo_clamp((metres - FADE_METRES) / (VISIBLE_METRES - FADE_METRES), 0, 1))
end

-- As the library will do it: only when the camera has turned
local function TurnDots()
    Set3DRenderSpaceToCurrentCamera(camera:GetName())
    local x, y, z = GetCameraForward(SPACE_WORLD)
    if x == run.forwardX and y == run.forwardY and z == run.forwardZ then return end
    run.forwardX, run.forwardY, run.forwardZ = x, y, z
    run.turns = run.turns + 1
    for _, dot in ipairs(dots) do dot:Set3DRenderSpaceForward(x, y, z) end
end

local function StartPart(number, now)
    run.part, run.since, run.isMeasuring = number, now, false
    ShowDots(PARTS[number])
end

local function FinishMeasuring()
    local frames, ms = { [false] = 0, [true] = 0 }, { [false] = 0, [true] = 0 }
    for _, result in ipairs(run.results) do
        frames[result.hasDots], ms[result.hasDots] = frames[result.hasDots] + result.frames, ms[result.hasDots] + result.ms
    end
    local without, with = ms[false] / frames[false], ms[true] / frames[true] -- ms for each frame
    outcome = { percent = 100 * without / with, addedMs = with - without, withoutMs = without, withMs = with, parts = run.results,
        time = GetTimeString(), zone = GetUnitZone("player") }
    table.insert(TESTHouseMarkers_Speed.results, outcome)
    addon.Log("SPEED", string.format("%.1f%%, %.2f ms added to %.2f", outcome.percent, outcome.addedMs, without))
    StopMeasuring()
end

-- Waits until the player has stood still for a moment, and waits again when they move or open a menu.
local function OnFrame()
    if outcome then return end
    local now = GetGameTimeMilliseconds()
    local _, x, y, z = GetUnitRawWorldPosition("player")
    local isPlaying = SCENE_MANAGER:IsShowing("hud") or SCENE_MANAGER:IsShowing("hudui")
    if not run or not isPlaying or zo_distance3D(x, y, z, run.x, run.y, run.z) > MOVED_CM then
        StopMeasuring()
        run = { x = x, y = y, z = z, since = now, made = 0, turns = 0, results = {}, isStarted = false }
        return
    end
    if not run.isStarted then
        if now - run.since < STAND_MS then return end
        run.isStarted = true
        TESTHouseMarkers_Speed.putBack = ReadLimits()
        SetLimits({ limit = NO_LIMIT, vsync = "0" })
    elseif run.made < DOT_COUNT then -- Everything is made before the measuring starts, a few at a time.
        for _ = 1, MADE_PER_FRAME do
            run.made = run.made + 1
            PlaceDot(run.made)
        end
        run.since = now
    elseif not run.part then
        if now - run.since >= WARM_UP_MS then StartPart(1, now) end
    else
        if PARTS[run.part] then TurnDots() end
        if not run.isMeasuring then
            if now - run.since < SETTLE_MS then return end
            run.isMeasuring, run.since, run.frames, run.turns = true, now, 0, 0
            return
        end
        run.frames = run.frames + 1
        if now - run.since < MEASURE_MS then return end
        run.results[run.part] = { hasDots = PARTS[run.part], frames = run.frames, ms = now - run.since, turns = run.turns }
        if run.part == #PARTS then return FinishMeasuring() end
        StartPart(run.part + 1, now)
    end
end

local speed = {}

function speed.Begin()
    KeepWindow()
    ReadCamera() -- makes the control for the camera
    outcome, isSpeedOpen = nil, true
    EVENT_MANAGER:RegisterForUpdate(NAME, 0, OnFrame)
end

function speed.Describe()
    if outcome then
        return string.format("Done, and your video settings are back. The game keeps %.1f%% of its speed with 600 dots."
            .. " There is nothing for you to judge: press Pass.", outcome.percent)
    end
    if not run or not run.isStarted then
        return "Stand still and leave the camera alone. The speed test starts by itself after a few seconds and takes about 75 seconds."
            .. " Dots come and go meanwhile, and the frame limit and vertical sync are off. If you move, it starts again."
    end
    if not run.part then return "Getting ready. Stand still and leave the camera alone." end
    return "Measuring, part " .. run.part .. " of " .. #PARTS .. ". Stand still and leave the camera alone."
end

function speed.Check()
    if not outcome then return "The speed test wasn't finished" end
    if outcome.percent < LOWEST_PERCENT then return string.format("%.1f%% is less than %d%%", outcome.percent, LOWEST_PERCENT) end
end

function speed.End()
    if not isSpeedOpen then return end
    isSpeedOpen = false
    EVENT_MANAGER:UnregisterForUpdate(NAME)
    StopMeasuring()
    RemoveSet()
end

addon.SpeedSteps[1] = { text = "Measure what 600 dots cost.", part = speed }

-- A reload or a logout in the middle of the speed test. If the game itself stopped, the settings are put back at the next load.
EVENT_MANAGER:RegisterForEvent(NAME, EVENT_PLAYER_DEACTIVATED, StopMeasuring)
EVENT_MANAGER:RegisterForEvent(NAME, EVENT_ADD_ON_LOADED, function(_, name)
    if name ~= addon.Name then return end
    EVENT_MANAGER:UnregisterForEvent(NAME, EVENT_ADD_ON_LOADED)
    TESTHouseMarkers_Speed = TESTHouseMarkers_Speed or { results = {} }
    PutLimitsBack()
end)
