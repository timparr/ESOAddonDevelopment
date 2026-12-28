# How to Build a Walkthrough

Status: DRAFT - design discussion, not an implementation guide
Spec: [Lib shared review-testing registration](<001 ReviewTestingIntegration - Specification.md>)
Owner: @Tim-P
Updated: 2026-12-21

## Purpose

Use IC's existing TTC walkthrough to explore how an addon can direct the
tester, then compare two ways Flo and the tester might run a walkthrough.
These are design explorations; the API, result recording and lifecycle
responsibilities are not yet agreed.

## IC example: send steps to the tester

The current [TTC guide](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/TTCGuidedTests.lua>)
does its own setup, checks, item transfers, waiting and restoration. It currently
uses the Debug Key to continue after an instruction. The outline below keeps
that walkthrough's behavior, but proposes sending each instruction to the
tester instead. It is not implemented.

| # | IC does | Step sent to tester | Tim does |
|---|---|---|---|
| 1 | Checks prerequisites, obtains confirmation, records original settings, runs automatic price/threshold checks and opens inventory in TTC mode. | Show setup progress, then ask Tim to inspect the TTC inventory headings. Offer Done and, if useful, Rerun. | Confirms the initial test actions, then inspects the headings and responds. |
| 2 | On Done, verifies inventory context, checks prices/categories and records the observation. | Ask Tim to visit a personal banker and inspect the TTC headings. | Opens the personal bank, inspects the headings and responds. |
| 3 | On Done, verifies the personal-bank context and checks prices/categories. Closes the bank and opens inventory automatically. | Ask Tim to inspect the inventory TTC headings again. | Inspects the headings and responds. |
| 4 | On Done, checks inventory and selects a safe Craft Bag item if available. If one is available, requests a one-item withdrawal and waits for it to settle; otherwise records the case as pending and skips the round trip. | While the move is pending, show progress. After it settles, ask Tim to inspect the affected category. | Waits, then inspects the affected category and responds. |
| 5 | On Done, verifies the withdrawal and requests the return. Waits for it to settle. | Show return progress, then ask Tim to inspect the affected category again. | Waits, then inspects the affected category and responds. |
| 6 | On Done, verifies the return, restores settings and switches TTC mode off. | Ask Tim to inspect the normal category headings. | Inspects the headings and responds. |
| 7 | On Done, records remaining pending checks, completes cleanup and saves its report. The current guide then reloads the UI to persist it. | Show the outcome and any cleanup or recovery problem. How report persistence is handled through the tester remains open. | Reviews the outcome. |

For example, a step sent by IC could include its instruction and optional
callbacks for Done, Rerun or other offered controls. The tester displays the
step and returns the selected action to IC; IC decides what to do next.
Callback names and signatures are illustrative, not an agreed API. Done must
not turn an unobserved check into a pass; Rerun must not repeat a potentially
unsafe item move without an explicit design.

IC's current guide and acceptance are not complete: its
[wash-up](<../../../InventoryCompanion/Current Plans/TTCIntegration/003 TTCIntegration - Post-Implementation Wash-Up.md>)
records outstanding verification and instruction problems. On cancellation or
failure, the guide attempts cleanup and reports uncertain transfers or failed
restoration; it must not claim recovery succeeded when it cannot verify it.
This example does not authorize an in-game run or inventory changes.

## Test case: Flo walkthrough

Design a Flo-owned walkthrough that exercises the kinds of work and
interactions needed by the IC TTC guide, without reproducing TTC behavior.
These are outlines for discussion, not finalized APIs or step sequences.

### Walkthrough 1: step-by-step progression

