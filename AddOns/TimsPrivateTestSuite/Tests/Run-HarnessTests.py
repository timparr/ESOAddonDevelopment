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
parser.add_argument("--library-root", type=Path, help="LibTimsUtilities checkout; defaults to the MAS profile.")
parser.add_argument("--quest-blocker-root", type=Path, help="QuestBlocker checkout; defaults to the MAS profile.")
parser.add_argument("--tim-collectibles-root", type=Path, help="TimCollectibles manifest source; defaults to a sibling checkout.")
parser.add_argument("--votans-keybinder-root", type=Path, help="Votan's Keybinder manifest source; defaults to a sibling checkout.")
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


root = (args.addon_root.expanduser() if args.addon_root else profile_checkout("TimsPrivateTestSuite")).resolve()
library_root = (
    args.library_root.expanduser() if args.library_root else profile_checkout("LibTimsUtilities")
).resolve()
quest_blocker_root = (
    args.quest_blocker_root.expanduser() if args.quest_blocker_root else profile_checkout("QuestBlocker")
).resolve()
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
expected_entries = [
    "main.lua", "Window.xml", "LibraryTests.lua", "SetupProfiles.lua", "SetupActions.lua", "GuidedTests.lua",
]
if entries != expected_entries:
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
anchor = window.find("Anchor")
if (anchor is None or anchor.get("point") != "TOPLEFT"
        or anchor.get("relativeTo") != "GuiRoot" or anchor.get("relativePoint") != "TOPLEFT"):
    raise SystemExit("The private window must start at the top-left of the screen.")
if int(window.find("Dimensions").get("x")) > 700:
    raise SystemExit("The main panel must not retain the old Current Test column width.")
names = {node.get("name") for node in window.iter()}
for child in ("Title", "Close", "KeepCursor", "KeepCursorLabel", "Minimize",
              "TopDivider", "ColumnDivider", "BottomDivider", "SetupHeading",
              "TestsHeading", "OtherHeading", "OwnList", "OtherList", "TargetLabel",
              "TargetDropdown", "TargetName", "TargetStatus", "StartRound",
              "TestSectionHeading", "TestsList", "UtilitiesHeading", "UtilitiesList",
              "SetupReload", "SelectNone", "Finished", "Result"):
    if f"$(parent){child}" not in names:
        raise SystemExit(f"The private window is missing its {child} control.")
compact = window_xml.find(".//TopLevelControl[@name='TimsPrivateTestSuiteMinimized']")
cursor_lock = window_xml.find(".//TopLevelControl[@name='TimsPrivateTestSuiteCursorLock']")
if (compact is None or any(compact.get(name) != "true" for name in
                           ("hidden", "movable", "mouseEnabled", "clampedToScreen"))
        or any(compact.find(f".//*[@name='$(parent){child}']") is None
               for child in ("Title", "KeepCursor", "Expand", "Close", "Instructions",
                             "Run", "Pass", "Fail", "FailureNote", "FailureNoteBackdrop"))
        or cursor_lock is None or cursor_lock.get("hidden") != "true"
        or cursor_lock.get("mouseEnabled") != "false"):
    raise SystemExit("The compact tester and independent cursor lock must be present.")
compact_anchor = compact.find("Anchor")
if (compact_anchor is None or compact_anchor.get("point") != "TOPLEFT"
        or compact_anchor.get("relativeTo") != "TimsPrivateTestSuiteWindow"
        or compact_anchor.get("relativePoint") != "TOPLEFT"):
    raise SystemExit("The compact tester must start at the full window's position.")
if (int(compact.find("Dimensions").get("x")) > 720
        or int(compact.find("Dimensions").get("y")) > 140):
    raise SystemExit("The guided panel must fit the compact three-line layout.")
controls = list(compact.find("Controls"))
note_backdrop = compact.find("./Controls/Backdrop[@name='$(parent)FailureNoteBackdrop']")
note = compact.find("./Controls/EditBox[@name='$(parent)FailureNote']")
if (not controls.index(note_backdrop) < controls.index(note)
        or note_backdrop.get("inherits") != "ZO_EditBackdrop"
        or note.get("inherits") != "ZO_DefaultEdit"
        or note.find("Anchor").get("relativeTo") != "$(parent)FailureNoteBackdrop"):
    raise SystemExit("The failure note must use a visible backdrop and focusable edit box.")
