r"""Run isolated addon tests with Lua 5.1: python -m pip install lupa; python .\AddOns\InventoryCompanion\Tests\Run-RuleTests.py."""

from pathlib import Path
import argparse
import re
import struct
import subprocess
import xml.etree.ElementTree as ET
from time import perf_counter

from lupa.lua51 import LuaRuntime

from addon_source import CURRENCY_PARTS, GAME_CALLBACKS, AddonSource
from game_stand_ins import GAME, STUBS
from library_source import LibrarySource, addon_folder


tests_root = Path(__file__).resolve().parent
mas_root = tests_root.parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("--addon-root", type=Path, help="InventoryCompanion checkout (defaults to the MAS addon profile).")
parser.add_argument("--library-root", type=Path, help="LibTimsUtilities checkout (defaults to the MAS addon profile).")
parser.add_argument("--item-editor-only", action="store_true", help="Run only item-editor regression tests.")
parser.add_argument("--test-filter", help="Run tests whose names match this regular expression.")
args = parser.parse_args()
root = addon_folder("InventoryCompanion", args.addon_root)
addon = AddonSource(root)
first_database_file = addon.database_files[0]
library = LibrarySource(addon_folder("LibTimsUtilities", args.library_root))


def new_runtime() -> LuaRuntime:
    """A Lua runtime with the shared library loaded, as the game loads it before the addon."""
    runtime = LuaRuntime(unpack_returned_tuples=True)
    library.load(runtime)
    runtime.execute(addon.changes_text())
    return runtime


def source_path(relative: str) -> Path:
    if relative.startswith("@Tests\\"):
        return tests_root / relative.removeprefix("@Tests\\")
    return root / relative


def runtime_source(relative: str) -> str:
    """An addon file, with the test runner in InFile that needs the file's own locals added to its end."""
    path = source_path(relative)
    source = path.read_text(encoding="utf-8-sig")
    in_file = tests_root / "InFile" / path.name
    if path.name == "EditPanelGroupsTab.lua" and "Tracking/EditPanelGroupsTabPatterns.lua" not in addon.files:
        in_file = tests_root / "InFile" / "EditPanelGroupsTabPatterns.lua"  # Before that file was divided.
    if not relative.startswith("@Tests\\") and in_file.is_file():
        source += "\n" + in_file.read_text(encoding="utf-8-sig")
    return source


transfer_xml = ET.parse(root / "Banking" / "ItemTransfersPanel.xml")
transfer_card = transfer_xml.find(".//Control[@name='InventoryCompanion_ItemTransferCard']/Controls")
for direction, dependencies in (
    ("Deposit", (("Icon", "Text"), ("Arrow", "Icon"), ("TargetIcon", "Arrow"))),
    ("Withdraw", (("Arrow", "TargetIcon"), ("Icon", "Arrow"), ("Text", "Icon"))),
):
    route = transfer_card.find(f"Control[@name='$(parent){direction}']/Controls")
    route_names = [control.get("name") for control in route]
    for child, target in dependencies:
        anchor = route.find(f"*[@name='$(parent){child}']/Anchor")
        assert anchor.get("relativeTo") == "$(parent)" + target
        assert route_names.index("$(parent)" + target) < route_names.index("$(parent)" + child), \
            f"{direction} route anchors must not refer to later siblings: {child} needs {target} first"
    assert route.find("Label[@name='$(parent)Arrow']").get("text") == ("->" if direction == "Deposit" else "<-"), \
        f"{direction} arrow must point from source to destination"
    assert route.find("Label[@name='$(parent)Text']").get("horizontalAlignment") == (
        "RIGHT" if direction == "Deposit" else "LEFT"
    ), f"{direction} quantity must stay beside its source icon"
transfer_panel = transfer_xml.find(".//TopLevelControl[@name='InventoryCompanion_ItemTransfersPanel']/Controls")
header_anchors = []
for name in ("Instruction", "Status"):
    label = transfer_panel.find(f"Label[@name='$(parent){name}']")
    header_anchors.append(label.find("Anchor").attrib)
    assert label.find("Dimensions").attrib == {"x": "400", "y": "22"}
    assert label.get("color") == "FFFFFF", "Header text stays bright; only inline help icons are grey"
assert header_anchors[0] == header_anchors[1] == {
    "point": "TOPLEFT", "offsetX": "16", "offsetY": "44"
}, "Help and progress must occupy the same fixed slot"
transfer_viewport = transfer_panel.find("Control[@name='$(parent)Rows']")
assert transfer_viewport.find("Anchor").attrib == {
    "point": "TOPLEFT", "offsetX": "16", "offsetY": "88"
}, "Reserve a blank line below the interchangeable header"
assert transfer_viewport.find("Dimensions").attrib == {"x": "416", "y": "370"}
for name, offset in (("Result", "-34"), ("ResultDetails", "-12")):
    label = transfer_panel.find(f"Label[@name='$(parent){name}']")
    assert label.find("Anchor").attrib == {
        "point": "BOTTOMLEFT", "offsetX": "16", "offsetY": offset
    }, f"{name} must remain below the transfer list"
editor_xml = ET.parse(root / "Tracking" / "EditPanelItemsTab.xml")
editor_row = editor_xml.find(".//Control[@name='InventoryCompanion_TrackedItemRow_Template']/Controls")
item_label = editor_row.find("Label[@name='$(parent)ItemLabel']")
assert item_label.find("Dimensions").get("x") == "400", "Tracking names must fit beside the grouping column"
assert len(item_label.findall("Anchor")) == 1, "Item names must not depend on a forward sibling anchor"
assert editor_row.find("*[@name='$(parent)AutoCategory']") is None
assert editor_row.find("*[@name='$(parent)CategorySpace']") is None
editor_window = editor_xml.find(".//TopLevelControl[@name='InventoryCompanion_TrackedItemsWindow']/Controls")
assert editor_window.find("Label[@name='$(parent)Title']").get("text") == "Manage Tracking"
headers = editor_window.find("Control[@name='$(parent)ColumnHeaders']")
assert headers.find("Dimensions").get("x") == editor_xml.find(
    ".//Control[@name='InventoryCompanion_TrackedItemRow_Template']/Dimensions"
).get("x"), "Column headings and rows must share the same width"
header_anchor = headers.find("Anchor")
assert header_anchor.get("relativeTo") == "$(parent)FilterBar" and header_anchor.get("relativePoint") == "BOTTOMLEFT"
scroll_anchor = editor_window.find("Control[@name='$(parent)ScrollContainer']/Anchor[@point='TOPLEFT']")
assert scroll_anchor.get("relativeTo") == "$(parent)ColumnHeaders" and scroll_anchor.get("relativePoint") == "BOTTOMLEFT"
header_controls = headers.find("Controls")
removal_space = header_controls.find("Button[@name='$(parent)RemovalSpace']")
remove_button = editor_row.find("Button[@name='$(parent)BtnRemove']")
assert removal_space.get("inherits") == remove_button.get("inherits") == "ZO_CloseButton"
assert removal_space.get("hidden") == "true" and removal_space.get("mouseEnabled") == "false"
for attribute in ("point", "relativeTo", "relativePoint", "offsetX", "offsetY"):
    assert removal_space.find("Anchor").get(attribute, "0") == remove_button.find("Anchor").get(attribute, "0")
