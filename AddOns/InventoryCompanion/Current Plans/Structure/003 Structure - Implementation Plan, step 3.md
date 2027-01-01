# InventoryCompanion structure: implementation plan for step 3

Status: checked and approved by the coordinator on 1/1/27, D1 to D4 included. Built, reviewed and in `main` at c7a2bfb.
Issue: timparr/Issues#205
Spec: [001 Structure - Specification](<001 Structure - Specification.md>)
Pattern, file names and check scripts: [002 Structure - Implementation Plan](<002 Structure - Implementation Plan.md>)
Code: branch `feature/structure`, from b6fb2cf. All numbers below are from there.
Mode: quiet build. Tim tries nothing during it.
Owner: @Tim-P
Updated: 1/1/27

Step 3 divides `Tracking/CurrencyPanel.lua` (1,489 lines) into notifications, currency choices and the Summary panel. **It only moves code: no line inside any function changes.**

## Subtasks

**Before any addon code**

- [x] 1. The three findings of the review of step 2. They are in the record of plan 002.
- [x] 2. The offline tests find the files that hold what `CurrencyPanel.lua` held, as they already do for `ItemDatabase.lua`. Tested by: 610 of 610 on the unchanged addon.

**Addon code, after the approval**

- [x] 3. The addon's notes for Claude point to the manifest for the load order, instead of repeating it (finding 3 of that review). Done: the commit before 523a882.
- [x] 4. The move itself: `Tracking/CurrencyChoices.lua` is new, `Tracking/Notifications.lua` takes the currency and bag-space half of part 8, and `Tracking/CurrencyPanel.lua` keeps part 10. Tested by: all checks. Done: 523a882.
- [x] 5. Documents that name the moved code. Then **stop** and report the exact commit for the review.

The move is one commit, as the two other parts both need the choices. "All checks" are those of plan 002, with `Test-RealFileMigration.py`, all against b6fb2cf.

## What must stay true

Everything in the table of plan 002 still holds. For this step:

| Rule | How the plan keeps it |
|---|---|
| Players see no change, and panels redraw when they do today. | Every function moves word for word, and every call stays, also those that tell a panel to redraw. Step 8 ends those. |
| One copy of each variable that remembers something. | Each one is used by functions of one file only. See "Shared variables". |
| No value goes out of date. | Only six functions and one fixed list are handed out. None of them ever gets a new value. |
| No test goes because of a move. | 610 before, and at least 610 after. |

## Where everything goes

### Part 9: `Tracking/CurrencyChoices.lua`, new, about 490 lines

What the player chose to show in the Summary panel, and in which order.

- **On `InventoryCompanion`, as today:** `GetCurrencyEditorRows`, `SetCurrencyEditorShow`, `SaveCurrencyEditorOrder`, `IsCurrencyResourceVisible`, `IsCapacityResourceVisible` and `GetCurrencyPanelResourceEntries`.
- **In the new `this.CurrencyChoices`,** for the notifications: `EnsurePreferences`, `GetCapacityPreference` and `GetCurrencyPreference`. For the panel: `IsCurrencySettingsRowVisible`, `GetSummaryEntries` and `InitializeCurrencyPanelPreferences`. For both: `CAPACITIES`, the fixed list with the names and icons of bag and bank.
- **Local to the file:** `WarnMalformedPreference` with `malformedPreferenceWarnings`, `GetCurrencyLocationPreference`, `IsResourceVisible`, `GetResourceEntries`, `SetEntryPreference`, `GetResourceSettingsRows` and `SaveSettingsRowOrder`.

### Part 8: `Tracking/Notifications.lua`, grows from 79 to about 625 lines

- **On `InventoryCompanion`, as today:** everything that asks or sets where a currency or bag space is announced (`GetCurrencyNotificationDestinations`, `SetCurrencyNotificationDestinations`, `IsCurrencyNotificationEnabled`, `HasCurrencyNotifications`, and the same four for capacity), the baselines (`SetCurrencyNotificationBaseline`, `SeedCurrencyNotificationBaselines`, and the same two for capacity), the texts (`FormatBalanceIcon`, `FormatCurrencyChangeHeader`, `FormatBalanceEntry`, `FormatCappedBalance`, `FormatCapacityBalance`), and the announcing (`NotifyCurrencyChange`, `NotifyCapacityChange`, `NotifyLiveCapacityChanges`, `FlushCurrencyNotifications`, `BeginCurrencyNotificationSuppression`, `ClearPendingCapacityNotifications`).
- **Local to the file:** the other 16 functions between `GetBaselineKey` and `QueueCapacityChange`, and the variables and fixed values beside them.

