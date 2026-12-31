"""Run isolated LibTimsUtilities tests against the selected Lua 5.1 checkout."""

import argparse
from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET

from lupa.lua51 import LuaRuntime


tests_root = Path(__file__).resolve().parent
mas_root = tests_root.parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("--addon-root", type=Path, help="Library checkout; defaults to the MAS profile.")
args = parser.parse_args()
if args.addon_root is None:
    profile_script = mas_root / "Release Tools" / "AddonProfile.ps1"
    command = (
        "$ErrorActionPreference = 'Stop'; "
        f". '{profile_script}'; "
        "$p = Get-AddonProfile -Name LibTimsUtilities; "
        "[Console]::Write($p.CheckoutPath)"
    )
    try:
        root = Path(subprocess.check_output(
            ["pwsh", "-NoProfile", "-Command", command], cwd=mas_root, text=True
        ).strip())
    except (OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Could not resolve the library checkout from its MAS profile: {error}") from error
else:
    root = args.addon_root.expanduser()
root = root.resolve()
manifest = root / "LibTimsUtilities.txt"
if not manifest.is_file():
    raise SystemExit(f"Library manifest not found: {manifest}")

entries = [
    line.strip() for line in manifest.read_text(encoding="utf-8-sig").splitlines()
    if line.strip() and not line.lstrip().startswith(("#", "--", ";"))
]
expected = [
    "LibTimsUtilities.lua", "Messages.lua", "Formatting.lua", "Geometry.lua", "OldNames.lua", "Tables.lua",
    "Dialogs.lua", "Interactions.lua", "RefreshQueue.lua", "Timing.lua", "IconPickerCatalog.lua", "IconTextureBounds.lua",
    "IconPicker.xml", "IconPicker.lua", "LibTimsUtilities_UnitTests.lua", "LibTimsUtilities_ObservedTests.lua", "Bindings.xml",
]
# The installed library stays at 1.1.1 until the groups and shared helpers join main. Then this goes.
new_files = {"OldNames.lua", "Tables.lua", "Dialogs.lua", "Interactions.lua", "RefreshQueue.lua"}
has_shared_helpers = entries != [entry for entry in expected if entry not in new_files]
if not has_shared_helpers:
    print("This library is from before the groups and shared helpers: their tests are left out.")
elif entries != expected:
    raise SystemExit(f"Unexpected manifest order: {entries}")
for entry in entries:
    if not (root / entry).is_file():
        raise SystemExit(f"Manifest entry is missing: {entry}")

picker_xml = ET.parse(root / "IconPicker.xml")
names = {node.get("name") for node in picker_xml.iter()}
for required in (
    "LibTimsUtilities_IconPickerWindow", "LibTimsUtilities_EditorActionButton",
    "LibTimsUtilities_IconPickerIconButton_Template",
    "LibTimsUtilities_IconPickerCategoryButton_Template",
    "LibTimsUtilities_IconPickerHeading_Template",
):
    if required not in names:
        raise SystemExit(f"Picker XML is missing {required}")
if any("InventoryCompanion" in value for node in picker_xml.iter() for value in node.attrib.values()):
    raise SystemExit("Picker XML must not depend on InventoryCompanion")
ET.parse(root / "Bindings.xml")

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute((tests_root / "LibraryTests.lua").read_text(encoding="utf-8-sig"))
for entry in entries:
    if entry.endswith(".lua"):
        lua.execute((root / entry).read_text(encoding="utf-8-sig"), name=entry)

if has_shared_helpers:
    lua.execute((tests_root / "SharedHelperTests.lua").read_text(encoding="utf-8-sig"))
    lua.execute((tests_root / "InventoryCompanionHelperTests.lua").read_text(encoding="utf-8-sig"))

picker_lua = LuaRuntime(unpack_returned_tuples=True)
picker_lua.globals().HasSharedHelpers = has_shared_helpers
for variable, entry in (
    ("IconPickerCatalogSource", "IconPickerCatalog.lua"),
    ("IconTextureBoundsSource", "IconTextureBounds.lua"),
    ("IconPickerSource", "IconPicker.lua"),
):
    picker_lua.globals()[variable] = (root / entry).read_text(encoding="utf-8-sig")
picker_lua.execute((tests_root / "IconPickerTests.lua").read_text(encoding="utf-8-sig"))

passed = total = 0
suites = [lua.globals().GetLibraryTests(), picker_lua.globals().GetIconPickerTests()]
if has_shared_helpers:
    suites.append(lua.globals().GetSharedHelperTests())
    suites.append(lua.globals().GetInventoryCompanionHelperTests())
for suite in suites:
    for index in range(1, len(suite) + 1):
        test = suite[index]
        total += 1
        try:
            test["run"]()
        except Exception as error:
            print(f"FAIL {test['name']}: {error}")
        else:
            passed += 1
            print(f"PASS {test['name']}")
print(f"{passed}/{total} isolated Lua 5.1 tests passed.")
if passed != total:
    raise SystemExit(1)
