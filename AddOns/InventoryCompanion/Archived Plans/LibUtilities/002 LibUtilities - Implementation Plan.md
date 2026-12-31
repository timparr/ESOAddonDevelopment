# InventoryCompanion on LibTimsUtilities: implementation plan

Status: ACCEPTED by Tim on 31/12/26, built, reviewed without anything serious, passed the check in the game, and in `main` since 31/12/26. Released in InventoryCompanion 1.11.2 on 31/12/26. Replaces the draft of 17/12/26, whose text is in git.
Issue: timparr/Issues#2
Spec: [001](<001 LibUtilities - Specification.md>), accepted on 30/12/26 and changed on 31/12/26
Kind of build: quiet, decided by Tim on 31/12/26: existing code moves, and nothing changes in what it does
Owner: @Tim-P
Updated: 31/12/26

## Subtasks

Every subtask leaves the addon working with the library's branch `feature/shared-helpers`. Subtask 1 can start at once. The others wait for that branch to have the groups. The details are under [Implementation tasks](#implementation-tasks).

- [x] 1. The offline tests load the library's real source, and stop with a clear error without it. Tested by: runs with and without the library, on the installed addon and on the clone. Author tries it: no.
- [x] 2. The manifest requires the library, and `Core/Init.lua` registers with it. Tested by: offline tests of the registration and the load order. Author tries it: no.
- [x] 3. The overlap and clamp calculations and the escaping of "|" come from the library. Tested by: offline tests, old and new results compared. Author tries it: no.
- [x] 4. The icon picker comes from the library, and the addon's four picker files go. Tested by: offline tests with the library's real picker. Author tries it: the one check in the game, below.
- [x] 5. About 90 calls for messages, alerts and numbers go straight to the library, by the names in its groups. Only the interaction helpers are left in `Core/Utils.lua`. Tested by: offline tests, old and new messages compared, and a search that finds no other use of the old name. Author tries it: no.
- [x] 6. The changelog and the ESOUI description name the new requirement. The old generator of the texture bounds goes, and its guide moves to the library's `DevDocs` **(the generator and its guide are not in the spec)**. Tested by: the library's own generator tests, and reading. Author tries it: no.
- [x] 7. After the branch has joined `main`: the parts of the tests that only served the old code go. Tested by: offline tests on the installed addon. Author tries it: no.

**The second part,** once the library has the function from timparr/Issues#28: `Tracking/PanelLayout.lua` asks the library which place is open and keeps its own list of the four places, and `Core/Utils.lua` is deleted. It is planned, built and reviewed separately: [004](<004 LibUtilities Second Part - Implementation Plan.md>).

## What must stay true

- **Players notice nothing beyond the spec's list.** Messages, numbers and positions are compared between the old and the new code. Escape and the cursor key keep closing the icon picker, through a small change in the library.
- **Saved settings keep their fields, format and version.** `Constants.lua` doesn't change. In `Init.lua` and `ItemDatabase.lua` only the registration and the message and number calls change. The library gets a function that returns a yes or no, never the settings.
- **The addon is never released before the library version it requires is on ESOUI.** That is the next version, as 1.1.0 doesn't have the groups. Until then it is built and tested against the library's branch.
- **Only the new names are used,** the ones in the library's groups.
- **There is no fallback copy.** Without the library the game doesn't load the addon.
- **The timing code stays in the addon,** unchanged. So do the interaction helpers, until the second part.
- **The library isn't changed here,** and nothing is written to the installed addon's folder.
- **The offline tests pass for the installed addon too,** until the branch joins `main`.

## Scope Creep Check

