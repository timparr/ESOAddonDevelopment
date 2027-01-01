"""Stand-ins for the parts of the game that the addon needs while it loads and prepares its settings."""
STUBS = r"""
local nextConstant = 1000
setmetatable(_G, { __index = function(_, name)
    if type(name) == "string" and name:match("^[A-Z][A-Z0-9_]*_[A-Z0-9_]+$") then
        nextConstant = nextConstant + 1; rawset(_G, name, nextConstant); return nextConstant
    end
end })
CURT_ITERATION_BEGIN, CURT_ITERATION_END = 1, 12
CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = 1, 2, 3
messages, SLASH_COMMANDS = {}, {}
local function Nothing() end
EVENT_MANAGER = { RegisterForEvent = Nothing, UnregisterForEvent = Nothing, RegisterForUpdate = Nothing,
    UnregisterForUpdate = Nothing }
CALLBACK_MANAGER = { FireCallbacks = Nothing, RegisterCallback = Nothing }
function d(text) messages[#messages + 1] = tostring(text) end
function GetDisplayName() return "@Someone" end
function GetTimeStamp() return 1 end
function GetGameTimeMilliseconds() return 0 end
function GetAPIVersion() return 101051 end
function GetUnitName() return "test" end
function GetCurrentCharacterId() return "1" end
function GetCurrencyName(id) return "Currency " .. id end
function IsCurrencyValid() return true end
function ShouldShowCurrencyInCurrencyPanel() return true end
function GetCurrencyPlayerStoredLocation(id) return id <= 4 and CURRENCY_LOCATION_CHARACTER or CURRENCY_LOCATION_ACCOUNT end
function CanCurrencyBeStoredInLocation() return true end
function ZO_CreateStringId() end
function zo_strformat(_, text) return text end
function zo_strlower(text) return string.lower(text) end

function write(value, seen)
    if type(value) == "string" then return string.format("%q", value) end
    if type(value) == "number" then return string.format("%.17g", value) end
    if type(value) ~= "table" then return type(value) == "function" and "function" or tostring(value) end
    seen = seen or {}
    if seen[value] then return "cycle" end
    seen[value] = true
    local parts = {}
    for key, child in pairs(value) do parts[#parts + 1] = "[" .. write(key, seen) .. "]=" .. write(child, seen) end
    seen[value] = nil
    table.sort(parts)
    return "{" .. table.concat(parts, ",") .. "}"
end
"""

# Anything else of the game's is one object that can be called, indexed and compared, and gives itself back.
GAME = r"""
local anything, numbers = {}, getmetatable(_G).__index
local function Itself() return anything end
local function One() return 1 end
setmetatable(anything, { __index = Itself, __call = Itself, __concat = function() return "text" end,
    __add = One, __sub = One, __mul = One, __div = One, __mod = One, __unm = One,
    __lt = function() return false end, __le = function() return true end })
setmetatable(_G, { __index = function(globals, name)
    if type(name) ~= "string" or not name:match("^[A-Z]") then return nil end
    for _, kind in ipairs({ "_FRAGMENT$", "_MANAGER$", "_SCENE$", "_DIALOGS$" }) do
        if name:match(kind) then return anything end
    end
    local number = numbers(globals, name)
    if number ~= nil then return number end
    return anything
end })
EVENT_MANAGER = { RegisterForEvent = function(_, _, event, callback)
        if event == EVENT_ADD_ON_LOADED then start = callback end
    end, UnregisterForEvent = function() end, AddFilterForEvent = function() end,
    RegisterForUpdate = function() end, UnregisterForUpdate = function() end }
function zo_callLater() return 1 end
"""