title = compact.find("./Controls/Label[@name='$(parent)Title']")
instructions = compact.find("./Controls/Label[@name='$(parent)Instructions']")
if not (int(title.find("Anchor").get("offsetY", "0"))
        < int(instructions.find("Anchor").get("offsetY", "0"))
        < int(note_backdrop.find("Anchor").get("offsetY", "0"))):
    raise SystemExit("The guided title, instruction and feedback must occupy three ordered rows.")
for button, relative in (("Run", "FailureNoteBackdrop"), ("Pass", "Run"), ("Fail", "Pass")):
    button_anchor = compact.find(f"./Controls/Button[@name='$(parent){button}']/Anchor")
    if button_anchor is None or button_anchor.get("relativeTo") != f"$(parent){relative}":
        raise SystemExit(f"The guided {button} button must be on the feedback row.")
start_round = window.find("./Controls/Button[@name='$(parent)StartRound']")
if start_round is None or start_round.get("hidden") != "true":
    raise SystemExit("The review action must remain hidden until a provider is available.")
for divider in ("TopDivider", "ColumnDivider", "BottomDivider"):
    texture = window.find(f"./Controls/Texture[@name='$(parent){divider}']")
    if texture is None or texture.get("textureFile") != "EsoUI/Art/Miscellaneous/white.dds":
        raise SystemExit(f"The {divider} must use the visible white texture.")
row = window_xml.find(".//Control[@name='TimsPrivateTestSuite_CheckboxRow']")
if row is None or any(row.find(f".//*[@name='$(parent){child}']") is None for child in ("Check", "Label")):
    raise SystemExit("The checkbox row template is missing its check or label.")
checkbox_label = row.find(".//Label[@name='$(parent)Label']")
label_mouse_up = checkbox_label.find("OnMouseUp")
if checkbox_label.get("mouseEnabled") != "true" or label_mouse_up is None or not label_mouse_up.text:
    raise SystemExit("The setup checkbox label must handle mouse clicks.")
for template, children in (
    ("TimsPrivateTestSuite_TestEntry", ("Button", "Status")),
    ("TimsPrivateTestSuite_UtilityEntry", ("Button",)),
):
    row_template = window_xml.find(f".//Control[@name='{template}']")
    if row_template is None or any(
        row_template.find(f".//*[@name='$(parent){child}']") is None for child in children
    ):
        raise SystemExit(f"The {template} template is missing required controls.")
for removed in ("Picker", "UnitTests", "Guided", "TestConfirmation", "UnitResult",
                "WritsSetup", "SelectedSetup", "ResultsReload", "ReportReload", "CurrentHeading",
                "CurrentTitle", "Instructions", "Run", "Pass", "Fail", "FailureNote"):
    if f"$(parent){removed}" in names:
        raise SystemExit(f"The removed {removed} control is still present.")

harness_source = (tests_root / "HarnessTests.lua").read_text(encoding="utf-8-sig")
quest_blocker_unit_source = (quest_blocker_root / "QuestBlocker_UnitTests.lua").read_text(encoding="utf-8-sig")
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
    lua.globals().RuntimeSources = lua.table_from([source for _, source in runtime_sources])
    lua.globals().CheckboxLabelHandlerSource = label_mouse_up.text
    lua.globals().QuestBlockerUnitTestsSource = quest_blocker_unit_source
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


# The library is a version behind in the game's folder while a new one is being built, so its manifest says what there is to load.
library_manifest = (library_root / "LibTimsUtilities.txt").read_text(encoding="utf-8-sig").split()
library_files = [
    entry for entry in (
        "LibTimsUtilities.lua", "Messages.lua", "Formatting.lua", "Geometry.lua", "WorldMarkers.lua", "WorldMarkerPins.lua",
        "Timing.lua", "LibTimsUtilities_UnitTests.lua", "LibTimsUtilities_ObservedTests.lua",
    ) if entry in library_manifest
]
library_unit_tests = 6 if "WorldMarkers.lua" in library_manifest else 5
world_stand_ins = (mas_root / "AddOns/LibTimsUtilities/Tests/WorldStandIns.lua").read_text(encoding="utf-8-sig")


