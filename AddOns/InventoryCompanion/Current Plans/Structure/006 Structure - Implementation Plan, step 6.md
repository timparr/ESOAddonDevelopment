# InventoryCompanion structure: implementation plan for step 6

Status: written, waiting for the coordinator's approval. No addon code is written.
Issue: timparr/Issues#205
Spec: [001 Structure - Specification](<001 Structure - Specification.md>)
Pattern, file names and check scripts: [002 Structure - Implementation Plan](<002 Structure - Implementation Plan.md>)
Code: branch `feature/structure`, from 1375bb4 (step 5, in review while this was written). All numbers below are from there.
Mode: quiet build. Tim tries nothing during it.
Owner: @Tim-P
Updated: 1/1/27

Step 6 divides `Tracking/EditPanelGroupsTab.lua` (1,435 lines) into two files. First `PopulateSingleGroupPane` (309 lines) is divided into functions where it is, in a commit of its own. Then the rules of a group move to `EditPanelGroupsTabPatterns.lua`.

## Subtasks

**In the tests, before any addon code**

- [ ] 1. The offline tests load the files that hold what `EditPanelGroupsTab.lua` held. Tested by: the whole suite on the unchanged addon.
- [ ] 2. Three new tests, which pass on the old code first (see "New tests").

**Addon code**

- [ ] 3. Divide `PopulateSingleGroupPane`, in its file. Tested by: all checks, with the tests as they are after subtask 2.
- [ ] 4. The move. Tested by: all checks, against the commit of subtask 3.
- [ ] 5. The addon's notes for Claude name the new file. Then **stop** and report the exact commits for the review.

Dividing comes first, so that the move stays word for word. The other way round, the big function would need to reach nearly every variable of the new file.

## What must stay true

Everything in the table of plan 002 still holds. For this step:

| Rule | How the plan keeps it |
|---|---|
| The tab draws the same things in the same order. | The pieces of `PopulateSingleGroupPane` are called in the order in which its lines ran. The title is still set after the rules are collected, and before they are drawn. |
| A button asks which group is selected when it is clicked, not when it was drawn. | Those places ask `GetSelectedGroupName`. Where the old code remembered the group while drawing, the new code is given it. |
| What the player typed but didn't save survives a redraw, and goes when they leave the group, the profile or the window. | The drafts have one owner file. `ClearDepartedDrafts` has the old conditions, word for word. |
| A change to a group is saved only through part 5. | No call to the saving functions changes. |
| One copy of each variable that remembers something. | See "Shared variables". |

## Dividing PopulateSingleGroupPane

| New function | What it holds |
|---|---|
| `PopulateIconSettings` | The icon of the group, and its two buttons |
| `CollectPatterns`, `CollectMarkers`, `CollectFilters` | The rules of each kind, with the drafts |
| `GetMarkerChoices` | The markers to choose from, and the message when their names are missing |
| `SetUpAddFilter`, `SetUpAddMarker` | The two buttons that add a rule |
| `PrepareGroupRules` | Calls the six above that are about rules, and counts the rules for the title |
| `ShowRuleSection` | The heading of the inclusions or the exclusions |
| `PlaceRuleRow` | Puts a row in its place. The same four lines were there three times. |
| `PopulatePatternRow` | One row with a pattern |
| `ShowGroupRules` | Draws both sections with their rows |
| `HideGroupRules` | For the special group, which has no rules |

`PopulateSingleGroupPane` keeps 38 lines: the title, the description, and the name's box. Besides the names of a few parameters, the lines themselves stay the same. Controls are now looked up in the function that uses them.

## Where everything goes

| File | What | Lines, about |
|---|---|---|
| `EditPanelGroupsTabPatterns.lua`, loaded first | The rows, drafts and edits of patterns, markers and filters, and every new function above apart from `PopulateIconSettings` | 820 |
| `EditPanelGroupsTab.lua` | The list of groups with its filters, the selected group, its name, icon and action buttons, the toolbar, the window's events and the two confirmations | 710 |

**Between them:** `EditPanelGroupsTab` fetches seven functions: `PrepareGroupRules`, `ShowGroupRules`, `HideGroupRules`, `ClearMarkerDrafts`, `ClearFilterDrafts`, `ClearPatternDrafts` and the new `ClearDepartedDrafts`. The other file calls two later, through `this.GroupsTab`: the new `GetSelectedGroupName`, and `SetActionButtons`. `this.RefreshGroupsEditor` stays public, where it is.

### Shared variables

