# InventoryCompanion structure: implementation plan for step 5

Status: approved by the coordinator on 1/1/27 as written, D1 to D5 included. Built, reviewed clean and in `main` (1375bb4).
Issue: timparr/Issues#205
Spec: [001 Structure - Specification](<001 Structure - Specification.md>)
Pattern, file names and check scripts: [002 Structure - Implementation Plan](<002 Structure - Implementation Plan.md>)
Code: branch `feature/structure`, from e8bec5b (step 4, reviewed and in `main`). All numbers below are from there.
Mode: quiet build. Tim tries nothing during it.
Owner: @Tim-P
Updated: 1/1/27

Step 5 divides `Tracking/AutoCategoryIntegration.lua` (2,907 lines) into six files. They also take the last two functions of `Tracking/ItemDatabase.lua`, and both old files go. It only moves code. Eight functions change by a few lines each, as some remembered values have one owner now.

## Subtasks

**In the tests, before any addon code**

- [x] 1. The offline tests find the files that hold what `AutoCategoryIntegration.lua` held. Tested by: the whole suite on the unchanged addon.
- [x] 2. Three new tests, which pass on the old code first (see "New tests").
- [x] 3. `Check-Loading.py` notices a function that is replaced in its part's table after another file fetched it. The review of step 3 asked for this. Tested by: a copy with that fault.

**Addon code**

- [x] 4. The move: six new files, and the two old ones go. Tested by: all checks, against the last reviewed commit.
- [x] 5. Documents that name the moved code. Then **stop** and report the exact commit for the review.

The move is one commit, as in step 4: the six need each other.

## What must stay true

Everything in the table of plan 002 still holds. For this step:

| Rule | How the plan keeps it |
|---|---|
| All that is on `InventoryCompanion.AutoCategoryIntegration` stays there, with its name. | `AutoCategoryState` makes that table, and the other five add to it. No caller changes. |
| Nine functions run through a wrapper for timing and error handling, and calls that went round the wrapper still do. | The lines that wrap them move as they are, to the end of the last file, after all nine exist. Every call to one of the nine goes through the table today, and still does. None of the nine is handed out or fetched. |
| `ShowInitialSetup` and `InstallExternalHooks` are defined twice, the second around the first. | Each pair stays in one file, in the same order. Step 7 makes each one function. |
| One copy of each variable that remembers something. | Each has one owner file. See "Shared variables". |
| A failure stops AutoCategory's synchronization at once, and leaves the rest of the addon running. | `Fail` does the same things in the same order. |
| Only these files change AutoCategory's data. | Nothing of that leaves them. |
| The gap of #215, lists that don't refresh after some changes to a group, stays as it is. | No call is added. |

## Where everything goes

All are in `Tracking/`. "Public" means on `this.AutoCategoryIntegration`, as today.