def run_real_library_integration(name, prepare_lua, library_files, lua_test):
    global count, passed
    count += 1
    try:
        lua = LuaRuntime(unpack_returned_tuples=True)
        lua.execute(harness_source)
        lua.execute(world_stand_ins)
        lua.globals().libraryUnitTests = library_unit_tests
        if prepare_lua:
            lua.execute(prepare_lua)
        for entry in library_files:
            lua.execute((library_root / entry).read_text(encoding="utf-8-sig"), name=entry)
        lua.execute('FireEvent(EVENT_ADD_ON_LOADED, "LibTimsUtilities")')
        for entry, source in runtime_sources:
            lua.execute(source, name=entry)
        lua.execute(lua_test)
    except (Exception, SystemExit) as error:
        print(f"FAIL {name}: {error}")
    else:
        passed += 1
        print(f"PASS {name}")


run_real_library_integration(
    "contract unit suite with real library",
    "function ZO_CreateStringId() end",
    library_files,
    """
        FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
        FireEvent(EVENT_PLAYER_ACTIVATED)
        LibTimsUtilities.Diagnostics.unrelated = "preserved"
        local window = TimsPrivateTestSuiteWindow
        local unitRow = createdRows.TimsPrivateTestSuiteTestEntry1
        assert(not unitRow:GetNamedChild("Button").enabled)
        window:GetNamedChild("StartRound").handlers.OnClicked()
        local reviewId = TimsPrivateTestSuite.reviewId
        unitRow:GetNamedChild("Button").handlers.OnClicked()
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        assert(unitRow:GetNamedChild("Status").text == "Passed")
        assert(suite.unitSuite.reviewId == reviewId and suite.unitSuite.passed == libraryUnitTests)
        assert(suite.testReports:match("| IN PROGRESS$"))
        assert(suite.testReportsReviewId == reviewId)
        assert(suite.testReportsApiVersion == 101051)
        assert(LibTimsUtilities.Diagnostics.unitTestResults.state == "complete")
        assert(LibTimsUtilities.Diagnostics.unrelated == "preserved")
    """,
)

run_real_library_integration(
    "guided runner with real observed library test",
    """
        clock, scheduled, messages, alerts = 100000, {}, {}, {}
        function ZO_CreateStringId() end
        function GetGameTimeMilliseconds() return clock end
        function CHAT_ROUTER:AddDebugMessage(text) messages[#messages + 1] = text end
        function d(text) CHAT_ROUTER:AddDebugMessage(text) end
        function zo_callLater(callback, delay)
            scheduled[#scheduled + 1] = { callback = callback, due = clock + delay }
        end
        SOUNDS = { NONE = 0 }
        CSA_CATEGORY_LARGE_TEXT, CSA_CATEGORY_MAJOR_TEXT, CSA_CATEGORY_SMALL_TEXT = 1, 2, 3
        CENTER_SCREEN_ANNOUNCE_TYPE_DISPLAY_ANNOUNCEMENT = 1
        function CENTER_SCREEN_ANNOUNCE:CreateMessageParams(category)
            local params = { category = category }
            function params:SetText(text) self.text = text end
            function params:GetMainText() return self.text end
            function params:GetCategory() return self.category end
            function params:SetCSAType() end
            function params:MarkSuppressIconFrame() end
            return params
        end
        function CENTER_SCREEN_ANNOUNCE:DisplayMessage(params) alerts[#alerts + 1] = params end
    """,
    library_files,
    """
        FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
        LibTimsUtilities.IconPicker = {
            Open = function(anchor, title, icon, color, confirm, cancel)
                assert(anchor == GuiRoot and type(title) == "string" and title ~= "")
                assert(type(icon) == "string" and type(color) == "table")
                assert(type(confirm) == "function" and type(cancel) == "function")
                pickerState.calls = pickerState.calls + 1
            end,
        }
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        window:GetNamedChild("StartRound").handlers.OnClicked()
        local reviewId = TimsPrivateTestSuite.reviewId
        createdRows.TimsPrivateTestSuiteTestEntry1:GetNamedChild("Button").handlers.OnClicked()
        local messageCount = #messages
        createdRows.TimsPrivateTestSuiteTestEntry2:GetNamedChild("Button").handlers.OnClicked()
        local function RunScheduled()
            while #scheduled > 0 do
                table.sort(scheduled, function(a, b) return a.due < b.due end)
                local task = table.remove(scheduled, 1)
                clock = math.max(clock, task.due)
                task.callback()
            end
        end
        RunScheduled()
        local result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        assert(result.reviewId == reviewId and result.passed == 0 and result.total == 2,
            table.concat(result.failures, "; "))
        assert(#messages - messageCount == 8 and #alerts > 0
            and alerts[#alerts].text == "|c00FF00TEST OVER|r")
        compact:GetNamedChild("Pass").handlers.OnClicked()
        result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        assert(result.passed == 1 and #result.failures == 0,
            "passed=" .. tostring(result.passed) .. " failures=" .. table.concat(result.failures, "; ")
                .. " instruction=" .. tostring(compact:GetNamedChild("Instructions").text))
        assert(compact:GetNamedChild("Instructions").text
            == "In the picker, select an icon and change its colour. Did both actions work as expected?")
        assert(pickerState.calls == 1)
        compact:GetNamedChild("Pass").handlers.OnClicked()
        result = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        assert(result.passed == 2 and #result.failures == 0)
        local suite = LibTimsUtilities.Diagnostics.releaseSuite
        assert(suite.testReports == "1000 | " .. LibTimsUtilities.Version .. " | 2/2 tests passed | COMPLETE")
        assert(suite.testReportsReviewId == reviewId)
        assert(suite.testReportsApiVersion == 101051)
        assert(result.nextStepNumber == 3)

        window:GetNamedChild("StartRound").handlers.OnClicked()
        createdRows.TimsPrivateTestSuiteTestEntry2:GetNamedChild("Button").handlers.OnClicked()
        compact:GetNamedChild("FailureNote"):SetText("Stopped during run")
        compact:GetNamedChild("Fail").handlers.OnClicked()
        local current = LibTimsUtilities.Diagnostics.releaseSuite.guidedTestLists.messaging
        assert(current.reviewId == TimsPrivateTestSuite.reviewId and #current.failures == 1)
        local chatCount, alertCount = #messages, #alerts
        RunScheduled()
        assert(#current.failures == 1 and #messages == chatCount and #alerts == alertCount)
    """,
)