| Variable | Owner | How the other reaches it |
|---|---|---|
| `selectedGroupName` | `EditPanelGroupsTab` | `GetSelectedGroupName` |
| The drafts of patterns, markers and filters, with their group and profile, and `editingFilter` | `EditPanelGroupsTabPatterns` | The four functions that clear them |
| The rows, the headings and `lastMarkerMetadataError` | `EditPanelGroupsTabPatterns` | Nobody else needs them. |
| The drafts of the icon, the search and the list's filters | `EditPanelGroupsTab` | Nobody else needs them. |

### Lines that change in the move

These are all the differences that `Compare-Moves.py` should list against the commit of subtask 3:

1. `HandlePatternTextChanged`, `HandlePatternFocusLost`, `HandlePatternKindToggle`, `PopulateFilterRow`, `SetUpAddFilter`, `SetUpAddMarker` and `ShowGroupRules` ask `GetSelectedGroupName`, once each.
2. `HandlePatternFocusLost` also calls `SetActionButtons` through its table.
3. `RefreshGroupsEditor` calls `ClearDepartedDrafts`, where it had those lines itself.

So the script ends with 1, and lists 8 changed, 0 missing and 2 new.

## New tests

I put 30 faults into copies of the trial, in the divided and the changed lines. The tests that exist missed six. Three new ones notice five of those:

- **"Group editor hides all rules for the special group, and shows them again after it"**
- **"Group editor title counts patterns, markers and filters, with those not saved yet"**
- **"Group editor tells once that marker names are missing, until they have been there again"**

All three pass on the unchanged addon and on the trial. The sixth fault leaves the selected group out of the check whether a filter's row is still current. I found no way to show it: every redraw gives the row a new mark, and that is checked first. The line stays, because it is there today.

**The test code in `Tests/InFile`** for this tab uses the drafts, so it gets the name of the new file. For an addon from before this step, the runner still adds it to the old file.

## Calls between files

| Commit | Files | One-way pairs | Two-way pairs | Files in the knot |
|---|---|---|---|---|
| 1375bb4 | 46 | 333 | 47 | 42 |
| Trial of step 6 | 47 | 342 | 46 | 43 |

## Scope check

| File | Change | Does its job change? |
|---|---|---|
| `Tracking/EditPanelGroupsTab.lua` | Keeps the list and the group's own settings. | No |
| `Tracking/EditPanelGroupsTabPatterns.lua` | New. | |
| `InventoryCompanion.txt`, `.github/copilot-instructions.md` in the addon | Name the new file. | No |
| `addon_source.py`, `Run-RuleTests.py`, `InFile/EditPanelGroupsTab.lua` | Load both files, as above. | No |
| `GroupEditorTests.lua` | The three tests. | No |

**Shared library:** nothing moves there, and nothing new is written that it has. **Saved settings:** no change.

## Choices for the coordinator

| ID | Choice | Why |
|---|---|---|
| D1 | Dividing comes before the move. | The move then stays word for word. |
| D2 | The icon stays with the group's own settings. | The spec gives the new file the patterns, markers and filters. |
| D3 | `PlaceRuleRow` makes one of three copies. | The spec has only dividing in that commit. These four lines are the same in all three places, and a function for each row needs them anyway. |
| D4 | The three new tests. | They aren't in the spec. Without them, five faults in the divided lines would go unseen. |

## Acceptance criteria

| Criterion | Proof in this step | Result |
|---|---|---|
| AC1 | For the move, `Compare-Moves.py` lists only what is under "Lines that change in the move". For `PopulateSingleGroupPane`, the review reads the old and the new code side by side. | Pending |
| AC2 | The whole suite. Before: 617 of 617. After: 620. | Pending |
| AC3 | `Compare-Upgrade.py` with the saved files and `Test-RealFileMigration.py`. The step touches none of parts 1 to 4. | Pending |
| AC4 | The review checks the two files against the table. | Pending |
| AC7 | `Check-Loading.py`. | Pending |

**A trial** of exactly these two commits, on scratch copies of 1375bb4 and of the tests: the suite gives 617 of 617 after dividing, with the tests unchanged, and 620 of 620 after the move, with the new ones. `Compare-Moves.py` lists the 8 changed and 2 new functions, and nothing else. 47 files load with 217 fetched names and no problem. There is no difference in the made-up cases and the 32 saved files. `Test-RealFileMigration.py` wasn't run on the trial.

**What stays unproven until the game runs it:** that the game loads the new manifest, and how the tab looks. The tests use made-up controls.

## Implementation record and deviations