for column, target in (("Grouping", "Show"), ("Show", "Notify"), ("Notify", "BtnRemove")):
    button = editor_row.find(f"Button[@name='$(parent){column}']")
    heading = header_controls.find(f"Label[@name='$(parent){column}']")
    assert heading.get("text") == ("Show In" if column == "Show" else column)
    assert heading.get("horizontalAlignment") == "CENTER"
    assert heading.find("Dimensions").get("x") == button.find("Dimensions").get("x")
    assert button.find("Controls/Label[@name='$(parent)Title']") is None
    detail = button.find("Controls/Label[@name='$(parent)Detail']")
    assert detail.get("font") == item_label.get("font") == "ZoFontGame"
    assert detail.get("verticalAlignment") == "CENTER" and detail.get("wrapMode") == "ELLIPSE"
    assert detail.find("Dimensions").get("y") == button.find("Dimensions").get("y") == "30", \
        "Regular-size summaries need the full row height to avoid clipping"
    assert button.find("Anchor").get("relativeTo") == "$(parent)" + target
    assert heading.find("Anchor").get("relativeTo") == "$(parent)" + (
        "RemovalSpace" if target == "BtnRemove" else target
    )
    for attribute in ("point", "relativePoint", "offsetX"):
        assert heading.find("Anchor").get(attribute) == button.find("Anchor").get(attribute), \
            f"{column} heading must align with its row summaries"
options_popup = editor_xml.find(".//TopLevelControl[@name='InventoryCompanion_ItemRowOptions']/Controls")
for index in range(1, 5):
    option = options_popup.find(f"Button[@name='$(parent)Option{index}']")
    assert option is not None and option.get("inherits") == "ZO_DefaultTextButton", \
        f"Tracking options need single-choice button {index}"
currency_xml = ET.parse(root / "Tracking" / "EditPanelCurrenciesTab.xml")
currency_options = currency_xml.find(".//TopLevelControl[@name='InventoryCompanion_CurrencyRowOptions']/Controls")
for index in range(1, 5):
    option = currency_options.find(f"Button[@name='$(parent)Option{index}']")
    assert option is not None and option.get("inherits") == "ZO_DefaultTextButton", \
        f"Currency options need single-choice button {index}"
currency_row = currency_xml.find(".//Control[@name='InventoryCompanion_CurrencyEditorRow_Template']/Controls")
currency_window = currency_xml.find(".//TopLevelControl[@name='InventoryCompanion_CurrenciesWindow']/Controls")
currency_headers = currency_window.find("Control[@name='$(parent)Headers']/Controls")
assert currency_headers.find("Label[@name='$(parent)Resource']") is None
currency_instructions = currency_window.find("Label[@name='$(parent)Instructions']")
assert "Shift-click" in currency_instructions.get("text")
assert currency_instructions.find("Anchor").get("relativeTo") == "$(parent)MovementBar"
assert currency_window.find("Control[@name='$(parent)List']/Anchor[@point='BOTTOMRIGHT']").get("relativeTo") == "$(parent)AddGroup"
assert currency_window.find("Control[@name='$(parent)AddGroup']/Anchor").get("relativeTo") == "$(parent)Instructions"
for column in ("Show", "Notify"):
    button = currency_row.find(f"Button[@name='$(parent){column}']")
    detail = button.find("Controls/Label[@name='$(parent)Detail']")
    heading = currency_headers.find(f"Label[@name='$(parent){column}']")
    assert button.get("inherits") is None, f"Currency {column} must not use raised default-button styling"
    assert button.get("mouseEnabled") == "true", f"Currency {column} values must remain clickable"
    assert heading.get("text") == column and heading.get("horizontalAlignment") == "CENTER"
    assert heading.get("verticalAlignment") == "CENTER"
    assert heading.find("Dimensions").get("x") == button.find("Dimensions").get("x")
    assert detail.get("font") == "ZoFontGame" and detail.get("verticalAlignment") == "CENTER"
    assert detail.get("wrapMode") == "ELLIPSE" and detail.find("Dimensions").get("y") == "30"
    for attribute in ("point", "offsetX"):
        assert heading.find("Anchor").get(attribute) == button.find("Anchor").get(attribute), \
            f"Currency {column} heading must align with its text-style row values"
autocategory_xml = ET.parse(root / "Tracking" / "EditPanelAutoCategoryTab.xml")
autocategory_row = autocategory_xml.find(".//Control[@name='InventoryCompanion_AutoCategoryRow_Template']/Controls")
for child in ("BG", "Orders", "Name", "MoveUp", "MoveDown", "Participation"):
    assert autocategory_row.find(f"*[@name='$(parent){child}']") is not None, f"AutoCategory row needs {child}"
for name in ("MoveUp", "MoveDown"):
    currency_button = currency_row.find(f"Button[@name='$(parent){name}']")
    autocategory_button = autocategory_row.find(f"Button[@name='$(parent){name}']")
    assert currency_button.get("inherits") == autocategory_button.get("inherits") == "InventoryCompanion_EditorActionButton"
    assert currency_button.get("text") == autocategory_button.get("text")
    assert currency_button.find("Dimensions").attrib == autocategory_button.find("Dimensions").attrib
assert autocategory_row.find("*[@name='$(parent)Selection']") is None, "Selection checkboxes are obsolete"
name_label = autocategory_row.find("Label[@name='$(parent)Name']")
orders_label = autocategory_row.find("Label[@name='$(parent)Orders']")
name_anchor = name_label.find("Anchor")
orders_anchor = orders_label.find("Anchor")
assert name_anchor.get("relativeTo") == "$(parent)" and name_anchor.get("relativePoint") == "LEFT"
assert orders_anchor.get("relativeTo") == "$(parent)Participation"
assert orders_anchor.get("point") == "RIGHT" and orders_anchor.get("relativePoint") == "LEFT"
assert name_label.get("verticalAlignment") == "CENTER" and orders_label.get("verticalAlignment") == "CENTER"
autocategory_window = autocategory_xml.find(".//TopLevelControl[@name='InventoryCompanion_AutoCategoryWindow']/Controls")
participation_button = autocategory_row.find("Button[@name='$(parent)Participation']")
assert participation_button.get("inherits") is None and participation_button.find("Textures") is None, \
    "Hide/Show actions must be plain buttons without default texture bars"
order_title = autocategory_window.find("Label[@name='$(parent)OrderTitle']")
order_info = autocategory_window.find("Label[@name='$(parent)Info']")
order_instructions = autocategory_window.find("Label[@name='$(parent)Instructions']")
assert order_title.get("font") == "ZoFontWinH3" and order_info.get("font") == "ZoFontGame"
assert order_info.get("wrapMode") is None and order_info.get("color") is None, \
    "The main paragraph must use the same default wrapping and colour as LAM descriptions"
assert order_instructions.get("font") == "ZoFontGame" and order_instructions.get("color") is None, \
    "Selection guidance must use the larger regular font and normal text colour"
