# Testing Arbitrary Apps: implementation plan

Status: IMPLEMENTATION IN PROGRESS - spec agreed and plan review complete
TODO item: [TPS002](../../../../Tasks/TODO.md)
Spec: [feature specification](<001 TestingArbitraryApps - Specification.md>)
Spec review: Complete; agreed before implementation and unchanged since `be029e2`
Owner: @Tim-P
Updated: 2026-12-21

## Scope Creep Check

Paths prefixed with `MAS\`, `TimsPrivateTestSuite\` or `LibTimsUtilities\`
are relative to those repositories. `Installed\` paths are relative to ESO's
single `live\AddOns` checkout and are runtime verification targets, never edit
targets. Harness and release-tool paths prefixed with `MAS\` are relative to
the MAS repository root.

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| [TimsPrivateTestSuite/Window.xml](<https://github.com/timparr/TimsPrivateTestSuite/blob/main/Window.xml>) | Three-column My addons, Other addons and Tests panel with fixed test controls. | Add the target selector on the second header row, right-aligned opposite Keep cursor mode; move the full-panel Keep cursor control to that row's left edge; add a Tests subsection below the review action and a Utilities subsection for triggers; remove the fixed pre-round prompt. | Adds target selection and dynamic provider groups and changes the full-panel control layout; compact view stays unchanged. | Yes: presents multiple provider states and repositions a control. |
| [TimsPrivateTestSuite/main.lua](<https://github.com/timparr/TimsPrivateTestSuite/blob/main/main.lua>) | Initializes tester controls and coordinates setup, guided tests and library tests. | Initialize target discovery and selection; refresh the Tests area on selection/load changes. | Coordinates selected-target state. | Yes: adds provider-selection lifecycle. |
| [TimsPrivateTestSuite/LibraryTests.lua](<https://github.com/timparr/TimsPrivateTestSuite/blob/main/LibraryTests.lua>) | Hard-coded LibTimsUtilities provider, review round, unit suite, picker trigger and progress. | Resolve the selected provider; implement Start/Restart/New Review state transitions and report completion; show unit/guided entries under Tests and triggers under Utilities. | Removes library-specific runner ownership and adds persisted report adoption. | Yes: becomes provider-neutral and restores review state. |
| [TimsPrivateTestSuite/GuidedTests.lua](<https://github.com/timparr/TimsPrivateTestSuite/blob/main/GuidedTests.lua>) | Runs LibTimsUtilities guided-test definitions and displays their steps/results. | Give each list its own Tests button/status and resume only at its matching result's `nextStepNumber`, without rerunning earlier steps. | Removes library-specific ownership and adds per-list controls plus durable resumption. | Yes: becomes provider-neutral and resumable. |
| [TimsPrivateTestSuite/SetupActions.lua](<https://github.com/timparr/TimsPrivateTestSuite/blob/main/SetupActions.lua>) | Validates tester SavedVariables and owns persisted setup selections. | Persist and validate the selected test target while preserving setup selections and unrelated fields. | Adds one tester-owned preference. | Yes: stores target preference. |
| [LibTimsUtilities/LibTimsUtilities.lua](<https://github.com/timparr/LibTimsUtilities/blob/main/LibTimsUtilities.lua>) | Validates persisted release-report lines. | Accept explicit `COMPLETE` lines while retaining legacy completed lines and `IN PROGRESS` validation; preserve and report malformed saved report values rather than removing them. | Keeps the provider's report data valid across the new status format. | Yes: extends report validation and preserves malformed input for diagnosis. |
| [LibTimsUtilities/LibTimsUtilities_UnitTests.lua](<https://github.com/timparr/LibTimsUtilities/blob/main/LibTimsUtilities_UnitTests.lua>) | Writes completed `x/y tests passed` lines through `writeReviewProgress`. | Add `beginReviewProgress`; write `IN PROGRESS` with the report ID/API version and final count with `COMPLETE` only after every entry has an outcome. | Makes report lifecycle durable. | Yes: extends report writer contract. |
| [LibTimsUtilities/LibTimsUtilities_ObservedTests.lua](<https://github.com/timparr/LibTimsUtilities/blob/main/LibTimsUtilities_ObservedTests.lua>) | Owns guided-test result validation, initialization, step execution and outcome recording. | Validate optional `nextStepNumber`; persist it atomically with each accepted guided outcome in `SaveGuidedResult`; preserve malformed results and report explicit errors. | Adds durable guided-list resumption and cursor validation. | Yes: extends guided result ownership. |
| [MAS/AddOns/LibTimsUtilities/Tests/LibraryTests.lua](<../../../../AddOns/LibTimsUtilities/Tests/LibraryTests.lua>) | Tests provider initialization, result persistence and progress writing. | Cover start/final report states, IDs, API version, legacy lines, completed failures, malformed report preservation and cursor persistence/validation. | Adds focused writer/validation regressions. | Yes: verifies report lifecycle and guided resumption. |
| [MAS/Release Tools/AddonProfile.ps1](<../../../../Release Tools/AddonProfile.ps1>) | Parses and validates final release-suite summary lines. | Accept explicit `COMPLETE` only with exactly one non-empty string `testReportsReviewId`, retain legacy final lines, and continue rejecting `IN PROGRESS` and any report where not all tests passed. | Preserves the strict release gate with an explicit completion state and valid report identity. | Yes: extends report parsing. |
| [MAS/Release Tools/Test-ReleaseSuiteResult.ps1](<../../../../Release Tools/Test-ReleaseSuiteResult.ps1>) | Tests release-suite result parsing and acceptance. | Cover explicit completion, missing/empty/non-string report IDs, legacy completion, in-progress state and completed failures. | Adds report-state and report-identity regressions. | Yes: verifies release-reader behavior. |
| [MAS/Processes/AddonInterface.md](<../../../../Processes/AddonInterface.md>) / [MAS/Processes/ReviewTestingContract.md](<../../../../Processes/ReviewTestingContract.md>) | Define addon release-report and review-test contracts. | Already updated in the documentation baseline commit `be029e2`; no further edits planned, and treat the contract as fixed during implementation. | Records the feature's report lifecycle and cursor requirements. | Yes: the feature contract was updated in the baseline docs. |
| [MAS/AddOns/TimsPrivateTestSuite/Tests/HarnessTests.lua](<../../../../AddOns/TimsPrivateTestSuite/Tests/HarnessTests.lua>) | Tests setup, library tests and guided behavior offline. | Cover loaded-addon discovery, the LibTimsUtilities provider, unsupported states, target switching, report adoption, cursor restoration and preservation of earlier outcomes after mid-list resume. | Adds selected-provider and resumption regressions. | Yes: covers this feature's single supported provider. |
| [MAS/AddOns/TimsPrivateTestSuite/Tests/Run-HarnessTests.py](<../../../../AddOns/TimsPrivateTestSuite/Tests/Run-HarnessTests.py>) | Loads isolated Lua harness tests and checks window XML structure. | Update obsolete control/order assertions and report-line fixtures for the new UI and explicit `COMPLETE` form. | Updates harness assumptions to match the feature. | Yes: verifies the changed UI and report format. |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| [TimsPrivateTestSuite/SetupProfiles.lua](<https://github.com/timparr/TimsPrivateTestSuite/blob/main/SetupProfiles.lua>) | Declares curated reload profiles and optional dependencies. | Keep setup profiles separate from loaded test-target discovery. | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| None | N/A | N/A |

## Specification review boundary

Independent spec review and explicit spec approval were completed before
implementation. The agreed spec has not changed since `be029e2`; do not reopen
it unless implementation requires a change to agreed behavior or scope.

## Current implementation and prior art

- `main.lua` calls `InitializeSetupActions`, `InitializeGuidedTests` and
  `InitializeLibraryTests` from the tester's add-on load callback.
- `Window.xml` has My addons, Other addons and Tests columns; its full-panel
  Keep cursor mode checkbox is in the title bar, while the compact view has a
  separate checkbox that is hidden during an active guided run. The test
  column contains Start Review Round, Test Picker, Unit Tests/Guided Tests
  controls and their result labels. The current XML has a fixed pre-round
  prompt; the proposed design removes it because unit/guided buttons are
  disabled until a round starts. The new design adds a Tests subsection below
  Start Review Round and a separate Utilities subsection for UI triggers. The
  proposed selector belongs on a new row below the title, right-aligned
  opposite the moved full-panel checkbox.
- `LibraryTests.lua` resolves only the `LibTimsUtilities` global and owns the
  current review-round callback. `GuidedTests.lua` also resolves that global.
- `Installed\LibTimsUtilities\LibTimsUtilities.lua` already validates both
  `IN PROGRESS` and legacy final summary lines, but its writer only writes a
  final summary. The release-tool reader accepts final counts and rejects
  `IN PROGRESS`; its tests cover both.
- `SetupActions.lua` validates schema-1
  `TimsPrivateTestSuite_SavedVariables` and exposes tester settings through
  `GetPrivateSettings`; it already enumerates ESO add-ons for reload setup.
  Reuse `GetAddOnManager():GetNumAddOns()` and `GetAddOnInfo(index)` to obtain
  canonical names, but determine current-session loaded state from the
  corresponding `_G[AddOnName]` global rather than the enabled setting.
- The opt-in result/data contract is authoritative and UAT-verified with
  LibTimsUtilities. The detailed Lib contract work and evidence remain in
  [the archived contract plan](<../../Archived Plans/TestingAllApps/004 LibTesterContract - Implementation Plan.md>)
  and [its wash-up](<../../Archived Plans/TestingAllApps/005 LibTesterContract - Post-Implementation Wash-Up.md>).
- Flobot's Blame Game is not a provider under test in this feature. The
    separate follow-up is for the LibTimsUtilities project to provide shared
    contract support for subscribed add-ons, then add LibTimsUtilities to Flo.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Hard-code each provider's global in the tester, or derive its globals from the canonical add-on identifier. | Derive `addon = _G[AddOnName]` and `SVROOT = _G[AddOnName .. "_Diagnostics"]`; use `SVROOT.releaseSuite.testEntries` as the opt-in marker. | Agreed: Tim clarified that add-ons have a known namespace and the contract should define the SavedVariables location on 2026-12-21. |
| D2 | Reuse the contract's addon-owned result model, or duplicate results in tester SavedVariables. | Continue reading results from the selected add-on; do not duplicate them in the tester. | Agreed in the authoritative contract and validated for LibTimsUtilities. |
| D3 | Infer round state from result IDs/counts, or write an explicit state to the release report line. | Write `IN PROGRESS` with the new ID at round start and a terminal `COMPLETE` suffix only after every entry has an outcome; keep the release reader's all-passed gate. | Tim approved the explicit start/complete report lifecycle on 2026-12-21. |
| D4 | How to interpret a matching cursorless result when adopting a report. | Follow the fixed contract: only a matching in-progress report uses the older result shape's migration, resetting that list's partial summary and restarting at step 1. Completed reports remain read-only; stale results for another ID are not adopted. Do not add a format marker. | Resolved from [ReviewTestingContract.md](../../../../Processes/ReviewTestingContract.md), “Suite and guided-list result schema”: older cursorless in-progress results restart at step 1. |

## SavedVariables changes and migration

The tester must remember the selected target as required by AC1 and AC3. Add
`selectedTestTarget` to the existing schema-1 settings, default it to
`LibTimsUtilities` when absent, retain an unloaded name, and validate a present
value as a non-empty string at `SetupActions.lua`'s load boundary. Preserve
`setupSelections` and unrelated fields. No schema bump is planned: the current
reader retains the SavedVariables table and mutates named fields without
reconstructing it, so an older schema-1 build ignores and preserves this
additive field. Add an offline regression that exercises this preservation.
Test results and answers remain addon-owned; do not add them to tester
SavedVariables. A `COMPLETE` or legacy final line is usable as a completed
review only when its report ID is valid and every exposed result has that ID;
mixed/missing completed results are malformed provider state.
Guided-list `nextStepNumber` belongs in the target add-on's result, not in this
tester-owned settings table.

## Data, compatibility, and failure contracts

Treat loaded addon identities and SavedVariables data as external inputs. An
absent `releaseSuite.testEntries` marker is the specified unsupported state. A
provider that opts in but violates its method/data contract must surface a
clear error; do not turn broken provider state into the unsupported state.
After boundary validation, call required addon-owned methods directly.

## New assets

N/A.

## Implementation tasks

### Task 1: Implement provider resolution and report lifecycle

- Depends on: None.
- Spec coverage: AC1, AC2, AC8, AC11.
- Files/methods and affected callers:
  `TimsPrivateTestSuite\SetupActions.lua`,
  `TimsPrivateTestSuite\LibraryTests.lua`,
  `TimsPrivateTestSuite\GuidedTests.lua`;
  the fixed `MAS\Processes\ReviewTestingContract.md`;
  `LibTimsUtilities\LibTimsUtilities.lua`,
  `LibTimsUtilities\LibTimsUtilities_UnitTests.lua`,
  `LibTimsUtilities\LibTimsUtilities_ObservedTests.lua`;
  `MAS\AddOns\LibTimsUtilities\Tests\LibraryTests.lua`,
  `MAS\Release Tools\AddonProfile.ps1` and
  `MAS\Release Tools\Test-ReleaseSuiteResult.ps1`.
- Changes: calculate `addon = _G[AddOnName]` and
  `SVROOT = _G[AddOnName .. "_Diagnostics"]` from the selected ESO add-on
  identifier. Enumerate names through `GetAddOnManager()`; an add-on is loaded
  only when its canonical `_G[AddOnName]` table exists. Presence of
  `SVROOT.releaseSuite.testEntries` is the opt-in marker; contract methods are
  under `addon.reviewtests`. Add
  `beginReviewProgress(reviewId, apiVersion)` to write `IN PROGRESS` and
  associate the ID/API version at round start. Write the final
  `x/y tests passed | COMPLETE` line only after every exposed entry has a
  complete result for that ID, including failures. Persist and validate the
  guided-list `nextStepNumber` with its add-on-owned result. Preserve malformed
  saved report values and report the error; do not delete malformed data to
  disguise an invalid provider state. A missing method is an explicit provider
  failure, not an unsupported state.
- Method contracts:
  - Replace the hard-coded `Library()` lookup in
    `TimsPrivateTestSuite\LibraryTests.lua` with a selected-provider resolver:
    derive the add-on and diagnostics globals from the selected canonical
    identifier, use `releaseSuite.testEntries` as the opt-in marker, and
    resolve the contract-defined `reviewtests` methods. No marker means
    unsupported; missing required methods or malformed data are explicit
    provider errors.
  - `beginReviewProgress` writes the current `reviewId` and runtime API
    version before writing the `IN PROGRESS` line, without clearing per-entry
    results.
  - `writeReviewProgress` writes the final count and `COMPLETE` suffix after
    all unit/guided result records have been saved; it writes the final line
    last. It counts passing entries, not individual steps; complete reports
    with failures remain release failures.
  - `AggregateProgress` checks every exposed unit suite and guided list for a
    complete result associated with the active report ID. It calls
    `writeReviewProgress` only when all entries have outcomes; its passed count
    includes only entries whose checks all passed. Intermediate or failed
    results do not prematurely write a final line.
    The tester checks completion after either a pass or fail outcome.
  - In `LibTimsUtilities_ObservedTests.lua`, `InitializeReviewTestData`
    validates each guided result against its declared list after the generic
    `IsValidReviewResult` check. Require `total == #guidedTests`; when present,
    `nextStepNumber` must be an integer in `1..#guidedTests + 1` and satisfy
    `nextStepNumber - 1 == passed + #failures`. A cursorless record is accepted
    as the contract-defined older result shape but is not changed during
    initialization. The tester applies that legacy migration only when adopting
    an in-progress report and the result's ID matches. Completed reports remain
    read-only, and a result for another ID is not adopted. The contract does
    not distinguish an older result from a current result whose cursor was
    removed; follow its explicit migration rule. Invalid bounds or disagreement
    with recorded outcomes are malformed provider data and must produce an
    explicit error, not be treated as a missing cursor or silently reset.
  - `SaveGuidedResult` updates `guidedTestLists[listId].nextStepNumber`
    atomically with the list summary after each accepted pass/fail. The cursor
    is the next 1-based step; one past the list length means complete.
    `InitializeReviewTestData` validates each saved guided result against its
    current list definition. Preserve and report malformed results and a
    malformed `guidedTestLists` container; do not replace them with an empty
    table. A malformed saved value blocks provider actions until corrected.
    `TriggerTestStep` must reject a malformed existing result before either
    reset path can replace it. For step 1, a valid result may be intentionally
    reset when that list is explicitly started. For step numbers greater than
    1, require a saved result for the active report ID with
    `nextStepNumber == stepNumber`; a missing result, mismatched ID, or
    inconsistent cursor is an explicit malformed-provider error, never a
    reset to zero.
  - `addon.AdvanceGuidedTestEntry` runs the completion check after every
    accepted outcome, including a failure on the final step. The unit-result
    callback also runs it for any completed unit suite, whether passed or
    failed; completion is gated on all entry outcomes, not on all-pass status.
  - For a matching older result without a cursor in an adopted `IN PROGRESS`
    report, follow the fixed contract: reset only that list's partial summary
    and restart at step 1; do not infer position from pass counts or failure
    details. Do not reset cursorless results for `COMPLETE` or legacy-completed
    reports. Results with a different report ID are stale and are not adopted;
    they are replaced only when the user explicitly starts that list in a new
    report. This migration is distinct from malformed cursor or result data,
    which must remain untouched and block the action.
  - `InitializeDiagnostics` validates `testReports` together with its
    `testReportsReviewId`: a new `IN PROGRESS` line requires a valid associated
    ID. Preserve malformed values and report the invalid data instead of
    clearing it. The tester's provider resolver must surface malformed report
    data as an explicit provider error, not classify it as unsupported.
  - Bind the tester's remote callback to the active or adopted report before
    any guided step is triggered; re-registering it for a new report
    invalidates late callbacks from the old report, following the accepted
    stale-callback handling in the archived contract plan.
  - `LibTimsUtilities.lua` accepts explicit complete lines and legacy completed
    lines. The release reader continues to reject in-progress lines and
    completed reports where passed does not equal total.