Paths of the addon's code are in its own repo, InventoryCompanion.

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `Core/Utils.lua` | Messages, alerts, capture, formatting, interaction helpers | Everything but the interaction helpers is deleted | The shared code goes to the library | Yes: only the interaction helpers are left, until the second part |
| `Core/Init.lua` | Name, version, start-up, slash commands | Register with the library | Holds the addon's registration | Yes: one new responsibility |
| `InventoryCompanion.txt` | Identity, dependencies, load order | Require the library; remove the four picker files | A new required library | Yes: new dependency |
| `Tests/Run-RuleTests.py` | Runs the offline tests | Find and load the library | Reads a second addon's source | Yes: needs the library |

### No change in scope

| File | Planned changes |
|---|---|
| `Tracking/PanelLayout.lua` | Use the library's `Geometry.Intersects` and `Geometry.Clamp` and delete its own |
| `Banking/BankTransfers.lua`, `Banking/ItemTransfersPanel.lua`, `Core/FCOItemSaver.lua`, `Core/ScanPerformance.lua`, `Core/Settings.lua`, `Core/TamrielTradeCentre.lua`, `Core/Tests.lua`, `Tracking/EditPanelTabManager.lua`, `Tracking/ItemDatabase.lua`, `Tracking/ItemFilters.lua`, `Tracking/ItemTrackerPanel.lua`, `Tracking/TrackingSnapshot.lua` | Message, alert and number calls go to the library |
| `Tracking/AutoCategoryIntegration.lua`, `Tracking/EditPanelAutoCategoryTab.lua` | Use the library's `Text.EscapeEsoMarkup` |
| `Tracking/EditPanelGroupsTab.lua` | The same, with its message calls, and open and cancel the library's picker |
| `Tracking/CurrencyPanel.lua` | Use the library's `SetSummaryTexture`, and its message and number calls |
| `Project/Publishing/Source Documents/Changelog.bbcode`, `ReadMe-Header.bbcode`, and `ReadMe.bbcode` made from it | Name the new requirement |
| 18 files in `Tests`, `Tests/InGame` and `Tests/InFile` | Their stand-ins for messages and numbers replace the library's functions instead of the old ones |
| `Tests/Test-RealFileMigration.py` | Loads the library first |

### New and deleted source files

| File | What happens |
|---|---|
| `Tests/LibraryTests.lua` | New: registration, load order, messages, and the real picker opened as the addon opens it |
| `Tracking/IconPicker.lua`, `IconPicker.xml`, `IconPickerCatalog.lua`, `IconTextureBounds.lua` | Deleted: the library has them |
| `DevDocs/GenerateIconTextureBounds.py`, `Tests/IconTextureBoundsGeneratorTests.py` | Deleted: LibTimsUtilities has newer versions of both |
| `DevDocs/README.md` | Moved to LibTimsUtilities' `DevDocs`, with its paths corrected |
| `Tests/IconPickerTests.lua` | Kept for the installed addon until subtask 7, then deleted: LibTimsUtilities has the same tests |

### Shared-library reuse and extraction assessment

| Method/process | Library | Disposition |
|---|---|---|
| Messages, alerts, capture, `FormatBigNumber` | The same code, with the addon's registration first for messages | Reuse |
| `Intersects`, `Clamp` | The same sums, and they check their arguments | Reuse |
| Escaping "\|" | `EscapeEsoMarkup`, the same code | Reuse |
| Icon picker | The same code, apart from names, the arguments of `Open`, and a lock on the cursor | Reuse |
| Bank, store, fence and inventory detection | Not yet: timparr/Issues#28 adds it | Keep now, reuse in the second part |
| Timing | None that fits | Keep, as the spec says |

## Current implementation and prior art

Checked in the source on 30/12/26:

- The installed library doesn't have the groups yet. They come in its branch `feature/shared-helpers`, which has no commit of its own yet. The list of names is in the [library's specification](<../../../LibTimsUtilities/Archived Plans/SharedHelpers/001 SharedHelpers - Specification.md>).
- The library's messages, formatting, geometry and picker files are the same in 1.1.0 as in the installed library.
- The addon uses `this.Utils` in 96 places in 16 files, 54 of them in `BankTransfers.lua`. The tests use it in 18 files.
- The picker's catalogue and texture bounds are identical. The two generators differ only in names and paths, and the library's version also fixes a fault when no output path is given.
- No other installed addon uses InventoryCompanion's utilities or picker.
- `FormatTime`, `DebugMessage`, the large and medium alerts and `Utils.addon` have no callers.
- Offline tests: 611 of 611 pass on the clone, before any change.

