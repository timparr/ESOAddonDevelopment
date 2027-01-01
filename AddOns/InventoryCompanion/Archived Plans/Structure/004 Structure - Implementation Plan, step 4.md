# InventoryCompanion structure: implementation plan for step 4

Status: checked and approved by the coordinator on 1/1/27, D1 to D5 and the two new tests included. Built, reviewed and in `main` at e8bec5b.
Issue: timparr/Issues#205
Spec: [001 Structure - Specification](<001 Structure - Specification.md>)
Pattern, file names and check scripts: [002 Structure - Implementation Plan](<002 Structure - Implementation Plan.md>)
Code: branch `feature/structure`, from c7a2bfb (step 3, reviewed and in `main`). All numbers below are from there.
Mode: quiet build. Tim tries nothing during it.
Owner: @Tim-P
Updated: 1/1/27

Step 4 divides `Banking/BankTransfers.lua` (1,624 lines) into five files, and that file goes. It only moves code. Unlike step 3, 11 functions change by a line or a few, as each part keeps its own transfer and the others have to ask for it.

## Subtasks

**In the tests, before any addon code**

- [x] 1. The offline tests find the files that hold what `BankTransfers.lua` held. Tested by: the whole suite on the unchanged addon.
- [x] 2. Two new tests, which pass on the old code first (see "New tests").

**Addon code**

- [x] 3. The move: five new files, and `BankTransfers.lua` goes. Tested by: all checks, against the last reviewed commit. Done: 8c4575d.
- [x] 4. Documents that name the moved code. Then **stop** and report the exact commit for the review.

The move is one commit: the five files need each other, so a half-way version would need lines that the next commit takes out again.

## What must stay true

Everything in the table of plan 002 still holds. For this step:

| Rule | How the plan keeps it |
|---|---|
| Only one storage transfer runs at a time. | The same questions are asked in the same order, and a new test tries every pair of transfers. |
| Asking whether a chest merge is running can also end it (`SharedTransferIsActive`). | Every place that asked through that function still does, through `IsSharedTransferWorkRunning`, which only calls it. The one place that looked at the variable itself gets the variable's value, and ends nothing. |
| One copy of each variable that remembers something. | Each has one owner file. See "Shared variables". |
| A chest merge opens the Quick Transfers window first, and doesn't start if that fails. | `StartSharedTransferQueue` moves with that line. |
| The calls that tell the window to redraw stay. | Step 8 ends those. |

## Where everything goes

All are in `Banking/`. What is on `InventoryCompanion` today stays there.

| File | On `InventoryCompanion`, as today | In its own table, for the others | Lines, about |
|---|---|---|---|
| `TransferState.lua`, the small shared one | `GetLastItemTransferResult`, `IsItemTransferNotificationSuppressed`, `NoteItemTransferInventoryUpdate` | `TransferWorkIsBusy`, `TransferReadyAt`, `GetTransferUniqueId`, `GetItemCountsById`, `GetTotalItemCountById`, `TRANSFER_MAX_SETTLE_MS`, and the new `SetLastItemTransferResult` | 80 |
| `GuildBankTransfers.lua` | `CanUseGuildBankPartialWithdrawals`, `CanUseGuildBankPartialDeposits`, `DepositGuildBankPartial`, `WithdrawGuildBankPartial` | The new `IsGuildBankTransferRunning` | 450 |
| `ChestMerging.lua` | `OnBankOpened`, `IsSharedTransferWorkRunning`, `GetSharedItemTransferProgress`, `CancelSharedTransferWork` | The new `GetChestTransferWork` | 400 |
| `ItemMenuTransfers.lua` | `StowContextItem`, `TransferContextItem` | The new `IsItemMenuTransferRunning` | 320 |
| `GroupTransfers.lua` | `GetItemTransferContext`, `GetGroupTransferSlotCandidate`, `CollectGroupTransferCandidates`, `QueueGroupItemTransfers`, `CancelGroupItemTransfers`, `IsGroupItemTransferRunning`, `GetGroupItemTransferProgress` | The new `GetGroupTransferOperation` | 440 |

