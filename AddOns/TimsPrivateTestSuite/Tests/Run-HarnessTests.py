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
if entries != ["main.lua", "Window.xml", "LibraryTests.lua", "SetupProfiles.lua", "SetupActions.lua", "GuidedTests.lua"]:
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
              "TopDivider", "ColumnDivider", "BottomDivider",
              "SetupHeading", "TestsHeading", "OtherHeading",
              "OwnList", "OtherList", "Picker", "UnitTests", "Guided",
              "TestConfirmation", "UnitResult", "GuidedResult", "SetupReload",
              "SelectNone", "Finished", "Result"):
    if f"$(parent){child}" not in names:
        raise SystemExit(f"The private window is missing its {child} control.")
compact = window_xml.find(".//TopLevelControl[@name='TimsPrivateTestSuiteMinimized']")
cursor_lock = window_xml.find(".//TopLevelControl[@name='TimsPrivateTestSuiteCursorLock']")
if (compact is None or any(compact.get(name) != "true" for name in
                           ("hidden", "movable", "mouseEnabled", "clampedToScreen"))
        or any(compact.find(f".//*[@name='$(parent){child}']") is None
               for child in ("Title", "KeepCursor", "Expand", "Close", "Instructions",
                             "Run", "Pass", "Fail", "ActionFail", "FailureNote", "FailureNoteBackdrop"))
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
        or note.find("Anchor").get("relativeTo") != "$(parent)FailureNoteBackdrop"
        or compact.find("./Controls/Label[@name='$(parent)FailureNoteLabel']") is not None):
    raise SystemExit("The failure note must use a visible backdrop and focusable edit box.")
title = compact.find("./Controls/Label[@name='$(parent)Title']")
instructions = compact.find("./Controls/Label[@name='$(parent)Instructions']")
if not (int(title.find("Anchor").get("offsetY", "0"))
        < int(instructions.find("Anchor").get("offsetY", "0"))
        < int(note_backdrop.find("Anchor").get("offsetY", "0"))):
    raise SystemExit("The guided title, instruction and feedback must occupy three ordered rows.")
for button, relative in (("Run", "FailureNoteBackdrop"), ("Pass", "Run"),
                         ("Fail", "Pass"), ("ActionFail", "FailureNoteBackdrop")):
    anchor = compact.find(f"./Controls/Button[@name='$(parent){button}']/Anchor")
    if anchor is None or anchor.get("relativeTo") != f"$(parent){relative}":
        raise SystemExit(f"The guided {button} button must be on the feedback row.")
confirmation = window.find("./Controls/Label[@name='$(parent)TestConfirmation']")
unit_button = window.find("./Controls/Button[@name='$(parent)UnitTests']")
if (confirmation.get("text") != "Unit and guided tests replace their previous results. Continue?"
        or unit_button.find("Anchor").get("relativeTo") != "$(parent)TestConfirmation"):
    raise SystemExit("The test-result replacement confirmation must appear above the test buttons.")
for divider in ("TopDivider", "ColumnDivider", "BottomDivider"):
    texture = window.find(f"./Controls/Texture[@name='$(parent){divider}']")
    if texture is None or texture.get("textureFile") != "EsoUI/Art/Miscellaneous/white.dds":
        raise SystemExit(f"The {divider} must use the visible white texture.")
row = window_xml.find(".//Control[@name='TimsPrivateTestSuite_CheckboxRow']")
if row is None or any(row.find(f".//*[@name='$(parent){child}']") is None
                      for child in ("Check", "Label")):
    raise SystemExit("The checkbox row template is missing its check or label.")
for removed in ("WritsSetup", "SelectedSetup", "ResultsReload", "ReportReload", "CurrentHeading",
                "CurrentTitle", "Instructions", "Run", "Pass", "Fail", "FailureNote"):
    if f"$(parent){removed}" in names:
        raise SystemExit(f"The removed {removed} control is still present.")