assert order_info.find("Dimensions").get("y") is None, "Explanation height must not clip its last wrapped line"
assert order_instructions.find("Dimensions").get("y") is None
movement_anchor = autocategory_window.find("Control[@name='$(parent)MovementBar']/Anchor")
assert movement_anchor.get("point") == "BOTTOMLEFT" and movement_anchor.get("relativeTo") == "$(parent)"
assert movement_anchor.get("relativePoint") == "BOTTOMLEFT" and movement_anchor.get("offsetY") == "-20"
guidance_anchor = order_instructions.find("Anchor")
assert guidance_anchor.get("point") == "BOTTOMLEFT" and guidance_anchor.get("relativeTo") == "$(parent)MovementBar"
assert guidance_anchor.get("relativePoint") == "TOPLEFT" and guidance_anchor.get("offsetY") == "-8", \
    "Selection guidance must sit directly above the bottom movement buttons"
list_top = autocategory_window.find("Control[@name='$(parent)List']/Anchor[@point='TOPLEFT']")
list_bottom = autocategory_window.find("Control[@name='$(parent)List']/Anchor[@point='BOTTOMRIGHT']")
assert list_top.get("relativeTo") == "$(parent)Info" and list_top.get("relativePoint") == "BOTTOMLEFT"
assert list_bottom.get("relativeTo") == "$(parent)Instructions" and list_bottom.get("relativePoint") == "TOPRIGHT"
assert list_bottom.get("offsetY") == "-8", "The list must leave room for the full guidance text"
control_names = [control.get("name") for control in autocategory_window]
assert control_names.index("$(parent)MovementBar") < control_names.index("$(parent)Instructions") \
    < control_names.index("$(parent)List"), "Footer anchors must not refer to later siblings"
for path in (
    "TopActionBar/Controls/*[@name='$(parent)ContextMode']",
    "OptionsBar/Controls/*[@name='$(parent)CopyFromLabel']",
    "OptionsBar/Controls/*[@name='$(parent)CopyContext']",
    "OptionsBar/Controls/*[@name='$(parent)BtnCopy']",
    "OptionsBar/Controls/*[@name='$(parent)BtnDisplayOrder']",
    "OptionsBar/Controls/*[@name='$(parent)BtnPriorityOrder']",
    "Info", "Instructions", "List", "MovementBar",
    "Recovery/Controls/*[@name='$(parent)Warning']",
    "Recovery/Controls/*[@name='$(parent)BtnRetry']",
    "Recovery/Controls/*[@name='$(parent)BtnRepair']",
    "Recovery/Controls/*[@name='$(parent)BtnReset']",
    "Recovery/Controls/*[@name='$(parent)BtnEnableSetup']",
    "Recovery/Controls/*[@name='$(parent)BtnDetails']",
    "Recovery/Controls/*[@name='$(parent)Help']",
):
    parent, _, rest = path.partition("/")
    node = autocategory_window.find(f"*[@name='$(parent){parent}']")
    assert node is not None and (not rest or node.find(rest) is not None), f"AutoCategory window needs {path}"
assert autocategory_window.find("*[@name='$(parent)TopActionBar']/Controls/*[@name='$(parent)FindBox']") is None, \
    "The AutoCategory order filter is obsolete: filtering an ordering list hides what rows move against"
assert autocategory_row.find("*[@name='$(parent)Visibility']") is None, "Heading visibility controls are obsolete"
assert autocategory_window.find("*[@name='$(parent)HeadingDetails']") is None, "Movement toolbar replaces heading details"
recovery = autocategory_window.find("*[@name='$(parent)Recovery']/Controls")
problems = recovery.find("*[@name='$(parent)Problems']")
assert problems.find("Dimensions") is None and len(problems.findall("Anchor")) == 2, \
    "Recovery problems must fill remaining panel height rather than use a short fixed viewport"
problem_rows = problems.find(".//Label[@name='$(parent)ProblemRows']")
assert problem_rows.get("font") == "$(MEDIUM_FONT)|20|soft-shadow-thin", \
    "Problem rows need larger regular-weight text"
movement_bar = autocategory_window.find("*[@name='$(parent)MovementBar']/Controls")
for child in ("BtnSelectBlock", "BtnClear", "BtnUp1", "BtnDown1", "BtnUp5", "BtnDown5", "BtnTop", "BtnBottom"):
    assert movement_bar.find(f"Button[@name='$(parent){child}']") is not None, f"Movement toolbar needs {child}"
assert movement_bar.find("Button[@name='$(parent)BtnUp10']") is None, "Ten-step movement buttons are obsolete"
for xml_name, window_name in (
    ("EditPanelItemsTab.xml", "InventoryCompanion_TrackedItemsWindow"),
    ("EditPanelGroupsTab.xml", "InventoryCompanion_GroupsWindow"),
    ("EditPanelAutoCategoryTab.xml", "InventoryCompanion_AutoCategoryWindow"),
    ("EditPanelCurrenciesTab.xml", "InventoryCompanion_CurrenciesWindow"),
):
    document = ET.parse(root / "Tracking" / xml_name)
    window = document.find(f".//TopLevelControl[@name='{window_name}']/Controls")
    assert not document.findall(".//Button[@inherits='ZO_DefaultButton']"), f"{xml_name} has an unstyled action button"
    assert window.find("Button[@name='$(parent)BtnEditItems']").get("text") == "Tracking"
    previous_right = 0
    for name in ("BtnOtherSettings", "BtnEditItems", "BtnCurrencies", "BtnEditGroups", "BtnAutoCategory"):
        button = window.find(f"Button[@name='$(parent){name}']")
        assert button.get("inherits") == "InventoryCompanion_EditorActionButton"
        left = int(button.find("Anchor").get("offsetX"))
        assert left >= previous_right + 5, f"{window_name} navigation must not overlap"
        previous_right = left + int(button.find("Dimensions").get("x"))
    assert previous_right <= 810, f"{window_name} navigation must leave room for Close"
    assert window.find("Button[@name='$(parent)BtnAutoCategory']") is not None, f"{window_name} needs the AutoCategory tab button"
    undo = window.find("Button[@name='$(parent)BtnUndo']")
    assert undo is not None and undo.get("text") == "Undo changes", f"{window_name} needs the exact Undo changes action"
manifest = (root / "InventoryCompanion.txt").read_text(encoding="utf-8-sig")
autocategory_tab_lua = (root / "Tracking" / "EditPanelAutoCategoryTab.lua").read_text(encoding="utf-8-sig")
autocategory_tab_xml = (root / "Tracking" / "EditPanelAutoCategoryTab.xml").read_text(encoding="utf-8-sig")
template_children = {"ScrollChild", "ScrollChildProblemRows"}  # Scroll-container descendants.
lookups = re.findall(r'Window\("(\w+)"', autocategory_tab_lua) + re.findall(r'GetControl\((?:[^"()]|\([^()]*\))*?,\s*"(\w+)"', autocategory_tab_lua)
for name in set(lookups) - template_children:
    assert f'name="$(parent){name}"' in autocategory_tab_xml, f"AutoCategory tab Lua looks up missing XML child {name}"
for relative in ("Tracking/EditPanelAutoCategoryTab.xml", "Tracking/EditPanelAutoCategoryTab.lua"):
    assert relative in manifest, f"Manifest must load {relative}"
