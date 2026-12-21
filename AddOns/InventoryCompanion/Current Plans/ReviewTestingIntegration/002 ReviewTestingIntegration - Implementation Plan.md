# InventoryCompanion review-testing integration: implementation plan

Status: PROVISIONAL - safety, provider dependency and data transition pending; coding not authorized
TODO item: [IC041](../../../../Tasks/TODO.md)
Spec: [feature specification](<001 ReviewTestingIntegration - Specification.md>)
Spec review: PENDING
Owner: @Tim-P
Updated: 2026-12-21

## Open questions

| ID | Question | What is needed to resolve it |
|---|---|---|
| IQ1 | Which IC tests are safe to expose, and what protection is needed for any live observation? | **Investigation and behavior decision:** trace each test's reads, writes, callbacks, cancellation and restoration. Do not expose TTC steps that can change settings or move items until safeguards and approval are explicit. |
| IQ2 | Does IC041 depend on IC039's shared review-testing helpers? | **API/load-order investigation:** compare the released contract helpers with IC039's accepted library API; record a real prerequisite or keep the provider directly IC-owned. |
| IQ3 | What saved-data validation, migration and downgrade protection are needed for result fields? | **Saved-data investigation:** inspect IC's schema and all supported profile roots and previous released readers; preserve old data and test older-build behavior before deciding whether a schema bump is needed. |

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `InventoryCompanion\Core\Tests.lua` | Runs IC-owned rule and release checks and records existing diagnostic reports. | Provide review-suite outcomes and contract result details without changing direct-run behavior. | Adds contract-facing review result reporting. | Yes: exposes results to an external runner. |
| `InventoryCompanion\InventoryCompanion.txt` | Declares IC files, dependencies and load order. | Add a provider module only if needed; preserve optional tester relationship and resolve any IC039 dependency. | Possible provider load-order responsibility. | Pending IQ2 |
| `InventoryCompanion\Core\TTCGuidedTests.lua` | Owns TTC guided behavior and state restoration. | Expose only steps approved after Q1; no automatic exposure of current guide. | Adds contract access only for approved scenarios. | Pending IQ1 |
| `AddOns\InventoryCompanion\Tests\Run-RuleTests.py` | Loads isolated Lua 5.1 rule and integration tests. | Add focused contract/result and non-mutation checks. | Adds review-provider test coverage. | Yes: covers contract integration. |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `InventoryCompanion\Core\Settings.lua` | Owns user setting definitions and controls. | No setting changes; tests must not mutate user settings. | None | No |
| IC manifest and tester startup | IC loads independently; tester is optional. | Preserve no-tester operation. | None unless IQ2 finds a library prerequisite. | Pending |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `InventoryCompanion\Core\ReviewTests.lua` | New provider adapter, only if not appropriately owned by existing test modules. | Expose contract methods and map approved IC-owned suites/results. |
| `AddOns\InventoryCompanion\Tests\ReviewTestingTests.lua` | New focused offline test module. | Verify provider shape, result ownership, saved-data preservation and safe failure behavior. |

## Specification review boundary

Independent spec review and explicit spec approval are pending. Do not treat
IC039's library migration approval as approval of IC041's test-safety scope.
Q1-Q3 must be resolved and reflected in the spec before plan approval.

## Current implementation and prior art

- `InventoryCompanion\Core\Tests.lua` owns the current IC rule/release test
  path and diagnostic reporting.
- `InventoryCompanion\Core\TTCGuidedTests.lua` owns the TTC guide; the existing
  guide may change settings, move an item, and perform cleanup/reload actions.
- IC039 is the separate LibTimsUtilities migration; it no longer includes
  tester integration. IC041 must not be pulled back into IC039.
- The released tester contract owns method signatures, review IDs, latest
  result shapes and progress-line semantics. Do not duplicate those rules here.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Add provider methods to current test modules or a dedicated adapter. | Choose based on load order and maintainability after IQ2; avoid a new abstraction if existing modules can own the provider cleanly. | PENDING |
