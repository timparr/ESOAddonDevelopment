# InventoryCompanion code clean-up: implementation plan

Status: checked by the coordinator on 31/12/26, built, reviewed without anything serious, and passed the check in the game: 112 of 112 automatic tests and all three steps. In `main` since 1/1/27, at 24b8ea3. To be released in InventoryCompanion 1.11.3.
Issue: timparr/Issues#203, which is the spec
Code: branch `feature/cleanup`, from `main` at 9d5d68b4 (1.11.3). All line numbers below are from there.
Mode: quiet build

## Subtasks

- [x] 1. Upgrade comparison, before any code changes. A new `Tests/Compare-Upgrade.py BEFORE AFTER` upgrades the same made-up data with the code of two commits and compares every field. It covers versions 1 to 11, 14, 15, 16 and 17, with account and character profiles, used and unused lists, old panel positions, FCO test groups, renamed built-in groups and damaged data. It also checks that versions 12, 13 and 18 are refused with the same message and unchanged data. Tested by: comparing 9d5d68b4 with itself, and with a deliberately broken copy, which must fail. Done: 306 cases, no difference, and each of four broken copies was caught.
- [x] 2. The offline tests run as version 17. The five set-ups that start at 16 change to 17, against the unchanged addon code. Tests that only prove a branch for version 16 go. Tested by: the whole suite. Done: 613 of 613 pass on the unchanged addon code. The version checks in the in-game tests went here too, not in subtask 8.
- [x] 3. Version checks outside `ItemDatabase.lua` go, with the code that only an older version reached. Tested by: the whole suite. Done: 613 of 613 pass. Only old branches asked `RefreshItemTrackerPanel` for an "inventory" refresh, so that part went too, and the tests that used it now call `TrackingSnapshot.RequestRefresh`, as the addon does. The sort of the currency entries lost its branches for a missing order, as every entry has one.
- [x] 4. Version checks in `ItemDatabase.lua` go. The upgrade code loses only conditions that are always true. Tested by: the whole suite, the comparison, and `Test-RealFileMigration.py` on copies of old saved settings, before and after. Done: 613 of 613 pass, the comparison shows no difference in 306 cases and 32 old files, and the real-file test gives the same result before and after for 7 of them. `if migration.candidate` went as well, as every migration now has one.
- [x] 5. Functions that nothing calls go, in two commits: those that no test uses, then those that only tests use. Tested by: the search run again until it finds nothing new, and the whole suite. Done: 610 of 610 pass, and the search finds only the ways in for tests and `RunWritInvestigation`. The coordinator agreed that `Banking/BankDatabase.lua` goes too, with its line in `InventoryCompanion.txt`: it held only two local tables that nothing read. A search for more of the same took out two unused locals, a variable that was set but never read, and the three `TRACKING_MODE_...` constants.
- [x] 6. `RunWritInvestigation` and `/iccleanautocategory` go, with what only they use. Tested by: the whole suite and the search. Done: 607 of 607 pass, and the search finds only the ways in for tests.
- [x] 7. Those of Baertram's suggestions that make sense. Tested by: the whole suite. Done: 608 of 608 pass, one of them new. It makes the measurement fail at each of the three places and passed before and after: the measurement ends, reports the failure, removes its listeners and can start again. Only the first words of that report change, to "Comparison failed". In `/icclean`, the `pcall` at 142 goes, as removing the old entries checks the type of all it meets. The one at 154 stays, as a damaged list of currency names can stop that part.
- [x] 8. The release check, a last comparison, and the private in-game tests brought up to date. Tested by: a syntax check here. Only the game can run them. Done: the release check passes, and the last comparison shows no difference in 306 cases and 32 old files. It first reported 47, all of them only line numbers in quoted messages, which it now leaves out as it was meant to. The in-game tests are correct Lua and call nothing that went.

Tim tries nothing during the build. The short check in the game came at the end.

## Final review

Round 1, 31/12/26, by a fresh session, of 2c54a5f and 6e70b52: nothing serious, and the upgrade gave the same result in 1,500 more random cases. Four small mends followed, which the coordinator checks itself, so there is no second round:
1. `OnRuleMutation` no longer handles "participation", which nothing passes.
2. `Run-RuleTests.py` no longer switches off `debug.getinfo`, which nothing uses.
3. `PanelLayout.lua` and `CurrencyHelper.lua` are stored with the repo's line endings again. A stray character at the end had kept git from converting them.
4. A new test notices if hiding the tracker stops redrawing the summary panel. It fails without that call.

After them, 609 of 609 tests pass.

## What must stay true

