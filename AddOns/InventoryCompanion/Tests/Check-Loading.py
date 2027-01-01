"""Load the whole addon outside the game, in the order of its manifest, and start it with empty settings.

python Check-Loading.py ADDON_ROOT BEFORE [--library-root FOLDER]
BEFORE is a commit or tag that is known to work. Ends with 1 when something is wrong:
- a file doesn't load, or the start-up stops (what draws panels is replaced by stand-ins)
- a name that a file fetches from another table while it loads is nil at that moment, or a later file replaces it there
  or takes it out
- code calls a function of one of the addon's tables, such as this.Part.Name(), that is not there after loading
- a file uses a global variable that no file used in BEFORE, which is what a forgotten local becomes
- a function or table that InventoryCompanion had in BEFORE is gone
- the manifest and the folder don't hold the same Lua files
"""
import argparse
import re
import struct
from pathlib import Path

from lupa.lua51 import LuaRuntime

from addon_source import AddonSource
from game_stand_ins import STUBS
from library_source import LibrarySource, addon_folder
from lua_reader import statements, tokens

parser = argparse.ArgumentParser()
parser.add_argument("addon_root", type=Path)
parser.add_argument("before")
parser.add_argument("--library-root", type=Path, help="LibTimsUtilities checkout (defaults to the MAS addon profile).")
args = parser.parse_args()
library = LibrarySource(addon_folder("LibTimsUtilities", args.library_root))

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
missing, fetched = {}, {}
function CheckFetched(file, name, origin, value, now)
    if value == nil then missing[#missing + 1] = file .. " fetches " .. name .. ", which is nil" end
    local _, atEnd = pcall(now)  -- After the whole file: one that keeps the original and then wraps it is fine.
    fetched[#fetched + 1] = function()
        local ok, later = pcall(now)
        if not ok then later = nil end
        if later == atEnd then return end
        missing[#missing + 1] = file .. " fetches " .. origin .. ", which a later file "
            .. (later == nil and "takes out" or "replaces")
    end
end
function CheckCalled(file, part, name)
    local value = InventoryCompanion[part]
    if value == nil or type(value) == "table" and value[name] == nil then
        missing[#missing + 1] = file .. " calls " .. part .. "." .. name .. ", which is not there"
    end
end
"""

START = r"""
local this = InventoryCompanion
local drawing = { "InitResourceProgressBars", "InitItemTrackerPanel", "InitCurrencyPanel",
    "InitializeItemTransfersPanel", "CreateSettingsPanel", "RefreshCurrencyPanel" }
for _, name in ipairs(drawing) do
    assert(type(this[name]) == "function", name)
    this[name] = function() end
end
assert(type(this.PanelLayout.CompleteInitialization) == "function")
this.PanelLayout.CompleteInitialization = function() end
local function Copy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[key] = Copy(child) end
    return copy
end
local function New(_, _, version, _, defaults)
    local settings = Copy(defaults)
    settings.version = version
    return settings
end
ZO_SavedVars = { NewAccountWide = New, NewCharacterIdSettings = New }
started, failure = xpcall(function() start(EVENT_ADD_ON_LOADED, this.Name) end, debug.traceback)
started = started and this.state.isLoaded
"""

NAMES = r"""
names = {}
for name, value in pairs(InventoryCompanion) do
    if type(value) == "function" or type(value) == "table" then names[name] = type(value) end
    if type(value) == "table" and type(name) == "string" and name:match("^[A-Z]") then
        for inner, part in pairs(value) do
            if type(part) == "function" then names[name .. "." .. tostring(inner)] = "function" end
        end
    end
end
"""


def calls(source: str) -> set[tuple[str, str]]:
    """(table, function) of each call such as this.Part.Name(), also through a local part = this.Part."""
    words = ["", *(token[2] for token in tokens(source)), "", "", "", "", ""]
    own = ("this", "InventoryCompanion")
    parts = {words[i + 1]: words[i + 5] for i, word in enumerate(words[:-6]) if word == "local" and words[i + 2] == "="
        and words[i + 3] in own and words[i + 4] == "." and words[i + 6] not in (".", ":", "(", "[", "or", "and", "{")}
    found = set()
    for i, word in enumerate(words[:-5]):
        if words[i - 1] in (".", ":", "function"):
            continue
        if word in own and words[i + 1] == words[i + 3] == "." and words[i + 5] == "(":
            found.add((words[i + 2], words[i + 4]))
        elif word in parts and words[i + 1] == "." and words[i + 3] == "(":
            found.add((parts[word], words[i + 2]))
    return found


def run(source: AddonSource):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(STUBS)
    library.load(lua)
    lua.execute(GAME)
    problems, fetched = [], 0
    for name in source.files:
        text = source.read(name)
        names = [pair for entry in statements(text, name)[0] if entry.fetched() for pair in entry.fetched_as()]
        fetched += len(names)
        text += "".join(f'\nCheckFetched("{name}", "{found}", "{origin}", {found}, function() return {origin} end)'
            for found, origin in names)
        try:
            lua.execute(text, name="@" + name)
        except Exception as error:
            problems.append(f"{name} doesn't load: {error}")
    lua.execute("for _, check in ipairs(fetched) do check() end")
    for name in source.files:
        for part, inner in sorted(calls(source.read(name))):
            lua.globals().CheckCalled(name, part, inner)
    problems += list(lua.globals().missing.values())
    lua.execute(NAMES)
    public = dict(lua.globals().names.items())
    if not problems:
        lua.execute(START)
        if not lua.globals().started:
            problems.append(f"the start-up stops: {lua.globals().failure}")
    return problems, public, fetched


compiler = LuaRuntime(encoding=None)
compile_lua = compiler.eval(b"function(source) return string.dump(assert(loadstring(source))) end")


def used_globals(source: str) -> set[str]:
    """The global variables that the code reads or sets, from its compiled form (the Lua 5.1 file format)."""
    data, names, place = compile_lua(source.encode("utf-8")), set(), 12
    size = data[8]  # Of the lengths in front of a text.

    def number():
        nonlocal place
        place += 4
        return struct.unpack_from("<i", data, place - 4)[0]

    def text():
        nonlocal place
        length = int.from_bytes(data[place:place + size], "little")
        place += size + length
        return data[place - length:place - 1] if length else b""

    def skip(count):
        nonlocal place
        place += count

    def function():
        text(), number(), number(), skip(4)
        count = number()
        code = struct.unpack_from(f"<{count}I", data, place)
        skip(4 * count)
        constants = []
        for _ in range(number()):
            kind = data[place]
            skip(1)
            constants.append(text() if kind == 4 else None)
            skip({0: 0, 1: 1, 3: 8, 4: 0}[kind])
        for _ in range(number()):
            function()
        lines = number()
        skip(4 * lines)
        for _ in range(number()):
            text(), skip(8)
        for _ in range(number()):
            text()
        names.update(constants[word >> 14].decode() for word in code if word & 63 in (5, 7))  # GETGLOBAL, SETGLOBAL

    function()
    assert place == len(data), "the compiled code was not read to its end"
    return names


before, after = AddonSource(args.addon_root, args.before), AddonSource(args.addon_root)
problems, public, fetched = run(after)
old_problems, old_public, _ = run(before)
problems += [f"{args.before} itself fails: {problem}" for problem in old_problems]
known = set().union(*(used_globals(before.read(name)) for name in before.files))
for name in after.files:
    problems += [f"{name} uses a global variable that is new: {found}" for found in sorted(used_globals(after.read(name)) - known)]
problems += [f"InventoryCompanion.{name} is gone" for name in sorted(old_public.keys() - public.keys())]
folder = {path.relative_to(args.addon_root).as_posix() for path in args.addon_root.rglob("*.lua")}
folder = {name for name in folder if not re.match(r"(\.|Project/|generated-eso-api/)", name)}
problems += [f"{name} is in the folder but not in the manifest" for name in sorted(folder - set(after.files))]
problems += [f"{name} is twice in the manifest" for name in sorted({name for name in after.files if after.files.count(name) > 1})]
for problem in problems:
    print("PROBLEM " + problem)
for name in sorted(public.keys() - old_public.keys()):
    print(f"new: InventoryCompanion.{name}")
print(f"{len(after.files)} files loaded in order, {fetched} fetched names, {len(problems)} problems")
raise SystemExit(1 if problems else 0)
