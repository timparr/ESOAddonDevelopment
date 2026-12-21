# Testing All Apps: implementation plan

Status: SUPERSEDED - historical implementation plan; the current selector and addon integrations have separate plans
TODO item: [TPS002](../../../../Tasks/TODO.md)
Spec: [draft specification](<001 TestingAllApps - Specification.md>)
Contract: [authoritative opt-in review-testing contract](../../../../Processes/ReviewTestingContract.md)
Focused tester/LibTimsUtilities plan: [contract compliance implementation plan](<../../Archived Plans/TestingAllApps/004 LibTesterContract - Implementation Plan.md>)
Spec review: initial and focused reviews recorded in the spec; Q6 resolution and focused review of later requirements pending
Owner: @Tim-P
Updated: 2026-12-21
Replacement: [Testing Arbitrary Apps implementation plan](../../Current Plans/TestingArbitraryApps/002 TestingArbitraryApps - Implementation Plan.md)

## Agreed implementation sequence

The [contract](../../../../Processes/ReviewTestingContract.md) is authoritative
for addons that opt into tester coverage. Its API and data requirements are
settled; the remaining questions below concern implementation, saved-data
transition and verification.

1. **Current phase - LibTimsUtilities and TimsPrivateTestSuite:** make the
   library expose and persist its tests according to the contract, then make
   the tester consume that interface and display addon-owned results. Preserve
   the existing library testing workflow. Do not change InventoryCompanion
   runtime code in this phase.
2. Verify the library/tester integration and saved-data handling with focused
   offline tests, then complete the applicable independent review and approved
   in-game acceptance.
3. **Resume the tester/InventoryCompanion pair:** adapt IC's unit and guided
   tests to the same contract, after the library proves the tester/provider
   interface. Keep IC-specific safety, cleanup and in-game acceptance in that
   phase.

## Open questions

These are implementation investigations, not open questions about the
contract. Implementation questions use `IQ` IDs; specification questions
retain `Q` IDs.

| ID | Question | What is needed to resolve it |
|---|---|---|
| IQ2 | How are the contract methods wired and the addon's diagnostics SavedVariables root mapped? | **Investigation:** trace the existing library and tester entry points, initialization and load ordering, asynchronous completion, dependencies and side effects. |
| IQ3 | How will addon-owned latest-run records and existing tester-owned reports be handled? | **Investigation and transition decision:** assess saved-variable readers, determine how the reader receives the expected review ID, and agree non-destructive handling of existing reports, including migration and downgrade safeguards. The shared workflow does not require history. |
| IQ4 | Which review materials need to reference the opt-in contract, and how is its checklist recorded? | **Documentation investigation:** update the shared review template and relevant guidance so the contract is assessed only for addons opting into the tester. |
| IQ5 | What safety and cleanup contracts do IC's existing tests require when invoked through the tester? | **Deferred to phase 2:** trace current live runtime interactions and restoration, test prerequisites, reporting and the relevant addon-owned safeguards before changing IC integration. |

## Scope Creep Check

The exact file list and role changes are PENDING the specification and
integration investigation. Likely investigation targets, not approved edits:

| File | Current role | Possible affected scope |
|---|---|---|
| `TimsPrivateTestSuite\LibraryTests.lua` | Library-specific unit and picker actions. | Invoke the selected addon's `TriggerUnitTests` and `TriggerUI` contract methods. |
| `TimsPrivateTestSuite\GuidedTests.lua` | Guided-run lifecycle and library-observed integration; currently owns `guidedReport`. | Consume contract guided-test definitions and `remote.advanceTestEntry`; display results persisted by the selected addon. |
| `TimsPrivateTestSuite\Window.xml`, `main.lua` | Tester controls and panel lifecycle. | Wire opt-in addon selection, availability and contract-backed actions; exact callers are verified during implementation investigation. |
| LibTimsUtilities test and SavedVariables code | Library-owned test definitions and diagnostics. | Implement the contract provider methods, `releaseSuite.testEntries`, latest unit/guided results and review progress in library diagnostics while preserving the existing test workflow. |
| `InventoryCompanion\Core\Tests.lua`, `AcceptanceTests.lua`, `TTCGuidedTests.lua` | IC-owned unit, acceptance and TTC testing. | Phase 2 only: adapt IC-owned tests to the contract after tester/lib integration is accepted. |
| `AddOns\TimsPrivateTestSuite\Tests\HarnessTests.lua`, `Run-HarnessTests.py` | Offline tester regressions and integration. | Focused multi-addon integration and safety checks. |
| `Processes\AddonInterface.md` | Existing MAS/addon interface, Debug Key requirement and release-suite result contract. | For opted-in addons, make the contract suite the test round while preserving existing requirements for non-opted-in addons, the agreed result format and release safeguards. |
| `Processes\Release.md` | Release workflow currently runs the Debug Key suite in step 8. | For opted-in addons, use the tester and contract result checks in the test round; retain existing paths for non-opted-in addons and preserve UAT, backup, runtime identity and approval gates. |
| `Release Tools\AddonProfile.ps1`, `Release Tools\Test-ReleaseSuiteResult.ps1` | Read and verify the release-suite result. | Update the reader and tests to handle nested summaries under `releaseSuite` and verify the overall line and each latest result against the expected review ID, rejecting failures or missing results; check preservation and downgrade compatibility. |
| `Processes\Templates\ReleaseReview.md` | Shared addon release-review criteria. | Include one contract-compliance check for addons opting into tester coverage; do not make this contract a requirement for every addon. |
| Review guidance and related material | Existing general review requirements remain separate from this opt-in contract. | Link to the authoritative contract where tester participation is in scope; preserve unrelated review requirements and approval gates. |