| # | Part | Intended walkthrough behavior | Flo does | Tester does | Tim does |
|---|---|---|---|---|---|
| 1.0 | List inventory | Automatically scan and list the currently accessible inventory items. Report the actual result without asking the reviewer to do the scan. | | | 0. Starts the walkthrough. |
| 1.1 | | | 1. Scans the items and reports success or failure. | | |
| 1.2 | | | | 2. Saves the result in Flo's SavedVariables. | |
| 1.3 | | | 3. Sends `MoveNext`. | | |
| 2.0 | Open bank and select | Ask the reviewer to open a personal bank. Once it is open, select and remember an eligible item there, record its relevant bank and backpack quantities, show which item was selected, and advance. Recognize an already-open personal bank; do not advance for the wrong context or if no suitable item is available. | 0. Checks whether a personal bank is already open. | | |
| 2.1 | | | 1. If not, requests an instruction and waits for the personal bank to open. | | |
| 2.2 | | | | 2. Shows the instruction and waiting status. | |
| 2.3 | | | | | 3. Opens a personal bank. |
| 2.4 | | | 4. Detects or rechecks the bank context, selects an eligible item, remembers its identity and bank/backpack quantities, and reports the selection or a blocker. | | |
| 2.5 | | | | 5. Shows the selection or blocker; saves a successful step result in Flo's SavedVariables. | |
| 2.6 | | | 6. Sends `MoveNext` only after a successful selection. | | |
| 3.0 | Withdraw and verify | Ask the reviewer to withdraw the selected item. Wait for the action, verify that the selected item is detectable in the backpack, report the actual outcome and advance only when the check succeeds. | 0. Checks the remembered item and bank context, then prepares to detect the withdrawal. | | |
| 3.1 | | | 1. Requests an instruction to withdraw the selected item and waits for the action. | | |
| 3.2 | | | | 2. Shows the instruction and waiting status. | |
| 3.3 | | | | | 3. Withdraws the selected item. |
| 3.4 | | | 4. Detects or rechecks the withdrawal and verifies the selected item and expected quantity changes against the recorded bank and backpack state. Reports the actual outcome or a blocker. | | |
| 3.5 | | | | 5. Shows the outcome or blocker; saves a successful step result in Flo's SavedVariables. | |
| 3.6 | | | 6. Sends `MoveNext` only after successful verification. | | |
| 4.0 | Return and observe | Return the selected item to the bank, wait for the transfer to settle and ask the reviewer to confirm that it is there. Record the human observation separately from any automatic verification. | 0. Checks that the bank context and selected item still permit a safe return. | | |
| 4.1 | | | 1. Requests the return transfer and waits for it to settle. | | |
| 4.2 | | | | 2. Shows the transfer's waiting status. | |
| 4.3 | | | 3. Verifies the settled transfer and reports the automatic result, or reports a blocker or uncertain outcome. | | |
| 4.4 | | | | 4. Shows the automatic result and asks for visual confirmation. | |
| 4.5 | | | | | 5. Confirms whether the item is visible in the bank. |
| 4.6 | | | 6. Receives and reports the human observation separately from the automatic result. | | |
| 4.7 | | | | 7. Saves the results in Flo's SavedVariables. | |
| 4.8 | | | 8. Sends `MoveNext` when the outcome is recorded and it is safe to continue. | | |
| 5 | Change context and return | Ask the reviewer to close the bank, open their inventory, then reopen the personal bank. Track the actions in order, show the current instruction and do not advance for the wrong context. | Tracks the required contexts in order and does not advance for the wrong context. | Shows each current instruction and waiting status. | Closes the bank, opens inventory, then reopens the personal bank. |
| 6 | Rescan and reconcile | Make a fresh scan after reopening, locate the selected item even if its slot or stack changed, and compare the relevant quantities with the recorded starting state. Report the actual result and finish only after required cleanup succeeds. | Makes a fresh scan, locates the selected item even if its slot or stack changed, compares the relevant quantities with the starting state, and reports the actual result. Finishes only after required cleanup succeeds. | Shows the results and cleanup status. | Reviews the outcome. |

These responsibilities are proposed, not a description of currently
implemented tester behavior. Who records the results remains open.
Steps 2.1-2.3 are needed only when a personal bank is not already open; a
wrong bank context or unavailable item remains blocked rather than advancing.
Step 4 reaches visual confirmation only after the return is verified; an
uncertain transfer is not retried or treated as a successful return.

### Walkthrough 2: Flo directs the tester

Flo controls the walkthrough and calls on tester services to display a step,
request input or show a result when needed. The service names below describe
possible capabilities, not implemented or agreed method signatures. Result
recording and the destination of results remain open for discussion.