lua = new_runtime()
lua.globals().LibraryPickerSource = "\n".join(f"do\n{text}\nend" for text in library.picker_files.values())
lua.execute('InventoryCompanion = { SettingsVersion = 17, SettingsName = "InventoryCompanion_RuleTests" }')
lua.execute("AddChanges(InventoryCompanion)")
lua.execute('function GetDisplayName() return "account" end')
lua.globals().GetGameTimeMilliseconds = lambda: int(perf_counter() * 1000)
compile_lua = lua.eval("function(source, name) assert(loadstring(source, name)) end")
for folder in ("Core", "Banking", "Tracking"):
    for path in sorted((root / folder).glob("*.lua")):
        source = path.read_text(encoding="utf-8-sig")
        assert not re.search(r"\b(?:IsDevelopment|isDevelopment)\b", source), \
            f"Runtime mode branching is not permitted: {path.relative_to(root)}"
        compile_lua(source, str(path.relative_to(root)))
        # The stand-ins for messages ignore the registration, so a call without the right one shows only here.
        for call in re.finditer(r"LibTimsUtilities\.Messages\.(?:User\w+|DebugMessage)\b(.{0,60})", source, re.S):
            assert re.match(r"\(\s*this\.LibraryRegistration\s*,", call[1]), \
                f"Message without the addon's registration: {path.name}: {call[0].splitlines()[0]}"
        replaced = re.search(r"^\s*(?:_G(?:\.\w+|\[[^\]]+\])\s*=[^=]|(?:Get|Is|Does|Has|Can|zo_|ZO_|EVENT_MANAGER|FCOIS|d\b)\w*\s*(?:,|=[^=]))", source, re.M)
        assert not replaced, f"Released code must not replace game functions: {path.name}: {replaced[0].strip()}"
for path in sorted((tests_root / "InGame").glob("*.lua")):
    compile_lua(path.read_text(encoding="utf-8-sig"), path.name)

lua.execute((root / "Core\\Constants.lua").read_text(encoding="utf-8-sig"), name="Core\\Constants.lua")
lua.execute((root / "Core\\TamrielTradeCentre.lua").read_text(encoding="utf-8-sig"), name="Core\\TamrielTradeCentre.lua")
lua.execute("""
InventoryCompanion.FCOItemSaver = {
    GetGroups = function() return {} end,
    GetActiveMarkerIds = function() return {}, {} end,
    ReadSlotMarkerKey = function() return "" end,
    IsReady = function() return false end,
}
InventoryCompanion.StartTrackerMarkerPolling = function() end
InventoryCompanion.DiagnosticLog = {
    Sample = function() end, Event = function() end,
    IsEnabled = function() return false end, GetEnableRevision = function() return 0 end,
}
""")
for relative in addon.with_successors((
    "Tracking\\ItemFilters.lua",
    "Tracking\\ItemDatabase.lua",
    "Tracking\\TrackingSnapshot.lua",
    "Tracking\\AutoCategoryIntegration.lua",
    "@Tests\\InGame\\RuleTests.lua",
    "@Tests\\GroupEditorTests.lua",
    "Tracking\\EditPanelTabManager.lua",
    "Tracking\\EditPanelGroupsTab.lua",
)):
    test_path = source_path(relative)
    lua.execute(test_path.read_text(encoding="utf-8-sig"), name=relative)
lua.execute("InventoryCompanion.StartTrackerMarkerPolling = function() end")

persistence_lua = new_runtime()
persistence_lua.execute("""
function GetDisplayName() return "account" end
SLASH_COMMANDS = {}
EVENT_MANAGER = { RegisterForEvent = function() end }
function d() end
function ZO_ClearTable(values) for key in pairs(values) do values[key] = nil end end
""")
for relative in addon.with_successors(("Core\\Init.lua", "Tracking\\ItemFilters.lua", "Tracking\\ItemDatabase.lua",
    "@Tests\\RulePersistenceTests.lua")):
    if relative == first_database_file:
        persistence_lua.execute((root / "Core\\Constants.lua").read_text(encoding="utf-8-sig"), name="Core\\Constants.lua")
        persistence_lua.execute((root / "Core\\TamrielTradeCentre.lua").read_text(encoding="utf-8-sig"), name="Core\\TamrielTradeCentre.lua")
        persistence_lua.execute("""
        InventoryCompanion.FCOItemSaver = {
            GetGroups = function() return {} end,
            RegisterBuiltInGroups = function() end,
        }
        InventoryCompanion.StartTrackerMarkerPolling = function() end
        InventoryCompanion.DiagnosticLog = {
            Initialize = function() end,
            Start = function() assert(type(InventoryCompanion.accountWide.diagnosticLoggingEnabled) == "boolean") end,
            Sample = function() end, Event = function() end,
            IsEnabled = function() return false end, GetEnableRevision = function() return 0 end,
        }
        """)
    test_path = source_path(relative)
    persistence_lua.execute(test_path.read_text(encoding="utf-8-sig"), name=relative)
    if relative == "Core\\Init.lua":
        persistence_lua.execute("AddChanges(InventoryCompanion)")
persistence_lua.execute(addon.autocategory_text(), name="Tracking\\AutoCategory*.lua")
persistence_lua.globals().RuleDatabaseSource = addon.database_text()
persistence_lua.globals().RuleConstantsSource = (root / "Core\\Constants.lua").read_text(encoding="utf-8-sig")
saved_variables_lua = new_runtime()
saved_variables_lua.globals().SavedVariablesInitSource = (root / "Core\\Init.lua").read_text(encoding="utf-8-sig")
release_identity_command = (
    "$ErrorActionPreference = 'Stop'; "
    f". '{mas_root / 'Release Tools' / 'AddonProfile.ps1'}'; "
    "$p = Get-AddonProfile -Name InventoryCompanion; "
    "[Console]::Write($p.RuntimeIdentity.Name + [Environment]::NewLine + $p.RuntimeIdentity.SettingsName)"
)
release_name, release_settings_name = subprocess.check_output(
    ['pwsh', '-NoProfile', '-Command', release_identity_command], cwd=root, text=True
).splitlines()
# The offline test runtime applies the profile release identity without modifying the checkout.
packaged_release_init = (root / 'Core\\Init.lua').read_text(encoding='utf-8-sig')
for key, value in (('Name', release_name), ('SettingsName', release_settings_name)):
    assignment = re.compile(rf'(?m)^    {key} = "[^"]+",\r?$')
    if len(assignment.findall(packaged_release_init)) != 1:
        raise SystemExit(f'Expected exactly one {key} assignment in offline runtime fixture.')
    packaged_release_init = assignment.sub(lambda _: f'    {key} = "{value}",', packaged_release_init, count=1)
