"""Writes Keybind Mapper's Core/GameActions.lua: the names of the game's own actions, from a copy of the game's interface code.

python make_game_actions.py <bindings.xml of ingame/globals> <path of the addon's Core/GameActions.lua>

The game doesn't say which addon an action belongs to. This list tells the game's own actions from an addon's under one of the game's headings.
"""
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

names = []
for action in ET.parse(sys.argv[1]).getroot().iter("Action"):
    if action.get("hideAction") != "true" and action.get("name") not in names:
        names.append(action.get("name"))
lines = ["-- Made by Tools/make_game_actions.py in ESOAddonDevelopment from the game's own bindings.xml, version 12.1.6. Don't edit it by hand.",
         "KeybindMapper.GameActions = {"]
lines += [f'    ["{name}"] = true,' for name in names]
Path(sys.argv[2]).write_text("\n".join(lines + ["}"]) + "\n", encoding="utf-8", newline="\n")
print(len(names), "actions")
