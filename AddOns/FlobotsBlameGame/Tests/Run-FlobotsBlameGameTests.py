"""Run Flobot's Blame Game offline tests with Lua 5.1: python -m pip install lupa."""

from pathlib import Path
import argparse
import subprocess

from lupa.lua51 import LuaRuntime


tests_root = Path(__file__).resolve().parent
mas_root = tests_root.parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("--addon-root", type=Path, help="FlobotsBlameGame checkout (defaults to the MAS addon profile).")
args = parser.parse_args()

if args.addon_root is None:
    profile_script = mas_root / "Release Tools" / "AddonProfile.ps1"
    command = (
        "$ErrorActionPreference = 'Stop'; "
        f". '{profile_script}'; "
        "$p = Get-AddonProfile -Name FlobotsBlameGame; "
        "[Console]::Write($p.CheckoutPath)"
    )
    try:
        configured_root = subprocess.check_output(
            ["pwsh", "-NoProfile", "-Command", command], cwd=mas_root, text=True
        ).strip()
    except (OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Could not resolve FlobotsBlameGame checkout from the MAS profile: {error}") from error
    addon_root = Path(configured_root)
else:
    addon_root = args.addon_root.expanduser()
addon_root = addon_root.resolve()
manifest = addon_root / "FlobotsBlameGame.txt"
if not manifest.is_file():
    raise SystemExit(f"FlobotsBlameGame checkout or manifest was not found: {addon_root}")

manifest_lines = [line.strip() for line in manifest.read_text(encoding="utf-8-sig").splitlines()]
if "## SavedVariables: FlobotsBlameGame_Diagnostics" not in manifest_lines:
    raise SystemExit("The manifest must declare FlobotsBlameGame_Diagnostics as its only saved variable")

runtime = LuaRuntime(unpack_returned_tuples=True)
lua = runtime.globals()
runtime.execute((tests_root / "FlobotsBlameGameTests.lua").read_text(encoding="utf-8"))

# Load the addon the way the game does: the Lua files that the manifest lists, in its order.
load_file = runtime.eval("function(source, name) assert(loadstring(source, name))() end")
for line in manifest_lines:
    if line.endswith(".lua"):
        load_file((addon_root / line).read_text(encoding="utf-8-sig"), line)

lua.RunTests()