count += 1
try:
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute("TimsPrivateTestSuite = {}")
    lua.execute((root / "SetupProfiles.lua").read_text(encoding="utf-8-sig"))
    profiles = lua.globals().TimsPrivateTestSuite.SetupProfiles.optional
    own_addons = (
        "TimsPrivateTestSuite", "InventoryCompanion", "AutoNomNom", "FlobotsBlameGame",
        "LibTimsUtilities", "AssistantsAndMore", "QuestBlocker", "TimCollectibles",
    )
    for name in own_addons:
        if name == "TimsPrivateTestSuite":
            checkout = root
        elif name == "TimCollectibles":
            checkout = args.tim_collectibles_root.expanduser() if args.tim_collectibles_root else (
                root.parent / name
            )
        else:
            checkout = profile_checkout(name)
        manifest_lines = (checkout / f"{name}.txt").read_bytes().splitlines()
        declared = set()
        for line in manifest_lines:
            if line.startswith(b"## OptionalDependsOn:"):
                declared.update(line.partition(b":")[2].decode("ascii").split())
        if name == "InventoryCompanion":
            declared.add("FCOItemSaver")
        if name == "TimsPrivateTestSuite":
            declared.remove("LibTimsUtilities")
        configured = profiles[name]
        actual = set() if configured is None else {
            configured[index] for index in range(1, len(configured) + 1)
        }
        if actual != declared:
            raise ValueError(f"{name} optional dependencies differ: manifest={declared}, setup={actual}")
    votan_root = args.votans_keybinder_root.expanduser() if args.votans_keybinder_root else (
        root.parent / "VotansKeybinder"
    )
    votan_manifest = (votan_root / "VotansKeybinder.txt").read_bytes().splitlines()
    if not any(b"libAddonKeybinds>=6" in line for line in votan_manifest
               if line.startswith(b"## OptionalDependsOn:")):
        raise ValueError("Check VotansKeybinder's libAddonKeybinds minimum")
except (Exception, SystemExit) as error:
    print(f"FAIL configured optional dependencies match manifests: {error}")
else:
    passed += 1
    print("PASS configured optional dependencies match manifests")

print(f"{passed}/{count} isolated Lua 5.1 tests passed.")
if passed != count:
    raise SystemExit(1)
