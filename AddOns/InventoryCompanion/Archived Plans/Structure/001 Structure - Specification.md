# InventoryCompanion structure: specification

Status: planned, reviewed and accepted by Tim on 31/12/26. Steps 1 to 7 are built, reviewed and in `main`. Step 8 is built on `feature/structure` (8840d00), and its code is reviewed clean. Its try-out is reviewed clean too, and waits for Tim's yes.
Issues: timparr/Issues#32, with the steps in #204, #205 and #240
Owner: @Tim-P
Updated: 1/1/27

## Overview / proposed changelog text

Five large files are divided into parts with one job each. Players see no change.

- **Tidier code inside.** The addon's code has been reorganised to make later changes safer. Nothing should look or work differently.

## Scope and non-goals

In scope:

- Dividing `ItemDatabase.lua`, `CurrencyPanel.lua`, `BankTransfers.lua`, `AutoCategoryIntegration.lua` and `EditPanelGroupsTab.lua`.
- Making one of jobs that exist twice.
- Ending the calls with which data and background work tell panels and windows to redraw.

Out of scope:

- New features, and any change to what the addon does.
- The settings panel (#31). It would fit as a section supplied by each part, as the currency panel already does.
- AutoCategory lists that don't refresh after some changes to a group (#215). The fix belongs in Group editing (part 5). The moves keep today's behaviour, gap included.
- `ItemTrackerPanel.lua` (1,340 lines) stays whole: it has one job, drawing the tracker.
- New names for existing functions (#29), and layers that nothing needs.

## The parts

"Panel or window" means anything the player can see: the tracker, the Summary panel, the progress bars, Quick Transfers, the editor with its tabs, and the settings page.

| No. | Part | Responsible for | Must not | Comes from |
|---|---|---|---|---|
| 1 | Settings checks | Knowing what valid saved settings look like, and how a group is stored compared with its defaults. This includes the checks that also run after login: `LoadSavedRules`, `PrepareProfilePreferences` and `ValidateTrackerSettings`. | Touch any panel or window. | `ItemDatabase`, `Init` |
| 2 | Settings upgrade | Loading settings at login, first-run defaults, and upgrading old versions. | Do anything after login, except re-check settings when AutoCategory recovers from an error. | `ItemDatabase`, and the other setting checks in `Init` |
| 3 | Current settings | Saying which profile is in use, and reading and saving panel settings and positions. | Know about groups. | `ItemDatabase` |
| 4 | Groups | Working out each group from the defaults and the player's changes, and remembering the result. | Edit a group. | `ItemDatabase` |
| 5 | Group editing | Changes to a group, telling AutoCategory where that happens today. Three exceptions are below. | Draw anything. | `ItemDatabase` |
| 6 | Lists and undo | Copying profiles, switching between the account and character lists, and undoing edits. Until step 8 it also starts the redrawing after those, `RefreshProfileSettings` included. | Edit single groups. | `ItemDatabase` |
| 7 | Item matching | Deciding which items belong to which group, and counting them. | Show or announce anything. | `ItemDatabase` |
| 8 | Notifications | Announcing gained items, currency and bag space. | Draw a panel. | `ItemDatabase`, `CurrencyPanel` |
| 9 | Currency choices | Keeping what the player chose to show, and in which order. | Draw anything. | `CurrencyPanel` |
| 10 | Summary panel | Drawing the panel. | Decide anything about notifications. | `CurrencyPanel` |
| 11 | Transfers, five files | One each for the guild bank, chest merging, the item menu and group transfers, and a small shared one that lets only one run at a time. `OnBankOpened` goes with chest merging. | Draw the Quick Transfers window. | `BankTransfers` |
| 12 | AutoCategory, six files | One each for its groups, order, syncing, state and errors, set-up and repair windows, and reports with test tools. The groups of the TTC view go with its groups, switching that view with syncing, and the timing code with state and errors. `GetAutoCategoryState` and `SetAutoCategoryIntegrationEnabled` come here too. | Let any other part change AutoCategory's data. | `AutoCategoryIntegration`, `ItemDatabase` |
| 13 | Groups tab, two files | One for the list and the group's own settings, one for its patterns, markers and filters. | Save other than through part 5. | `EditPanelGroupsTab` |

The other 24 files keep their jobs. That makes about 47 files. File names and folders are settled in the implementation plan.

**Three places change saved groups without part 5,** and go on doing so: the clean-up of FCO ItemSaver groups (`RemoveProfileGroupData`), the command `/icclearoverrides`, and the AutoCategory set-up (`CompleteInitialSetup`).

**Which way calls may go:** panels and windows call the parts that make changes (5, 6 and the choices in 9). Those call AutoCategory and the parts that hold data (1 to 4 and 7). Data and background work never tell a panel or window to redraw. Two things are allowed:

- `Events` and `PanelLayout` may call panels and ask what they show. Directing the panels is their job.
- Chest merging opens the Quick Transfers window first (`ShowAutomaticItemTransfers`), and doesn't start if that fails. This is the only exception for background work.

During steps 1 to 7 the calls that exist today stay. Step 8 ends them. New code follows the rule from the start.

## The steps

Each step leaves the whole addon working, and is built, reviewed and committed before the next one starts.

| Step | What | Issue |
|---|---|---|
| 1 | Parts 1 and 2 | #204 |
| 2 | Parts 3 to 7, and the item half of 8 | #204 |
| 3 | `CurrencyPanel`: the rest of 8, then 9 and 10 | #205 |
| 4 | `BankTransfers`: part 11 | #205 |
| 5 | `AutoCategoryIntegration`: part 12 | #205 |
| 6 | `EditPanelGroupsTab`: part 13. `PopulateSingleGroupPane` (309 lines) is divided into functions in a commit of its own. | #205 |
| 7 | Jobs that exist twice become one | #205 |
| 8 | Panels and windows sign up to be told about changes, so that data and background work no longer tell them to redraw | #240 |

Steps 1 to 6 only move code. Moving code and changing what it does are never in the same commit. The one exception is dividing `PopulateSingleGroupPane` in step 6. That commit holds nothing else, the review reads the old and new code side by side, and the tests of the Groups tab must pass unchanged.

In step 8 every panel finishes redrawing before `Events` decides which game events to follow, as those answers come from what was drawn.

## Preservation and compatibility

- Saved settings keep their fields, format and version 17. Old versions upgrade as before, and newer ones are refused as before.
- Panels redraw when they do today, and no more often, step 8 included.
- Chat commands, key bindings and dialogs keep their names and behaviour.
- What LibTimsUtilities already has is used, not written again.

## Acceptance criteria

| ID | Required result | How it is proved |
|---|---|---|
| AC1 | In steps 1 to 6 every moved function is the same as before, apart from what the move itself needs, such as how it reaches a variable that was local to the old file. `PopulateSingleGroupPane` is the exception. | A script compares the text of every function before and after, and lists each difference. The review checks that list. |
| AC2 | All offline tests pass after every step, and none is dropped because of a move. | The whole suite, with the count of tests before and after. |
| AC3 | Upgrading old settings gives the same result, field by field. | `Compare-Upgrade.py` from #203 and `Test-RealFileMigration.py`, for steps 1, 2 and 7, and any other step that touches parts 1 to 4. |
| AC4 | Each part does only its own job. | The review checks the parts table against the files. |
| AC5 | After step 8 no data or background part calls a panel or window, apart from what "Which way calls may go" allows. Pairs within the same panel or window may remain, such as an editor tab and the window that holds it. | A count of the calls between files, before and after. Each pair that remains is listed with its reason. |
| AC6 | After step 8 every panel and window still redraws when it should, and no more often than today. Some redraw twice today, such as the progress bars when a currency limit changes. | An offline test for each pair that changed, written against the old code first, and a short check in the game. |
| AC7 | The addon loads and works after every step. | At every step an offline check loads all files in the order of the manifest. The existing in-game autotests run before the release. |

## Product decisions

All decided by Tim on 31/12/26.

| ID | Decision | Why |
|---|---|---|
| D1 | The parts, their jobs and the order above. | Each job gets one place, and the riskiest code, the settings upgrade, stands on its own. |
| D2 | Step 8 is included, last, for panels and windows only. | Each window looks after its own redrawing, and many ideas are waiting that add to the panels. It is the one step that could bring in a redraw bug. |
| D3 | One release, after step 8. An urgent fix or a finished feature can still go out between steps, with the steps done by then. | Players gain nothing they can see. |
| D4 | Steps 1 to 7 each go into Tim's own game after a clean review, without asking, with one line on what changed. Tim is asked first for step 8, and for the release. | He plays with each step before players get it. |

For D4: each step can go in while ESO is running, and Tim loads it with `/reloadui` (R133). One extra copy of the saved settings is made before step 1. If a step turns out faulty, the one before it is put back.

Chosen by Claude, and shown to Tim: `ItemTrackerPanel.lua` stays whole. Chosen by Claude, and not discussed: which issue holds which step, and how each criterion is proved.

## Before building

- #203 must be finished first. The line numbers and sizes here are from 1.11.3 (9d5d68b4), before it.
- Count the calls between files again, as #203 removes some.
- Look for other work under way in the same five files. It would clash with a move.
- If the code no longer fits this spec, it goes back to Tim.
- Tim accepted this spec on 31/12/26, which is the go for steps 1 to 8. D4 says when he is asked again.

## Feasibility notes

**Measured** on 9d5d68b4, leaving out the functions that #203 removes. A script read the calls from the text of the code, so a call through a name put together at run time is not seen.

- 33 pairs of files call each other both ways, and 25 of the 30 files are connected in one knot.
- Trying the division on those calls gave 32 pairs. The parts of `ItemDatabase` have 5 where the file has 11.
- No code was moved, so nothing is proved about loading or running.

**Know this first:**

- Some variables are local to a file and written by code that will be in different files. In `ItemDatabase`: `itemCountsCache`, `trackerContextRevision`, `invalidAutoCategoryProfiles`, `validatedAutoCategoryProfiles` and `validatedSavedRules`. A second copy of one of the last three would make a profile that failed its check count as good. In `BankTransfers`: the variables for the transfer in progress, such as `sharedTransferWork` and `groupTransfer`, and `lastItemTransferResult`. In `AutoCategoryIntegration`: `status`, `reconciling`, `pendingGeneration`, `contexts`, `resetProfile`, `ttcViewRules`, and perhaps `projectedOrders` and `pendingFullReconcile`. In `EditPanelGroupsTab`: the drafts and `selectedGroupName`.
- `RunWithIsolatedRuleState`, which tests use, replaces variables that will belong to parts 4, 7 and 8, so it needs a way into each.
- `SetRuleFlag` and `PrepareProfilePreferences` are second names set while `ItemDatabase` loads. Each stays in the file of its function, or loads after it.
- `SharedTransferIsActive` in `BankTransfers` can also end a transfer, so asking is not harmless.
- `AutoCategoryIntegration` wraps a list of functions by name at the end of the file, for timing and error handling. A call that went to the local function before must not start going through the wrapper, or the other way round.
- `ShowInitialSetup` and `InstallExternalHooks` are each defined twice in that file, the second time around the first. Step 7 makes each one function.
- The offline tests load addon files by name, also from old commits that have the old files. Some test code in `Tests/InFile` is added to the end of an addon file to reach its locals: `DiagnosticLog`, `EditPanelGroupsTab` and `ItemTrackerPanel`. `Compare-Upgrade.py` has its own list of files too.
- New files go into the addon's manifest, in an order where each file finds what it needs while it loads.

**Jobs that exist twice (step 7):** three become one.

- `GetSettingsProfile` and `GetAutoCategoryProfile` have the same body.
- `ShowInitialSetup` and `InstallExternalHooks` are each defined twice, as above.

`CopySavedValue` and `WarnMalformedPreference` look like doubles, but do different things, and stay.