| D2 | Add a schema bump for result fields or treat the fields as a backward-compatible addition. | Decide only after validating all profiles and older released readers; preserve unrelated saved fields in either case. | PENDING |

## SavedVariables changes and migration

Expected new fields are IC-owned contract definitions and latest results under
the existing diagnostics `releaseSuite` root. The exact `SVROOT` mapping,
existing fields, profile coverage and schema consequences are PENDING IQ3.
Do not assume a schema bump is unnecessary. Preserve existing
`testReports`, unrelated diagnostics, bounded history and legacy data.

## Data, compatibility, and failure contracts

Validate externally controlled provider definitions and saved fields at their
load/import boundary. Missing provider means IC has not opted in; a malformed
registered provider is an explicit error. Once validated, call required
addon-owned methods directly. Synthetic offline tests must not write live
SavedVariables or mutate inventory/settings.

## New assets

N/A.

## Implementation tasks

### Task 1: Resolve scenario safety and result ownership

- Depends on: None.
- Spec coverage: AC2-AC4, AC6-AC7.
- Files/methods and affected callers: `Core\Tests.lua`,
  `Core\TTCGuidedTests.lua`, IC diagnostics initialization and release-result
  reader.
- Changes: inventory every candidate unit/guided test's live reads, writes,
  cancellation and cleanup. Decide which tests are contract-visible. Resolve
  Q2/Q3 and obtain any required product decision before provider work.
- Method contracts: no new method is approved until the provider ownership and
  safe exposed suite are agreed.
- Caller wiring and execution order: current direct IC test entry points remain
  unchanged; the tester later calls only the provider-owned methods.
- State and data flow: IC tests/results stay under IC ownership; tester holds
  only transient runner state.
- Preservation/error handling: no unapproved live data or setting mutations;
  no hidden fallback from malformed data.
- Verification: source-level effect inventory and isolated tests against
  synthetic snapshots and saved-data tables.

### Task 2: Implement and validate the approved provider

- Depends on: Task 1 and resolved Q2/Q3; IC039 only if selected by Q2.
- Spec coverage: AC1-AC7.
- Files/methods and affected callers: provider owner selected in Task 1,
  `Core\Tests.lua`, manifest if load order changes, and
  `Tests\ReviewTestingTests.lua`.
- Changes: implement the authoritative contract, publish explicit guided/UI
  definitions, store review-ID-bound latest results in IC diagnostics, and
  preserve existing direct test entry points.
- Method contracts: implement required methods under
  `InventoryCompanion.reviewtests`; unit and guided completion store outcomes
  before notifying the runner; malformed results fail explicitly.
- Caller wiring and execution order: IC initializes its provider after its
  diagnostics and test functions exist; tester discovery/invocation remains
  optional and does not alter IC initialization.
- State and data flow: addon-owned definitions/results -> tester reads selected
  provider -> provider writes only IC-owned diagnostics.
- Preservation/error handling: validate saved data before use; migration and
  downgrade checks follow IQ3; no test writes user inventory/settings.
- Verification: focused Lua 5.1 contract tests, release-result reader checks,
  and approved in-game observations for only the accepted test scenarios.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1-AC3 | Tasks 1-2 | IC Lua 5.1 runner and contract tests | Provider shape, actual outcomes, explicitly safe or empty guided/UI definitions | PENDING |
| AC4, AC6 | Tasks 1-2 | Synthetic state/SavedVariables equality tests and source review | No unrelated saved-data, inventory or settings mutation; direct behavior retained | PENDING |
| AC5 | Task 2 | Load test with tester unavailable | IC initializes without tester globals | PENDING |
| AC7 | Task 2 | Persistence/reader tests; real older-schema UAT if needed | Review ID survives reload and older data/downgrade behavior is safe | PENDING |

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
