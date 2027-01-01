# InventoryCompanion structure: implementation plan for steps 1 and 2

Status: checked and approved by the coordinator on 1/1/27, with two changes that are in it now. Steps 1 and 2 are built, reviewed and in `main` at b6fb2cf.
Issue: timparr/Issues#204
Spec: [001 Structure - Specification](<001 Structure - Specification.md>)
Code: branch `feature/structure`, from `main` at 24b8ea3. All line numbers below are from there.
Mode: quiet build. Tim tries nothing during it.
Owner: @Tim-P
Updated: 1/1/27

Steps 3 to 8 get plans of their own. This one settles their file names, so that they follow the same pattern.

## Subtasks

**Before any addon code**

- [x] 1. The offline tests and both upgrade scripts take the addon's settings and group files from the manifest. Where a list names `Tracking/ItemDatabase.lua`, they load whatever files replaced it. Tested by: 609 of 609 on the unchanged addon, and the upgrade comparison of 24b8ea3 with itself. Done: 609 of 609, no difference in 306 made-up cases and 32 saved files, and `Test-RealFileMigration.py` gives the same output as before its change on 7 real files. Some saved files in that folder hold only diagnostics, and that script stops on them, as it did before.
- [x] 2. The check scripts: `Compare-Moves.py`, `Check-Loading.py` and `Count-Calls.py`. Tested by: a clean result on the unchanged addon, and one broken copy for each kind of fault, which must be caught. One of them fetches a helper that its part doesn't hold. Done: clean on the unchanged addon, and ten broken copies were all caught, among them a helper that is fetched but not held, and one whose file loads later. The start-up runs to its end.

**Step 1 (addon code)**

- [x] 3. Part 1 moves to `Core/SettingsChecks.lua`, with `ValidateTrackerSettings` from `Core/Init.lua`. Tested by: all checks below. Done: 309fdc3.
- [x] 4. Part 2 moves to `Core/SettingsUpgrade.lua`, with the other three setting checks from `Core/Init.lua`. Tested by: all checks below, and `Test-RealFileMigration.py`. Done: 0b46f7b.
- [x] 5. Documents that name the moved code. Then **stop**: report the exact commit for the review of step 1.

**Step 2 (addon code), only when the coordinator says so**

- [x] 6. Part 3 moves to `Core/CurrentSettings.lua`. Done: 4dcde98.
- [x] 7. Part 4 moves to `Tracking/Groups.lua`. Done: aebe407, after subtask 8.
- [x] 8. Part 7 moves to `Tracking/ItemMatching.lua`, and the item half of part 8 to `Tracking/Notifications.lua`. Done: a784e92.
- [x] 9. Part 5 moves to `Tracking/GroupEditing.lua`, and part 6 to `Tracking/ListsAndUndo.lua`. Done: 88e3f47.
- [x] 10. Documents again. Then **stop** and report the exact commit. `ItemDatabase.lua` is left with two functions, which go in step 5 (D3).

"All checks" are the whole suite, `Compare-Moves.py`, `Check-Loading.py` and `Compare-Upgrade.py` with the saved files. Each subtask is one commit or more, and each commit passes all of them.

## What must stay true

| Rule | How the plan keeps it |
|---|---|
| Players see no change. | Function bodies move as they are. The few that change are listed under "Lines that change". |
| Saved settings keep their fields, format and version 17. Old versions upgrade as before, and newer ones are refused as before. | `Compare-Upgrade.py` and `Test-RealFileMigration.py` after subtasks 3 and 4, and the first again after each later one. |
| A move and a change of behaviour are never in the same commit. | No commit here changes behaviour. |
| Every step leaves the whole addon working. | `Check-Loading.py` and the suite at every commit. |
| No test goes because of a move. | 609 tests before, and at least 609 after. |
| One copy of each variable that remembers something. | Each has one owner file. See "Shared variables". |
| Saved data is judged by the same checks at the same moments. | The order of calls in `Initialize` stays. |
| Nothing new is guarded, renamed or added in layers. | A missing function stops the addon while it loads or fails where it is used, as `AGENTS.md` asks. |

## Files for all 13 parts

They go in the folders that exist. A new folder would save nothing, and the syntax check in `Run-RuleTests.py` looks in these three.