### The icon picker and the cursor

This comes from reading the game's code (`ingamescenemanager.lua`). It hasn't been tried in the game.

- **Today:** Escape, the cursor key and walking each close the editor, and the picker with it.
- **With the library's picker:** it shows an invisible window that locks the cursor on. While that is shown, the game ignores Escape and the cursor key. Walking still closes both. The picker's own buttons work as before.
- **After the picker closes,** the cursor stays, because the Groups editor is a screen of its own and not the normal game view. InventoryCompanion's own `SetGameCameraUIMode` calls need no change.
- The spec expected the opposite: that the picker would close when the player goes back to moving the camera.
- **Decided by Tim on 31/12/26:** both keys keep working as they do today, through a change in the library's next version. The likely change is to register that window without the lock. By the game's code the cursor should still survive the colour window, which is why the lock was added. The library's build makes the change, and the check in the game covers both.

## Technical options and decisions

| ID | Alternatives and trade-offs | Choice and why |
|---|---|---|
| D1 | Call the library directly, or keep `this.Utils` as a thin layer that adds the registration | Directly, by the names in the library's groups, decided by Tim on 31/12/26. Only the interaction helpers stay under `this.Utils`, until the second part. |
| D2 | How the tests serve the old and the new code until the branch joins `main` | The tests replace the library's functions only. For an addon that still has the old `Core/Utils.lua`, `Run-RuleTests.py` puts a stand-in there that passes calls on to the library. It is one small piece, and subtask 7 deletes it. |
| D3 | How the debug setting is read | `this.accountWide.debugEnabled == true`, when the library asks. The library insists on a yes or no, and this gives one even if the saved file was edited by hand. The AutoCategory code reads it the same way. |
| D4 | Speed of the library's `Intersects` | Accept. It took 0.56 instead of 0.10 microseconds per call on this PC, outside the game. It runs when a panel or window has moved or changed size, not on every update. |

## SavedVariables changes and migration

None. No field, format or version changes, so nothing is migrated.

## Data, compatibility, and failure contracts

- A missing or too old library: the game doesn't load InventoryCompanion, and shows the missing dependency in its addon list.
- A function missing from the library: an error at the first use, with no guard, as `AGENTS.md` asks.

## Implementation tasks

### Task 1: The offline tests load the library

- Depends on: nothing. Spec: AC5.
- `Run-RuleTests.py`: a new option `--library-root`. By default the folder comes from the LibTimsUtilities release profile, as the addon's own does. Until the library's branch is installed, the runs name its clone, `C:\git\LibTimsUtilities-helpers`. A folder without the library's manifest or files stops the run with an error that names it.
- A helper makes each Lua runtime and loads the library's real source. It takes the files and their order from the library's manifest, so that new files are found without a change here. The library's start-up file, its own tests and the picker's files load only where there are stand-ins for what they need.
- `Test-RealFileMigration.py` loads the same files before the addon's files.
- Verification: 611 of 611 on the installed addon and on the clone; a run with an empty folder fails with the error.

### Task 2: Registration

- Depends on: 1. Spec: AC1.
- `InventoryCompanion.txt`: add `LibTimsUtilities>=10200` to `DependsOn`, for version 1.2.0. Tim settled that number on 31/12/26. It stands only in the manifest. The library's branch still says 1.1.1, so its manifest has to change before the check in the game.
- `Core/Init.lua`: when the file loads, `InventoryCompanion.LibraryRegistration = LibTimsUtilities.RegisterAddon(InventoryCompanion.DisplayName, <debug function>)`. It is the first file to load, so the registration exists before anything uses it.
- `Tests/LibraryTests.lua`: the registered name; the order in the manifest; the debug setting read at the moment it is needed; every interaction result.

