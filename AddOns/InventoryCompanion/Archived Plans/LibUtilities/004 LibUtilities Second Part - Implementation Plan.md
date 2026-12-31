# InventoryCompanion on LibTimsUtilities, second part: implementation plan

Status: CHECKED by the coordinator on 31/12/26. Built, reviewed without anything serious, passed the check in the game, and in `main` since 31/12/26, at 4f329e8b. Released in InventoryCompanion 1.11.2 on 31/12/26.
Issues: timparr/Issues#2, and the release check's four findings in a comment on timparr/Issues#203
Spec: [001](<001 LibUtilities - Specification.md>), changed on 31/12/26 for this part
First part: [002](<002 LibUtilities - Implementation Plan.md>), built and reviewed
The library's functions: [its plan](<../../../LibTimsUtilities/Archived Plans/SharedHelpers/002 SharedHelpers - Implementation Plan.md>), "The new functions"
Kind of build: quiet, decided by Tim on 31/12/26
Owner: @Tim-P
Updated: 31/12/26

Code: clone `C:\git\InventoryCompanion-library`, branch `feature/lib-utilities`, from e4fe8f7a. Library: branch `feature/shared-helpers`, 211945d, reviewed without anything serious on 31/12/26.

## Subtasks

Each leaves the addon working with the library's branch. Each is tested offline on the clone and on the installed addon, and Tim tries none of them before the one check in the game.

- [x] 1. The open place comes from the library, and `Core/Utils.lua` goes. Files: `Tracking/PanelLayout.lua`, `Core/Utils.lua`, `InventoryCompanion.txt`.
- [x] 2. Comparing, cleaning and shortening. Files: `Tracking/ItemDatabase.lua`, `Tracking/EditPanelTabManager.lua`, `Core/ScanPerformance.lua`, `Tracking/EditPanelGroupsTab.lua`, `Tracking/ItemTrackerPanel.lua`.
- [x] 3. Matching with wildcards. Files: `Tracking/ItemDatabase.lua`, `Tracking/AutoCategoryIntegration.lua`, `Core/ScanPerformance.lua`.
- [x] 4. Moving selected entries. Files: `Tracking/ItemDatabase.lua`, `Tracking/AutoCategoryIntegration.lua`, `Tracking/EditPanelAutoCategoryTab.lua`, `Tracking/EditPanelCurrenciesTab.lua`.
- [x] 5. Snapping a panel. File: `Tracking/PanelLayout.lua`.
- [x] 6. The refresh queue. File: `Core/Events.lua`.
- [x] 7. The confirmation windows. Files: `Core/Settings.lua`, `Tracking/EditPanelGroupsTab.lua`, `Tracking/AutoCategoryIntegration.lua`.
- [x] 8. The release check's findings. Files: `Tracking/AutoCategoryIntegration.lua`, `Tracking/ItemDatabase.lua`, `Core/ScanPerformance.lua`.
- [x] 9. The proposed wording for the changelog and the ESOUI description, with a line about the gamepad. It goes to the coordinator, and no file changes until Tim saves it.
- [x] 10. With a gamepad, the tracker stands in the free middle. File: `Tracking/PanelLayout.lua`.

## What must stay true

- **With keyboard and mouse the panels show and hide as before.** With a gamepad only the tracker changes, as the spec says.
- **Every window has the same title, text, buttons and actions,** and opens with the same call as now.
- **Saved settings keep their fields, format and version.** Saved group names come out the same for any typed text.
- **Groups match the same items,** in the tracker, in AutoCategory and in transfers.
- **Panels land in the same places,** and a panel that doesn't move isn't placed again.
- **No copy is left** of the code that the library has, and no old library name is used. There is no fallback.
- **The library isn't changed here,** and nothing is written to the installed addon's folder.
- **The offline tests pass for the installed addon too,** with the library's branch, until this branch joins `main`.
- **Nothing a player sees changes through subtask 8.** What would is left out, and is under "For Tim".

## For Tim, through the coordinator

**Some changes to a group don't refresh the lists that AutoCategory sorts.** This came out of looking into `forceRefreshContexts`.

- That name was never set, in any commit since the line came in on 02/11/26 (1c2d31d2). So the line itself is a leftover. The callers that need a refresh set `forceRefresh` on the plan themselves.
- But some changes that need a refresh don't ask for one. An offline test of the present code counted the refreshes after each change:

| Change | Refreshes |
|---|---|
| Editing a group's patterns | 7, one for each inventory |
| Undoing that edit | 0 |
| Editing patterns, and changing a display setting within 0.1 seconds | 0 |
| Resetting the patterns of a built-in group | 0 |
| Another profile with the same groups and other patterns | 0 |

- **What a player would see,** by reading AutoCategory 4.7.2: items in an open list stay under their old category until the list is next sorted or updated. This hasn't been seen in the game.
- **Mending it changes what a player sees,** so it isn't part of this plan. It is a fault of its own, and is in the released version too. The mend is probably small: ask for a refresh in these cases. It is timparr/Issues#215 now.

## Tasks

### Task 1: the open place

- `PanelLayout.lua` gets a list of the four places, `Bank`, `Store`, `Fence` and `Inventory` of `LibTimsUtilities.Interactions`. `UpdateVisibility` looks up `GetActive()` in it. An answer that isn't in the list, now or later, counts as no.
- It still asks only with a gamepad, and only for the tracker.
- `Core/Utils.lua` and its manifest line go. That also ends the third finding, `ZO_StoreDefaultDialog`.
- Tests: with a gamepad and the compass hidden, the tracker shows for each of the four answers, and not for nil or an unknown answer. With the library's real `GetActive` and stand-ins for the game: it shows at the gamepad inventory, and not at a stable, a house preview or a guild bank. With the keyboard, `GetActive` isn't called.
- The present test in `LibraryTests.lua` that compares old and new detection goes, as they now differ on purpose.

### Task 2: comparing, cleaning and shortening

- The six calls of `this.SavedValuesEqual` in the addon become `LibTimsUtilities.ValuesEqual`, and the function goes.
- `SanitizeGroupName` goes. Its one caller uses `Text.EscapeEsoMarkup(Text.Clean(text))`, and takes only the first of the two values that come back.
- `GetUtf8Prefix` goes, for `Text.Shorten`. `GetUtf8Length` stays, as the library has nothing for it.
- The searches and commands that only trim spaces stay: they don't remove control characters, so `Text.Clean` isn't the same.

### Task 3: wildcards

- `CompilePatterns` goes. The two calls for a group's patterns, and the one in `ItemMatchesRule`, use `Text.PrepareWildcards`.
- The two loops in `ItemMatchesCompiledRule` and the match in `ItemMatchesRule` use `Text.MatchesWildcards`.
- What `PrepareWildcards` returns is only for the library. So places that write a prepared list by hand call it too: "Other" in `AutoCategoryIntegration.lua` with `{ "*" }`, and the empty lists there and in `ScanPerformance.lua` with `{}`.
- The fields `compiledPatterns` and `compiledExcludedPatterns` keep their names.
- **Speed:** this runs for every item and group. The library lowers the name again and is called even for an empty list. The old and the new matching are timed offline over the same made-up inventory, and the result goes in the record. If a whole scan gets more than 10% slower, I tell the coordinator before going on.

### Task 4: moving

- `this.GetMovedSequence` and its pass-through in `AutoCategoryIntegration.lua` go. The callers use `LibTimsUtilities.MoveSelected` with the same arguments.
- The library also accepts other numbers of places. The buttons still give only 1, 5, 10, "top" and "bottom".

### Task 5: snapping

- `SnapDrop` keeps what is the addon's: which panels and areas count, and leaving the panel alone when the place has changed. The sums go, for `Geometry.SnapPanel` with `SNAP_DISTANCE` and `SNAP_GAP`.
- The library gets only rectangles, so it can't tell which one is the panel that is moved. `SnapDrop` therefore leaves that panel out of both lists, as the present code does. Otherwise Quick Transfers, which is an obstacle itself at a bank, would no longer snap there.
- Its two callers compare the result with the dropped position to see whether to place the panel. So when `x` and `y` are the same, `SnapDrop` returns the table that it got.
- Tests: the present snapping tests, one that a panel which stays isn't placed again, and one that drops Quick Transfers near another panel at a bank and expects it to snap. That last one must fail when the moved panel is left in the list; I try that once.

### Task 6: the refresh queue

- `Core/Events.lua` makes one queue, `LibTimsUtilities.CreateRefreshQueue(500)`. The six requests lose their "500", and swap the order of their arguments where needed. The pruning becomes `DropUnneeded()`. The addon's own queue goes.
- The other delays in the addon stay. They do something else, such as waiting for a transfer.

### Task 7: the windows

17 windows move to `RegisterConfirmation`, with the names they have now:

| File | Windows |
|---|---|
| `Settings.lua`, 12 | Four for Tamriel Trade Centre; copying a profile; six for FCO ItemSaver; clearing the diagnostic log |
| `EditPanelGroupsTab.lua`, 2 | Deleting and resetting a group. Both buttons bring the cursor back, as now, so these two give `onDecline` |
| `AutoCategoryIntegration.lua`, 3 | Repair, reset and test data |

- Two stay: stowing in the craft bag, which can wait in the game's queue, and the AutoCategory set-up, which has choices to tick.
- Windows that say "No" give it as `declineText`. The others get the game's "Cancel" from the library, as now.
- The actions get the data instead of the game's dialog. `DoResetGroup` also accepts a plain name instead of a table. No caller uses that, so it goes, and the check for a missing group stays.
- Proof: the files from before and after are loaded with the same stand-in for the game, and all 19 definitions are compared: title, text with made-up data, button names, and which action each button runs with which data. That comparison is made once and its result goes in the record. The present tests of the windows stay.

### Task 8: the findings of the release check

1. **`forceRefreshContexts`:** the field goes from `BuildPlans`. It was always nil or false, so nothing changes. The fault found on the way is under "For Tim".
2. **`candidateSavedRules` in `InvalidateRuleCache`:** the condition was always true, so only `cacheInvalid = true` stays.
3. **`ZO_StoreDefaultDialog`:** gone with subtask 1.
4. **The measuring commands:** `/icfilterperf` is the only one that listens. It now registers the slot event once for each bag that it measures, with the game's bag filter, and stops listening to each one at the end. A change in another bag, such as a guild bank, no longer stops the measurement. The event for a full update stays without a filter, as it isn't about one bag.

Tests: one listener with a filter for each measured bag, with and without ESO Plus, and none left after the end, a stop or a failure.

### Task 9: the wording

The proposal from the first part, plus this line in the changelog: "With a gamepad, the item tracker now stays visible in the inventory. It no longer stays visible at a stable or while you preview a house."

### Task 10: the tracker beside the gamepad's lists

- `ResolveContext` gives an answer of its own for the four places with a gamepad. It is never used to read or save a position. For all other panels it counts as the normal layout.
- The free middle runs from the right edge of quadrant 2 to the left edge of quadrant 4, down to the keybind strip. It is worked out each time from the game's constants and the size of the screen, whether or not the details and the comparison are open.
- The tracker is centred there, at its own height, or higher if the strip requires that. Without 5 units free on both sides, or if it is too high, it is hidden.
- `UpdateVisibility` places it, so that a tracker that has just grown is placed or hidden at once.
- A drag there ends in the middle again, and saves nothing.
- `PlaceDisplaced` isn't used: it always finds some place, if need be on top of something.

## The tests until the branch joins `main`

This no longer applies: the branch is in `main`, and subtask 7 of the first part has taken out what served the old code.

- Tests that call a function that goes, such as `this.SavedValuesEqual`, call the library's instead. That works for both versions of the addon, as both runs load the library. From now on the installed addon also needs `--library-root` with the library's branch.
- `Run-RuleTests.py` looks whether `Core/Utils.lua` is there before it reads it. `Test-RealFileMigration.py` leaves it out when it isn't.
- `PanelLayoutTests.lua` puts its stand-in at `Interactions.GetActive`, and in `Core/Utils.lua` too while the addon has one.
- `ScanPerformanceTests.lua` gets a stand-in for the bag filter.
- The old copies in `Tests/Fixtures` stay: they are there to be old.
- The tests in `Tests/InGame` change in the same way, so they need the new addon and library.
- The library has compared its helpers with InventoryCompanion's code over thousands of made-up cases. That isn't repeated here.
- What only serves the old code goes with subtask 7 of the first part.

## Scope

| File | Changed scope |
|---|---|
| `Core/Utils.lua` | Deleted |
| `Core/Events.lua` | Loses the queue, which wasn't about events |
| `Tracking/ItemDatabase.lua` | Loses comparing, moving and preparing patterns |
| `Tracking/PanelLayout.lua` | Gains the list of places that count for the tracker; loses the sums for snapping |
| All others | None |

**Not in the spec, and marked so that Tim can turn it down:** the plain name in `DoResetGroup` goes.

## How each result is proved

| Spec | Subtask | Proof |
|---|---|---|
| AC3 | 1 to 7 | A search for the old names finds nothing in the addon |
| AC4 | 1 | Offline tests; with a gamepad in the game |
| AC6 | all | Reading the diff; both versions convert the same made-up saved file to the same values |
| AC8 | 2 to 7 | Offline tests, the comparison of the windows and the timing; a window in the game |
| AC9 | 8 | Offline tests; the release check no longer reports the four |

