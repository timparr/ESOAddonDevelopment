# LibTimsUtilities, nine shared helpers and the number fix: feature specification

Status: ACCEPTED by Tim on 31/12/26. Point 5 and the groups were added the same day, in agreement with Tim. So was the icon picker's Escape, which InventoryCompanion's build reported as Tim's decision. Points 6 to 9 were added later that day, also agreed with Tim.
Issues: timparr/Issues#28 (the helpers) and timparr/Issues#200 (the number fix)

## What the library gains

Each function does exactly what is written here, whichever addon calls it. The names are suggestions: the plan settles them.

1. **A standard confirmation window.** The addon gives a title, a text, the name of the button and what it does. The text can be made when the window opens, from data that is passed in. The other button's name can be chosen too ("Cancel" or "No"), and so can what happens when the player declines. It uses the game's own dialogs, for keyboard and gamepad as the addons do now, so that their windows can look and read exactly as before.
2. **Cleaning typed text.** Removes spaces at both ends, and control characters (bytes 0 to 31, and 127). It doesn't touch "|": that is `EscapeEsoMarkup`, which exists already. For any text, the two together give the same result as InventoryCompanion's `SanitizeGroupName`, so that saved group names stay as they are.
3. **Comparing two values,** including tables inside tables: true when both have the same keys with equal values. The same results as InventoryCompanion's `SavedValuesEqual`. Tables that contain themselves aren't supported.
4. **Shortening text to a number of characters,** never cutting inside an accented letter or another UTF-8 character. The same results as InventoryCompanion's `GetUtf8Prefix`. Fitting text to a width stays with the addon.
5. **Which place is open now,** in a group of its own, such as `LibTimsUtilities.Interactions`. The answer is one of bank, store, fence or inventory, or nothing. This replaces the decision of 19/12/26 that detection stays in InventoryCompanion.
   - **A fence is recognised as a fence,** not as "a merchant without the ordinary store window", as InventoryCompanion's `GetActiveInteraction` does. The game sends `EVENT_OPEN_FENCE` when one opens and `EVENT_CLOSE_STORE` when it closes. If a check in the game shows that this isn't reliable, store and fence become one answer: Tim's fallback.
   - **A guild bank isn't "bank".** The game has a separate function for it, `IsGuildBankOpen`. Whether it becomes an answer of its own is for the plan.
   - The names of the scenes are checked against the game's own code, for keyboard and gamepad.
   - More answers can be added later, so an addon compares with the ones it knows, and never treats "not nothing" as a yes.
   - The library doesn't say which places matter for items. That list is the addon's own.
6. **Combining delayed refreshes.** An addon makes a queue with a waiting time, and asks it for a refresh by name, giving what to run and a check whether it is still needed. The first request starts the wait, and later ones don't lengthen it. A second request under the same name replaces the first. When the time is up, each refresh that is still needed runs once, in no set order. What is asked for while they run waits for a new round. The addon can also have the queue drop what is no longer needed, which stops the wait when nothing is left. Every queue stands alone. The same behaviour as the queue at the top of InventoryCompanion's `Core/Events.lua`.
7. **Matching with wildcards.** "*" stands for any text, also none. A pattern with "*" has to fit the whole text, and one without it is found anywhere in the text. Every other character stands for itself, capitals don't matter, and an empty pattern matches nothing. Patterns can be prepared once and used many times, as an addon may check every item in the bags. The same results as InventoryCompanion's `CompilePatterns` and its matching. How patterns are stored, and which ones exclude, stays with the addon.
8. **Moving selected entries in a list.** The selected entries move up or down by a number of places, or to the top or the bottom. They keep their order among themselves, and stop at the ends of the list. It returns a new list, and whether anything changed. The list that is passed in isn't changed. The same results as InventoryCompanion's `GetMovedSequence`.
9. **Snapping a panel.** From rectangles alone, it works out where a dropped panel should land: next to or lined up with another panel, or moved clear of the ones that it covers, and never over an area that has to stay free or off the screen. If nothing fits, it stays where it was dropped. The addon passes the dropped rectangle, the other panels, the areas to keep free, the size of the screen, the distance within which it snaps, and the gap to leave. The same results as `SnapDrop` in InventoryCompanion's `PanelLayout.lua`. Which panels and areas count, reading them from the game, and Shift to switch snapping off, stay with the addon.