| Part | File | Step |
|---|---|---|
| 1 Settings checks | `Core/SettingsChecks.lua` | 1 |
| 2 Settings upgrade | `Core/SettingsUpgrade.lua` | 1 |
| 3 Current settings | `Core/CurrentSettings.lua` | 2 |
| 4 Groups | `Tracking/Groups.lua` | 2 |
| 5 Group editing | `Tracking/GroupEditing.lua` | 2 |
| 6 Lists and undo | `Tracking/ListsAndUndo.lua` | 2 |
| 7 Item matching | `Tracking/ItemMatching.lua` | 2 |
| 8 Notifications | `Tracking/Notifications.lua` | 2, and 3 for currency and bag space |
| 9 Currency choices | `Tracking/CurrencyChoices.lua` | 3 |
| 10 Summary panel | `Tracking/CurrencyPanel.lua` keeps its name, as `CurrencyPanel.xml` belongs to it | 3 |
| 11 Transfers | `Banking/TransferState.lua` (the shared one), `GuildBankTransfers.lua`, `ChestMerging.lua`, `ItemMenuTransfers.lua`, `GroupTransfers.lua` | 4 |
| 12 AutoCategory, which also takes the last two functions of `ItemDatabase.lua`, so that this file goes | `Tracking/AutoCategoryState.lua`, `AutoCategoryGroups.lua`, `AutoCategoryOrder.lua`, `AutoCategorySync.lua`, `AutoCategoryWindows.lua`, `AutoCategoryReports.lua` | 5 |
| 13 Groups tab | `Tracking/EditPanelGroupsTab.lua` and `EditPanelGroupsTabPatterns.lua` | 6 |

**Order in the manifest:** `SettingsChecks`, `SettingsUpgrade` and `CurrentSettings` come straight after `Core/Constants.lua`. `Groups`, `GroupEditing`, `ListsAndUndo`, `ItemMatching` and `Notifications` come straight before `ItemDatabase.lua`, which stays in the manifest until step 5. While loading, a file needs only `SettingsChecks` and `Groups`. Everything else is looked up when it is called, as today.

## How one file reaches another

- **Functions that are on `InventoryCompanion` today stay there,** with the same names. No caller changes.
- **Functions that were local to `ItemDatabase.lua` and are now needed in several files** go in a table of their own: `this.SettingsChecks` and `this.Groups`, as `this.ItemFilters` and `this.PanelLayout` already do. The file that needs one fetches it at its top:

  ```lua
  local this = InventoryCompanion
  local checks = this.SettingsChecks
  local CheckTrackedItems = checks.CheckTrackedItems
  ```

  The moved code then reads exactly as before, which is what makes AC1 easy to check.
- **The danger of this pattern** is a forgotten line at the top: Lua then reads an empty global variable, and nothing fails until that code runs. A line that fetches a name which the part's table doesn't hold is as silent. `Check-Loading.py` looks for both.
- **A third danger** is a value that goes out of date. A number, or a table that is later replaced by another, can't be handed out: the other files would go on using the old one. Its owner gives a function instead, as `AdvanceTrackerContext` and `SwapItemCounts` do. `Compare-Moves.py` lists every name that a file hands out or fetches, and also gives a new value.

### Shared variables

| Variable | Owner | How the others reach it |
|---|---|---|
| `invalidAutoCategoryProfiles`, `validatedAutoCategoryProfiles` | Settings checks | The upgrade file fetches the same table. Neither table is ever replaced, only filled and emptied, so there is one copy. |
| `validatedSavedRules` | Settings checks | Only `LoadSavedRules` uses it, so it stays local. |
| `cacheInvalid`, `runtimeRules`, `cachedSavedRules`, `cachedBaseline` | Groups | Nobody else needs them. `this.InvalidateRuleCache` stays the way to clear them. |
| `trackerContextRevision` | Groups | It is a number, so it can't be shared as a table can. A new `this.Groups.AdvanceTrackerContext()` adds one. |
| `itemCountsCache` | Notifications | Only `RunWithIsolatedRuleState` needs it from outside. A new `this.Notifications.SwapItemCounts(counts)` puts in another table and returns the one before. |
| The fixed lists, such as `extendedDisplayFlags` and `preferenceFields` | Settings checks | Fetched like a function. Nothing changes them. |

