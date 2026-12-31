# LibTimsUtilities, groups, nine shared helpers and the number fix: implementation plan

Status: ACCEPTED by Tim on 31/12/26. Built on 31/12/26, reviewed on 31/12/26 with nothing serious left, and checked in the game on 31/12/26, as far as "In the game" below says. The branch is in `main`. The documents are archived after the release. Subtask 6, the icon picker, came later. So did subtasks 8 to 12, the four helpers that Tim added on 31/12/26: the plan for them was CHECKED by the coordinator on 31/12/26.
Issues: timparr/Issues#28 (the helpers) and timparr/Issues#200 (the number fix)
Spec: [001 SharedHelpers - Specification.md](<001 SharedHelpers - Specification.md>)
Build: interactive up to subtask 1, and quiet from then on, as Tim decided on 31/12/26. Code in the library's repo, branch `feature/shared-helpers`; tests and this plan in this repo.
Owner: @Tim-P
Updated: 31/12/26

## Subtasks

- [x] 1. The groups `Messages`, `Text` and `Geometry`, with the old names in one small file. The test runner learns to tell the new library from the installed one. Tested by: offline tests of the library, QuestBlocker and the Test Project. Author tries it: no.
- [x] 2. Cleaning, shortening and comparing: `Text.Clean`, `Text.Shorten` and `ValuesEqual`. Tested by: offline tests against InventoryCompanion's present functions. Author tries it: no.
- [x] 3. The number fix in `FormatBigNumber`, with the library's in-game test. Tested by: offline tests, old and new results compared. Author tries it: no.
- [x] 4. The confirmation window: `RegisterConfirmation`. Tested by: offline tests with a stand-in for the game's dialogs. Author tries it: not now; one look when InventoryCompanion uses it.
- [x] 5. Which place is open: `Interactions.GetActive`. Tested by: offline tests with a stand-in for the game's scenes and events. Author tries it: not now; a fence and a merchant, in the same check as the window.
- [x] 6. Escape and the cursor key close the icon picker. Built next, as InventoryCompanion's move waits for it. Tested by: offline tests with a closer stand-in for the game. Author tries it: not now; in the same check as the window.
- [x] 7. The changelog, and one line on the groups and new helpers in the readme **(the readme line is not in the spec)**. Tested by: reading. Author tries it: no.
- [x] 8. Combining delayed refreshes: `CreateRefreshQueue`. Tested by: offline tests against InventoryCompanion's queue, with a stand-in for the game's delays. Author tries it: no.
- [x] 9. Matching with wildcards: `Text.PrepareWildcards` and `Text.MatchesWildcards`. Tested by: offline tests against InventoryCompanion's matching. Author tries it: no.
- [x] 10. Moving selected entries: `MoveSelected`. Tested by: offline tests against InventoryCompanion's function. Author tries it: no.
- [x] 11. Snapping a panel: `Geometry.SnapPanel`. Tested by: offline tests against InventoryCompanion's function. Author tries it: no.
- [x] 12. The changelog and the readmes for these four. Tested by: reading. Tim saves the ESOUI texts.

When subtask 1 is committed, and again after subtask 6, "InventoryCompanion library move build" and the coordinator hear which commit it is.

## The new functions

| Function | What it does |
|---|---|
| `Text.Clean(text)` | Returns the text without spaces at both ends and without control characters. |
| `Text.Shorten(text, characterCount)` | Returns at most that many characters from the start. It adds no "...". |
| `ValuesEqual(left, right)` | Returns true or false; looks inside nested tables. |
| `RegisterConfirmation(name, options)` | Registers a confirmation window with the game under that name. |
| `Interactions.GetActive()` | Returns `Interactions.Bank`, `.Store`, `.Fence` or `.Inventory`, or nil. |
| `CreateRefreshQueue(delayMs)` | Returns a queue that waits that long before it runs what was asked for. |
| `queue.Request(name, run, stillNeeded)` | Asks for a refresh. `run` does it, and `stillNeeded` returns whether it is still needed when the time is up. |
| `queue.DropUnneeded()` | Drops what is no longer needed, and stops the wait when nothing is left. |
| `Text.PrepareWildcards(patterns)` | Prepares a list of patterns, and leaves out the empty ones. What comes back is only for the next function. |
| `Text.MatchesWildcards(text, prepared)` | Returns whether the text fits at least one of the prepared patterns. |
| `MoveSelected(entries, selected, movement)` | Returns a new list, and whether anything changed. `selected` holds `[entry] = true`. `movement` is "top", "bottom" or a whole number: below zero is up. |
| `Geometry.SnapPanel(dropped, options)` | Returns `x, y`, where the panel should land. Both are those of `dropped` when it should stay. |

