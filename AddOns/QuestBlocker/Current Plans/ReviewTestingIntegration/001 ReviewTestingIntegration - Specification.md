# QuestBlocker review-testing integration: specification

Status: APPROVED
TODO item: [QT002](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-27
Implementation plan: [provisional plan](<002 ReviewTestingIntegration - Implementation Plan.md>)

## Overview / proposed changelog text

- **Run QuestBlocker's unit tests from the Test Project.** Select QuestBlocker,
  start a review and run its existing Release Test Suite from the tester. No
  guided tests or UI triggers are added.

This is a proposed capability, not a claim that it has shipped.

## Scope and non-goals

- Opt QuestBlocker into the existing [review-testing contract](../../../../Processes/ReviewTestingContract.md)
  as a unit-only provider.
- Use its existing synthetic Release Test Suite, including its defined
  performance limit. Keep the existing Debug Key available without the tester.
  The suite tests exact-name matching, Auto-Refuse profile selection, saved
  quest-list validation and 1,000 lookups in a 1,000-name list in at most
  100 ms.
- Record results and failures in QuestBlocker's diagnostics, not the tester's
  or LibTimsUtilities' saved data.
- Do not add guided tests, UI triggers, a shared-library adapter, quest
  behavior changes, a new Debug Key design, or a Test Project dependency for
  normal addon operation. Lib's future shared Debug Panel is separate work.

## User experience and behavior

With QuestBlocker and TimsPrivateTestSuite loaded, select QuestBlocker in the
tester, start a review and run Unit Tests. The tester shows the unit outcome;
the completed review report represents one unit-suite entry, while the
addon-owned result retains the individual passed/total count and failures.
A failed, skipped or interrupted run is not a pass.

The tester may adopt an in-progress review after reload or target switching,
and starting a new review invalidates stale notifications and results as
specified by the shared contract. Malformed diagnostics must be reported and
unrelated saved data preserved. An opted-in provider with malformed entries or
missing required methods is an error, not an unsupported addon. Malformed
diagnostics that prevent safe result recording also prevent the Debug Key from
running the suite and produce a visible explanation.

The existing Debug Key remains usable when the tester is absent and continues
to run and record the standalone suite under the current addon interface.
If used during an unfinished Test Project review, the standalone report
replaces that review, and the addon reports this explicitly. A stale review
must not be completed or mistaken for the standalone result. The standalone
report has no Test Project review ID or API metadata and does not change
`unitSuite`; the previous unit result remains historical data and cannot be
attributed to that report. Late results for the interrupted review are
discarded. If a standalone run is interrupted, the tester reports its
ID-less `IN PROGRESS` line as a provider error, not a pass. Rerunning the
Debug Key replaces it with a standalone result that the tester treats as
read-only.

## Preservation and compatibility

- Preserve quest settings, lists, keybindings and normal addon behavior.
- Do not use live quests, inventory or saved settings as synthetic fixtures.
- Preserve unrelated diagnostics and handle existing standalone suite reports
  without claiming that old reports are results of a new review.
- The addon remains usable when the Test Project is not installed or loaded.

## Acceptance criteria

| ID | Required observable result | Verification |
|---|---|---|
| AC1 | QuestBlocker is selectable as an enabled, unit-only provider; guided-test and UI-trigger lists are empty. | Offline discovery and in-game Test Project observation. |
| AC2 | A review runs the existing unit suite and records actual counts and failure details under QuestBlocker's diagnostics; its overall report completes only after the unit outcome. | Offline pass/fail/interruption tests and in-game result. |
| AC3 | Reload, restart and target switching honor review IDs and reject stale outcomes, without corrupting other saved data. | Focused offline lifecycle tests and in-game reload where practical. |
| AC4 | The Debug Key works without the Test Project when diagnostics permit safe recording; otherwise it visibly refuses. If it replaces an unfinished review, it reports that, the standalone report has no review ID or API metadata, and the old review cannot be completed as though it ran. An interrupted standalone run shows a provider error until a successful Debug Key rerun replaces it with a read-only result. | Offline tests, including a stale callback and interrupted standalone run; in-game observation. |
| AC5 | Existing quest settings and behavior remain intact; tests do not abandon quests or mutate normal user settings. | Source review, synthetic tests and in-game observation. |

## Options and product decisions

| ID | Options and trade-offs | Decision and evidence |
|---|---|---|
| D1 | Unit suite only, or add guided tests. | Unit suite only; Tim: "it doesn't need any guided tests". |
| D2 | Local provider or shared-library integration. | Implement against the existing contract without moving QuestBlocker onto a new shared-library adapter; shared support is separate work. |
| D3 | Preserve or redesign the existing Debug Key. | Preserve it for now. Tim uses it only for troubleshooting and expects the separate Lib Debug Panel to replace individual addon keys in future. |

## Feasibility notes

QuestBlocker already has a standalone four-test suite and diagnostics.
TimsPrivateTestSuite accepts empty guided-test and UI-trigger lists, but needs
the addon-owned provider methods and result data. Its setup entry currently
marks QuestBlocker unbuilt.

## Independent spec review

Reviewer: `qb-spec-review`
Reviewed initial spec SHA-256: `A9B67897DF0B4578E59467C2A8B03F73A9BC985ADE8DD952AFDE587ECE36325F`
Reviewed corrected spec SHA-256: `9FDCF13D2D654C9992EBC36EAF2D8EB6669B09DE1D6FEACEEAB6A16E4C5202E0`
The final clarification specifies the reviewer-confirmed provider-error
display and recovery; the remaining changes record review results.

| Finding | Resolution / re-review |
|---|---|
| B1: Standalone replacement lacked a definite report identity and stale-result behavior. | Clarified report identity, historical result isolation and interrupted-run handling; reviewer confirmed the substance and requested a specific recovery description, now added. |
| N1: Malformed opted-in providers and unsafe Debug Key runs lacked explicit outcomes. | Clarified provider error and visible refusal when safe result recording is impossible; reviewer confirmed resolved. |
| N2: Runtime source identity and checkout location were not identified. | Runtime review/identity is an implementation and release gate, not evidence for spec approval; plan identifies the checkout and keeps runtime evidence PENDING. |
| N3: Suite and performance limit were not identified. | Named the existing four tests and the 100 ms threshold; reviewer confirmed resolved. |
| N4: QT001 is the core addon feature, not this integration. | Added QT002 and updated document links. |
| N5: Review entry counts versus individual test counts could be unclear. | Already distinguished in User experience and behavior; no change required. |
| Re-review BL1: An ID-less standalone report may conflict with the review-testing contract. | Reviewer withdrew the asserted conflict after checking the review-round wording and confirmed that provider-error plus Debug Key recovery is consistent; recovery wording clarified. |
| Re-review NB1-NB3: Standalone result ownership, stale callbacks and malformed-data exception needed clearer wording. | Clarified that the standalone run leaves `unitSuite` untouched, stale outcomes are discarded, and the Debug Key visibly refuses when diagnostics cannot safely record a report; reviewer confirmed resolved. |

## Approvals and acceptance

- Product direction: unit-only integration requested by Tim on 2026-12-27.
- Explicit spec approval: Tim, 2026-12-27; approved content SHA-256
  `ECA346464D2645C17A4CF487978290EBADE3A918070444D1E18F1342BACF30A2`.
- Implementation direction: Tim requested "set that up"; implementation is
  conditional on the independent review and approval gates.
- Feature acceptance and in-game evidence: PENDING.