### Lines that change

These are all the differences that `Compare-Moves.py` should list inside a function:

1. `trackerContextRevision = trackerContextRevision + 1` becomes `AdvanceTrackerContext()` in `SetUseCharacterItemList`, `CopyProfile`, `RestoreEditorState` and `ResetRule`.
2. `RunWithIsolatedRuleState` swaps the item counts through `SwapItemCounts`.

Step 1 changes no line inside any function.

## Where everything goes

### Part 1: `Core/SettingsChecks.lua`, about 930 lines

- **On `InventoryCompanion`, as today:** `ResolveItemDisplay`, `CopySavedValue`, `PrepareProfilePreferences`, `ValidateFCOCleanupProfile`, and `ValidateTrackerSettings` from `Init.lua`. The second names `CopySavedValue` and `PrepareProfilePreferences` are set in this file, beside their functions.
- **In `this.SettingsChecks`, for part 2:** `ValidateItemTransferPanelState`, `LoadSavedRules`, `NormalizeAutoCategoryOrder`, `CheckAutoCategoryOrder`, `CheckTrackedItems`, `NormalizeRule`, `GetDisplayDefaults`, `CopyValues`, `GetExtendedDefault`, `CopySavedValue`, `GetPatternList`, `ReconcilePatterns`, `GetBaseline`, `ValidateSavedRules`, `ValidateSummaryOrder`, `IsSummaryGroupKnown`, `ValidatePanelResourcePreference`, `ValidatePanelSettings`, `ValidateAutoCategoryProfile`, `ValidateAutoCategoryBoundary`, `ValidateAutoCategoryDebug`, `PrepareProfilePreferences`, `ValidateOptionalProfilePreferences`, `ValidateSummaryProfile`, and the tables `customDisplayDefaults`, `extendedDisplayFlags`, `trackerSettingFields`, `preferenceFields`, `invalidAutoCategoryProfiles` and `validatedAutoCategoryProfiles`.
- **Also there, for what stays in `ItemDatabase.lua` and later for parts 3 to 6:** `ValidateCoordinate`, `IsKnownPanelKey`, `knownSceneLayouts`, `GetDefaultName`, `PruneRule`, `PatternSet`, `CheckMarkerConditions`, `ValidateGroupPresentation` and `displayModes`.
- **Local to the file:** `CheckDisplay`, `CheckPatternList`, `HasLegacyAutoCategoryOrdering`, `NewAutoCategoryOrder`, `SortedPatterns`, `IsResourcePanelKey`, `ValidateResourcePreference`, `PrepareNotificationPreference`, `ValidatePreferenceColor`, `ValidatePanelLayout`, `validatedSavedRules`, and the lists `autoCategoryContexts`, `autoCategoryRuleFields`, `autoCategoryOrderFields`, `autoCategoryOrderModes`, `autoCategoryReferenceNamespaces`, `currencySettingFields`, `preferenceDefaults` and `knownPanelKeys`.

### Part 2: `Core/SettingsUpgrade.lua`, about 880 lines

- **On `InventoryCompanion`, as today:** `PrepareSavedVariables`, `ApplyFirstRunDefaults`, `ValidateSavedRuleProfiles`, `ValidateAutoCategoryRecoveryData`, and from `Init.lua` `ValidateDebugSettings`, `ValidateGuildBankPartialWithdrawSetting` and `ValidateDiagnosticLoggingSetting`.
- **Local to the file:** `legacyPanelFields`, `MigrateContextInclusion`, `FindBuiltInNameCollisions`, `ValidateBuiltInVirtualNameCollisions`, `GetEffectiveRuleDisplay`, `RemapAutoCategoryOrder`, `PromoteBuiltInNameCollisions`, `MigrateSummaryOrder`, `RemoveUnknownSummaryGroups`, `CopyOptionalValues`, `HasLegacyPanelSettings`, `IsBarPanelKey`, `EnsurePanelRecord`, `EnsureNormalLayout`, `BuildMigratedPanelSettings`, `HasFCOGroupReferences`, `HasFCOProfileData` and `ValidateFCOProfileData`.

`Init.lua` keeps `Initialize`, which calls all of these in the same order as today.

### Parts 3 to 8