| File | Public | In its own table, for the others | Lines, about |
|---|---|---|---|
| `AutoCategoryState.lua`: state, errors and timing | `Fail`, `Run`, `GetStatus`, `IsFaulted`, `NeedsRecovery`, `GetRecoveryMessage`, `GetProblemRowsMessage`, `LogRecoveryDetails`, `IsAvailable`, `IsEditorActive`, `IsPanelAvailable`, `GetContexts`, `TimeAction`, `TimePhase`, `Timing`, `TimingSnapshot`. On `InventoryCompanion`: `GetAutoCategoryState` | `status`, `contexts`, `contextByKey`, `SetStatus`, the new `SetPendingStatus`, `ReportProjectionFailure`, `IntegrationSnapshot`, `AppendTraceback`, `CheckExternalShape`, `CheckActiveAssignments`, `CopySavedValue`, `FormatSavedValue` | 430 |
| `AutoCategoryGroups.lua`: the groups as AutoCategory knows them | `BuildTTCViewGroups` | `pluginName`, `predicateName`, `otherRuleKey`, `otherRule`, `IsTTCViewKey`, `GetRuntimeRules`, `IsOrdinaryRule`, `GetOrderedRuleKeys`, `IncludeTTCViewRules`, `BuildDefinitions`, `CheckDefinitionCollision`, `SyncDefinitions`, `GetManagedRuleKey` | 350 |
| `AutoCategoryOrder.lua`: order, and which groups take part | `ResolveAutoCategoryOrder`, `GetIncludedSequence`, `MoveEntries`, `CopyBothOrders`, `SetEntryIncluded` | `BuildPlans`, `FindUnavailableAssignments`, `CopySequence`, `projectedOrders` | 720 |
| `AutoCategorySync.lua`: bringing AutoCategory in line, and following its changes | `Initialize`, `OnRuleMutation`, `OnProfileChanged`, `OnEnablementChanged`, `OnFCOAvailabilityChanged`, `PreflightAutoCategory`, `ProjectAutoCategory`, `RetrySynchronization`, `PreflightDeletedFCOGroups`, `ApplyDeletedFCOGroups`, `IsTTCViewEnabled`, `SetTTCViewEnabled`, `RefreshTTCView` | `ProjectPlans`, `CaptureAssignmentState`, `RestoreAssignmentState`, `ClearAutoCategoryItemCache`, and the new `GetTTCViewRules`, `IsReconciling`, `CancelPendingReconcile`, `EndProjection` | 790 |
| `AutoCategoryReports.lua`: reports and test tools | `BuildDebugReport`, `GetOrphanedAssignmentReport`, `ShowTestMutation`, `InjectTestAssignment`, `RemoveTestAssignment`, `VerifyTestAssignment`, `ShowTestVerification` | Nothing | 440 |
| `AutoCategoryWindows.lua`: set-up, repair and reset | `ShowInitialSetup`, `CompleteInitialSetup`, `IsAwaitingSetup`, `CanRepairAssignments`, `ShowAssignmentRepair`, `RepairAffectedAssignments`, `ShowIntegrationReset`, `ResetIntegration`, and the lines that wrap the nine functions. On `InventoryCompanion`: `SetAutoCategoryIntegrationEnabled` | Nothing | 390 |

A local function that isn't named goes with the code that uses it. A trial run placed every function and variable once.

**Order in the manifest:** the six take the place of `AutoCategoryIntegration.lua`, in the order of the table. Each fetches only from the ones before it. `State`, `Groups` and `Order` call `Sync` only later, through its table. The line of `ItemDatabase.lua` goes.

### Shared variables

| Variable | Owner | How the others reach it |
|---|---|---|
| `status` | State | The same table, to read it. Today it is replaced by another table, and in the new code its two fields are set instead, so that there is one table for good. Nothing keeps the old table: `GetStatus` gives the two values. Others change it only through `SetStatus` and the new `SetPendingStatus`. |
| `reconciling` | Sync | `IsReconciling` for the report of the state. `EndProjection` for `Fail` and the reset. |
| `pendingGeneration` | Sync | `CancelPendingReconcile` for `Fail` and the reset. |
| `ttcViewRules` | Sync, which switches the view | `GetTTCViewRules`, for Groups and Order |
| `projectedOrders` | Order | The same table. It is never replaced, only filled. |
| `contexts`, `contextByKey` | State | Fetched like a function. Nothing changes them. |
| `resetProfile` | Windows | Nobody else, as `IsAwaitingSetup` goes there too. |
| `pendingFullReconcile`, `hooksInstalled`, `renameHookInstalled`, `registeredPlugin`, `nextEmptyLinkEventAt`, `InstallExternalHooks` | Sync | Nobody else needs them. |
| `activeAction`, `nextFrameCheck`, `nextErrorWindow` | State | Nobody else needs them. |

`unavailableAssignments` and the backups for the session are on the public table, and stay there.

### Lines that change

These are all the differences that `Compare-Moves.py` should list inside a function:

1. `SetStatus` and `Fail` set the two fields of `status`, where they replaced the table.
2. `RetrySynchronization`, `RepairAffectedAssignments` and `ResetIntegration` call `SetPendingStatus` with the same message. Like the line it replaces, it redraws nothing.
3. `Fail` calls `CancelPendingReconcile` and `EndProjection`, where it changed the two variables. So does `ResetIntegration`, at the same two places.
4. `IntegrationSnapshot` asks `IsReconciling`.
5. `IncludeTTCViewRules` and `BuildPlans` fetch the groups of the TTC view in a new line at their top. The rest of them stays the same.

New are the five functions marked "new" above. So the script ends with 1, and lists 8 changed, 0 missing and 5 new.

## New tests

I put 14 faults into copies of the trial: in the changed and new lines, apart from the status of a repair, and one in the wrapping of the nine functions. The tests that exist missed nine.

- **"AutoCategory status tells what a retry and a reset are doing, and how they ended"**
- **"AutoCategory counts as being brought in line only until its refresh ends or fails"**
- **"A failure and a reset cancel the AutoCategory synchronization that was still waiting"**

All three pass on the unchanged addon and on the trial. With them, 13 of the 14 faults are noticed. The review found four more that weren't (see the end of this plan). The last of the 14 leaves out `EndProjection` in the reset. Nothing can show it, as `ProjectPlans` always ends the projection itself. The line stays, because it is there today.

**One existing helper changes:** four tests load the integration a second time and then put the first one back. They now put back the tables of its parts as well. What they check stays the same.

## Calls between files

| Commit | Files | One-way pairs | Two-way pairs | Files in the knot |
|---|---|---|---|---|
| e8bec5b | 42 | 301 | 45 | 38 |
| Trial of step 5 | 46 | 333 | 47 | 42 |

Most of the new pairs are among the six. All but `AutoCategoryWindows` and the test dialogs in `AutoCategoryReports` are background work, so those pairs may stay after step 8.

**For step 8:** the six tell the settings page and the editor to redraw (`RefreshAutoCategoryUI`), as the old file did.

## Scope check

| File | Change | Does its job change? |
|---|---|---|
| `Tracking/AutoCategoryIntegration.lua`, `Tracking/ItemDatabase.lua` | Go. | |
| The six files above | New. | |
| `InventoryCompanion.txt` | Lists them. | No |
| `.github/copilot-instructions.md` in the addon, the DebugPanel plan, and `Processes/References/ReleaseReview.md` where it names the old files | Name the new files. | No |
| `addon_source.py`, `Run-RuleTests.py`, `Run-AutoCategorySpike.py`, `Compare-Upgrade.py`, `Test-RealFileMigration.py` | Load the files that replaced the old one. `with_database` becomes `with_successors`, as it now does both. | No |
| `Check-Loading.py`, `lua_reader.py` | Subtask 3. | No |
| `AutoCategoryIntegrationTests.lua` | The three tests, and the helper. | No |

**Shared library:** nothing moves there, and nothing new is written that it has. **Saved settings:** no change.

## Choices for the coordinator

| ID | Choice | Why |
|---|---|---|
| D1 | `status` is one table whose fields are set, rather than a table that is replaced and reached through a function. | Five lines change this way, and about 15 lines in 10 functions the other way. The others only read it. |
| D2 | The checks of AutoCategory itself (`CheckExternalShape`, `CheckActiveAssignments`) and the two that copy and print its saved values are in `AutoCategoryState`. | Four of the other five files need them, and `AutoCategoryState` loads first. |
| D3 | `SetAutoCategoryIntegrationEnabled` goes with the windows, not with syncing. | The first time, it opens the set-up window. With syncing, background work would open a window, which the spec doesn't allow after step 8. |
| D4 | `SetEntryIncluded` goes with the order. | It changes the saved order data, and the spec doesn't place it. |
| D5 | The three new tests, and the addition to `Check-Loading.py`. | They aren't in the spec. Without the tests, the changed lines are mostly proved by reading. |

## Acceptance criteria

