"""Loads Keybind Mapper outside the game, against the stand-in for it in game.lua and controls.lua."""
import re
import xml.etree.ElementTree as ET
from pathlib import Path

from lupa.lua51 import LuaRuntime

tests_root = Path(__file__).resolve().parent
ADDON_ROOT = Path.home() / "OneDrive/Documents/Elder Scrolls Online/live/AddOns/KeybindMapper"


# The game's own code for its binding screen, from a copy of its interface files
GAME_ROOT = Path("C:/git/EsoUi/esoui/esoui/ingame/keybindings")
GAME_FILES = ("keybindings_manager.lua", "keyboard/keybindings.lua")


def load(root):
    """Returns Lua with the addon ready to be loaded by Game.Reload, and a function that runs a file."""
    manifest = next((root / name for name in ("KeybindMapper.txt", "KeybindMapper.manifest.txt") if (root / name).is_file()), None)
    if manifest is None:
        raise SystemExit(f"No manifest in {root}")
    files = [line.strip() for line in manifest.read_text(encoding="utf-8").splitlines() if line.strip() and not line.startswith("#")]
    for file in files:
        if not (root / file).is_file():
            raise SystemExit(f"The manifest names {file}, which isn't there")

    lua = LuaRuntime(unpack_returned_tuples=True)
    compile_lua = lua.eval("function(source, name) return assert(loadstring(source, '@' .. name)) end")


    def run(path, name=None):
        compile_lua(path.read_text(encoding="utf-8"), name or path.name)()


    # The functions that the game's documentation names for each kind of control, when it is on this PC
    documentation = Path("C:/git/EsoUi/esoui/ESOUIDocumentation.txt")
    if documentation.is_file():
        allowed, kind = lua.table(), ""
        for line in documentation.read_text(encoding="utf-8", errors="replace").splitlines():
            if line.startswith("h"):
                kind = line.split(". ", 1)[-1]
            elif kind.endswith("Control") and (match := re.match(r"\* (\w+)", line)):
                allowed[f"{kind}.{match[1]}"] = True
        lua.globals().GameControlFunctions = allowed
    lua.globals().AddonTopLevels = lua.table_from([control.get("name") for file in files if file.endswith(".xml") and file != "Bindings.xml"
                                                  for control in ET.parse(root / file).getroot().iter("TopLevelControl")])

    run(tests_root / "game.lua")
    run(tests_root / "controls.lua")
    lua.globals().GameBindingScreen = lua.table_from([compile_lua((GAME_ROOT / file).read_text(encoding="utf-8"), file) for file in GAME_FILES])
    run(tests_root / "bindingscreen.lua")
    sources = [(compile_lua((root / file).read_text(encoding="utf-8"), file)) for file in files if file.endswith(".lua")]


    def load_addon():
        for source in sources[:-1]:
            source()
        sources[-1]()


    lua.globals().LoadAddon = load_addon
    bindings = [(layer.get("name"), category.get("name"), [action.get("name") for action in category.iter("Action")])
                for layer in ET.parse(root / "Bindings.xml").getroot().iter("Layer") for category in layer.iter("Category")]


    def add_our_actions():
        for layer, category, names in bindings:
            actions = lua.table_from([lua.table_from([name]) for name in names])
            lua.globals().Game.AddActions(lua.globals().GetString(lua.globals()[layer]), category, actions)


    lua.globals().AddOurActions = add_our_actions
    lua.globals().ReadTestFile = lambda name: (tests_root / name).read_text(encoding="utf-8")
    lua.globals().ReadTestProjectFile = lambda name: (ADDON_ROOT.parent / "TimsPrivateTestSuite" / name).read_text(encoding="utf-8-sig")
    lua.globals().ReadAddonFile = lambda name: (root / name).read_text(encoding="utf-8")
    return lua, run