| File | On `InventoryCompanion`, as today | Shared or local | Lines, about |
|---|---|---|---|
| `Core/CurrentSettings.lua` | `GetSettingsProfile`, `GetAutoCategoryProfile`, `GetActiveTrackedItems`, `GetItemTransfersPanelPosition`, `SaveItemTransfersPanelPosition`, `GetPanelSettings`, `GetPanelLayout`, `SavePanelLayout` | Local: `ValidateLayoutKey` | 90 |
| `Tracking/Groups.lua` | `InvalidateRuleCache`, `RunWithIsolatedRuleState`, `GetRuntimeRules`, `GetActiveTrackedRules`, `GetTrackerContext` | In `this.Groups`: `GetRawSavedRules` and the new `AdvanceTrackerContext`. Local: `SplitStoredPatterns` and the variables above | 180 |
| `Tracking/GroupEditing.lua` | `SetRuleDisplayMode`, `SetRuleSummaryShow`, `SetRuleIcon`, `SetRuleIconAutomatic`, `UpdateRuleFlag` and its second name `SetRuleFlag`, `SetRuleTransferEnabled`, `UpdateRuleProperty`, `UpdateRulePatterns`, `UpdateRuleMarkerConditions`, `UpdateRuleItemFilters`, `HasResettableRuleOverrides`, `CreateCustomRule`, `DeleteCustomRule`, `ResetRule` | None | 230 |
| `Tracking/ListsAndUndo.lua` | `RefreshProfileSettings`, `SetUseCharacterItemList`, `GetSavedAccountProfiles`, `CopyProfile`, `CaptureEditorState`, `RestoreEditorState` | Local: `CopyItemListProfile` | 310 |
| `Tracking/ItemMatching.lua` | `ItemMatchesCompiledRule`, `ItemMatchesRuntimeRule`, `GetTrackedItemCount`, `GetMasterItemList` and its two test variants, `EvaluateTrackerSlot`, `BuildTrackerSnapshotFromSlotIndex`, `GetTrackerBagIdList` | Local: the nine helpers from `addToRuleIndex` to `BuildMasterItemList` | 390 |
| `Tracking/Notifications.lua` | `HandleTrackedItemInventoryUpdate`, `HasTrackedItemNotifications` | In `this.Notifications`: the new `SwapItemCounts`. Local: `itemCountsCache` | 75 |

A trial run of this division on the code of 24b8ea3 placed every function and variable once. The only variables that crossed into another file are the ones listed here.

## Calls between files

`Count-Calls.py` reads the calls from the text of the code. It counts calls through a table such as `this.PanelLayout` as well, which the spec's count may not have done: on the spec's own commit it finds 51 two-way pairs where the spec says 33, and the same knot of 25 files. So compare only within this table. AC5 uses the script in step 8.

| Commit | Files | One-way pairs | Two-way pairs | Two-way pairs with `ItemDatabase` | Files in the knot |
|---|---|---|---|---|---|
| 9d5d68b4, which the spec measured | 30 | 210 | 51 | 15 | 25 |
| 24b8ea3, after #203 | 29 | 201 | 44 | 12 | 25 |

The numbers after steps 1 and 2 are in the record at the end.

## The scripts

All are in `AddOns/InventoryCompanion/Tests`, and only read.

**`addon_source.py`**, **`lua_reader.py`** and **`game_stand_ins.py`** are new and shared. The second divides Lua code into statements, and the third holds the stand-ins that were in `Compare-Upgrade.py`. The first is used by all the others: it reads the manifest of a folder or of a commit, and gives the addon's Lua files in order with their text. It also answers which files hold what `ItemDatabase.lua` held: for an old commit that is the old file, and after a move the new ones. It is the counterpart of `library_source.py`.

**`Compare-Moves.py ADDON_ROOT BEFORE [AFTER]`** (AC1). It divides every Lua file of both versions into its top-level functions, variables and statements, and pairs them by name.
- It compares the full text, comments and spaces included.
- It prints how many are the same and where they moved, and then each difference in full: changed, missing, new, or defined twice.
- It also lists moved statements that run while loading, such as the second names, as their order matters.

