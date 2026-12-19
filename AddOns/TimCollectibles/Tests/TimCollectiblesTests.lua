local addonPath = assert(arg and arg[1], "Pass the path to timCollectibles.lua")
local used, messages, callbacks, passengers = {}, {}, {}, {}
local cooldown, maxCooldown, now, activeAssistant = 0, 0, 0, 0
local inCombat, groupDistance = false, 0

KEYBINDING_MANAGER = { IsChordingAlwaysEnabled = function() return true end }
EVENT_MANAGER = { RegisterForEvent = function() end }
EVENT_ADD_ON_LOADED = 1
COLLECTIBLE_CATEGORY_TYPE_ASSISTANT = 2
MOUNTED_STATE_MOUNT_RIDER = 1
function GetCollectibleInfo() return "Test collectible" end
function GetCollectibleCooldownAndDuration() return cooldown, maxCooldown end
function GetFrameTimeMilliseconds() return now end
function GetActiveCollectibleByType() return activeAssistant end
function UseCollectible(id) used[#used + 1] = id end
function df(message) messages[#messages + 1] = message end
function zo_callLater(callback) callbacks[#callbacks + 1] = callback end
function IsUnitDeadOrReincarnating() return false end
function IsUnitInCombat() return inCombat end
function IsMounted() return false end
function HasPendingCompanion() return false end
function GetGroupSize() return 1 end
function GetGroupUnitTagByIndex() return "group1" end
function GetUnitName() return "Group member" end
function GetUnitDisplayName(tag) return tag == "player" and "@self" or "@member" end
function GetTargetMountedStateInfo() return MOUNTED_STATE_MOUNT_RIDER, true, true end
function ZO_ShouldPreferUserId() return true end
function zo_strformat(_, value) return value end
function IsUnitOnline() return true end
function IsUnitInGroupSupportRange() return true end
function GetUnitWorldPosition(tag) return 1, tag == "player" and 0 or groupDistance, 0, 0 end
function zo_distance3D(x1, y1, z1, x2, y2, z2)
    return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2 + (z1 - z2) ^ 2)
end
function UseMountAsPassenger(name) passengers[#passengers + 1] = name end

assert(loadfile(addonPath))()

local function reset()
    used, messages, callbacks, passengers = {}, {}, {}, {}
    cooldown, maxCooldown, now, activeAssistant = 0, 0, 0, 0
    inCombat, groupDistance = false, 0
    PressTime, chatspamQueued = nil, nil
end

reset()
timCollectibles.PrintCooldownOrUseCollectible(336)
assert(#used == 1 and used[1] == 336, "Ready collectible should be used")
assert(#callbacks == 0, "Ready collectible should not queue a cooldown message")

reset()
cooldown, maxCooldown = 2500, 5000
timCollectibles.PrintCooldownOrUseCollectible(336)
timCollectibles.PrintCooldownOrUseCollectible(336)
assert(#used == 0 and #messages == 2, "Cooldown should prevent use and report each attempt")
assert(#callbacks == 1, "Repeated attempts should queue only one completion message")
callbacks[1]()
assert(chatspamQueued == nil and #messages == 3, "Cooldown completion should clear the queue")

reset()
PressTime, now, activeAssistant = 100, 600, 0
timCollectibles.HandleAssistant(267)
assert(#used == 1 and used[1] == 267, "A tap should summon an inactive assistant")

reset()
PressTime, now, activeAssistant = 100, 600, 267
timCollectibles.HandleAssistant(267)
assert(#used == 0, "A tap should not dismiss the active assistant")

reset()
PressTime, now, activeAssistant = 100, 601, 267
timCollectibles.HandleAssistant(267)
assert(#used == 1 and used[1] == 267, "A hold over 500 ms should dismiss the active assistant")

reset()
inCombat = true
timCollectibles.MountPlayer()
assert(#passengers == 0, "Mounting should be blocked in combat")

reset()
groupDistance = 499
timCollectibles.MountPlayer()
assert(#passengers == 1 and passengers[1] == "@member", "A nearby eligible group member should be selected")

reset()
groupDistance = 500
timCollectibles.MountPlayer()
assert(#passengers == 0, "A group member at the distance limit should not be selected")

print("TimCollectibles offline tests passed: 8 cases.")
