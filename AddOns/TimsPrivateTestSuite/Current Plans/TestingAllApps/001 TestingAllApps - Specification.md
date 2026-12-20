# Testing All Apps: feature specification

Status: DRAFT - discussion and independent review pending; not approved
TODO item: [TPS002](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-20
Implementation plan: [provisional plan](<002 TestingAllApps - Implementation Plan.md>)

## Overview / proposed changelog text

Draft, not implemented:

- **Test multiple addons.** Use the private tester to run an addon's available
  unit and guided tests instead of requiring a separate testing interface for
  each addon. InventoryCompanion is the first intended release-acceptance use.

## Open questions

| ID | Question | Blocking phase and why |
|---|---|---|
| Q1 | Which addons and existing tests need integrations in the first implementation, beyond InventoryCompanion and the current library integration? | Spec: determines the initial delivery scope. |
| Q2 | How should Tim choose an addon and its available unit and guided tests, including addons that are unavailable or have no guided tests? | Spec: determines the user-facing workflow. |
| Q3 | Which InventoryCompanion acceptance scenarios should the tester support for the next release, including the paused TTC checks? | Spec: determines test coverage and any live-data safeguards. |
| Q4 | What results and feedback should be retained for multiple addons and runs, and how should they be presented? | Spec: determines the reporting and saved-data requirements. |

## Scope and non-goals

- In scope: extend the private tester to run applicable unit and guided tests
  for maintained addons; preserve its existing library tests; support the
  intended InventoryCompanion release-acceptance workflow.
- Initial addon coverage and individual test scenarios remain open above.
  Addon-specific test behavior and expectations remain owned by the addon
  being tested; the private tester owns the reusable testing interface.
- Out of scope: publishing the tester, conducting a release now, or bypassing
  the separate release process and its approvals.

## User experience and behavior

The private tester is intended to let Tim choose and run supported addons'
unit and guided tests and see meaningful outcomes. The selection, controls,
unavailable states, retry/cancellation behavior and result presentation are
to be discussed; the existing compact guided UI is prior art, not an automatic
decision that all new tests use an identical workflow.

The user must be able to distinguish an actual pass, failure, interrupted run
and test that did not run. Human observations must not be inferred from
automated results or treated as a pass without an observation.

## Preservation and compatibility

- Preserve the existing LibTimsUtilities testing workflow and tester setup
  unless Tim explicitly agrees a change.
- Maintain each addon's ownership of its own release suite, diagnostics and
  test definitions. The interface and integration approach remain to be
  decided after inspecting the relevant addons.
- Protect normal inventory, settings and SavedVariables. Any real-data
  interaction or mutation needs explicit scope, safeguards and approval;
  synthetic tests must not mutate live inventory or saved variables.
- InventoryCompanion release acceptance remains subject to the existing
  backup, runtime identity, in-game test and separate approval gates in the
  [release process](../../../../Processes/Release.md).

## Acceptance criteria

These are initial criteria for discussion; addon coverage and individual
scenarios are not yet agreed.

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | Tim can select a supported addon and run its available unit and guided tests; unavailable tests are distinguishable from passes. | Focused offline integration checks and approved in-game observations. |
| AC2 | InventoryCompanion's agreed unit and guided acceptance checks can be run and their actual results identified. | Approved in-game checks and recorded observations against the agreed scenario list. |
| AC3 | Existing LibTimsUtilities unit and guided testing continues to work. | Regression tests and approved in-game checks as needed. |
| AC4 | Outcomes distinguish success, failure, interruption and not-run; human feedback is not invented. | Offline result and lifecycle tests; in-game interaction as agreed. |
| AC5 | Release-suite output, saved data and live inventory are protected according to the agreed contracts and release safeguards. | Source review, synthetic safety tests and separately approved release checks. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Integrate InventoryCompanion first or implement all applicable addon integrations in the same delivery. | Discuss scope before committing to either approach. | PENDING |
| D2 | Adapt each addon's existing entry points or define a common testing interface. | Investigate existing contracts before recommending a design. | PENDING |
| D3 | Reuse the current compact guided view or extend it for addon-specific scenarios. | Preserve the existing interface where it remains suitable. | PENDING |

## Feasibility notes

- The existing tester directly integrates LibTimsUtilities for its picker, unit
  suite and observed tests. The library provides its own messaging scenarios.
- InventoryCompanion exposes `RunTests` and currently routes its Debug Key to
  `RunTests("copy autocategory")`. It also has feature-acceptance tests and a
  separate TTC guide. Their coverage, lifecycle, side effects and suitability
  for reuse need investigation before a design is agreed.
- The tester's existing guided report and InventoryCompanion's own diagnostics
  have different owners. No saved-data migration or replacement contract has
  been decided.

## Independent spec review

Reviewer and reviewed revision: PENDING, after product discussion.

## Approvals and acceptance

- Product discussion agreement: PENDING
- Explicit spec approval: PENDING
- Feature acceptance and actual evidence: PENDING

Spec approval does not authorize implementation. Follow the
[feature development process](../../../../Processes/FeatureDevelopment.md).
