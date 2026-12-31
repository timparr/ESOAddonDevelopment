"""Convert a real older SavedVariables file with the current code, and check the last release refuses the result.

python Test-RealFileMigration.py ADDON_ROOT OLD_FILE [RELEASE_TAG] [NEWER_FILE] [--library-root FOLDER]
Every file is read only: the conversion happens in memory.
"""
import argparse
import subprocess
from pathlib import Path

from lupa.lua51 import LuaRuntime

from library_source import LibrarySource, addon_folder

parser = argparse.ArgumentParser()
parser.add_argument("addon_root", type=Path)
parser.add_argument("old_file", type=Path)
parser.add_argument("release_tag", nargs="?", default="v1.10.0")
parser.add_argument("newer_file", type=Path, nargs="?")
parser.add_argument("--library-root", type=Path, help="LibTimsUtilities checkout (defaults to the MAS addon profile).")
args = parser.parse_args()
root, old_file, tag, newer_file = args.addon_root, args.old_file, args.release_tag, args.newer_file
library = LibrarySource(addon_folder("LibTimsUtilities", args.library_root))

BEFORE_DATABASE = ["Core/Init.lua", "Core/Utils.lua", "Core/DiagnosticLog.lua", "Core/Constants.lua",
    "Core/InventoryScanner.lua", "Core/FCOItemSaver.lua", "Core/TamrielTradeCentre.lua"]
MODULES = BEFORE_DATABASE + ["Banking/CurrencyHelper.lua", "Tracking/ItemFilters.lua", "Tracking/ItemDatabase.lua"]

STUBS = r"""
-- Game constants only need to be distinct numbers here.
local nextConstant = 1000
setmetatable(_G, { __index = function(_, name)
    if type(name) == "string" and name:match("^[A-Z][A-Z0-9_]*_[A-Z0-9_]+$") then
        nextConstant = nextConstant + 1; rawset(_G, name, nextConstant); return nextConstant
    end
end })
CURT_ITERATION_BEGIN, CURT_ITERATION_END = 1, 12
messages, constructed = {}, 0
SLASH_COMMANDS = {}
EVENT_MANAGER = { RegisterForEvent = function(_, _, event, callback) if event == EVENT_ADD_ON_LOADED then onLoaded = callback end end,
    UnregisterForEvent = function() end, RegisterForUpdate = function() end, UnregisterForUpdate = function() end }
CALLBACK_MANAGER = { FireCallbacks = function() end, RegisterCallback = function() end }
ZO_SavedVars = setmetatable({}, { __index = function() return function() constructed = constructed + 1; error("constructor reached") end end })
function d(text) messages[#messages + 1] = tostring(text) end
function GetDisplayName() return "@Tim-P" end
function GetTimeStamp() return 1 end
function GetGameTimeMilliseconds() return 0 end
function GetAPIVersion() return 101051 end
function GetUnitName() return "test" end
function GetCurrentCharacterId() return "1" end
function GetCurrencyName(id) return "Currency " .. id end
function IsCurrencyValid() return true end
function ShouldShowCurrencyInCurrencyPanel() return true end
-- Real ids: gold, alliance points, Tel Var and writ vouchers are held by a character; the others by the account.
function GetCurrencyPlayerStoredLocation(id) return id <= 4 and CURRENCY_LOCATION_CHARACTER or CURRENCY_LOCATION_ACCOUNT end
function ZO_CreateStringId() end
function zo_strformat(_, text) return text end
function zo_strlower(text) return string.lower(text) end
function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, child in pairs(value) do result[key] = copy(child) end
    return result
end
function compare(before, after, path, found)
    if type(before) == "table" and type(after) == "table" then
        for key, value in pairs(before) do compare(value, after[key], path .. "/" .. tostring(key), found) end
        for key, value in pairs(after) do if before[key] == nil then compare(nil, value, path .. "/" .. tostring(key), found) end end
    elseif before ~= after then
        found[#found + 1] = path .. ": " .. tostring(before) .. " -> " .. tostring(after)
    end
    return found
end
"""