- Caller wiring and execution order: tester load initializes discovery after
  ESO addon metadata is available; `GetAddOnManager()` supplies canonical
  identifiers and `_G[AddOnName]` determines loaded state; selection change
  refreshes the Tests area; review-round and entry callbacks use the provider
  captured for that round. On reload, adopt the saved report, bind its remote
  callback with `SetRemote`, then allow the selected list's current cursor step
  to call `TriggerTestStep`; never trigger earlier steps.
- State and data flow: ESO addon manager names -> loaded-global check and
  diagnostics namespace derivation -> selected LibTimsUtilities provider ->
  contract methods -> add-on-owned results and guided cursor.
- Preservation/error handling: no test starts on selection; no stale results
  cross target boundaries; unsupported and broken-provider states remain
  distinct; malformed saved reports/results and containers remain intact and
  surface explicit provider errors.
- Verification: provider namespace and error cases, including enabled-but-not
  loaded and loaded-but-not-opted-in states; writer checks for start,
  completion, failed completion, retained per-entry data, cursor advance,
  stale/out-of-order outcomes, missing-cursor fallback, out-of-range and
  outcome-mismatched cursor rejection, and step-1 rejection without mutation
  of malformed saved results or containers. Verify step>1 rejects a missing
  result, mismatched report ID or wrong cursor without resetting it. Verify a
  cursor mismatch such as saved step 3 requested as step 2; verify a final
  failed outcome stores cursor `n + 1` and marks the list complete.
  Reader checks cover explicit/legacy completion, malformed report
  preservation, in-progress rejection and failed release rejection. Run
  `python .\AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py` and
  `pwsh -File '.\Release Tools\Test-ReleaseSuiteResult.ps1'` from MAS.