| Criterion | Proof in this step | Result |
|---|---|---|
| AC1 | `Compare-Moves.py` lists only what is under "Lines that change". | As planned |
| AC2 | The whole suite. Before: 612 of 612. After: 615. | 617 of 617, with two more tests from the review of step 4 |
| AC3 | `Compare-Upgrade.py` with the saved files and `Test-RealFileMigration.py`. The step touches none of parts 1 to 4. | No difference |
| AC4 | The review checks the table of files against the code. | As it should be |
| AC7 | `Check-Loading.py`. | Clean |

**A trial** of exactly this division, on scratch copies of e8bec5b and of the tests: `Compare-Moves.py` lists the 8 changed and 5 new functions, and nothing else. 46 files load with 209 fetched names and no problem. The suite gives 615 of 615, on the unchanged addon as well. There is no difference in 306 made-up cases and 32 saved files. `Test-RealFileMigration.py` wasn't run on the trial.

**What stays unproven until the game runs it:** that the game loads the new manifest, and how the integration works with the real AutoCategory. The tests use a made-up one. `Run-AutoCategorySpike.py` uses the real one, but reads the game's folder, so I don't run it.

## Implementation record and deviations

**Built on 1/1/27,** as planned, with the same files as in the trial. All checks of 605ddfb against e8bec5b:

| Check | Result |
|---|---|
| The whole suite | 617 of 617, on the unchanged addon first and then on the new code. Two of them came with the review of step 4. |
| `Compare-Moves.py` | 159 statements moved word for word. 8 functions changed, none is missing and 5 are new: exactly those under "Lines that change". No name goes out of date. It ends with 1 because of these. |
| `Check-Loading.py` | 46 files load in order, and the start-up runs to its end. None of the 209 fetched names is nil or replaced later, no new global variable is used, and nothing is gone. |
| The addition to `Check-Loading.py` | On a copy where `AutoCategoryReports.lua` fetches `ProjectAutoCategory` at its top, it says that a later file replaces it. |
| `Compare-Upgrade.py` | No difference in 306 made-up cases and 32 saved files |
| `Test-RealFileMigration.py` | The same output for 7 real files |
| `Count-Calls.py` | 46 files, 333 one-way pairs, 47 two-way pairs, 42 files in the knot, as in the trial |

The timing tests passed in that run, with all checks at once. The 14 faults were put into the trial, and not again into the built code.

`Processes/References/ReleaseReview.md` didn't name the old files, so it didn't change. The old TTC integration plan, a plan of QuestBlocker and the addon's own `ReleaseReview.md` still do, as records of work that was done before.

**The test with the real AutoCategory,** `Run-AutoCategorySpike.py`, can't run with version 4.7.2, and couldn't before this step. Its stand-ins are older, and its cases add their rules with AutoCategory's own `RulesW:AddRule`, which raises an error in that version. The addon doesn't use that function. Mending the test is an issue of its own. Here it only loads the files that replaced the old ones.

**Review of step 5, 1/1/27,** by a fresh session, of 1375bb4: nothing serious, and nothing in the addon's code. Its four minor findings, all in the tests, a check script and the documents:
1. No test noticed when a repair doesn't set its status, and this plan said that only one fault goes unnoticed. The status test now covers a repair too, and the text under "New tests" is corrected.
2. No test noticed when `OnRuleMutation`, `OnEnablementChanged` or `CopyBothOrders` loses its wrapper. "An error in any function that changes the AutoCategory integration stops it, and doesn't reach the caller" goes through all nine.
3. `Check-Loading.py` missed three kinds of wrong names. It now reports a replaced function that was fetched under another name, unless that is in the file that replaces it. It also reports one that a later file takes out, and a call such as `this.Part.Name()` to something that isn't there.
4. The TTC specification still linked to `ItemDatabase.lua`. It links to `ItemMatching.lua` now. The addon's notes for Claude name an old place of `AutoCategoryIntegration.md`, which is mended with step 6's change to those notes.

Both tests also pass on e8bec5b. I put 17 faults into copies of 1375bb4: each of the nine without its wrapper, two in the status of a repair, and six wrong names. All were noticed, apart from the one that should not be: a file that keeps the original of a function that it replaces itself.