### Part 10: `Tracking/CurrencyPanel.lua`, about 480 lines left

- **On `InventoryCompanion`, as today:** `RefreshCurrencyPanel`, `InitCurrencyPanel`, `GetCurrencyPanelSettingsControls`, `SetCurrencyPanelEnabled`, the five answers on what was drawn (`HasVisibleCurrencyResources`, `HasCurrencyResourcesToTrack`, `HasVisibleCapacityResources`, `HasVisibleCappedCurrencyResources`, `HasVisibleSummaryGroups`), `InitializeCurrencyGridColumns`, `GetCurrencyGridColumnLimit` and `GetEffectiveCurrencyGridColumns`.
- **Local to the file:** the measurements, the cells, the mouse handlers, the texts in cells and tooltips, `GetVisibleGridEntries` and `UpdateCurrencyGridColumnLimit`.

**Order in the manifest:** `CurrencyChoices` comes straight before `Notifications`, which fetches from it while loading. `CurrencyPanel` stays where it is. So the moved code loads earlier than today. Nothing in it runs while loading, and no file between the two places reads, sets or wraps one of its names while loading.

### Shared variables

None is shared. These get a new value later, or are filled later, and each stays with all the functions that use it:

| Variable | Owner |
|---|---|
| `hasVisibleCurrencies`, `hasCurrencyResourcesToTrack`, `hasVisibleCapacities`, `hasVisibleSummaryGroups`, `hasVisibleCappedCurrencies`, `currencyGridColumnLimit`, `currencyGridSliderData`, `currencyCells` | Summary panel |
| `suppressNotificationsUntil`, `pendingCapacity`, `notificationBaselines`, `pendingNotifications`, `capacityBaselines` | Notifications |
| `malformedPreferenceWarnings` | Currency choices |

### Lines that change

None inside a function. `Compare-Moves.py` should list no function, and end with 0. The heading of `Notifications.lua` changes from "the items that the player gains" to "gained items, currency and bag space".

## Calls between files

| Commit | Files | One-way pairs | Two-way pairs | Two-way pairs with what was `ItemDatabase` | Files in the knot |
|---|---|---|---|---|---|
| b6fb2cf | 37 | 270 | 40 | 8 | 33 |
| Trial of step 3 | 38 | 279 | 41 | 11 | 34 |

- **Gone:** the pair of `CurrencyPanel` with `Init`. The one with `BankTransfers` is now with `Notifications`.
- **New:** `CurrencyChoices` with `Events`, as a changed choice asks `Events` which game events to follow, and `CurrencyChoices` with `CurrencyPanel`, as the choices still tell the panel to redraw. Step 8 ends that.
- The fourth column rises from 8 to 11 only because the count now takes `CurrencyChoices` and the whole of `Notifications` for files that replaced `ItemDatabase`.

## The scripts

- **`addon_source.py`:** a second list names the files that hold what `CurrencyPanel.lua` held. `CurrencyChoices` is also in the list for `ItemDatabase.lua`, as `Notifications` needs it while it loads.
- **`Run-RuleTests.py`:** the currency tests load those files in the place of the one. Where a test then also loads the files of `ItemDatabase`, it leaves out the ones that it has, so that no file is loaded twice.

## Scope check

| File | Change | Does its job change? |
|---|---|---|
| `Tracking/CurrencyPanel.lua` | Loses parts 8 and 9. | Yes: it only draws the Summary panel. |
| `Tracking/Notifications.lua` | Gains the announcing of currency and bag space. | Yes |
| `Tracking/CurrencyChoices.lua` | New. | |
| `InventoryCompanion.txt` | Lists the new file. | No |
| `.github/copilot-instructions.md` in the addon | Points to the manifest, and names the new file. | No |
| `Processes/References/ReleaseReview.md` | Points to the new files. | No |

