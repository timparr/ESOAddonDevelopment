"""Run private test-addon checks with isolated Lua 5.1 and ESO stubs."""

import argparse
from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET

from lupa.lua51 import LuaRuntime


tests_root = Path(__file__).resolve().parent
mas_root = tests_root.parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("--addon-root", type=Path, help="Addon checkout; defaults to the MAS profile.")
args = parser.parse_args()


def profile_checkout(name):
    profile_script = mas_root / "Release Tools" / "AddonProfile.ps1"
    command = (
        "$ErrorActionPreference = 'Stop'; "
        f". '{profile_script}'; "
        f"$p = Get-AddonProfile -Name {name}; "
        "[Console]::Write($p.CheckoutPath)"
    )
    try:
        return Path(subprocess.check_output(
            ["pwsh", "-NoProfile", "-Command", command], cwd=mas_root, text=True
        ).strip())
    except (OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Could not resolve {name} from its MAS profile: {error}") from error


if args.addon_root is None:
    root = profile_checkout("TimsPrivateTestSuite")
else:
    root = args.addon_root.expanduser()
root = root.resolve()
manifest = root / "TimsPrivateTestSuite.txt"
if not manifest.is_file():
    raise SystemExit(f"Addon manifest not found: {manifest}")

lines = manifest.read_text(encoding="utf-8-sig").splitlines()
if "## OptionalDependsOn: LibTimsUtilities" not in lines:
    raise SystemExit("Manifest must declare the library as optional.")
if any(line.startswith("## DependsOn:") for line in lines):
    raise SystemExit("The private harness must not require the library to load.")
entries = [
    line.strip() for line in lines
    if line.strip() and not line.lstrip().startswith(("#", "--", ";"))
]
if entries != ["main.lua", "Window.xml", "LibraryTests.lua"]:
    raise SystemExit(f"Unexpected manifest order: {entries}")
for entry in entries:
    if not (root / entry).is_file():
        raise SystemExit(f"Manifest entry is missing: {entry}")

window_xml = ET.parse(root / "Window.xml")
window = window_xml.find(".//TopLevelControl[@name='TimsPrivateTestSuiteWindow']")
if window is None or any(window.get(name) != "true" for name in (
    "hidden", "movable", "mouseEnabled", "clampedToScreen"
)):
    raise SystemExit("The private window is missing or its startup attributes are invalid.")
names = {node.get("name") for node in window.iter()}
for child in ("Title", "Close", "Picker", "Result"):
    if f"$(parent){child}" not in names:
        raise SystemExit(f"The private window is missing its {child} control.")

harness_source = (tests_root / "HarnessTests.lua").read_text(encoding="utf-8-sig")
runtime_sources = [
    (entry, (root / entry).read_text(encoding="utf-8-sig"))
    for entry in entries if entry.endswith(".lua")
]
discovery = LuaRuntime(unpack_returned_tuples=True)
discovery.execute(harness_source)
count = len(discovery.globals().GetHarnessTests())
passed = 0
for index in range(1, count + 1):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(harness_source)
    test = lua.globals().GetHarnessTests()[index]
    try:
        if test["setup"] is not None:
            test["setup"]()
        for entry, source in runtime_sources:
            lua.execute(source, name=entry)
        test["run"]()
    except Exception as error:
        print(f"FAIL {test['name']}: {error}")
    else:
        passed += 1
        print(f"PASS {test['name']}")

count += 1
try:
    library_root = profile_checkout("LibTimsUtilities")
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(harness_source)
    for variable, entry in (
        ("IconPickerCatalogSource", "IconPickerCatalog.lua"),
        ("IconTextureBoundsSource", "IconTextureBounds.lua"),
        ("IconPickerSource", "IconPicker.lua"),
    ):
        lua.globals()[variable] = (library_root / entry).read_text(encoding="utf-8-sig")
    library_stubs = mas_root / "AddOns" / "LibTimsUtilities" / "Tests" / "IconPickerTests.lua"
    lua.execute(library_stubs.read_text(encoding="utf-8-sig"))
    for entry, source in runtime_sources:
        lua.execute(source, name=entry)
    lua.execute("""
        FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
        FireEvent(EVENT_PLAYER_ACTIVATED)
        TimsPrivateTestSuite.OpenPickerTest()
        assert(LibTimsUtilities.IconPicker.IsOpen())
        LibTimsUtilities.IconPicker.Confirm()
        assert(TimsPrivateTestSuite.lastPickerResult:find("item_generic_coinbag.dds", 1, true))
        TimsPrivateTestSuite.OpenPickerTest()
        LibTimsUtilities.IconPicker.Cancel()
        assert(TimsPrivateTestSuite.lastPickerResult == "Picker cancelled.")
    """)
except (Exception, SystemExit) as error:
    print(f"FAIL integration with real library picker under ESO stubs: {error}")
else:
    passed += 1
    print("PASS integration with real library picker under ESO stubs")

print(f"{passed}/{count} isolated Lua 5.1 tests passed.")
if passed != count:
    raise SystemExit(1)