| # | Part | Intended walkthrough behavior | Flo does | Tester does | Tim does |
|---|---|---|---|---|---|
| 1.0 | List inventory | Automatically scan and list the currently accessible inventory items. Report the actual result without asking the reviewer to do the scan. | | | 0. Starts the walkthrough. |
| 1.1 | | | | 1. Starts Flo's walkthrough. | |
| 1.2 | | | 2. Scans the items and requests display of the actual result. | | |
| 1.3 | | | | 3. Shows the result. | |
| 1.4 | | | 4. Continues to the bank step. | | |
| 2.0 | Open bank and select | Ask the reviewer to open a personal bank. Once it is open, select and remember an eligible item there, record its relevant bank and backpack quantities, show which item was selected, and advance. Recognize an already-open personal bank; do not advance for the wrong context or if no suitable item is available. | 0. Checks the bank context and, if needed, requests display of an instruction to open a personal bank. | | |
| 2.1 | | | | 1. Shows the requested instruction and waiting status. | |
| 2.2 | | | | | 2. Opens a personal bank if needed. |
| 2.3 | | | 3. Detects or rechecks the context, selects an eligible item, remembers its identity and bank/backpack quantities, and requests display of the selection or blocker. | | |
| 2.4 | | | | 4. Shows the selection or blocker. | |
| 2.5 | | | 5. Continues only after a successful selection. | | |
| 3.0 | Withdraw and verify | Ask the reviewer to withdraw the selected item. Wait for the action, verify that the selected item is detectable in the backpack, report the actual outcome and advance only when the check succeeds. | 0. Checks the item and context, prepares to detect withdrawal and requests display of the withdrawal instruction. | | |
| 3.1 | | | | 1. Shows the instruction and waiting status. | |
| 3.2 | | | | | 2. Withdraws the selected item. |
| 3.3 | | | 3. Detects or rechecks the withdrawal, verifies the item and expected quantity changes, and requests display of the outcome or blocker. | | |
| 3.4 | | | | 4. Shows the outcome or blocker. | |
| 3.5 | | | 5. Continues only after successful verification. | | |
| 4.0 | Return and observe | Return the selected item to the bank, wait for the transfer to settle and ask the reviewer to confirm that it is there. Record the human observation separately from any automatic verification. | 0. Checks that the return is safe, requests the transfer and requests display of its waiting status. | | |
| 4.1 | | | | 1. Shows the waiting status. | |
| 4.2 | | | 2. Verifies the settled transfer and requests display of the automatic result. If verified, requests visual confirmation with Pass/Fail input; otherwise reports the blocker or uncertain outcome. | | |
| 4.3 | | | | 3. Shows the result and, when requested, the visual-confirmation prompt and Pass/Fail controls. | |
| 4.4 | | | | | 4. Confirms whether the item is visible. |
| 4.5 | | | | 5. Returns Tim's response to Flo. | |
| 4.6 | | | 6. Receives the observation separately from automatic verification and continues only when safe. | | |
| 5.0 | Change context and return | Ask the reviewer to close the bank, open their inventory, then reopen the personal bank. Track the actions in order, show the current instruction and do not advance for the wrong context. | 0. Requests each instruction in turn and tracks the required contexts. | | |
| 5.1 | | | | 1. Shows each requested instruction and waiting status. | |
| 5.2 | | | | | 2. Closes the bank, opens inventory, then reopens the personal bank. |
| 5.3 | | | 3. Continues only after the required contexts have occurred in order. | | |
| 6.0 | Rescan and reconcile | Make a fresh scan after reopening, locate the selected item even if its slot or stack changed, and compare the relevant quantities with the recorded starting state. Report the actual result and finish only after required cleanup succeeds. | 0. Rescans, reconciles the item and quantities, performs required cleanup, and requests display of the actual result and cleanup status. | | |
| 6.1 | | | | 1. Shows the result and cleanup status. | |
| 6.2 | | | | | 2. Reviews the outcome. |

If the personal bank is already open, Flo skips the instruction and wait in
steps 2.0-2.2. A wrong context or unavailable item remains blocked. Step 4
reaches visual confirmation only after the return is verified; an uncertain
transfer is not retried or treated as a successful return.

The harder paths are part of designing this walkthrough:

| # | Scenario | Expected handling |
|---|---|---|
| 1 | No eligible bank item, wrong bank context or insufficient space | Explain the actual blocker; do not move an item or report a pass. |
| 2 | The bank closes or the item changes while a step is waiting | Detect the changed context or item, stop or request a safe correction, and do not advance on stale evidence. |
| 3 | Cancellation or failure during an outstanding transfer | Wait for or safely resolve the pending operation before cleanup; if the outcome or item location is uncertain, report it and provide recovery instructions. |
| 4 | A delayed callback arrives after cancellation or restart | Do not let the old callback complete or advance the new run. |
| 5 | Reload interrupts the run | Do not report the interrupted run as complete or passed; surface the known status and any necessary recovery. The precise restart and recovery behavior remains open for design. |

Use synthetic fixtures to exercise failure, interruption and transfer-race
paths safely before any approved real-item run. Do not deliberately interrupt
an in-flight real transfer merely to manufacture a failure.

This walkthrough uses real inventory and moves a real item. Before a run,
explain the selected action and obtain explicit in-game confirmation. Design
item selection, identity, quantity and transfer verification so existing
copies or stacks do not produce a false pass. If the item or its location
cannot be verified, stop and report what is known; do not guess or repeat an
uncertain move. Cancellation, failure and interruption must address any
outstanding transfer and provide clear recovery instructions when safe return
cannot be verified. Test any transfer and recovery logic with synthetic
fixtures first; do not use live saved data as a synthetic fixture.

The feasibility and exact mechanism of automatically returning the item are
still to be investigated. No inventory movement or in-game run is authorized
by this draft.
