"""Run QuestingTools offline tests with Lua 5.1: python -m pip install lupa."""

from pathlib import Path
import argparse
import subprocess
import xml.etree.ElementTree as ET

from lupa.lua51 import LuaRuntime


tests_root = Path(__file__).resolve().parent
mas_root = tests_root.parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("--addon-root", type=Path, help="QuestingTools checkout (defaults to the MAS addon profile).")
args = parser.parse_args()

if args.addon_root is None:
    profile_script = mas_root / "Release Tools" / "AddonProfile.ps1"
    command = (
        "$ErrorActionPreference = 'Stop'; "
        f". '{profile_script}'; "
        "$p = Get-AddonProfile -Name QuestingTools; "
        "[Console]::Write($p.CheckoutPath)"
    )
    try:
        configured_root = subprocess.check_output(
            ["pwsh", "-NoProfile", "-Command", command], cwd=mas_root, text=True
        ).strip()
    except (OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Could not resolve QuestingTools checkout from the MAS profile: {error}") from error
    addon_root = Path(configured_root)
else:
    addon_root = args.addon_root.expanduser()
addon_root = addon_root.resolve()
manifest = addon_root / "QuestingTools.txt"
if not addon_root.is_dir() or not manifest.is_file():
    raise SystemExit(f"QuestingTools checkout or manifest was not found: {addon_root}")

manifest_text = manifest.read_text(encoding="utf-8-sig")
required_manifest_lines = (
    "## DependsOn: LibAddonMenu-2.0>=43 LibTimsUtilities>=10101",
    "Bindings.xml",
    "main.lua",
    "QuestingTools_Settings.lua",
    "QuestingTools_UnitTests.lua",
)
for line in required_manifest_lines:
    if line not in manifest_text:
        raise SystemExit(f"QuestingTools manifest is missing {line!r}")

bindings = ET.parse(addon_root / "Bindings.xml")
actions = [action.get("name") for action in bindings.findall(".//Action")]
expected_actions = {
    "QuestingTools_PreviousQuest",
    "QuestingTools_NextQuest",
    "QuestingTools_ToggleEnabled",
    "QuestingTools_OpenSettings",
    "QuestingTools_Debug",
}
if len(actions) != len(set(actions)) or set(actions) != expected_actions:
    raise SystemExit(f"Unexpected or duplicate QuestingTools binding actions: {actions}")

runtime = LuaRuntime(unpack_returned_tuples=True)
lua = runtime.globals()
for name, path in (
    ("MainSource", addon_root / "main.lua"),
    ("SettingsSource", addon_root / "QuestingTools_Settings.lua"),
    ("UnitTestsSource", addon_root / "QuestingTools_UnitTests.lua"),
    ("QuestingToolsTestsSource", tests_root / "QuestingToolsTests.lua"),
):
    lua[name] = path.read_text(encoding="utf-8-sig")

compile_source = runtime.eval("function(source, name) assert(loadstring(source, name)) end")
for path in addon_root.glob("*.lua"):
    compile_source(path.read_text(encoding="utf-8-sig"), path.name)

runtime.execute(lua.QuestingToolsTestsSource, name="QuestingToolsTests.lua")
