# QuestBlocker review-testing integration: specification

Status: APPROVED BASELINE - release-test decision recorded; release approval pending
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
- Use the synthetic Release Test Suite to cover exact-name matching,
  Auto-Refuse profile selection and saved quest-list validation. Do not add a
  protected-status test for `AbandonQuest`; Tim reports that quest drops work
  and the game does not block the call. Keep the existing Debug Key available
  without the tester.
- QuestBlocker does not need a performance benchmark. Bethesda Support says up
  to 25 quests can be listed in the Journal at once
  ([quest limit](https://help.bethesda.net/app/answers/detail/a_id/6194)).
  The scan is bounded by `MAX_JOURNAL_QUESTS`, but the decision does not depend
  on its exact value. The event-driven handlers and queued work are bounded;
  there is no per-frame or long-running process. Record this addon-specific
  decision in D4 and QuestBlocker's `ReleaseReview.md`, as required by the
  shared testing contract.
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
The amendment removes the artificial timing test without replacing it; the
suite decreases from four tests to three. Existing reports retain their
historical results and counts.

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
| AC2 | A review runs the synthetic unit suite and records actual counts and failure details under QuestBlocker's diagnostics; its overall report completes only after the unit outcome. | Offline pass/fail/interruption tests and in-game result. |
| AC3 | Reload, restart and target switching honor review IDs and reject stale outcomes, without corrupting other saved data. | Focused offline lifecycle tests and in-game reload where practical. |
| AC4 | The Debug Key works without the Test Project when diagnostics permit safe recording; otherwise it visibly refuses. If it replaces an unfinished review, it reports that, the standalone report has no review ID or API metadata, and the old review cannot be completed as though it ran. An interrupted standalone run shows a provider error until a successful Debug Key rerun replaces it with a read-only result. | Offline tests, including a stale callback and interrupted standalone run; in-game observation. |
| AC5 | Existing quest settings and behavior remain intact; tests do not abandon quests or mutate normal user settings. | Source review, synthetic tests and in-game observation. |

## Options and product decisions

| ID | Options and trade-offs | Decision and evidence |
|---|---|---|
| D1 | Unit suite only, or add guided tests. | Unit suite only; Tim: "it doesn't need any guided tests". |
| D2 | Local provider or shared-library integration. | Implement against the existing contract without moving QuestBlocker onto a new shared-library adapter; shared support is separate work. |
| D3 | Preserve or redesign the existing Debug Key. | Preserve it for now. Tim uses it only for troubleshooting and expects the separate Lib Debug Panel to replace individual addon keys in future. |
| D4 | Keep a synthetic lookup benchmark, or omit performance testing when there is no meaningful workload. | Omit the benchmark per Tim's direction (2026-12-27), agreed by the assistant. [Bethesda Support](https://help.bethesda.net/app/answers/detail/a_id/6194) documents a player-facing limit of 25 quests listed in the Journal; the scan is bounded by `MAX_JOURNAL_QUESTS`, and the conclusion does not depend on that constant's exact value. Event-driven handlers and queued work are bounded; there is no per-frame or long-running process. Record the decision in this specification and `ReleaseReview.md`, as required by the shared contract. |
| D5 | Add a protected-status test for `AbandonQuest`, or rely on the observed call behavior. | Do not add the status test. Tim reports that `AbandonQuest` successfully drops quests and that the game does not block it. This is evidence of observed behavior, not a claim about private/public classification or an `IsProtectedFunction` result. |

## Feasibility notes

QuestBlocker already has a standalone synthetic suite and diagnostics.
TimsPrivateTestSuite accepts empty guided-test and UI-trigger lists, but needs
the addon-owned provider methods and result data. Its setup entry currently
marks QuestBlocker unbuilt.

The addon work consists of event callbacks and journal scans bounded by
`MAX_JOURNAL_QUESTS`; pending drops are keyed by journal index and cleared
before processing. The decision not to benchmark does not depend on the exact
engine constant. Bethesda Support documents that up to 25 quests can be listed
in the Journal at once ([source](https://help.bethesda.net/app/answers/detail/a_id/6194)).
No per-frame or long-running task or meaningful benchmark workload was
identified. Tim has observed `AbandonQuest` successfully dropping quests and
reports that the game does not block the call. No additional protected-status
test is required; this decision does not establish private/public API
classification.

Performance work inventory:

- `OnAddonLoaded` runs once, initializes the addon and performs one bounded
  refresh; it registers the quest-added, quest-removed and chatter-end events.
- `HandleQuestAdded` handles one quest index and then performs one bounded
  refresh. `OnQuestRemoved` clears any pending queue and performs one bounded
  refresh.
- `OnChatterEnd` returns immediately for an empty queue; otherwise it processes
  the queue, at most one item per journal index and at most
  `MAX_JOURNAL_QUESTS` items total. Each item can cause at most one drop call;
  `RefreshActiveQuests` runs once after the queue is drained.
- `DropNow` is user initiated, handles one quest and performs one bounded
  refresh after a successful drop. `RefreshActiveQuests` scans indices from 1
  through `MAX_JOURNAL_QUESTS` and sorts the valid entries.
- These are event or user initiated operations; none runs per-frame or polls.
  The queue is keyed by journal index and cleared before processing.
- Verified against installed `main.lua` at
  `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestBlocker\main.lua`,
  SHA-256 `A98677372525197BD161BC0AFD8C6592647B2F834A4038F6C8ECAD50B38C82CD`.

## Independent spec review

Reviewer: `qb-spec-review`
Reviewed initial spec SHA-256: `A9B67897DF0B4578E59467C2A8B03F73A9BC985ADE8DD952AFDE587ECE36325F`
Reviewed corrected spec SHA-256: `9FDCF13D2D654C9992EBC36EAF2D8EB6669B09DE1D6FEACEEAB6A16E4C5202E0`
The final clarification specifies the reviewer-confirmed provider-error
display and recovery; the remaining changes record review results.

Test-coverage amendment review by `qb-contract-amendment-review`:
contract SHA-256
`8D6D2597461E8A6A1E3EBFE5ED37BA94FBD8FDE078D4D6132D1CCA301C6F9C3D`,
spec SHA-256
`C9C5FA2AEA4586939A0733B8EBE5AF8868DD50C78545B1F36BA32D3485C180D5`.
The reviewer reported one blocking finding (B1) and five non-blocking findings
(N1-N5); the outcomes and corrections are recorded below. Follow-up review:
spec SHA-256
`DF94671B13ECD9CAC80552ABA81A87238BD0AB1DE7C9490EEC4CD3A25694364A`,
contract SHA-256
`8D6D2597461E8A6A1E3EBFE5ED37BA94FBD8FDE078D4D6132D1CCA301C6F9C3D`.
The reviewer confirmed no material spec or contract blockers; the performance
inventory finding is resolved. Tim's amendment approval remains pending.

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
| Coverage amendment initial review: remove the artificial benchmark and test the live protected status without abandoning a quest. | Reviewer identified B1 and N1-N5; corrections are recorded below. Follow-up review of spec hash `DF94671B13ECD9CAC80552ABA81A87238BD0AB1DE7C9490EEC4CD3A25694364A` and contract hash `8D6D2597461E8A6A1E3EBFE5ED37BA94FBD8FDE078D4D6132D1CCA301C6F9C3D` found no material spec or contract blockers. |
| Amendment B1: AC6 did not define outcomes for a missing/unusable `IsProtectedFunction` result. | Superseded by Tim's later direction that no protected-status test is needed; AC6 was removed. The revised scope does not require classification or invalid-result cases. |
| Amendment N1: Baseline approval hash could be mistaken for approval of amended content. | Retain it as historical baseline approval; explicitly mark amendment approval pending and record the new hash only after re-review and Tim's approval. |
| Amendment N2: Decision location conflicted with the shared contract. | Record the decision in this spec's D4 and QuestBlocker's ReleaseReview; the shared contract states the requirement. |
| Amendment N3: No-benchmark rationale and 25-quest source were weakly evidenced. | Cite Bethesda Support, enumerate the event/user-triggered workload and its loop bounds, and base the conclusion on bounded work independent of the engine constant's exact value. Handler inventory is verified against installed `main.lua` SHA-256 `A98677372525197BD161BC0AFD8C6592647B2F834A4038F6C8ECAD50B38C82CD`; reviewer confirmed resolved. |
| Amendment N4: Standalone suite count change was not stated. | Preservation section now says the timing test is removed and old reports keep their historical counts. |
| Amendment N5: Protected classification could be confused with proof that quest dropping works. | Tim's later direction removes the classification test. The successful-drop/no-block observation is recorded without claiming an API classification. |

Revised release-test scope review by `questblocker-spec-review`:
spec SHA-256
`99D0F2FE90F52ECBB88802BB6E96B29A208F7DDF48E29C264F5E0F7644A55D73`.
The reviewer found no material blockers and confirmed the three-test count and
the decision not to add an API-status test. This is release-test scope, not a
new quest-behavior change.

## Approvals and acceptance

- Product direction: unit-only integration requested by Tim on 2026-12-27.
- Previous coverage amendment requested by Tim on 2026-12-27: remove the
  artificial lookup timing test, record QuestBlocker's no-benchmark decision,
  and expose the safe `AbandonQuest` protected-status check through the unit
  suite. Initial independent amendment review found B1 and N1-N5; corrections
  are recorded above. Follow-up spec/contract review found no material
  blockers. Tim approved that revision at SHA-256
  `6503D5271E68850AFD14C8192B2A9E9D4B287EBD72C73594F03FB2633037EDFE`.
  It is superseded by the current revision.
- Revised coverage amendment: Tim directed that no protected-status test is
  needed because `AbandonQuest` successfully drops quests and the game does
  not block the call. The test is removed; suite total is three after removing
  the artificial timing test. The independent release-test scope review found
  no material blockers. No quest behavior is changed by this decision.
- Explicit baseline spec approval: Tim, 2026-12-27; approved content SHA-256
  `ECA346464D2645C17A4CF487978290EBADE3A918070444D1E18F1342BACF30A2`.
  This approval predates and does not approve the test-coverage amendment.
- Test-coverage amendment approval: Tim, 2026-12-27; approved content
  SHA-256 `6503D5271E68850AFD14C8192B2A9E9D4B287EBD72C73594F03FB2633037EDFE`.
- Implementation direction: Tim requested "set that up"; implementation is
  conditional on the independent review and approval gates.
- Feature acceptance and in-game evidence: PENDING.