| Rule | How it is proved |
|---|---|
| Players notice nothing, apart from the chat command that goes. | The code that stays is what version 17 runs today. The suite runs at version 17 before and after. |
| Saved settings keep their fields, format and version 17, and old versions upgrade as before. | The comparison of subtask 1 gives no difference. |
| Nothing is deleted from saved settings that isn't deleted today. | The comparison covers fields that go as well as fields that change. `accountWideListBackup` is still cleared, as today. |
| A version newer than the addon's own is refused as it is today. | The check and its message stay. The comparison covers version 18. |
| No new guards, no splits, no moves. | Each commit only takes code out, or takes a condition from around code. |

## 1. The 88 lines with `SettingsVersion`

**Seven lines stay as they are,** because they are the setting itself, or compare a player's saved data with it:

| Where | Lines | Why |
|---|---|---|
| `Init.lua` | 6 | It is the version itself. |
| `Init.lua` | 87, 88 | The game's saved-settings call needs it. |
| `ItemDatabase.lua` | 1665, 1668 | They refuse data that is newer than the addon. |
| `ItemDatabase.lua` | 1672 | It is the text of the "no supported migration" message. |
| `ItemDatabase.lua` | 1918 | It stamps the version on upgraded data. |

**Two lines stay in part:** `ItemDatabase.lua` 1669 and 1670 list the versions that can be upgraded. Only the half for an addon at version 16 goes. The check that the addon itself is at 17 stays, although it is always true today: it stops a later version bump that has no upgrade written for it, and a test proves that.

**One line goes with its function:** `ItemDatabase.lua` 2236, in `CleanAutoCategorySavedData` (section 4).

**78 lines lose the check:**

| Where | Lines | What happens |
|---|---|---|
| `Init.lua` | 113 | Always true: the call stays. |
| `Events.lua` | 16, 20, 25, 34, 62, 86, 106, 249 | Always true: the rest of each condition stays. |
| `Events.lua` | 88, 108 | Never true: the branch goes. |
| `CurrencyPanel.lua` | 254, 1576, 1991 | Always true. The `else` at 270 goes, and with it `GetResourceOrder`. |
| `CurrencyPanel.lua` | 305 | Never true: the line goes. |
| `CurrencyPanel.lua` | 653 | Always true and returns, so the older way of saving the order (674 to 687) goes. |
| `EditPanelCurrenciesTab.lua` | 24, 274, 275 | Never true. At 274 the bar is always shown. |
| `EditPanelGroupsTab.lua` | 950, 951 | The icon settings are always shown and filled in. |
| `EditPanelItemsTab.lua` | 363 | Only the version half of the check goes. |
| `EditPanelItemsTab.lua` | 418 | Always true and returns, so the older grouping switch below it goes. |
| `ItemTrackerPanel.lua` | 613, 1234, 1258 | Always true. The `else` at 1235 goes. |
| `ItemTrackerPanel.lua` | 1252 | Never true: the branch goes. |
| `ItemTrackerPanel.lua` | 1265 | Always true and returns, so the older way of drawing the panel (1285 to the end of the function) goes, with helpers that only it used. |
| `PanelLayout.lua` | 226, 536 | Always true. The `else` at 537 goes. |
| `TrackingSnapshot.lua` | 34, 830 | Never true: that half or branch goes. |
| `TrackingSnapshot.lua` | 264, 537, 601, 602, 635, 716, 759, 784, 807, 834, 845 | Always true: the `else` parts go. |
| `ItemDatabase.lua` | 68, 75, 389, 513, 867, 879, 1325, 1978 | Reading and checking groups: always true. At 867 the check of the profile's own version stays. |
| `ItemDatabase.lua` | 1703, 1752, 1758, 1862, 1871, 1881, 1886, 1890, 1905 | The upgrade: always true. Every check of the version in the saved data (`< 9`, `< 11`, `< 17` and the like) stays. |
| `ItemDatabase.lua` | 2283, 2303, 2398, 2406, 2522, 2574, 2609, 2629, 2680, 2702, 2727, 2770, 2783, 2789 | Editing, copying and undo: always true. |
| `ItemDatabase.lua` | 2334, 2352, 2366, 2382 | Checks at the start of a function that always pass: the lines go. |

## 2. Functions that nothing calls

How I know: a script took every function in the addon and searched all its Lua and XML files, `Bindings.xml` included, for the name outside comments and outside the function itself. It repeated this without the functions it had found, until nothing new turned up. I then looked at every place where a name is put together from text or read from a list:
- `Settings.lua` calls `Enable`, `Suspend`, `Resume` and `TurnOff` that way, so they stay.
- The list at `AutoCategoryIntegration.lua` 3167 wraps functions by name. Three in it are never called after that.
- The tab manager calls `refresh` functions by name. None of those is on the list below.