**`Check-Loading.py ADDON_ROOT BEFORE`** (AC7).
- It loads the library and then all files in the order of the manifest, in Lua 5.1 with stand-ins for the game, and stops at the first error. It reuses the stand-ins of `Compare-Upgrade.py`, which move to a file that both load.
- It runs the start-up with made-up empty settings, and with stand-ins for what draws panels. That covers every call to a moved setting check.
- It reads the compiled code of every file for global variables, and compares them with those of BEFORE. A forgotten line at the top of a file shows up as a new one.
- It fails on every name that is fetched at the top of a file and is nil at that moment: a misspelt or forgotten export, or a part that loads later. Such a name is a local, so the search for globals can't see it.
- It checks that every Lua file in the folder is in the manifest, and the other way round.

**`Count-Calls.py ADDON_ROOT COMMIT ...`** (AC5) prints the table above, and the pairs.

**Changes to existing scripts:**
- `Run-RuleTests.py`: the lists that name `ItemDatabase.lua` load its successors one by one. Where a test gets the source as one text, the files are joined, each in a `do ... end` of its own, so that one file's locals stay hidden from the next. The library's picker files are already joined like that.
- `Run-AutoCategorySpike.py`: the same list.
- `Compare-Upgrade.py` and `Test-RealFileMigration.py`: their own lists of files go, and each version gives its own. `Compare-Upgrade.py` already ignores line numbers in messages, and now ignores the file name before them too. The text of each message is still compared.

## Scope check

| File | Change | Does its job change? |
|---|---|---|
| `Tracking/ItemDatabase.lua` | Loses parts 1 and 2 in step 1, and the rest in step 2 apart from `GetAutoCategoryState` and `SetAutoCategoryIntegrationEnabled`. | Yes |
| `Core/Init.lua` | Loses four setting checks. | Yes: start-up, key bindings and chat commands stay. |
| `InventoryCompanion.txt` | Lists the new files. | No |
| `.github/copilot-instructions.md` in the addon | Names the new files. | No |
| The test scripts above | Load the new files. | No |
| `DevDocs/AddonLoadBehaviour.md`, the DebugPanel plan and `Processes/References/ReleaseReview.md` | They point to the new files. | No |

**Shared library:** nothing moves there, and nothing new is written that it already has. The division itself is the addon's own. `CopySavedValue` stays as the spec says.

**Saved settings:** no change, so no new version and no upgrade step.

## Choices, as the coordinator approved them

| ID | Choice | Why |
|---|---|---|
| D1 | A table per part with the lines at the top of each file, rather than putting about 40 helpers on `InventoryCompanion`. | The moved code stays word for word the same, and it stays visible which helpers are meant for other files. |
| D2 | `GetAutoCategoryProfile` and `GetActiveTrackedItems` go to Current settings. The spec doesn't place them. | Both only say what the profile in use holds. The first is the twin of `GetSettingsProfile`, which step 7 makes one. |
| D3 | `GetAutoCategoryState` and `SetAutoCategoryIntegrationEnabled` stay in `ItemDatabase.lua` until step 5, as the spec has it. | The coordinator kept the spec's order: Tim decided it, and nothing real stands in its way. |
| D4 | `RunWithIsolatedRuleState` goes to Groups, which owns five of the six variables that it replaces. | It needs only one way in, to the item counts. Item matching turned out to own none of them, where the spec expected one. |
| D5 | `Count-Calls.py` is a third script, beside the two that the brief names. | The spec's AC5 needs a count before and after, done the same way. |

## Acceptance criteria

| Criterion | Proof in these steps | Result |
|---|---|---|
| AC1 | `Compare-Moves.py` from 24b8ea3. Step 1 must show no difference inside a function, and step 2 only the five under "Lines that change". | As it should be in both steps |
| AC2 | The whole suite after every commit, with its count. Before: 609 of 609, run on 1/1/27. | Step 1: 609 of 609. Step 2: 610 of 610, one of them new |
| AC3 | `Compare-Upgrade.py` with the saved files after every commit, and `Test-RealFileMigration.py` after subtask 4 and at the end of step 2. | No difference in either step |
| AC4 | The review checks the tables above against the files. | Pending |
| AC5, AC6 | Belong to step 8. | Not in these steps |
| AC7 | `Check-Loading.py` after every commit. | Clean in both steps |

**What stays unproven until the game runs it:** that the game itself loads the new manifest, and how the panels look. The in-game tests run before the release, as the spec says.