### Task 2: Add selected-target UI and Lib-provider tests

- Depends on: Task 1.
- Spec coverage: AC1-AC7, AC9-AC10.
- Files/methods and affected callers: `TimsPrivateTestSuite\Window.xml`;
  initialization and UI callbacks in `TimsPrivateTestSuite\main.lua`;
  provider resolution and review actions in
  `TimsPrivateTestSuite\LibraryTests.lua`; guided definitions and callbacks in
  `TimsPrivateTestSuite\GuidedTests.lua`; selection validation in
  `TimsPrivateTestSuite\SetupActions.lua`;
  `MAS\AddOns\TimsPrivateTestSuite\Tests\HarnessTests.lua` and
  `MAS\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py`.
- Changes: add the selector on the right of the new second header row; move
  full-panel Keep cursor mode to the left of that row; list currently loaded
  addons; show the exact unsupported message; put Start Review Round at the
  top of Tests, then a Tests subsection with Unit Tests and one button per
  guided list; make each guided-list button start only its own list; add a
  separate Utilities subsection with one button per declared UI trigger;
  disable unit/guided buttons until a review round starts and remove the fixed
  prompt; adopt in-progress report IDs on reload/target return and hydrate
  entry statuses and guided-list cursors; preserve completed results as
  read-only; for a legacy completed line with `testReportsReviewId == nil`,
  show its summary without per-entry or cursor restoration, keep test actions
  disabled, and leave `Start New Review` enabled; show the applicable
  `Restart Review` and `Start New Review` labels; reset visible statuses and
  start a fresh ID whenever the review button is pressed; keep setup lists,
  reload choices and Utilities behavior
  unchanged. Only LibTimsUtilities is a supported provider in this feature;
  other addons show `not enabled for testing`.