The groups for the present functions are in the spec, under "The groups". New helpers have no old name.

The options of `RegisterConfirmation`:

| Option | Needed | Meaning |
|---|---|---|
| `title` | yes | Text, or one of the game's string IDs. |
| `text` | yes | Text, a string ID, or a function that gets the data and returns the text when the window opens. |
| `confirmText` | yes | The name of the button that does it. |
| `onConfirm` | yes | A function that gets the data. |
| `declineText` | no | The other button's name. Without it, the game's own "Cancel". |
| `onDecline` | no | A function that gets the data. Without it, the button only closes the window. |

The options of `Geometry.SnapPanel`, all needed: `panels` and `keepFree`, two lists of rectangles that may be empty; `screenWidth` and `screenHeight`; `distance`, within which it snaps; `gap`, which it leaves between panels. The panel that is dropped is in neither list. Rectangles have `x`, `y`, `width` and `height`, as in the rest of `Geometry`.

The addon opens the confirmation window with the game's own call, as it does now: `ZO_Dialogs_ShowDialog(name, data)`, or `ZO_Dialogs_ShowPlatformDialog(name, data)`.

## What must stay true

- **Addons that use 1.1.0 work unchanged.** The 16 functions that move into a group keep their old name, which is the same function. `RegisterAddon`, `DisplayName`, `CreateTimer`, `IconPicker` and the test functions stay where they are. No existing function changes except `FormatBigNumber`, and the picker's two keys. `EscapeEsoMarkup` keeps returning its second value, the count.
- **Saved group names stay as they are.** `Text.Clean` followed by `EscapeEsoMarkup` equals `SanitizeGroupName` for any text.
- **The windows look and read as before.** The library only fills in the game's dialog definition. The addon still opens it, so keyboard and gamepad stay as each addon has them.
- **The library's saved data doesn't change,** and loading it shows nothing. All it starts is listening for `EVENT_OPEN_FENCE` and `EVENT_CLOSE_STORE`.
- **The installed library was left alone until the branch joined `main`.** The version is 1.2.0, as Tim agreed on 31/12/26.

## Decisions

| ID | Question | Choice and why |
|---|---|---|
| D1 | Does the library also open the window? | No. Most of the addons' windows open with `ZO_Dialogs_ShowDialog`, one with `ZO_Dialogs_ShowPlatformDialog`, and they look different with a gamepad. One opening function in the library would change one or the other. |
| D2 | What do the actions get? | The data, not the game's dialog object. None of the windows that fit needs more. |
| D3 | When does `onDecline` run? | When the player uses the decline button, by mouse or its key. If the window closes in another way, nothing runs, as with InventoryCompanion's two group windows now. |
| D4 | In which order does `Text.Clean` work? | Ends first, then control characters, as `SanitizeGroupName` does. So a space that sits behind a control character at an end stays. The other order would give different names in that rare case. |
| D5 | Where does the code go? | The text functions in `Formatting.lua`; `ValuesEqual` in a new `Tables.lua`; the window in a new `Dialogs.lua`; the open place in a new `Interactions.lua`; the old names in a new `OldNames.lua`. The groups are made in the files that hold their functions now. |
| D6 | Wrong arguments | A missing or wrong required argument is an error at once, as `AGENTS.md` asks and `Geometry.lua` does. |
| D7 | Is the guild bank an answer of its own? | Not now: it gives nil. No addon would use it, and it can be added later without breaking anyone. |
| D8 | What counts as a bank? | Whatever the game's `IsBankOpen` says, except a guild bank. By the game's code that includes a house bank, and almost certainly the furniture vault, as in InventoryCompanion now. |
| D9 | What counts as a store? | The store window, while the game says that the player is dealing with a merchant. With a gamepad the stable uses the same window: it gives nil, as it does with the keyboard. |
| D10 | Does the library use its own old names? | No. Its own code and in-game tests use the new names, so `OldNames.lua` can go one day without touching anything else. |
| D11 | How do Escape and the cursor key work again in the picker? | Its invisible window stays, but no longer locks the cursor. The game keeps the cursor on as long as such a window is counted as open, with or without the lock. |

