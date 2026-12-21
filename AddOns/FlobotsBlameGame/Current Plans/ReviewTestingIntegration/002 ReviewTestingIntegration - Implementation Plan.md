# Flobot's Blame Game review-testing integration: implementation plan

Status: PROVISIONAL - not approved; coding not authorized
TODO item: [FBG004](../../../../Tasks/TODO.md)
Spec: [feature specification](<001 ReviewTestingIntegration - Specification.md>)
Spec review: PENDING
Owner: @Tim-P
Updated: 2026-12-21

## Open questions

| ID | Question | What is needed to resolve it |
|---|---|---|
| IQ1 | Which exact addon-owned function invokes the local Blame output, and can the provider call it without changing unrelated behavior? | **Source/load-order investigation:** trace the optional action, its initialization and callers; invoke only the existing local action. |
| IQ2 | Can the current suite report each failed case without changing direct-run output or running twice? | **Implementation investigation:** inspect the test-case runner and preserve one execution per review. |
| IQ3 | Do new review-result fields require migration or downgrade protection? | **Saved-data investigation:** inspect diagnostics initialization and previous released readers before deciding. |

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `FlobotsBlameGame_UnitTests.lua` | Runs five functional cases and one performance case and reports counts. | Expose structured case outcomes and failure details to the contract while preserving direct output. | Adds contract-compatible result reporting. | Yes: reports structured outcomes. |
| `FlobotsBlameGame.lua` | Owns Blame behavior and optional action. | Add provider integration or expose the existing action through `TriggerUI`; avoid changing the joke behavior. | Adds optional review provider. | Yes: exposes tests to the runner. |
| `FlobotsBlameGame.txt` | Declares add-on files and load order. | Change only if a new provider module is required. | None unless new module chosen. | Pending IQ1 |
| `Tests\ReviewTestingTests.lua` | No current contract-specific offline harness. | Add focused provider, output-scope and result-persistence regressions. | Adds offline integration validation. | Yes: adds tests. |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `FlobotsBlameGame_Utils.lua` | Existing helper functions. | No changes unless IQ1 proves a necessary call-through. | None | No |
| Existing group/death event handlers | Addon event behavior. | No changes. | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `FlobotsBlameGame_ReviewTests.lua` | New module only if existing files cannot own the provider cleanly. | Contract provider, definitions, unit results and guided result handling. |
| `Tests\ReviewTestingTests.lua` | New offline test module. | Verify provider shape, result details and local-only trigger behavior. |

## Specification review boundary

Independent spec review and explicit spec approval are pending. Keep this
integration minimal; broad cleanup or changes to joke behavior require their
own scope and approval.

## Current implementation and prior art

- `FlobotsBlameGame_UnitTests.lua` contains five functional checks and a
  performance case that runs 1,000 iterations with a 100 ms limit.
- The optional Blame action has local `d()` output and a center-screen
  announcement; no social-chat message is required for the proposed guided
  check.
- The existing direct debug/release entry point must continue to work.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Add provider functions to existing modules or create a separate module. | Prefer existing test/addon modules unless doing so obscures ownership or load ordering. | Proposed; IQ1 pending. |
| D2 | Send the local action through tester code or invoke it through the addon's `TriggerUI`. | Keep behavior addon-owned and invoke the existing local action through the provider. | Proposed by the authoritative contract; plan review pending. |

## SavedVariables changes and migration

Add test definitions and latest unit/list results to the addon's existing
diagnostics `releaseSuite` root. The exact root and prior-reader behavior must
be verified under IQ3. Preserve existing summary fields and unrelated data;
do not assume that a schema bump is unnecessary until downgrade behavior is
known.

## Data, compatibility, and failure contracts

Treat addon SavedVariables and provider definitions as external input and
validate them at the loading boundary. A malformed registered provider is an
explicit error, not an unsupported add-on. Call required addon-owned methods
directly after validation. UI trigger failures must be recorded as guided
failures and must not silently advance as a pass.

## New assets

N/A.

## Implementation tasks

### Task 1: Expose structured unit outcomes

- Depends on: None.
- Spec coverage: AC1-AC2, AC5-AC6.
- Files/methods and affected callers: `FlobotsBlameGame_UnitTests.lua` and
  the existing direct release/debug wrapper.
- Changes: expose all six case outcomes and failure details, retaining five
  functional cases and the 1,000-iteration/100 ms performance requirement.
- Method contracts: a shared suite runner executes each case once and returns
  passed/total plus failure details; direct callers retain their established
  behavior.
- Caller wiring and execution order: provider calls the suite once, stores the
  review-bound result, then notifies `remote.advanceTestEntry("unitTests")`.
- State and data flow: synthetic suite -> structured result -> addon-owned
  diagnostics SavedVariables.
- Preservation/error handling: explicit count validation; no stale earlier
  pass can replace a current failure.
- Verification: isolated Lua 5.1 tests for counts, failure detail and exact
  performance boundary.

### Task 2: Add the provider and guided local observation

- Depends on: Task 1 and resolution of IQ1/IQ3.
- Spec coverage: AC1, AC3-AC6.
- Files/methods and affected callers: provider owner selected in IQ1,
  manifest if load order changes, diagnostics initialization, and
  `Project\Tests\ReviewTestingTests.lua`.
- Changes: implement the contract provider; declare one `blame` guided list
  and one UI trigger; have the guided step invoke the existing local action
  and request human confirmation of both outputs.
- Method contracts: implement the required `reviewtests` methods; `TriggerUI`
  invokes only the local addon action; `TriggerTestStep` invokes the declared
  trigger and presents the declared step; Pass/Fail stores an addon-owned
  result and advances only the matching step.
- Caller wiring and execution order: addon initializes diagnostics, tests and
  provider; tester remains optional; the guided step routes through the
  addon's trigger rather than reproducing output in tester code.
- State and data flow: tester user action -> provider -> addon-owned results;
  local chat/HUD output only, no social chat.
- Preservation/error handling: trigger errors become failures; explicit
  failure detail and review ID are retained; unrelated addon behavior is
  unchanged.
- Verification: contract harness and approved in-game check of both outputs
  and absence of social-chat delivery.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1-AC2 | Task 1 | Isolated Lua 5.1 suite tests | Six cases; performance is 1,000 iterations and <=100 ms | PENDING |
| AC3-AC5 | Task 2 | Contract/trigger/result tests | One declared guided list, local trigger, two-output observation, review-bound result | PENDING |
| AC6 | Tasks 1-2 | Direct-run regression and load without tester | Existing debug path and standalone operation preserved | PENDING |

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