def runtime(read, data_text):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(STUBS)
    library.load(lua)
    lua.execute(data_text)
    for name in MODULES:
        source = read(name)
        if source is not None:
            lua.execute(source, name=name)
    return lua


def current(name):
    if name == "Core/Utils.lua" and not (root / name).is_file():
        return None  # Only releases from before the move onto LibTimsUtilities have it.
    return (root / name).read_text(encoding="utf-8-sig")


def released(name):
    result = subprocess.run(["git", "show", f"{tag}:{name}"], cwd=root, capture_output=True)
    return result.stdout.decode("utf-8-sig") if result.returncode == 0 else None


old_text = old_file.read_text(encoding="utf-8-sig")
lua = runtime(current, old_text)
print("current addon:", lua.eval("InventoryCompanion.Version"), "settings", lua.eval("InventoryCompanion.SettingsVersion"))
lua.execute("""
local saved = _G[InventoryCompanion.SettingsName]
assert(type(saved) == "table", "the file has no " .. InventoryCompanion.SettingsName)
original = copy(saved)
InventoryCompanion.FCOItemSaver.RegisterBuiltInGroups()
InventoryCompanion.PrepareSavedVariables()
differences = compare(original, saved, "", {})
first = copy(saved)
InventoryCompanion.PrepareSavedVariables()
again = compare(first, saved, "", {})
""")
import collections, re
groups = collections.OrderedDict()
for line in sorted(lua.globals().differences.values()):
    path, change = line.split(": ", 1)
    key = re.sub(r"\d{6,}", "<char>", path)
    key = re.sub(r"(trackedRules)/[^/]+", r"\1/<group>", key)
    key = re.sub(r"(summaryOrder)/\d+", r"\1/<n>", key)
    if "summaryOrder" in key:
        change = "..."
    groups.setdefault((key, change), []).append(line)
for (key, change), lines in groups.items():
    print(f"{len(lines):5} x {key}: {change}")
print("changes when converted a second time:", len(lua.globals().again))


def serialise(lua, name):
    return lua.eval("""function(name)
        local function write(value)
            if type(value) == "string" then return string.format("%q", value) end
            if type(value) ~= "table" then return type(value) == "number" and string.format("%.17g", value) or tostring(value) end
            local parts = {}
            for key, child in pairs(value) do parts[#parts + 1] = "[" .. write(key) .. "]=" .. write(child) end
            return "{" .. table.concat(parts, ",\\n") .. "}"
        end
        return name .. " = " .. write(_G[name])
    end""")(name)


settings_name = lua.eval("InventoryCompanion.SettingsName")
targets = {"converted file": serialise(lua, settings_name)}
if newer_file:
    targets[newer_file.name] = newer_file.read_text(encoding="utf-8-sig")
for label, text in targets.items():
    old = runtime(released, text)
    old.globals().currentSettingsName = settings_name
    old.execute("""
    InventoryCompanion.SettingsName = currentSettingsName
    before, beforeDiagnostics = copy(_G[currentSettingsName]), copy(rawget(_G, "InventoryCompanion_Diagnostics"))
    assert(type(before) == "table")
    ok, failure = pcall(onLoaded, EVENT_ADD_ON_LOADED, InventoryCompanion.Name)
    changed = compare(before, _G[currentSettingsName], "", {})
    changedDiagnostics = compare(beforeDiagnostics, rawget(_G, "InventoryCompanion_Diagnostics"), "", {})
    """)
    g = old.globals()
    print(f"{tag} ({old.eval('InventoryCompanion.Version')}) on {label}: loaded={g.ok}, settings constructors reached={g.constructed}, "
          f"settings changed={len(g.changed)}, diagnostics changed={len(g.changedDiagnostics)}\n  {str(g.failure)[:420]}")