| D12 | Who sets the waiting time? | The queue, once. InventoryCompanion can give one with each request, but always gives 500. |
| D13 | What if a refresh raises an error? | As now: the error shows, and the rest of that round doesn't run. Later requests work. |
| D14 | One pattern or a list? | A list, as an addon checks an item against all patterns of a group. Exclusions are a second list, which the addon checks itself. |
| D15 | Who takes care of capitals? | The library, for the pattern and the text. InventoryCompanion passes names that are lower case already. Doing that on every call made a scan of 600 names and 30 groups take 21 ms instead of 9, as the coordinator measured offline. So the function remembers the last text and its lower-case form, which gives 11 ms with the same results. |
| D16 | By how many places can entries move? | Any whole number but 0. InventoryCompanion allows only 1, 5 and 10. More places than the list has gives the same as "top" or "bottom", and takes no longer than the length of the list needs. |
| D17 | What about a selected entry that isn't in the list? | An error, as now. |
| D18 | What does snapping return? | The position only. The addon sees by comparing whether the panel has to move. |
| D19 | Where does the code go? | The queue in a new `RefreshQueue.lua`; the wildcards in `Formatting.lua`; moving in `Tables.lua`; snapping in `Geometry.lua`. |

Two of InventoryCompanion's windows don't fit and stay as they are: stowing in the craft bag, which can wait in the game's queue, and the AutoCategory set-up, which has choices to tick.

## The tests before and after the branch joined `main`

The branch joined `main` at aa0b35f on 31/12/26, and the installed library has it. The runner now accepts only the new file list, and the tests' other switches for 1.1.1 are gone. Until then the installed library, without the functions and the new files, ran 31 older tests. Some tests keep calling the old names, which shows that those names still do their job.

## Files

| File | Change |
|---|---|
| Library: `Messages.lua`, `Geometry.lua` | Their functions move into `Messages` and `Geometry` |
| Library: `Formatting.lua` | Its functions move into `Text`; `FormatBigNumber`; new `Text.Clean` and `Text.Shorten` |
| Library: `IconPicker.lua` | Registers its invisible window without the lock |
| Library: `OldNames.lua`, `Tables.lua`, `Dialogs.lua`, `Interactions.lua` | New |
| Library: `RefreshQueue.lua` | New, for subtask 8; the manifest lists it after `Interactions.lua` |
| Library: `LibTimsUtilities.txt` | Lists the new files; `OldNames.lua` comes after the files with the groups; after the reviews, version 1.2.0 |
| Library: `LibTimsUtilities_ObservedTests.lua` | Calls the new names |
| Library: `LibTimsUtilities_UnitTests.lua` | Calls the new names; the numbers in "formatting and geometry", and a few cases for the two text functions **(the text cases are not in the spec)**. It stays at five tests |
| This repo: `Tests/InventoryCompanionHelperTests.lua` | New: the tests of subtasks 8 to 11, with the copies of InventoryCompanion's code |
| Library: changelog and readme sources | What is new |
| This repo: `Tests/Run-LibraryTests.py`, `Tests/LibraryTests.lua`, `Tests/SharedHelperTests.lua` (new), `Tests/IconPickerTests.lua` | The two file lists; the new tests; the picker's keys |

The spec names the jobs that the game has a function for, and they stay out. For comparing tables the game has `ZO_DeepAcyclicTableCompare`, but it raises an error when the same inner table appears twice, needs a limit on the number of tables and compares metatables. So `ValuesEqual` stays. For the other jobs it has none. `EscapeEsoMarkup` is reused, not repeated.

## Who calls the library now

