# Testing Arbitrary Apps: implementation plan

Status: PROVISIONAL - independent review and approval pending; coding not authorized
TODO item: [TPS002](../../../../Tasks/TODO.md)
Spec: [feature specification](<001 TestingArbitraryApps - Specification.md>)
Spec review: PENDING
Owner: @Tim-P
Updated: 2026-12-21

## Scope Creep Check

Runtime addon paths prefixed with `Installed\` are relative to ESO's single
`live\AddOns` checkout. Harness and release-tool paths are relative to this
repository root.

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `TimsPrivateTestSuite\Window.xml` | Three-column My addons, Other addons and Tests panel with fixed test controls. | Add the target selector on the second header row, right-aligned opposite Keep cursor mode; move the full-panel Keep cursor control to that row's left edge; add a Tests subsection below Start Review Round and a Utilities subsection for triggers; remove the fixed pre-round prompt. | Adds target selection and dynamic provider groups and changes the full-panel control layout; compact view stays unchanged. | Yes: presents multiple provider states and repositions a control. |
| `TimsPrivateTestSuite\main.lua` | Initializes tester controls and coordinates setup, guided tests and library tests. | Initialize target discovery and selection; refresh the Tests area on selection/load changes. | Coordinates selected-target state. | Yes: adds provider-selection lifecycle. |
| `TimsPrivateTestSuite\LibraryTests.lua` | Hard-coded LibTimsUtilities provider, review round, unit suite, picker trigger and progress. | Resolve the selected provider; implement Start/Restart/New Review state transitions and report completion; show unit/guided entries under Tests and triggers under Utilities. | Removes library-specific runner ownership and adds persisted report adoption. | Yes: becomes provider-neutral and restores review state. |
| `TimsPrivateTestSuite\GuidedTests.lua` | Runs LibTimsUtilities guided-test definitions and displays their steps/results. | Give each list its own Tests button/status and restore the next step from the target add-on's matching `nextStepNumber`. | Removes library-specific ownership and adds per-list controls plus durable resumption. | Yes: becomes provider-neutral and resumable. |
| `TimsPrivateTestSuite\SetupActions.lua` | Validates tester SavedVariables and owns persisted setup selections. | Persist and validate the selected test target while preserving setup selections and unrelated fields. | Adds one tester-owned preference. | Yes: stores target preference. |
| `Installed\LibTimsUtilities\LibTimsUtilities.lua` | Validates persisted release-report lines. | Accept explicit `COMPLETE` lines while retaining legacy completed lines and `IN PROGRESS` validation. | Keeps the provider's report data valid across the new status format. | Yes: extends report validation. |
| `Installed\LibTimsUtilities\LibTimsUtilities_UnitTests.lua` | Writes completed `x/y tests passed` lines through `writeReviewProgress` and stores per-list summaries. | Add `beginReviewProgress`; write `IN PROGRESS` with the report ID/API version; persist `nextStepNumber` with each guided-list outcome; write the final count with `COMPLETE` only after every entry has an outcome. | Makes report lifecycle and guided-list resumption durable. | Yes: extends report writer contract. |
| `AddOns\LibTimsUtilities\Tests\LibraryTests.lua` | Tests provider initialization, result persistence and progress writing. | Cover start/final report states, IDs, API version, legacy lines, completed failures and cursor persistence/validation. | Adds focused writer/validation regressions. | Yes: verifies report lifecycle and guided resumption. |
| `Release Tools\AddonProfile.ps1` | Parses and validates final release-suite summary lines. | Accept the explicit `COMPLETE` suffix and legacy final lines; continue rejecting `IN PROGRESS` and any report where not all tests passed. | Preserves the strict release gate with an explicit completion state. | Yes: extends report parsing. |
| `Release Tools\Test-ReleaseSuiteResult.ps1` | Tests release-suite result parsing and acceptance. | Cover explicit completion, legacy completion, in-progress state and completed failures. | Adds report-state regressions. | Yes: verifies release-reader behavior. |
| `Processes\AddonInterface.md` / `Processes\ReviewTestingContract.md` | Define addon release-report and review-test contracts. | Document `AddOnName` namespaces, `IN PROGRESS`/`COMPLETE` lifecycle, report ID association, per-list `nextStepNumber` and compatibility rules. | Aligns provider, tester and release-reader expectations. | Yes: makes round state and resumption contractual. |
| `TimsPrivateTestSuite\Tests\HarnessTests.lua` | Tests setup, library tests and guided behavior offline. | Cover loaded-addon discovery, the LibTimsUtilities provider, unsupported states, target switching, report adoption and cursor restoration. | Adds selected-provider and resumption regressions. | Yes: covers this feature's single supported provider. |
| `TimsPrivateTestSuite\Tests\Run-HarnessTests.py` | Loads isolated Lua harness tests. | Run the new discovery and selection cases. | None | No |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `TimsPrivateTestSuite\SetupProfiles.lua` | Declares curated reload profiles and optional dependencies. | Keep setup profiles separate from loaded test-target discovery. | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| None currently identified | N/A | Derive the add-on and diagnostics globals from the canonical ESO add-on identifier; no per-addon registry is planned. |

## Specification review boundary

Independent spec review and explicit spec approval are pending. Do not treat
the released LibTimsUtilities integration as approval of the new multi-addon
discovery or lifecycle behavior.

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
- Files/methods and affected callers: `SetupActions.lua`,
  `LibraryTests.lua`, `GuidedTests.lua`, and the authoritative
  `ReviewTestingContract.md`; `Installed\LibTimsUtilities\LibTimsUtilities.lua`,
  `Installed\LibTimsUtilities\LibTimsUtilities_UnitTests.lua`,
  `AddOns\LibTimsUtilities\Tests\LibraryTests.lua`,
  `Release Tools\AddonProfile.ps1` and
  `Release Tools\Test-ReleaseSuiteResult.ps1`.
- Changes: calculate `addon = _G[AddOnName]` and
  `SVROOT = _G[AddOnName .. "_Diagnostics"]` from the selected ESO add-on
  identifier. Enumerate names through `GetAddOnManager()`; an add-on is loaded
  only when its canonical `_G[AddOnName]` table exists. Presence of
  `SVROOT.releaseSuite.testEntries` is the opt-in marker; contract methods are
  under `addon.reviewtests`. Add
  `beginReviewProgress(reviewId, apiVersion)` to write `IN PROGRESS` and
  associate the ID/API version at round start. Write the final
  `x/y tests passed | COMPLETE` line only after every exposed entry has a
  complete result for that ID, including failures. Persist the guided-list
  `nextStepNumber` with its add-on-owned result. A missing method is an
  explicit provider failure, not an unsupported state.
- Method contracts:
  - Proposed selected-provider resolver in `LibraryTests.lua`: derive the
    add-on and diagnostics globals from its canonical identifier, use
    `releaseSuite.testEntries` as the opt-in marker, and resolve the
    contract-defined `reviewtests` methods. No marker means unsupported;
    missing required methods or malformed data are explicit provider errors.
  - `beginReviewProgress` writes the current `reviewId`, runtime API version
    and `IN PROGRESS` line without clearing per-entry results.
  - `writeReviewProgress` writes the final count and `COMPLETE` suffix after
    all unit/guided entries have outcomes. It counts passing entries, not
    individual steps; complete reports with failures remain release failures.
  - After each accepted guided-step outcome, the provider updates
    `guidedTestLists[listId].nextStepNumber` atomically with the list summary.
    It is the next 1-based step; one past the list length means complete. For
    an older matching result without a cursor, resume from step 1 rather than
    inferring position from pass counts or failure details.
  - Bind the tester's remote callback to the active report; re-registering it
    for a new report invalidates late callbacks from the old report, following
    the accepted stale-callback handling in the archived contract plan.
  - `LibTimsUtilities.lua` accepts explicit complete lines and legacy completed
    lines. `Release Tools\AddonProfile.ps1` continues to reject in-progress
    lines and completed reports where passed does not equal total.
- Caller wiring and execution order: tester load initializes discovery after
  ESO addon metadata is available; `GetAddOnManager()` supplies canonical
  identifiers and `_G[AddOnName]` determines loaded state; selection change
  refreshes the Tests area; review-round and entry callbacks use the provider
  captured for that round.
- State and data flow: ESO addon manager names -> loaded-global check and
  diagnostics namespace derivation -> selected LibTimsUtilities provider ->
  contract methods -> add-on-owned results and guided cursor.
- Preservation/error handling: no test starts on selection; no stale results
  cross target boundaries; unsupported and broken-provider states remain
  distinct.
- Verification: provider namespace and error cases, including enabled-but-not
  loaded and loaded-but-not-opted-in states; writer checks for start,
  completion, failed completion, retained per-entry data, cursor advance,
  stale/out-of-order outcomes and missing-cursor fallback; reader checks for
  explicit/legacy completion, in-progress rejection and failed release
  rejection. Run `python .\AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py`
  and `pwsh -File '.\Release Tools\Test-ReleaseSuiteResult.ps1'`.

### Task 2: Add selected-target UI and Lib-provider tests

- Depends on: Task 1.
- Spec coverage: AC1-AC7, AC9-AC10.
- Files/methods and affected callers: `Window.xml`; initialization and UI
  callbacks in `main.lua`; provider resolution and review actions in
  `LibraryTests.lua`; guided definitions and callbacks in `GuidedTests.lua`;
  selection validation in `SetupActions.lua`; `Tests\HarnessTests.lua` and
  `Tests\Run-HarnessTests.py`.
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
  disabled, and leave `Start New Review` enabled; show Restart/New Review
  labels; reset visible statuses and start a fresh ID whenever the review
  button is pressed; keep setup lists, reload choices and Utilities behavior
  unchanged. Only LibTimsUtilities is a supported provider in this feature;
  other addons show `not enabled for testing`.
- Method contracts:
  - Target refresh method in `main.lua`: updates status and visible/enabled
    controls for the selected target without starting a test; adopts an
    in-progress report, restores matching entry results, or shows a completed
    report read-only.
  - Provider-neutral refresh/run methods in `LibraryTests.lua` and
    `GuidedTests.lua`: show unit and per-list guided test buttons under Tests,
    declared UI trigger buttons under Utilities, and route each action through
    the active provider while preserving review IDs and addon-owned results.
    A guided-list button resumes and advances only its corresponding list,
    beginning at the saved `nextStepNumber` for the adopted report ID.
    Report start/restart creates a new ID and writes `IN PROGRESS`; completion
    writes `COMPLETE` only after all unit/guided entries have outcomes,
    including failures. Restore the next step from matching list result counts.
- Caller wiring and execution order: tester initialization -> target list and
  saved selection -> selection callback -> provider refresh -> unit/guided/UI
  callbacks; no setup-profile callback changes.
- State and data flow: selection preference is tester-owned; test definitions,
  test results and progress remain owned by the selected addon.
- Preservation/error handling: preserve LibTimsUtilities behavior and the
  existing setup/reload flow; explicit results/errors replace stale display.
- Verification: offline harness with LibTimsUtilities and unsupported
  add-ons; verify target switching and no cross-provider results; verify that
  choosing a guided-list button resumes the correct list at its saved cursor;
  verify no-report, in-progress adoption, missing-cursor fallback, restart,
  completion with failures and completed-report display; verify selected
  target persistence and additive SavedVariables preservation. No Flobot
  testing is included. In-game selection and UI checks require approval. Run
  `python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py`.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1-AC4 | Tasks 1-2 | `python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py` | Loaded, unsupported, LibTimsUtilities opted-in and switched-target states; correct per-list cursor | PENDING |
| AC5-AC6 | Task 2 | Focused harness regressions and approved in-game checks | Existing Lib flow and setup/reload behavior preserved | PENDING |
| AC7, AC9-AC10 | Task 2 | TimsPrivateTestSuite harness | Selection does not alter setup/start tests; layout and new/resumed/restarted/completed states and cursor restoration behave as specified | PENDING |
| AC8 | Task 1 | Harness malformed-provider cases | Explicit error, not unsupported fallback | PENDING |
| AC11 | Task 1 | LibTimsUtilities library tests and `pwsh -File '.\Release Tools\Test-ReleaseSuiteResult.ps1'` | Start/final line format, legacy compatibility, in-progress and failed-result release rejection | PENDING |

## Independent plan review

Reviewer: PENDING
Reviewed plan/spec revision and source identity: PENDING

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| PENDING | PENDING | PENDING | PENDING |

## Approvals

- Explicit spec approval and revision: PENDING
- Clear GO to implement and plan revision: PENDING

## Implementation record and deviations

No implementation started.

## Independent code review and verification

- Reviewer and reviewed diff/source identity: PENDING
- Findings, corrections, decisions where needed, and re-review: PENDING
- Actual test results and retained evidence: PENDING
- Unavailable checks and remaining limitations: PENDING

## Acceptance and handoff

- Approved in-game test scope: PENDING
- Actual Tim-reported results: PENDING
- Explicit feature acceptance: PENDING
- Current spec, user docs, TODO status, and archive links updated: PENDING
- Commit/merge authorization and outcome: PENDING
- Release: separate process; not authorized by feature acceptance.
