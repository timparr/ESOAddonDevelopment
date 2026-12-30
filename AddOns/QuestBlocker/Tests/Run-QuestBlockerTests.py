"""Run QuestBlocker offline tests with Lua 5.1: python -m pip install lupa."""

from pathlib import Path
import argparse
import re
import subprocess
import xml.etree.ElementTree as ET

from lupa.lua51 import LuaRuntime


tests_root = Path(__file__).resolve().parent
mas_root = tests_root.parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("--addon-root", type=Path, help="QuestBlocker checkout (defaults to the MAS addon profile).")
args = parser.parse_args()

if args.addon_root is None:
    profile_script = mas_root / "Release Tools" / "AddonProfile.ps1"
    command = (
        "$ErrorActionPreference = 'Stop'; "
        f". '{profile_script}'; "
        "$p = Get-AddonProfile -Name QuestBlocker; "
        "[Console]::Write($p.CheckoutPath)"
    )
    try:
        configured_root = subprocess.check_output(
            ["pwsh", "-NoProfile", "-Command", command], cwd=mas_root, text=True
        ).strip()
    except (OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Could not resolve QuestBlocker checkout from the MAS profile: {error}") from error
    addon_root = Path(configured_root)
else:
    addon_root = args.addon_root.expanduser()
addon_root = addon_root.resolve()
manifest = addon_root / "QuestBlocker.txt"
if not addon_root.is_dir() or not manifest.is_file():
    raise SystemExit(f"QuestBlocker checkout or manifest was not found: {addon_root}")

manifest_text = manifest.read_text(encoding="utf-8-sig")
required_manifest_lines = (
    "## DependsOn: LibAddonMenu-2.0>=43 LibTimsUtilities>=10100",
    "Bindings.xml",
    "main.lua",
    "QuestBlocker_Conversations.lua",
    "QuestBlocker_Books.lua",
    "QuestBlocker_Settings.lua",
    "QuestBlocker_UnitTests.lua",
)
for line in required_manifest_lines:
    if line not in manifest_text:
        raise SystemExit(f"QuestBlocker manifest is missing {line!r}")

versions = re.findall(r"^## Version: (\d+\.\d+\.\d+)$", manifest_text, re.M)
if len(versions) != 1:
    raise SystemExit(f"QuestBlocker manifest needs one version of the form a.b.c: {versions}")

bindings = ET.parse(addon_root / "Bindings.xml")
actions = [action.get("name") for action in bindings.findall(".//Action")]
expected_actions = {
    "QuestBlocker_PreviousQuest",
    "QuestBlocker_NextQuest",
    "QuestBlocker_ToggleEnabled",
    "QuestBlocker_OpenSettings",
    "QuestBlocker_Debug",
}
if len(actions) != len(set(actions)) or set(actions) != expected_actions:
    raise SystemExit(f"Unexpected or duplicate QuestBlocker binding actions: {actions}")

runtime = LuaRuntime(unpack_returned_tuples=True)
lua = runtime.globals()
lua.ManifestVersion = versions[0]
for name, path in (
    ("MainSource", addon_root / "main.lua"),
    ("ConversationsSource", addon_root / "QuestBlocker_Conversations.lua"),
    ("BooksSource", addon_root / "QuestBlocker_Books.lua"),
    ("SettingsSource", addon_root / "QuestBlocker_Settings.lua"),
    ("UnitTestsSource", addon_root / "QuestBlocker_UnitTests.lua"),
    ("QuestBlockerTestsSource", tests_root / "QuestBlockerTests.lua"),
):
    lua[name] = path.read_text(encoding="utf-8-sig")

# The last released code, to prove that it can still read the saved settings of this version.
RELEASED = "v1.0.0"
for name, file_name in (
    ("ReleasedMainSource", "main.lua"),
    ("ReleasedSettingsSource", "QuestBlocker_Settings.lua"),
    ("ReleasedUnitTestsSource", "QuestBlocker_UnitTests.lua"),
):
    lua[name] = subprocess.check_output(
        ["git", "show", f"{RELEASED}:{file_name}"], cwd=addon_root
    ).decode("utf-8-sig")

compile_source = runtime.eval("function(source, name) assert(loadstring(source, name)) end")
for path in addon_root.glob("*.lua"):
    compile_source(path.read_text(encoding="utf-8-sig"), path.name)

runtime.execute(lua.QuestBlockerTestsSource, name="QuestBlockerTests.lua")
