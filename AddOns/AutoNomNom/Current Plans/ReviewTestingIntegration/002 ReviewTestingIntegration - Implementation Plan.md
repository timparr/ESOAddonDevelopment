# AutoNomNom review-testing integration: implementation plan

Status: PROVISIONAL - not approved; coding not authorized
TODO item: [NOM007](../../../../Tasks/TODO.md)
Spec: [feature specification](<001 ReviewTestingIntegration - Specification.md>)
Spec review: PENDING
Owner: @Tim-P
Updated: 2026-12-21

## Open questions

| ID | Question | What is needed to resolve it |
|---|---|---|
| IQ1 | How can the provider record each case outcome and failure detail without duplicating test execution or changing the direct suite's result? | **Implementation investigation:** inspect the suite runner and choose a shared execution result model consumed by both provider and direct entry point. |
| IQ2 | Does adding contract result fields require a schema bump or downgrade protection? | **Saved-data investigation:** inspect diagnostics initialization and previous readers; validate preservation and older-build behavior before deciding. |

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `AutoNomNom_UnitTests.lua` | Defines synthetic functional/performance cases and returns passed/total. | Expose outcomes and per-case failure details to the contract provider while retaining direct suite behavior. | Adds contract-compatible result reporting. | Yes: reports structured results. |
| `AutoNomNom.lua` | Owns addon runtime, diagnostics, release summary and debug entry point. | Add or initialize provider methods if they cannot be owned in the unit-test module; keep direct wrapper behavior. | Adds optional review-provider integration. | Pending IQ1 |
| `AutoNomNom.txt` | Declares load order and SavedVariables. | Change only if provider code requires a new file or load position. | None unless new provider module chosen. | Pending IQ1 |
| `AddOns\AutoNomNom\Tests\Run-ReviewTestingTests.py` | No configured offline review-test entry point. | Add isolated Lua 5.1 contract harness and synthetic preservation tests. | Adds automated integration verification. | Yes: adds offline runner. |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `AutoNomNom\Utils.lua` | Existing utility behavior. | No changes expected. | None | No |
| Food-use and inventory callbacks | Handle live addon behavior. | Must not be called by the review suite. | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `AddOns\AutoNomNom\Tests\ReviewTestingTests.lua` | New isolated test module. | Test provider shape, exact suite result, failure details, synthetic-only behavior and preservation. |

## Specification review boundary

Independent spec review and explicit spec approval are pending. Do not add
guided tests or live inventory behavior during implementation without reopening
the specification and passing its approval gates.

## Current implementation and prior art

- `AutoNomNom_UnitTests.lua` contains 9 functional cases and one performance
  case; the latter runs 1,000 iterations and passes only within 100 ms.
- `RunTimingTest` captures and restores timing state and rethrows failures.
- `RunReleaseUnitTests` stores a direct summary in
  `AutoNomNom_Diagnostics.releaseSuite.testReports`.
- There is no configured offline test entry point for this integration.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Rework the suite to return structured outcomes, or execute it separately for provider details. | Use one execution path and return structured details to both wrappers; never run it twice for one review. | Proposed; IQ1 pending. |
| D2 | Add provider functions to the existing unit-test module or add a new module. | Prefer existing module ownership unless load ordering or responsibilities justify a new file. | Proposed; plan review pending. |

## SavedVariables changes and migration

The provider adds definitions and latest review results under the existing
AutoNomNom diagnostics `releaseSuite`. No schema bump is assumed. IQ2 must
verify every supported settings/profile shape, previous readers, preservation
of `testReports` and unrelated fields, and downgrade behavior. Do not clear or
rewrite legacy reports.

## Data, compatibility, and failure contracts

Treat saved diagnostics and external provider calls as boundary data and
validate them before use. A registered provider with invalid definitions or
results is an explicit error, not an unsupported state. Internal required
functions are called directly after validation. The synthetic suite must not
reach inventory, food-use or user-message APIs.

## New assets

N/A.

## Implementation tasks

### Task 1: Expose a single-run structured suite result

- Depends on: None.
- Spec coverage: AC2-AC3, AC5-AC6.
- Files/methods and affected callers: `AutoNomNom_UnitTests.lua`,
  `AutoNomNom.RunReleaseUnitTests`, and the new offline harness.
- Changes: retain all 9 functional cases and the measured 1,000-iteration
  performance case with its 100 ms limit; capture actual failures and execute
  each case once.
- Method contracts: the shared runner returns passed/total counts and
  per-case failures; direct callers keep their existing observable summary.
- Caller wiring and execution order: provider unit method calls the shared
  suite once, writes the review-ID-bound result, then notifies the remote with
  `"unitTests"`; direct Debug Key caller continues to work.
- State and data flow: synthetic snapshots and restored in-memory timing state
  -> structured outcome -> AutoNomNom diagnostics SavedVariables.
- Preservation/error handling: state restoration occurs on success and error;
  invalid counts or missing details fail explicitly.
- Verification: each case's exact outcome, failure details, iteration count,
  threshold boundary and state equality.

### Task 2: Add the optional provider boundary

- Depends on: Task 1 and resolution of IQ2.
- Spec coverage: AC1, AC3-AC4, AC6.
- Files/methods and affected callers: `AutoNomNom.lua`,
  `AutoNomNom_UnitTests.lua`, manifest only if a new module is selected, and
  result-reader tests.
- Changes: implement the required `reviewtests` provider, publish one unit
  suite plus explicit empty guided/UI tables, store progress and results in
  AutoNomNom diagnostics, and keep tester optional.
- Method contracts: implement required contract methods for the declared
  entries; unit completion stores before `remote.advanceTestEntry("unitTests")`.
- Caller wiring and execution order: initialize provider only after the
  namespace, diagnostics and unit suite exist; normal addon operation never
  calls the tester.
- State and data flow: selected provider -> single suite execution -> addon
  SavedVariables -> tester reads the addon-owned outcome.
- Preservation/error handling: validate saved fields and preserve unrelated
  data; resolve downgrade behavior before any schema change.
- Verification: contract harness and approved in-game tester round.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1, AC3-AC4 | Task 2 | Review-testing harness | Provider definitions and exact empty guided/UI tables | PENDING |
| AC2, AC5 | Task 1 | Isolated Lua 5.1 runner | 9 functional cases, 1,000 iterations, <=100 ms threshold, no live-state changes | PENDING |
| AC6 | Tasks 1-2 | Direct-run regressions and load without tester | Debug route retained; addon initializes independently | PENDING |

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