- Method contracts:
  - `SetupActions.lua` `LoadSettings` validates an optional non-empty
    `selectedTestTarget` string without requiring that the remembered target
    currently be loaded; preserve unrelated saved fields. The target selection
    callback writes only `selectedTestTarget`.
  - `LibraryTests.lua` `InitializeLibraryTests` populates the target selector
    from `GetAddOnManager()` and wires selection changes; `RefreshLibraryTests`
    resolves the selected provider and updates the review, unit and utility
    controls without starting tests. Malformed `testReports`, IDs, results or
    cursors surface an explicit provider error and hide review actions; they
    are not reported as unsupported.
  - `main.lua` `OnAddonLoaded` initializes setup, guided and library controls
    in load order; `ShowWindow` continues to refresh the selected target before
    display.
  - `LibraryTests.lua` `StartReviewRound` creates a fresh report ID, binds
    callbacks to it, and calls the provider's start writer; saved-report
    adoption validates the report and binds its remote with `SetRemote` before
    a guided step can resume. `RunUnitTests` and the UI-trigger handler route
    actions only through the selected provider.
  - `GuidedTests.lua` modifies the existing `InitializeGuidedTests`,
    `StartConfirmed` and `GetGuidedTestState` methods: wire one action per list,
    accept a `listId`, validate that list's saved result, and initialize its
    step index from the matching cursor. Trigger the current step after remote
    binding, never any earlier step. `GetGuidedTestState(listId)` advances only
    that selected list and does not chain into another list.
  - Provider-neutral refresh/run methods in `LibraryTests.lua` and
    `GuidedTests.lua`: show unit and per-list guided test buttons under Tests,
    declared UI trigger buttons under Utilities, and route each action through
    the active provider while preserving review IDs and addon-owned results.
    Modify the existing `AdvanceGuidedTestEntry` caller to coordinate only the
    selected list. A guided-list button starts only its selected list. For a
    matching saved result, initialize the step index to its validated
    `nextStepNumber` and do
    not call `TriggerTestStep` for earlier steps; this prevents step 1 from
    clearing outcomes already recorded for the active report. A cursor one past
    the list length displays the list as complete without rerunning it. A
    matching cursorless result in an adopted `IN PROGRESS` report follows the
    fixed contract: reset only that list's summary and start at step 1.
    Completed reports remain read-only and never reset cursorless results;
    results for another ID are ignored for resumption.
    An invalid cursor produces an explicit provider
    error. Inconsistent saved counts/cursors never produce a silent
    `(false, false)` advance result; surface an explicit error to the user.
    Report start/restart creates a new ID and writes `IN PROGRESS`; completion
    writes `COMPLETE` only after all unit/guided entries have outcomes,
    including failures. Do not infer the cursor from matching list result
    counts.
