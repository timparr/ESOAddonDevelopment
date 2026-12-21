# LibTimsUtilities and Tester Contract Compliance: implementation plan

Status: IMPLEMENTATION COMPLETE - in-game acceptance passed; release evidence recorded
TODO item: [TPS002](../../../../Tasks/TODO.md)
Requirements: [authoritative opt-in review-testing contract](../../../../Processes/ReviewTestingContract.md)
Parent feature: [Testing All Apps specification](<../../Current Plans/TestingAllApps/001 TestingAllApps - Specification.md>)
Parent plan: [Testing All Apps implementation plan](<../../Current Plans/TestingAllApps/002 TestingAllApps - Implementation Plan.md>)
Release evidence: [Post-implementation wash-up](<005 LibTesterContract - Post-Implementation Wash-Up.md>)
Owner: @Tim-P
Updated: 2026-12-21

## Scope

Make LibTimsUtilities and TimsPrivateTestSuite expose and store their tests
and results as the contract specifies. The contract is the specification:
change only what does not conform, preserving other behavior. Do not change
InventoryCompanion or broaden the contract in this work.

## Plan

Implement only the provider/tester mismatches against the contract.

1. **Publish the provider surface.** `SVROOT` is
   `LibTimsUtilities_Diagnostics`; `LibTimsUtilities.lua` initializes it in
   its addon-loaded handler after the manifest files load. Refresh
   `SVROOT.releaseSuite.testEntries` on each library load, preserving other
   SavedVariables fields. In `LibTimsUtilities_ObservedTests.lua`, publish the
   existing `messaging` scenario as a one-step guided list and the existing
   `picker` action as a UI trigger. Implement
   `reviewtests.SetRemote`, `TriggerUI`, `TriggerTestStep`, `onPass` and
   `onFail` there. `TriggerUI("picker")` opens the picker through the
   library-owned action, not a direct tester call.
2. **Implement unit results and progress.** In
   `LibTimsUtilities_UnitTests.lua`, implement
   `reviewtests.TriggerUnitTests(reviewId)` using the existing five unit
   checks. Retain `RunReleaseUnitTests()` for the debug binding and direct
   library tests, but do not let it write contract progress. Store the
   latest contract result at
   `LibTimsUtilities_Diagnostics.releaseSuite.unitSuite` with the supplied
   ID, counts and one detail per failure. Do not write the old per-check
   summary to `releaseSuite.testReports` from the unit runner. Validate
   nonempty string `reviewId` values at provider method boundaries.
   `reviewtests.writeReviewProgress(reviewId, passed, total)` writes the
   existing line format and `testReportsReviewId`; its counts are passing
   suites/lists, never individual checks. Do not write a progress line for a
   failed result.
3. **Start and wire a tester round.** Add a “Start Review Round” action in
   `Window.xml`; `main.lua` creates a new nonempty ID from the timestamp,
   game-time clock and in-session round counter when pressed and holds it in
   memory until the next round. `InitializeLibraryTests` registers the
   tester's `remote` before enabling actions; each round creates a new
   round-bound remote closure and registers it with `SetRemote`. Pass the
   active ID to every provider call. Keep unit/guided actions disabled until a
   round has started; UI triggers may remain available. On round start, set
   the new active ID, increment the tester attempt generation, clear the
   displayed/current guided step, register the new remote, and only then
   cancel any prior observed run. In `main.lua`'s addon-load handler initialize
   `GuidedTests` before `LibraryTests`. Guard registration and test actions
   when the optional library/API is unavailable.
4. **Move guided state to the provider.** In `GuidedTests.lua`,
   `StartConfirmed` reads `releaseSuite.testEntries`; `UpdateControls` and
   `Finish` display addon-owned results. Call `TriggerTestStep` at step start
   and rerun, and call `onPass`/`onFail` for user actions. `onPass` returns
   acceptance or a refusal reason; the tester displays a refusal and leaves
   that step unpassed. Store list results at
   `releaseSuite.guidedTestLists.messaging`; replace the result when a new
   round/list run starts. Move the picker button to `TriggerUI("picker")`.
   The tester's `remote.advanceTestEntry(stepId)` advances only the current
   step after a result is stored and reads the addon-owned result; never use it
   as a readiness notification. While the asynchronous check is still
   running, keep the human actions available; `onPass` refuses with a reason,
   which the tester displays while leaving the step active. Once the check
   succeeds, `onPass` stores the human result before the addon calls
   `remote.advanceTestEntry`. `onFail` is accepted even while the check is
   running: invalidate that attempt before cancelling it, store the human
   failure, and advance exactly once. Automatic failures are stored and
   advanced by the addon. Call `writeReviewProgress` only after a
   passing suite/list, using only results whose `reviewId` matches the current
   round to compute aggregate passed and exposed counts. Ignore an advance
   notification if its captured round ID is no longer current. UI triggers do
   not count. Unit completion uses `"unitTests"`.
