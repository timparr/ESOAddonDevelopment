# InventoryCompanion review-testing integration: feature specification

Status: DRAFT - scenario safety and provider dependency unresolved; not approved
TODO item: [IC041](../../../../Tasks/TODO.md)
Parent feature: [Testing Arbitrary Apps](<../../../TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/001 TestingArbitraryApps - Specification.md>)
Contract: [authoritative review-testing contract](../../../../Processes/ReviewTestingContract.md)
Owner: @Tim-P
Updated: 2026-12-21
Implementation plan: [provisional plan](<002 ReviewTestingIntegration - Implementation Plan.md>)

## Overview / proposed changelog text

Draft, not implemented:

- **Run InventoryCompanion review tests in TimsPrivateTestSuite.** Select
  InventoryCompanion in the tester to run its addon-owned unit suite and any
  approved guided checks, with results retained in InventoryCompanion's own
  diagnostics for review.

## Open questions

| ID | Question | Blocking phase and why |
|---|---|---|
| Q1 | Which existing IC test and guided scenarios can run safely through the tester without unintended inventory, settings, or other live-state changes? | Spec/plan: the current IC suite reads live state and the TTC guide may modify settings or move an item; expose only scenarios whose safety is verified and approved. |
| Q2 | Should IC implement the provider directly or use shared review-testing helpers through the IC039 LibTimsUtilities migration? | Plan: determines whether IC039 is a prerequisite and which API/load-order guarantees apply. |

## Scope and non-goals

- In scope: make InventoryCompanion opt into the released review-testing
  contract so TimsPrivateTestSuite can discover and run IC-owned review tests.
- Keep unit scenarios, guided instructions, UI triggers, results and failure
  details owned by IC. Each exposed scenario must have an explicit safety
  classification and verification route.
- Preserve the ability to load and operate InventoryCompanion without
  TimsPrivateTestSuite.
- Out of scope: changing the generic tester selector, changing the review
  contract, migrating shared IC utilities except as a separately approved
  prerequisite, replacing all existing IC test interfaces, or broadening the
  TTC guide. No test may move inventory or change user settings unless a
  separate approved scenario explicitly defines safeguards and restoration.

## User experience and behavior

When IC is loaded and selected in TimsPrivateTestSuite, the tester displays
only the unit suite, guided-test lists and UI triggers that IC declares. A
review round uses one review ID; IC stores the latest unit/list outcomes,
failure details and progress in its own diagnostics SavedVariables. The
tester reads those results and does not persist IC answers or outcomes.

IC must explicitly declare `guidedTestLists = {}` and `uiTriggers = {}` if
no scenario is approved for either category. Do not expose a TTC step merely
because it already exists. If a provider method is malformed, report an
explicit provider error rather than showing `not enabled for testing`.

The interaction remains optional: IC must initialize and function when the
tester is absent. Existing Debug Key, slash-command and diagnostic routes are
preserved unless a separate decision authorizes changing them.

## Preservation and compatibility

- Preserve existing IC test scenario ownership, result-reader behavior,
  release-review approvals and the current user-facing inventory/settings
  behavior.
- Results are written to IC's existing diagnostics `releaseSuite` namespace;
  preserve other saved fields, bounded diagnostic history and legacy data.
- The new result fields are an expected SavedVariables addition, but no schema
  bump or migration strategy is assumed. The plan must assess all supported
  profile shapes, old-reader behavior, downgrade protection and preservation
  before implementation.
- Offline synthetic cases must never mutate live inventory, settings or
  SavedVariables. Approved in-game checks must be separated from synthetic
  tests and must record what they actually touched.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | IC exposes the required provider methods and definitions in the selected addon's namespace according to the authoritative contract. | Focused contract-shape and initialization tests; approved in-game discovery. |
| AC2 | The exposed unit suite records actual counts and one detail per failure under IC-owned diagnostics, associated with the active review ID. | Offline result-shape tests and release-reader checks; approved in-game round. |
| AC3 | Only guided lists and UI triggers approved after Q1 are exposed; otherwise IC explicitly declares empty tables. | Scenario safety review, contract tests and approved in-game observation. |
| AC4 | Running tests through the tester does not mutate live inventory, user settings or unrelated saved fields. | Synthetic saved-data equality tests; source review; approved, narrowly scoped in-game checks. |
| AC5 | IC loads and functions with TimsPrivateTestSuite absent or disabled. | Manifest/provider-boundary tests and approved in-game load without the tester. |
| AC6 | Existing direct IC diagnostics and Debug Key/slash-command behavior remain unchanged unless separately approved. | Focused regression tests and source diff review. |
| AC7 | IC result data survives reload, remains associated with its review ID, and is readable by the existing release-result tooling without breaking older data. | Persistence/reader tests plus approved migration or downgrade UAT if required by the plan. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Expose all current IC acceptance/TTC tests immediately, or expose only scenarios verified safe for this contract. | Classify first; expose only tests whose state effects and restoration are verified. | Proposed; Q1 and independent review pending. |
| D2 | Put results in tester SavedVariables or IC diagnostics. | Store definitions and results in IC's own diagnostics under `releaseSuite`. | Agreed by the authoritative contract and parent feature. |
| D3 | Require TimsPrivateTestSuite for IC load, or keep tester participation optional. | Keep IC independent of the tester. | Agreed by the authoritative contract and parent feature. |
| D4 | Integrate during IC039 or track tester adoption independently. | Keep this separate as IC041; IC039 must not wait on tester work. | Tim requested separate app-integration specs on 2026-12-21. |

## Feasibility notes

- IC's current tests include runtime state and event-manager interactions; the
  existing TTC guide can change settings and move an item. Q1 is a real safety
  boundary, not just a test-format conversion.
- The authoritative contract requires provider methods under the selected
  addon's `reviewtests` table and stores definitions/results under the
  addon's diagnostics `releaseSuite`.
- IC039 currently covers migration to LibTimsUtilities. If IC041 consumes
  shared review-testing helpers from that library, IC039 must be completed
  first; otherwise the provider can remain IC-owned. Resolve Q2 before plan
  approval.
- The parent generic tester feature owns loaded-addon selection and UI. IC041
  does not add a per-app selector or change the shared tester.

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