New source files, exact method contracts, affected callers, load ordering and
any other addon-owned files are PENDING investigation. No proposed path above
is authorization to edit runtime code.

The proposed UI is in the [specification](<001 TestingAllApps - Specification.md#proposed-main-panel>).
The selected test addon is remembered in tester-owned settings; its dropdown
choices, LibTimsUtilities first-launch default, addon-specific buttons and
unloaded/no-tests behavior are specified there.
The tester discovers one unit suite, UI triggers and guided tests exposed by
the selected addon. Individual addon test contents are owned by that addon's
work; IC is the only new integration in this feature. The review unit suite
may be review-only. For opted-in addons, the contract suite replaces the Debug
Key test round; non-opted-in addons remain under existing review requirements.
Existing process documents continue to describe the current workflow until
this feature's agreed changes are implemented.

The tester calls an addon-provided method to write the release-reader progress
line in the selected addon's diagnostics. It counts passing unit-suite and
guided-test runs, not their individual checks, and does not request a new
progress line for a failed run. Test and progress methods accept a review ID;
results survive addon reloads, and rerunning a test replaces its previous
record. The release reader must check the latest per-entry results as well as
the progress line, so an earlier passing line cannot mask a later failure.
Determine how it receives the expected review ID; interrupted-run handling
remains open under spec Q6. ESO writes updated data to disk on a subsequent
reload or logout.

Guided tests expose steps with declared user actions and addon-owned handlers.
The tester supplies the `remote` interface through `SetRemote`; addons notify
it with `advanceTestEntry(stepId)`. The tester reads completed results from the
selected addon's SavedVariables in memory. Addons must not depend on a
tester-specific global. Verify whether existing library callbacks can arrive
late and make the implementation safe without adding a separate attempt ID,
which the contract does not require.

## Current implementation and prior art

- The tester detects LibTimsUtilities and invokes its release unit suite and
  observed-test definitions. The tester handles presentation, captures expected
  outputs and currently records human/automatic guided results in its own
  `TimsPrivateTestSuite_SavedVariables.guidedReport`. This storage must change:
  the tested addon owns persisted results and failure details.
- InventoryCompanion's `Debug` calls `RunTests("copy autocategory")`; its
  `RunTests` initializes the addon's release-suite report. The optional
  `trackerperf` path finishes asynchronously. IC has separate feature
  acceptance and TTC guided test code. Inspect their full contracts and existing
  release behavior before proposing integration.
- The [accepted tester feature](<../../Archived Plans/LibraryTesting/003 LibraryTesting - Post-Implementation Wash-Up.md>)
  records the existing workflow and its evidence. Do not copy its results as
  fresh evidence for this feature.

### Current addon test inventory

Source inspection on 2026-12-20, not a test run. The review suite and internal
unit tests are often the *same* suite, not separate sets of tests. Runtime
paths below are relative to each addon's installed checkout. ESO persists
in-memory SavedVariables to disk on reload or logout.

| Addon | Review/unit-suite entry and result | Other internal tests and results |
|---|---|---|
| InventoryCompanion | The Debug Key calls `InventoryCompanion.RunTests("copy autocategory")`; `/ictest` calls the same runner. `Core\Tests.lua` records the release summary in `InventoryCompanion_Diagnostics.releaseSuite.testReports` and its detailed report in `InventoryCompanion_Diagnostics.testReports`. | The runner includes `GetRuleTests()` and `RunFeatureAcceptanceTests()` results in that report. Calling the acceptance function directly returns result lines to its caller, without independently saving them. The separate TTC guide records diagnostic reports; `/icfilterperf` also records a report, while the standalone tracker-timing commands return reports through callbacks or raise them as errors. Offline tests in [Tests](<../../../InventoryCompanion/Tests>) print their results to the runner output. |
| LibTimsUtilities | The Debug Key calls `LibTimsUtilities.RunReleaseUnitTests()` in `LibTimsUtilities_UnitTests.lua`. It stores the summary in `LibTimsUtilities_Diagnostics.releaseSuite.testReports` and per-case outcomes in `LibTimsUtilities_Diagnostics.unitTestResults`. | `LibTimsUtilities_ObservedTests.lua` supplies guided definitions and callback-based execution. The current tester records the guided report in `TimsPrivateTestSuite_SavedVariables.guidedReport`, not library SavedVariables; that ownership must change. The [offline library runner](<../../../LibTimsUtilities/Tests/Run-LibraryTests.py>) prints its results. |
| AutoNomNom | The Debug Key calls `AutoNomNom.DebugHotkey()`, then `RunReleaseUnitTests()` and `UnitTests.ReleaseSuite()`. The wrapper stores the summary in `AutoNomNom_Diagnostics.releaseSuite.testReports` and prints the counts. | `UnitTests.ReleaseSuite()` returns passed/total counts directly; `RunTimingTest()` returns a boolean. Neither independently saves per-case results. No offline test entry point is configured in its release profile. |
| FlobotsBlameGame | The Debug Key calls `FlobotsBlameGame.Debug()`, then `RunReleaseUnitTests()` and `UnitTests.ReleaseSuite()`. The wrapper stores the summary in `FlobotsBlameGame_Diagnostics.releaseSuite.testReports` and prints the counts. | `UnitTests.ReleaseSuite()` returns passed/total counts and prints failing case names; it does not independently save per-case results. No offline test entry point is configured in its release profile. |
| TimCollectibles | The installed manifest has no SavedVariables declaration, Debug Key or in-game unit suite; there is no release-suite result. | The separate [offline Lua tests](<../../../TimCollectibles/Tests/TimCollectiblesTests.lua>) load the addon under stubs and print their result; they do not store an addon SavedVariables report. |
| AssistantsAndMore | The [addon record](<../../../AssistantsAndMore/README.md>) identifies an inert scaffold with no implemented Debug Key suite or diagnostics. | Tests remain to be specified and implemented; runtime source was not inspected for this inventory. |
| QuestingTools | The [addon record](<../../../QuestingTools/README.md>) identifies an inert scaffold with no implemented Debug Key suite or diagnostics. | Tests remain to be specified and implemented; runtime source was not inspected for this inventory. |

Separately, the tester's own [offline harness](../../Tests/Run-HarnessTests.py)
prints test outcomes. Its current guided library run also includes a
tester-owned inventory-action self-test in the tester-owned guided report;
that is not a library-defined test.

### Investigation findings

- **IQ2 - existing integration:** The library currently exposes
  `RunReleaseUnitTests`, `GetObservedTestDefinitions`, `RunObservedTest` and
  `CancelObservedTest`; observed-test completion is callback-based. IC exposes
  `RunTests`, while its current TTC guide uses `TTCGuidedTests.Press` and a
  separate slash-command cancellation path. These are addon-specific APIs,
  not a common discovery contract. The authoritative contract now defines
  addon-owned methods, with guided-test list and UI-trigger definitions at
  `SVROOT.releaseSuite.testEntries` and the unit suite exposed by a method.
  Root mapping and load wiring remain implementation tasks.
  Addon names do not always match their Lua globals: for example,
  TimCollectibles uses `timCollectibles`.
- **IQ3 - records:** The tester harness shows a schema-1 `guidedReport` in
  tester SavedVariables, including library and tester-owned action results.
  The library has its own diagnostics and release result; IC maintains a
  release result and a separate bounded diagnostic report history. IC's
  diagnostic cleanup clears its current reports and release result. The
  released library 1.0.0 diagnostics initialization preserves unrelated
  fields, but a proposed new shape still needs explicit older-reader and
  downgrade testing. Decide the legacy report transition without assuming
  every entry belongs to the library or overwriting newer addon results.
- **IQ4 - review:** The contract's numbered checklist is the evidence standard
  for opted-in addons. Update the shared review template to record one
  pass/fail result for that checklist; an empty `guidedTestLists` table
  explicitly declares that no guided tests are needed.
- **IQ5 - safety:** IC's current unit suite reads live data and temporarily
  substitutes runtime state and event-manager operations. Its TTC guide can
  change real settings and move an item, has prerequisites and confirmation,
  attempts restoration, and may reload on completion. It is not safe to treat
  it as a purely synthetic button action. The
  [TTC wash-up](<../../../InventoryCompanion/Current Plans/TTCIntegration/003 TTCIntegration - Post-Implementation Wash-Up.md>)
  records unresolved W9/W10 and says not to rerun the current guide for those
  issues. This is deferred to phase 2; no IC live-data guided test is authorized
  by the tester/lib contract work.

## Contract implementation decisions

The contract fixes the provider/runner boundary; implementation must not
reopen it:

- The selected addon exposes methods under `addon.reviewtests`; the tester
  supplies `remote` through `SetRemote`.
- The provider exposes `SetRemote`, `TriggerUI`, `TriggerUnitTests`,
  `TriggerTestStep`, `onPass`, `onFail` and `writeReviewProgress` as applicable
  to its declared entries. Guided-step completion uses
  `remote.advanceTestEntry(stepId)`; the unit suite uses the reserved
  `"unitTests"` step ID.
- The addon stores a unit-suite result before notifying
  `remote.advanceTestEntry("unitTests")`. For guided tests, the tester calls
  `TriggerTestStep(reviewId, guidedTestId)` on step entry and rerun; Pass and
  Fail call `onPass` and `onFail` respectively, with Fail text forwarded.
  Addon completion advances only the matching current `stepId`.
- Test definitions live at
  `SVROOT.releaseSuite.testEntries`; the unit suite is exposed by
  `TriggerUnitTests`.
- The addon owns latest results and failure details under its diagnostics
  `releaseSuite`, associated with `reviewId`. The tester reads those records
  and does not own test answers or outcomes.
- The addon writes `testReports` and `testReportsReviewId` through
  `writeReviewProgress`; the release reader verifies the progress and latest
  per-entry results for the expected review.
- Only addons opting into the tester are subject to this contract. General
  addon review criteria remain governed by their existing guidance.

## SavedVariables and safety

The tester must stop persisting test results and answers; each opted-in addon
owns its records. The shared review workflow needs only the latest run for
inspection; addons may separately retain their own history, and reviewers
record lasting evidence. In phase 1, map the library and tester saved-data
shapes, resolve the existing tester-owned report transition, and document
supported readers, validation, non-destructive migration and downgrade
protection. Handle IC's saved data only in phase 2.
Do not use live inventory or saved variables as synthetic fixtures. Any
explicitly agreed real-data scenario must document confirmation, backups,
cleanup and recovery.

## Phase 1 implementation tasks and acceptance mapping

1. Align the feature specification's review criteria with the contract's
   opt-in scope: the contract governs tester participation, does not replace
   general addon-review requirements, and applies to the participating
   library/tester now and IC in phase 2.
2. Trace the installed LibTimsUtilities diagnostics root, manifest load order
   and existing release/observed-test entry points; record exact callers before
   implementation.
3. In LibTimsUtilities, implement the contract methods around the current unit
   and observed-test runners. Publish `testEntries`, persist the latest
   `unitSuite` and guided-list results with `reviewId` before notifying the
   remote, and write progress through the addon-owned method only for passing
   entries. Preserve unrelated diagnostics and the existing non-tester
   workflow.
4. In TimsPrivateTestSuite, use the selected addon's `reviewtests` methods and
   `releaseSuite.testEntries`. Supply `remote`, invoke unit/guided/UI entries,
   call `TriggerTestStep` on guided-step entry and rerun, forward Pass/Fail and
   failure text, and advance only the matching active step. Display results
   read from that addon's SavedVariables rather than persisting new reports in
   tester SavedVariables.
5. Update the release reader and its tests to validate the expected review ID
   against the progress line and latest suite/list results; a stale passing
   line must not mask a later failure.
6. Resolve and test the transition of existing tester-owned `guidedReport`
   data without overwriting unrelated or newer addon-owned data. Validate
   preservation and downgrade behavior using isolated fixtures, not live user
   SavedVariables.
7. Add focused offline provider, tester-harness and reader tests for discovery,
   unit completion, guided progression, UI triggers, pass/fail details, reruns,
   review IDs, persistence, asynchronous completion and stale results.

## Phase 2: InventoryCompanion integration

After phase 1 passes its independent review and approved acceptance, adapt
IC's existing unit and guided entry points to the same contract. Complete IQ5's
safety/cleanup investigation first; do not treat contract implementation as
authorization to mutate live inventory, settings or SavedVariables. Keep IC's
scenario coverage and UAT criteria addon-owned and retain all release approval
gates.

## Independent review and approvals

- Independent spec review and explicit spec approval: PENDING
- Detailed plan and independent plan review: PENDING
- Clear GO to implement: PENDING
- Independent code review and actual test evidence: PENDING
- In-game acceptance and explicit feature acceptance: PENDING
- Release: separate process and approvals; not authorized here.