- Caller wiring and execution order: tester initialization -> target list and
  saved selection -> selection callback -> provider refresh -> unit/guided/UI
  callbacks; no setup-profile callback changes.
- State and data flow: selection preference is tester-owned; test definitions,
  test results and progress remain owned by the selected addon.
- Preservation/error handling: preserve LibTimsUtilities behavior and the
  existing setup/reload flow; explicit results/errors replace stale display.
  Malformed saved results remain intact, including when a step-1 action would
  otherwise reset them.
- Verification: update the harness's XML assertions for the new controls and
  layout, and update report fixtures to include `COMPLETE`. Stubs in
  `HarnessTests.lua` must implement `beginReviewProgress`, final
  `writeReviewProgress`, and per-list `nextStepNumber` results. Test target
  switching and no cross-provider results; after recording step 1, reload and
  resume at step 2 without changing the prior `passed`/`failures` summary;
  cover the contract-defined cursorless migration for an in-progress matching
  ID, unchanged cursorless results in completed reports, stale mismatched IDs,
  invalid-cursor error, cursor `n + 1`,
  including after a final failure, cursor/outcome mismatch and range errors,
  malformed result/container
  preservation when starting at step 1, step>1 missing/mismatched result and
  cursor mismatch rejection, malformed `testReports` reporting,
  restart, completion after a final failure, and completed-report display.
  Assert the review button is hidden for unloaded, non-opted-in and malformed
  providers; cover the empty-trigger state and exact `Start Review`,
  `Restart Review` and `Start New Review` labels. Verify selected-target
  persistence and additive SavedVariables preservation.
  No Flobot testing is included. In-game selection and UI checks require
  approval. Run `python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py`
  from MAS.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1-AC4 | Tasks 1-2 | `python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py` | Loaded, unsupported, LibTimsUtilities opted-in and switched-target states; correct per-list cursor and resume call sequence | Offline harness: PASS (19/19); in-game acceptance: PENDING |
