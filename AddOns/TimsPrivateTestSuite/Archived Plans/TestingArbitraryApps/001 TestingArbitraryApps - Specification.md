# Testing Arbitrary Apps: feature specification

Status: ACCEPTED - delivered feature; retained as the authoritative feature record
TODO item: [TPS002](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-21
Implementation plan: [approved implementation plan](<002 TestingArbitraryApps - Implementation Plan.md>)
Review contract: [opt-in review-testing contract](../../../../Processes/ReviewTestingContract.md)

## Overview / proposed changelog text

Delivered:

- **Choose an add-on to test.** Select an owned add-on loaded in the current
  ESO session. Add-ons that opt into the review-testing contract show their
  tests; other owned add-ons display `not enabled for testing`.
- **Manage setup choices.** Setup ticks start from ESO's startup-enabled
  states, identify pending changes and propagate dependencies. Clicking an
  addon label toggles its checkbox.

## Scope and non-goals

- In scope: show owned add-ons loaded in the current ESO session in a separate
  test-target selector; show `not enabled for testing` for a selected add-on
  that has not opted into the contract; show only the selected opted-in
  add-on's declared unit suite, guided tests and UI triggers.
- Preserve review-result ownership and existing LibTimsUtilities test
  behavior while extending the report line with explicit states. An add-on
  opts in when its diagnostics SavedVariables global,
  `<AddOnName>_Diagnostics`, contains `releaseSuite.testEntries`. The selected
  add-on's canonical identifier determines both this SavedVariables global and
  its runtime table, as defined in the contract.
- Keep add-on test-target selection separate from the checkboxes that configure
  which add-ons load after ReloadUI.
- Add-on-specific contract adoption is tracked separately: InventoryCompanion,
  AutoNomNom and Flobot's Blame Game have individual integration specs. This
  feature tests the existing LibTimsUtilities provider only; other add-ons
  display `not enabled for testing` until their separate integration work.
- Out of scope: inventing tests for non-participating add-ons, converting every
  maintained add-on at once, integrating Flobot's Blame Game, implementing a
  shared LibTimsUtilities adapter for other add-ons, changing per-entry result
  schemas beyond the guided-list cursor below, publishing the tester to ESOUI,
  or changing release approvals. The review report line gains explicit
  `IN PROGRESS` and `COMPLETE` states as described below. Shared contract
  support for subscribed add-ons and adding LibTimsUtilities to Flobot's Blame
  Game are a separate follow-up.

## User experience and behavior

### Layout changes

Keep the existing My addons, Other addons and Tests columns. Make these layout
changes in the full panel:

- Move Keep cursor mode from the title-bar row to the row below it, left
  aligned; place the new test-target dropdown on that row, right aligned.
- Keep the review action at the top of the Tests column. Below it, add a
  Tests subsection containing the Unit Tests action and a separate action with
  its own status for each declared guided-test list.
- Replace the fixed Test Picker control with a Utilities subsection below a
  blank spacer. Utilities contains one action per declared UI trigger; the
  picker appears there when the selected provider declares it.
- Remove the fixed pre-round prompt. Unit and guided-test actions are disabled
  until a review round starts. Keep the existing footer controls and full-width
  Result area.
- Leave the compact guided view's layout and Keep cursor mode placement
  unchanged.

The selector does not replace or change the setup selections. Labels and
entries are populated from the selected provider's declarations.

```text
+----------------------------------------------------------------------------+
| Tim's Private Test Suite                                  [Minimise]    [X] |
| [x] Keep cursor mode                              Target [InventoryComp. v] |
+------------------------+------------------------+---------------------------+
| My addons              | Other addons           | Tests                     |
| [ ] InventoryCompanion | [ ] PerfectPixel       | [Start Review]            |
| [ ] AutoNomNom         | [ ] PA Banking         |                           |
| [ ] Flobot's Blame Game| [ ] BugCatcher         | Tests                     |
| [ ] LibTimsUtilities   | [ ] Addon Selector     | [Unit Tests] Nothing new  |
| [ ] TimCollectibles    | ...                    | [Guided Test 1] Nothing new|
| ...                    |                        | [Guided Test 2] Nothing new|
| Gold = pending change  |                        |                           |
|                        |                        |                           |
|                        |                        |                           |
|                        |                        | Utilities                 |
|                        |                        | [UI Trigger 1]            |
|                        |                        | [UI Trigger 2]            |
+------------------------+------------------------+---------------------------+
| [Select none]              [ReloadUI]                 [Finished]          |
+----------------------------------------------------------------------------+
| [current result, status, or error message]                                  |
+----------------------------------------------------------------------------+
```

### Behaviour Changes

The test-target dropdown is independent of the add-on setup checkboxes. It
lists owned add-ons loaded in the current ESO session plus an eligible
remembered selection if that add-on is currently unloaded. Opted-in addons
appear first, followed by other owned addons, with a divider when both groups
are present. Preserve an ineligible saved selection until another is chosen,
but clear its displayed selection and results and prompt for a selection.
Remember the target across reloads
rather than silently switching away from an unloaded selection. Before a
target has been remembered, default to LibTimsUtilities. Selecting a target
refreshes the Tests area without changing the next-reload setup or running a
test.

Setup choices begin from ESO's startup-enabled states. Gold labels identify
changes pending application, and labels toggle their checkboxes. Selecting an
addon ticks its listed dependencies; unticking a required dependency also
unticks its required dependents, while optional dependents remain selected.
Unticking a parent leaves its dependencies selected. LibTimsUtilities is not
automatically included solely because the tester is present; Flo declares it
as an optional dependency. ReloadUI applies the setup and disables other
addons, including unlisted ones. Exceptional startup-state behavior was not
separately reported in Tim's in-game results.

If the selected add-on is unloaded, show `[add-on name] not loaded`, with no
test actions or results. If it is loaded but has not opted into testing, show
the selected add-on's identity and the exact status `not enabled for testing`,
with no test actions or results. Never show results belonging to another
add-on in either state. A malformed opted-in provider must be reported as a
provider error, not disguised as `not enabled for testing`.

The selected add-on opts in by exposing `releaseSuite.testEntries` in
`<AddOnName>_Diagnostics`. Its runtime methods are expected under the
corresponding add-on table's `reviewtests` field, as defined by the contract.
If a method is missing, the provider fails and is not testable; do not classify
it as unsupported or add a fallback for a non-conforming provider.

For an opted-in provider, show its declared unit suite, guided-test lists and
UI triggers. Each guided-test list gets its own button and status. Activating
one of these buttons starts that list only, not every guided-test list exposed
by the provider; the compact guided view then remains the step-by-step
interface for that list. Do not invent a guided-test list when the provider
declares none. Utilities are available without starting a review round; show
the Utilities subsection only when the provider declares UI triggers.

Review state belongs to the selected add-on and is represented by the
`testReports` line and matching `testReportsReviewId` in its diagnostics
SavedVariables:

- With no recognized report, unit/guided actions are disabled, their statuses
  read `Nothing new`, and the visible, enabled review button reads
  `Start Review`.
- When a report is `IN PROGRESS`, reloading the UI or changing away and back to
  that add-on adopts its report ID. Enable unit/guided actions and restore
  statuses from result records with that ID; entries without a result for it
  remain `Nothing new`. For each guided list, restore the next step from its
  saved `nextStepNumber` only when that list result has the adopted report ID.
  If a matching older result has no cursor, reset only that list's partial
  summary and resume at step 1 rather than guessing or double-counting.
  A cursor one past the list's last step shows that list as complete for this
  report; starting a new review is required to run it again. A new
  `IN PROGRESS` line without a valid report ID is a provider error. The visible,
  enabled review button reads `Restart Review`.
- When a report is `COMPLETE`, or is a legacy completed summary line with a
  valid ID, show its recorded entry results, disable unit/guided actions, and
  label the visible, enabled review button `Start New Review`. Treat it as
  complete only when every exposed unit/guided result has that same ID. A
  missing/mismatched result for a completed report is a provider error, not a
  successful completed state. A new `COMPLETE` line without a valid report ID
  is a provider error.
- A legacy completed summary line with `testReportsReviewId == nil` counts as
  completed but cannot restore per-entry results or a guided cursor. Show its
  legacy summary as read-only, disable unit/guided actions, and offer the
  enabled `Start New Review` action. The release reader continues to accept the
  legacy line.
- Pressing any review button creates a fresh report ID, writes `IN PROGRESS`,
  distinct from the prior report ID, resets the visible test statuses to
  `Nothing new`, and enables unit/guided actions. Restarting an in-progress
  review abandons that ID; do not delete its saved per-entry results. A
  guided-list button resumes at its saved `nextStepNumber` when its result
  matches the current report ID. For a new report ID, a list starts at step 1
  and its result is replaced as outcomes are recorded. Late callbacks from an
  abandoned report cannot change the active review or its results.

At round start, the tester asks the provider to write
`timestamp | version | IN PROGRESS` and associate the new report ID and runtime
API version. Once every declared unit suite and guided-test list has a
completed result for that ID, including failed results, write
`timestamp | version | x/y tests passed | COMPLETE`. Here `x` counts passing
suite/list entries and `y` counts all exposed suite/list entries. A completed
report can therefore have `x < y`; `COMPLETE` means all entries finished, not
that all passed. UI triggers do not count. This review-specific line counts
unit suites and guided lists, not individual checks; legacy counts retain their
original meaning and are not directly comparable. A legacy final summary line
without `COMPLETE` is also treated as completed when it has a valid report ID
and all exposed result records match that ID.

The separate `Result` area reports round starts, errors and other status
messages. The release tool accepts only completed reports where every test
passed; it rejects `IN PROGRESS` and completed reports with failures. Existing
completed lines without the `COMPLETE` suffix remain readable. Results stay
addon-owned; the tester does not persist test answers or outcomes. The current
panel does not show a separate result-replacement notice.

The compact guided view is a separate existing panel:

```text
+----------------------------------------------------------------------------+
| List 1/1 - Test 1/2: <selected guided-test list>            [Max]       [X] |
| <step instruction or action status>                                        |
| [failure note when Fail is declared] [actions declared for this step]      |
+----------------------------------------------------------------------------+
```

During an active guided run, the compact view hides its Keep cursor mode
checkbox and displays only the actions declared for the current step. When no
guided run is active, it shows the tester title and Keep cursor mode checkbox.
Reloading or changing the target discards transient guided-view state; on
return, the tester restores the next step from that list's saved
`nextStepNumber` for the adopted report ID.

## Preservation and compatibility

- Preserve the existing LibTimsUtilities test behavior, controls, guided UI
  and result ownership. The review report's aggregate count intentionally
  changes to count suite/list entries rather than individual checks.
- Keep the separation between setup choices, tester settings and add-on-owned
  test results while applying the setup changes recorded above.
- Unsupported add-ons are inspected only for loaded identity and opt-in
  status; selecting one must not invoke its code.
- Adding a remembered target to tester settings must preserve unrelated
  SavedVariables. Any data-shape or schema change is subject to plan review;
  no schema bump is assumed.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | Owned add-ons loaded in the current ESO session are selectable, with an eligible remembered but unloaded target retained across reloads. An ineligible saved target is preserved but not displayed as selected. | Offline discovery and persistence tests; Tim reported the dropdown works in game. |
| AC2 | A loaded non-participating add-on shows `not enabled for testing`, with no test actions or stale results. | Offline UI-state tests and in-game observation with an unsupported loaded add-on. |
| AC3 | An unloaded remembered target shows `[add-on name] not loaded`, with no test actions or stale results. | Offline reload/selection tests and approved in-game observation. |
| AC4 | Selecting the opted-in LibTimsUtilities add-on shows only its unit suite, one button and status per declared guided-test list, and its UI triggers; hidden or undeclared entries are not shown. Other loaded, owned non-opted-in add-ons show `not enabled for testing`. A guided-list button resumes only that list at its saved next step for the active report ID. | Offline provider/discovery tests with LibTimsUtilities and an unsupported add-on; approved in-game observation. |
| AC5 | Switching targets when no run is active refreshes the controls and results so they belong only to the selected add-on. | Offline state-transition tests and approved in-game observation. |
| AC6 | Existing LibTimsUtilities test behavior and result ownership remain intact. The review-specific aggregate count represents suite/list entries, not individual checks; the release reader accepts legacy completed lines and explicit `COMPLETE` lines without treating failed or in-progress reports as passing. | Focused regressions and approved in-game checks. |
| AC7 | The test-target selector does not alter setup checkboxes or start tests automatically. | Offline interaction tests and approved in-game observation. |
| AC8 | A selected provider that is opted in but malformed, including a new report line without a valid report ID or an invalid guided-list cursor, produces an explicit error rather than the unsupported state. | Offline boundary-contract tests. |
| AC9 | For a valid opted-in provider, the Tests column has a visible, enabled, state-dependent review button (`Start Review`, `Restart Review` or `Start New Review`), then a Tests subsection with one button per unit suite and guided-test list; test actions are disabled until a review starts and after completion. The review button is hidden for unloaded, non-opted-in or malformed providers. A blank spacer precedes a Utilities subsection with one button per declared UI trigger; utility triggers are not review-test entries. | Offline UI-state tests for unavailable, pre-round, active-round, completed and empty-trigger states; approved in-game observation. |
| AC10 | Pressing Start/Restart creates a non-empty report ID distinct from the prior ID, writes `IN PROGRESS`, enables unit/guided actions and resets their visible statuses without deleting saved results. On reload or target change, an in-progress report is adopted by ID and its saved per-entry statuses and per-list `nextStepNumber` values are restored. Late callbacks for an abandoned ID are ignored. A complete/legacy-completed report is read-only; a legacy completed line with `testReportsReviewId == nil` has no resumable per-entry state but offers Start New Review. | Offline state-transition tests for new, in-progress, resumed, restarted, stale callbacks, complete and nil-ID legacy reports; approved in-game observation. |
| AC11 | The report line is `IN PROGRESS` at round start and gains `COMPLETE` only after every unit/guided entry has an outcome for that report ID, including failures. The final state is written after all result records. The release reader accepts legacy completed lines and explicit completed lines but rejects in-progress or failed reports for release acceptance. | Focused writer, reader and saved-result tests; approved in-game and release-tool checks. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Implement all add-on integrations together or keep each integration independently specified and approved. | Keep integrations separate; this feature uses LibTimsUtilities as its only opted-in provider and shows other non-opted-in add-ons as not enabled. Defer shared Lib support for subscribers and Flobot integration to a separate follow-up. | Tim set the boundary on 2026-12-21: no Flo testing in this feature; the next piece is shared Lib support for subscribed add-ons and adding Lib to Flo. |
| D2 | Use setup checkboxes for test navigation, or provide a separate test-target dropdown. | Keep test selection separate from reload setup. | Tim's earlier decision D4 in the archived draft; retained here. |
| D3 | List only participating add-ons, or list loaded add-ons and represent nonparticipants. | Initially list all loaded add-ons; show `not enabled for testing` for a loaded nonparticipant. | Tim specified all loaded apps on 2026-12-21. Later W1 narrowed the dropdown to owned addons and grouped opted-in entries first; see the wash-up. |
| D4 | Drop an unloaded remembered target, or retain it and explain its state. | Remember the selection across reloads, retain the selected target if unloaded, and show `[add-on name] not loaded`. | Tim's earlier decision D4 in the archived draft; retained here. |
| D5 | Default to an arbitrary loaded add-on or a stable first-launch target; show all controls or only exposed actions. | Default to LibTimsUtilities on first launch and show buttons only for exposed items. | Tim's earlier decision D8 in the archived draft; the Lib integration now verifies the baseline. |
| D6 | Put test definitions/results in the tester or the tested add-on. | Keep definitions and results with each tested add-on; the tester saves only its own settings and operational state. | Tim's earlier decision D5 in the archived draft; retained here. |
| D7 | Define IC scenarios here or discover addon-owned suites. | Discover one unit suite, guided-test lists and UI triggers per provider; individual scenarios belong to each add-on's integration. | Tim's earlier decision D6, updated by the later separate integration-spec decision. |
| D8 | Make contract compliance implicit or record it in addon review. | Keep the opt-in contract reviewable; an adopter declares guided tests or an explicit empty list. | Tim's earlier decision D7; contract checklist now authoritative. |
| D9 | Retain shared history or keep only the latest shared review run. | Keep the latest test result per suite/list, associated with its review ID; addon-specific history remains addon-owned and optional. | Tim's earlier decisions D9 and D15; retained here. |
| D10 | Distribute review requirements across documents or use one authority. | Keep the review-testing contract as the sole authoritative source for tester requirements and evidence rules. | Tim's earlier decision D10; implemented in [the contract](../../../../Processes/ReviewTestingContract.md). |
| D11 | Require a Debug Key test round or use the tester for review tests. | Run opted-in review suites through the tester; add-ons remain able to load and operate without it. | Tim's earlier decision D11; retained here. |
| D12 | Persist every answer/check or store suite/list aggregates. | Store `x/y` and one failure detail per failed check for a suite or guided list; UI triggers do not have results. | Tim's earlier decision D12; retained here. |
| D13 | Store per-addon outcomes separately or under a common diagnostics namespace. | Store results beneath the add-on's existing `releaseSuite` namespace. | Tim's earlier decision D13 and the authoritative contract. |
| D14 | Count individual checks or passed test entries in the release progress line. | Count passed unit suites and guided lists; include failed entries in the total and terminal `COMPLETE` line without counting them as passed; UI triggers do not count. | Tim's earlier decision D14, clarified by the explicit completion state and authoritative contract. |
| D15 | Clear results at addon load or retain them for disk inspection. | Retain latest addon-owned results across reloads and replace a test's earlier result when rerun; the reviewer keeps lasting evidence separately. | Tim's earlier decisions D9 and D15; retained here. |
| D16 | Keep one aggregate Guided Tests action that traverses all declared lists, or provide a separate action for each list? | Provide one button and status per declared guided-test list; activating a button starts only that list. | Tim confirmed separate guided-test-set buttons on 2026-12-21 after confirming the current panel has one aggregate Guided Tests control. |
| D17 | How is an add-on classified as opted in, and what if its required methods are missing? | The `<AddOnName>_Diagnostics.releaseSuite.testEntries` namespace marks it opted in; missing contract methods make it a broken, untestable provider, not an unsupported add-on. | Tim clarified on 2026-12-21 that the namespace is derivable and contract methods are expected. |
| D18 | Reset every review on reload/target change, or adopt the saved in-progress report per add-on? | Adopt the in-progress report ID and restore saved per-entry statuses and per-list next-step cursors; completed reports remain visible read-only until Start New Review; starting/restarting creates a fresh ID and clears visible status tags without deleting saved results. | Tim chose the per-add-on resume behavior on 2026-12-21 and approved persisting each guided list's next step in the target add-on's SavedVariables. |
| D19 | Infer in-progress/completion from mixed result IDs, or write an explicit report state? | Write `IN PROGRESS` at round start and append `COMPLETE` only when every expected entry has an outcome for that ID, including failures. Preserve the release tool's all-passed gate. | Tim approved explicit report-state text on 2026-12-21. |
| D20 | Store guided-list resume position in tester settings or with the add-on-owned list result? | Store `nextStepNumber` in `SVROOT.releaseSuite.guidedTestLists[listId]` alongside the matching `reviewId`; do not duplicate it in tester SavedVariables. | Tim confirmed the target add-on's SavedVariables location on 2026-12-21. |
| D21 | How should a legacy completed line with `testReportsReviewId == nil` affect tester actions? | Treat it as completed and read-only; do not restore per-entry results or a guided cursor; keep test actions disabled and offer the enabled Start New Review action. | Tim decided on 2026-12-21 that this legacy state is completed but cannot be resumed. |

## Feasibility notes

Historical notes from before implementation; the wash-up records subsequent
changes to dropdown filtering and setup behavior.

- The released LibTimsUtilities/TimsPrivateTestSuite integration demonstrates
  the contract for one provider. The tester currently resolves the library by
  its global name in `LibraryTests.lua` and `GuidedTests.lua`.
- Its existing compact guided view already presents provider-declared steps;
  preserve it rather than introducing a second guided workflow.
- Current setup lists in `SetupProfiles.lua` are curated reload profiles, not
  a complete list of currently loaded add-ons. The generic test selector must
  not reuse them as its discovery source.
- The contract maps the selected add-on's canonical identifier to its runtime
  table and `<AddOnName>_Diagnostics` SavedVariables global. Provider
  definitions and results remain under `SVROOT.releaseSuite`; this convention
  makes them discoverable without a per-addon map.
- `Window.xml` currently contains fixed library test controls. Selection and
  provider-specific rendering require a new UI state path, not just changing
  the label.
- Flobot's Blame Game integration is specified separately and is not part of
  this feature's provider testing; it is a follow-up after the Lib project
  implements shared contract support for subscribed add-ons.

## Independent spec review

Reviewer: Independent reviewer; review completed before implementation.
Reviewed document revision/source identity: The approved pre-implementation spec at `be029e2`. Later accepted changes are recorded in the wash-up.

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| Pre-implementation spec review | The independent spec review was completed and the agreed behavior was approved before implementation. | Tim agreed to the spec and directed the work to proceed to implementation. | Complete at the documentation baseline; later changes are recorded in the wash-up. |

## Approvals and acceptance

- Product discussion agreement: Complete; agreed before implementation.
- Explicit spec approval: Complete; Tim directed review followed by implementation.
- Feature acceptance: Tim accepted the feature on 2026-12-21, saying "yes - its done".
- Actual evidence: Tim reported the dropdown works, an interrupted test resumed,
  Start/Restart labels were clear, and after the requested W3/W4 checks,
  "everything works". Exceptional startup states were not separately reported.
  See the [wash-up](<003 TestingArbitraryApps - Post-Implementation Wash-Up.md>)
  for offline results and runtime identities.

Spec approval does not authorize coding. Follow the
[feature development process](../../../../Processes/FeatureDevelopment.md).