**Shared library:** nothing moves there, and nothing new is written. **Saved settings:** no change.

## Choices, as the coordinator approved them

| ID | Choice | Why |
|---|---|---|
| D1 | Where a currency is announced (the eight functions for chat and HUD) goes with Notifications, not with Currency choices. | The spec gives the choices "what the player chose to show, and in which order". `HasTrackedItemNotifications`, the same question for items, is already in Notifications. Nothing in the choices then needs Notifications. |
| D2 | `GetSummaryEntries` and `GetResourceEntries`, which list the entries in the player's order, go with the choices. | The editor's rows and the panel both start from them, and they write the order of new entries. They draw nothing. |
| D3 | The panel's own settings, such as on or off, empty entries and columns, stay with the panel. | The spec names the currency panel as the example of a part that supplies its own section of the settings page. |
| D4 | `InitCurrencyPanel` goes on starting the baselines of the notifications. | It is one call at start-up, and decides nothing. Moving it would change the start-up code, which this step doesn't do. |

## Acceptance criteria

| Criterion | Proof in this step | Result |
|---|---|---|
| AC1 | `Compare-Moves.py` from b6fb2cf shows no difference inside a function. | None |
| AC2 | The whole suite. Before: 610 of 610. | 610 of 610 |
| AC3 | `Compare-Upgrade.py` with the saved files and `Test-RealFileMigration.py`. The step touches none of parts 1 to 4, but the checks take seconds. | No difference |
| AC4 | The review checks the lists above against the files. | As it should be |
| AC7 | `Check-Loading.py`. | Clean |

**A trial** of exactly this division, on a scratch copy of b6fb2cf, passed every one of these checks: 71 statements moved word for word, with none changed, missing or new; 38 files loaded with 104 fetched names and no problem; 610 of 610 tests; and no difference in any upgrade.

**What stays unproven until the game runs it:** that the game loads the new manifest, how the panel looks, and how real announcements look.

## Implementation record and deviations

**Built on 1/1/27,** as planned, with the same files as in the trial. All checks against b6fb2cf:

| Check | Result |
|---|---|
| The whole suite | 610 of 610 |
| `Compare-Moves.py` | 71 statements moved word for word: 21 to `CurrencyChoices.lua` and 50 to `Notifications.lua`. None changed, missing or new, and no name goes out of date. It ends with 0. |
| `Check-Loading.py` | 38 files load in order, and the start-up runs to its end. None of the 104 fetched names is nil, no new global variable is used, and nothing is gone. |
| `Compare-Upgrade.py` | No difference in 306 made-up cases and 32 saved files |
| `Test-RealFileMigration.py` | The same output for 7 real files |
| `Count-Calls.py` | 38 files, 279 one-way pairs, 41 two-way pairs, 34 files in the knot, as in the trial |

**The timing tests, apart from the rest:** in one run of the trial, with all checks at once on a busy PC, two of them failed: "Tracker large-group expansion and refresh" with 3,020 ms, and "Tracker warmed synthetic refresh workloads" with 451 ms. Run alone they pass on both versions. The five refreshes of the first took 842 ms on b6fb2cf and 626 ms on the trial, and the limit is 1,500. The two parts of the second took 81 and 621 ms on b6fb2cf, and 44 and 535 ms on the trial, with limits of 250 and 1,500. Neither failed in the run on the built code.

**Review of step 3, 1/1/27,** by a fresh session, of c7a2bfb: nothing serious, and nothing in the addon's code. Its two minor findings, both in the check for values that go out of date:
1. It missed a value that is set right after a line ending in `]`, a function that fills in a name declared before (`function Later()`), and a function that sets an outer variable with the name of the local it is stored in. All three are seen now. I tried them with other made-up cases, 23 in all, and each came out right.
2. It reported a value that is only set while the file loads, before the line that hands it out. Such a value is left out now. Handed out before it is set, it is still reported. Both were tried on a copy.

Run again after that, the script still lists no value that goes out of date for steps 1, 2 and 3, and still all seven in the copy with the fault from the review of step 2.