| AC5-AC6 | Task 2 | Focused harness regressions and approved in-game checks | Existing Lib flow and setup/reload behavior preserved | Offline harness coverage: PASS; in-game acceptance: PENDING |
| AC7, AC9-AC10 | Task 2 | TimsPrivateTestSuite harness | Selection does not alter setup/start tests; hidden actions for unloaded, non-opted-in and malformed providers; exact review-button labels; empty-trigger, new/resumed/restarted/completed states and cursor restoration | Offline harness: PASS (19/19); in-game acceptance: PENDING |
| AC8 | Tasks 1-2 | Lib and tester harness malformed-provider cases | Malformed reports/results/cursors produce explicit errors, remain unchanged, and are not classified as unsupported | Offline harness and library tests: PASS (19/19 and 31/31); in-game acceptance: PENDING |
| AC11 | Task 1 | LibTimsUtilities library tests and `pwsh -File '.\Release Tools\Test-ReleaseSuiteResult.ps1'` | Start/final line format, legacy compatibility, in-progress and failed-result release rejection | Library tests: PASS (31/31); release-reader tests: PASS (21 assertions); in-game acceptance: PENDING |

## Independent plan review

Reviewer: rubber-duck agent (initial review and three focused re-reviews complete)
Reviewed plan/spec revision and source identity: MAS plan/spec commit `be029e2`; TimsPrivateTestSuite source commit `800abb0`; LibTimsUtilities source commit `4aa3322`. Reviewed source commits match the installed runtime files.
The second focused re-review confirmed F1-F6 and N1-N5 resolved, and found
that B1 and B2 needed one additional non-step-1 guard. It also raised B-1
and D4. B-1 is addressed below; D4 is resolved by the fixed contract's
cursorless legacy migration rule. The final focused re-review found no
blocking issues and requested three clarifications, now incorporated: gate
cursorless migration on a matching in-progress report, preserve completed
results, and test the cursor mismatch branch explicitly. The final bounded
check confirmed these corrections with no remaining blocking or
Tim-dependent questions. Explicit spec approval and GO to implement are
recorded as complete below.

### Questions raised by findings