## The one check in the game

It is the one in the first part's plan, with two steps more:

- With a gamepad, open the inventory, and look whether the tracker covers part of it.
- Delete a made-up group: the window looks as before, "Cancel" leaves the group alone, and the cursor stays.

The library's own plan asks for a look at a fence and a merchant. With a gamepad, the tracker shows at both.

## Implementation record and deviations

Before the first change, on 31/12/26, with the library's 211945d: 605 of 605 on the clone.
- **Subtask 1:** built. The two gamepad tests run only for the new code. The migration test leaves out the deleted file only for the present addon, as the releases that it compares with have it. Two new snapping tests pass with the code from before subtask 5 too. The library is at 1.2.0 (71142c6) from here on.
- **Subtask 2:** built as planned.
- **Subtask 4:** built as planned.
- **Subtask 5:** built as planned. With the moved panel left in the list, the new test at a bank fails, and so does the present one for shared snapping. The obstacles are still collected first, because that can move Quick Transfers.
- **Subtask 6:** built as planned.
- **Subtask 3:** matching with the library's functions alone made a whole scan of 600 made-up items 16 to 74% slower. Three things mend that. The library now remembers the last name (aa0b35f). The addon skips the call when a group has no patterns. And `TrackingSnapshot.lua`, which isn't in the subtask's list, now checks one item against every group, instead of one group against every item. The scan is now faster than before the move: 4.0 instead of 4.5 ms with 10 groups of 3 patterns, 10.75 instead of 13.0 with 30 groups of 3, 18.75 instead of 21.75 with 30 groups of 8, and 5.0 instead of 12.5 with 60 groups without patterns. Both found the same matches. Measured outside the game.
- **Subtask 7:** built as planned. All 19 windows, before and after, were built with the same stand-in for the game and compared: titles, texts, buttons, and what each button calls with three sets of made-up data. No difference.
- **Subtask 8:** built as planned. The release check, run on the clone, passes with nothing to accept.
- **Subtask 9:** the proposed wording went to the coordinator. No file is written.
- **Tests on 31/12/26,** with the library's aa0b35f: 609 of 609 on the clone, 616 of 616 on the installed addon. The clone has the same tests, except the 14 of the old icon picker, plus 7 of its own for the library.
- **Saved settings:** the installed addon and the clone converted the same made-up file, with schema 16 data, to the same 97 values.
- **Mends after the review (7f7ea5e1):** a leftover copy of the library's comparison in `BankTransfers.lua` and a needless nil check in `PanelLayout.lua` are gone. Tests were added for the buttons of the group, TTC, profile-copy and diagnostic-log windows, a typed group name, the checkpoint for each group in the scan, changed currency limits, and Quick Transfers staying where it is dropped. Each was seen to fail with the code broken in a copy. With the library's aa0b35f: 611 of 611 on the clone, 618 of 618 on the installed addon. The release check passes.
- **The check in the game on 31/12/26:** 108 of 108 automatic tests, and steps 1 to 6 passed. Step 7 failed: with the gamepad screens the tracker, at 242,71 to 582,154, covered the item list, at 56,54 to 526,955. Tim decided the mend, which is subtask 10.
- **Subtask 10:** built as planned. `ResetPanelPosition`, which nothing in the addon calls, puts the tracker at its own place until the next update, a tenth of a second later. Six new tests, and the two older gamepad tests now go through `UpdateContext`. The code was broken in 14 ways in copies, and each time a test failed. With the library's aa0b35f: 617 of 617 on the clone. The release check passes.
- **The gamepad step again, on 31/12/26:** passed, with 108 of 108 automatic tests. With 1920 by 1080 the tracker stood at 1030,71 to 1370,154, clear of the list, which ends at 526, and of an item's details, 536 to 1006. Afterwards it was back at 242,71, and the saved position hadn't changed.
- **Not seen in the game:** the comparison on the right, which was hidden when the walkthrough measured; a bank, a merchant and a fence with a gamepad, and a screen that is too narrow. These are covered offline.

## Review rounds

1. On 31/12/26, at 0b5184cc and 2d879f6: nothing serious. It suggested the small mends in the record above.
2. On 31/12/26, at 4f329e8b (subtask 10): nothing serious. It asked for two tests, that a hidden tracker keeps being updated and that a redraw leaves its place to the layout. Both were seen to fail with the code broken in a copy: 618 of 618 on the clone.
