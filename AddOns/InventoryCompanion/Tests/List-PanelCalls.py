"""List where a file that isn't a panel's own calls a panel, or uses its window. Panels sign up in Core/Changes.lua instead.

python List-PanelCalls.py ADDON_ROOT [COMMIT]     Without a commit it reads the files as they are.
It ends with 1 if a use isn't in ALLOWED, or if something in ALLOWED is no longer there.
It reads the text of the code. In a file that isn't a panel's own it sees:
- a function of a panel's file, after this or InventoryCompanion or a local name for that table, also when it is not called
  there but kept, put in a list or passed on
- the name of such a function as a whole string, such as this["RefreshGroupsEditor"] or a name in a list
- any mention of a window or control of the addon, by its name in the code or as a whole string, such as _G["..."]
- SignUp, as only panels sign up, and CALLBACK_MANAGER, which redraws the settings page
It doesn't see:
- a name that is put together at run time, such as "Refresh" .. tab .. "Editor"
- a panel's function or window that comes from another table, or as the value of an argument, when the place that hands it out
  is in a file that isn't read
- the addon's table when it is passed to a function, put in a table, or given its other name by anything but `name = this`
- a function that a panel's file makes in another way than `function this.Name` or `this.Name = function`, and what a panel
  hands out in a table of its own, such as this.PanelLayout
It doesn't read the files in DIRECTORS and TOOLS, nor what the XML files call.
"""
import re
import sys
from collections import Counter
from pathlib import Path

from addon_source import AddonSource
from lua_reader import statements, tokens

PANELS = {"Tracking/ItemTrackerPanel.lua", "Tracking/CurrencyPanel.lua", "Banking/ItemTransfersPanel.lua",
    "Banking/ResourceProgressBars.lua", "Core/Settings.lua"}  # And every file of the editor, EditPanel*.
DIRECTORS = {"Core/Events.lua", "Tracking/PanelLayout.lua"}  # These two direct the panels.
TOOLS = {"Core/Tests.lua", "Core/ScanPerformance.lua"}  # These only read and measure.
START, KEY = "start-up makes the panels", "the player's key for that window"
ALLOWED = {  # (file, top-level function, what it uses): (how often, why)
    ("Core/Init.lua", "Initialize", "InitializeCurrencyGridColumns"): (1, START),
    ("Core/Init.lua", "Initialize", "InitResourceProgressBars"): (1, START),
    ("Core/Init.lua", "Initialize", "InitItemTrackerPanel"): (1, START),
    ("Core/Init.lua", "Initialize", "InitCurrencyPanel"): (1, START),
    ("Core/Init.lua", "Initialize", "InitializeItemTransfersPanel"): (1, START),
    ("Core/Init.lua", "Initialize", "CreateSettingsPanel"): (1, START),
    ("Core/Init.lua", "this.ToggleEditPanel", "ToggleTrackedItemsEditor"): (1, KEY),
    ("Banking/ChestMerging.lua", "StartSharedTransferQueue", "ShowAutomaticItemTransfers"): (1, "the exception in the spec"),
    ("Banking/ProgressBarResources.lua", "this.HasVisibleCurrencyProgressBars", "IsProgressBarVisible"): (1, "the same panel"),
    ("Banking/ProgressBarResources.lua", "this.IsCurrencyProgressBarVisible", "IsProgressBarVisible"): (1, "the same panel"),
}

source = AddonSource(Path(sys.argv[1]), sys.argv[2] if len(sys.argv) > 2 else None)
panels = {name for name in source.files if name in PANELS or "/EditPanel" in name}
owners = {}
ADDON = {"this", "InventoryCompanion"}
NOT_WINDOWS = {"InventoryCompanion_SavedVariables", "InventoryCompanion_Diagnostics"}
# Every window in the XML files. A string that begins with one of these names is that window or a part of it.
windows = tuple(window for file in Path(sys.argv[1]).rglob("*.xml")
    for window in re.findall(r'<TopLevelControl name="(InventoryCompanion_\w+?)(?:_Template)?"', file.read_text(encoding="utf-8-sig")))
assert windows, "No windows were found in the XML files"
for name in source.files:
    if name in panels:
        for match in re.finditer(r"^\s*(?:function\s+this[.:](\w+)\s*\(|this\.(\w+)\s*=\s*function\b)", source.read(name), re.M):
            owners.setdefault(match[1] or match[2], name)

found, problems = Counter(), 0
for name in source.files:
    if name in panels | DIRECTORS | TOOLS:
        continue
    text = [token[2] for token in tokens(source.read(name))]
    names = ADDON | {text[i] for i in range(len(text) - 2) if text[i + 1] == "=" and text[i + 2] in ADDON
        and text[i + 3:i + 4] not in (["."], [":"], ["["]) and re.match(r"[A-Za-z_]", text[i]) and text[i - 1] != "."}
    for statement in statements(source.read(name), name)[0]:
        words = list(tokens(statement.text))
        texts = [token[2] for token in words]
        for i, (start, _, word) in enumerate(words):
            following, before = texts[i + 1:i + 3], texts[i - 1] if i else ""
            string = word[1:-1] if word[0] in "\"'" else None
            if word in names and before not in (".", ":") and len(following) == 2 and following[0] in (".", ":") \
                    and following[1] in owners:
                used = following[1]
            elif word.startswith("InventoryCompanion_") and word not in NOT_WINDOWS:
                used = word
            elif string and (string in owners or string.startswith(windows)):
                used = string
            elif word == "SignUp" and name != "Core/Changes.lua" or word == "CALLBACK_MANAGER":
                used = word
            else:
                continue
            use = (name, statement.names[0] if statement.names else "", used)
            found[use] += 1
            allowed = ALLOWED.get(use)
            fine = allowed is not None and found[use] <= allowed[0]
            problems += not fine
            line = statement.line + statement.text[:start].count("\n")
            print(f"{'allowed' if fine else 'PROBLEM'} {name}:{line} [{use[1]}] {used}"
                f"{' of ' + owners[used] if used in owners else ''}{': ' + allowed[1] if fine else ''}")
for use, (times, _) in ALLOWED.items():
    if found[use] < times:
        problems += 1
        print(f"PROBLEM no longer there, so take it out of ALLOWED: {' '.join(use)}")
print(f"{sum(found.values())} uses, {problems} problems")
sys.exit(problems > 0)
