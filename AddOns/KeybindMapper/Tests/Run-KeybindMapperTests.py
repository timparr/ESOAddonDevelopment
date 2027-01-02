"""Runs Keybind Mapper outside the game, against a stand-in for it: python Run-KeybindMapperTests.py [words in a test's name]

It needs lupa (python -m pip install lupa). No player's keys or saved settings are read.
"""
import argparse
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

from lupa.lua51 import LuaRuntime

tests_root = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument("only", nargs="*", help="run only the tests whose name has these words")
parser.add_argument("--addon-root", type=Path, default=Path.home() / "OneDrive/Documents/Elder Scrolls Online/live/AddOns/KeybindMapper")
args = parser.parse_args()
root = args.addon_root
manifest = next((root / name for name in ("KeybindMapper.txt", "KeybindMapper.manifest.txt") if (root / name).is_file()), None)
if manifest is None:
    raise SystemExit(f"No manifest in {root}")
files = [line.strip() for line in manifest.read_text(encoding="utf-8").splitlines() if line.strip() and not line.startswith("#")]
for file in files:
    if not (root / file).is_file():
        raise SystemExit(f"The manifest names {file}, which isn't there")

lua = LuaRuntime(unpack_returned_tuples=True)
load = lua.eval("function(source, name) return assert(loadstring(source, '@' .. name)) end")


def run(path, name=None):
    load(path.read_text(encoding="utf-8"), name or path.name)()


run(tests_root / "game.lua")
if (tests_root / "controls.lua").is_file():
    run(tests_root / "controls.lua")
sources = [(load((root / file).read_text(encoding="utf-8"), file)) for file in files if file.endswith(".lua")]


def load_addon():
    for source in sources[:-1]:
        source()
    lua.execute("for _, name in ipairs({ 'Window', 'GameScreen', 'Tests' }) do KeybindMapper[name] = KeybindMapper[name] or { Initialize = function() end, ForgetUndo = function() end, Refresh = function() end } end")
    sources[-1]()


lua.globals().LoadAddon = load_addon
bindings = [(layer.get("name"), category.get("name"), [action.get("name") for action in category.iter("Action")])
            for layer in ET.parse(root / "Bindings.xml").getroot().iter("Layer") for category in layer.iter("Category")]


def add_our_actions():
    for layer, category, names in bindings:
        actions = lua.table_from([lua.table_from([name]) for name in names])
        lua.globals().Game.AddActions(lua.globals().GetString(lua.globals()[layer]), category, actions)


lua.globals().AddOurActions = add_our_actions
lua.globals().Only = " ".join(args.only).lower()
lua.globals().ReadAddonFile = lambda name: (root / name).read_text(encoding="utf-8")
run(tests_root / "harness.lua")
for path in sorted(tests_root.glob("*Tests.lua")):
    run(path)
passed, failed = lua.eval("Finish()")
sys.exit(1 if failed or not passed else 0)