No chat command uses any of them. The search runs again after subtasks 3 and 4, and anything that only an old branch used is added here.

**Go, used by no test:**

| File | Functions |
|---|---|
| `BankTransfers.lua` | `IsItemTransferWorkBusy` |
| `FCOItemSaver.lua` | `GetRuleKeyForMarker`, `IsGroupActive` |
| `Tests.lua` | `CheckEqual` |
| `AutoCategoryIntegration.lua` | `ShowLastError`, `RestoreArchivedAssignments`, `CaptureMissingGroupDiagnostics` with `DescribeSavedAssignments` and `CountEntries` |
| `CurrencyPanel.lua` | `SimulateCurrencyNotificationDemo` with `RunCurrencyNotificationDemo`. The old list in the settings: `ResetCurrencyPanelPreferences`, `RefreshResourceSettingsList`, `CreateResourceSettingsList`, `CreateResourceSettingsRow`, `ReorderResourceSettingsRows`, `HighlightResourceSettingsRow`, `CreateSettingsCheckbox`, `GetSettingsCheckboxWidth`, `MoveResource`, `SetCurrencyLocationVisibility`, `SetSettingsRowVisibility`. Their constants go too. |
| `ItemDatabase.lua` | `CheckAutoCategoryPlacement` |

**Go, used only by tests.** Players never reach them, so their tests prove nothing about the addon. Tests that use one as a tool change to what the addon itself uses, and must still prove the same behaviour. Every test that goes completely is listed under [Tests that went](#tests-that-went):

| Function | What its tests do instead |
|---|---|
| `GetTotalInfo`, `GetCapInfo`, `IsCurrencyNearCap` | Their checks go. |
| `SetProgressBarPosition` | The test uses `SavePanelLayout`, as dragging does. |
| `RemoveTestGroups` | The tests put their own data back. |
| `GetAreaSummary`, `IsEntryIncluded` | The summary checks go. The others read `hidden` in the saved order. |
| `GetHeadingDetails` | Only a stand-in in a test: it goes. |
| `MoveEntry` | The tests use `MoveEntries`, as the panel does. |
| `UseOtherOrder` | Its checks go. A test that uses it as a step uses `ProjectAutoCategory`. |
| `SetAutoCategoryParticipation`, `SetAutoCategoryContextOrder` | The tests use `SetEntryIncluded` and `ProjectAutoCategory`. The test of participation without AutoCategory goes. |
| `ItemMatchesRule`, `ItemMatchesAnyRule` | The tests use `ItemMatchesCompiledRule`, which the addon uses. |
| `ResetPanelPosition`, `ResetPanelLayouts` | Their checks go. |
| `SetCurrencyNotificationEnabled`, `SetCapacityNotificationEnabled` | The tests use the `...Destinations` functions, as the editor does. |
| `GetRuntimeRuleDiagnostics` | Its checks go. `GetRuntimeRules` also stops recording its first call, which only this function read. |

With `CaptureMissingGroupDiagnostics` gone, nothing sets `failureDiagnostics` or reads `currentReconcileReason`, so the lines that handle them go too.

**Stay, although only tests use them.** They are the way in for tests, and there is no other: `SetExtraTests`, `RunWithIsolatedRuleState`, `RunWithIsolatedDiagnostics`, `DiagnosticLog.GetStore`, `SetCapacityNotificationBaseline` and `FlushCurrencyNotifications`.

## 3. `RunWritInvestigation`

It goes. The feasibility spike holds what #48 needs: the scan results of reports 6 and 7, the matched provisioning writs, what the numbers in a writ's link mean for each craft, and the sources. The function compares only item ids, for provisioning and enchanting, and the spike says what that does not prove. The code stays in the history, in `v1.11.2`. Its test goes, and so do its mentions in the debug panel's spec and plan.

## 4. `/iccleanautocategory`

These go: the command, `CleanAutoCategorySavedData`, `NormalizeAccountName`, `PreflightSavedDataCleanup` and `ApplySavedDataCleanup`, with their tests. The debug panel's spec and plan list the command as a future button, so that goes from them too. `PreflightDeletedFCOGroups` and `ApplyDeletedFCOGroups` look alike but belong to turning FCO off, so they stay.

## 5. Baertram's optional suggestions

| Suggestion | Decision |
|---|---|
| Three checks that a game event exists, `Events.lua` 178, 183, 188 | They go. All three events are in the game's documentation. The entries move into the table above them. |
| Eight `or` after `GetItemLinkName` and `GetItemCreatorName` | They go. The documentation gives a text as the result of both, and Lua counts an empty text as true, so the second half never applies. |
| `pcall` in `AutoCategoryIntegration.lua`, 20 | One goes with `RestoreArchivedAssignments`. The others stay: they call AutoCategory or read its data, put things back after a failure, or build the report about a failure. |
| `pcall` in `ScanPerformance.lua`, 11 | 471, 493 and 511 go, as the calls at 456 and 549 already catch the same failures and end the measurement. First a test for each proves that a failure there still ends the measurement, reports it, and removes its listeners and running mark. One that can't be proved stays. The other eight stay: without them a failure would leave a measurement marked as running. |
| `pcall` in `Tests.lua`, 9 | 142 and 154 go if `/icclean` can't stop halfway in ordinary use because of data it meets, such as damaged diagnostics. Otherwise they stay. The other seven stay, as they turn a failure into a FAIL line or put a replaced function back. |
| `pcall` in `DiagnosticLog.lua` (3) and `ItemDatabase.lua` 462 | They stay: they read saved data, which can be damaged. |
| `pcall` in `ItemDatabase.lua` 697 and `ItemFilters.lua` 112 | They stay: they put state back after a test. |
| `pcall` in `FCOItemSaver.lua` and `TamrielTradeCentre.lua`, 1 each | They stay: they call another addon. |
| Chat commands that are set up while the files load | They stay. The game makes its command table before any addon loads, and a command only runs when it is typed. Moving them would change nothing for players. |

## Files that change

- Addon: `Init.lua`, `Events.lua`, `FCOItemSaver.lua`, `ScanPerformance.lua` and `Tests.lua` in `Core`; `BankTransfers.lua`, `CurrencyHelper.lua` and `ProgressBarResources.lua` in `Banking`; `AutoCategoryIntegration.lua`, `CurrencyPanel.lua`, `EditPanelCurrenciesTab.lua`, `EditPanelGroupsTab.lua`, `EditPanelItemsTab.lua`, `ItemDatabase.lua`, `ItemTrackerPanel.lua`, `PanelLayout.lua` and `TrackingSnapshot.lua` in `Tracking`.
- Tests: `Run-RuleTests.py`, the offline test files that use what goes, `InGame/RuleTests.lua`, `InGame/SyntheticTests.lua`, and the new `Compare-Upgrade.py`.
- Documents: this plan, and the two debug panel documents.

In all, 2,137 lines were removed and 358 added, in 21 files.

## Not in the spec

- `Compare-Upgrade.py` stays in the test folder, as the next change to the saved settings needs the same proof. It holds only made-up data, and prints none of a real player's.
- The functions that only tests use. The issue asks to check "any tests that use it", and this plan reads that as leave to remove both.

## Tests that went

| Test | Why |
|---|---|
| In-game currency resource diagnostic uses schema 16 ordering and restores settings | It ran the same check as the one for version 17, with the older way of ordering. The one for 17 stays, without the number in its name. |
| Fresh installations initialize schema version 16 when explicitly requested | No player can get version 16 from this addon. What it checked beyond the test for version 17 moved into that one. |

| Area summaries honor precedence exact rendered width prefix and word fallback for every inclusion mask | It tested only `GetAreaSummary`, which no window shows any more. |
| Missing AutoCategory preserves editable source participation without projecting or faulting IC | It tested only the part of `SetAutoCategoryParticipation` for when AutoCategory is missing. Nothing in the addon can change participation then. |
| FCO removal clears only owned current-profile groups and references | It tested only `RemoveTestGroups`. The two tests of turning FCO off prove that its groups and references go, and that other groups and their order stay. |

| AutoCategory cleanup command is account-restricted and removes only integration data | The command goes. |
| Saved-data cleanup removes only explicitly IC-owned assignments in both AC profiles | It tested the two functions that only the command used. |
| Writ investigation records its read-only report directly | `RunWritInvestigation` goes. |

Parts of other tests that went, as they checked only a function that goes: resetting a panel's position (two panel layout tests, one saved settings test), using the other order (two AutoCategory tests), the record of the first use of the groups (one), and currency totals and near-cap (one in-game test).

The upgrade tests that stopped at version 16 now go on to 17. They check the same data, except that the retired list backup is gone afterwards, as it is for players.

## Found on the way, not part of this

The offline tests read two old commits, `46a00148` and `383644c`, that a fresh clone from GitHub doesn't get. I copied them from the installed repo into my clone. If git tidies them away in the installed repo, the tests stop working there too. That is timparr/Issues#238.