**The local functions** go with the code that uses them:
- **Guild bank:** everything from `ExecuteGuildBankAction` to `PollGuildBankPartialWithdrawal`, apart from the two that count items.
- **Chest merging:** `SharedTransferContextIsValid`, `SharedTransferIsActive`, and everything from `SharedCursorOwnsInstruction` to `QueueChestMergeInstructions`. In this file "shared transfer" always means the chest merge. The names stay (#29).
- **Item menu:** everything from `FindTargetSlotForItem` to `SendNextContextStorageWithdrawalBatch`, and `TrackContextTransfer`.
- **Group transfers:** everything from `SameTransferContext` to `ProcessNextGroupTransfer`.

**Order in the manifest:** the five take the place of `BankTransfers.lua`, with `TransferState` first. The other four fetch from it while loading. It calls them only later, through their tables, as `Groups` does with `Notifications`.

### Shared variables

| Variable | Owner | How the others reach it |
|---|---|---|
| `lastItemTransferResult` | Transfer state | `SetLastItemTransferResult(result)`. Chest merging and group transfers set it at the start and the end. |
| `groupTransfer` | Group transfers | `IsGroupItemTransferRunning`, which exists. Only `NoteItemTransferInventoryUpdate` needs the transfer itself: `GetGroupTransferOperation`. |
| `sharedTransferWork` | Chest merging | `IsSharedTransferWorkRunning`, which exists. Only `NoteItemTransferInventoryUpdate` needs the work itself: `GetChestTransferWork`. |
| `contextStorageWithdrawal`, `contextTransferWork` | Item menu | `IsItemMenuTransferRunning`. The others always ask for both together. |
| `guildBankPartialDeposit`, `guildBankPartialWithdrawal` | Guild bank | `IsGuildBankTransferRunning`. Only `TransferWorkIsBusy` asks, for both together. |
| `guildBankPartialWithdrawalSequence` | Guild bank | Nobody else needs it. |

### Lines that change

These are all the differences that `Compare-Moves.py` should list inside a function:

1. The questions whether another transfer is running ask its owner, in `TransferWorkIsBusy`, `IsItemTransferNotificationSuppressed`, `DepositGuildBankPartial`, `WithdrawGuildBankPartial`, `StowContextItem` and `TransferContextItem`. The order stays.
2. `lastItemTransferResult = ...` becomes `SetLastItemTransferResult(...)` in `FinishSharedTransfer`, `StartSharedTransferQueue`, `FinishGroupTransfer` and `QueueGroupItemTransfers`.
3. `NoteItemTransferInventoryUpdate` fetches the two running transfers from their owners.

New are the five functions marked "new" above. Outside functions, two things go: the first line, `InventoryCompanion = InventoryCompanion or {}`, as `Init.lua` makes that table and loads first, and the five numbered headings of the old file, such as "2. Local Transfer Execution Helpers". So the script ends with 1, and lists 11 changed, 1 missing and 5 new.

## New tests

Today no test notices when one kind of transfer starts during another. I put nine faults into copies of the trial, each of which breaks one of the changed or new lines. The transfer tests that exist missed six.

- **"Only one storage transfer runs at a time, whichever kind came first"** starts each of the seven kinds, then tries each of the seven, and checks that the second is refused as today. One thing it records: the item menu doesn't ask whether a guild-bank transfer is running. That is so today, and stays.
- **"A group transfer waits until the inventory is quiet before it reports"** covers `NoteItemTransferInventoryUpdate` for group transfers. For chests a test exists.

Both pass on the unchanged addon and on the trial. With them, all nine faults are noticed.

## Calls between files

| Commit | Files | One-way pairs | Two-way pairs | Files in the knot |
|---|---|---|---|---|
| c7a2bfb | 38 | 279 | 41 | 34 |
| Trial of step 4 | 42 | 301 | 45 | 38 |

The four new two-way pairs are those of `TransferState` with each of the other four. They hand it their state and use its helpers. All five are background work, so AC5 allows them after step 8. The pair of `BankTransfers` with `ItemTransfersPanel` becomes two, with `ChestMerging` and `GroupTransfers`, and the one with `Notifications` ends, as `TransferState` only answers it.

## Scope check

| File | Change | Does its job change? |
|---|---|---|
| `Banking/BankTransfers.lua` | Goes. | |
| The five files above | New. | |
| `InventoryCompanion.txt` | Lists them. | No |
| `.github/copilot-instructions.md` in the addon | Names them. | No |
| `Processes/References/ReleaseReview.md` | Points to them. | No |
| `addon_source.py` and `Run-RuleTests.py` | Load the files that replaced `BankTransfers.lua`. | No |
| `GroupTransferTests.lua` | Gains the two tests. | No |

**Shared library:** nothing moves there, and nothing new is written that it has. **Saved settings:** no change.

## Choices, as the coordinator approved them

| ID | Choice | Why |
|---|---|---|
| D1 | The shared file is called `TransferState.lua`, where plan 002 had `TransferQueue.lua`. | It holds no queue: each kind of transfer has its own. It knows what is running and how the last one ended. |
| D2 | Each part keeps its own running transfer, and the shared file asks them. The other way is that the shared file holds all six variables. | That would change nearly every function that touches one of them. This way 11 change, each by a line or a few. |
| D3 | The three small helpers that two parts use (`GetTransferUniqueId` and the two that count items) are in the shared file. | The other way is a second copy of each, or one transfer file that needs another. |
| D4 | The two new tests. | They aren't in the spec. Without them the changed lines are only proved by reading. |
| D5 | The item menu goes on not asking for a running guild-bank transfer. | Changing it would change behaviour. The two hardly meet: the guild bank would have to close during the few seconds of a split. |

## Acceptance criteria

| Criterion | Proof in this step | Result |
|---|---|---|
| AC1 | `Compare-Moves.py` lists only what is under "Lines that change". | As it should be |
| AC2 | The whole suite. Before: 610 of 610. After: 612. | 612 of 612 |
| AC3 | `Compare-Upgrade.py` with the saved files and `Test-RealFileMigration.py`. The step touches none of parts 1 to 4. | No difference |
| AC4 | The review checks the table of files against the code. | As it should be |
| AC7 | `Check-Loading.py`. | Clean |

**A trial** of exactly this division, on a scratch copy of c7a2bfb: `Compare-Moves.py` lists the 11 functions, the missing first line and the 5 new functions, and nothing else. 42 files load with 121 fetched names and no problem. The suite gives 610 of 610, and both new tests pass as well. The two upgrade checks weren't run on the trial.

**What stays unproven until the game runs it:** that the game loads the new manifest, and real transfers of each kind: the bank, a house chest, the guild bank and the Craft Bag. The offline tests use a made-up bank.

## Implementation record and deviations

**Built on 1/1/27,** as planned, with the same files as in the trial. All checks of 8c4575d against c7a2bfb:

| Check | Result |
|---|---|
| The whole suite | 612 of 612. The two new tests passed on the unchanged addon first. |
| `Compare-Moves.py` | 87 statements moved word for word. 11 functions changed, 1 line is missing and 5 functions are new: exactly those under "Lines that change". No name goes out of date. It ends with 1 because of these. |
| `Check-Loading.py` | 42 files load in order, and the start-up runs to its end. None of the 121 fetched names is nil, no new global variable is used, and nothing is gone. |
| `Compare-Upgrade.py` | No difference in 306 made-up cases and 32 saved files |
| `Test-RealFileMigration.py` | The same output for 7 real files |
| `Count-Calls.py` | 42 files, 301 one-way pairs, 45 two-way pairs, 38 files in the knot, as in the trial |

The timing tests passed in that run, with all checks at once.

`InventoryCompanion` loses nothing. The old TTC integration plan still names `BankTransfers.lua`, as the record of work that was done before.

**Review of step 4, 1/1/27,** by a fresh session, of e8bec5b: nothing serious, and nothing in the addon's code. Its four minor findings, all in the tests and check scripts:
1. "Only one storage transfer runs at a time" only counted the refusals. It checks the text of each now.
2. No test noticed when a question stops ending a chest merge whose chest has closed, or starts to. "A chest merge ends when something asks for it after its chest has closed, but not by an inventory update" asks in all seven ways. "A chest merge clears the last transfer result when it starts" is new too.
3. Neither script noticed a function that is replaced in its table after another file fetched it. `Check-Loading.py` does so with subtask 3 of step 5.
4. The check for new values didn't see that `X` is local after `local X = [[text]]`. It does now, and all 25 made-up cases come out right.

The tests of 1 and 2 also pass on c7a2bfb. I put 12 faults into copies of e8bec5b, one for each way to ask, one for the cleared result and four wrong messages. Each was noticed.