### Task 3: Calculations and escaping

- Depends on: 2. Spec: AC2, AC3.
- `PanelLayout.lua`: local names `Intersects` and `Clamp` point at `LibTimsUtilities.Geometry`, so the 15 calls don't change.
- The three files that escape "|" call `LibTimsUtilities.Text.EscapeEsoMarkup`. It returns a count as well, as the code does now. Each place that would pass the count on is checked.
- Verification: the panel, group editor and AutoCategory tests; old and new results compared on made-up rectangles.

### Task 4: Icon picker

- Depends on: 2. Spec: AC3, AC7.
- `EditPanelGroupsTab.lua`: `LibTimsUtilities.IconPicker.Open(InventoryCompanion_GroupsWindow, "Select Group Icon", ...)` with the same icon, colour and two callbacks; the two `Cancel` calls.
- `CurrencyPanel.lua`: `LibTimsUtilities.IconPicker.SetSummaryTexture`.
- Delete the four picker files and their manifest lines.
- Tests: the stand-in picker checks the window and title it is given. `LibraryTests.lua` opens the library's real picker the way the addon does, and chooses, resets, cancels and closes the editor.

### Task 5: Messages, alerts and numbers

- Depends on: 2. Spec: AC2, AC3, AC4.
- Only the calls change, not what they say or when:
  - `UserMessage`, `UserError` and `UserWarning` become `LibTimsUtilities.Messages.<name>(this.LibraryRegistration, ...)`;
  - `ShowAlertSmall` becomes `LibTimsUtilities.Messages.ShowAlertSmall(...)`;
  - `FormatBigNumber` becomes `LibTimsUtilities.Text.FormatBigNumber(...)`;
  - `this.Utils.DisplayName()` in `Settings.lua` becomes `this.DisplayName`, which is the same text.
- `BankTransfers.lua` checks twice whether `this.Utils` and its function exist before a debug message. They always do, so only the check of the debug setting stays.
- `Core/Utils.lua` keeps only `Enums.Interaction`, `GetActiveInteraction` and `IsItemInteractionActive`, unchanged. The unused code and the header that says to copy the file into other addons go.
- The stand-ins in the tests change in the same subtask, as D2 says. The private in-game tests then need the new code, so until the branch joins `main` they no longer work with the installed addon.
- Verification: the same series of messages through the old and the new code gives the same chat and alerts; numbers differ only as the library's number fix says; the full offline run on both; a search for `Utils`, in any form, that finds only the library's own name, the interaction helpers and their one caller in `PanelLayout.lua`.

### Task 6: Texts and the generator

- Depends on: 4. Spec: AC3, and point 1 of "What it does".
- The changelog, under `[current version]`: the new requirement. The ESOUI description: LibTimsUtilities in "Required libraries", with its link. The exact wording is shown with this subtask.
- Move the guide and delete the generator and its tests, as listed above.

### Task 7: Tidy the tests

- Depends on: the branch having joined `main`.
- Delete `Tests/IconPickerTests.lua`, the stand-in for the old `Core/Utils.lua`, and what else only served the old code.

## The one check in the game

After subtask 6, in one place, about five steps: the addon loads without an error; `/ictest` passes; choose an icon and a colour for a group; reset the colour and cancel; the cursor stays after choosing a colour; then Escape, the cursor key and walking with the picker open. When walking, look at when the cursor goes: by the game's code that is now probably when the editor has finished fading out, not when it starts.

The game runs the installed folders, so the new code of both InventoryCompanion and the library has to go there for this and come back out afterwards. Decided by Tim on 31/12/26: the coordinator switches both installed folders to their branches together, after Tim's go for that moment. If the check is fine, both branches join `main`.