reload_button = window.find("./Controls/Button[@name='$(parent)SetupReload']")
finished_button = window.find("./Controls/Button[@name='$(parent)Finished']")
if (reload_button.get("text") != "ReloadUI"
        or any(button.find(event) is None for button in (reload_button, finished_button)
               for event in ("OnMouseEnter", "OnMouseExit"))):
    raise SystemExit("The reload and finished actions must have the requested labels and tooltips.")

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
    lua.globals().RuntimeSources = lua.table_from([source for _, source in runtime_sources])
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
        assert(SCENE_MANAGER.shown == 1)
        TimsPrivateTestSuite.OpenPickerTest()
        assert(LibTimsUtilities.IconPicker.IsOpen())
        assert(SCENE_MANAGER.shown == 2)
        LibTimsUtilities.IconPicker.Confirm()
        assert(TimsPrivateTestSuite.lastPickerResult:find("item_generic_coinbag.dds", 1, true))
        assert(SCENE_MANAGER.shown == 1 and not TimsPrivateTestSuiteWindow.hidden)
        TimsPrivateTestSuite.OpenPickerTest()
        LibTimsUtilities.IconPicker.Cancel()
        assert(TimsPrivateTestSuite.lastPickerResult == "Picker cancelled.")
        assert(SCENE_MANAGER.shown == 1 and not TimsPrivateTestSuiteWindow.hidden)
        TimsPrivateTestSuite.OpenPickerTest()
        TimsPrivateTestSuiteWindow:GetNamedChild("Close").handlers.OnClicked()
        assert(SCENE_MANAGER.shown == 1 and LibTimsUtilities.IconPicker.IsOpen())
        LibTimsUtilities.IconPicker.Confirm()
        assert(SCENE_MANAGER.shown == 0)
        SLASH_COMMANDS["/tptest"]()
        TimsPrivateTestSuite.OpenPickerTest()
        local checkbox = TimsPrivateTestSuiteWindow:GetNamedChild("KeepCursor")
        checkbox.toggle(checkbox, false)
        assert(SCENE_MANAGER.shown == 1 and SCENE_MANAGER:IsInUIMode())
        LibTimsUtilities.IconPicker.Cancel()
        assert(SCENE_MANAGER.shown == 0 and not SCENE_MANAGER:IsInUIMode())
        assert(not TimsPrivateTestSuiteWindow.hidden)
        SLASH_COMMANDS["/tptest"]()
        assert(SCENE_MANAGER.shown == 0 and SCENE_MANAGER:IsInUIMode())
        checkbox.toggle(checkbox, true)
        assert(SCENE_MANAGER.shown == 1)
        TimsPrivateTestSuiteWindow:GetNamedChild("Close").handlers.OnClicked()
        assert(SCENE_MANAGER.shown == 0)
    """)
except (Exception, SystemExit) as error:
    print(f"FAIL integration with real library picker under ESO stubs: {error}")
else:
    passed += 1
    print("PASS integration with real library picker under ESO stubs")

count += 1
try:
    library_root = profile_checkout("LibTimsUtilities")
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(harness_source)
    lua.execute("""
        function ZO_CreateStringId() end
        function GetGameTimeMilliseconds() return 10000 end
        function d() end
    """)
    for entry in ("LibTimsUtilities.lua", "Messages.lua", "Formatting.lua",
                  "Geometry.lua", "LibTimsUtilities_UnitTests.lua", "LibTimsUtilities_ObservedTests.lua"):
        lua.execute((library_root / entry).read_text(encoding="utf-8-sig"), name=entry)
    lua.execute('FireEvent(EVENT_ADD_ON_LOADED, "LibTimsUtilities")')
    for entry, source in runtime_sources:
        lua.execute(source, name=entry)
    lua.execute("""
        FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
        FireEvent(EVENT_PLAYER_ACTIVATED)
        LibTimsUtilities.Diagnostics.unrelated = "preserved"
        local button = TimsPrivateTestSuiteWindow:GetNamedChild("UnitTests")
        assert(button.enabled and not button.hidden)
        button.handlers.OnClicked()
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("UnitResult").text == "5/5 passed")
        assert(TimsPrivateTestSuiteWindow:GetNamedChild("Result").text == "Passed: 5/5 tests passed.")
        assert(LibTimsUtilities.Diagnostics.releaseSuite.testReports == "1000 | 0.1.0 | 5/5 tests passed")
        local details = LibTimsUtilities.Diagnostics.unitTestResults
        assert(details.state == "complete" and details.outcome == "pass" and #details.tests == 5)
        assert(LibTimsUtilities.Diagnostics.unrelated == "preserved")
        assert(reloaded == 0)
        TimsPrivateTestSuiteWindow:GetNamedChild("SetupReload").handlers.OnClicked()
        assert(reloaded == 1)
    """)
except (Exception, SystemExit) as error:
    print(f"FAIL integration with real library release suite under ESO stubs: {error}")
else:
    passed += 1
    print("PASS integration with real library release suite under ESO stubs")

count += 1
try:
    library_root = profile_checkout("LibTimsUtilities")
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(harness_source)
    lua.execute("""
        scheduled, chat, alerts, clock = {}, {}, {}, 100000
        function ZO_CreateStringId() end
        function GetGameTimeMilliseconds() return clock end
        function CHAT_ROUTER:AddDebugMessage(text) chat[#chat + 1] = text end
        function d(text) CHAT_ROUTER:AddDebugMessage(text) end
        function zo_callLater(callback, delay)
            scheduled[#scheduled + 1] = { callback = callback, delay = delay }
        end
        SOUNDS = { NONE = 0 }
        CSA_CATEGORY_LARGE_TEXT, CSA_CATEGORY_MAJOR_TEXT, CSA_CATEGORY_SMALL_TEXT = 1, 2, 3
        CENTER_SCREEN_ANNOUNCE_TYPE_DISPLAY_ANNOUNCEMENT = 1
        CENTER_SCREEN_ANNOUNCE = {}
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
    """)
    for entry in ("LibTimsUtilities.lua", "Messages.lua", "LibTimsUtilities_ObservedTests.lua"):
        lua.execute((library_root / entry).read_text(encoding="utf-8-sig"), name=entry)
    lua.execute('FireEvent(EVENT_ADD_ON_LOADED, "LibTimsUtilities")')
    for entry, source in runtime_sources:
        lua.execute(source, name=entry)
    lua.execute("""
        FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
        local window, compact = TimsPrivateTestSuiteWindow, TimsPrivateTestSuiteMinimized
        local function FinishRun()
            local report = TimsPrivateTestSuite_SavedVariables.guidedReport
            while report.state == "in-progress" do
                if inventoryScene.callbacks.StateChange then
                    inventoryScene:SetState(SCENE_SHOWN)
                    inventoryScene:SetState(SCENE_HIDDEN)
                else
                    if not compact:GetNamedChild("Fail").enabled then
                        scheduled = {}
                        compact:GetNamedChild("Run").handlers.OnClicked()
                        table.sort(scheduled, function(a, b) return a.delay < b.delay end)
                        local start = clock
                        for _, task in ipairs(scheduled) do
                            clock = start + task.delay
                            task.callback()
                        end
                    end
                    compact:GetNamedChild("Fail").handlers.OnClicked()
                end
            end
        end
        assert(window:GetNamedChild("Guided").enabled)
        window:GetNamedChild("Guided").handlers.OnClicked()
        assert(window:GetNamedChild("GuidedResult").text == "In progress")
        compact:GetNamedChild("Run").handlers.OnClicked()
        assert(not compact:GetNamedChild("Pass").enabled and #scheduled == 2)
        table.sort(scheduled, function(a, b) return a.delay < b.delay end)
        local started = clock
        for _, task in ipairs(scheduled) do
            clock = started + task.delay
            task.callback()
        end
        assert(alerts[#alerts].text == "|c00FF00TEST OVER|r")
        assert(compact:GetNamedChild("Pass").enabled)
        compact:GetNamedChild("Fail").handlers.OnClicked()
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.tests[1].status == "fail")
        assert(compact:GetNamedChild("Title").text:find("2/8", 1, true))
        scheduled = {}
        compact:GetNamedChild("Run").handlers.OnClicked()
        local oldDebug = LibTimsUtilities.DebugMessage
        LibTimsUtilities.DebugMessage = function(token, message, alert)
            if message and message:find("other debug chat", 1, true) then d(message) end
            oldDebug(token, message, alert)
        end
        table.sort(scheduled, function(a, b) return a.delay < b.delay end)
        started = clock
        for _, task in ipairs(scheduled) do
            clock = started + task.delay
            task.callback()
        end
        LibTimsUtilities.DebugMessage = oldDebug
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.tests[2].automaticStatus == "fail")
        compact:GetNamedChild("Fail").handlers.OnClicked()
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.tests[2].status == "fail")
        assert(compact:GetNamedChild("Title").text:find("3/8", 1, true))
        scheduled = {}
        compact:GetNamedChild("Run").handlers.OnClicked()
        LibTimsUtilities.CancelObservedTest()
        local report = TimsPrivateTestSuite_SavedVariables.guidedReport
        assert(report.state == "in-progress" and report.outcome == "pending")
        assert(report.tests[3].automaticDetails == "Test error: Observed test cancelled")
        assert(report.tests[3].automaticStatus == "fail")
        compact:GetNamedChild("Fail").handlers.OnClicked()
        assert(report.tests[3].status == "fail" and report.tests[3].humanStatus == "fail")
        for _, task in ipairs(scheduled) do task.callback() end
        FinishRun()
        clock = clock + 100000
        window:GetNamedChild("Guided").handlers.OnClicked()
        scheduled = {}
        compact:GetNamedChild("Run").handlers.OnClicked()
        started = clock
        scheduled[1].callback()
        local unrelated = LibTimsUtilities.RegisterAddon("Unrelated LTU", function() return false end)
        for index = 1, 4 do
            clock = clock + 1
            LibTimsUtilities.UserMessage(unrelated, "unrelated LTU " .. index, "unrelated LTU")
        end
        assert(LibTimsUtilities.GetRateLimitHitCount(unrelated) == 1)
        clock = started + scheduled[2].delay
        scheduled[2].callback()
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.tests[1].automaticStatus == "pass")
        FinishRun()
        clock = clock + 100000
        window:GetNamedChild("Guided").handlers.OnClicked()
        compact:GetNamedChild("FailureNote"):SetText("Keep this note")
        for attempt = 1, 7 do
            scheduled, alerts = {}, {}
            compact:GetNamedChild("Run").handlers.OnClicked()
            table.sort(scheduled, function(a, b) return a.delay < b.delay end)
            started = clock
            for _, task in ipairs(scheduled) do
                clock = started + task.delay
                task.callback()
            end
            local result = TimsPrivateTestSuite_SavedVariables.guidedReport.tests[1]
            if attempt <= 2 then
                assert(result.automaticStatus == "pass", result.automaticDetails)
            else
                assert(result.automaticStatus == "rate-limit" and result.status == "not-run")
                assert(compact:GetNamedChild("Title").text:find("Rate limit hit", 1, true))
                assert(not compact:GetNamedChild("Pass").enabled and compact:GetNamedChild("Run").enabled)
                assert(compact:GetNamedChild("FailureNote"):GetText() == "Keep this note")
                if attempt == 3 then
                    assert(alerts[2].text:find("...check chat for more!", 1, true))
                else
                    assert(#alerts == 1 and alerts[1].text == "|c00FF00TEST OVER|r")
                end
            end
        end
        clock = clock + 3001
        scheduled = {}
        compact:GetNamedChild("Run").handlers.OnClicked()
        started = clock
        for _, task in ipairs(scheduled) do
            clock = started + task.delay
            task.callback()
        end
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.tests[1].automaticStatus == "pass")
        assert(compact:GetNamedChild("Pass").enabled)
        assert(compact:GetNamedChild("FailureNote"):GetText() == "Keep this note")
        FinishRun()
        clock = clock + 100000
        window:GetNamedChild("Guided").handlers.OnClicked()
        for index = 1, 7 do
            scheduled = {}
            compact:GetNamedChild("Run").handlers.OnClicked()
            table.sort(scheduled, function(a, b) return a.delay < b.delay end)
            started = clock
            for _, task in ipairs(scheduled) do
                clock = started + task.delay
                task.callback()
            end
            local result = TimsPrivateTestSuite_SavedVariables.guidedReport.tests[index]
            assert(result.automaticStatus == "pass", result.automaticDetails)
            compact:GetNamedChild("Pass").handlers.OnClicked()
        end
        inventoryScene:SetState(SCENE_SHOWN)
        inventoryScene:SetState(SCENE_HIDDEN)
        assert(TimsPrivateTestSuite_SavedVariables.guidedReport.outcome == "pass")
    """)
except (Exception, SystemExit) as error:
    print(f"FAIL integration with real guided library tests under ESO stubs: {error}")
else:
    passed += 1
    print("PASS integration with real guided library tests under ESO stubs")

count += 1
try:
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(harness_source)
    lua.execute("""
        TimsPrivateTestSuite_SavedVariables = {
            schemaVersion = 1, preserved = true,
            pendingLogout = { characterId = "character-1", requestedAt = 1000 },
            setupSelections = { InventoryCompanion = true },
            guidedReport = { state = "in-progress", startedAt = 1000,
                libraryVersion = "0.1.0", outcome = "pending",
                tests = { { id = "first", status = "not-run",
                            automaticStatus = "rate-limit", automaticDetails = "Rate limit hit" },
                          { id = "tester-inventory", status = "pass", automaticStatus = "pass" },
                          { id = "action-failed", status = "fail", humanStatus = "fail",
                            note = "Cannot do it" } } },
        }
        originalSaved = TimsPrivateTestSuite_SavedVariables
    """)
    for entry in ("main.lua", "LibraryTests.lua"):
        source = subprocess.check_output(
            ["git", "-C", str(root), "show", f"HEAD:{entry}"], text=True
        )
        lua.execute(source, name=f"HEAD:{entry}")
    lua.execute("""
        FireEvent(EVENT_ADD_ON_LOADED, "TimsPrivateTestSuite")
        FireEvent(EVENT_PLAYER_ACTIVATED)
        assert(TimsPrivateTestSuite_SavedVariables == originalSaved)
        assert(originalSaved.preserved and originalSaved.pendingLogout.characterId == "character-1")
        assert(originalSaved.setupSelections.InventoryCompanion)
        assert(originalSaved.guidedReport.tests[1].status == "not-run")
        assert(originalSaved.guidedReport.tests[1].automaticStatus == "rate-limit")
        assert(originalSaved.guidedReport.tests[1].automaticDetails == "Rate limit hit")
        assert(originalSaved.guidedReport.tests[2].status == "pass")
        assert(originalSaved.guidedReport.tests[2].automaticStatus == "pass")
        assert(originalSaved.guidedReport.tests[2].humanStatus == nil)
        assert(originalSaved.guidedReport.tests[3].humanStatus == "fail")
        assert(originalSaved.guidedReport.tests[3].note == "Cannot do it")
        local function ReadW1Settings()
            local stored = TimsPrivateTestSuite_SavedVariables
            assert(type(stored) == "table" and stored.schemaVersion == 1)
            local pending = stored.pendingLogout
            if pending ~= nil then
                assert(type(pending) == "table")
                assert(type(pending.characterId) == "string" and pending.characterId ~= "")
                assert(type(pending.requestedAt) == "number" and pending.requestedAt > 0)
            end
            return stored
        end
        assert(ReadW1Settings() == originalSaved)
        assert(originalSaved.pendingLogout.characterId == "character-1")
        assert(originalSaved.setupSelections.InventoryCompanion)
        assert(originalSaved.guidedReport.tests[1].status == "not-run")
    """)
except (Exception, SystemExit) as error:
    print(f"FAIL older tester and W1 reader model preserve added saved fields: {error}")
else:
    passed += 1
    print("PASS older tester and W1 reader model preserve added saved fields")

count += 1
try:
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute("TimsPrivateTestSuite = {}")
    lua.execute((root / "SetupProfiles.lua").read_text(encoding="utf-8-sig"))
    profiles = lua.globals().TimsPrivateTestSuite.SetupProfiles.optional
    own_addons = (
        "TimsPrivateTestSuite", "InventoryCompanion", "AutoNomNom", "FlobotsBlameGame",
        "LibTimsUtilities", "AssistantsAndMore", "QuestingTools", "TimCollectibles",
    )
    for name in own_addons:
        checkout = root if name == "TimsPrivateTestSuite" else (
            root.parent / name if name == "TimCollectibles" else profile_checkout(name)
        )
        manifest_lines = (checkout / f"{name}.txt").read_bytes().splitlines()
        declared = set()
        for line in manifest_lines:
            if line.startswith(b"## OptionalDependsOn:"):
                declared.update(line.partition(b":")[2].decode("ascii").split())
        if name == "InventoryCompanion":
            declared.add("FCOItemSaver")
        configured = profiles[name]
        actual = set() if configured is None else {
            configured[index] for index in range(1, len(configured) + 1)
        }
        if actual != declared:
            raise ValueError(f"{name} optional dependencies differ: manifest={declared}, setup={actual}")
    votan_manifest = (root.parent / "VotansKeybinder" / "VotansKeybinder.txt").read_bytes().splitlines()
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
