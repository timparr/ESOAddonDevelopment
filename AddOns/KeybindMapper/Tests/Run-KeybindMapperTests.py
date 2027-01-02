"""Runs Keybind Mapper outside the game, against a stand-in for it: python Run-KeybindMapperTests.py [words in a test's name]

It needs lupa (python -m pip install lupa). No player's keys or saved settings are read.
"""
import argparse
import sys
from pathlib import Path

import standin

parser = argparse.ArgumentParser()
parser.add_argument("only", nargs="*", help="run only the tests whose name has these words")
parser.add_argument("--addon-root", type=Path, default=standin.ADDON_ROOT)
args = parser.parse_args()
lua, run = standin.load(args.addon_root)
lua.globals().Only = " ".join(args.only).lower()
run(standin.tests_root / "harness.lua")
for path in sorted(standin.tests_root.glob("*Tests.lua")):
    run(path)
passed, failed = lua.eval("Finish()")
sys.exit(1 if failed or not passed else 0)