## Verification and acceptance mapping

| Spec criterion | Task | Test | Expected result | Actual result |
|---|---|---|---|---|
| AC1 | 2 | `LibraryTests.lua`; loading in the game | Registered as "Inventory Companion" before any use | Passed, offline and in the game |
| AC2 | 3, 5 | Old and new compared; full offline run; the game | The same messages and positions, and numbers as the library's fix says | Offline: passed. Game: the automatic tests passed |
| AC3 | 3, 4, 5 | Search of the package; the manifest | No copy left; the library is required | Passed |
| AC4 | 2 | `LibraryTests.lua` and the panel tests | With a gamepad, the tracker shows at the same places | Passed |
| AC5 | 1 | A run with the library and one without | Passes; stops with a clear error | Passed |
| AC6 | 2-5 | Both versions load the same made-up saved file, and the results are compared; reading the diff | No difference | Passed |
| AC7 | 4 | `LibraryTests.lua`; the game | Choose, reset and cancel work; Escape, the cursor key and walking close the picker and the editor | Passed, offline and in the game |

Offline tests can't prove that the game loads the library first, what the picker looks like, or how the cursor behaves.

## Implementation record and deviations

- **Subtask 1:** the library's part is in a file of its own, `Tests/library_source.py`, which both test scripts use. It leaves out the library's `OldNames.lua`, so a test fails when the addon uses an old name. 611 of 611 pass on the installed addon and on the clone, with the installed library and with its branch. An empty and an incomplete library folder each stop the run with an error that names the folder.
- **Subtask 2:** the number 10200 in the manifest is final: Tim decided on 31/12/26 that the library's next version is 1.2.0.
- **Subtask 4:** closing the Groups window now cancels the picker only when InventoryCompanion opened it. The picker is shared, so the old code would have closed another addon's too. The check of the settings version went with it: only InventoryCompanion's own picker sets that mark.
- **Subtask 5:** 91 calls changed. Undoing the edits by script gives back the old code exactly, apart from the two checks in `BankTransfers.lua` and the name in `Settings.lua`. `Core/Utils.lua` holds only the detection. The old Utils table of the installed addon is replaced in the tests by `OldUtils()` in `Run-RuleTests.py`, until subtask 7.
- **Subtask 7:** `IconPickerTests.lua`, `OldUtils()`, both branches in `Run-RuleTests.py`, and the lines for the old addon in the tests are gone. So are three tests in `LibraryTests.lua` that compared the library with the addon's old code from git: messages, numbers, and overlap and clamp. The library has tests of its own for these. All other tests are the same: 615, 3 fewer. `Test-RealFileMigration.py` keeps its line for `Core/Utils.lua`, as old releases have that file.
- **Subtask 6:** the changelog and the description aren't written yet. The proposed wording went to the coordinator, who shows it to Tim: those texts change only when Tim saves them. The guide and the generator are done.
- **Tests on 31/12/26,** with the library's commit 34810fc: 611 of 611 on the installed addon, 605 of 605 on the clone. The clone has 14 picker tests fewer, as LibTimsUtilities has them, and 8 new ones.
- **Saved settings:** both versions converted the same made-up file, with schema 16 data, to the same 97 values.
- **The check in the game on 31/12/26:** passed. The gamepad step passed at the second try, after a mend: [004](<004 LibUtilities Second Part - Implementation Plan.md>).

## Review rounds

- **Round 1, 31/12/26,** of 1d62cb1 against the library's 34810fc: nothing serious. Two small findings, both mended:
  1. InventoryCompanion marked the shared picker as its own before it had opened. If another addon had it open, choosing another group or closing the editor cancelled that addon's picker. The mark now comes after the opening, and the test of the real picker covers it.
  2. The tests didn't notice a message call without the right registration. `Run-RuleTests.py` now checks every such call in the addon's source.
