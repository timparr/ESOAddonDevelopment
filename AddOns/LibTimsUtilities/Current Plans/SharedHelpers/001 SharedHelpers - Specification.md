# LibTimsUtilities, five shared helpers and the number fix: feature specification

Status: ACCEPTED by Tim on 31/12/26. Point 5 was added the same day, in agreement with Tim.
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

## The number fix

`FormatBigNumber` returns one value, without needless zeros: 1,000,000 is "1m", 1,500,000 is "1.5m", 1,050,000 is "1.05m". A number that would round up to "1000k", such as 999,960, is "1m". Everything else is as it is now. The library's own tests that expect "1.00m" change too.

## What stays out, and why

- Copying and counting tables: the game has `ZO_DeepTableCopy`, `ZO_ShallowTableCopy` and `NonContiguousCount`.
- Combining delayed refreshes, wildcard matching, list reordering and panel snapping: built around InventoryCompanion. They wait until a second addon needs them.

## What must stay true

- The functions that the library has now behave as before, apart from the number fix. Addons that use 1.1.0 work unchanged.
- The library's saved data doesn't change.
- Loading the library shows nothing. All it starts is listening for the two events of point 5.

## Finished when

| ID | Result | Proved by |
|---|---|---|
| AC1 | The confirmation window opens with the given texts, runs the right action for each button, and passes the data on. | Offline tests; one look in the game |
| AC2 | Cleaning, comparing and shortening give the results above, also for empty text, accented letters and nested tables. | Offline tests against InventoryCompanion's present functions |
| AC3 | Numbers show as above, and one value is returned. | Offline tests, and the library's in-game tests |
| AC4 | The place that is open is right for a bank, a store, a fence and the inventory, with keyboard and gamepad, and is nothing after it closes. | Offline tests with a stand-in for the game; a fence and a merchant in the game |
| AC5 | All other offline tests of the library still pass. | `Run-LibraryTests.py` |

## Not part of this

Moving InventoryCompanion onto these functions (a second part of timparr/Issues#2), the other addons, and the release itself.
