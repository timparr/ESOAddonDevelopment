"""Run AutoNomNom's offline tests with Lua 5.1: python -m pip install lupa."""

from pathlib import Path
import argparse
import re
import xml.etree.ElementTree as ET

from lupa.lua51 import LuaRuntime


tests_root = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument("--addon-root", type=Path, required=True, help="AutoNomNom checkout to test.")
parser.add_argument("--game-code", type=Path, default=Path("C:/git/EsoUi/esoui/esoui"), help="The game's own Lua code.")
args = parser.parse_args()
addon_root = args.addon_root.resolve()

manifest = (addon_root / "AutoNomNom.txt").read_bytes()
if manifest.count(b"\n") != manifest.count(b"\r\n") or b"Scrolls\xae" not in manifest:
    raise SystemExit("The manifest's encoding or line ends have changed.")
manifest_lines = manifest.decode("latin-1").splitlines()
depends_on = "## DependsOn: LibFoodDrinkBuff>=19 LibAddonMenu-2.0>=43 LibCustomMenu>=730"
if depends_on not in manifest_lines:
    raise SystemExit(f"The manifest is missing {depends_on!r}")
versions = [line.removeprefix("## Version: ") for line in manifest_lines if line.startswith("## Version:")]
if len(versions) != 1 or not re.fullmatch(r"\d+\.\d\d?\.\d\d?", versions[0]):
    raise SystemExit(f"The manifest needs one version of the form a.b.c: {versions}")
major, minor, patch = map(int, versions[0].split("."))
addon_version = f"## AddOnVersion: {major * 10000 + minor * 100 + patch}"
if [line for line in manifest_lines if line.startswith("## AddOnVersion:")] != [addon_version]:
    raise SystemExit(f"The manifest needs {addon_version!r} for version {versions[0]}")
for path in addon_root.glob("*.lua"):
    for version in re.findall(r'^\s*Version\s*=\s*"([^"]*)"', path.read_text(encoding="utf-8-sig"), re.M):
        if version != versions[0]:
            raise SystemExit(f"{path.name} has version {version}, and the manifest {versions[0]}")
for line in manifest_lines:
    if line and not line.startswith(("##", ";")) and not (addon_root / line).is_file():
        raise SystemExit(f"The manifest names a file that isn't there: {line}")
if (addon_root / "mainlua - old.txt").exists():
    raise SystemExit("The old copy of the main file is back.")

runtime = LuaRuntime(unpack_returned_tuples=True)
lua = runtime.globals()
sources = {
    "MainSource": addon_root / "AutoNomNom.lua",
    "UnitTestsSource": addon_root / "AutoNomNom_UnitTests.lua",
    "UtilsSource": addon_root / "Utils.lua",
    "SavedVarsSource": args.game_code / "libraries/utility/zo_savedvars.lua",
    "NameChangeSource": args.game_code / "ingame/namechange/namechange.lua",
}
for name, path in sources.items():
    lua[name] = path.read_text(encoding="utf-8-sig")
table_utils = (args.game_code / "libraries/utility/zo_tableutils.lua").read_text(encoding="utf-8-sig")
lua.TableUtilsSource = "\n".join(
    re.search(rf"^function {name}\(.*?^end", table_utils, re.S | re.M).group(0)
    for name in ("ZO_ClearTable", "ZO_DeepTableCopy")
)

runtime.execute((tests_root / "AutoNomNomTests.lua").read_text(encoding="utf-8"))
for down in ET.parse(addon_root / "bindings.xml").findall(".//Down"):
    if not runtime.eval(f"type({down.text.replace('()', '')}) == 'function'"):
        raise SystemExit(f"A keybinding calls something that isn't there: {down.text}")
print("Manifest, files and keybindings are right.")