## Implementation record and deviations

**Step 1, built on 1/1/27.** Commits 309fdc3 and 0b46f7b, with the addon's own notes for Claude in the one after.

| Check, against 24b8ea3 | Result |
|---|---|
| The whole suite | 609 of 609, the same number as before |
| `Compare-Moves.py` | 88 statements moved word for word. None changed, and none is missing. The only new ones are the two lines that make `this.SettingsChecks`, beside the lines that hand out and fetch names. |
| `Check-Loading.py` | 31 files load in order, and the start-up runs to its end. None of the 78 fetched names is nil, no new global variable is used, and nothing that `InventoryCompanion` held is gone. |
| `Compare-Upgrade.py` | No difference in 306 made-up cases and 32 saved files |
| `Test-RealFileMigration.py` | The same output as before the move for 7 real files |
| `Count-Calls.py` | 31 files, 219 one-way pairs, 46 two-way pairs, 14 of them with `ItemDatabase.lua` or its new files, 27 files in the knot |

- The knot grew by the two new files. They still call, and are called by, parts that later steps divide. Only step 8 ends calls.
- `SettingsChecks.lua` hands out its names one by one, such as `checks.GetBaseline = GetBaseline`. Written as one table, they set off the suite's check that the addon replaces no game function, as some begin with `Get`.
- The two second names, `CopySavedValue` and `PrepareProfilePreferences`, are now set earlier while loading, each still right after its function. Nothing reads them before that.

**Review of step 1, round 1, 1/1/27,** by a fresh session, of afe1709: nothing serious, and nothing in the addon's code. Its four minor findings:
1. `Compare-Moves.py` didn't notice a line that fetches another name than its own, such as `local CopyValues = checks.CopySavedValue`. It now lists such a line as a difference. The reviewer's two examples and two more wrong lines are caught.
2. It ended with 1 for a clean move. It now recognises the lines that make a part's table, and ends with 0 for step 1.
3. A timing test fails now and then, on old code as well. It has an issue of its own.
4. The DebugPanel plan named the old places. It was corrected in subtask 10.

**Step 2, built on 1/1/27.** Commits 4dcde98, a784e92, aebe407 and 88e3f47, with the addon's own notes for Claude in the one after.

| Check, against 24b8ea3 | Result |
|---|---|
| The whole suite | 609 of 609 after each commit, and 610 of 610 with the new test |
| `Compare-Moves.py` | The five functions under "Lines that change" are the only ones that changed. New are `AdvanceTrackerContext` and `SwapItemCounts`. Nothing is missing. It ends with 1 because of these. |
| `Check-Loading.py` | 37 files load in order, and the start-up runs to its end. None of the 94 fetched names is nil, no new global variable is used, and nothing is gone. |
| `Compare-Upgrade.py` | No difference in 306 made-up cases and 32 saved files |
| `Test-RealFileMigration.py` | The same output as before the move for 7 real files |
| `Count-Calls.py` | 37 files, 270 one-way pairs, 40 two-way pairs, 8 of them with what was `ItemDatabase.lua`, 33 files in the knot |

- **Order:** subtask 8 came before 7. `RunWithIsolatedRuleState` needs the way into the item counts, so `Notifications.lua` had to be there first.
- **One new test, not in the spec:** no test noticed when `SwapItemCounts` did nothing. "Tests in an isolated state leave the remembered item counts alone" does. Two tests already notice when `AdvanceTrackerContext` does nothing.
- `ItemDatabase.lua` has 26 lines left: the two functions that go in step 5.

**Review of step 2, 1/1/27,** by a fresh session, of b6fb2cf: nothing serious, and nothing in the addon's code. Its three minor findings:
1. Neither check noticed a remembered value that is copied into another file and goes out of date there. `Compare-Moves.py` now lists each such name as "GOES OUT OF DATE", and ends with 1. On a copy with the reviewer's fault it lists all seven places where the two values change. In b6fb2cf it lists none.
2. Compared with step 1 alone, `Compare-Moves.py` reported three second copies that aren't there. It now recognises a part's table that existed before, and reports only the five changed and two new functions.
3. The addon's notes for Claude named files that don't exist, and this plan said eight helpers where there are nine. The plan is corrected. The notes will point to the manifest, in the first commit of step 3.