saved_variables_lua.globals().PackagedReleaseInitSource = packaged_release_init
saved_variables_lua.globals().SavedVariablesConstantsSource = (root / "Core\\Constants.lua").read_text(encoding="utf-8-sig")
saved_variables_lua.globals().SavedVariablesTTCSource = (root / "Core\\TamrielTradeCentre.lua").read_text(encoding="utf-8-sig")
saved_variables_lua.globals().SavedVariablesItemFiltersSource = (root / "Tracking\\ItemFilters.lua").read_text(encoding="utf-8-sig")
saved_variables_lua.globals().SavedVariablesDatabaseSource = addon.database_text()
saved_variables_lua.globals().SavedVariablesIntegrationSource = addon.autocategory_text()
saved_variables_lua.globals().SavedVariablesFCOSource = (
    root / "Core\\FCOItemSaver.lua"
).read_text(encoding="utf-8-sig")
# The released 1.11.3, which reads settings that are newer than it is.
release_1113 = AddonSource(root, "5dd1b69")
saved_variables_lua.globals().Release1113Sources = saved_variables_lua.table_from({
    "SavedVariablesInitSource": release_1113.read("Core/Init.lua"),
    "SavedVariablesConstantsSource": release_1113.read("Core/Constants.lua"),
    "SavedVariablesTTCSource": release_1113.read("Core/TamrielTradeCentre.lua"),
    "SavedVariablesItemFiltersSource": release_1113.read("Tracking/ItemFilters.lua"),
    "SavedVariablesDatabaseSource": release_1113.database_text(),
    "SavedVariablesIntegrationSource": release_1113.autocategory_text(),
})
# Unmodified same-schema DEV reader from immediately before TTC implementation.
for field, relative in (
    ("Schema17DevInitSource", "Core/Init.lua"),
    ("Schema17DevConstantsSource", "Core/Constants.lua"),
    ("Schema17DevFiltersSource", "Tracking/ItemFilters.lua"),
    ("Schema17DevDatabaseSource", "Tracking/ItemDatabase.lua"),
    ("Schema17DevIntegrationSource", "Tracking/AutoCategoryIntegration.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"db439fa7:{relative}"], cwd=root
    ).decode("utf-8-sig")
# Unmodified schema-16 DEV reader from the committed group-filter implementation.
for field, relative in (
    ("Schema16DevInitSource", "Core/Init.lua"),
    ("Schema16DevConstantsSource", "Core/Constants.lua"),
    ("Schema16DevFiltersSource", "Tracking/ItemFilters.lua"),
    ("Schema16DevDatabaseSource", "Tracking/ItemDatabase.lua"),
    ("Schema16DevIntegrationSource", "Tracking/AutoCategoryIntegration.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"72506328:{relative}"], cwd=root
    ).decode("utf-8-sig")
# Unmodified schema-16 release reader for downgrade protection.
for field, relative in (
    ("Schema16ReleaseInitSource", "Core/Init.lua"),
    ("Schema16ReleaseConstantsSource", "Core/Constants.lua"),
    ("Schema16ReleaseFiltersSource", "Tracking/ItemFilters.lua"),
    ("Schema16ReleaseDatabaseSource", "Tracking/ItemDatabase.lua"),
    ("Schema16ReleaseIntegrationSource", "Tracking/AutoCategoryIntegration.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"v1.10.0:{relative}"], cwd=root
    ).decode("utf-8-sig")
for field, relative in (
    ("TransferReleaseInitSource", "Core/Init.lua"),
    ("TransferReleaseConstantsSource", "Core/Constants.lua"),
    ("TransferReleaseDatabaseSource", "Tracking/ItemDatabase.lua"),
    ("TransferReleaseIntegrationSource", "Tracking/AutoCategoryIntegration.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"v1.9.0:{relative}"], cwd=root
    ).decode("utf-8-sig")
# Unmodified schema-15 DEV reader from before the marker editor.
for field, relative in (
    ("Schema15DevInitSource", "Core/Init.lua"),
    ("Schema15DevConstantsSource", "Core/Constants.lua"),
    ("Schema15DevDatabaseSource", "Tracking/ItemDatabase.lua"),
    ("Schema15DevIntegrationSource", "Tracking/AutoCategoryIntegration.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"df78101732d2ae97b73a148615131e0357079edc:{relative}"], cwd=root
    ).decode("utf-8-sig")
# Unmodified schema-14 DEV reader from checkpoint 50cc70a5c4d26e4e0f13674fb9e4a5cc1f313739.
for field, relative in (
    ("Schema14DevInitSource", "Core\\Init.lua"),
    ("Schema14DevConstantsSource", "Core\\Constants.lua"),
    ("Schema14DevDatabaseSource", "Tracking\\ItemDatabase.lua"),
    ("Schema14DevIntegrationSource", "Tracking\\AutoCategoryIntegration.lua"),
):
    saved_variables_lua.globals()[field] = (
        tests_root / "Fixtures\\Schema14" / relative
    ).read_text(encoding="utf-8-sig")
for field, relative in (
    ("Schema11ReleaseInitSource", "Core/Init.lua"),
    ("Schema11ReleaseConstantsSource", "Core/Constants.lua"),
    ("Schema11ReleaseDatabaseSource", "Tracking/ItemDatabase.lua"),
    ("Schema11ReleaseIntegrationSource", "Tracking/AutoCategoryIntegration.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"v1.8.1:{relative}"], cwd=root
    ).decode("utf-8-sig")
# Pin the last schema-4 build so downgrade protection tests the incompatible ordering change.
legacy_saved_variables_commit = "9d2531ef621725351039ad7d3044b4a55d426b75"
for field, relative in (
    ("LegacySavedVariablesInitSource", "Core/Init.lua"),
    ("LegacySavedVariablesConstantsSource", "Core/Constants.lua"),
    ("LegacySavedVariablesDatabaseSource", "Tracking/ItemDatabase.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"{legacy_saved_variables_commit}:{relative}"], cwd=root
    ).decode("utf-8-sig")
saved_variables_lua.execute((tests_root / "SavedVariablesTests.lua").read_text(encoding="utf-8-sig"))
saved_variables_lua.execute(
    (tests_root / "ScenePlacementInvestigationTests.lua").read_text(encoding="utf-8-sig")
)
diagnostic_log_lua = new_runtime()
diagnostic_log_lua.globals().DiagnosticLogSource = runtime_source("Core\\DiagnosticLog.lua")
diagnostic_log_lua.globals().DiagnosticManifestSource = manifest
diagnostic_log_lua.globals().TestReportSource = (
    root / "Core\\Tests.lua"
).read_text(encoding="utf-8-sig")
diagnostic_log_lua.globals().HistoricalDiagnosticSchema2Source = subprocess.check_output(
    ["git", "--no-pager", "show", "46a00148:Core/DiagnosticLog.lua"], cwd=root
).decode("utf-8-sig")
diagnostic_log_lua.globals().HistoricalDiagnosticSchema3Source = subprocess.check_output(
    ["git", "--no-pager", "show", "df78101732d2ae97b73a148615131e0357079edc:Core/DiagnosticLog.lua"], cwd=root
).decode("utf-8-sig")
diagnostic_log_lua.globals().HistoricalDiagnosticSchema1Source = subprocess.check_output(
    ["git", "--no-pager", "show", "383644c^:Core/FCOItemSaverSpike.lua"], cwd=root
).decode("utf-8-sig")
for field, tag in (
    ("HistoricalReleaseSchema110Source", "v1.10.0"),
    ("HistoricalReleaseSchema19Source", "v1.9.0"),
):
    diagnostic_log_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"{tag}:Core/DiagnosticLog.lua"], cwd=root
    ).decode("utf-8-sig")
diagnostic_log_lua.execute(
    (tests_root / "DiagnosticLogTests.lua").read_text(encoding="utf-8-sig")
)
for field, relative in (
    ("Schema5InitSource", "Core/Init.lua"),
    ("Schema5DatabaseSource", "Tracking/ItemDatabase.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"3e1afd6faf202769229add36dc148ade5b6a6912:{relative}"], cwd=root
    ).decode("utf-8-sig")
schema6_saved_variables_commit = "485333a904864bb3f064ca43fb26a30f60dce8ac"
for field, relative in (
    ("Schema6InitSource", "Core/Init.lua"),
    ("Schema6ConstantsSource", "Core/Constants.lua"),
    ("Schema6DatabaseSource", "Tracking/ItemDatabase.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"{schema6_saved_variables_commit}:{relative}"], cwd=root
    ).decode("utf-8-sig")
for field, relative in (
    ("Schema7InitSource", "Core/Init.lua"),
    ("Schema7ConstantsSource", "Core/Constants.lua"),
    ("Schema7DatabaseSource", "Tracking/ItemDatabase.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"88f5807a6c5cf5b7a1e2866e29e8fc841138cabf:{relative}"], cwd=root
    ).decode("utf-8-sig")
for field, relative in (
    ("Schema8InitSource", "Core/Init.lua"),
    ("Schema8ConstantsSource", "Core/Constants.lua"),
    ("Schema8DatabaseSource", "Tracking/ItemDatabase.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"dd05da8489602874e1fdc12bb516f83b7364d877:{relative}"], cwd=root
    ).decode("utf-8-sig")
for field, relative in (
    ("Schema9InitSource", "Core/Init.lua"),
    ("Schema9ConstantsSource", "Core/Constants.lua"),
    ("Schema9DatabaseSource", "Tracking/ItemDatabase.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"b04cf78:{relative}"], cwd=root
    ).decode("utf-8-sig")
# Pin the released schema-10 reader independently of the mutable installed addon.
schema10_release_commit = "9a1bb7d3cdc76185f56ad2ee821ff2806960fee0"
for field, relative in (
    ("Schema10ReleaseInitSource", "Core/Init.lua"),
    ("Schema10ReleaseConstantsSource", "Core/Constants.lua"),
    ("Schema10ReleaseDatabaseSource", "Tracking/ItemDatabase.lua"),
    ("Schema10ReleaseIntegrationSource", "Tracking/AutoCategoryIntegration.lua"),
):
    saved_variables_lua.globals()[field] = subprocess.check_output(
        ["git", "--no-pager", "show", f"{schema10_release_commit}:{relative}"], cwd=root
    ).decode("utf-8-sig")
currency_discovery_lua = new_runtime()
currency_discovery_lua.globals().CurrencyDiscoveryHelperSource = (
    root / "Banking\\CurrencyHelper.lua"
).read_text(encoding="utf-8-sig")
currency_discovery_lua.execute(
    (tests_root / "CurrencyDiscoveryInvestigationTests.lua").read_text(encoding="utf-8-sig")
)
storage_transfer_lua = new_runtime()
storage_transfer_lua.globals().ContextMenusSource = (
    root / "Core\\ContextMenus.lua"
).read_text(encoding="utf-8-sig")
storage_transfer_lua.globals().BankTransfersSource = addon.transfer_text()
item_menu_lua = new_runtime()
item_menu_lua.globals().ContextMenusSource = (root / "Core\\ContextMenus.lua").read_text(encoding="utf-8-sig")
item_menu_lua.execute((tests_root / "ItemMenuOrderTests.lua").read_text(encoding="utf-8-sig"), name="Tests\\ItemMenuOrderTests.lua")
storage_transfer_lua.execute(
    (tests_root / "CraftBagAndFurnitureVaultWithdrawalTests.lua").read_text(encoding="utf-8-sig")
)
group_transfer_lua = new_runtime()
group_transfer_lua.globals().BankTransfersSource = addon.transfer_text()
group_transfer_lua.execute(
    (tests_root / "GroupTransferTests.lua").read_text(encoding="utf-8-sig")
)
transfer_panel_lua = new_runtime()
transfer_panel_lua.globals().ItemTransfersPanelSource = (
    root / "Banking\\ItemTransfersPanel.lua"
).read_text(encoding="utf-8-sig")
transfer_panel_lua.execute(
    (tests_root / "ItemTransferPanelTests.lua").read_text(encoding="utf-8-sig")
)
tracker_lua = new_runtime()
tracker_lua.execute("SLASH_COMMANDS = {}; EVENT_MANAGER = { RegisterForEvent = function() end }")
tracker_lua.execute("function IsBankOpen() return false end; function IsESOPlusSubscriber() return false end")
tracker_lua.execute("function zo_callLater(callback) callback() end; function zo_removeCallLater() end")
tracker_lua.globals().GetGameTimeMilliseconds = lambda: int(perf_counter() * 1000)
tracker_lua.globals().TrackerEventSource = (root / "Core\\Events.lua").read_text(encoding="utf-8-sig")
tracker_lua.globals().TrackerInGameTestSource = (tests_root / "InGame" / "SyntheticTests.lua").read_text(encoding="utf-8-sig")
tracker_lua.globals().TrackerPanelSource = (root / "Tracking\\ItemTrackerPanel.lua").read_text(encoding="utf-8-sig")
for relative in addon.with_successors((
    "Core\\Init.lua",
    "Core\\Constants.lua",
    "Core\\FCOItemSaver.lua",
    "Core\\TamrielTradeCentre.lua",
    "Core\\InventoryScanner.lua",
    "Tracking\\ItemFilters.lua",
    "Tracking\\ItemDatabase.lua",
    "Tracking\\TrackingSnapshot.lua",
    "Tracking\\AutoCategoryIntegration.lua",
    "@Tests\\TrackerPanelTests.lua",
    "Tracking\\ItemTrackerPanel.lua",
    "Core\\Settings.lua",
    "Tracking\\EditPanelTabManager.lua",
)):
    if relative == first_database_file:
        tracker_lua.execute("""
        InventoryCompanion.DiagnosticLog = {
            Sample = function() end, Event = function() end,
            IsEnabled = function() return false end, GetEnableRevision = function() return 0 end,
        }
        """)
    tracker_lua.execute(runtime_source(relative), name=relative)
    if relative == "Core\\Init.lua":
        tracker_lua.execute("AddChanges(InventoryCompanion)")
item_editor_lua = new_runtime()
item_editor_lua.execute('InventoryCompanion = { SettingsVersion = 17, Name = "InventoryCompanion", SettingsName = "InventoryCompanion_ItemEditorTests", StartTrackerMarkerPolling = function() end, TrackingSnapshot = { UpdateConsumers = function() end }, InitializeCurrencyGridColumns = function() end }')
item_editor_lua.execute("AddChanges(InventoryCompanion)")
for relative in addon.with_successors((
    "Core\\Constants.lua",
    "Core\\FCOItemSaver.lua",
    "Core\\TamrielTradeCentre.lua",
    "Tracking\\ItemFilters.lua",
    "Tracking\\ItemDatabase.lua",
    "Tracking\\AutoCategoryIntegration.lua",
    "@Tests\\ItemEditorTests.lua",
    "Tracking\\EditPanelTabManager.lua",
    "Tracking\\EditPanelItemsTab.lua",
)):
    item_editor_lua.execute((source_path(relative)).read_text(encoding="utf-8-sig"), name=relative)
autocategory_lua = new_runtime()
autocategory_lua.execute(
    'InventoryCompanion = { SettingsVersion = 17, SettingsName = "InventoryCompanion_AutoCategoryTests", '
    'TrackingSnapshot = { UpdateConsumers = function() end }, InitializeCurrencyGridColumns = function() end }'
)
autocategory_lua.execute("AddChanges(InventoryCompanion)")
autocategory_lua.globals().DiagnosticLogSource = diagnostic_log_lua.globals().DiagnosticLogSource
autocategory_lua.globals().AutoCategoryIntegrationSource = addon.autocategory_text()
for relative in addon.with_successors((
    "Core\\Constants.lua",
    "Core\\FCOItemSaver.lua",
    "Core\\TamrielTradeCentre.lua",
    "Tracking\\ItemFilters.lua",
    "Tracking\\ItemDatabase.lua",
    "Tracking\\AutoCategoryIntegration.lua",
    "@Tests\\AutoCategoryIntegrationTests.lua",
    "@Tests\\AutoCategoryEditorTests.lua",
    "Tracking\\EditPanelTabManager.lua",
    "Tracking\\EditPanelAutoCategoryTab.lua",
)):
    autocategory_lua.execute((source_path(relative)).read_text(encoding="utf-8-sig"), name=relative)
fco_lua = new_runtime()
fco_lua.execute('InventoryCompanion = {}')
fco_lua.execute("AddChanges(InventoryCompanion)")
for relative in ("Core\\Constants.lua", "Core\\FCOItemSaver.lua", "@Tests\\FCOItemSaverTests.lua"):
    fco_lua.execute((source_path(relative)).read_text(encoding="utf-8-sig"), name=relative)
ttc_lua = new_runtime()
ttc_lua.execute("InventoryCompanion = {}")
ttc_lua.execute("AddChanges(InventoryCompanion)")
for relative in ("Core\\Constants.lua", "Core\\TamrielTradeCentre.lua", "@Tests\\TamrielTradeCentreTests.lua"):
    ttc_lua.execute((source_path(relative)).read_text(encoding="utf-8-sig"), name=relative)
ttc_keybind_lua = new_runtime()
ttc_keybind_lua.globals().TTCViewKeybindSource = (
    root / "Tracking\\TTCViewKeybind.lua"
).read_text(encoding="utf-8-sig")
ttc_keybind_lua.execute((tests_root / "TTCViewKeybindTests.lua").read_text(encoding="utf-8-sig"))
prepared_scanning_lua = new_runtime()
prepared_scanning_lua.execute('InventoryCompanion = { SettingsVersion = 17, SettingsName = "InventoryCompanion_PreparedScanTests" }')
prepared_scanning_lua.execute("AddChanges(InventoryCompanion)")
prepared_scanning_lua.execute((root / "Core\\Constants.lua").read_text(encoding="utf-8-sig"), name="Core\\Constants.lua")
prepared_scanning_lua.execute((root / "Core\\TamrielTradeCentre.lua").read_text(encoding="utf-8-sig"), name="Core\\TamrielTradeCentre.lua")
prepared_scanning_lua.execute("""
BAG_BACKPACK, BAG_VIRTUAL = 1, 4
function GetItemLinkIcon() return "icon" end
InventoryCompanion.FCOItemSaver = {
    GetGroups = function() return {} end,
    GetActiveMarkerIds = function() return {}, {} end,
}
InventoryCompanion.DiagnosticLog = { Sample = function() end }
""")
for relative in addon.with_successors(("Tracking\\ItemFilters.lua", "Tracking\\ItemDatabase.lua", "Tracking\\TrackingSnapshot.lua",
    "@Tests\\PreparedScanningTests.lua")):
    prepared_scanning_lua.execute((source_path(relative)).read_text(encoding="utf-8-sig"), name=relative)
panel_layout_lua = new_runtime()
panel_layout_lua.globals().PanelLayoutSource = (root / "Tracking\\PanelLayout.lua").read_text(encoding="utf-8-sig")
panel_layout_lua.globals().ProgressBarSource = (root / "Banking\\ProgressBarResources.lua").read_text(encoding="utf-8-sig")
panel_layout_lua.globals().ResourceBarSource = (root / "Banking\\ResourceProgressBars.lua").read_text(encoding="utf-8-sig")
panel_layout_lua.execute((tests_root / "PanelLayoutTests.lua").read_text(encoding="utf-8-sig"))
scan_performance_lua = new_runtime()
scan_performance_lua.globals().ScanPerformanceSource = (root / "Core\\ScanPerformance.lua").read_text(encoding="utf-8-sig")
scan_performance_lua.execute((tests_root / "ScanPerformanceTests.lua").read_text(encoding="utf-8-sig"))
currency_grid_lua = new_runtime()
currency_grid_lua.globals().CurrencyGridSource = addon.currency_text()
currency_grid_lua.globals().CurrencyInGameTestSource = (tests_root / "InGame" / "SyntheticTests.lua").read_text(encoding="utf-8-sig")
currency_grid_lua.globals().CurrencyEditorSource = (root / "Tracking\\EditPanelCurrenciesTab.lua").read_text(encoding="utf-8-sig")
currency_grid_lua.globals().CurrencyEditorDatabaseSource = addon.database_text(leave_out=CURRENCY_PARTS)
currency_grid_lua.execute((tests_root / "CurrencyGridColumnsTests.lua").read_text(encoding="utf-8-sig"))
changes_lua = LuaRuntime(unpack_returned_tuples=True)
changes_lua.execute(STUBS)
library.load(changes_lua)
changes_lua.execute(GAME)
changes_lua.execute(GAME_CALLBACKS)
changes_lua.execute("""
LibCustomMenu = { RegisterContextMenu = function(_, callback) ItemMenu = callback end }
local register = EVENT_MANAGER.RegisterForEvent
EVENT_MANAGER.RegisterForEvent = function(manager, name, event, callback)
    if name == "InventoryCompanion_ItemMenu" then PlayerActivatedForItemMenu = callback end
    return register(manager, name, event, callback)
end
LibAddonMenu2 = { RegisterAddonPanel = function() return {} end, RegisterOptionControls = function(_, _, data) SettingsPage = data end }
""")
for relative in addon.files:
    changes_lua.execute(addon.read(relative), name="@" + relative)
changes_lua.execute("""
local this = InventoryCompanion
local function Copy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[key] = Copy(child) end
    return copy
end
local function New(_, _, version, _, defaults)
    local settings = Copy(defaults)
    settings.version = version
    return settings
end
ZO_SavedVars = { NewAccountWide = New, NewCharacterIdSettings = New }
function BeforeStart()
    local create = this.CreateSettingsPanel
    this.CreateSettingsPanel = function()
        ToldSoFar()
        this.AutoCategoryState.SetStatus("pending", "test")
        StatusBeforeSettings = ToldSoFar()
        create()
    end
    start(EVENT_ADD_ON_LOADED, this.Name)
    assert(this.state.isLoaded)
    local callLater = zo_callLater
    zo_callLater = function(callback) callback() end
    PlayerActivatedForItemMenu()
    zo_callLater = callLater
end
""")
changes_lua.execute((tests_root / "ChangesTests.lua").read_text(encoding="utf-8-sig"), name="Tests\\ChangesTests.lua")
changes_lua.execute((tests_root / "HouseMarkersPageTests.lua").read_text(encoding="utf-8-sig"), name="Tests\\HouseMarkersPageTests.lua")
house_markers_lua = new_runtime()
# A furniture ID as the game gives it to Lua: 64 bits that aren't a valid number.
house_markers_lua.globals().MakeId = lambda number: struct.unpack("<d", struct.pack("<Q", 0xFFFFFFFF00000000 + int(number)))[0]
house_markers_lua.globals().ReadId = lambda value: struct.unpack("<Q", struct.pack("<d", value))[0] - 0xFFFFFFFF00000000
house_markers_lua.globals().WorldMarkersSource = library.files["WorldMarkers.lua"]
house_markers_lua.globals().WorldMarkerPinsSource = library.files["WorldMarkerPins.lua"]
house_markers_lua.globals().HouseMarkersConstantsSource = addon.read("Core/Constants.lua")
house_markers_lua.globals().HouseMarkersSource = addon.joined(("Core/InventoryScanner.lua", "Banking/TransferState.lua",
    "Banking/ChestMerging.lua", "Banking/AssistantRoles.lua", "Banking/HouseMarkers.lua"))
house_markers_lua.execute((tests_root / "HouseMarkersTests.lua").read_text(encoding="utf-8-sig"), name="Tests\\HouseMarkersTests.lua")
# The walkthrough for the game, against the Test Project's real code
walkthrough = tests_root / "TESTHouseMarkers"
assert (walkthrough / "Walkthrough.lua").read_text(encoding="utf-8") == (mas_root / "Templates" / "Walkthrough" / "Walkthrough.lua").read_text(encoding="utf-8"), \
    "TESTHouseMarkers/Walkthrough.lua has to be a copy of the template"
house_markers_lua.globals().GuidedTestsSource = (addon_folder("TimsPrivateTestSuite", None) / "GuidedTests.lua").read_text(encoding="utf-8-sig")
house_markers_lua.globals().WalkthroughSources = house_markers_lua.table_from([
    (walkthrough / line).read_text(encoding="utf-8")
    for line in (walkthrough / "TESTHouseMarkers.txt").read_text(encoding="utf-8").splitlines() if line.endswith(".lua")])
house_markers_lua.execute((tests_root / "HouseMarkersWalkthroughTests.lua").read_text(encoding="utf-8"), name="Tests\\HouseMarkersWalkthroughTests.lua")
tests = []
acceptance_lua = new_runtime()
acceptance_lua.execute("""
SLASH_COMMANDS = {}; EVENT_MANAGER = { RegisterForEvent = function() end }
function d() end
function GetTimeStamp() return 1 end
function GetGameTimeMilliseconds() return 0 end
function GetDisplayName() return "account" end
function IsBankOpen() return false end
function IsESOPlusSubscriber() return false end
function GetAPIVersion() return 101051 end
function GetUnitName() return "test" end
function GetCurrentCharacterId() return 1 end
function zo_removeCallLater() end
BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK, BAG_VIRTUAL = 1, 2, 3, 4
""")
acceptance_lua.globals().AcceptanceInGameTestSource = (root / "Core\\Tests.lua").read_text(encoding="utf-8-sig")
for relative in addon.with_successors((
    "Core\\Init.lua", "Core\\Constants.lua", "Core\\DiagnosticLog.lua",
    "Core\\InventoryScanner.lua", "Core\\FCOItemSaver.lua", "Core\\TamrielTradeCentre.lua", "@Tests\\InGame\\AcceptanceTests.lua",
    "Tracking\\ItemFilters.lua", "Tracking\\ItemDatabase.lua", "Tracking\\TrackingSnapshot.lua",
    "Tracking\\AutoCategoryIntegration.lua", "@Tests\\GroupEditorTests.lua",
    "Tracking\\EditPanelTabManager.lua", "Tracking\\EditPanelGroupsTab.lua",
    "Tracking\\ItemTrackerPanel.lua", "@Tests\\FeatureAcceptanceTests.lua",
)):
    acceptance_lua.execute(runtime_source(relative), name=relative)
    if relative == "Core\\Init.lua":
        acceptance_lua.execute("AddChanges(InventoryCompanion)")
library_lua = new_runtime()
library_lua.execute("SLASH_COMMANDS = {}; EVENT_MANAGER = { RegisterForEvent = function() end }")
library_lua.globals().ManifestSource = manifest
for relative in ("Core\\Init.lua", "@Tests\\LibraryTests.lua"):
    library_lua.execute(source_path(relative).read_text(encoding="utf-8-sig"), name=relative)
suites = (item_editor_lua.globals().InventoryCompanion.GetItemEditorTests(),)
if not args.item_editor_only:
    notification_lua = new_runtime()
    notification_lua.execute('InventoryCompanion = { Name = "InventoryCompanion_NotificationTests" }')
    for relative in ("@Tests\\ItemNotificationTests.lua",):
        notification_lua.execute((source_path(relative)).read_text(encoding="utf-8-sig"), name=relative)
    suites += (
        acceptance_lua.globals().GetFeatureAcceptanceTests(),
        diagnostic_log_lua.globals().GetDiagnosticLogTests(),
        panel_layout_lua.globals().GetPanelLayoutTests(),
        scan_performance_lua.globals().GetScanPerformanceTests(),
        currency_grid_lua.globals().GetCurrencyGridColumnsTests(),
        notification_lua.globals().InventoryCompanion.GetItemNotificationTests(),
        fco_lua.globals().GetFCOItemSaverTests(),
        ttc_lua.globals().GetTamrielTradeCentreTests(),
        ttc_keybind_lua.globals().GetTTCViewKeybindTests(),
        prepared_scanning_lua.globals().GetPreparedScanningTests(),
        lua.globals().InventoryCompanion.GetRuleTests(),
        lua.globals().InventoryCompanion.GetGroupEditorTests(),
        persistence_lua.globals().InventoryCompanion.GetRulePersistenceTests(),
        saved_variables_lua.globals().GetSavedVariablesTests(),
        saved_variables_lua.globals().GetScenePlacementInvestigationTests(),
        currency_discovery_lua.globals().GetCurrencyDiscoveryInvestigationTests(),
        storage_transfer_lua.globals().GetCraftBagAndFurnitureVaultWithdrawalTests(),
        item_menu_lua.globals().GetItemMenuOrderTests(),
        group_transfer_lua.globals().GetGroupTransferTests(),
        transfer_panel_lua.globals().GetItemTransferPanelTests(),
        tracker_lua.globals().InventoryCompanion.GetTrackerPanelTests(),
        autocategory_lua.globals().InventoryCompanion.GetAutoCategoryIntegrationTests(),
        autocategory_lua.globals().InventoryCompanion.GetAutoCategoryEditorTests(),
        library_lua.globals().GetLibraryTests(),
        changes_lua.globals().GetChangesTests(),
        house_markers_lua.globals().GetHouseMarkersTests(),
        house_markers_lua.globals().GetHouseMarkersWalkthroughTests(),
        changes_lua.globals().GetHouseMarkersPageTests(),
    )
for suite in suites:
    tests.extend(suite[index] for index in range(1, len(suite) + 1))
if args.test_filter:
    tests = [test for test in tests if re.search(args.test_filter, test.name, re.IGNORECASE)]
    assert tests, f"No tests matched {args.test_filter!r}"

failures = []
for test in tests:
    try:
        details = test.run()
        print(f"PASS {test.name}")
        if details:
            print(f"  {details}")
    except Exception as error:
        failures.append(test.name)
        print(f"FAIL {test.name}: {error}")

print(f"{len(tests) - len(failures)}/{len(tests)} isolated addon tests passed; addon Lua syntax checked (Lua 5.1).")
raise SystemExit(bool(failures))
