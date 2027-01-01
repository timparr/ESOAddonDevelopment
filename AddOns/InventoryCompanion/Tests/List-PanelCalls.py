"""List where a file that isn't a panel's own calls a panel, or uses its window. Panels sign up in Core/Changes.lua instead.

python List-PanelCalls.py ADDON_ROOT [COMMIT]     Without a commit it reads the files as they are.
It ends with 1 if a use isn't in ALLOWED, or if something in ALLOWED is no longer there.
It reads the text of the code. A name that is put together at run time is not seen.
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
for name in source.files:
    if name in panels:
        for match in re.finditer(r"^\s*(?:function\s+this[.:](\w+)\s*\(|this\.(\w+)\s*=\s*function\b)", source.read(name), re.M):
            owners.setdefault(match[1] or match[2], name)

found, problems = Counter(), 0
for name in source.files:
    if name in panels | DIRECTORS | TOOLS:
        continue
    for statement in statements(source.read(name), name)[0]:
        words = list(tokens(statement.text))
        for i, (start, _, word) in enumerate(words):
            following = [token[2] for token in words[i + 1:i + 3]]
            if word in ("this", "InventoryCompanion") and len(following) == 2 and following[0] in (".", ":") \
                    and following[1] in owners:
                used = following[1]
            elif word.startswith("InventoryCompanion_") and following[:1] == [":"]:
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