| Caller | What it uses | Effect of the groups |
|---|---|---|
| QuestBlocker | `RegisterAddon`, `UserWarning` | None: the first has no group, the second keeps its old name |
| Test Project | The review-testing functions, `Diagnostics` and `IconPicker` | None: they stay. Its tests load a fixed list of the library's files, without `OldNames.lua`, so the in-game tests must use the new names |
| Flobot's Blame Game | Names the library in its manifest only | None |
| The library's own code and in-game tests | `ShowAlertSmall`, messages, formatting, `Clamp` | They change to the new names |

## Tasks

### Task 1: the groups

- `Messages.lua`, `Formatting.lua` and `Geometry.lua` each make their group and define their functions in it. Nothing inside the functions changes, except that they call each other by the new names.
- `OldNames.lua` holds 16 lines such as `lib.UserWarning = lib.Messages.UserWarning`, under a comment that says they are old.
- Tests: each of the 16 old names is the same function as the new one, and there are no others; the functions without a group have none; new helpers have no old name; a warning sent with the calls that QuestBlocker makes gives the same chat and alert as with the new name. Two of today's tests replace `FormatTime` to make an in-game test fail: they now replace the one that the in-game test calls.
- QuestBlocker's own offline tests use a stand-in for the library, so they show only that QuestBlocker hasn't changed. The test above covers its calls to the real library.

### Task 2: text and values

- `Text.Clean` and `Text.Shorten` take over the code of `SanitizeGroupName` (without its last step) and `GetUtf8Prefix`. `ValuesEqual` takes over `SavedValuesEqual`.
- The tests hold a copy of InventoryCompanion's three functions as they are now, as InventoryCompanion will lose its own. A one-off check compares the copies with the installed source.
- Cases: empty text; only spaces; tabs and line ends; control characters at the ends and inside, byte 0 included; "|"; accented letters, three-byte and four-byte characters; broken UTF-8; a count of 0, and one above the length; nested, empty and unequal tables; a key missing on either side; `false` against a missing key; different types. Then a few thousand made-up texts and tables with a fixed seed.

### Task 3: numbers

- From 1,000 up, the number is rounded as now, and then the zeros at the end go. A result of "1000k" becomes "1m". One value comes back.
- Cases: the spec's four; 999,949 is "999.9k" and 999,950 is "1m"; 1,000 is "1k"; 1,500 is "1.5k"; 10,000,000 is "10m"; 100,000,000 is "100m"; 999, 0, a negative number and no number are as now. For a wide range, old and new differ only in the zeros and in "1000k".

### Task 4: the window

- `RegisterConfirmation` checks the options and calls `ZO_Dialogs_RegisterCustomDialog` with the basic gamepad type, the title, the text and two buttons.
- The tests stand in for the game's part: they evaluate the text and call the buttons as `zo_dialog.lua` does. They cover a fixed and a made text, each button with its data, no `onDecline`, "Cancel" and "No", string IDs, no data, and wrong options. One test puts the definition beside InventoryCompanion's own for deleting a group.

### Task 5: which place is open

The first rule that fits gives the answer:

| Answer | Rule | Scenes in the game's code |
|---|---|---|
| nil | `IsGuildBankOpen()` | |
| Bank | `IsBankOpen()` | not needed: the function covers keyboard and gamepad |
| Fence | the keyboard's fence window is showing, or the gamepad's store window is, and a fence has opened and no store has closed since | `fence_keyboard`; with a gamepad `gamepad_store`, the same as a store |
| Store | a store window is showing, and `GetInteractionType()` is `INTERACTION_VENDOR` | `store`, `gamepad_store` |
| Inventory | the inventory is showing | `inventory`, `gamepad_inventory_root` |

- `Interactions.lua` registers the two events under a name of its own and keeps one yes or no, which isn't saved.
- **Known limit:** with a gamepad, an addon that asks at the very moment the fence window starts to show could still get "store", if the game shows the window before the library hears of the fence. InventoryCompanion asks again regularly. The keyboard doesn't have this, as its fence window has its own scene.
- **What changes for InventoryCompanion when it moves:** it looks for `gamepad_inventory` and `gamepad_bank`, which the game's code doesn't have. So its tracker would now also count the gamepad inventory as open. The stable with a gamepad no longer counts as a store, and previewing a house for sale no longer counts as a fence. It asks this only with a gamepad.
- Tests: each answer with keyboard and gamepad; nil after each closes; a fence, then a store, then a fence; a guild bank, a stable, a house preview; nothing open. The stand-in for the game's events must keep every registration, where it now keeps only the last.

