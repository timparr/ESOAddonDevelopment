-- Just enough of the world for the library's own unit test of world markers. For suites that run the library's unit tests, and load
-- this after their own stand-ins: these tests, and those of TimsPrivateTestSuite. WorldMarkerTests.lua tests the markers in detail.
local worldControl = setmetatable({}, { __index = function() return function() return 0, 0, 0 end end })
WINDOW_MANAGER = {
    CreateControl = function() return worldControl end,
    CreateTopLevelWindow = function() return worldControl end,
}
function EVENT_MANAGER:RegisterForUpdate() end
function EVENT_MANAGER:UnregisterForUpdate() end
ZO_HUDFadeSceneFragment = { New = function() return {} end }
local worldScene = { AddFragment = function() end, RemoveFragment = function() end }
HUD_SCENE, HUD_UI_SCENE, HOUSING_EDITOR_HUD_SCENE, HOUSING_EDITOR_HUD_UI_SCENE = worldScene, worldScene, worldScene, worldScene
function GetUnitRawWorldPosition() return 1, 1000, 1000, 1000 end
function WorldPositionToGuiRender3DPosition(x, y, z) return x / 100, y / 100, z / 100 end
function Set3DRenderSpaceToCurrentCamera() end
function GetCameraForward() return 0, 0, 1 end
zo_sqrt, zo_atan2, zo_round = math.sqrt, math.atan2, function(value) return math.floor(value + 0.5) end
function zo_distance3D() return 0 end
function ZO_ShallowTableCopy(source)
    local copy = {}
    for key, value in pairs(source) do copy[key] = value end
    return copy
end
