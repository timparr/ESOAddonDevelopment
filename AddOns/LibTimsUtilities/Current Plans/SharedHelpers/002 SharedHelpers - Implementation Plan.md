# LibTimsUtilities, groups, five shared helpers and the number fix: implementation plan

Status: ACCEPTED by Tim on 31/12/26. Built on 31/12/26, waiting for the final review. Subtask 6, the icon picker, came later.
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

When subtask 1 is committed, and again after subtask 6, "InventoryCompanion library move build" and the coordinator hear which commit it is.

## The new functions

| Function | What it does |
|---|---|
| `Text.Clean(text)` | Returns the text without spaces at both ends and without control characters. |
| `Text.Shorten(text, characterCount)` | Returns at most that many characters from the start. It adds no "...". |
| `ValuesEqual(left, right)` | Returns true or false; looks inside nested tables. |
| `RegisterConfirmation(name, options)` | Registers a confirmation window with the game under that name. |
| `Interactions.GetActive()` | Returns `Interactions.Bank`, `.Store`, `.Fence` or `.Inventory`, or nil. |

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

The addon opens the window with the game's own call, as it does now: `ZO_Dialogs_ShowDialog(name, data)`, or `ZO_Dialogs_ShowPlatformDialog(name, data)`.

## What must stay true

- **Addons that use 1.1.0 work unchanged.** The 16 functions that move into a group keep their old name, which is the same function. `RegisterAddon`, `DisplayName`, `CreateTimer`, `IconPicker` and the test functions stay where they are. No existing function changes except `FormatBigNumber`, and the picker's two keys. `EscapeEsoMarkup` keeps returning its second value, the count.
- **Saved group names stay as they are.** `Text.Clean` followed by `EscapeEsoMarkup` equals `SanitizeGroupName` for any text.
- **The windows look and read as before.** The library only fills in the game's dialog definition. The addon still opens it, so keyboard and gamepad stay as each addon has them.
- **The library's saved data doesn't change,** and loading it shows nothing. All it starts is listening for `EVENT_OPEN_FENCE` and `EVENT_CLOSE_STORE`.
- **The installed library and the version number are left alone.**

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

Two of InventoryCompanion's windows don't fit and stay as they are: stowing in the craft bag, which can wait in the game's queue, and the AutoCategory set-up, which has choices to tick.

## The tests until the branch joins `main`

The installed library has neither the functions nor the new files. `Run-LibraryTests.py` accepts two exact file lists: the new one, and the one of 1.1.1. With the old list it runs today's 31 tests, expects "1.00m", and says in a line that the shared helpers aren't in that copy. With the new list every test runs, so a missing function fails. Today's tests keep calling the old names, which works with both copies and shows that those names still do their job. When the branch is in the installed library, the old list and its "1.00m" go, as part of finishing.

## Files

| File | Change |
|---|---|
| Library: `Messages.lua`, `Geometry.lua` | Their functions move into `Messages` and `Geometry` |
| Library: `Formatting.lua` | Its functions move into `Text`; `FormatBigNumber`; new `Text.Clean` and `Text.Shorten` |
| Library: `IconPicker.lua` | Registers its invisible window without the lock |
| Library: `OldNames.lua`, `Tables.lua`, `Dialogs.lua`, `Interactions.lua` | New |
| Library: `LibTimsUtilities.txt` | Lists the four new files; `OldNames.lua` comes after the files with the groups; the version stays |
| Library: `LibTimsUtilities_ObservedTests.lua` | Calls the new names |
| Library: `LibTimsUtilities_UnitTests.lua` | Calls the new names; the numbers in "formatting and geometry", and a few cases for the two text functions **(the text cases are not in the spec)**. It stays at five tests |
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

## How each result is proved

| Spec | Task | Proof | Result |
|---|---|---|---|
| AC1 | 4 | Offline tests; one look in the game, when InventoryCompanion uses the window | Offline: passed. In the game: not yet |
| AC2 | 2 | Offline tests against InventoryCompanion's present functions | Passed, with 10,000 made-up texts and 20,000 pairs of made-up values |
| AC3 | 3 | Offline tests; the in-game tests run offline, and in the game before the release | Offline: passed. In the game: not yet |
| AC4 | 5 | Offline tests; a fence and a merchant in the game, together with the look for AC1 | Offline: passed. In the game: not yet |
| AC5 | 1 | Offline tests, QuestBlocker's included | Passed: 3 new tests, and QuestBlocker 87 of 87 |
| AC7 | 6 | Offline tests; in the game, together with the look for AC1: Escape and the cursor key with the picker open, and the cursor after choosing and after cancelling a colour | Offline: passed; the key cases fail with the old lock. In the game: not yet |
| AC6 | all | `Run-LibraryTests.py` on the clone and on the installed library, and the Test Project's `Run-HarnessTests.py` with the clone | Passed: 51 of 51 with the clone, 31 of 31 with the installed library, the Test Project's 29 of 29 with the clone |

Offline tests can't prove what the window looks like, how its keys and a gamepad work, or that the game sends the two fence events as its code suggests. If the check in the game shows that it doesn't, store and fence become one answer, as the spec says.

## Implementation record and deviations

- **1, the groups** (library commit b437e87): the new tests are in a file of their own, `SharedHelperTests.lua`, so that the runner can leave them out for the installed library. Passed: 34 of 34 with the clone, 31 of 31 with the installed library, the Test Project's 29 of 29 with each. Not proved yet: that the game loads the new file.
- **2, text and values** (library commit fce2def): the copies of InventoryCompanion's functions in the tests are the same as in the installed addon on 31/12/26.
- **3, numbers** (bca18bc): old and new were compared over about 190,000 numbers up to 300 million.
- **4 and 5, the window and the open place** (cfb677b): one commit, as both add a line to the manifest. The file order there is `OldNames.lua`, `Tables.lua`, `Dialogs.lua`, `Interactions.lua`.
- **6, the icon picker** (38a7070): the cases for the two keys run only with the new library, as 1.1.1 must fail them.
- **7, changelog and readme:** the developer readme (`README.md`, 9f112b3) names the groups and the helpers. Tim saved the changelog and the ESOUI readme text (34810fc).
- **After that** (5cd9fb5): `Interactions.lua` names its events itself, as InventoryCompanion's tests load the library without its start-up file. Those tests pass with the clone: 611 of 611.

## Review rounds

- **Round 1, of 34810fc, on 31/12/26:** nothing serious, and four small findings, all mended. The answer stayed "fence" after the window had gone until the game reported the closing; now the window has to be showing, and a test that failed before covers it. The comments in `Tables.lua` and `Dialogs.lua` and three lines of this plan were corrected.