### Task 6: the icon picker's keys

- One line changes in `IconPicker.lua`: `RegisterTopLevel(cursorLock, false)` instead of `TOPLEVEL_LOCKS_UI_MODE`, with a comment that says why. The window keeps its name.
- What the game's code (`ingamescenemanager.lua`) then does, by reading only:

| The player | The game | Result |
|---|---|---|
| presses Escape | hides the invisible window, whose `OnHide` cancels the picker; then shows the base scene | The picker closes, then the editor |
| presses the cursor key | leaves cursor mode and hides the invisible window | Both close |
| chooses or cancels a colour | closes the colour window; the invisible one still counts as open, so cursor mode stays | The picker stays open, with the cursor |
| presses Escape in the colour window | closes only that window | The picker stays open |
| walks | shows the base scene | The editor closes, and InventoryCompanion then cancels the picker, as now. The library doesn't do that by itself |

- Tests: "color dialog leaves cursor mode locked until the picker closes" keeps its steps and gets a name without "locked". The stand-in learns the game's rules for the lock, Escape and the cursor key; at present it ignores the lock. New cases: each row above except walking, and that the cancel action runs once. Run against 1.1.1, the two key cases must fail.
- The Test Project opens the picker while its own window locks the cursor, unless its box is unticked. So there Escape still does nothing with the box ticked, and nothing in it changes.

### Task 7: changelog and readme

- `[current version]` in the changelog gets the groups, the five helpers, the number fix and the picker's keys. The readme's line on formatting helpers gets the new ones.

### Tasks 8 to 11: the four helpers from InventoryCompanion

Each takes over InventoryCompanion's code, without what belongs to that addon. The tests hold a copy of the present code, compared once with the source in `C:\git\InventoryCompanion-library`, and compare the results over thousands of made-up cases with a fixed seed. Around the copy of `SnapDrop` stand simple stand-ins for its panels, windows and screen, so that its own lines stay as they are. Besides those:

- **8, the queue:** the first request starts the wait and later ones don't lengthen it; the same name replaces; what is no longer needed doesn't run; a request during a run starts a new wait; dropping some leaves the wait, and dropping all stops it; a request after that starts a new one; two queues don't touch each other; an error in one refresh; wrong arguments. The made-up cases are rows of requests, drops and waits, played on both queues.
- **9, the wildcards:** each character that Lua's own patterns treat specially stands for itself; "*" alone, at each end, in the middle and doubled; capitals in the pattern and in the text; empty text, an empty pattern and an empty list; accented letters. The library uses the same `lower` as InventoryCompanion, so capitals with accents behave as they do there.
- **10, moving:** an empty list, one entry, all or none selected, selected entries at either end and side by side; the list and the selection that are passed in stay unchanged; 0, a fraction, an unknown word and a missing entry are errors. For 1, 5 and 10 the results are compared with InventoryCompanion's. For other numbers they are compared with that many single steps.
- **11, snapping:** each side and corner of another panel; just within and just outside the distance; a drop that covers one panel or two; an area to keep free in the way; the edge of the screen; nothing that fits; no panels at all; a missing option. In the made-up cases the distance and the gap vary too.

What must stay true for them: each new function has only its new name; loading the library starts nothing more than now; none of the four saves anything; InventoryCompanion isn't changed here.

## How each result is proved