| Question | Related findings | Answer and evidence |
|---|---|---|
| Q1. Which Lib method owns writing each guided outcome and its resume cursor? | F1 | `SaveGuidedResult` in `LibTimsUtilities_ObservedTests.lua` owns guided outcomes; update it to save `nextStepNumber` atomically with the summary. |
| Q2. Where should cursor validation live, and what should invalid cursor data do? | F1, F6, NB-1 | Keep generic shape validation in `IsValidReviewResult`; do list-aware length, cursor-range and outcome-count validation in `InitializeReviewTestData`, which has the definitions. Invalid data is an explicit provider error under AC8. |
| Q3. How does a resumed list avoid erasing saved results? | F2 | Initialize the selected list at its matching `nextStepNumber` and do not call `TriggerTestStep` for earlier steps; step 1 resets a list's results. |
| Q4. What do missing, terminal, and invalid cursors mean? | F2, F6, D4 | `n + 1` means complete; an invalid cursor is an explicit provider error. A matching cursorless result uses the fixed migration only for an adopted in-progress report; completed reports remain unchanged, and another report ID is not adopted. |
| Q5. Which harness assumptions must change? | F3 | Update XML control/order assertions, final report fixtures to include `COMPLETE`, provider stubs for round start/callbacks and cursor state, and the mid-list resume regression. |
| Q6. How are source, MAS, and live-runtime paths distinguished? | F4 | Prefix source paths with their repo names, MAS tools/harness paths with `MAS\`, and reserve `Installed\` for live-runtime verification only. |
| Q7. How is malformed saved report text handled? | F5 | Preserve the malformed value and report the invalid data; do not clear it during initialization, following the saved-data validation rules. |
| Q8. What makes a guided cursor consistent with its saved outcomes? | B1, F2, F6 | `InitializeReviewTestData` has the list definitions; require `total == #guidedTests`, cursor bounds and `nextStepNumber - 1 == passed + #failures`. Reject out-of-range or inconsistent cursors explicitly. |
| Q9. May a step-1 start overwrite malformed saved guided data? | B2 | No. Saved-data rules require preservation and reporting. Reject malformed records/containers before mutation. The separately recognized cursorless legacy shape follows the fixed contract's migration rule. |
| Q10. What must happen before resuming the saved cursor? | N1, N2 | Adopt the report, call `SetRemote`, then trigger only the current cursor step. This follows the provider's runtime assertion that a remote callback is registered. |
| Q11. Which guided-state methods are new versus modified, and should lists chain? | N3 | Modify existing `GetGuidedTestState` to take a list ID and advance only that list; modify existing `AdvanceGuidedTestEntry` wiring. Per-list behavior is required by the agreed spec. |
| Q12. Which UI and malformed-report cases need explicit harness assertions? | N4, N5 | AC8-AC9 require explicit malformed-provider errors and hidden review actions for unavailable/malformed states; add those cases and the empty-trigger state to Task 2 verification. |
| Q13. How can legacy cursorless data be distinguished from a current result whose cursor was lost? | D4 | The fixed contract defines the older cursorless shape as a migration only for a matching in-progress report. Completed reports remain read-only; another report ID is stale and not adopted. Follow that behavior without a marker; a removed cursor on a matching in-progress result remains indistinguishable from legacy data. |

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| F1 (Q1, Q2): Cursor write and validation owners were missing or assigned to the wrong file. | `SaveGuidedResult`, `InitializeReviewTestData` and `IsValidReviewResult` are in `LibTimsUtilities_ObservedTests.lua`. | Not required; answered from source. | Confirmed resolved in the second re-review. |
| F2 (Q3, Q4, Q8): Resume started at step 1, which would call `TriggerTestStep` and clear saved list results; cursor count consistency was underspecified. | `StartConfirmed` initializes `stepIndex = 1`; `TriggerTestStep` resets results for step 1; outcomes are recorded in `SaveGuidedResult`. | Not required; answered by the agreed resume behavior and persisted outcome shape. | Final bounded check confirmed cursor-based resume and the non-step-1 result guard. Resolved. |
| F3 (Q5): The harness runner was marked unchanged despite obsolete window-control assertions and final-report fixtures. | `Run-HarnessTests.py` checks old control names/order and report strings without `COMPLETE`. | Not required; update follows current spec. | Confirmed resolved in the second re-review. |
| F4 (Q6): Runtime, source-repository and MAS paths were ambiguous. | The plan mixed bare addon paths, `Installed\` paths and MAS-root test/tool paths. | Not required; repository roots and runtime checkout are established. | Confirmed resolved in the second re-review. |
| F5 (Q7, Q12): Invalid persisted report text was logged and then removed; tester handling was unspecified. | `InitializeDiagnostics` sets malformed `testReports` to `nil`; AC8 requires explicit malformed-provider errors. | Not required; saved-data rules and AC8 settle behavior. | Final bounded check confirmed preservation and tester-side error handling. Resolved. |
| F6 (Q2, Q4, Q8): Cursor validity and invalid-cursor behavior were underspecified; fallback would conflict with AC8. | Generic validation lacked cursor checks; AC8 requires explicit malformed-provider errors. | Not required; follow AC8 and validate against the declared list. | List-aware bounds and outcome consistency are specified; cursorless migration follows the fixed contract. |
| B1 (Q8): Cursor range and recorded outcome count could not be checked by the result-only validator. | `InitializeReviewTestData` has the list definitions; tester `GetGuidedTestState.advance` previously returned `(false, false)` for a count mismatch. | Not required; add list-aware validation and explicit error behavior. | Confirmed resolved in the second re-review; cursor consistency and non-silent errors are explicit. |
| B2 (Q9): Step 1 could overwrite a malformed saved result before reporting it. | `TriggerTestStep` resets the result at step 1; saved-data rules require malformed data preservation and reporting. | Not required; block and preserve rather than silently overwrite. | Final bounded check confirmed the step-1 and non-step-1 guards. Resolved. |
| N1-N2 (Q10): Resume call and remote-registration order were ambiguous. | `TriggerTestStep` asserts `reviewtests.remote` exists; prior cursor steps must not run. | Not required; verified method contract. | Confirmed resolved in the second re-review. |
| N3 (Q11): Existing methods/signatures and cross-list chaining were not described precisely. | `AdvanceGuidedTestEntry` already exists; `GetGuidedTestState()` currently has no list argument and advances across lists. | Not required; per-list actions are already agreed behavior. | Confirmed resolved in the second re-review. |
| N4-N5 (Q12): Harness coverage omitted unavailable/empty-trigger UI states and tester handling of malformed `testReports`. | AC8-AC9 specify these observable states; current plan did not name all assertions. | Not required; acceptance criteria settle behavior. | Confirmed resolved in the second re-review; required assertions are listed. |
| B-1 (Q8): The non-step-1 `TriggerTestStep` branch could reset a missing or mismatched result to zero. | Live `LibTimsUtilities_ObservedTests.lua` resets when the result is absent or its `reviewId` differs. | Not required; an active cursor requires an existing matching result. | Final bounded check confirmed the matching-ID/cursor guard and regression. Resolved. |
| D4 (Q13): A current-format result missing only its cursor is indistinguishable from an old result without a format marker. | The fixed contract explicitly specifies the older matching in-progress migration; the spec makes completed reports read-only and requires matching report IDs. | Not required; the contract and spec settle the behavior. | Migrate only a matching in-progress result; do not mutate completed results or adopt a different ID. Do not add a marker or reopen the contract. |
| NB-1 (Q2, F6): Earlier wording attributed list-aware validation to `IsValidReviewResult`. | That validator receives a result; `InitializeReviewTestData` has list definitions. | Not required; align the plan with source. | Corrected Q2 and F6 to distinguish generic from list-aware validation. |
| NB-2: Review status text could remain stale after re-review. | The second review resolved N1-N5 and F1-F6; later changes still required a focused re-review. | Not required; record review cycles accurately. | The final bounded check confirmed the latest edits; review status is updated. |
| NB-3 (B-1): The non-step-1 reset branch was not named. | Live `TriggerTestStep` resets if the result is missing or has a different report ID. | Not required; same resolution as B-1. | The current plan explicitly covers both reset branches and adds the regression. |
| Suggestion: Assert terminal cursor after final failure. | Existing verification covered completion after failure but not the `n + 1` cursor explicitly. | Not required; follows the cursor contract. | Added an assertion for `n + 1` after the final failed outcome. |
| N-6 (Q4, Q13): The cursorless legacy migration needed an explicit in-progress state gate. | The contract's migration applies to older in-progress results; completed reports are read-only. | Not required; settled by the fixed contract and spec. | Final bounded check confirmed migration is gated by matching `IN PROGRESS` state and ID; completed results remain unchanged. Resolved. |
| N-7 (Q4, Q13): Task 2 omitted the “older in-progress” qualifier and the stale-ID rule. | The contract requires matching report IDs for resume; older results with another ID are not adopted. | Not required; settled by the fixed contract. | Final bounded check confirmed migration applies only to the matching in-progress report and ignores other IDs. Resolved. |
| N-8 (Q8): Cursor mismatch testing did not name the core mismatch case. | A saved cursor of 3 requested as step 2 must be rejected, not reset. | Not required; follows the cursor contract. | Final bounded check confirmed the explicit Lib-side regression. Resolved. |

## Approvals

- Explicit spec approval and revision: Complete; Tim approved the agreed spec before implementation; current spec remains unchanged since `be029e2`.
- Clear GO to implement and plan revision: Complete; Tim directed review followed by implementation and later instructed that resolved findings be handled and work continue; plan review found no remaining blockers.

## Implementation record and deviations

Implementation is complete on the existing feature branches; independent code
review is complete, and in-game acceptance remains pending.

- LibTimsUtilities now writes explicit `IN PROGRESS` and `COMPLETE` report
  states and stores guided-list cursors with accepted outcomes. Initialization
  preserves malformed report/result data and reports invalid values.
- The MAS release reader accepts explicit `COMPLETE` lines while retaining
  legacy-line acceptance and the all-passed gate.
- The tester persists its selected target, discovers loaded add-ons, validates
  opted-in providers, restores in-progress reports and guided cursors, and
  exposes per-list Tests and UI-trigger Utilities controls. Its guided runner
  now resolves the selected provider instead of LibTimsUtilities directly.
- The harness runner accepts explicit source-checkout paths for the tester and
  library plus manifest roots for addons without MAS release profiles. This was
  needed to validate the actual working checkouts in the current environment;
  it does not change addon runtime behavior or feature scope.
- Verification commands and actual results:
  - `python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py` with
    source-checkout and manifest-root overrides: 19/19 isolated Lua 5.1 tests
    passed, including both real-library integrations.
  - `python .\AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py --addon-root
    <LibTimsUtilities source checkout>`: 31/31 isolated Lua 5.1 tests passed.
  - `pwsh -File '.\Release Tools\Test-ReleaseSuiteResult.ps1'`: 21 assertions
    passed, including explicit-completion report-ID validation.
  - `Window.xml` parsed successfully; the harness runner passed Python AST
    syntax validation.
- No product or data-contract deviations from the approved plan.

## Independent code review and verification

- Reviewer and reviewed diff/source identity: `test-suite-review` (independent
  code-review agent), reviewing the implementation changes on the existing
  feature branches against the agreed spec and ReviewTestingContract.
- Finding: the MAS release reader accepted an explicit `COMPLETE` line without
  a non-empty `testReportsReviewId`. This contradicted the report contract and
  the spec's requirement that `COMPLETE` have a valid ID. No user decision was
  needed.
- Correction: explicit `COMPLETE` reports now require exactly one non-empty
  string report ID; legacy completed lines without the suffix remain accepted.
  Regression tests cover missing, empty and non-string IDs. The release-reader
  suite passes 21 assertions.
- Focused independent re-review: `test-suite-review` confirmed the finding is
  resolved, verified rejection of missing, empty, numeric and duplicate IDs,
  confirmed legacy completed lines remain accepted, and reported no remaining
  correctness issue.
- Required re-runs: tester harness 19/19 and LibTimsUtilities tests 31/31
  passed after the final tester edits; release-reader tests passed 21
  assertions after the parser correction.
- Unavailable checks and remaining limitations: In-game acceptance remains
  pending Tim's observed results.
- Initial in-game attempt: startup failed because the dropdown container was
  called as though it exposed `SetEnabled`. The fix calls the combo-box
  object's method instead; the harness now models this API and covers both
  valid and invalid settings. The pre-fix harness reproduced the error; the
  corrected installed runtime passes 20/20 harness checks. `test-suite-review`
  independently reviewed the correction and found no significant issues.
- Corrected runtime: the installed manifest and runtime files match the source
  checkouts. SHA-256 identities of their ordered file-hash lists are
  `F2159B5691118B16E252049AB03A9F87CCC05EC46F613B80B676A057FE95D846`
  for TimsPrivateTestSuite and
  `719BC0751029F07BE6D04B14025F66922AC392E3CF7BF65AD159615603230E97`
  for LibTimsUtilities. In-game retry remains pending.

## Acceptance and handoff

- In-game test scope: Agreed; retry the selected-provider, review and resume
  checks after reloading the corrected runtime.
- Actual Tim-reported results: PENDING
- Explicit feature acceptance: PENDING
- Current spec, user docs, TODO status, and archive links updated: PENDING
- Commit/merge authorization and outcome: PENDING
- Release: separate process; not authorized by feature acceptance.