## The groups

The library's functions are sorted into groups. The function names stay the same inside them.

| Group | Functions |
|---|---|
| `Messages` | `UserMessage`, `UserError`, `UserWarning`, `DebugMessage`, `ShowAlertLarge`, `ShowAlertMedium`, `ShowAlertSmall`, `BeginMessageCapture`, `EndMessageCapture`, `GetRateLimitHitCount` |
| `Text` | `FormatTime`, `FormatBigNumber`, `EscapeEsoMarkup`, `UnCamelCase`, and the new cleaning, shortening and matching with wildcards |
| `Geometry` | `Intersects`, `Clamp`, and the new snapping |
| `Interactions` | The new answer to which place is open |
| `IconPicker` | The same functions as now; see [The icon picker](#the-icon-picker) |
| No group | `RegisterAddon`, `DisplayName`, `CreateTimer`, and the new comparing, confirmation window, refresh queue and moving in a list |

The functions for the library's own tests and for review testing aren't part of this, and stay as they are.

**The old names keep working,** as the published QuestBlocker uses them. They stand together in one small file, marked as temporary, and each is the same function as the new one, not a copy. They go in the first library release after QuestBlocker has been released with the new names. New helpers get only their new name. Tim's addons use only the new names from their next release on.

## The icon picker

Escape and the cursor key close the icon picker together with the editor behind it, as they do in InventoryCompanion today. In 1.1.0 neither key does anything while the picker is open, because it locks the cursor on. After choosing or cancelling a colour, the picker stays open and the cursor stays visible, as now.

## The number fix

`FormatBigNumber` returns one value, without needless zeros: 1,000,000 is "1m", 1,500,000 is "1.5m", 1,050,000 is "1.05m". A number that would round up to "1000k", such as 999,960, is "1m". Everything else is as it is now. The library's own tests that expect "1.00m" change too.

## What stays out, and why

- Copying and counting tables: the game has `ZO_DeepTableCopy`, `ZO_ShallowTableCopy` and `NonContiguousCount`.

## What must stay true

- The functions that the library has now behave as before, under their old names too, apart from the number fix and the two keys of the icon picker. Addons that use 1.1.0 work unchanged.
- The library's saved data doesn't change.
- Loading the library shows nothing. All it starts is listening for the two events of point 5.

## Finished when

| ID | Result | Proved by |
|---|---|---|
| AC1 | The confirmation window opens with the given texts, runs the right action for each button, and passes the data on. | Offline tests; one look in the game |
| AC2 | Cleaning, comparing and shortening give the results above, also for empty text, accented letters and nested tables. | Offline tests against InventoryCompanion's present functions |
| AC3 | Numbers show as above, and one value is returned. | Offline tests, and the library's in-game tests |
| AC4 | The place that is open is right for a bank, a store, a fence and the inventory, with keyboard and gamepad, and is nothing after it closes. | Offline tests with a stand-in for the game; a fence and a merchant in the game |
| AC5 | Every old name is the same function as its new one, and QuestBlocker works unchanged. | Offline tests, QuestBlocker's included |
| AC6 | All other offline tests of the library still pass. | `Run-LibraryTests.py` |
| AC7 | With the icon picker open, Escape closes it and the editor, and so does the cursor key. After choosing or cancelling a colour, the picker is still open and the cursor is there. | Offline tests with a stand-in for the game; one look in the game |
| AC8 | The refresh queue, the wildcards, moving in a list and snapping give the same results as InventoryCompanion's present code. | Offline tests against that code, with made-up cases and the edges: empty lists and patterns, special characters, requests during a run, and panels at the edge of the screen |

## Not part of this

Moving InventoryCompanion onto these functions (a second part of timparr/Issues#2), the other addons, and the release itself.