| Spec | Task | Proof | Result |
|---|---|---|---|
| AC1 | 4 | Offline tests; one look in the game, when InventoryCompanion uses the window | Offline: passed. In the game: passed, with keyboard and mouse |
| AC2 | 2 | Offline tests against InventoryCompanion's present functions | Passed, with 10,000 made-up texts and 20,000 pairs of made-up values |
| AC3 | 3 | Offline tests; the in-game tests run offline, and in the game before the release | Offline: passed. In the game: not yet, before the release |
| AC4 | 5 | Offline tests; a fence and a merchant in the game, together with the look for AC1 | Offline: passed. In the game: seen only for the inventory, with a gamepad. No bank, merchant or fence was visited |
| AC5 | 1 | Offline tests, QuestBlocker's included | Passed: 3 new tests, and QuestBlocker 87 of 87 |
| AC7 | 6 | Offline tests; in the game, together with the look for AC1: Escape and the cursor key with the picker open, and the cursor after choosing and after cancelling a colour | Offline: passed; the key cases fail with the old lock. In the game: passed |
| AC8 | 8 to 11 | Offline tests against InventoryCompanion's present code | Passed, with 1,000 made-up rows of requests, 20,000 of patterns, 5,000 lists and 20,000 dropped panels |
| AC6 | all | `Run-LibraryTests.py` on the clone and on the installed library, and the Test Project's `Run-HarnessTests.py` with the clone | Passed: 65 of 65 with the clone and with the installed library, and the Test Project's 29 of 29 |

Offline tests can't prove what the window looks like, how its keys and a gamepad work, or that the game sends the two fence events as its code suggests. If it turns out that it doesn't, store and fence become one answer, as the spec says.

**In the game, on 31/12/26,** with InventoryCompanion on the library's 1.2.0. Tim did the steps, and the walkthrough recorded them:

- **Icon picker, passed:** Escape and the cursor key each closed it together with the editor, and so did walking. The cursor stayed after choosing a colour and after cancelling one.
- **Confirmation window, passed:** deleting a made-up group. "Cancel" left it alone, "Delete" removed it, and the cursor stayed both times.
- **`Interactions.GetActive`, only in part:** it answered "inventory" on the gamepad screens, and nothing elsewhere. No bank, merchant or fence was visited. So the two fence events, and telling a fence from a store with a gamepad, are proved only outside the game.
- **Still to run, before the release:** the library's own five in-game tests. The recording doesn't show them, and the 108 automatic tests of that check are InventoryCompanion's. In the Test Project's window (`/tptest`): "Start Review Round", then "Unit Tests".

## Implementation record and deviations

- **1, the groups** (library commit b437e87): the new tests are in a file of their own, `SharedHelperTests.lua`, so that the runner can leave them out for the installed library. Passed: 34 of 34 with the clone, 31 of 31 with the installed library, the Test Project's 29 of 29 with each. The check in the game on 31/12/26 showed that the game loads the new files.
- **2, text and values** (library commit fce2def): the copies of InventoryCompanion's functions in the tests are the same as in the installed addon on 31/12/26.
- **3, numbers** (bca18bc): old and new were compared over about 190,000 numbers up to 300 million.
- **4 and 5, the window and the open place** (cfb677b): one commit, as both add a line to the manifest. The file order there is `OldNames.lua`, `Tables.lua`, `Dialogs.lua`, `Interactions.lua`.
- **6, the icon picker** (38a7070): the cases for the two keys run only with the new library, as 1.1.1 must fail them.
- **7, changelog and readme:** the developer readme (`README.md`, 9f112b3) names the groups and the helpers. Tim saved the changelog and the ESOUI readme text (34810fc).
- **After that** (5cd9fb5): `Interactions.lua` names its events itself, as InventoryCompanion's tests load the library without its start-up file. Those tests pass with the clone: 611 of 611.
- **8 to 11, the four helpers from InventoryCompanion:** the copies in the tests were cut from the source at 1d62cb1e by a script, so they are the same. Thirteen of fourteen mistakes put into the code on purpose made a test fail; for the fourteenth, a panel exactly as far away as the distance, a case was added. When two ways clear are equally short, the first one counts, up before down, as in InventoryCompanion.

## Review rounds

- **Round 1, of 34810fc, on 31/12/26:** nothing serious, and four small findings, all mended. The answer stayed "fence" after the window had gone until the game reported the closing; now the window has to be showing, and a test that failed before covers it. The comments in `Tables.lua` and `Dialogs.lua` and three lines of this plan were corrected.
- **Round 2, of the four helpers at 211945d, on 31/12/26:** nothing serious, and AC8 is met. Two small findings are mended in comments of `SnapPanel`: the dropped panel is in neither list, and the gap should be above 0. The third stays: a pattern with six or more "*" against a long text that almost fits can take a second or more, as in InventoryCompanion, but ordinary names take about 0.1 ms.