5. **Replace stale outcomes and verify.** Never roll back a failed or
   interrupted run to an earlier passing result. Capture the `reviewId` and
   registered remote for each unit or guided attempt; compare both with the
   current values before storing, notifying or advancing. Re-registering a
   new round-bound remote invalidates the provider's active guided attempt,
   including a step that has finished its automatic check and is waiting for
   human Pass/Fail. On a new round, clear the tester's displayed step and
   captured actions, invalidate its attempt generation, and cancel any
   in-flight observed run. `onPass`/`onFail` require the current review ID and
   active guided-test ID; tester action handlers also compare their captured
   review ID and attempt generation before calling them. An old-round
   cancellation callback or human action is ignored, while a same-round
   cancellation, rate limit or error is stored as a failure. The round-bound
   `remote.advanceTestEntry` also ignores stale calls, and aggregation excludes
   SavedVariables results with another ID. Preserve the existing rule that an
   automatic mismatch/rate limit cannot be passed by a human action;
   successful automatic output still requires the declared human observation.
   Pass `""` for an empty Fail textbox and store generated nonempty failure
   detail. Stop reading, validating or writing `guidedReport` for provider
   results; retain old saved data untouched. Update
   `AddOns/LibTimsUtilities/Tests/LibraryTests.lua` and
   `AddOns/TimsPrivateTestSuite/Tests/HarnessTests.lua` assertions that expect
   per-check progress, root `unitTestResults` as canonical results, or new
   outcomes in `guidedReport`. Add regressions for actions before a round,
   an old Pass after starting a new round, a refused Pass after an automatic
   failure, and a human Fail while a check is running followed by its late
   completion. Run
   `python .\AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py` and
   `python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py` from the
   MAS root; review against the contract and obtain approved in-game
   acceptance.

## Scope boundary

Only LibTimsUtilities and TimsPrivateTestSuite were changed in this phase;
InventoryCompanion remained excluded. The release reader was updated
separately, and the associated 1.1.0 release acceptance is recorded in the
linked wash-up.

## Implementation and verification

- LibTimsUtilities now initializes `reviewtests` and addon-owned `releaseSuite`
  definitions, preserves unrelated SavedVariables, validates/report malformed
  stored results, and publishes the messaging guided list plus picker UI
  trigger. Its provider methods store unit and guided-list outcomes, compare
  the observed messaging output, reject stale attempts, cancel safely on
  failure, and notify the round-bound runner. `RunReleaseUnitTests()` remains
  available for direct/debug use and no longer writes review progress.
- TimsPrivateTestSuite now starts review rounds with unique in-session IDs,
  registers a new round-bound remote before cancelling prior guided work, and
  gates unit/guided runs until a round exists. Guided lists and steps are read
  from provider definitions; user outcomes and progress are read/written
  through the provider's SavedVariables contract. Legacy `guidedReport` data
  is left untouched and no longer validated or used.
- Updated offline tests to cover contract shapes, progress IDs/counts,
  unit-result replacement, guided pass/fail storage, pre-round gating,
  refused Pass, human Fail while running, stale callbacks, and real-library
  unit/guided integrations. Existing setup/logout and optional-dependency
  checks remain covered.
- `python .\AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py` — PASS,
  30/30 isolated Lua 5.1 tests.
- `python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py` — PASS,
  14/14 isolated Lua 5.1 tests, including integration with the installed
  LibTimsUtilities checkout.
- In-game acceptance passed: 5/5 unit tests and the `messaging` guided list
  2/2, with no failures. Tim clicked Pass on the picker prompt. Runtime API:
  101051; review ID: `1797850530-51840608-1`; runtime identity:
  `8249B951608798C799DD03285A5BD65D79A3D70880F14F5EC28CBFE5863E7DDB`.

## Independent plan review

- **2026-12-21 — NOT APPROVED.** The independent reviewer confirmed the root
  and dependency order. Findings and plan resolutions:
  - Missing provider API/progress path: list all seven methods and their
    owning library modules; progress lines count suites/lists and carry the
    review ID.
  - Unit runner wrote per-check progress and rolled back prior results:
    progress is written only through `writeReviewProgress`; current-round
    failures replace prior results and notify the runner.
  - Review ID source and lifetime were unspecified: the tester creates one
    per explicit round and reuses it across every provider call.
  - Guided definitions/results and UI-action mapping were incomplete: publish
    the messaging list and picker trigger, refresh definitions at load, and
    read/write results through addon SavedVariables.
  - Automatic failures, cancellation, late callbacks and optional-library
    startup were unspecified: preserve the pass guard and attempt-generation
    check, record current failures, and guard remote registration.
  - An earlier round's delayed callback could complete after a new round:
    capture and compare the round ID in provider callbacks, invalidate and
    clear old active runs on round start, and filter tester advances and
    SavedVariables aggregation.
  - A completed automatic step could still be awaiting human input at round
    change: clear provider and tester active-step state, and reject stale
    Pass/Fail actions by review ID and attempt generation.
  - Review actions before a round, callback ordering during round replacement,
    and feedback for a refused Pass were unspecified: gate unit/guided actions
    on an active ID, set the new ID and generation before canceling, and
    return/display a refusal from `onPass`.
  - Legacy harness expectations and UI reads were unlisted: replace assertions
    for per-check `5/5`, root `unitTestResults` as canonical results, and
    tester-owned `guidedReport`; move `UpdateControls` and `Finish` to provider
    results and generate failure detail when the textbox is empty.
  - Review follow-up: actions are gated until a round exists; the new ID,
    generation and remote are set before cancellation; refused Pass actions
    return feedback without advancing.
  - Human Fail during a running check was unspecified: accept it, invalidate
    and cancel the attempt before storing/advancing once, and ignore its late
    completion.
  - **2026-12-21 — READY.** The independent reviewer found no remaining
    blockers.
  - Async readiness clarification: do not overload `advanceTestEntry`;
    `onPass` refuses while the check is running and reports when it is ready.
  - Human Fail during a running check: invalidate before cancelling, save the
    user's failure, advance once, and ignore late completion.
  - **2026-12-21 — READY.** The independent reviewer found no remaining
    blockers.

## Approval gates

- Independent plan review: PASS — 2026-12-21; no blockers remain.
- Clear GO to implement: Tim's directive on 2026-12-21 to make tester/LibTimsUtilities contract mismatches conform.
- Independent code review: PASS — no significant issues found
- Focused offline test results: PASS — 30/30 library tests and 14/14 tester tests
- Approved in-game acceptance: PASS — see the linked wash-up for the recorded UAT and release identity.
