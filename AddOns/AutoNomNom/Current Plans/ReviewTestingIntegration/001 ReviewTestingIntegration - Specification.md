# AutoNomNom review-testing integration: feature specification

Status: DRAFT - not approved
TODO item: [NOM007](../../../../Tasks/TODO.md)
Parent feature: [Testing Arbitrary Apps](<../../../TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/001 TestingArbitraryApps - Specification.md>)
Contract: [authoritative review-testing contract](../../../../Processes/ReviewTestingContract.md)
Owner: @Tim-P
Updated: 2026-12-21
Implementation plan: [provisional plan](<002 ReviewTestingIntegration - Implementation Plan.md>)

## Overview / proposed changelog text

Draft, not implemented:

- **Run AutoNomNom review tests in TimsPrivateTestSuite.** Select AutoNomNom in
  the tester to run its synthetic food-detection and warning-timing suite;
  inspect its latest result in AutoNomNom diagnostics.

## Scope and non-goals

- In scope: opt AutoNomNom into the review-testing contract and expose its
  existing synthetic release suite through the tester.
- Retain the current 9 functional cases and 1,000-iteration performance case,
  including the existing 100 ms performance limit.
- Explicitly declare `guidedTestLists = {}` and `uiTriggers = {}`; this
  integration does not add guided observations or food/inventory actions.
- Out of scope: changing food-handling behavior, changing the test scenarios
  or performance threshold, running tests against live inventory, requiring
  the tester for normal addon operation, or changing the generic tester UI.

## User experience and behavior

When AutoNomNom is selected and loaded, the tester offers its unit suite and
no guided lists or UI triggers. Starting a review round runs the synthetic
suite once, records the latest unit result and failures in AutoNomNom's own
diagnostics, and reports completion through the contract.

`DetectConsumedFood` continues to use synthetic before/after snapshots.
`RunTimingTest` continues to exercise timing logic with synthetic inputs and
restore the prior in-memory state, including on an error. The review suite
must not consume food, inspect/move live inventory, send user-facing food
warnings, or change user settings.

## Preservation and compatibility

- Preserve `RunReleaseUnitTests()` and `DebugHotkey()` behavior for direct
  addon testing.
- Store provider results and definitions under
  `AutoNomNom_Diagnostics.releaseSuite`, retaining unrelated SavedVariables.
- No new SavedVariables schema is assumed. The plan must verify old-reader
  and downgrade behavior before deciding whether a schema bump is needed.
- AutoNomNom must initialize and operate without TimsPrivateTestSuite.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | AutoNomNom exposes the contract provider and its unit suite when loaded. | Focused Lua 5.1 contract tests and approved in-game discovery. |
| AC2 | The review suite runs all 9 functional cases and the 1,000-iteration performance case, passing the performance case only at or below 100 ms. | Isolated Lua 5.1 tests with measured iteration count and threshold; approved in-game run. |
| AC3 | The unit result stores actual counts and one failure detail per failed case with the active review ID; the progress line follows the contract. | Result-shape and release-reader tests. |
| AC4 | `guidedTestLists` and `uiTriggers` are explicitly empty. | Provider definition contract test. |
| AC5 | The suite uses synthetic snapshots/state only, restores temporary in-memory state on success and error, and does not consume food or mutate inventory/settings. | Synthetic preservation tests and source review; approved in-game observation without inventory mutation. |
| AC6 | Existing direct release-test and debug entry points remain usable, and AutoNomNom loads without the tester. | Focused regressions and load test with tester absent. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Add guided food-use observations or expose only the existing safe unit suite. | Expose only unit tests; declare guided and UI entries empty. | Proposed based on the verified synthetic suite; spec review pending. |
| D2 | Replace the Debug Key route or keep it alongside tester participation. | Preserve the direct debug route; tester participation is optional. | Agreed by the parent feature's contract and preservation requirements. |
| D3 | Use live food/inventory or synthetic snapshots for tests. | Keep all cases synthetic and non-mutating. | Existing release suite uses synthetic inputs; preserve this invariant. |

## Feasibility notes

- `AutoNomNom_UnitTests.lua` defines 9 functional cases and a 1,000-iteration
  performance case with a 100 ms limit.
- `DetectConsumedFood` uses synthetic snapshots. `RunTimingTest` temporarily
  substitutes in-memory timing state and restores it before returning or
  rethrowing an error.
- The existing unit suite returns counts but not per-case failure details; the
  provider must meet the contract without running cases twice or changing the
  direct debug behavior.
- The add-on's normal runtime remains independent of the tester.

## Independent spec review

Reviewer: PENDING
Reviewed document revision/source identity: PENDING

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| PENDING | PENDING | PENDING | PENDING |

## Approvals and acceptance

- Product discussion agreement: PENDING
- Explicit spec approval: PENDING
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding. Follow the
[feature development process](../../../../Processes/FeatureDevelopment.md).
